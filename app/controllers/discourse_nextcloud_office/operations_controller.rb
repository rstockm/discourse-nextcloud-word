# frozen_string_literal: true

require "digest"

module ::DiscourseNextcloudOffice
  class OperationsController < ApplicationController
    wrap_parameters false
    MUTATING_ACTIONS = %i[
      create_document
      create_transfer
      create_upload_transfer
      create_attachment_promotion
      create_collaboration_ending
    ].freeze
    READING_ACTIONS = %i[show composer_access office_attachments office_collaborations].freeze

    before_action :enforce_request_body_limit, only: MUTATING_ACTIONS
    before_action :enforce_mutation_rate_limit, only: MUTATING_ACTIONS
    before_action :enforce_status_rate_limit, only: READING_ACTIONS
    around_action :with_operation_slot, only: MUTATING_ACTIONS

    def create_document
      target = authorize_composer_target!
      payload = DocumentPayload.new(composer_payload_params).validate!
      template = File.expand_path("../../../templates/template.#{payload.file_type}", __dir__)
      File.open(template, "rb") do |source|
        if source.size > Limits.max_file_bytes
          raise RequestError.new(:file_too_large, status: :payload_too_large)
        end
        PackageValidator.validate!(source, format: payload.file_type)
        render json:
                 OperationRunner.new(configuration).run(
                   user: current_user,
                    payload: payload,
                    source: source,
                    target: target,
                 )
      end
    end

    def create_transfer
      target = authorize_composer_target!
      payload = TransferPayload.new(composer_payload_params).validate!
      ::DiscourseNextcloudOffice::Limits.assert_upload_allowed!(
        payload.file_type,
        user: current_user,
      )
      ::DiscourseNextcloudOffice::Limits.assert_office_file_size!(payload.file)
      PackageValidator.validate!(payload.file, format: payload.file_type)
      render json:
               OperationRunner.new(configuration).run(
                 user: current_user,
                  payload: payload,
                  source: payload.file.tempfile,
                  target: target,
               )
    end

    def show
      operation = Operation.find_by(user_id: current_user.id, operation_key: params[:operation_key])
      raise RequestError.new(:operation_not_found, status: :not_found) if operation.nil?
      if operation.state == "completed"
        render json: operation.result
      else
        raise RequestError.new(:operation_unknown, status: :conflict)
      end
    end

    def create_upload_transfer
      target = authorize_composer_target!
      payload = UploadTransferPayload.new(composer_payload_params).validate!
      upload = UploadSource.own!(payload.upload_id, user: current_user)
      UploadSource.open(upload, user: current_user, format: payload.file_type) do |source|
        render json:
                 OperationRunner.new(configuration).run(
                   user: current_user,
                   payload: payload,
                    source: source,
                    verify_content: true,
                    target: target,
                 )
      end
    end

    def composer_access
      render json: { allowed: !SiteSetting.nextcloud_office_category_moderators_only || composer_target.present? }
    end

    def office_attachments
      post = load_post!
      unless AttachmentPromotionService.authorizes?(current_user, post)
        raise RequestError.new(:promotion_not_available, status: :not_found)
      end
      render json: AttachmentPromotionService.inventory(post).merge(post_operation_key(:promotion, post))
    end

    def create_attachment_promotion
      payload = AttachmentPromotionPayload.new(params).validate!
      post = load_post!
      render json:
               AttachmentPromotionService.new(configuration).promote(
                 user: current_user,
                 post: post,
                 payload: payload,
               )
    end

    def office_collaborations
      post = load_post!
      unless AttachmentPromotionService.authorizes?(current_user, post)
        raise RequestError.new(:collaboration_not_available, status: :not_found)
      end
      render json: {
               post_version: post.version,
               raw_digest: Digest::SHA256.hexdigest(post.raw.to_s),
               collaborations: CollaborationEndService.new(configuration).collaborate(post),
             }.merge(post_operation_key(:restore, post))
    end

    def create_collaboration_ending
      payload = CollaborationEndPayload.new(params).validate!
      post = load_post!
      render json:
               CollaborationEndService.new(configuration).end_collaboration(
                 user: current_user,
                 post: post,
                 payload: payload,
               )
    end

    private

    def post_operation_key(action, post)
      return {} unless SiteSetting.nextcloud_office_category_moderators_only

      { operation_key: PostOperationKey.issue(action, user: current_user, post:) }
    end

    def authorize_composer_target!
      return nil unless SiteSetting.nextcloud_office_category_moderators_only

      composer_target ||
        raise(RequestError.new(:cloud_action_not_allowed, status: :forbidden))
    end

    def composer_payload_params
      params.except(:topic_id, :post_id)
    end

    def composer_target
      supplied = params.slice(:topic_id, :post_id)
      return unless supplied.keys.one?

      field = supplied.keys.first
      id = supplied[field]
      return unless id.is_a?(String) || id.is_a?(Integer)
      return unless id.to_s.match?(/\A[1-9][0-9]{0,17}\z/)

      policy = CloudActionPolicy.new(current_user)
      if field == "topic_id"
        topic = Topic.find_by(id:)
        ["reply", topic.id] if policy.can_reply?(topic)
      elsif field == "post_id"
        post = Post.find_by(id:)
        ["edit", post.id] if policy.can_modify_post?(post)
      end
    end

    def load_post!
      post = Post.find_by(id: params[:post_id])
      raise RequestError.new(:promotion_not_available, status: :not_found) if post.nil?

      post
    end

    def enforce_request_body_limit
      ::DiscourseNextcloudOffice::Limits.assert_body_size!(
        request.content_length,
        multipart: action_name == "create_transfer",
      )
    end

    def enforce_mutation_rate_limit
      ::DiscourseNextcloudOffice::RateLimits.check_mutation!(current_user)
    end

    def enforce_status_rate_limit
      ::DiscourseNextcloudOffice::RateLimits.check_status!(current_user)
    end

    def with_operation_slot(&block)
      ::DiscourseNextcloudOffice::RateLimits.with_slot(current_user, &block)
    end
  end
end
