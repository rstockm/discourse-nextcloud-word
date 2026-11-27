# frozen_string_literal: true

class AddVerificationToOfficeOperations < ActiveRecord::Migration[8.1]
  def change
    add_column :nextcloud_office_operations, :content_verified_at, :datetime
  end
end
