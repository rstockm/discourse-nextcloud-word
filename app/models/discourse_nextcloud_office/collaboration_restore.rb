# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  # One durable row per Nextcloud Office URL that was imported into a post. It
  # keeps the download metadata for a safe retry; the URL is encrypted and the
  # client never supplies a reference by itself.
  class CollaborationRestore < ActiveRecord::Base
    self.table_name = "nextcloud_office_collaboration_restores"
    STATES = %w[active downloading uploaded restored ended detached conflict end_conflict].freeze
    ACTIVE_STATES = %w[active downloading uploaded restored conflict end_conflict].freeze
    SOURCE_KINDS = %w[unknown template promotion].freeze

    belongs_to :post
    belongs_to :restored_upload, class_name: "Upload", optional: true

    validates :state, inclusion: { in: STATES }
    validates :source_kind, inclusion: { in: SOURCE_KINDS }
    validates :url_digest, format: { with: /\A[0-9a-f]{64}\z/ }
    validates :url_digest, uniqueness: { scope: :post_id }

    def url
      self.class.decrypt(encrypted_url)
    rescue ActiveSupport::MessageEncryptor::InvalidMessage
      raise RequestError.new(:operation_unavailable, status: :service_unavailable), cause: nil
    end

    def self.encrypt(value)
      encryptor.encrypt_and_sign(value, purpose: "office-collaboration-url")
    end

    def self.decrypt(value)
      encryptor.decrypt_and_verify(value, purpose: "office-collaboration-url")
    end

    def self.encryptor
      key =
        Rails.application.key_generator.generate_key(
          "discourse-nextcloud-office/collaboration-url",
          32,
        )
      ActiveSupport::MessageEncryptor.new(key, cipher: "aes-256-gcm", serializer: JSON)
    end
  end
end
