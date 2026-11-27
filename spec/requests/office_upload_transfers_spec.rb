# frozen_string_literal: true

RSpec.describe "Office native upload transfers" do
  include OfficePackageHelpers
  include OfficeNextcloudHelpers
  fab!(:user) { Fabricate(:user, trust_level: 1) }
  fab!(:other_user, :user)

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.authorized_extensions = "docx|xlsx|pptx|odt|ods|odp"
    stub_office_nextcloud
    sign_in(user)
  end

  after { cleanup_office_packages }

  def native_upload(format = "docx", owner: user)
    File.open(office_fixture_path("upload.#{format}")) do |file|
      UploadCreator.new(file, "Native.#{format}").create_for(owner.id)
    end
  end

  def transfer(upload, overrides = {})
    post "/nextcloud-office/upload-transfers.json",
         params: {
           upload_id: upload.id.to_s,
           destination: "nextcloud",
           file_name: upload.original_filename,
           file_type: upload.extension,
           operation_key: "native-#{upload.id}",
         }.merge(overrides),
         as: :json
  end

  it "requires a target and retains the upload ownership check for a category moderator" do
    group = Fabricate(:group, users: [user])
    topic = Fabricate(:topic)
    Fabricate(:category_moderation_group, category: topic.category, group:)
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.nextcloud_office_category_moderators_only = true
    foreign = native_upload("xlsx", owner: other_user)
    own = native_upload

    transfer(own)
    expect(response.status).to eq(403)
    transfer(foreign, topic_id: topic.id)
    expect(response.status).to eq(404)
    expect(@office_files).to be_empty

    transfer(own, topic_id: topic.id)
    expect(response.status).to eq(200)
    expect(@office_files.size).to eq(1)
  end

  it "copies and verifies all six native formats without deleting their source" do
    %w[docx xlsx pptx odt ods odp].each do |format|
      upload = native_upload(format)
      expect(upload).to be_persisted
      transfer(upload)
      expect(response.status).to eq(200)
      expect(response.parsed_body["file_type"]).to eq(format)
      operation =
        DiscourseNextcloudOffice::Operation.find_by!(
          user: user,
          operation_key: "native-#{upload.id}",
        )
      expect(operation.content_verified_at).to be_present
      expect(@office_files.fetch(operation.target_path)).to eq(
        File.binread(office_fixture_path("upload.#{format}")),
      )
      expect(File.binread(Discourse.store.path_for(upload))).to eq(
        @office_files.fetch(operation.target_path),
      )
      expect(upload.reload).to be_persisted
    end
    expect(@office_shares.values.flatten.size).to eq(6)
  end

  it "rejects foreign upload IDs, a missing explicit choice and download URL parameters" do
    upload = native_upload(owner: other_user)
    transfer(upload)
    expect(response.status).to eq(404)
    own = native_upload("xlsx")
    transfer(own, destination: "forum")
    expect(response.status).to eq(400)
    transfer(own, url: "https://foreign.example/source.xlsx")
    expect(response.status).to eq(400)
    expect(@office_files).to be_empty
  end

  it "accepts an independently recorded own upload receipt for a deduplicated file" do
    upload = native_upload(owner: other_user)
    UserUpload.create!(user_id: user.id, upload_id: upload.id)
    transfer(upload)
    expect(response.status).to eq(200)
    expect(upload.reload.user_id).to eq(other_user.id)
  end

  it "accepts a newly uploaded private source with its own receipt without relaxing post access checks" do
    upload = native_upload
    upload.update!(secure: true)
    transfer(upload)
    expect(response.status).to eq(200)
    expect(upload.reload.secure).to eq(true)
  end

  it "keeps verified replay stable after collaborative edits and rejects a changed password" do
    upload = native_upload
    transfer(upload, share_password: "synthetic-private")
    expect(response.status).to eq(200)
    original = response.parsed_body
    expect(original["has_password"]).to eq(true)
    expect(original["url"]).to include("/s/")
    operation = DiscourseNextcloudOffice::Operation.find_by!(user: user)
    @office_files[operation.target_path] = "Edited remotely after initial verification"
    transfer(upload, share_password: "synthetic-private")
    expect(response.parsed_body).to eq(original)
    expect(@office_share_id).to eq(1)
    transfer(upload, share_password: "changed-password")
    expect(response.status).to eq(409)
    expect(@office_share_id).to eq(1)
    expect(@office_files.fetch(operation.target_path)).to eq(
      "Edited remotely after initial verification",
    )
  end

  it "keeps the source and creates no share when remote bytes cannot be verified" do
    upload = native_upload
    stub_request(:get, %r{\Ahttps://cloud\.example\.com/remote.php/dav/}).to_return(
      status: 200,
      body: "wrong bytes",
    )
    transfer(upload)
    expect(response.status).to eq(502)
    expect(@office_shares).to be_empty
    expect(upload.reload).to be_persisted
    expect(DiscourseNextcloudOffice::Operation.find_by!(user: user).content_verified_at).to be_nil
  end

  it "refuses a disallowed extension and an oversized source before a remote write" do
    upload = native_upload
    SiteSetting.authorized_extensions = "png"
    transfer(upload)
    expect(response.status).to eq(415)
    SiteSetting.authorized_extensions = "docx"
    SiteSetting.nextcloud_office_max_file_size_mb = 1
    upload.update!(filesize: 1.megabyte + 1)
    transfer(upload)
    expect(response.status).to eq(413)
    expect(@office_files).to be_empty
  end

  it "requires a browser session" do
    upload = native_upload
    reset!
    transfer(upload)
    expect(response.status).to eq(403)
    expect(@office_files).to be_empty
  end

  it "does not disclose a private post attachment after its access has been lost" do
    upload = native_upload
    topic = Fabricate(:private_message_topic, user: other_user)
    source_post = Fabricate(:post, topic: topic, user: other_user)
    upload.update!(secure: true, access_control_post_id: source_post.id)
    transfer(upload)
    expect(response.status).to eq(404)
    expect(@office_files).to be_empty
  end

  it "refuses an inactive account before transfer" do
    upload = native_upload
    user.update!(active: false)
    transfer(upload)
    expect(response.status).to eq(403)
    expect(@office_files).to be_empty
  end

  it "rejects API keys even when they belong to the upload owner" do
    upload = native_upload
    api_key = Fabricate(:api_key, user: user)
    reset!
    post "/nextcloud-office/upload-transfers.json",
         params: {
           upload_id: upload.id.to_s,
           destination: "nextcloud",
           file_name: "Native.docx",
           file_type: "docx",
           operation_key: "api-upload",
         },
         headers: {
           "Api-Key" => api_key.key,
           "Api-Username" => user.username,
         },
         as: :json
    expect(response.status).to eq(403)
    expect(response.parsed_body["error_code"]).to eq("session_required")
    expect(@office_files).to be_empty
  end

  it "rejects a native upload containing an invalid Office package" do
    path = build_office_package({ "unrelated.txt" => "Not an Office document" })
    upload = File.open(path) { |file| UploadCreator.new(file, "Invalid.docx").create_for(user.id) }
    expect(upload).to be_persisted
    transfer(upload)
    expect(response.status).to eq(415)
    expect(@office_files).to be_empty
    expect(upload.reload).to be_persisted
  end

  it "recovers a committed PUT timeout without uploading the source again" do
    upload = native_upload
    calls = 0
    stub_request(:put, %r{/remote.php/dav/files/office-service/}).to_return do |request|
      calls += 1
      path =
        URI::DEFAULT_PARSER.unescape(
          request.uri.path.delete_prefix("/remote.php/dav/files/office-service"),
        )
      @office_files[path] = request.body
      raise Net::ReadTimeout, "synthetic lost response"
    end
    transfer(upload)
    expect(response.status).to eq(502)
    transfer(upload)
    expect(response.status).to eq(200)
    expect(calls).to eq(1)
    expect(@office_share_id).to eq(1)
    expect(
      DiscourseNextcloudOffice::Operation.find_by!(user: user).content_verified_at,
    ).to be_present
    expect(upload.reload).to be_persisted
  end

  it "retries a share failure without overwriting a verified collaborative file" do
    upload = native_upload
    @office_share_failures = 1
    transfer(upload)
    expect(response.status).to eq(502)
    operation = DiscourseNextcloudOffice::Operation.find_by!(user: user)
    expect(operation.content_verified_at).to be_present
    @office_files[operation.target_path] = "Collaborative edit before share retry"
    transfer(upload)
    expect(response.status).to eq(200)
    expect(@office_files.fetch(operation.target_path)).to eq(
      "Collaborative edit before share retry",
    )
    expect(@office_share_id).to eq(1)
    expect(a_request(:put, %r{/remote.php/dav/files/office-service/})).to have_been_made.once
  end

  it "withholds success when Nextcloud drops a requested password without exposing secrets" do
    upload = native_upload
    password = "synthetic-required-password"
    rejected_url = "https://cloud.example.com/s/RejectedSyntheticToken"
    stub_request(:post, %r{/ocs/v2.php/apps/files_sharing/api/v1/shares}).to_return do |request|
      fields = URI.decode_www_form(request.body).to_h
      {
        status: 200,
        body:
          office_ocs_envelope(
            {
              "id" => "42",
              "path" => fields.fetch("path"),
              "uid_owner" => "office-service",
              "item_type" => "file",
              "share_type" => 3,
              "permissions" => 3,
              "password" => nil,
              "token" => "RejectedSyntheticToken",
              "url" => rejected_url,
            },
          ),
      }
    end
    logger = track_log_messages { transfer(upload, share_password: password) }
    expect(response.status).to eq(502)
    expect(response.body).not_to include(password, rejected_url)
    messages = logger.debugs + logger.infos + logger.warnings + logger.errors + logger.fatals
    expect(messages).to all(
      satisfy do |message|
        !message.to_s.include?(password) && !message.to_s.include?(rejected_url)
      end,
    )
    operation = DiscourseNextcloudOffice::Operation.find_by!(user: user)
    expect(operation.encrypted_result).to be_nil
    expect(operation.attributes.to_json).not_to include(password, rejected_url)
    expect(upload.reload).to be_persisted
    expect(a_request(:delete, /.*/)).not_to have_been_made
  end

  it "rejects a conflicting declared format and structured identifiers" do
    upload = native_upload
    transfer(upload, file_type: "xlsx", file_name: "Other.xlsx")
    expect(response.status).to eq(415)
    transfer(upload, upload_id: [upload.id.to_s])
    expect(response.status).to eq(400)
    expect(@office_files).to be_empty
  end

  describe "CSRF" do
    before { ActionController::Base.allow_forgery_protection = true }
    after { ActionController::Base.allow_forgery_protection = false }

    it "rejects a session request without its token" do
      upload = native_upload
      transfer(upload)
      expect(response.status).to eq(403)
      expect(response.parsed_body["error_code"]).to eq("csrf_failed")
      expect(@office_files).to be_empty
    end
  end
end
