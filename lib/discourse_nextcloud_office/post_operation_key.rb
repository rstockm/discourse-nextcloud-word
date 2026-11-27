# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  module PostOperationKey
    def self.issue(action, user:, post:)
      nonce = SecureRandom.hex(16)
      "#{nonce}_#{sign(nonce, action, user, post)}"
    end

    def self.verify!(key, action, user:, post:)
      return unless SiteSetting.nextcloud_office_category_moderators_only

      nonce, signature = key.split("_", 2)
      if nonce&.match?(/\A[0-9a-f]{32}\z/) &&
           ActiveSupport::SecurityUtils.secure_compare(signature.to_s, sign(nonce, action, user, post))
        return
      end

      raise RequestError.new(:operation_conflict, status: :conflict)
    end

    def self.sign(nonce, action, user, post)
      key = Rails.application.key_generator.generate_key("discourse-nextcloud-office/post-operation", 32)
      OpenSSL::HMAC.hexdigest("SHA256", key, [action, user.id, post.id, nonce].join(":"))
    end
    private_class_method :sign
  end
end
