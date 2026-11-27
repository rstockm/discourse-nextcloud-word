import { destroy } from "@ember/destroyable";
import EmberObject from "@ember/object";
import { getOwner, setOwner } from "@ember/owner";
import { run } from "@ember/runloop";
import { render, settled, waitUntil } from "@ember/test-helpers";
import { module, test } from "qunit";
import { USER_OPTION_COMPOSITION_MODES } from "discourse/lib/constants";
import { getUploadMarkdown } from "discourse/lib/uploads";
import UppyComposerUpload from "discourse/lib/uppy/composer-upload";
import { setupRenderingTest } from "discourse/tests/helpers/component-test";
import pretender from "discourse/tests/helpers/create-pretender";
import { createFile } from "discourse/tests/helpers/qunit-helpers";
import DEditor from "discourse/ui-kit/d-editor";
import OfficeUploadObserver from "discourse/plugins/discourse-nextcloud-office/discourse/lib/office-upload-observer";
import OfficeUploadReference from "discourse/plugins/discourse-nextcloud-office/discourse/lib/office-upload-reference";

module(
  "Integration | Nextcloud Office | Completed native upload",
  function (hooks) {
    setupRenderingTest(hooks);

    hooks.beforeEach(function () {
      const owner = getOwner(this);
      this.composer = owner.lookup("service:composer");
      this.events = owner.lookup("service:app-events");
      this.currentUser.set("trust_level", 1);
      owner.lookup("service:site-settings").authorized_extensions = "docx";
      this.upload = {
        id: 53,
        original_filename: "Same.docx",
        extension: "docx",
        filesize: 32,
        url: "/uploads/choice-same.docx",
        short_url: "upload://ChoiceSame.docx",
      };
      this.set(
        "model",
        EmberObject.create({
          privateMessage: false,
          draftKey: "completed-source",
          reply: `Keep original.\n\n${getUploadMarkdown(this.upload)}\n\nMore text.`,
        })
      );
      this.composer.model = this.model;
      this.parent = {};
      setOwner(this.parent, owner);
      this.input = document.createElement("input");
      this.input.type = "file";
      this.input.id = "office-choice-file-uploader";
      document.body.appendChild(this.input);
      const sources = new WeakMap();
      this.references = [];
      this.observedResponses = 0;
      this.nativeRequests = 0;
      this.onCompleted = (name, upload) => {
        const source = sources.get(upload);
        if (source) {
          this.references.push(OfficeUploadReference.capture(source, upload));
        }
      };
      this.events.on("office-choice:upload-success", this.onCompleted);
      this.uploader = new UppyComposerUpload(this.parent, {
        composerEventPrefix: "office-choice",
        composerModel: this.model,
        uploadMarkdownResolvers: [],
        uploadPreProcessors: [
          {
            pluginClass: OfficeUploadObserver,
            optionsResolverFn: ({ composerModel }) => ({
              composerModel,
              onResponse: (upload, source) => {
                this.observedResponses++;
                sources.set(upload, source);
              },
            }),
          },
        ],
        uploadHandlers: [],
        fileUploadElementId: this.input.id,
      });
      this.setupUpload = (textManipulation) => {
        this.textManipulation = textManipulation;
        this.uploader.textManipulation = textManipulation;
        this.uploader.setup(document.querySelector(".d-editor-container"));
      };
      pretender.post("/uploads.json", () => {
        this.nativeRequests++;
        return [
          200,
          { "Content-Type": "application/json" },
          JSON.stringify(this.upload),
        ];
      });
    });

    hooks.afterEach(function () {
      this.events.off("office-choice:upload-success", this.onCompleted);
      run(() => destroy(this.parent));
      this.input.remove();
    });

    ["markdown", "rich"].forEach((mode) => {
      async function renderEditor(context) {
        context.set("mode", USER_OPTION_COMPOSITION_MODES[mode]);
        await render(
          <template>
            <DEditor
              @composerEvents={{true}}
              @forceEditorMode={{context.mode}}
              @onSetup={{context.setupUpload}}
              @value={{context.model.reply}}
            />
          </template>
        );
        context.textManipulation.putCursorAtEnd();
        await settled();
      }

      async function completeUpload(context, whileUploading) {
        await renderEditor(context);
        await context.uploader._addFiles([createFile("Same.docx")]);
        if (whileUploading) {
          await waitUntil(() => context.pendingRequest);
          whileUploading();
          pretender.resolve(context.pendingRequest);
        }
        await settled();
        await waitUntil(() => context.references.length === 1);
        await settled();
        return context.references[0];
      }

      test(`${mode}: native upload completes before a separate decision and replaces only its new duplicate reference`, async function (assert) {
        const reference = await completeUpload(this);
        assert.true(
          reference instanceof OfficeUploadReference,
          "actual native insertion is bound to its exact reference"
        );
        assert.true(reference.isCurrent(this.composer));
        assert.false(this.composer.isUploading);
        assert.false(this.composer.isProcessingUpload);
        assert.strictEqual(this.nativeRequests, 1);
        assert.strictEqual(this.observedResponses, 1);
        assert.strictEqual(
          this.uploader.uppyWrapper.uppyInstance.getFiles().length,
          0
        );
        const nativeMarkdown = getUploadMarkdown(this.upload);
        assert.strictEqual(
          this.model.reply.split(nativeMarkdown).length - 1,
          2
        );

        const url = "https://cloud.example.com/s/CompletedSyntheticToken";
        assert.true(
          await reference.replace(this.composer, this.events, { url })
        );
        await settled();
        assert.strictEqual(
          this.model.reply.split(nativeMarkdown).length - 1,
          1,
          "older occurrence remains untouched"
        );
        assert.true(this.model.reply.includes("Keep original."));
        assert.true(this.model.reply.includes("More text."));
        assert.true(
          new RegExp(`(?:^|\\n\\n)${url}(?:\\n\\n|$)`).test(this.model.reply),
          "URL is a standalone paragraph"
        );
      });

      test(`${mode}: a delayed result cannot change a different draft or resurrect a removed reference`, async function (assert) {
        const reference = await completeUpload(this);
        const before = this.model.reply;
        const another = EmberObject.create({
          reply: "Different draft",
          draftKey: "different",
        });
        this.composer.model = another;
        assert.false(
          await reference.replace(this.composer, this.events, {
            url: "https://cloud.example.com/s/Stale",
          })
        );
        assert.strictEqual(another.reply, "Different draft");
        assert.strictEqual(this.model.reply, before);
        this.composer.model = this.model;
        this.model.set("reply", "Reference removed");
        await settled();
        assert.false(
          await reference.replace(this.composer, this.events, {
            url: "https://cloud.example.com/s/Stale",
          })
        );
        assert.strictEqual(this.model.reply, "Reference removed");
      });

      test(`${mode}: independently replaces two completed same-name uploads with the same server ID`, async function (assert) {
        const first = await completeUpload(this);
        const beforeSecond = this.model.reply;
        this.textManipulation.putCursorAtEnd();
        await settled();
        await this.uploader._addFiles([createFile("Same.docx")]);
        await waitUntil(() => this.references.length === 2);
        await settled();
        const second = this.references[1];
        assert.true(second instanceof OfficeUploadReference);
        assert.strictEqual(first.upload.id, second.upload.id);
        first.rebase(beforeSecond, this.model.reply);
        const beforeFirstReplacement = this.model.reply;
        assert.true(
          await first.replace(this.composer, this.events, {
            url: "https://cloud.example.com/s/First",
          })
        );
        await settled();
        second.rebase(beforeFirstReplacement, this.model.reply);
        assert.true(
          await second.replace(this.composer, this.events, {
            url: "https://cloud.example.com/s/Second",
          })
        );
        await settled();
        assert.strictEqual(
          this.model.reply.split(getUploadMarkdown(this.upload)).length - 1,
          1
        );
        assert.true(
          this.model.reply.includes("https://cloud.example.com/s/First")
        );
        assert.true(
          this.model.reply.includes("https://cloud.example.com/s/Second")
        );
        assert.strictEqual(this.nativeRequests, 2);
        assert.false(this.composer.isProcessingUpload);
      });

      test(`${mode}: another native resolver is not overridden or applied to an older matching attachment`, async function (assert) {
        this.uploader.uploadMarkdownResolvers.push(
          () => "Another resolver result"
        );
        const reference = await completeUpload(this);
        assert.strictEqual(reference, null);
        assert.true(this.model.reply.includes("Another resolver result"));
        assert.strictEqual(
          this.model.reply.split(getUploadMarkdown(this.upload)).length - 1,
          1
        );
        assert.false(this.composer.isProcessingUpload);
      });

      test(`${mode}: source identity is captured before a delayed native upload response`, async function (assert) {
        pretender.post(
          "/uploads.json",
          (request) => {
            this.nativeRequests++;
            this.pendingRequest = request;
            return [
              200,
              { "Content-Type": "application/json" },
              JSON.stringify(this.upload),
            ];
          },
          true
        );
        const another = EmberObject.create({
          reply: "Do not change this draft",
          draftKey: "later",
        });
        const reference = await completeUpload(this, () => {
          this.composer.model = another;
        });
        assert.strictEqual(reference.model, this.model);
        assert.false(reference.isCurrent(this.composer));
        assert.false(
          await reference.replace(this.composer, this.events, {
            url: "https://cloud.example.com/s/Late",
          })
        );
        assert.strictEqual(another.reply, "Do not change this draft");
        assert.false(this.composer.isProcessingUpload);
      });

      test(`${mode}: native extension rejection does not create a decision or transfer`, async function (assert) {
        this.siteSettings.authorized_extensions = "png";
        await renderEditor(this);
        await this.uploader._addFiles([createFile("Rejected.docx")]);
        await settled();
        assert.strictEqual(this.nativeRequests, 0);
        assert.strictEqual(this.observedResponses, 0);
        assert.strictEqual(this.references.length, 0);
        assert.false(this.composer.isUploading);
      });
    });
  }
);
