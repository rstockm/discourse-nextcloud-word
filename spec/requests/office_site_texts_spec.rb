# frozen_string_literal: true

RSpec.describe "Office overlay site texts" do
  fab!(:admin)

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_enabled = true
    sign_in(admin)
  end

  it "lists the plugin overlay texts in the standard site text search" do
    {
      "public_link" => "js.nextcloud_office.public_link",
      "post_changed" => "js.nextcloud_office.errors.post_changed",
      "destination.title" => "js.nextcloud_office.destination.title",
      "onebox.source" => "js.nextcloud_office.onebox.source",
      "onebox.claim" => "js.nextcloud_office.onebox.claim",
    }.each do |query, expected_key|
      get "/admin/customize/site_texts.json",
          params: {
            q: query,
            locale: "en",
          }

      expect(response.status).to eq(200)
      ids = response.parsed_body["site_texts"].map { |entry| entry["id"] }
      expect(ids).to include(expected_key)
    end
  end
end
