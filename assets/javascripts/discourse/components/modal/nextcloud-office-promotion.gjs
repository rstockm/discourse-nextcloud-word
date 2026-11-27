import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import Form from "discourse/components/form";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import { officeErrorMessage } from "../../lib/office-errors.js";
import { promoteAttachment } from "../../lib/office-promotions.js";

export default class NextcloudOfficePromotion extends Component {
  @tracked error = null;
  @tracked saving = false;
  @tracked result = null;

  formData = {
    selector: this.args.model.inventory.attachments[0].selector,
    file_name: this.#defaultStem(),
    share_password: "",
  };

  #operationKey =
    this.args.model.inventory.operation_key || crypto.randomUUID();

  get attachments() {
    return this.args.model.inventory.attachments;
  }

  @action
  suffixFor(selector) {
    const attachment = this.attachments.find(
      (candidate) => candidate.selector === selector
    );
    return attachment ? `.${attachment.file_type}` : "";
  }

  @action
  async submit(data) {
    if (this.saving || this.result) {
      return;
    }
    const attachment = this.attachments.find(
      (candidate) => candidate.selector === data.selector
    );
    if (!attachment) {
      this.error = i18n("nextcloud_office.promotion.select_required");
      return;
    }
    this.error = null;
    this.saving = true;
    try {
      const result = await promoteAttachment(this.args.model.post.id, {
        upload_id: String(attachment.upload_id),
        destination: "nextcloud",
        reference_selector: attachment.selector,
        expected_version: this.args.model.inventory.post_version,
        expected_raw_digest: this.args.model.inventory.raw_digest,
        file_name: data.file_name,
        share_password: data.share_password,
        operation_key: this.#operationKey,
      });
      if (this.isDestroying) {
        return;
      }
      this.result = result;
      const postStream = this.args.model.post.topic?.postStream;
      if (postStream) {
        await postStream.refreshPost(this.args.model.post.id).catch(() => {});
      }
    } catch (error) {
      if (!this.isDestroying) {
        this.error = officeErrorMessage(
          error,
          "nextcloud_office.promotion.failed"
        );
      }
    } finally {
      if (!this.isDestroying) {
        this.saving = false;
      }
    }
  }

  #defaultStem() {
    const name = this.args.model.inventory.attachments[0]?.file_name || "";
    return name.replace(/\.[^.]+$/, "");
  }

  <template>
    <DModal
      class="nextcloud-office-promotion nextcloud-office-document"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.promotion.title"}}
    >
      <:body>
        <p class="nextcloud-office-document__notice">{{i18n
            "nextcloud_office.public_link"
          }}</p>
        {{#if this.result}}
          <p role="status">{{i18n "nextcloud_office.promotion.ready"}}</p>
          <a href={{this.result.url}} rel="noopener noreferrer" target="_blank">
            {{this.result.file_name}}
          </a>
        {{else}}
          {{#if this.error}}
            <p class="alert alert-error" role="alert">{{this.error}}</p>
          {{/if}}
          <Form
            class="nextcloud-office-document__form nextcloud-office-promotion__form"
            @data={{this.formData}}
            @onSubmit={{this.submit}}
            as |form draft|
          >
            <form.Field
              @format="full"
              @name="selector"
              @title={{i18n "nextcloud_office.promotion.attachment"}}
              @type="radio-group"
              @validation="required"
              as |field|
            >
              <field.Control disabled={{this.saving}} as |group|>
                {{#each this.attachments as |attachment|}}
                  <group.Radio @value={{attachment.selector}} as |radio|>
                    <radio.Title>{{attachment.file_name}}</radio.Title>
                    <radio.Description>
                      {{i18n
                        "nextcloud_office.promotion.occurrence"
                        number=attachment.occurrence
                      }}
                    </radio.Description>
                  </group.Radio>
                {{/each}}
              </field.Control>
            </form.Field>
            <form.Field
              @format="full"
              @name="file_name"
              @title={{i18n "nextcloud_office.file_name"}}
              @type="input"
              @validation="required:trim"
              as |field|
            >
              <field.Control
                disabled={{this.saving}}
                @after={{this.suffixFor draft.selector}}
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
                @label="nextcloud_office.promotion.confirm"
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
