# frozen_string_literal: true

class CreateNextcloudOfficeAttachmentPromotions < ActiveRecord::Migration[8.1]
  def change
    create_table :nextcloud_office_attachment_promotions do |t|
      t.bigint :post_id, null: false
      t.bigint :upload_id, null: false
      t.bigint :initiated_by_user_id, null: false
      t.string :reference_selector, limit: 64, null: false
      t.string :source_sha1, limit: 40, null: false
      t.string :operation_key, limit: 128, null: false
      t.string :state, null: false, default: "pending"
      t.text :encrypted_result
      t.string :error_code
      t.datetime :remote_verified_at
      t.datetime :applied_at
      t.timestamps null: false
    end

    # The source reference, not the acting author or staff member, identifies a
    # promotion. This keeps a concurrent author/staff retry on one row.
    add_index :nextcloud_office_attachment_promotions,
              %i[post_id upload_id reference_selector],
              unique: true,
              name: "idx_office_promotions_reference"
    add_index :nextcloud_office_attachment_promotions,
              %i[post_id upload_id],
              name: "idx_office_promotions_post_upload"
    add_index :nextcloud_office_attachment_promotions,
              %i[state updated_at],
              name: "idx_office_promotions_state"
    add_foreign_key :nextcloud_office_attachment_promotions,
                    :posts,
                    on_delete: :cascade,
                    validate: false
  end
end
