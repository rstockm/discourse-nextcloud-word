import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { fetchPromotableAttachments } from "../lib/office-promotions.js";
import NextcloudOfficePromotion from "./modal/nextcloud-office-promotion.gjs";

export default class PostMenuOfficePromotion extends Component {
  @service dialog;
  @service modal;

  @action
  async open() {
    const post = this.args.post;
    try {
      const data = await fetchPromotableAttachments(post.id);
      if (!data.attachments?.length) {
        this.dialog.alert(i18n("nextcloud_office.promotion.none"));
        return;
      }
      this.modal.show(NextcloudOfficePromotion, {
        model: { post, inventory: data },
      });
    } catch {
      this.dialog.alert(i18n("nextcloud_office.promotion.load_failed"));
    }
  }

  <template>
    <DButton
      class="post-action-menu__nextcloud-office"
      ...attributes
      @action={{this.open}}
      @ariaLabel="nextcloud_office.promotion.menu_title"
      @icon="user-pen"
      @title="nextcloud_office.promotion.menu_title"
    />
  </template>
}
