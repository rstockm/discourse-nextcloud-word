# frozen_string_literal: true

DiscourseNextcloudOffice::Engine.routes.draw do
  scope defaults: { format: :json } do
    post "documents" => "operations#create_document"
    post "transfers" => "operations#create_transfer"
    post "upload-transfers" => "operations#create_upload_transfer"
    get "composer-access" => "operations#composer_access"
    get "posts/:post_id/office-attachments" => "operations#office_attachments"
    post "posts/:post_id/attachment-promotions" => "operations#create_attachment_promotion"
    get "posts/:post_id/office-collaborations" => "operations#office_collaborations"
    post "posts/:post_id/office-collaboration-endings" => "operations#create_collaboration_ending"
    get "operations/:operation_key" => "operations#show"
  end
end

Discourse::Application.routes.draw do
  mount ::DiscourseNextcloudOffice::Engine, at: "/nextcloud-office"
end
