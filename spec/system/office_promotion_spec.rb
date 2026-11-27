# frozen_string_literal: true

RSpec.describe "Office attachment promotion" do
  include OfficeNextcloudHelpers
  include OfficePackageHelpers

  fab!(:author) { Fabricate(:user, trust_level: 1) }
  fab!(:other_user) { Fabricate(:user, trust_level: 1) }
  let(:upload) do
    File.open(office_fixture_path("upload.docx")) do |file|
      UploadCreator.new(file, "Plan.docx").create_for(author.id)
    end
  end
  let(:post) do
    Fabricate(
      :post,
      user: author,
      raw: "Keep before.\n\n[Plan.docx|attachment](#{upload.short_url}) (32 Bytes)\n\nKeep after.",
    )
  end

  before do
    enable_current_plugin
    SiteSetting.default_theme_id = Theme.foundation_theme.id
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.authorized_extensions = "docx|pdf"
    stub_office_nextcloud
    post.link_post_uploads
  end

  def open_post_menu
    visit "/t/#{post.topic.slug}/#{post.topic.id}"
    expect(page).to have_no_css(".post-controls .post-action-menu__nextcloud-office")
    show_more = page.all(".post-controls .post-action-menu__show-more", minimum: 0).first
    show_more&.click
  end

  def open_promotion_dialog
    open_post_menu
    button = find(".post-action-menu__nextcloud-office")
    expect(button[:title]).to eq("Edit together online in Nextcloud")
    expect(button.text).not_to include("Edit together online")
    button.click
    expect(page).to have_css(".nextcloud-office-promotion")
  end

  it "lets the author move one published attachment and updates the post" do
    expect(SiteSetting.default_theme_id).to eq(Theme.foundation_theme.id)
    sign_in(author)
    open_promotion_dialog
    expect(page).to have_css("meta[name='discourse_theme_id'][content='#{Theme.foundation_theme.id}']", visible: :all)

    [[1440, 1000], [1024, 900], [768, 1024], [320, 800]].each do |width, height|
      page.current_window.resize_to(width, height)
      findings = page.evaluate_script(<<~JS)
        (() => {
          const modal = document.querySelector('.nextcloud-office-promotion');
          const controls = [...modal.querySelectorAll('input, button')].filter(el => el.getClientRects().length);
          const findings = [];
          const modalBox = modal.getBoundingClientRect();
          const body = modal.querySelector('.d-modal__body');
          const form = body.querySelector('form');
          if (form && form.getBoundingClientRect().right > body.getBoundingClientRect().right - 1) {
            findings.push('missing right padding');
          }
          const boxes = controls.map(el => ({tag: el.tagName, rect: el.getBoundingClientRect()}));
          for (const box of boxes) {
            if (box.rect.left < modalBox.left - 1 || box.rect.right > modalBox.right + 1) {
              findings.push('clipped ' + box.tag);
            }
          }
          for (let i = 0; i < boxes.length; i++) {
            for (let j = i + 1; j < boxes.length; j++) {
              const a = boxes[i].rect, b = boxes[j].rect;
              if (Math.min(a.right, b.right) - Math.max(a.left, b.left) > 1 && Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 1) {
                findings.push('overlap');
              }
            }
          }
          if (modal.scrollWidth > modal.clientWidth + 1) { findings.push('horizontal overflow'); }
          return findings;
        })()
      JS
      expect(findings).to eq([]), "#{width}x#{height}: #{findings.join(", ")}"
    end
    page.current_window.resize_to(1440, 1000)

    expect(page).to have_content("Discourse topic and group permissions do not protect it")
    find('.nextcloud-office-promotion button[type="submit"]').click

    expect(page).to have_css(".nextcloud-office-promotion a")
    try_until_success do
      expect(post.reload.raw).to include("Keep before.", "Keep after.")
      expect(post.raw).not_to include(upload.short_url)
      expect(post.raw).to match(
        %r{Keep before\.\n\nhttps://cloud\.example\.com/\S+\n\nKeep after\.},
      )
    end
    expect(@office_files.size).to eq(1)
    expect(upload.reload).to be_persisted
    expect(a_request(:delete, /.*/)).not_to have_been_made
  end

  it "does not offer the action to unrelated readers" do
    sign_in(other_user)
    open_post_menu

    expect(page).to have_no_css(".post-action-menu__nextcloud-office")
  end

  context "when cloud actions are restricted" do
    before do
      group = Fabricate(:group, users: [other_user])
      Fabricate(:category_moderation_group, category: post.topic.category, group:)
      SiteSetting.enable_category_group_moderation = true
      SiteSetting.nextcloud_office_category_moderators_only = true
    end

    it "lets a category moderator move another author's attachment" do
      sign_in(other_user)
      open_promotion_dialog
      find('.nextcloud-office-promotion button[type="submit"]').click

      expect(page).to have_css(".nextcloud-office-promotion a[href^='https://cloud.example.com/s/']")
    end

    it "does not offer the cloud action to the author without a moderation group" do
      sign_in(author)
      open_post_menu

      expect(page).to have_no_css(".post-action-menu__nextcloud-office")
    end
  end

  it "does not offer the action on a post without an Office attachment" do
    plain = Fabricate(:post, user: author, raw: "Just text, no attachment.")
    sign_in(author)
    visit "/t/#{plain.topic.slug}/#{plain.topic.id}"
    show_more = page.all(".post-controls .post-action-menu__show-more", minimum: 0).first
    show_more&.click

    expect(page).to have_no_css(".post-action-menu__nextcloud-office")
  end

  it "shows a clear error without changing the post when the copy fails" do
    stub_request(:put, %r{/remote\.php/dav/files/office-service/}).to_return(status: 503)
    sign_in(author)
    open_promotion_dialog
    find('.nextcloud-office-promotion button[type="submit"]').click

    expect(page).to have_css('.nextcloud-office-promotion [role="alert"]')
    expect(post.reload.raw).to include(upload.short_url)
    expect(@office_files).to be_empty
  end
end
