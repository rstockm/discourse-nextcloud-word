# frozen_string_literal: true

require "digest"

module ::DiscourseNextcloudOffice
  # Server-side inventory of office uploads currently referenced in a post.
  #
  # The selector identifies one concrete occurrence of one upload in the raw
  # text. It is derived from post, upload and position so a client cannot grant
  # itself access to another post's attachment by sending an arbitrary key.
  class PostAttachmentInventory
    Entry =
      Struct.new(:upload, :selector, :index, :file_name, :file_type, :short_url, keyword_init: true)

    def self.entries(post)
      new(post).entries
    end

    def self.promotable?(post)
      promotable_post_ids([post]).include?(post.id)
    end

    def self.promotable_post_ids(posts)
      raw_by_id = posts.to_h { |post| [post.id, post.raw.to_s] }
      return Set.new if raw_by_id.empty?

      office_uploads_for(raw_by_id.keys)
        .select("uploads.sha1", "uploads.extension", "upload_references.target_id AS office_post_id")
        .each_with_object(Set.new) do |upload, result|
          post_id = upload.office_post_id
          result.add(post_id) if raw_by_id.fetch(post_id).include?(upload.short_url)
        end
    end

    def self.office_uploads_for(post_ids)
      Upload
        .joins("INNER JOIN upload_references ON upload_references.upload_id = uploads.id")
        .where(upload_references: { target_type: "Post", target_id: post_ids })
        .where("LOWER(uploads.extension) IN (?)", OfficeFormat::UPLOAD_FORMATS)
    end

    def self.selector_for(post:, upload:, index:, text:)
      Digest::SHA256.hexdigest(
        ["post", post.id, "upload", upload.id, "index", index, "text", text].join("\0"),
      )
    end

    def initialize(post)
      @post = post
      @raw = post.raw.to_s
    end

    def entries
      office_uploads
        .filter_map do |upload|
          text = reference_text(upload)
          next if text.blank?

          positions = positions_of(text)
          next if positions.empty?

          positions.each_with_index.map do |_, index|
            Entry.new(
              upload: upload,
              selector:
                self.class.selector_for(post: @post, upload: upload, index: index, text: text),
              index: index,
              file_name: upload.original_filename,
              file_type: upload.extension.to_s.downcase,
              short_url: upload.short_url,
            )
          end
        end
        .flatten
    end

    private

    def office_uploads
      self.class.office_uploads_for([@post.id]).order(:id).to_a
    end

    def reference_text(upload)
      upload.short_url.presence || upload.url.presence
    end

    def positions_of(text)
      positions = []
      position = @raw.index(text)
      while position
        positions << position
        position = @raw.index(text, position + text.length)
      end
      positions
    end
  end
end
