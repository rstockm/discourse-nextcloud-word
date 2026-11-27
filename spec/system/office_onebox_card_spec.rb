# frozen_string_literal: true

RSpec.describe "Office onebox card decoration" do
  fab!(:user)

  it "decorates core-rendered Office cards without changing other cards or links" do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    sign_in(user)

    cards = [
      ["https://cloud.example.com/s/OfficeToken", "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee-Plan.docx"],
      ["https://cloud.example.com/s/ImageToken", "Photo.png"],
      ["https://other.example.com/s/OtherToken", "Other.docx"],
    ].map do |url, title|
      engine = Onebox::Engine::AllowlistedGenericOnebox.new(url)
      engine.stubs(:raw).returns({ title: title, site_name: "Example", description: "Original" })
      engine.to_html
    end
    post = Fabricate(:post, user: user, raw: "Synthetic onebox test")
    post.update_columns(cooked: cards.join("\n"))
    visit "/t/#{post.topic.slug}/#{post.topic.id}"

    expect(page).to have_css("aside.nextcloud-office-onebox", count: 1)
    expect(page).to have_css('aside[data-onebox-src="https://cloud.example.com/s/OfficeToken"] h3 a', text: "Plan.docx")
    expect(page).to have_css('aside[data-onebox-src="https://cloud.example.com/s/ImageToken"] h3 a', text: "Photo.png")
    expect(page).to have_css('aside[data-onebox-src="https://other.example.com/s/OtherToken"] h3 a', text: "Other.docx")
    expect(find('aside[data-onebox-src="https://cloud.example.com/s/OfficeToken"] h3 a')[:href]).to eq("https://cloud.example.com/s/OfficeToken")
    expect(post.reload.raw).to eq("Synthetic onebox test")
  end
end
