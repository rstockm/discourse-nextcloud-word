import { ajax } from "discourse/lib/ajax";

export function fetchPromotableAttachments(postId) {
  return ajax(`/nextcloud-office/posts/${postId}/office-attachments`, {
    type: "GET",
  });
}

export function promoteAttachment(postId, data) {
  return ajax(`/nextcloud-office/posts/${postId}/attachment-promotions`, {
    type: "POST",
    data,
  });
}
