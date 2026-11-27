# frozen_string_literal: true

module ::DiscourseNextcloudOffice
  class CloudActionPolicy
    def initialize(user, guardian: Guardian.new(user))
      @user = user
      @guardian = guardian
    end

    def can_reply?(topic)
      restricted_topic_allowed?(topic) && @guardian.can_create?(Post, topic)
    end

    def can_modify_post?(post, topic: post&.topic)
      return false unless @user && post

      eligible =
        if SiteSetting.nextcloud_office_category_moderators_only
          !post.deleted_at && restricted_topic_allowed?(topic) && @guardian.can_see?(topic)
        else
          post.user_id == @user.id || @user.staff?
        end

      eligible && @guardian.can_see?(post) && @guardian.can_edit_post?(post)
    end

    private

    def restricted_topic_allowed?(topic)
      return false unless @user&.active? && !@user.suspended?
      return false unless topic && !topic.deleted_at && !topic.private_message?
      return false if topic.shared_draft

      category = topic.category
      category.present? && (@user.admin? || @guardian.is_category_group_moderator?(category))
    end
  end
end
