import { getOwner } from "@ember/owner";
import {
  click,
  fillIn,
  settled,
  triggerKeyEvent,
  visit,
} from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import OfficeDestination from "discourse/plugins/discourse-nextcloud-office/discourse/components/modal/nextcloud-office-destination";

acceptance("Nextcloud Office | Upload destination dialog", function (needs) {
  needs.user();
  needs.settings({ nextcloud_office_enabled: true });

  let calls;
  let applied;
  let retained;
  let fail;
  let defer;
  let resolveTransfer;
  let canReplace;
  const result = {
    success: true,
    url: "https://cloud.example.com/s/SyntheticChoice",
    file_name: "Choice.docx",
    file_type: "docx",
    has_password: false,
  };

  needs.hooks.beforeEach(() => {
    calls = [];
    applied = [];
    retained = null;
    fail = false;
    defer = false;
    canReplace = true;
  });

  async function openDialog(context) {
    await visit("/");
    getOwner(context)
      .lookup("service:modal")
      .show(OfficeDestination, {
        model: {
          fileName: "Choice.docx",
          fileType: "docx",
          transfer: async (data, operationKey) => {
            calls.push({ ...data, operationKey });
            if (defer) {
              await new Promise((resolve) => (resolveTransfer = resolve));
            }
            if (fail) {
              throw {
                jqXHR: { responseJSON: { error_code: "operation_unknown" } },
              };
            }
            retained = result;
            return result;
          },
          applyResult: (value) => {
            applied.push(value);
            return canReplace;
          },
        },
      });
    await settled();
  }

  test("forum is the default and does not transfer or replace anything", async function (assert) {
    await openDialog(this);
    assert
      .dom('.nextcloud-office-destination input[value="forum"]')
      .isChecked();
    assert.notStrictEqual(
      document.activeElement.closest(".nextcloud-office-destination"),
      null,
      "focus stays inside the dialog"
    );
    assert
      .dom('.nextcloud-office-destination input[name="file_name"]')
      .doesNotExist();
    await click('.nextcloud-office-destination button[type="submit"]');
    assert.strictEqual(calls.length, 0);
    assert.strictEqual(applied.length, 0);
    assert.dom(".nextcloud-office-destination").doesNotExist();
  });

  test("Escape and close leave the attachment without any transfer", async function (assert) {
    await openDialog(this);
    await triggerKeyEvent(".nextcloud-office-destination", "keydown", "Escape");
    assert.dom(".nextcloud-office-destination").doesNotExist();
    await openDialog(this);
    await click(".nextcloud-office-destination .modal-close");
    assert.dom(".nextcloud-office-destination").doesNotExist();
    assert.strictEqual(calls.length, 0);
    assert.strictEqual(applied.length, 0);
  });

  test("only confirmation transfers the selected name and optional password", async function (assert) {
    await openDialog(this);
    await click('.nextcloud-office-destination input[value="nextcloud"]');
    assert.strictEqual(calls.length, 0);
    assert
      .dom(".nextcloud-office-document__notice")
      .includesText("Discourse topic and group permissions do not protect it");
    assert
      .dom('.nextcloud-office-destination input[name="file_name"]')
      .hasValue("Choice");
    assert
      .dom('.nextcloud-office-destination input[name="share_password"]')
      .hasAttribute("type", "password");
    await fillIn(
      '.nextcloud-office-destination input[name="file_name"]',
      "New name.docx"
    );
    await fillIn(
      '.nextcloud-office-destination input[name="share_password"]',
      "synthetic-password"
    );
    await click('.nextcloud-office-destination button[type="submit"]');
    assert.strictEqual(calls.length, 1);
    assert.strictEqual(calls[0].file_name, "New name.docx");
    assert.strictEqual(calls[0].destination, "nextcloud");
    assert.strictEqual(calls[0].share_password, "synthetic-password");
    assert.deepEqual(applied, [result]);
    assert.dom(".nextcloud-office-destination").doesNotExist();
  });

  test("an unconfirmed transfer stays open and retries with the same operation key", async function (assert) {
    fail = true;
    await openDialog(this);
    await click('.nextcloud-office-destination input[value="nextcloud"]');
    await click('.nextcloud-office-destination button[type="submit"]');
    assert.dom('.nextcloud-office-destination [role="alert"]').exists();
    assert.strictEqual(applied.length, 0);
    fail = false;
    await click('.nextcloud-office-destination button[type="submit"]');
    assert.strictEqual(calls.length, 2);
    assert.strictEqual(calls[0].operationKey, calls[1].operationKey);
    assert.deepEqual(applied, [result]);
  });

  test("closing during transfer retains the eventual result but does not apply it", async function (assert) {
    defer = true;
    await openDialog(this);
    await click('.nextcloud-office-destination input[value="nextcloud"]');
    await click('.nextcloud-office-destination button[type="submit"]');
    assert
      .dom('.nextcloud-office-destination [role="status"]')
      .includesText("does not undo the Nextcloud copy");
    assert
      .dom('.nextcloud-office-destination button[type="submit"]')
      .isDisabled();
    await click(".nextcloud-office-destination .modal-close");
    resolveTransfer();
    await settled();
    assert.strictEqual(calls.length, 1);
    assert.strictEqual(retained, result);
    assert.strictEqual(applied.length, 0);
    assert.dom(".nextcloud-office-destination").doesNotExist();
  });

  test("an unsafe reference replacement leaves the completed copy visible", async function (assert) {
    canReplace = false;
    await openDialog(this);
    await click('.nextcloud-office-destination input[value="nextcloud"]');
    await click('.nextcloud-office-destination button[type="submit"]');
    assert
      .dom('.nextcloud-office-destination [role="status"]')
      .includesText("original attachment is unchanged");
    assert
      .dom(".nextcloud-office-destination a")
      .hasAttribute("href", result.url);
    assert.strictEqual(retained, result);
    assert.strictEqual(calls.length, 1);
  });
});
