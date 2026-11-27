import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { action } from "@ember/object";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";

export default class NextcloudOfficeUploadHistory extends Component {
  @action
  select(entry) {
    this.args.closeModal();
    this.args.model.select(entry);
  }

  <template>
    <DModal
      class="nextcloud-office-upload-history"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.destination.history"}}
    >
      <:body>
        <p>{{i18n "nextcloud_office.destination.history_notice"}}</p>
        {{#if @model.choices.overflow}}
          <p role="status">{{i18n "nextcloud_office.destination.overflow"}}</p>
        {{/if}}
        {{#if @model.choices.entries.length}}
          <ul>
            {{#each @model.choices.entries as |entry|}}
              <li>
                {{#if entry.result}}
                  <a
                    href={{entry.result.url}}
                    rel="noopener noreferrer"
                    target="_blank"
                  >{{entry.result.file_name}}</a>
                {{else}}
                  <DButton
                    @action={{fn this.select entry}}
                    @translatedLabel={{entry.fileName}}
                  />
                {{/if}}
              </li>
            {{/each}}
          </ul>
        {{else}}
          <p>{{i18n "nextcloud_office.destination.history_empty"}}</p>
        {{/if}}
      </:body>
      <:footer>
        <DButton @action={{@closeModal}} @label="close" />
      </:footer>
    </DModal>
  </template>
}
