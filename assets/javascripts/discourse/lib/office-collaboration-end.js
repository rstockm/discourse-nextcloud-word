import { ajax } from "discourse/lib/ajax";

export function fetchCollaborations(postId) {
  return ajax(`/nextcloud-office/posts/${postId}/office-collaborations`, {
    type: "GET",
  });
}

export function endCollaboration(postId, data) {
  return ajax(
    `/nextcloud-office/posts/${postId}/office-collaboration-endings`,
    {
      type: "POST",
      data,
    }
  );
}
