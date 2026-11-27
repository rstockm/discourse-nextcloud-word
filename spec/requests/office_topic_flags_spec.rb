# frozen_string_literal: true

RSpec.describe TopicsController do
  fab!(:author) { Fabricate(:user, trust_level: 1) }
  fab!(:reader, :user)
  fab!(:staff, :admin)
  fab!(:topic)

  before do
    enable_current_plugin
    SiteSetting.nextcloud_office_base_url = "https://cloud.example.com"
    SiteSetting.authorized_extensions = "jpg|docx"
  end

  def attachment_post(upload, referenced: true)
    raw = referenced ? "An attachment: #{upload.to_markdown}" : "The attachment was removed."
    post = Fabricate(:post, topic: topic, user: author, raw: raw)
    UploadReference.find_or_create_by!(target: post, upload: upload)
    post
  end

  def read_flags(*posts)
    queries =
      track_sql_queries do
        get "/t/#{topic.id}/posts.json", params: { post_ids: posts.map(&:id) }
      end
    expect(response.status).to eq(200)
    flags = response.parsed_body.dig("post_stream", "posts").index_by { |entry| entry["id"] }
    office_queries = queries.count { |sql| sql.include?("LOWER(uploads.extension)") }
    [flags, office_queries]
  end

  describe "#posts" do
    it "batches eligibility and attachment lookup for a category moderator" do
      group = Fabricate(:group, users: [reader])
      Fabricate(:category_moderation_group, category: topic.category, group:)
      SiteSetting.enable_category_group_moderation = true
      SiteSetting.nextcloud_office_category_moderators_only = true
      upload = Fabricate(:upload, user: author, original_filename: "Plan.docx", extension: "docx")
      eligible = attachment_post(upload)
      others = Fabricate.times(4, :post, topic:, user: author)
      sign_in(reader)

      one, one_count = read_flags(eligible)
      many, many_count = read_flags(eligible, *others)

      expect([one_count, many_count]).to eq([1, 1])
      expect(one.fetch(eligible.id)["nextcloud_office_promotable"]).to eq(true)
      expect(many.select { |_id, entry| entry["nextcloud_office_promotable"] }.keys).to eq([eligible.id])
    end

    it "uses one Office lookup for one or twenty posts and only flags current references" do
      upload = Fabricate(:upload, user: author, original_filename: "Plan.docx", extension: "docx")
      eligible = attachment_post(upload)
      unreferenced = attachment_post(upload, referenced: false)
      nextcloud =
        Fabricate(
          :post,
          topic: topic,
          user: author,
          raw: "Office link:\n\nhttps://cloud.example.com/s/Synthetic",
        )
      other_posts = Fabricate.times(17, :post, topic: topic, user: author)
      sign_in(staff)

      single, one_query_count = read_flags(eligible)
      batch, batch_query_count = read_flags(eligible, unreferenced, nextcloud, *other_posts)
      later, later_query_count = read_flags(unreferenced)

      expect([one_query_count, batch_query_count, later_query_count]).to eq([1, 1, 1])
      expect(batch.size).to eq(20)
      expect(single.fetch(eligible.id)["nextcloud_office_promotable"]).to eq(true)
      expect(batch.fetch(eligible.id)["nextcloud_office_promotable"]).to eq(true)
      expect(batch.fetch(unreferenced.id)["nextcloud_office_promotable"]).to eq(false)
      expect(batch.fetch(nextcloud.id)["nextcloud_office_collaboration_active"]).to eq(true)
      expect(later.fetch(unreferenced.id)["nextcloud_office_promotable"]).to eq(false)
    end

    it "preserves author checks, the single-post fallback and disabled behavior" do
      upload = Fabricate(:upload, user: author, original_filename: "Plan.docx", extension: "docx")
      eligible = attachment_post(upload)

      anonymous, anonymous_count = read_flags(eligible)
      expect(anonymous.fetch(eligible.id)["nextcloud_office_promotable"]).to be_falsey
      expect(anonymous_count).to eq(0)

      sign_in(reader)
      foreign, foreign_count = read_flags(eligible)
      expect(foreign.fetch(eligible.id)["nextcloud_office_promotable"]).to be_falsey
      expect(foreign_count).to eq(0)

      sign_in(author)
      author_flags, author_count = read_flags(eligible)
      expect(author_flags.fetch(eligible.id)["nextcloud_office_promotable"]).to eq(true)
      expect(author_count).to eq(1)
      get "/posts/#{eligible.id}.json"
      expect(response.parsed_body["nextcloud_office_promotable"]).to eq(true)

      SiteSetting.nextcloud_office_enabled = false
      disabled, disabled_count = read_flags(eligible)
      expect(disabled.fetch(eligible.id)["nextcloud_office_promotable"]).to be_falsey
      expect(disabled_count).to eq(0)
    end
  end
end
