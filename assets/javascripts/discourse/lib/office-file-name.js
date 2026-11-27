export function singleLineName(value) {
  return (typeof value === "string" ? value : "")
    .normalize("NFC")
    .replace(/\s+/gu, " ")
    .replace(
      /[\u0000-\u001F\u007F-\u009F\u200B\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]/gu,
      ""
    )
    .replace(/ +/g, " ")
    .trim();
}

export function officeFileStem(value, fileType) {
  return singleLineName(value)
    .replace(new RegExp(`(?: *\\.${fileType})+$`, "i"), "")
    .trim();
}

export function suggestedFileName(
  composerModel,
  fileType,
  defaultName,
  today = new Date()
) {
  const title =
    singleLineName(composerModel?.title) ||
    singleLineName(composerModel?.topic?.title) ||
    defaultName;
  const stem =
    title.replace(new RegExp(`(?: *\\.${fileType})+$`, "i"), "").trim() ||
    defaultName;
  const date = [
    today.getFullYear(),
    String(today.getMonth() + 1).padStart(2, "0"),
    String(today.getDate()).padStart(2, "0"),
  ].join("-");
  return `${stem}_${date}.${fileType}`;
}
