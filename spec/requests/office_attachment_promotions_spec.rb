# frozen_string_literal: true

require "digest"

RSpec.describe "Office attachment promotions" do
  include OfficePackageHelpers
  include OfficeNextcloudHelpers

  fab!(:author) { Fabricate(:user, trust_level: 1) }
  fab!(:other_user) { Fabricate(:user, trust_level: 1) }
  fab!(:admin)

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.nextcloud_office_username = "office-service"
    SiteSetting.nextcloud_office_app_password = "synthetic-app-password"
    SiteSetting.authorized_extensions = "docx|xlsx|pptx|odt|ods|odp|pdf"
    stub_office_nextcloud
    sign_in(author)
  end

  after { cleanup_office_packages }

  def native_upload(format = "docx", owner: author)
    File.open(office_fixture_path("upload.#{format}")) do |file|
      UploadCreator.new(file, "Plan.#{format}").create_for(owner.id)
    end
  end

  def reference(upload)
    "[#{upload.original_filename}|attachment](#{upload.short_url}) (32 Bytes)"
  end

  def publish(upload, before_text: "Keep before.", after_text: "Keep after.", extra: nil)
    raw = "#{before_text}\n\n#{reference(upload)}\n\n#{after_text}"
    raw = "#{raw}\n\n#{extra}" if extra
    post = Fabricate(:post, user: author, raw: raw)
    post.link_post_uploads
    post.reload
  end

  def inventory(post)
    get "/nextcloud-office/posts/#{post.id}/office-attachments.json"
  end

  def entries_for(post)
    inventory(post)
    response.parsed_body["attachments"]
  end

  def promote(post, upload, selector, overrides = {})
    post "/nextcloud-office/posts/#{post.id}/attachment-promotions.json",
         params: {
           upload_id: upload.id.to_s,
           destination: "nextcloud",
           reference_selector: selector,
           expected_version: post.version,
           expected_raw_digest: Digest::SHA256.hexdigest(post.raw),
           file_name: upload.original_filename,
           file_type: upload.extension,
           operation_key: "promote-#{upload.id}",
         }.merge(overrides),
         as: :json
  end

  context "when cloud actions are restricted to category moderators and admins" do
    fab!(:global_moderator, :moderator)
    fab!(:category)
    fab!(:group)

    before do
      SiteSetting.enable_category_group_moderation = true
      SiteSetting.nextcloud_office_category_moderators_only = true
      Fabricate(:category_moderation_group, category:, group:)
      group.add(other_user)
    end

    def publish_in_category(upload)
      article = publish(upload)
      article.topic.update!(category:)
      article.reload
    end

    it "does not expose or promote an attachment for a global moderator without the category role" do
      upload = native_upload
      article = publish_in_category(upload)
      sign_in(admin)
      inventory(article)
      authorized = response.parsed_body

      sign_in(global_moderator)
      inventory(article)
      expect(response.status).to eq(404)
      promote(article, upload, authorized["attachments"].first["selector"])
      expect(response.status).to eq(404)
      expect(@office_files).to be_empty
    end

    it "binds the operation to its post while a category moderator can promote a foreign attachment" do
      upload = native_upload
      article = publish_in_category(upload)
      different = publish_in_category(upload)
      sign_in(other_user)
      inventory(article)
      authorized = response.parsed_body
      selector = entries_for(different).first["selector"]

      promote(different, upload, selector, operation_key: authorized.fetch("operation_key"))
      expect(response.status).to eq(409)
      expect(@office_files).to be_empty

      promote(
        article,
        upload,
        authorized["attachments"].first["selector"],
        operation_key: authorized.fetch("operation_key"),
      )
      expect(response.status).to eq(200), response.body
      expect(article.reload.raw).to include(response.parsed_body["url"])
      expect(different.reload.raw).to include(upload.short_url)
      expect(@office_files.size).to eq(1)
    end
  end

  it "lists office references only for the author and staff" do
    upload = native_upload
    post = publish(upload)

    inventory(post)
    expect(response.status).to eq(200)
    expect(response.parsed_body["attachments"].size).to eq(1)
    entry = response.parsed_body["attachments"].first
    expect(entry["upload_id"]).to eq(upload.id)
    expect(entry["occurrence"]).to eq(1)
    expect(entry["selector"]).to match(/\A[0-9a-f]{64}\z/)
    expect(response.parsed_body["raw_digest"]).to eq(Digest::SHA256.hexdigest(post.raw))

    sign_in(other_user)
    inventory(post)
    expect(response.status).to eq(404)

    sign_in(admin)
    inventory(post)
    expect(response.status).to eq(200)
  end

  it "advertises the post action only for a promotable office attachment and its editor" do
    upload = native_upload
    post = publish(upload)
    plain = Fabricate(:post, user: author, raw: "No attachment here.")

    serialized_flag =
      lambda do |post_id|
        get "/posts/#{post_id}.json"
        response.parsed_body["nextcloud_office_promotable"]
      end

    expect(serialized_flag.call(post.id)).to eq(true)
    expect(serialized_flag.call(plain.id)).to eq(false)

    sign_in(other_user)
    expect(serialized_flag.call(post.id)).to eq(false)
  end

  it "replaces only the selected reference with a standalone URL and one regular revision" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    previous_version = post.version

    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(response.parsed_body["promotion_state"]).to eq("applied")
    expect(response.parsed_body["url"]).to start_with("https://cloud.example.com/")
    post.reload
    expect(post.version).to eq(previous_version + 1)
    expect(post.raw).to include("Keep before.", "Keep after.")
    expect(post.raw).not_to include(upload.short_url)
    expect(post.raw).to match(%r{Keep before\.\n\nhttps://cloud\.example\.com/\S+\n\nKeep after\.})
    expect(post.last_editor_id).to eq(author.id)
    expect(post.revisions.order(:id).last.modifications["edit_reason"].last).to eq(
      I18n.t("nextcloud_office.promotion.edit_reason"),
    )
    expect(@office_files.size).to eq(1)
    expect(upload.reload).to be_persisted
    expect(a_request(:delete, /.*/)).not_to have_been_made
  end

  it "applies the same promotion through a staff member without a second copy" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    promote(post, upload, selector)
    first = response.parsed_body
    expect(first["promotion_state"]).to eq("applied")

    sign_in(admin)
    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(response.parsed_body["url"]).to eq(first["url"])
    expect(response.parsed_body["promotion_state"]).to eq("applied")
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
    expect(post.reload.version).to eq(first["post_version"])
  end

  it "distinguishes two identical references and leaves the other occurrence untouched" do
    upload = native_upload
    post = publish(upload, extra: reference(upload))
    entries = entries_for(post)
    expect(entries.map { |entry| entry["occurrence"] }).to eq([1, 2])

    promote(post, upload, entries.last["selector"])

    expect(response.status).to eq(200)
    post.reload
    expect(post.raw.scan(upload.short_url).size).to eq(1)
    expect(post.raw.scan("https://cloud.example.com/").size).to eq(1)
    expect(post.raw.index(upload.short_url)).to be < post.raw.index("https://cloud.example.com/")
  end

  it "refuses foreign, unknown and non-office attachments without a remote mutation" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]

    sign_in(other_user)
    promote(post, upload, selector)
    expect(response.status).to eq(404)
    expect(post.reload.raw).to include(upload.short_url)

    sign_in(author)
    promote(post, upload, "f" * 64)
    expect(response.status).to eq(404)

    other = native_upload("xlsx")
    promote(post, other, selector)
    expect(response.status).to eq(404)
    expect(@office_files).to be_empty
    expect(a_request(:any, /cloud\.example\.com/)).not_to have_been_made
  end

  it "applies a verified copy after a concurrent edit conflict without uploading it again" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    original_raw = post.raw
    result = {
      "success" => true,
      "operation_key" => "promote-#{upload.id}",
      "url" => "https://cloud.example.com/s/StoredConflictResult",
      "file_name" => upload.original_filename,
      "file_type" => upload.extension,
      "has_password" => false,
    }
    promotion =
      DiscourseNextcloudOffice::AttachmentPromotion.claim!(
        post: post,
        upload: upload,
        reference_selector: selector,
        source_sha1: upload.sha1,
        user: author,
        operation_key: "promote-#{upload.id}",
      )
    promotion.mark_remote_verified!(result)
    expected_version = post.version
    expected_digest = Digest::SHA256.hexdigest(post.raw)
    post.update_columns(raw: "#{post.raw}\n\nConcurrent edit.", version: post.version + 1)

    promote(
      post,
      upload,
      selector,
      expected_version: expected_version,
      expected_raw_digest: expected_digest,
    )

    expect(response.status).to eq(409)
    expect(response.parsed_body["error_code"]).to eq("post_changed")
    expect(post.reload.raw).to eq("#{original_raw}\n\nConcurrent edit.")
    expect(promotion.reload.state).to eq("remote_verified")
    expect(promotion.result).to eq(result)
    expect(a_request(:put, /remote\.php/)).not_to have_been_made
    expect(a_request(:delete, /.*/)).not_to have_been_made

    post.update_columns(raw: original_raw, version: post.version + 1)
    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(response.parsed_body["url"]).to eq(result["url"])
    expect(post.reload.raw).to include(result["url"])
    expect(post.raw).not_to include(upload.short_url)
    expect(a_request(:put, /remote\.php/)).not_to have_been_made
  end

  it "reactivates a finished promotion whose URL is gone instead of returning a dead link" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    stale_url = "https://cloud.example.com/s/StaleOldToken"
    promotion =
      DiscourseNextcloudOffice::AttachmentPromotion.claim!(
        post: post,
        upload: upload,
        reference_selector: selector,
        source_sha1: upload.sha1,
        user: author,
        operation_key: "stale-old",
      )
    promotion.mark_remote_verified!(
      {
        "success" => true,
        "operation_key" => "stale-old",
        "url" => stale_url,
        "file_name" => "Plan.docx",
        "file_type" => "docx",
        "has_password" => false,
      },
    )
    promotion.mark_applied!(1)

    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(response.parsed_body["url"]).not_to eq(stale_url)
    expect(post.reload.raw).to include(response.parsed_body["url"])
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
    expect(promotion.reload.operation_key).to eq("promote-#{upload.id}")
    expect(promotion.state).to eq("applied")
  end

  it "returns the stored result on replay without another upload, share or revision" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    promote(post, upload, selector)
    first = response.parsed_body
    version = post.reload.version

    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(response.parsed_body["url"]).to eq(first["url"])
    expect(post.reload.version).to eq(version)
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
  end

  it "reuses an applied promotion after the post link moved to the canonical form" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    promote(post, upload, selector)
    first = response.parsed_body
    version = post.reload.version
    token = DiscourseNextcloudOffice::OfficeUrl.token_for(
      first["url"],
      base_url: SiteSetting.nextcloud_office_base_url,
    )
    direct_url =
      "https://cloud.example.com/index.php/apps/richdocuments/public?shareToken=#{token}"
    promotion = DiscourseNextcloudOffice::AttachmentPromotion.find_by!(post_id: post.id)
    promotion.update_columns(
      encrypted_result:
        DiscourseNextcloudOffice::AttachmentPromotion.encrypt(
          promotion.result.merge("url" => direct_url),
        ),
    )

    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(response.parsed_body["url"]).to eq(direct_url)
    expect(post.reload.version).to eq(version)
    expect(@office_files.size).to eq(1)
    expect(@office_share_id).to eq(1)
  end

  it "hides a deleted post and rejects a structured selector" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    promote(post, upload, selector, reference_selector: [selector])
    expect(response.status).to eq(400)

    post.destroy!
    promote(post, upload, selector)
    expect(response.status).to eq(404)
    expect(@office_files).to be_empty
  end

  it "allows a moderator but not another wiki editor" do
    upload = native_upload
    post = publish(upload)
    post.update!(wiki: true)
    selector = entries_for(post).first["selector"]

    sign_in(other_user)
    inventory(post)
    expect(response.status).to eq(404)
    promote(post, upload, selector)
    expect(response.status).to eq(404)

    moderator = Fabricate(:moderator)
    sign_in(moderator)
    inventory(post)
    expect(response.status).to eq(200)
    promote(post, upload, selector)
    expect(response.status).to eq(200)
    expect(post.reload.last_editor_id).to eq(moderator.id)
  end

  it "rejects the author after the edit time limit has passed" do
    upload = native_upload
    post = publish(upload)
    selector = entries_for(post).first["selector"]
    SiteSetting.post_edit_time_limit = 1
    post.update_columns(created_at: 2.hours.ago, updated_at: 2.hours.ago)

    promote(post, upload, selector)

    expect(response.status).to eq(404)
    expect(post.reload.raw).to include(upload.short_url)
    expect(@office_files).to be_empty
  end

  it "keeps other posts and existing revisions untouched" do
    upload = native_upload
    post = publish(upload)
    other_post = Fabricate(:post, user: author, raw: "Unrelated text.\n\n#{reference(upload)}")
    other_post.link_post_uploads
    selector = entries_for(post).first["selector"]
    versions_before = post.revisions.order(:id).pluck(:id, :modifications)

    promote(post, upload, selector)

    expect(response.status).to eq(200)
    expect(other_post.reload.raw).to include("Unrelated text.", upload.short_url)
    revisions_after = post.reload.revisions.order(:id).pluck(:id, :modifications)
    expect(revisions_after.first(versions_before.size)).to eq(versions_before)
    expect(post.topic.posts.count).to eq(1)
    expect(UploadReference.where(target: post, upload: upload)).to be_empty
    expect(UploadReference.where(target: other_post, upload: upload)).to exist
    expect(upload.reload).to be_persisted
  end
end
