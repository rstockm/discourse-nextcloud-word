import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";

export default <template>
  <DModal
    class="nextcloud-office-last-result"
    @closeModal={{@closeModal}}
    @title={{i18n "nextcloud_office.last_result"}}
  >
    <:body>
      {{#if @model.result}}
        <p>{{i18n "nextcloud_office.ready"}}</p>
        <a href={{@model.result.url}} rel="noopener noreferrer" target="_blank">
          {{@model.result.file_name}}
        </a>
      {{else}}
        <p>{{i18n "nextcloud_office.last_result_empty"}}</p>
      {{/if}}
    </:body>
    <:footer>
      <DButton @action={{@closeModal}} @label="close" />
    </:footer>
  </DModal>
</template>
