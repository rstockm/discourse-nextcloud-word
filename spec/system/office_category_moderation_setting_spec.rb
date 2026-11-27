# frozen_string_literal: true

RSpec.describe "Office category moderation setting" do
  fab!(:admin)

  let(:settings) { PageObjects::Pages::AdminSiteSettings.new }
  let(:setting_name) { "nextcloud_office_category_moderators_only" }

  it "shows the disabled default and rejects activation without category group moderation" do
    sign_in(admin)
    SiteSetting.enable_category_group_moderation = false

    settings.visit_filtered_plugin_setting(setting_name)

    expect(settings.find_setting(setting_name)).to have_text(
      "Restrict Office cloud actions to global admins and moderators",
    )
    expect(settings.bool_setting_checkbox(setting_name)).not_to be_checked

    settings.toggle_bool_setting(setting_name)

    expect(settings.error_message(setting_name)).to include(
      I18n.t("nextcloud_office.errors.category_group_moderation_required"),
    )
  end
end
