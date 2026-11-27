# frozen_string_literal: true

RSpec.describe DiscourseNextcloudOffice::CloudActionPolicy do
  fab!(:admin)
  fab!(:moderator)
  fab!(:author) { Fabricate(:user, trust_level: 1) }
  fab!(:category_mod, :user)
  fab!(:group)
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category:) }
  fab!(:post) { Fabricate(:post, topic:, user: author) }

  before do
    SiteSetting.enable_category_group_moderation = true
    SiteSetting.nextcloud_office_category_moderators_only = true
    Fabricate(:category_moderation_group, category:, group:)
    group.add(category_mod)
  end

  it "allows the category moderator and global admin to act on a visible topic and post" do
    [category_mod, admin].each do |user|
      policy = described_class.new(user)
      expect(policy.can_reply?(topic)).to eq(true)
      expect(policy.can_modify_post?(post)).to eq(true)
    end
  end

  it "does not treat authorship or global moderation as category moderation" do
    [author, moderator].each do |user|
      policy = described_class.new(user)
      expect(policy.can_reply?(topic)).to eq(false)
      expect(policy.can_modify_post?(post)).to eq(false)
    end
  end

  it "looks at the actual category after a topic moves" do
    topic.update!(category: Fabricate(:category))

    expect(described_class.new(category_mod).can_modify_post?(post.reload)).to eq(false)
  end

  it "preserves native visibility and reply permissions" do
    category.set_permissions(Fabricate(:group) => :full)
    category.save!

    policy = described_class.new(category_mod)
    expect(policy.can_reply?(topic.reload)).to eq(false)
    expect(policy.can_modify_post?(post.reload)).to eq(false)
  end

  it "does not ignore secure topic visibility for a global admin" do
    SiteSetting.suppress_secured_categories_from_admin = true
    category.set_permissions(Fabricate(:group) => :full)
    category.save!

    policy = described_class.new(admin)
    expect(policy.can_reply?(topic.reload)).to eq(false)
    expect(policy.can_modify_post?(post.reload)).to eq(false)
  end

  it "does not authorize a missing topic or personal message even for an admin" do
    message = Fabricate(:private_message_topic, user: admin)

    policy = described_class.new(admin)
    expect(policy.can_reply?(nil)).to eq(false)
    expect(policy.can_reply?(message)).to eq(false)
  end

  it "keeps only the admin role when Discourse group moderation is disabled later" do
    SiteSetting.enable_category_group_moderation = false

    expect(described_class.new(admin).can_modify_post?(post)).to eq(true)
    expect(described_class.new(category_mod).can_modify_post?(post)).to eq(false)
  end

  it "keeps the existing post role rules when the plugin setting is off" do
    SiteSetting.nextcloud_office_category_moderators_only = false

    expect(described_class.new(author).can_modify_post?(post)).to eq(true)
    expect(described_class.new(moderator).can_modify_post?(post)).to eq(true)
    expect(described_class.new(category_mod).can_modify_post?(post)).to eq(false)
  end
end
