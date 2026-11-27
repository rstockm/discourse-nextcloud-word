# frozen_string_literal: true

RSpec.describe "Office document creation" do
  include OfficeNextcloudHelpers
  include OfficePackageHelpers
  fab!(:user) { Fabricate(:user, refresh_auto_groups: true) }
  let(:composer) { PageObjects::Components::Composer.new }

  before do
    enable_current_plugin
    SiteSetting.default_theme_id = Theme.foundation_theme.id
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.authorized_extensions = "jpg|png|docx|xlsx|pptx|odt|ods|odp"
    stub_office_nextcloud
  end

  def use_german(user)
    SiteSetting.default_locale = "de"
    SiteSetting.allow_user_locale = true
    user.update!(locale: "de")
  end

  %i[markdown rich].each do |mode|
    it "creates and inserts a document in the #{mode} editor without changing other text" do
      user.user_option.update!(composition_mode: UserOption.composition_mode_types[mode])
      sign_in(user)
      visit "/latest"
      find("#create-topic").click
      composer.fill_title("Synthetic office document")
      if mode == :markdown
        composer.fill_content("Keep this original text.")
      else
        composer.rich_editor.send_keys("Keep this original text.")
      end
      find(".toolbar-menu__options-trigger").click
      find("button[data-name='nextcloud-office-last-result']").click
      expect(page).to have_css(".nextcloud-office-last-result", text: "No Office result is available")
      expect(page).to have_no_button("Create document")
      find(".nextcloud-office-last-result .modal-close").click
      find(".toolbar-menu__options-trigger").click
      find("button[data-name='nextcloud-office-docx']").click
      expect(page).to have_css(".nextcloud-office-document")
      expect(SiteSetting.default_theme_id).to eq(Theme.foundation_theme.id)
      expect(page).to have_css("meta[name='discourse_theme_id'][content='#{Theme.foundation_theme.id}']", visible: :all)

      [[1440, 1000], [1024, 900], [768, 1024], [320, 800]].each do |width, height|
        page.current_window.resize_to(width, height)
        findings = page.evaluate_script(<<~JS)
          (() => {
            const modal = document.querySelector('.nextcloud-office-document');
            const controls = [...modal.querySelectorAll('input, button')].filter(el => el.getClientRects().length);
            const findings = [];
            const boxes = controls.map(el => ({tag: el.tagName, rect: el.getBoundingClientRect()}));
            const name = modal.querySelector('input[name="file_name"]').parentElement.getBoundingClientRect();
            const password = modal.querySelector('input[name="share_password"]').getBoundingClientRect();
            const form = modal.querySelector('form').getBoundingClientRect();
            const body = modal.querySelector('.d-modal__body');
            const bodyRect = body.getBoundingClientRect();
            if (form.right > bodyRect.right - 1) { findings.push('missing right padding'); }
            if (Math.abs(name.left - password.left) > 1 || Math.abs(name.right - password.right) > 1) {
              findings.push('fields not aligned');
            }
            if (name.width < form.width - 2) { findings.push('fields too narrow'); }
            if (modal.querySelector('input[name="file_name"]').value.endsWith('.docx')) {
              findings.push('editable extension');
            }
            for (const box of boxes) {
              if (box.rect.left < -1 || box.rect.right > innerWidth + 1 || box.rect.top < -1 || box.rect.bottom > innerHeight + 1) {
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
      find('.nextcloud-office-document input[name="file_name"]').fill_in(with: "Synthetic.docx")
      find('.nextcloud-office-document button[type="submit"]').click
      expect(page).to have_no_css(".nextcloud-office-document")
      find(".toolbar-menu__options-trigger").click
      find("button[data-name='nextcloud-office-last-result']").click
      expect(page).to have_css(
        '.nextcloud-office-last-result a[href^="https://cloud.example.com/s/"]',
        text: "Synthetic.docx",
      )
      find(".nextcloud-office-last-result .modal-close").click
      if mode == :markdown
        expect(composer.composer_input.value).to include(
          "Keep this original text.",
          "https://cloud.example.com/s/",
        )
      else
        expect(composer.rich_editor).to have_css(
          'a[href^="https://cloud.example.com/s/"]',
        )
        expect(composer.rich_editor).to have_content("Keep this original text.")
        composer.toggle_rich_editor
      end
      expect(composer.composer_input.value).to match(
        %r{(?:\A|\n\n)https://cloud\.example\.com/s/SyntheticToken\d+(?:\n\n|\z)},
      )
      expect(composer.composer_input.value).not_to include("[Synthetic.docx]")
      expect(@office_files.size).to eq(1)
    end
  end

  %i[markdown rich].each do |mode|
    it "transfers an uploaded Office file in the #{mode} editor" do
      user.user_option.update!(composition_mode: UserOption.composition_mode_types[mode])
      sign_in(user)
      visit "/latest"
      find("#create-topic").click
      composer.fill_title("Synthetic upload")
      if mode == :markdown
        composer.fill_content("Keep this upload context.")
      else
        composer.rich_editor.send_keys("Keep this upload context.")
      end

      attach_file("file-uploader", office_fixture_path("upload.ods"), make_visible: true)

      expect(page).to have_css(".nextcloud-office-destination")

      if mode == :markdown
        [[1440, 1000], [1024, 900], [768, 1024], [320, 800]].each do |width, height|
          page.current_window.resize_to(width, height)
          findings = page.evaluate_script(<<~JS)
            (() => {
              const modal = document.querySelector('.nextcloud-office-destination');
              const controls = [...modal.querySelectorAll('input, button')].filter(el => el.getClientRects().length);
              const findings = [];
              const modalBox = modal.getBoundingClientRect();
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
      end
      if mode == :markdown
        expect(composer.composer_input.value).to include("[upload.ods|attachment]")
      else
        expect(composer.rich_editor).to have_content("upload.ods")
      end

      find('.nextcloud-office-destination input[value="nextcloud"]').click
      find('.nextcloud-office-destination button[type="submit"]').click
      expect(page).to have_no_css(".nextcloud-office-destination")

      if mode == :markdown
        expect(composer).to have_value(
          %r{https://cloud\.example\.com/s/SyntheticToken\d+},
        )
      else
        expect(composer.rich_editor).to have_css(
          'a[href^="https://cloud.example.com/s/"]',
        )
      end
      try_until_success do
        raw = page.evaluate_script(<<~JS)
          require("discourse/lib/get-owner").getOwnerWithFallback().lookup("service:composer").model.reply
        JS
        expect(raw).to include("Keep this upload context.")
        expect(raw).to match(
          %r{(?:\A|\n\n)https://cloud\.example\.com/s/SyntheticToken\d+(?:\n\n|\z)},
        )
        expect(raw).not_to include("[upload.ods]")
      end
      expect(@office_files.keys.grep(/-upload\.ods\z/).size).to eq(1)
      find(".toolbar-menu__options-trigger").click
      find("button[data-name='nextcloud-office-upload-history']").click
      expect(page).to have_css(
        '.nextcloud-office-upload-history a[href^="https://cloud.example.com/s/"]',
        text: "upload.ods",
      )
      if mode == :markdown
        [[1440, 1000], [1024, 900], [768, 1024], [320, 800]].each do |width, height|
          page.current_window.resize_to(width, height)
          findings = page.evaluate_script(<<~JS)
            (() => {
              const modal = document.querySelector('.nextcloud-office-upload-history');
              const body = modal.querySelector('.d-modal__body');
              const r = body.getBoundingClientRect();
              const items = [...body.querySelectorAll('a, button')].map(el => el.getBoundingClientRect());
              const issues = [];
              if (body.scrollWidth > body.clientWidth + 1) issues.push('horizontal overflow');
              for (const item of items) {
                if (item.left < r.left - 1 || item.right > r.right - 1) issues.push('clipped or missing right padding');
              }
              for (let i = 0; i < items.length; i++) for (let j = i + 1; j < items.length; j++) {
                const a = items[i], b = items[j];
                if (Math.min(a.right, b.right) - Math.max(a.left, b.left) > 1 && Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 1) issues.push('overlap');
              }
              return issues;
            })()
          JS
          expect(findings).to eq([]), "#{width}x#{height}: #{findings.join(", ")}"
        end
        page.current_window.resize_to(1440, 1000)
      end
    end
  end

  it "uses the standard site text override for the German overlay" do
    use_german(user)
    TranslationOverride.upsert!(
      "de",
      "js.nextcloud_office.docx",
      "Eigener Word-Titel",
    )
    TranslationOverride.upsert!(
      "de",
      "js.nextcloud_office.public_link",
      "Eigener Hinweis der Administration",
    )
    sign_in(user)
    visit "/latest"
    find("#create-topic").click
    find(".toolbar-menu__options-trigger").click
    find("button[data-name='nextcloud-office-docx']").click

    expect(page).to have_css(
      ".nextcloud-office-document h1.d-modal__title-text",
      text: "Eigener Word-Titel",
    )
    expect(page).to have_content("Eigener Hinweis der Administration")
    expect(page).to have_no_content(
      "Es entsteht ein öffentlicher Bearbeitungslink.",
    )
  end

  it "creates a document in German with keyboard only" do
    use_german(user)
    sign_in(user)
    visit "/latest"
    find("#create-topic").click
    composer.fill_title("Deutsches Dokument")
    find(".toolbar-menu__options-trigger").click
    find("button[data-name='nextcloud-office-docx']").click

    expect(page).to have_css(
      ".nextcloud-office-document h1.d-modal__title-text",
      text: "Word-Dokument erstellen",
    )
    expect(page).to have_field("Dateiname")
    expect(page).to have_button("Dokument erstellen")
    expect(page).to have_content(
      "Es entsteht ein öffentlicher Bearbeitungslink. Discourse-Themen- und Gruppenrechte schützen ihn nicht.",
    )
    expect(
      page.evaluate_script(
        "document.activeElement === document.querySelector('.nextcloud-office-document input[name=\"file_name\"]')",
      ),
    ).to eq(true)

    find('.nextcloud-office-document input[name="file_name"]').send_keys(:tab)
    expect(
      page.evaluate_script(
        "document.activeElement === document.querySelector('.nextcloud-office-document input[name=\"share_password\"]')",
      ),
    ).to eq(true)

    find('.nextcloud-office-document input[name="share_password"]').send_keys(:escape)
    expect(page).to have_no_css(".nextcloud-office-document")
    expect(@office_files).to be_empty

    find(".toolbar-menu__options-trigger").click
    find("button[data-name='nextcloud-office-docx']").click
    find('.nextcloud-office-document input[name="file_name"]').fill_in(with: "Tastatur.docx")
    find('.nextcloud-office-document input[name="file_name"]').send_keys(:enter)

    expect(page).to have_no_css(".nextcloud-office-document")
    expect(composer).to have_value(
      %r{(?:\A|\n\n)https://cloud\.example\.com/s/},
    )
    expect(@office_files.size).to eq(1)
  end

  it "shows the German error message and keeps the typed values after a failed request" do
    stub_office_nextcloud(share_failures: 1)
    use_german(user)
    sign_in(user)
    visit "/latest"
    find("#create-topic").click
    composer.fill_title("Fehlerfall")
    find(".toolbar-menu__options-trigger").click
    find("button[data-name='nextcloud-office-docx']").click
    find('.nextcloud-office-document input[name="file_name"]').fill_in(with: "Fehler.docx")
    find('.nextcloud-office-document button[type="submit"]').click

    expect(page).to have_css(
      ".nextcloud-office-document [role='alert']",
      text:
        "Der Office-Vorgang ist noch nicht bestätigt. Dieselbe Anfrage erneut senden, um den Ausgang zu prüfen.",
    )
    expect(find('.nextcloud-office-document input[name="file_name"]').value).to eq("Fehler.docx")
    expect(page).to have_button("Dokument erstellen", disabled: false)
    expect(composer.composer_input.value).not_to include("cloud.example.com")
  end

  it "keeps the dialog open after an uncertain share result and completes on retry" do
    stub_office_nextcloud(share_failures: 1)
    sign_in(user)
    visit "/latest"
    find("#create-topic").click
    composer.fill_title("Retry document")
    find(".toolbar-menu__options-trigger").click
    find("button[data-name='nextcloud-office-docx']").click
    find('.nextcloud-office-document input[name="file_name"]').fill_in(with: "Retry.docx")
    find('.nextcloud-office-document button[type="submit"]').click

    expect(page).to have_css(".nextcloud-office-document .alert-error", text: "not yet confirmed")
    expect(page).to have_css(".nextcloud-office-document")
    expect(composer.composer_input.value).not_to include("https://cloud.example.com")
    expect(@office_files.size).to eq(1)

    find('.nextcloud-office-document button[type="submit"]').click

    expect(page).to have_no_css(".nextcloud-office-document")
    expect(composer).to have_value(
      %r{(?:\A|\n\n)https://cloud\.example\.com/s/},
    )
    expect(@office_files.size).to eq(1)
    expect(@office_shares.values.flatten.size).to eq(1)
  end

  %w[en de].each do |locale|
    it "suggests one extension and rejects invisible names in #{locale}" do
      use_german(user) if locale == "de"
      sign_in(user)
      visit "/latest"
      find("#create-topic").click
      composer.fill_title("Plan.docx")
      find(".toolbar-menu__options-trigger").click
      find("button[data-name='nextcloud-office-docx']").click
      expect(page).to have_field("file_name", with: /\APlan_\d{4}-\d{2}-\d{2}\z/)
      expect(page).to have_css(".nextcloud-office-document .form-kit__after-input", text: ".docx")

      find('.nextcloud-office-document input[name="file_name"]').fill_in(with: "\u200B\uFEFF")
      find('.nextcloud-office-document button[type="submit"]').click
      expect(page).to have_css(
        ".nextcloud-office-document [role='alert']",
        text: locale == "de" ? "Der Dateiname ist ungültig." : "The file name is invalid.",
      )
      expect(@office_files).to be_empty

      find('.nextcloud-office-document input[name="file_name"]').fill_in(
        with: "Prüfung\u00A0Plan .docx",
      )
      find('.nextcloud-office-document button[type="submit"]').click
      expect(page).to have_no_css(".nextcloud-office-document")
      expect(composer).to have_value(
        %r{(?:\A|\n\n)https://cloud\.example\.com/s/},
      )
      expect(@office_files.keys.grep(/-Prüfung Plan\.docx\z/).size).to eq(1)
    end
  end
end
