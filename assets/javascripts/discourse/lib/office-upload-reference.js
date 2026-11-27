import { next } from "@ember/runloop";
import escapeRegExp from "discourse/lib/escape-regexp";
import { getUploadMarkdown } from "discourse/lib/uploads";
import { standaloneOfficeUrl } from "./office-markdown.js";

function changedRange(before, after) {
  let start = 0;
  while (
    start < before.length &&
    start < after.length &&
    before[start] === after[start]
  ) {
    start++;
  }
  let oldEnd = before.length;
  let newEnd = after.length;
  while (
    oldEnd > start &&
    newEnd > start &&
    before[oldEnd - 1] === after[newEnd - 1]
  ) {
    oldEnd--;
    newEnd--;
  }
  return { start, oldEnd, newEnd };
}

export default class OfficeUploadReference {
  static capture(source, upload) {
    const after = source.model?.reply || "";
    const text = getUploadMarkdown(upload);
    const change = changedRange(source.before, after);
    const positions = [];
    for (
      let position = after.indexOf(text);
      position !== -1;
      position = after.indexOf(text, position + text.length)
    ) {
      if (position < change.newEnd && position + text.length > change.start) {
        positions.push(position);
      }
    }
    if (positions.length !== 1) {
      return null;
    }
    return new OfficeUploadReference(source, upload, text, positions[0], after);
  }

  constructor(source, upload, text, start, expectedRaw) {
    this.model = source.model;
    this.draftKey = source.draftKey;
    this.upload = upload;
    this.text = text;
    this.start = start;
    this.expectedRaw = expectedRaw;
    this.valid = true;
    this.operationKey = crypto.randomUUID();
  }

  isCurrent(composer) {
    return (
      this.valid &&
      composer.model === this.model &&
      this.model.draftKey === this.draftKey &&
      this.model.reply === this.expectedRaw &&
      this.expectedRaw.slice(this.start, this.start + this.text.length) ===
        this.text
    );
  }

  rebase(before, after) {
    if (!this.valid || this.expectedRaw !== before) {
      this.valid = false;
      return;
    }
    const change = changedRange(before, after);
    if (change.oldEnd <= this.start) {
      this.start += change.newEnd - change.oldEnd;
    } else if (change.start < this.start + this.text.length) {
      this.valid = false;
      return;
    }
    this.expectedRaw = after;
    this.valid =
      after.slice(this.start, this.start + this.text.length) === this.text;
  }

  async replace(composer, appEvents, result) {
    if (!this.isCurrent(composer)) {
      return false;
    }
    const index =
      this.expectedRaw.slice(0, this.start).split(this.text).length - 1;
    appEvents.trigger(
      "composer:replace-text",
      this.text,
      standaloneOfficeUrl(result),
      {
        regex: new RegExp(escapeRegExp(this.text), "g"),
        index,
        skipNewSelection: true,
      }
    );
    this.valid = false;
    await new Promise((resolve) => next(resolve));
    return true;
  }
}
