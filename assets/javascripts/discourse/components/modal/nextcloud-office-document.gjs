import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Form from "discourse/components/form";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import {
  composerTarget,
  sameComposerTarget,
} from "../../lib/office-composer-target.js";
import { officeErrorMessage } from "../../lib/office-errors.js";
import { officeFileStem } from "../../lib/office-file-name.js";
import { standaloneOfficeUrl } from "../../lib/office-markdown.js";

export default class NextcloudOfficeDocument extends Component {
  @service appEvents;
  @service composer;
  @service nextcloudOffice;

  @tracked error = null;
  @tracked saving = false;
  @tracked result = null;

  formData = {
    file_name: officeFileStem(
      this.args.model.fileName,
      this.args.model.fileType
    ),
    share_password: "",
  };

  #operationKey = this.args.model.operationKey || crypto.randomUUID();
  #origin = this.composer.model;
  #draftKey = this.composer.model?.draftKey;

  constructor() {
    super(...arguments);
    this.result = this.args.model.result;
  }

  get extension() {
    return `.${this.args.model.fileType}`;
  }

  get hideFooter() {
    return !this.result;
  }

  get title() {
    return i18n(
      this.args.model.result
        ? "nextcloud_office.last_result"
        : `nextcloud_office.${this.args.model.fileType}`
    );
  }

  @action
  async submit(data) {
    if (this.saving || this.result) {
      return;
    }
    if (this.args.model.target && !this.#matchesOrigin()) {
      this.error = i18n("nextcloud_office.errors.reference_changed");
      return;
    }
    const stem = officeFileStem(data.file_name, this.args.model.fileType);
    if (!stem) {
      this.error = i18n("nextcloud_office.errors.invalid_file_name");
      return;
    }
    this.saving = true;
    this.error = null;
    try {
      const result = await this.nextcloudOffice.createDocument(
        {
          ...data,
          file_name: `${stem}${this.extension}`,
          file_type: this.args.model.fileType,
        },
        this.#operationKey,
        this.args.model.target
      );
      if (this.isDestroying) {
        return;
      }
      this.result = result;
      if (this.#matchesOrigin()) {
        this.appEvents.trigger(
          "composer:insert-text",
          standaloneOfficeUrl(result)
        );
        this.args.closeModal();
      }
    } catch (error) {
      if (!this.isDestroying) {
        this.error = officeErrorMessage(error);
      }
    } finally {
      if (!this.isDestroying) {
        this.saving = false;
      }
    }
  }

  #matchesOrigin() {
    const model = this.composer.model;
    return (
      model === this.#origin &&
      model?.draftKey === this.#draftKey &&
      (!this.args.model.target ||
        sameComposerTarget(this.args.model.target, composerTarget(model)))
    );
  }

  <template>
    <DModal
      class="nextcloud-office-document"
      @closeModal={{@closeModal}}
      @hideFooter={{this.hideFooter}}
      @title={{this.title}}
    >
      <:body>
        <p class="nextcloud-office-document__notice">{{i18n
            "nextcloud_office.public_link"
          }}</p>
        {{#if @model.operationKey}}
          <p>{{i18n "nextcloud_office.resume"}}</p>
        {{/if}}
        {{#if this.result}}
          <p>{{i18n "nextcloud_office.ready"}}</p>
          <a href={{this.result.url}} rel="noopener noreferrer" target="_blank">
            {{this.result.file_name}}
          </a>
        {{else}}
          {{#if this.error}}
            <p class="alert alert-error" role="alert">{{this.error}}</p>
          {{/if}}
          <Form
            class="nextcloud-office-document__form"
            @data={{this.formData}}
            @onSubmit={{this.submit}}
            as |form|
          >
            <form.Field
              @format="full"
              @name="file_name"
              @title={{i18n "nextcloud_office.file_name"}}
              @type="input"
              @validation="required:trim"
              as |field|
            >
              <field.Control
                autofocus
                disabled={{this.saving}}
                @after={{this.extension}}
              />
            </form.Field>
            <form.Field
              @format="full"
              @name="share_password"
              @title={{i18n "nextcloud_office.password"}}
              @type="input"
              as |field|
            >
              <field.Control
                autocomplete="new-password"
                disabled={{this.saving}}
                @type="password"
              />
            </form.Field>
            <form.Actions>
              <form.Submit
                @disabled={{this.saving}}
                @isLoading={{this.saving}}
                @label="nextcloud_office.create"
              />
              <DButton @action={{@closeModal}} @label="cancel" />
            </form.Actions>
          </Form>
        {{/if}}
      </:body>
      <:footer>
        {{#if this.result}}
          <DButton @action={{@closeModal}} @label="close" />
        {{/if}}
      </:footer>
    </DModal>
  </template>
}
