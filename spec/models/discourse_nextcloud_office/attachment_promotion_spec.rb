# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::AttachmentPromotion do
  before do
    enable_current_plugin
    SiteSetting.authorized_extensions = "docx"
  end

  fab!(:post)
  fab!(:user)
  fab!(:other_user, :user)
  let!(:upload) do
    Fabricate(
      :upload,
      user: user,
      original_filename: "Plan.docx",
      extension: "docx",
      sha1: SecureRandom.hex(20),
    )
  end

  let(:selector) { "a" * 64 }
  let(:sha1) { upload.sha1 }

  def claim(user: self.user, operation_key: "promotion-1", selector: self.selector)
    described_class.claim!(
      post: post,
      upload: upload,
      reference_selector: selector,
      source_sha1: upload.reload.sha1,
      user: user,
      operation_key: operation_key,
    )
  end

  it "binds one reference independently of the acting author or staff member" do
    author_claim = claim
    staff_claim = claim(user: other_user)

    expect(staff_claim.id).to eq(author_claim.id)
    expect(described_class.count).to eq(1)
    expect(author_claim.initiated_by_user).to eq(user)
  end

  it "enforces reference uniqueness in the database, not just Ruby validation" do
    claim

    expect {
      begin
        claim(user: other_user)
      rescue StandardError
        nil
      end
    }.not_to change { described_class.count }

    duplicate =
      described_class.new(
        post: post,
        upload: upload,
        initiated_by_user: other_user,
        reference_selector: selector,
        source_sha1: sha1,
        operation_key: "promotion-2",
      )
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "rejects a different source digest for the same reference" do
    claim
    upload.update_columns(sha1: "b" * 40)

    expect { claim(user: other_user) }.to raise_error(
      DiscourseNextcloudOffice::RequestError,
    ) { |error| expect(error.error_code).to eq("promotion_conflict") }
  end

  it "keeps a protected result readable after the operation journal is purged" do
    promotion = claim
    result = {
      "success" => true,
      "url" => "https://cloud.example.com/s/StoredPromotion",
      "file_name" => "Plan.docx",
      "file_type" => "docx",
      "has_password" => false,
    }
    promotion.mark_remote_verified!(result)
    promotion.mark_applied!(1)
    DiscourseNextcloudOffice::Operation.delete_all

    stored = described_class.find(promotion.id)
    expect(stored.state).to eq("applied")
    expect(stored.post_version).to eq(1)
    expect(stored.result).to eq(result)
    expect(stored.encrypted_result).not_to include("StoredPromotion")
  end

  it "never stores passwords or document bytes" do
    columns = described_class.column_names
    expect(columns).not_to include("share_password", "password", "file", "document")
    expect(columns).to contain_exactly(
      "id",
      "post_id",
      "upload_id",
      "initiated_by_user_id",
      "reference_selector",
      "source_sha1",
      "operation_key",
      "state",
      "encrypted_result",
      "error_code",
      "remote_verified_at",
      "applied_at",
      "post_version",
      "created_at",
      "updated_at",
    )
  end

  it "refuses to replace a verified result with a different one or regress an applied reference" do
    promotion = claim
    promotion.mark_remote_verified!("url" => "https://cloud.example.com/s/One")

    expect {
      promotion.mark_remote_verified!("url" => "https://cloud.example.com/s/Two")
    }.to raise_error(DiscourseNextcloudOffice::RequestError)

    promotion.mark_applied!(1)
    expect {
      promotion.mark_remote_verified!("url" => "https://cloud.example.com/s/One")
    }.to raise_error(DiscourseNextcloudOffice::RequestError)
  end

  it "removes the binding when its post is deleted but keeps unrelated rows" do
    other_post = Fabricate(:post)
    claim
    described_class.claim!(
      post: other_post,
      upload: upload,
      reference_selector: selector,
      source_sha1: sha1,
      user: user,
      operation_key: "promotion-other",
    )

    post.destroy!

    expect(described_class.pluck(:post_id)).to contain_exactly(other_post.id)
  end
end
