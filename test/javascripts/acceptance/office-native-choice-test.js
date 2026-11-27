import { getOwner } from "@ember/owner";
import { click, settled, visit, waitFor, waitUntil } from "@ember/test-helpers";
import { test } from "qunit";
import { USER_OPTION_COMPOSITION_MODES } from "discourse/lib/constants";
import { getUploadMarkdown } from "discourse/lib/uploads";
import { acceptance, createFile } from "discourse/tests/helpers/qunit-helpers";

for (const mode of ["markdown", "rich"]) {
  acceptance(`Nextcloud Office | Native choice ${mode}`, function (needs) {
    needs.user({
      trust_level: 1,
      "user_option.composition_mode": USER_OPTION_COMPOSITION_MODES[mode],
    });
    needs.settings({
      nextcloud_office_enabled: true,
      authorized_extensions: "docx|xlsx|pptx|odt|ods|odp|pdf",
      simultaneous_uploads: 4,
      allow_uncategorized_topics: true,
    });

    let nativeRequests;
    let transfers;
    let responses;
    let fail;
    let owner;

    needs.hooks.beforeEach(() => {
      nativeRequests = 0;
      transfers = [];
      responses = [];
      fail = false;
    });

    function upload(name = "Choice.docx") {
      const extension = name.split(".").pop();
      return {
        id: 53,
        original_filename: name,
        extension,
        filesize: 32,
        url: `/uploads/choice.${extension}`,
        short_url: `upload://NativeChoice.${extension}`,
      };
    }

    needs.pretender((server, helper) => {
      server.post("/uploads/lookup-urls", () =>
        helper.response(
          ["docx", "xlsx", "pptx", "odt", "ods", "odp", "pdf"].map((format) =>
            upload(`Choice.${format}`)
          )
        )
      );
      server.post("/uploads.json", () => {
        nativeRequests++;
        return helper.response(responses.shift() || upload());
      });
      server.post("/nextcloud-office/upload-transfers", (request) => {
        const data = new URLSearchParams(request.requestBody);
        transfers.push(data);
        if (fail) {
          return helper.response(502, { error_code: "operation_unknown" });
        }
        return helper.response({
          success: true,
          operation_key: data.get("operation_key"),
          file_name: data.get("file_name"),
          file_type: data.get("file_type"),
          has_password: false,
          url: `https://cloud.example.com/s/Choice${transfers.length}`,
        });
      });
    });

    async function openComposer(context, text = "Keep the surrounding text.") {
      await visit("/");
      await click("#create-topic");
      owner = getOwner(context);
      const composer = owner.lookup("service:composer");
      composer.model.set("reply", text);
      await settled();
      return composer;
    }

    async function addFiles(files) {
      owner.lookup("service:app-events").trigger("composer:add-files", files);
      await settled();
      await waitFor(".nextcloud-office-destination");
    }

    async function confirm() {
      await click('.nextcloud-office-destination input[value="nextcloud"]');
      await click('.nextcloud-office-destination button[type="submit"]');
    }

    test("native upload and insertion fully finish before forum or Nextcloud choice in all six formats", async function (assert) {
      const composer = await openComposer(this);
      const kept = [];
      const replaced = [];
      for (const format of ["docx", "xlsx", "pptx", "odt", "ods", "odp"]) {
        const source = upload(`Choice.${format}`);
        responses.push(source);
        await addFiles([createFile(source.original_filename)]);
        assert.false(composer.isUploading);
        assert.false(composer.isProcessingUpload);
        assert.true(composer.model.reply.includes(getUploadMarkdown(source)));
        const before = composer.model.reply;
        if (format === "docx") {
          await click('.nextcloud-office-destination button[type="submit"]');
          kept.push(composer.model.reply === before);
        } else {
          await confirm();
          replaced.push({
            original: composer.model.reply.includes(getUploadMarkdown(source)),
            url: new RegExp(
              `(?:^|\\n\\n)https://cloud\\.example\\.com/s/Choice${transfers.length}(?:\\n\\n|$)`
            ).test(composer.model.reply),
            reply: composer.model.reply,
          });
        }
        assert.true(
          composer.model.reply.includes("Keep the surrounding text.")
        );
      }
      assert.deepEqual(kept, [true], "forum keeps the attachment unchanged");
      assert.strictEqual(replaced.length, 5);
      for (const result of replaced) {
        assert.false(result.original, "the native reference is gone");
        assert.true(result.url, result.reply);
      }
      assert.strictEqual(nativeRequests, 6);
      assert.strictEqual(transfers.length, 5);
      assert.true(
        transfers.every(
          (data) =>
            data.get("upload_id") === "53" &&
            data.get("destination") === "nextcloud"
        )
      );
    });

    test("two same-name uploads with the same server ID have independent queued decisions", async function (assert) {
      const source = upload();
      const composer = await openComposer(
        this,
        `Keep old reference.\n\n${getUploadMarkdown(source)}\n\n`
      );
      const original = composer.model.reply;
      const files = [1, 2].map(
        (number) =>
          new File(["synthetic"], "Choice.docx", {
            type: "application/octet-stream",
            lastModified: number,
          })
      );
      await addFiles(files);
      const choices = owner.lookup("service:office-upload-choices");
      assert.strictEqual(nativeRequests, 2);
      assert.strictEqual(choices.entries.length, 2);
      assert.strictEqual(transfers.length, 0);
      await confirm();
      await waitFor(".nextcloud-office-destination");
      await confirm();
      assert.strictEqual(transfers.length, 2);
      assert.notStrictEqual(
        transfers[0].get("operation_key"),
        transfers[1].get("operation_key")
      );
      assert.strictEqual(
        composer.model.reply.split(source.short_url).length - 1,
        1,
        composer.model.reply
      );
      assert.true(
        composer.model.reply.startsWith(original.trimEnd()),
        "the earlier reference stays before the new results"
      );
      assert.true(
        composer.model.reply.includes("https://cloud.example.com/s/Choice1")
      );
      assert.true(
        composer.model.reply.includes("https://cloud.example.com/s/Choice2")
      );
    });

    test("failure keeps the native attachment and retry uses the same transfer key", async function (assert) {
      const composer = await openComposer(this);
      await addFiles([createFile("Choice.docx")]);
      const before = composer.model.reply;
      fail = true;
      await confirm();
      assert.dom('.nextcloud-office-destination [role="alert"]').exists();
      assert.strictEqual(composer.model.reply, before);
      fail = false;
      await click('.nextcloud-office-destination button[type="submit"]');
      assert.strictEqual(transfers.length, 2);
      assert.strictEqual(
        transfers[0].get("operation_key"),
        transfers[1].get("operation_key")
      );
      assert.strictEqual(nativeRequests, 1);
      assert.false(composer.model.reply.includes(getUploadMarkdown(upload())));
    });

    test("a changed draft cannot start a transfer or receive a replacement", async function (assert) {
      const composer = await openComposer(this);
      await addFiles([createFile("Choice.docx")]);
      composer.model.set("reply", "Changed by the author.");
      await confirm();
      assert.dom('.nextcloud-office-destination [role="alert"]').exists();
      assert.strictEqual(transfers.length, 0);
      assert.strictEqual(composer.model.reply, "Changed by the author.");
      await click(".nextcloud-office-destination .modal-close");
      await waitUntil(
        () => !document.querySelector(".nextcloud-office-destination")
      );
    });

    test("a non-Office upload keeps the native path without a destination dialog", async function (assert) {
      const composer = await openComposer(this);
      const pdf = {
        id: 61,
        original_filename: "Paper.pdf",
        extension: "pdf",
        filesize: 32,
        url: "/uploads/paper.pdf",
        short_url: "upload://Paper.pdf",
      };
      responses.push(pdf);
      owner
        .lookup("service:app-events")
        .trigger("composer:add-files", [createFile("Paper.pdf")]);
      await settled();
      await waitUntil(() =>
        composer.model.reply.includes(getUploadMarkdown(pdf))
      );
      assert.dom(".nextcloud-office-destination").doesNotExist();
      assert.strictEqual(transfers.length, 0);
      assert.strictEqual(
        owner.lookup("service:office-upload-choices").entries.length,
        0
      );
    });

    test("a completed copy stays reachable after its draft reference is removed", async function (assert) {
      const composer = await openComposer(this);
      await addFiles([createFile("Choice.docx")]);
      await confirm();
      const url = "https://cloud.example.com/s/Choice1";
      assert.true(composer.model.reply.includes(url));
      composer.model.set("reply", "Reference removed by the author.");
      await settled();
      const choices = owner.lookup("service:office-upload-choices");
      assert.strictEqual(choices.entries.at(-1).result.url, url);
      assert.strictEqual(transfers.length, 1);
      assert.strictEqual(
        composer.model.reply,
        "Reference removed by the author."
      );
    });
  });
}
