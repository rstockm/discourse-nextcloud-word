# frozen_string_literal: true

class CreateNextcloudOfficeCollaborationRestores < ActiveRecord::Migration[8.1]
  def change
    create_table :nextcloud_office_collaboration_restores do |t|
      t.bigint :post_id, null: false
      t.string :url_digest, limit: 64, null: false
      t.text :encrypted_url, null: false
      t.text :target_path
      t.text :remote_etag
      t.string :remote_sha256, limit: 64
      t.string :source_kind, null: false, default: "unknown"
      t.string :state, null: false, default: "active"
      t.bigint :restored_upload_id
      t.string :error_code
      t.datetime :restored_at
      t.datetime :remote_deleted_at
      t.timestamps null: false
    end

    add_index :nextcloud_office_collaboration_restores,
              %i[post_id url_digest],
              unique: true,
              name: "idx_office_restores_post_url"
    add_index :nextcloud_office_collaboration_restores,
              %i[state updated_at],
              name: "idx_office_restores_state"
    add_foreign_key :nextcloud_office_collaboration_restores,
                    :posts,
                    on_delete: :cascade,
                    validate: false
  end
end
