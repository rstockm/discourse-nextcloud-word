# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class CategoryModeratorsOnlyValidator
    def initialize(_options = {})
    end

    def valid_value?(value)
      value == "f" || SiteSetting.enable_category_group_moderation?
    end

    def error_message
      I18n.t("nextcloud_office.errors.category_group_moderation_required")
    end
  end
end
