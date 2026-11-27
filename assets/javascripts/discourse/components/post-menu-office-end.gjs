import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import { fetchCollaborations } from "../lib/office-collaboration-end.js";
import NextcloudOfficeEnd from "./modal/nextcloud-office-end.gjs";

export default class PostMenuOfficeEnd extends Component {
  @service dialog;
  @service modal;

  @action
  async open() {
    const post = this.args.post;
    try {
      const data = await fetchCollaborations(post.id);
      if (!data.collaborations?.length) {
        this.dialog.alert(i18n("nextcloud_office.end.none"));
        return;
      }
      this.modal.show(NextcloudOfficeEnd, {
        model: { post, inventory: data },
      });
    } catch {
      this.dialog.alert(i18n("nextcloud_office.end.load_failed"));
    }
  }

  <template>
    <DButton
      class="post-action-menu__nextcloud-office-end"
      ...attributes
      @action={{this.open}}
      @ariaLabel="nextcloud_office.end.menu_title"
      @icon="cloud-arrow-down"
      @title="nextcloud_office.end.menu_title"
    />
  </template>
}
