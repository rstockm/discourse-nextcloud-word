import { destroy } from "@ember/destroyable";
import { getOwner, setOwner } from "@ember/owner";
import { run } from "@ember/runloop";
import { waitUntil } from "@ember/test-helpers";
import { setupTest } from "ember-qunit";
import { module, test } from "qunit";
import UppyComposerUpload from "discourse/lib/uppy/composer-upload";
import pretender from "discourse/tests/helpers/create-pretender";
import { createFile } from "discourse/tests/helpers/qunit-helpers";

function editorBoundary() {
  const placeholders = new Set();
  const replacements = [];
  return {
    placeholders,
    replacements,
    autoGridImages() {},
    placeholder: {
      insert(file) {
        placeholders.add(file.id);
      },
      progress() {},
      progressComplete() {},
      success(file, markdown) {
        if (placeholders.delete(file.id)) {
          replacements.push(markdown);
        }
      },
      cancel(file) {
        placeholders.delete(file.id);
      },
      cancelAll() {
        placeholders.clear();
      },
    },
  };
}

// These characterization tests expose the integration gate; they do not
// certify the destination-choice feature or change the native uploader.
module(
  "Unit | Nextcloud Office | Native upload integration gate",
  function (hooks) {
    setupTest(hooks);

    hooks.beforeEach(function () {
      this.gateOwner = getOwner(this);
      this.gateOwner.lookup("service:site-settings").authorized_extensions =
        "docx";
      this.parent = {};
      setOwner(this.parent, this.gateOwner);
      this.input = document.createElement("input");
      this.input.type = "file";
      this.input.id = "office-gate-file-uploader";
      this.form = document.createElement("form");
      const textarea = document.createElement("textarea");
      textarea.className = "d-editor-input";
      this.form.appendChild(textarea);
      document.body.append(this.input, this.form);
      this.pending = [];
      this.resolverArguments = [];
      const original = { privateMessage: false, draftKey: "gate-original" };
      this.gateOwner.lookup("service:composer").model = original;
      this.uploader = new UppyComposerUpload(this.parent, {
        composerEventPrefix: "office-gate",
        composerModel: original,
        uploadMarkdownResolvers: [
          (...args) => {
            this.resolverArguments.push(args);
            return new Promise((resolve) => this.pending.push(resolve));
          },
        ],
        uploadPreProcessors: [],
        uploadHandlers: [],
        fileUploadElementId: this.input.id,
      });
      this.originalEditor = editorBoundary();
      this.uploader.textManipulation = this.originalEditor;
      this.uploader.setup(this.form);
      pretender.post("/uploads.json", () => [
        200,
        { "Content-Type": "application/json" },
        JSON.stringify({
          id: 41,
          original_filename: "Same.docx",
          extension: "docx",
          url: "/uploads/gate-same.docx",
          short_url: "upload://GateSame.docx",
        }),
      ]);
    });

    hooks.afterEach(function () {
      run(() => destroy(this.parent));
      this.input.remove();
      this.form.remove();
    });

    test("native resolver receives no draft or placeholder context and may settle asynchronously", async function (assert) {
      await this.uploader._addFiles([createFile("Same.docx")]);
      await waitUntil(() => this.pending.length === 1);
      assert.strictEqual(this.resolverArguments[0].length, 1);
      assert.strictEqual(this.resolverArguments[0][0].id, 41);
      this.pending[0]("[Same.docx](upload://GateSame.docx)");
      await waitUntil(() => this.originalEditor.replacements.length === 1);
      assert.deepEqual(this.originalEditor.replacements, [
        "[Same.docx](upload://GateSame.docx)",
      ]);
    });

    test("characterizes a stale native completion writing into a rebuilt editor with the same file identity", async function (assert) {
      const file = createFile("Same.docx");
      await this.uploader._addFiles([file]);
      await waitUntil(() => this.pending.length === 1);
      const originalIds = [...this.originalEditor.placeholders];

      this.gateOwner.lookup("service:composer").model = {
        privateMessage: false,
        draftKey: "gate-another-draft",
      };
      this.uploader.setup(this.form);
      const anotherEditor = editorBoundary();
      this.uploader.textManipulation = anotherEditor;
      await this.uploader._addFiles([file]);
      await waitUntil(() => this.pending.length === 2);
      assert.deepEqual([...anotherEditor.placeholders], originalIds);
      assert.strictEqual(this.resolverArguments[0][0].id, 41);
      assert.strictEqual(this.resolverArguments[1][0].id, 41);

      const staleResult =
        "\n\nhttps://cloud.example.com/s/StaleSyntheticToken\n\n";
      this.pending[0](staleResult);
      await waitUntil(() => anotherEditor.replacements.length === 1);
      assert.deepEqual(
        anotherEditor.replacements,
        [staleResult],
        "hazard reproduced: native continuation uses the replacement editor, not its source editor"
      );
      this.pending[1]("[Same.docx](upload://GateSame.docx)");
      await waitUntil(
        () => this.uploader.uppyWrapper.uppyInstance.getFiles().length === 0
      );
    });
  }
);
