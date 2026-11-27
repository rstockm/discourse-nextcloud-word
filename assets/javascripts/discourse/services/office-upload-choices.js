import { tracked } from "@glimmer/tracking";
import { cancel, next } from "@ember/runloop";
import Service, { service } from "@ember/service";
import { bind } from "discourse/lib/decorators";
import OfficeDestination from "../components/modal/nextcloud-office-destination.gjs";
import OfficeUploadHistory from "../components/modal/nextcloud-office-upload-history.gjs";
import {
  composerTarget,
  sameComposerTarget,
} from "../lib/office-composer-target.js";
import OfficeUploadReference from "../lib/office-upload-reference.js";

const FORMATS = new Set(["docx", "xlsx", "pptx", "odt", "ods", "odp"]);
const MAX_CHOICES = 32;

class UploadChoice {
  @tracked state = "awaiting";
  @tracked result = null;

  constructor(reference, target) {
    this.reference = reference;
    this.fileName = reference.upload.original_filename;
    this.fileType = this.fileName.split(".").pop().toLowerCase();
    this.operationKey = reference.operationKey;
    this.target = target;
  }
}

export default class OfficeUploadChoices extends Service {
  @service appEvents;
  @service composer;
  @service currentUser;
  @service modal;
  @service nextcloudOffice;
  @service siteSettings;

  @tracked entries = [];
  @tracked overflow = false;

  #active = null;
  #lastRaw = new WeakMap();
  #scheduled;
  #sources = new Map();
  #started = false;

  willDestroy() {
    super.willDestroy(...arguments);
    cancel(this.#scheduled);
    this.appEvents.off("composer:upload-success", this.completed);
    this.appEvents.off("composer:all-uploads-complete", this.scheduleNext);
    this.appEvents.off("composer:upload-error", this.scheduleNext);
    this.#sources.clear();
  }

  start() {
    if (this.#started) {
      return;
    }
    this.#started = true;
    this.appEvents.on("composer:upload-success", this.completed);
    this.appEvents.on("composer:all-uploads-complete", this.scheduleNext);
    this.appEvents.on("composer:upload-error", this.scheduleNext);
  }

  @bind
  received(upload, source) {
    // Retain response identity, not an upload ID shared by deduplicated files.
    this.#sources.set(upload, source);
    if (this.#sources.size > 128) {
      this.#sources.delete(this.#sources.keys().next().value);
    }
  }

  @bind
  completed(name, upload) {
    const source = this.#sources.get(upload);
    this.#sources.delete(upload);
    if (!source) {
      return;
    }
    const after = source.model?.reply || "";
    const before = this.#lastRaw.get(source.model) ?? source.before;
    if (source.model) {
      this.#lastRaw.set(source.model, after);
    }
    this.#rebaseAll(source.model, after);
    const format = upload.original_filename?.split(".").pop().toLowerCase();
    if (
      !FORMATS.has(format) ||
      !this.#enabled() ||
      !this.#canTransfer(source.model, source.target)
    ) {
      return;
    }
    const reference = OfficeUploadReference.capture(
      { ...source, before },
      upload
    );
    if (!reference) {
      return;
    }
    if (this.entries.length >= MAX_CHOICES) {
      this.overflow = true;
      return;
    }
    this.entries = [
      ...this.entries,
      new UploadChoice(reference, source.target),
    ];
    this.scheduleNext();
  }

  @bind
  scheduleNext() {
    cancel(this.#scheduled);
    this.#scheduled = next(() => this.#showNext());
  }

  openHistory() {
    this.modal.show(OfficeUploadHistory, {
      model: {
        choices: this,
        select: (entry) => this.#show(entry),
      },
    });
  }

  #enabled() {
    return this.siteSettings.nextcloud_office_enabled && this.currentUser;
  }

  #canTransfer(model, target) {
    return (
      !this.siteSettings.nextcloud_office_category_moderators_only ||
      (Boolean(target) &&
        sameComposerTarget(target, composerTarget(model)) &&
        this.nextcloudOffice.canUseComposer(model))
    );
  }

  #showNext() {
    if (
      !this.#enabled() ||
      this.#active ||
      this.modal.activeModal ||
      this.composer.isUploading ||
      this.composer.isProcessingUpload
    ) {
      return;
    }
    const entry = this.entries.find(
      (candidate) =>
        candidate.state === "awaiting" &&
        candidate.reference.isCurrent(this.composer) &&
        this.#canTransfer(candidate.reference.model, candidate.target)
    );
    if (entry) {
      this.#show(entry);
    }
  }

  async #show(entry) {
    if (this.#active || !this.#enabled()) {
      return;
    }
    if (
      !entry.result &&
      (!entry.reference.isCurrent(this.composer) ||
        !this.#canTransfer(entry.reference.model, entry.target))
    ) {
      return;
    }
    this.#active = entry;
    try {
      await this.modal.show(OfficeDestination, {
        model: {
          fileName: entry.fileName,
          fileType: entry.fileType,
          operationKey: entry.operationKey,
          result: entry.result,
          resuming: entry.state === "pending",
          transfer: (data) => this.#transfer(entry, data),
          applyResult: (result) => this.#apply(entry, result),
        },
      });
      if (entry.state === "awaiting") {
        entry.state = "kept";
      }
    } finally {
      this.#active = null;
      this.scheduleNext();
    }
  }

  async #transfer(entry, data) {
    if (!this.#enabled() || !entry.reference.isCurrent(this.composer)) {
      throw { jqXHR: { responseJSON: { error_code: "reference_changed" } } };
    }
    if (!this.#canTransfer(entry.reference.model, entry.target)) {
      throw {
        jqXHR: { responseJSON: { error_code: "cloud_action_not_allowed" } },
      };
    }
    entry.fileName = data.file_name;
    entry.state = "pending";
    const result = await this.nextcloudOffice.transferUpload(
      entry.reference.upload.id,
      data,
      entry.operationKey,
      this.siteSettings.nextcloud_office_category_moderators_only
        ? entry.target
        : null
    );
    entry.result = result;
    entry.state = "ready";
    return result;
  }

  async #apply(entry, result) {
    if (!this.#enabled()) {
      return false;
    }
    const reference = entry.reference;
    if (!this.#canTransfer(reference.model, entry.target)) {
      return false;
    }
    const applied = await reference.replace(
      this.composer,
      this.appEvents,
      result
    );
    if (applied) {
      entry.state = "applied";
      this.#lastRaw.set(reference.model, reference.model.reply);
      this.#rebaseAll(reference.model, reference.model.reply);
    }
    return applied;
  }

  // Each reference owns the exact text it captured, so a delta is measured
  // against that snapshot rather than against a possibly stale upload start.
  #rebaseAll(model, after) {
    if (!model) {
      return;
    }
    for (const entry of this.entries) {
      if (entry.reference.model === model && entry.reference.valid) {
        entry.reference.rebase(entry.reference.expectedRaw, after);
      }
    }
    for (const source of this.#sources.values()) {
      if (source.model === model) {
        source.before = after;
      }
    }
  }
}
