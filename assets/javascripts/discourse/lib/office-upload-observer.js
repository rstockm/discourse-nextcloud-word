import { bind } from "discourse/lib/decorators";
import { UploadPreProcessorPlugin } from "discourse/lib/uppy-plugin-base";
import { composerTarget } from "./office-composer-target.js";

export default class OfficeUploadObserver extends UploadPreProcessorPlugin {
  static pluginId = "nextcloud-office-upload-observer";

  #sources = new Map();

  install() {
    this._install(this._complete);
    this.uppy.on("file-added", this._capture);
    this.uppy.on("upload-success", this._received);
    this.uppy.on("file-removed", this._discard);
    this.uppy.on("upload-error", this._discard);
  }

  uninstall() {
    this._uninstall(this._complete);
    this.uppy.off("file-added", this._capture);
    this.uppy.off("upload-success", this._received);
    this.uppy.off("file-removed", this._discard);
    this.uppy.off("upload-error", this._discard);
    this.#sources.clear();
  }

  @bind
  _capture(file) {
    const model = this.opts.composerModel;
    this.#sources.set(file.id, {
      model,
      target: composerTarget(model),
      draftKey: model?.draftKey,
      initialRaw: model?.reply || "",
    });
  }

  @bind
  _complete(fileIds) {
    return this._emitAllComplete(fileIds);
  }

  @bind
  _discard(file) {
    this.#sources.delete(file.id);
  }

  @bind
  _received(file, response) {
    const source = this.#sources.get(file.id);
    this.#sources.delete(file.id);
    if (source && response?.body) {
      this.opts.onResponse(response.body, {
        ...source,
        fileId: file.id,
        before: source.model?.reply || "",
      });
    }
  }
}
