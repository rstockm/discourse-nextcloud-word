# frozen_string_literal: true

RSpec.describe "Importing a Nextcloud Office attachment" do
  include OfficeNextcloudHelpers
  include OfficePackageHelpers

  fab!(:author) { Fabricate(:user, trust_level: 1) }
  fab!(:other_user, :user)

  let(:token) { "EndToken1" }
  let(:path) { "/Discourse/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee-Plan.docx" }
  let(:url) { "https://cloud.example.com/s/#{token}" }
  let(:post) { Fabricate(:post, user: author, raw: "Keep before.\n\n#{url}\n\nKeep after.") }

  before do
    enable_current_plugin
    SiteSetting.default_theme_id = Theme.foundation_theme.id
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.nextcloud_office_folder = "Discourse"
    SiteSetting.authorized_extensions = "docx|pdf"
    stub_office_nextcloud
    @office_files[path] = File.binread(office_fixture_path("upload.docx"))
    @office_shares[path] = [
      {
        "id" => "9",
        "path" => path,
        "uid_owner" => "office-service",
        "item_type" => "file",
        "share_type" => 3,
        "permissions" => 3,
        "password" => nil,
        "token" => token,
        "url" => "https://cloud.example.com/s/#{token}",
      },
    ]
    stub_request(:get, "#{url}/download").to_return(
      status: 200,
      body: @office_files.fetch(path),
      headers: { "Content-Disposition" => 'attachment; filename="Plan.docx"' },
    )
  end

  def open_menu
    visit "/t/#{post.topic.slug}/#{post.topic.id}"
    show_more = page.all(".post-controls .post-action-menu__show-more", minimum: 0).first
    show_more&.click
  end

  it "imports the shared version and offers promotion again without changing Nextcloud" do
    sign_in(author)
    open_menu

    end_button = find(".post-action-menu__nextcloud-office-end")
    expect(end_button[:title]).to eq("Import as a Discourse attachment")
    expect(end_button.text).not_to include("Import as a Discourse attachment")
    end_button.click
    expect(page).to have_css(".nextcloud-office-end")
    expect(page).to have_css("meta[name='discourse_theme_id'][content='#{Theme.foundation_theme.id}']", visible: :all)
    [[1440, 1000], [1024, 900], [768, 1024], [320, 800]].each do |width, height|
      page.current_window.resize_to(width, height)
      findings = page.evaluate_script(<<~JS)
        (() => {
          const modal = document.querySelector('.nextcloud-office-end');
          const body = modal.querySelector('.d-modal__body');
          const bodyBox = body.getBoundingClientRect();
          const controls = [...modal.querySelectorAll('input, button, select')].filter(el => el.getClientRects().length);
          const rects = controls.map(el => el.getBoundingClientRect());
          const issues = [];
          if (body.scrollWidth > body.clientWidth + 1) issues.push('horizontal overflow');
          for (const r of rects) {
            if (r.left < -1 || r.right > innerWidth + 1 || r.top < -1 || r.bottom > innerHeight + 1) issues.push('clipped');
          }
          for (let i = 0; i < rects.length; i++) for (let j = i + 1; j < rects.length; j++) {
            const a = rects[i], b = rects[j];
            if (Math.min(a.right, b.right) - Math.max(a.left, b.left) > 1 && Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 1) issues.push('overlap');
          }
          const form = body.querySelector('form');
          if (form && form.getBoundingClientRect().right > bodyBox.right - 1) issues.push('missing right padding');
          return issues;
        })()
      JS
      expect(findings).to eq([]), "#{width}x#{height}: #{findings.join(", ")}"
    end
    page.current_window.resize_to(1440, 1000)
    expect(page).to have_content(
      "The Nextcloud file and its shares stay unchanged.",
    )
    find('.nextcloud-office-end button[type="submit"]').click

    expect(page).to have_css(".nextcloud-office-end [role='status']")
    try_until_success do
      expect(post.reload.raw).to include("Keep before.", "Keep after.")
      expect(post.raw).not_to include(url)
      expect(post.raw).to match(%r{\[Plan\.docx\|attachment\]\(upload://\S+\)})
    end
    expect(@office_files).to have_key(path)
    expect(@office_shares.fetch(path).size).to eq(1)
    expect(DiscourseNextcloudOffice::CollaborationRestore.find_by!(post_id: post.id).state).to eq(
      "ended",
    )

    find(".nextcloud-office-end .modal-close").click
    expect(page).to have_css(".cooked a.attachment", text: "Plan.docx")
    open_menu
    expect(page).to have_css(".post-action-menu__nextcloud-office")
    expect(page).to have_no_css(".post-action-menu__nextcloud-office-end")
  end

  it "does not offer ending to unrelated readers" do
    sign_in(other_user)
    open_menu

    expect(page).to have_no_css(".post-action-menu__nextcloud-office-end")
    expect(@office_files).to have_key(path)
  end
end
