export function composerTarget(model) {
  if (
    !model ||
    model.creatingTopic ||
    model.creatingSharedDraft ||
    model.privateMessage
  ) {
    return null;
  }

  if (model.editingPost && model.post?.id) {
    return { post_id: model.post.id };
  }
  if (model.replyingToTopic && model.topic?.id) {
    return { topic_id: model.topic.id };
  }
  return null;
}

export function sameComposerTarget(first, second) {
  return (
    first?.post_id === second?.post_id && first?.topic_id === second?.topic_id
  );
}
