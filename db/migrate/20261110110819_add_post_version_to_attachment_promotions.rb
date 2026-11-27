# frozen_string_literal: true

class AddPostVersionToAttachmentPromotions < ActiveRecord::Migration[8.1]
  def change
    add_column :nextcloud_office_attachment_promotions, :post_version, :integer
  end
end
