import EmberObject from "@ember/object";
import { getOwner } from "@ember/owner";
import { click, fillIn, settled, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";
import NextcloudOfficePromotion from "discourse/plugins/discourse-nextcloud-office/discourse/components/modal/nextcloud-office-promotion";

acceptance(
  "Nextcloud Office | Published attachment promotion",
  function (needs) {
    needs.user();
    needs.settings({ nextcloud_office_enabled: true });

    const first = "b".repeat(64);
    const second = "c".repeat(64);
    const inventory = {
      post_version: 3,
      raw_digest: "a".repeat(64),
      attachments: [
        {
          upload_id: 53,
          file_name: "Plan.docx",
          file_type: "docx",
          selector: first,
          occurrence: 1,
        },
        {
          upload_id: 54,
          file_name: "Budget.xlsx",
          file_type: "xlsx",
          selector: second,
          occurrence: 1,
        },
      ],
    };

    let bodies;
    let failCode;

    needs.hooks.beforeEach(() => {
      bodies = [];
      failCode = null;
    });

    needs.pretender((server, helper) => {
      server.post(
        "/nextcloud-office/posts/902/attachment-promotions",
        (request) => {
          bodies.push(new URLSearchParams(request.requestBody));
          if (failCode) {
            return helper.response(409, { error_code: failCode });
          }
          return helper.response({
            success: true,
            url: "https://cloud.example.com/s/Promoted",
            file_name: "Edited.xlsx",
            file_type: "xlsx",
            has_password: false,
            promotion_state: "applied",
            post_version: 4,
          });
        }
      );
    });

    async function openDialog(context) {
      await visit("/");
      getOwner(context)
        .lookup("service:modal")
        .show(NextcloudOfficePromotion, {
          model: {
            post: EmberObject.create({ id: 902, topic: null }),
            inventory,
          },
        });
      await settled();
    }

    test("updates the suffix without overwriting the stem and sends the selected reference", async function (assert) {
      await openDialog(this);
      assert
        .dom(".nextcloud-office-promotion input[type='radio']")
        .exists({ count: 2 });
      assert.notStrictEqual(
        document.activeElement.closest(".nextcloud-office-promotion"),
        null,
        "focus stays inside the dialog"
      );
      assert
        .dom(".nextcloud-office-document__notice")
        .includesText(
          "Discourse topic and group permissions do not protect it"
        );
      const suffix = ".nextcloud-office-promotion .form-kit__after-input";
      const fileName = '.nextcloud-office-promotion input[name="file_name"]';
      assert.dom(suffix).hasText(".docx", "starts on the first attachment");
      await fillIn(fileName, "Edited");
      await click(`.nextcloud-office-promotion input[value="${second}"]`);
      assert.dom(suffix).hasText(".xlsx", "updates to the selected format");
      assert.dom(fileName).hasValue("Edited", "keeps the edited stem");
      await click(`.nextcloud-office-promotion input[value="${first}"]`);
      assert.dom(suffix).hasText(".docx", "updates when switching back");
      await click(`.nextcloud-office-promotion input[value="${second}"]`);
      assert.strictEqual(bodies.length, 0);
      await fillIn(
        '.nextcloud-office-promotion input[name="share_password"]',
        "synthetic-password"
      );
      await click('.nextcloud-office-promotion button[type="submit"]');
      assert.strictEqual(bodies.length, 1);
      assert.strictEqual(bodies[0].get("reference_selector"), second);
      assert.strictEqual(bodies[0].get("upload_id"), "54");
      assert.strictEqual(bodies[0].get("file_name"), "Edited");
      assert.strictEqual(bodies[0].get("expected_version"), "3");
      assert.strictEqual(bodies[0].get("expected_raw_digest"), "a".repeat(64));
      assert.strictEqual(bodies[0].get("share_password"), "synthetic-password");
      assert
        .dom(".nextcloud-office-promotion a")
        .hasAttribute("href", "https://cloud.example.com/s/Promoted");
    });

    test("cancel sends no mutation", async function (assert) {
      await openDialog(this);
      await click(".nextcloud-office-promotion .modal-close");
      assert.strictEqual(bodies.length, 0);
      assert.dom(".nextcloud-office-promotion").doesNotExist();
    });

    test("explains a concurrent post change without claiming success", async function (assert) {
      failCode = "post_changed";
      await openDialog(this);
      await click('.nextcloud-office-promotion button[type="submit"]');
      assert
        .dom('.nextcloud-office-promotion [role="alert"]')
        .includesText("The post changed while the copy was being prepared");
      assert.dom(".nextcloud-office-promotion a").doesNotExist();
      assert.dom(".nextcloud-office-promotion").exists();
    });
  }
);
