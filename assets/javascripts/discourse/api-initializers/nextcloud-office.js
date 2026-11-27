import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";
import OfficeDocument from "discourse/plugins/discourse-nextcloud-office/discourse/components/modal/nextcloud-office-document";
import OfficeLastResult from "../components/modal/nextcloud-office-last-result.gjs";
import PostMenuOfficeEnd from "../components/post-menu-office-end.gjs";
import PostMenuOfficePromotion from "../components/post-menu-office-promotion.gjs";
import {
  composerTarget,
  sameComposerTarget,
} from "../lib/office-composer-target.js";
import { suggestedFileName } from "../lib/office-file-name.js";
import OfficeUploadObserver from "../lib/office-upload-observer.js";

const CREATE_TYPES = ["docx", "xlsx", "pptx"];

export default apiInitializer((api) => {
  const settings = api.container.lookup("service:site-settings");
  if (!settings.nextcloud_office_enabled || !api.getCurrentUser()) {
    return;
  }
  const modal = api.container.lookup("service:modal");
  const composer = api.container.lookup("service:composer");
  const office = api.container.lookup("service:nextcloud-office");
  const choices = api.container.lookup("service:office-upload-choices");
  office.start();

  for (const fileType of CREATE_TYPES) {
    api.addComposerToolbarPopupMenuOption({
      name: `nextcloud-office-${fileType}`,
      icon: "file",
      label: `nextcloud_office.${fileType}`,
      condition: () => office.canUseComposer(composer.model),
      action: (toolbarEvent) => {
        if (!office.canUseComposer(composer.model)) {
          return;
        }
        const target = settings.nextcloud_office_category_moderators_only
          ? composerTarget(composer.model)
          : null;
        const pending =
          office.pendingOperation?.fileType === fileType &&
          sameComposerTarget(office.pendingOperation.target, target)
            ? office.pendingOperation
            : null;
        modal.show(OfficeDocument, {
          model: {
            fileType,
            fileName:
              pending?.fileName ||
              suggestedFileName(
                composer.model,
                fileType,
                i18n("nextcloud_office.default_name")
              ),
            operationKey: pending?.operationKey,
            target,
            toolbarEvent,
          },
        });
      },
    });
  }

  api.addComposerToolbarPopupMenuOption({
    name: "nextcloud-office-last-result",
    icon: "file",
    label: "nextcloud_office.last_result",
    action: () =>
      modal.show(OfficeLastResult, { model: { result: office.lastResult } }),
  });

  api.addComposerToolbarPopupMenuOption({
    name: "nextcloud-office-upload-history",
    icon: "file",
    label: "nextcloud_office.destination.history",
    action: () => choices.openHistory(),
  });

  choices.start();
  api.addComposerUploadPreProcessor(
    OfficeUploadObserver,
    ({ composerModel }) => ({
      composerModel,
      onResponse: choices.received,
    })
  );

  api.addTrackedPostProperties(
    "nextcloud_office_promotable",
    "nextcloud_office_collaboration_active"
  );

  api.registerValueTransformer(
    "post-menu-buttons",
    ({ value: dag, context: { post, collapsedButtons } }) => {
      const user = api.getCurrentUser();
      const authorized =
        user &&
        post &&
        !post.deleted_at &&
        (settings.nextcloud_office_category_moderators_only ||
          (post.can_edit && (post.user_id === user.id || user.staff)));
      if (!authorized) {
        return;
      }
      if (post.nextcloud_office_promotable) {
        dag.add("nextcloud-office-promotion", PostMenuOfficePromotion);
        collapsedButtons.hide("nextcloud-office-promotion");
      }
      if (post.nextcloud_office_collaboration_active) {
        dag.add("nextcloud-office-end", PostMenuOfficeEnd);
        collapsedButtons.hide("nextcloud-office-end");
      }
    }
  );
});
