# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::CollaborationRestore do
  fab!(:post)

  let(:url) { "https://cloud.example.com/s/ShareToken2" }
  let(:url_digest) { DiscourseNextcloudOffice::OfficeUrl.digest(url) }

  before { enable_current_plugin }

  def create_row
    described_class.create!(
      post: post,
      url_digest: url_digest,
      encrypted_url: described_class.encrypt(url),
      state: "uploaded",
    )
  end

  it "stores the URL encrypted and decrypts it for the import" do
    row = create_row

    expect(row.encrypted_url).not_to include("ShareToken2")
    expect(row.url).to eq(url)
    expect(row.url_digest).to eq(url_digest)
  end

  it "keeps at most one row per post and URL" do
    create_row

    expect { create_row }.to raise_error(ActiveRecord::RecordInvalid)
    expect(described_class.where(post_id: post.id).count).to eq(1)
  end

  it "removes the row when the post is deleted" do
    create_row
    post.destroy!

    expect(described_class.where(post_id: post.id)).to be_empty
  end
end
