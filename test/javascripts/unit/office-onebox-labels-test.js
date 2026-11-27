import { module, test } from "qunit";
import { registerOfficeOnebox } from "discourse/plugins/discourse-nextcloud-office/discourse/api-initializers/nextcloud-office-onebox";
import {
  decorateOneboxCards,
  displayText,
  fileNameWithoutUuid,
  isOwnShareUrl,
} from "discourse/plugins/discourse-nextcloud-office/discourse/lib/onebox-labels";

const BASE_URL = "https://next.example.com";
const SHARE_URL = `${BASE_URL}/s/a9P949ooPwHLmCs`;
const UUID = "fcddb501-52ec-482a-8ae4-6e6792edc575";

function buildCard({
  src = SHARE_URL,
  className = "onebox allowlistedgeneric",
  source = "Nextcloud",
  title = `${UUID}-Testing.xlsx`,
  description = "Nextcloud - a safe home",
  withDescription = true,
} = {}) {
  const root = document.createElement("div");
  root.innerHTML = `
    <aside class="${className}" data-onebox-src="${src}">
      <header class="source">
        <img src="${BASE_URL}/apps/theming/favicon/files?v=1" class="site-icon" alt="">
        <a href="${src}" target="_blank" rel="noopener">${source}</a>
      </header>
      <article class="onebox-body">
        <h3><a href="${src}" target="_blank" rel="noopener">${title}</a></h3>
        ${withDescription ? `<p>${description}</p>` : ""}
      </article>
    </aside>`;
  return root;
}

