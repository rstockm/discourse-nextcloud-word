import { getOwner } from "@ember/owner";
import { click, visit, waitFor, waitUntil } from "@ember/test-helpers";
import { test } from "qunit";
import { USER_OPTION_COMPOSITION_MODES } from "discourse/lib/constants";
import { getUploadMarkdown } from "discourse/lib/uploads";
import { acceptance, createFile } from "discourse/tests/helpers/qunit-helpers";

const upload = {
  id: 53,
  original_filename: "Plan.docx",
  extension: "docx",
  filesize: 32,
  url: "/uploads/plan.docx",
  short_url: "upload://NativePlan.docx",
};
const templateButton = "button[data-name='nextcloud-office-docx']";

acceptance("Nextcloud Office | Category moderation", function (needs) {
  needs.user({
    trust_level: 1,
    "user_option.composition_mode": USER_OPTION_COMPOSITION_MODES.markdown,
  });
  needs.settings({
    nextcloud_office_enabled: true,
    nextcloud_office_category_moderators_only: true,
    authorized_extensions: "docx",
    allow_uncategorized_topics: true,
    simultaneous_uploads: 4,
  });

  let checks;
  let transfers;

  needs.hooks.beforeEach(() => {
    checks = [];
    transfers = [];
  });

  needs.pretender((server, helper) => {
    server.get("/nextcloud-office/composer-access", (request) => {
      checks.push(request.queryParams.topic_id);
      return helper.response({
        allowed: request.queryParams.topic_id === "280",
      });
    });
    server.post("/uploads.json", () => helper.response({ ...upload }));
    server.post("/uploads/lookup-urls", () => helper.response([upload]));
    server.post("/nextcloud-office/upload-transfers", (request) => {
      transfers.push(new URLSearchParams(request.requestBody));
      return helper.response(403, { error_code: "cloud_action_not_allowed" });
    });
  });

  async function addFile(context) {
    const owner = getOwner(context);
    const composer = owner.lookup("service:composer");
    composer.model.set("reply", "Keep this draft text.");
    owner
      .lookup("service:app-events")
      .trigger("composer:add-files", [createFile(upload.original_filename)]);
    await waitUntil(
      () =>
        composer.model.reply.includes(getUploadMarkdown(upload)) &&
        !composer.isUploading &&
        !composer.isProcessingUpload
    );
  }

  test("a new topic keeps regular file drops and offers no template or Nextcloud choice", async function (assert) {
    await visit("/");
    await click("#create-topic");
    await click(".toolbar-menu__options-trigger");
    assert
      .dom(templateButton)
      .doesNotExist("does not offer an Office template");
    await addFile(this);

    const { model } = getOwner(this).lookup("service:composer");
    assert.true(
      model.reply.includes(getUploadMarkdown(upload)),
      "keeps the native office attachment in the new topic"
    );
    assert
      .dom(".nextcloud-office-destination")
      .doesNotExist("skips the cloud choice");
    assert.deepEqual(
      checks,
      [],
      "does not send a category selection as a target"
    );
  });

  test("a confirmed reply offers cloud actions but a later denial leaves the attachment intact", async function (assert) {
    await visit("/t/internationalization-localization/280");
    await click("#topic-footer-buttons .create");
    await click(".toolbar-menu__options-trigger");
    assert
      .dom(templateButton)
      .exists("offers templates once the server authorizes the topic");
    await addFile(this);

    await waitFor(".nextcloud-office-destination");
    await click('.nextcloud-office-destination input[value="nextcloud"]');
    await click('.nextcloud-office-destination button[type="submit"]');

    assert.deepEqual(checks, ["280"], "checks the published topic");
    assert.strictEqual(
      transfers[0]?.get("topic_id"),
      "280",
      "sends the same topic for the mutation"
    );
    assert
      .dom(".nextcloud-office-destination [role=alert]")
      .includesText(
        "Office cloud actions are unavailable",
        "explains the server refusal"
      );
    const { model } = getOwner(this).lookup("service:composer");
    assert.true(
      model.reply.includes(getUploadMarkdown(upload)),
      "does not replace the native attachment"
    );
  });
});
