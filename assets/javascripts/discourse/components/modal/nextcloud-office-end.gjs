import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import Form from "discourse/components/form";
import DButton from "discourse/ui-kit/d-button";
import DModal from "discourse/ui-kit/d-modal";
import { i18n } from "discourse-i18n";
import { endCollaboration } from "../../lib/office-collaboration-end.js";
import { officeErrorMessage } from "../../lib/office-errors.js";

export default class NextcloudOfficeEnd extends Component {
  @service a11y;

  @tracked error = null;
  @tracked saving = false;
  @tracked result = null;
  @tracked needsRefresh = false;

  formData = {
    url_digest: this.args.model.inventory.collaborations[0].url_digest,
  };

  #operationKey =
    this.args.model.inventory.operation_key || crypto.randomUUID();

  get collaborations() {
    return this.args.model.inventory.collaborations;
  }

  get cannotSubmit() {
    return this.saving || this.needsRefresh;
  }

  @action
  async submit(data) {
    if (this.cannotSubmit || this.result) {
      return;
    }
    const collaboration = this.collaborations.find(
      (candidate) => candidate.url_digest === data.url_digest
    );
    if (!collaboration) {
      this.error = i18n("nextcloud_office.end.select_required");
      return;
    }
    this.error = null;
    this.saving = true;
    try {
      const result = await endCollaboration(this.args.model.post.id, {
        url_digest: collaboration.url_digest,
        expected_version: this.args.model.inventory.post_version,
        expected_raw_digest: this.args.model.inventory.raw_digest,
        operation_key: this.#operationKey,
      });
      if (this.isDestroying) {
        return;
      }
      this.result = result;
      this.a11y.announce(i18n("nextcloud_office.end.ready"));
      await this.#refreshPost();
    } catch (error) {
      if (!this.isDestroying) {
        const code = error?.jqXHR?.responseJSON?.error_code;
        if (
          !error?.jqXHR?.status ||
          ["operation_unknown", "post_changed"].includes(code)
        ) {
          this.needsRefresh = true;
          this.error = i18n("nextcloud_office.end.refresh");
          await this.#refreshPost();
        } else {
          this.error = officeErrorMessage(error, "nextcloud_office.end.failed");
        }
      }
    } finally {
      if (!this.isDestroying) {
        this.saving = false;
      }
    }
  }

  async #refreshPost() {
    const post = this.args.model.post;
    await post.topic?.postStream?.refreshPost(post.id).catch(() => {});
  }

  <template>
    <DModal
      class="nextcloud-office-end nextcloud-office-document"
      @closeModal={{@closeModal}}
      @title={{i18n "nextcloud_office.end.title"}}
    >
      <:body>
        <p>{{i18n "nextcloud_office.end.notice"}}</p>
        {{#if this.result}}
          <p role="status">{{i18n "nextcloud_office.end.ready"}}</p>
          <p>{{this.result.file_name}}</p>
        {{else}}
          {{#if this.error}}
            <p class="alert alert-error" role="alert">{{this.error}}</p>
          {{/if}}
          <Form
            class="nextcloud-office-document__form nextcloud-office-end__form"
            @data={{this.formData}}
            @onSubmit={{this.submit}}
            as |form|
          >
            <form.Field
              @format="full"
              @name="url_digest"
              @title={{i18n "nextcloud_office.end.collaboration"}}
              @type="radio-group"
              @validation="required"
              as |field|
            >
              <field.Control disabled={{this.saving}} as |group|>
                {{#each this.collaborations as |collaboration|}}
                  <group.Radio @value={{collaboration.url_digest}} as |radio|>
                    <radio.Title>{{collaboration.url}}</radio.Title>
                  </group.Radio>
                {{/each}}
              </field.Control>
            </form.Field>
            <form.Actions>
              <form.Submit
                @disabled={{this.cannotSubmit}}
                @isLoading={{this.saving}}
                @label="nextcloud_office.end.confirm"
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
