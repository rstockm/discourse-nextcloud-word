# frozen_string_literal: true

require "digest"

RSpec.describe DiscourseNextcloudOffice::OperationsController do
  include OfficePackageHelpers

  fab!(:author) { Fabricate(:user, trust_level: 1) }
  fab!(:other_user, :user)

  let(:origin) { "https://cloud.example.com" }
  let(:token) { "TemplateToken1" }
  let(:share_url) { "#{origin}/s/#{token}" }
  let(:download_url) { "#{share_url}/download" }
  let(:dav_url) { "#{origin}/public.php/dav/files/#{token}" }
  let(:document) { File.binread(office_fixture_path("upload.docx")) }
  fab!(:topic)
  let(:article) { Fabricate(:post, topic: topic, user: author, raw: "Before.\n\n#{share_url}\n\nAfter.") }

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = origin
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.nextcloud_office_folder = "Discourse"
    SiteSetting.authorized_extensions = "docx|xlsx|pptx|odt|ods|odp"
  end

  after { cleanup_office_packages }

  def submit(article, overrides = {})
    post "/nextcloud-office/posts/#{article.id}/office-collaboration-endings.json",
         params: {
           url_digest: Digest::SHA256.hexdigest(share_url),
           expected_version: article.version,
           expected_raw_digest: Digest::SHA256.hexdigest(article.raw),
           operation_key: "import-#{article.id}",
         }.merge(overrides),
         as: :json
  end

  def download_response(body = document)
    {
      status: 200,
      body: body,
      headers: {
        "Content-Disposition" => "attachment; filename*=UTF-8''Plan.docx; filename=\"Plan.docx\"",
      },
    }
  end

  describe "#office_collaborations" do
    it "lists current references without creating progress rows or contacting Nextcloud" do
      sign_in(author)
      article

      expect do
        2.times { get "/nextcloud-office/posts/#{article.id}/office-collaborations.json" }
      end.not_to change(DiscourseNextcloudOffice::CollaborationRestore, :count)

      expect(response.status).to eq(200)
      expect(response.parsed_body["collaborations"].pluck("url")).to eq([share_url])
      expect(WebMock).not_to have_requested(:any, %r{\A#{Regexp.escape(origin)}})
    end
  end

  describe "#create_collaboration_ending" do
    before { sign_in(author) }

    it "accepts an admin without group membership but not a retry for another post" do
      admin = Fabricate(:admin)
      SiteSetting.enable_category_group_moderation = true
      SiteSetting.nextcloud_office_category_moderators_only = true
      sign_in(admin)
      second = Fabricate(:post, topic:, raw: "Another post.\n\n#{share_url}")
      get "/nextcloud-office/posts/#{article.id}/office-collaborations.json"
      key = response.parsed_body.fetch("operation_key")

      submit(second, operation_key: key)
      expect(response.status).to eq(409)
      expect(WebMock).not_to have_requested(:any, %r{\A#{Regexp.escape(origin)}})

      stub_request(:get, download_url).to_return(status: 303, headers: { "Location" => dav_url })
      stub_request(:get, dav_url).to_return(download_response)
      submit(article, operation_key: key)

      expect(response.status).to eq(200)
      expect(article.reload.raw).not_to include(share_url)
      expect(second.reload.raw).to include(share_url)
    end

    it "checks the current category again before changing the post" do
      group = Fabricate(:group, users: [other_user])
      Fabricate(:category_moderation_group, group:, category: topic.category)
      SiteSetting.enable_category_group_moderation = true
      SiteSetting.nextcloud_office_category_moderators_only = true
      sign_in(other_user)
      get "/nextcloud-office/posts/#{article.id}/office-collaborations.json"
      key = response.parsed_body.fetch("operation_key")
      stub_request(:get, download_url).to_return(status: 303, headers: { "Location" => dav_url })
      stub_request(:get, dav_url).to_return do
        topic.reload.update!(category: Fabricate(:category))
        download_response
      end

      submit(article, operation_key: key)
      expect(response.status).to eq(404)
      expect(response.parsed_body["error_code"]).to eq("cloud_action_not_allowed")
      expect(article.reload.raw).to include(share_url)

      submit(article, operation_key: key)
      expect(response.status).to eq(404)
      expect(WebMock).to have_requested(:get, download_url).once
    end

    it "imports the public file without credentials or remote mutations" do
      original_version = article.version
      redirect =
        stub_request(:get, download_url)
          .with { |request| !request.headers.key?("Authorization") && !request.headers.key?("Cookie") }
          .to_return(status: 302, headers: { "Location" => dav_url })
      download =
        stub_request(:get, dav_url)
          .with { |request| !request.headers.key?("Authorization") && !request.headers.key?("Cookie") }
          .to_return(download_response)

      submit(article)

      expect(response.status).to eq(200)
      expect(response.parsed_body).to include("state" => "ended", "file_name" => "Plan.docx")
      upload = Upload.find(response.parsed_body["upload_id"])
      expect(upload.user_id).to eq(author.id)
      expect(article.reload.raw).to include("Before.", upload.to_markdown, "After.")
      expect(article.raw).not_to include(share_url)
      expect(article.version).to eq(original_version + 1)
      expect(redirect).to have_been_requested.once
      expect(download).to have_been_requested.once
      expect(WebMock).not_to have_requested(:delete, %r{\A#{Regexp.escape(origin)}})
    end

    it "follows Nextcloud's 303 download redirect to the public DAV path" do
      redirect =
        stub_request(:get, download_url).to_return(status: 303, headers: { "Location" => dav_url })
      download = stub_request(:get, dav_url).to_return(download_response)

      submit(article)

      expect(response.status).to eq(200)
      expect(response.parsed_body["file_name"]).to eq("Plan.docx")
      expect(redirect).to have_been_requested.once
      expect(download).to have_been_requested.once
    end

    it "refuses a protected or download-disabled share and follows no unexpected redirect" do
      stub_request(:get, download_url)
        .to_return(
          { status: 403 },
          { status: 302, headers: { "Location" => "#{share_url}/authenticate" } },
          { status: 303, headers: { "Location" => "https://elsewhere.example.com/file.docx" } },
          { status: 302, headers: { "Location" => "https://elsewhere.example.com/file.docx" } },
        )
      article

      expect do
        4.times do
          submit(article)
          expect(response.status).to eq(422)
          expect(response.parsed_body["error_code"]).to eq("share_download_unavailable")
        end
      end.not_to change(Upload, :count)

      expect(article.reload.raw).to include(share_url)
      expect(WebMock).not_to have_requested(:get, dav_url)
    end

    it "rejects foreign users and unknown references before creating progress or downloading" do
      article
      expect do
        sign_in(other_user)
        get "/nextcloud-office/posts/#{article.id}/office-collaborations.json"
        expect(response.status).to eq(404)
        submit(article)
        expect(response.status).to eq(404)

        sign_in(author)
        submit(article, url_digest: "f" * 64)
        expect(response.status).to eq(404)
      end.not_to change(DiscourseNextcloudOffice::CollaborationRestore, :count)

      expect(WebMock).not_to have_requested(:any, %r{\A#{Regexp.escape(origin)}})
    end

    it "rechecks the contributor's permission after the download and leaves the post untouched" do
      private_category = Fabricate(:category, read_restricted: true)
      original = article.raw
      stub_request(:get, download_url).to_return do
        topic.update!(category: private_category)
        download_response
      end

      expect { submit(article) }.to change(Upload, :count).by(1)

      expect(response.status).to eq(404)
      expect(Post.unscoped.find(article.id).raw).to eq(original)
    end

    it "preserves the post when the downloaded package is invalid" do
      stub_request(:get, download_url).to_return(download_response("not a zip"))
      original = article.raw

      expect { submit(article) }.not_to change(Upload, :count)

      expect(response.status).to eq(415)
      expect(article.reload.raw).to eq(original)
    end

    it "does not reuse an upload fetched by the former service-account flow" do
      digest = Digest::SHA256.hexdigest(share_url)
      legacy_upload = Fabricate(:upload, user: author, original_filename: "Private.docx")
      restore = DiscourseNextcloudOffice::CollaborationRestore
      restore.create!(
        post: article,
        url_digest: digest,
        encrypted_url: restore.encrypt(share_url),
        state: "uploaded",
        restored_upload: legacy_upload,
        target_path: "/Discourse/Plan.docx",
      )
      stub_request(:get, download_url).to_return(status: 403)

      submit(article)

      expect(response.status).to eq(422)
      expect(article.reload.raw).to include(share_url)
    end

    it "preserves a concurrent edit and reuses the completed upload on a refreshed request" do
      original = article.raw
      download =
        stub_request(:get, download_url).to_return do
          Post.where(id: article.id).update_all(raw: "#{original}\n\nNew edit.", version: article.version + 1)
          download_response
        end

      submit(article)
      expect(response.status).to eq(409)
      expect(article.reload.raw).to include(share_url, "New edit.")

      expect { submit(article) }.not_to change(Upload, :count)
      expect(response.status).to eq(200)
      expect(article.reload.raw).to include("New edit.", "[Plan.docx|attachment]")
      expect(download).to have_been_requested.once
    end

    it "does not import again when a response is lost" do
      download = stub_request(:get, download_url).to_return(download_response)
      submitted = { expected_version: article.version, expected_raw_digest: Digest::SHA256.hexdigest(article.raw) }
      submit(article, submitted)
      expect(response.status).to eq(200)
      revision = article.reload.version

      expect { submit(article, submitted) }.not_to change(Upload, :count)

      expect(response.status).to eq(409)
      expect(article.reload.version).to eq(revision)
      expect(download).to have_been_requested.once
    end
  end

  describe "resource limits" do
    fab!(:staff, :admin)

    let(:limits) { DiscourseNextcloudOffice::RateLimits }

    before do
      sign_in(staff)
      RateLimiter.enable
      RateLimiter.clear_all_global!
      limits.clear_slots!
    end

    after do
      RateLimiter.disable
      RateLimiter.clear_all_global!
      limits.clear_slots!
    end

    it "rejects oversized requests before any import work" do
      article
      expect do
        submit(article, padding: "x" * 17.kilobytes)
      end.not_to change(DiscourseNextcloudOffice::CollaborationRestore, :count)

      expect(response.status).to eq(413)
      expect(WebMock).not_to have_requested(:any, %r{\A#{Regexp.escape(origin)}})
    end

    it "limits staff mutations separately from both inventories" do
      15.times do
        get "/nextcloud-office/posts/#{article.id}/office-collaborations.json"
        expect(response.status).to eq(200)
        get "/nextcloud-office/posts/#{article.id}/office-attachments.json"
        expect(response.status).to eq(200)
      end
      get "/nextcloud-office/posts/#{article.id}/office-collaborations.json"
      expect(response.status).to eq(429)

      5.times do
        submit(article, url_digest: "f" * 64)
        expect(response.status).to eq(404)
      end
      submit(article)

      expect(response.status).to eq(429)
      expect(response.headers["Retry-After"].to_i).to be_positive
      expect(WebMock).not_to have_requested(:any, %r{\A#{Regexp.escape(origin)}})
    end

    it "refuses full slots and releases only its own slot after a network timeout" do
      staff_key = "user:#{staff.id}"
      limits.with_slot(staff) do
        limits.with_slot(staff) do
          submit(article)
          expect(response.status).to eq(429)
          expect(response.parsed_body["error_code"]).to eq("too_many_concurrent")
        end
        download = stub_request(:get, download_url).to_timeout
        submit(article)

        expect(response.status).to eq(502)
        expect(download).to have_been_requested.once
        expect(limits.slot_count(staff_key)).to eq(1)
        expect(limits.slot_count("instance")).to eq(1)
      end
      expect(limits.slot_count(staff_key)).to eq(0)
      expect(article.reload.raw).to include(share_url)
    end
  end
end
