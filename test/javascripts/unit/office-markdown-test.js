import { module, test } from "qunit";
import { standaloneOfficeUrl } from "discourse/plugins/discourse-nextcloud-office/discourse/lib/office-markdown";

module("Unit | Nextcloud Office | Standalone URL", function () {
  test("keeps direct and protected URLs unchanged on a separate line without labels", function (assert) {
    for (const url of [
      "https://cloud.example.com/index.php/apps/richdocuments/public?shareToken=SyntheticToken",
      "https://cloud.example.com/s/SyntheticProtectedToken",
    ]) {
      assert.strictEqual(
        standaloneOfficeUrl({ url, file_name: "Ignored [label].docx" }),
        `\n\n${url}\n\n`
      );
    }
  });
});
