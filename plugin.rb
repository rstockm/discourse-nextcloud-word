# frozen_string_literal: true

# name: discourse-nextcloud-office
# about: Create and transfer Office documents from the composer to Nextcloud.
# version: 0.1.0
# authors: Ralf Stockmann
# url: https://github.com/rstockm/discourse-nextcloud-word
# required_version: 2026.10.0

enabled_site_setting :nextcloud_office_enabled

register_asset "stylesheets/common/nextcloud-office.scss"

# Never let request/parameter logging capture Office credentials or share
# passwords, even if a future parameter name does not match Rails' defaults.
Rails.application.config.filter_parameters += %i[nextcloud_office_app_password share_password]

module ::DiscourseNextcloudOffice
  PLUGIN_NAME = "discourse-nextcloud-office"
end

require_relative "lib/discourse_nextcloud_office/engine"

after_initialize do
  add_to_serializer(:site, :nextcloud_office_origin) do
    DiscourseNextcloudOffice::Configuration.current.base_url
  end

  TopicView.on_preload do |view|
    user = view.guardian.user
    next if !SiteSetting.nextcloud_office_enabled || user.nil?

    posts = Array(view.posts)
    restricted = SiteSetting.nextcloud_office_category_moderators_only
    if restricted
      policy = DiscourseNextcloudOffice::CloudActionPolicy.new(user, guardian: view.guardian)
      posts = posts.select { |post| policy.can_modify_post?(post, topic: view.topic) }
    elsif !user.staff?
      posts = posts.select { |post| post.user_id == user.id }
    end
    view.set_preloaded_post_data(
      DiscourseNextcloudOffice::PLUGIN_NAME,
      {
        promotable: DiscourseNextcloudOffice::PostAttachmentInventory.promotable_post_ids(posts),
        authorized: restricted ? posts.map(&:id).to_set : nil,
      },
    )
  end

  # Only tell the client to offer the post action when this post has an office
  # attachment and the current user may actually promote it. The endpoint
  # re-checks every rule, so this is visibility, not authorization.
  add_to_serializer(:post, :nextcloud_office_promotable) do
    next false if !SiteSetting.nextcloud_office_enabled
    user = scope.respond_to?(:user) ? scope.user : scope
    next false if user.nil?
    preloaded = topic_view&.preloaded_post_data(DiscourseNextcloudOffice::PLUGIN_NAME)
    if preloaded
      next false if !preloaded[:promotable].include?(object.id)
      preloaded[:authorized].present? ||
        DiscourseNextcloudOffice::AttachmentPromotionService.authorizes?(user, object)
    else
      DiscourseNextcloudOffice::AttachmentPromotionService.authorizes?(user, object) &&
        DiscourseNextcloudOffice::PostAttachmentInventory.promotable?(object)
    end
  end

  add_to_serializer(:post, :nextcloud_office_collaboration_active) do
    next false if !SiteSetting.nextcloud_office_enabled
    user = scope.respond_to?(:user) ? scope.user : scope
    next false if user.nil?
    authorized = topic_view&.preloaded_post_data(DiscourseNextcloudOffice::PLUGIN_NAME)&.dig(:authorized)
    next false unless authorized ? authorized.include?(object.id) : DiscourseNextcloudOffice::AttachmentPromotionService.authorizes?(user, object)

    DiscourseNextcloudOffice::OfficeUrl.extract(
      object.raw.to_s,
      base_url: SiteSetting.nextcloud_office_base_url,
    ).any?
  end
end
