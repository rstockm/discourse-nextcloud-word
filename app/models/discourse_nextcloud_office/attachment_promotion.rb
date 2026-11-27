# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # Durable binding between one published attachment reference and its remote
  # copy. It deliberately outlives the short-lived operation journal so a
  # failed post revision can be retried without uploading the file again.
  class AttachmentPromotion < ActiveRecord::Base
    self.table_name = "nextcloud_office_attachment_promotions"
    STATES = %w[pending remote_verified applied conflict].freeze

    belongs_to :post
    belongs_to :upload
    belongs_to :initiated_by_user, class_name: "User"

    validates :state, inclusion: { in: STATES }
    validates :operation_key, format: { with: RequestPayload::OPERATION_KEY_PATTERN }
    validates :reference_selector, format: { with: /\A[0-9a-f]{64}\z/ }
    validates :source_sha1, format: { with: /\A[0-9a-f]{40}\z/ }
    validates :upload_id, numericality: { only_integer: true, greater_than: 0 }
    validates :post_id, uniqueness: { scope: %i[upload_id reference_selector] }

    def self.claim!(post:, upload:, reference_selector:, source_sha1:, user:, operation_key:)
      promotion =
        find_or_initialize_by(
          post_id: post.id,
          upload_id: upload.id,
          reference_selector: reference_selector,
        )
      if promotion.new_record?
        promotion.assign_attributes(
          initiated_by_user_id: user.id,
          source_sha1: source_sha1,
          operation_key: operation_key,
        )
        promotion.save!
      elsif promotion.source_sha1 != source_sha1
        raise RequestError.new(:promotion_conflict, status: :conflict)
      end
      promotion
    end

    def result
      return nil if encrypted_result.blank?

      self.class.decrypt(encrypted_result)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      raise RequestError.new(:operation_unavailable, status: :service_unavailable), cause: nil
    end

    def bind_operation!(operation)
      return if operation_key == operation.operation_key

      raise RequestError.new(:promotion_conflict, status: :conflict) if state != "pending"

      update!(operation_key: operation.operation_key)
    end

    def mark_remote_verified!(operation_result)
      raise RequestError.new(:promotion_conflict, status: :conflict) if state == "applied"

      if result && result != operation_result
        raise RequestError.new(:promotion_conflict, status: :conflict)
      end

      update!(
        state: "remote_verified",
        error_code: nil,
        remote_verified_at: remote_verified_at || Time.current,
        encrypted_result: self.class.encrypt(operation_result),
      )
    end

    def mark_applied!(post_version)
      update!(
        state: "applied",
        error_code: nil,
        applied_at: Time.current,
        post_version: post_version,
      )
    end

    def mark_conflict!(error_code)
      update!(state: "conflict", error_code: error_code)
    end

    # A completed promotion whose URL no longer exists in the post is a finished
    # cycle, not a reusable result. Reset it for a fresh copy when the same
    # deduplicated upload is promoted again.
    def reactivate!(operation_key:, user:)
      update!(
        state: "pending",
        operation_key: operation_key,
        initiated_by_user_id: user.id,
        encrypted_result: nil,
        error_code: nil,
        remote_verified_at: nil,
        applied_at: nil,
        post_version: nil,
      )
    end

    def self.encrypt(payload)
      encryptor.encrypt_and_sign(payload, purpose: "office-promotion-result")
    end

    def self.decrypt(ciphertext)
      encryptor.decrypt_and_verify(ciphertext, purpose: "office-promotion-result")
    end

    def self.encryptor
      key =
        Rails.application.key_generator.generate_key(
          "discourse-nextcloud-office/promotion-result",
          32,
        )
      ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm", serializer: JSON)
    end
  end
end
