# frozen_string_literal: true

require "digest"

module ::DiscourseNextcloudOffice
  # Promotes exactly one published attachment occurrence: verified remote copy
  # first, then one guarded post revision. The durable promotion row is claimed
  # by source reference, so author and staff share one remote result.
  class AttachmentPromotionService
    MAX_SECONDS = 90

    def initialize(configuration)
      @configuration = configuration
    end

    def promote(user:, post:, payload:)
      authorize!(user, post)
      PostOperationKey.verify!(payload.operation_key, :promotion, user:, post:)
      existing = find_existing(post, payload)
      return response(existing) if existing&.state == "applied"

      entry = find_entry(post, payload)
      payload.bind_upload!(entry.upload)
      verify_post!(post, payload)
      stale =
        AttachmentPromotion.find_by(
          post_id: post.id,
          upload_id: entry.upload.id,
          reference_selector: payload.reference_selector,
        )
      promotion =
        existing ||
          if stale
            if stale.state != "applied"
              raise RequestError.new(:promotion_conflict, status: :conflict)
            end
            stale.reactivate!(operation_key: payload.operation_key, user: user)
            stale
          else
            AttachmentPromotion.claim!(
              post: post,
              upload: entry.upload,
              reference_selector: payload.reference_selector,
              source_sha1: entry.upload.sha1,
              user: user,
              operation_key: payload.operation_key,
            )
          end

      Timeout.timeout(MAX_SECONDS) do
        DistributedMutex.synchronize(
          "office-promotion:#{promotion.id}",
          validity: MAX_SECONDS + 10,
        ) { run_locked(promotion, user, post, entry, payload) }
      end
    rescue Timeout::Error
      raise RequestError.new(:operation_unknown, status: :gateway_timeout), cause: nil
    rescue NextcloudError => error
      code = error.error_code == "file_conflict" ? :operation_conflict : :operation_unknown
      status = code == :operation_conflict ? :conflict : :bad_gateway
      raise RequestError.new(code, status: status), cause: nil
    end

    def self.inventory(post)
      {
        post_version: post.version,
        raw_digest: Digest::SHA256.hexdigest(post.raw.to_s),
        attachments: PostAttachmentInventory.entries(post).map { |entry| serialize(entry) },
      }
    end

    def self.authorizes?(user, post)
      CloudActionPolicy.new(user).can_modify_post?(post)
    end

    def self.serialize(entry)
      {
        upload_id: entry.upload.id,
        file_name: entry.file_name,
        file_type: entry.file_type,
        selector: entry.selector,
        occurrence: entry.index + 1,
      }
    end

    private

    def run_locked(promotion, user, post, entry, payload)
      authorize!(user.reload, post.reload) if SiteSetting.nextcloud_office_category_moderators_only

      case promotion.state
      when "applied"
        return response(promotion)
      when "conflict"
        raise RequestError.new(:promotion_conflict, status: :conflict)
      end

      result = promotion.result&.stringify_keys
      if result.nil?
        result = transfer(user, entry, payload).stringify_keys
        promotion.mark_remote_verified!(result)
      end

      apply_revision!(promotion, user, post, entry, result, payload)
      response(promotion)
    end

    def transfer(user, entry, payload)
      UploadSource.open(entry.upload, user: user, format: payload.file_type) do |source|
        OperationRunner.new(@configuration).run(
          user: user,
          payload: payload,
          source: source,
          verify_content: true,
        )
      end
    end

    def apply_revision!(promotion, user, post, entry, result, payload)
      post.reload
      user.reload if SiteSetting.nextcloud_office_category_moderators_only
      authorize!(user, post)
      verify_post!(post, payload)

      raw = post.raw.to_s
      start, finish = occurrence_range(raw, entry)
      start, finish = expanded_reference_range(raw, start, finish)
      new_raw = replace_with_standalone_url(raw, start, finish, result.fetch("url"))

      revised =
        PostRevisor.new(post, post.topic).revise!(
          user,
          { raw: new_raw, edit_reason: I18n.t("nextcloud_office.promotion.edit_reason") },
          expected_raw: raw,
        )
      unless revised
        promotion.update!(error_code: "post_changed")
        raise RequestError.new(:post_changed, status: :conflict)
      end

      promotion.mark_applied!(post.reload.version)
    end

    def occurrence_range(raw, entry)
      text = entry.short_url
      positions = []
      position = raw.index(text)
      while position
        positions << position
        position = raw.index(text, position + text.length)
      end
      start = positions[entry.index]
      raise RequestError.new(:promotion_not_available, status: :not_found) if start.nil?
      [start, start + text.length]
    end

    # A native attachment is markdown around the short URL. Replacing only the
    # URL would leave a broken link wrapper and the human-readable size behind.
    def expanded_reference_range(raw, start, finish)
      left = start
      if raw[0...start].end_with?("](")
        bracket = raw.rindex("[", start)
        left = bracket if bracket && bracket >= 0 && raw[bracket...start].match?(/\A\[[^\]]*\]\(\z/)
      end
      right = finish
      suffix_match = raw[finish..].to_s.match(/\A\)(?: \([^)\n]{1,40}\))?/)
      right += suffix_match[0].length if suffix_match
      [left, right]
    end

    def replace_with_standalone_url(raw, start, finish, url)
      before = raw[0...start].sub(/\n+\z/, "")
      after = raw[finish..].to_s.sub(/\A\n+/, "")
      "#{before}\n\n#{url}\n\n#{after}"
    end

    def find_entry(post, payload)
      entry =
        PostAttachmentInventory
          .entries(post)
          .find do |candidate|
            candidate.upload.id == payload.upload_id &&
              candidate.selector == payload.reference_selector
          end
      return entry if entry

      raise RequestError.new(:promotion_not_available, status: :not_found)
    end

    def find_existing(post, payload)
      promotion =
        AttachmentPromotion.find_by(
          post_id: post.id,
          upload_id: payload.upload_id,
          reference_selector: payload.reference_selector,
        )
      return nil if promotion.nil?
      return nil if promotion.state == "conflict"
      return promotion unless promotion.state == "applied"

      url = promotion.result&.fetch("url", nil)
      url.present? && linked_in_post?(post, url) ? promotion : nil
    rescue RequestError, KeyError
      nil
    end

    # The stored URL and the post may use different link forms for the same
    # share, for example after the share link migration. Compare the token in
    # that case instead of failing the reuse check and uploading a copy again.
    def linked_in_post?(post, url)
      base_url = SiteSetting.nextcloud_office_base_url
      token = OfficeUrl.token_for(url, base_url: base_url)
      return post.raw.to_s.include?(url) if token.blank?

      OfficeUrl.extract(post.raw.to_s, base_url: base_url).any? do |entry|
        entry[:token] == token
      end
    end

    def verify_post!(post, payload)
      digest = Digest::SHA256.hexdigest(post.raw.to_s)
      unless ActiveSupport::SecurityUtils.secure_compare(digest, payload.expected_raw_digest) &&
               post.version == payload.expected_version
        raise RequestError.new(:post_changed, status: :conflict)
      end
    end

    def authorize!(user, post)
      unless self.class.authorizes?(user, post)
        code = SiteSetting.nextcloud_office_category_moderators_only ? :cloud_action_not_allowed : :promotion_not_available
        raise RequestError.new(code, status: :not_found)
      end
    end

    def response(promotion)
      result = promotion.result.stringify_keys
      result.merge(
        "promotion_state" => promotion.state,
        "post_version" => promotion.post_version || promotion.post.reload.version,
      )
    end
  end
end
