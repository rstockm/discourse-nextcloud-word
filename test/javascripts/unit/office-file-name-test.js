import { module, test } from "qunit";
import {
  officeFileStem,
  singleLineName,
  suggestedFileName,
} from "discourse/plugins/discourse-nextcloud-office/discourse/lib/office-file-name";

module("Unit | Nextcloud Office | File name suggestion", function () {
  test("separates the fixed suffix without losing dots inside the name", function (assert) {
    for (const format of ["docx", "xlsx", "pptx"]) {
      assert.strictEqual(
        officeFileStem(` Plan.v2 .${format.toUpperCase()}.${format} `, format),
        "Plan.v2"
      );
      assert.strictEqual(officeFileStem(`.${format}`, format), "");
      assert.strictEqual(officeFileStem("\u200B\uFEFF", format), "");
    }
  });
  test("keeps Unicode word boundaries and removes invisible controls", function (assert) {
    for (const separator of [
      "\n\n",
      "\r\n",
      "\t",
      "\u00A0",
      "\u202F",
      "\u2028",
      "\u2029",
    ]) {
      assert.strictEqual(
        singleLineName(` A\u0308nderung${separator}Plan `),
        "Änderung Plan"
      );
    }
    assert.strictEqual(singleLineName(" \u200B\uFEFF\u202E\t "), "");
    assert.strictEqual(singleLineName("Plan 👩‍💻"), "Plan 👩‍💻");
  });

  test("uses the topic title for replies and a localized default for empty titles", function (assert) {
    const today = new Date(2026, 10, 6, 23, 59);
    assert.strictEqual(
      suggestedFileName(
        { title: " \u200B ", topic: { title: "Antwort\n\nPlan.docx" } },
        "docx",
        "Dokument",
        today
      ),
      "Antwort Plan_2026-11-06.docx"
    );
    for (const fallback of ["Document", "Dokument"]) {
      assert.strictEqual(
        suggestedFileName({ title: "\u00A0\uFEFF" }, "xlsx", fallback, today),
        `${fallback}_2026-11-06.xlsx`
      );
    }
    assert.strictEqual(
      suggestedFileName(null, "pptx", "Dokument", today),
      "Dokument_2026-11-06.pptx"
    );
  });

  test("adds one suffix and uses the local calendar date", function (assert) {
    const today = new Date(2026, 10, 7, 0, 1);
    for (const type of ["docx", "xlsx", "pptx"]) {
      assert.strictEqual(
        suggestedFileName(
          { title: `Plan .${type.toUpperCase()}.${type}` },
          type,
          "Document",
          today
        ),
        `Plan_2026-11-07.${type}`
      );
      assert.strictEqual(
        suggestedFileName({ title: `.${type}` }, type, "Document", today),
        `Document_2026-11-07.${type}`
      );
    }
  });
});