module("Unit | Nextcloud Office | Onebox labels", function () {
  test("registers only when enabled and a validated origin exists", function (assert) {
    for (const [enabled, origin, expected] of [
      [true, BASE_URL, true],
      [true, null, false],
      [false, BASE_URL, false],
    ]) {
      let decorator;
      const api = {
        container: {
          lookup(name) {
            return name === "service:site"
              ? { nextcloud_office_origin: origin }
              : { nextcloud_office_enabled: enabled };
          },
        },
        decorateCookedElement(callback) {
          decorator = callback;
        },
      };
      registerOfficeOnebox(api);
      assert.strictEqual(Boolean(decorator), expected);
    }
  });
  test("removes only a complete technical UUID prefix", function (assert) {
    assert.strictEqual(
      fileNameWithoutUuid(`${UUID}-Testing.xlsx`),
      "Testing.xlsx"
    );
    assert.strictEqual(
      fileNameWithoutUuid(`  ${UUID}-Plan v2.docx `),
      "Plan v2.docx"
    );
    assert.strictEqual(fileNameWithoutUuid("Testing.xlsx"), null);
    assert.strictEqual(fileNameWithoutUuid(`${UUID}-`), null);
    assert.strictEqual(fileNameWithoutUuid(`nicht-${UUID}-Testing.xlsx`), null);
    assert.strictEqual(fileNameWithoutUuid(null), null);
  });

  test("accepts only the configured origin and the plugin share paths", function (assert) {
    for (const url of [
      `${BASE_URL}/s/a9P949ooPwHLmCs`,
      `${BASE_URL}/index.php/s/a9P949ooPwHLmCs`,
    ]) {
      assert.true(isOwnShareUrl(url, BASE_URL), url);
    }
    for (const url of [
      "https://other.example.com/s/a9P949ooPwHLmCs",
      `${BASE_URL}/index.php/apps/files`,
      `${BASE_URL}/s/a9P949ooPwHLmCs?openfile=true`,
      `${BASE_URL}/s/a9P949ooPwHLmCs#fragment`,
      "http://next.example.com/s/a9P949ooPwHLmCs",
      "https://user:pass@next.example.com/s/a9P949ooPwHLmCs",
      "",
    ]) {
      assert.false(isOwnShareUrl(url, BASE_URL), url);
    }
    assert.false(isOwnShareUrl(SHARE_URL, ""));
    assert.false(isOwnShareUrl(SHARE_URL, "not a url"));
  });

  test("treats blank and missing translations as 'keep Nextcloud text'", function (assert) {
    assert.strictEqual(displayText(""), "");
    assert.strictEqual(displayText("   "), "");
    assert.strictEqual(displayText(undefined), "");
    assert.strictEqual(displayText("[de.nextcloud_office.onebox.source]"), "");
    assert.strictEqual(displayText("  Wiblio Office  "), "Wiblio Office");
  });

  test("only decorates cards with an identifiable supported office extension", function (assert) {
    for (const extension of ["docx", "XLSX", "pptx", "odt", "ODS", "odp"]) {
      const root = buildCard({ title: `${UUID}-Plan.${extension}` });
      decorateOneboxCards(root, { baseUrl: BASE_URL, source: "Office" });
      assert.strictEqual(
        root.querySelector("h3 a").textContent,
        `Plan.${extension}`
      );
      assert.strictEqual(
        root.querySelector("header.source a").textContent,
        "Office"
      );
    }
    for (const title of [
      "photo.png",
      "Folder",
      "Document",
      "Plan.pdf",
      "Plan.docx…",
      "",
    ]) {
      const root = buildCard({ title });
      const before = root.innerHTML;
      decorateOneboxCards(root, {
        baseUrl: BASE_URL,
        source: "Office",
        claim: "Edit",
      });
      assert.strictEqual(root.innerHTML, before, title);
    }
    const missing = buildCard();
    missing.querySelector("h3").remove();
    const before = missing.innerHTML;
    decorateOneboxCards(missing, { baseUrl: BASE_URL, source: "Office" });
    assert.strictEqual(missing.innerHTML, before, "missing title");
  });

  test("replaces visible texts but keeps links and attributes", function (assert) {
    const root = buildCard();
    decorateOneboxCards(root, {
      baseUrl: BASE_URL,
      source: "Wiblio Office",
      claim: "gemeinsam bearbeiten",
    });

    const card = root.querySelector("aside");
    const title = card.querySelector(".onebox-body h3 a");
    const source = card.querySelector("header.source a");
    const icon = card.querySelector("img.site-icon");

    assert.strictEqual(title.textContent, "Testing.xlsx");
    assert.strictEqual(source.textContent, "Wiblio Office");
    assert.strictEqual(
      card.querySelector(".onebox-body > p").textContent,
      "gemeinsam bearbeiten"
    );
    assert.strictEqual(title.getAttribute("href"), SHARE_URL);
    assert.strictEqual(card.getAttribute("data-onebox-src"), SHARE_URL);
    assert.strictEqual(
      icon.getAttribute("src"),
      `${BASE_URL}/apps/theming/favicon/files?v=1`
    );
    assert.true(card.classList.contains("nextcloud-office-onebox"));
  });

  test("empty texts leave the Nextcloud texts in place", function (assert) {
    const root = buildCard();
    decorateOneboxCards(root, { baseUrl: BASE_URL, source: "", claim: "" });

    const card = root.querySelector("aside");
    assert.strictEqual(
      card.querySelector("header.source a").textContent,
      "Nextcloud"
    );
    assert.strictEqual(
      card.querySelector(".onebox-body > p").textContent,
      "Nextcloud - a safe home"
    );
    assert.strictEqual(
      card.querySelector(".onebox-body h3 a").textContent,
      "Testing.xlsx"
    );
  });

  test("leaves other oneboxes and unrecognized cards untouched", function (assert) {
    for (const root of [
      buildCard({ src: "https://other.example.com/s/token" }),
      buildCard({ src: `${BASE_URL}/index.php/apps/files` }),
      buildCard({ className: "onebox" }),
    ]) {
      decorateOneboxCards(root, {
        baseUrl: BASE_URL,
        source: "Wiblio Office",
        claim: "gemeinsam bearbeiten",
      });

      const card = root.querySelector("aside");
      assert.strictEqual(
        card.querySelector("header.source a").textContent,
        "Nextcloud"
      );
      assert.strictEqual(
        card.querySelector(".onebox-body h3 a").textContent,
        `${UUID}-Testing.xlsx`
      );
      assert.false(card.classList.contains("nextcloud-office-onebox"));
    }
  });

  test("does nothing without a base URL", function (assert) {
    const root = buildCard();
    decorateOneboxCards(root, {
      baseUrl: "",
      source: "Wiblio Office",
      claim: "gemeinsam bearbeiten",
    });

    const card = root.querySelector("aside");
    assert.strictEqual(
      card.querySelector("header.source a").textContent,
      "Nextcloud"
    );
    assert.strictEqual(
      card.querySelector(".onebox-body h3 a").textContent,
      `${UUID}-Testing.xlsx`
    );
  });

  test("is idempotent", function (assert) {
    const root = buildCard();
    const options = {
      baseUrl: BASE_URL,
      source: "Wiblio Office",
      claim: "gemeinsam bearbeiten",
    };
    decorateOneboxCards(root, options);
    decorateOneboxCards(root, options);

    const card = root.querySelector("aside");
    assert.strictEqual(
      card.querySelector("header.source a").textContent,
      "Wiblio Office"
    );
    assert.strictEqual(
      card.querySelector(".onebox-body h3 a").textContent,
      "Testing.xlsx"
    );
    assert.strictEqual(
      root.querySelectorAll("aside.nextcloud-office-onebox").length,
      1
    );
  });

  test("skips missing elements instead of failing", function (assert) {
    const root = buildCard({ withDescription: false });
    decorateOneboxCards(root, {
      baseUrl: BASE_URL,
      source: "Wiblio Office",
      claim: "gemeinsam bearbeiten",
    });

    assert.strictEqual(
      root.querySelector("header.source a").textContent,
      "Wiblio Office"
    );
    assert.strictEqual(root.querySelector(".onebox-body > p"), null);
  });
});
