// Display-only labelling for link cards rendered by Discourse's built-in
// onebox. Post source, link targets, onebox attributes and Nextcloud resources
// are never modified; only visible text nodes change.

const UUID_PREFIX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}-/i;
const SHARE_PATH = /^\/(?:index\.php\/)?s\/[A-Za-z0-9-]{1,32}$/;
const OFFICE_FILE = /\.(?:docx|xlsx|pptx|odt|ods|odp)$/i;
const MISSING_TRANSLATION = /^\[[a-z]{2,3}(?:[_-][A-Za-z]{2,4})?\.[^\]]+\]$/;
const CARD_SELECTOR = "aside.onebox.allowlistedgeneric[data-onebox-src]";
const DECORATED_CLASS = "nextcloud-office-onebox";

export function fileNameWithoutUuid(text) {
  if (typeof text !== "string") {
    return null;
  }

  const trimmed = text.trim();
  const match = trimmed.match(UUID_PREFIX);
  if (!match) {
    return null;
  }

  const remainder = trimmed.slice(match[0].length).trim();
  return remainder === "" ? null : remainder;
}

export function isOwnShareUrl(candidate, baseUrl) {
  if (typeof baseUrl !== "string" || baseUrl === "") {
    return false;
  }

  const base = parseUrl(baseUrl);
  const url = parseUrl(candidate);
  if (!base || !url || base.protocol !== "https:") {
    return false;
  }
  if (url.origin !== base.origin || url.search || url.hash) {
    return false;
  }
  if (url.username || url.password) {
    return false;
  }

  return SHARE_PATH.test(url.pathname);
}

// An unset or blank translation (or a missing one) means "keep what
// Nextcloud delivered" rather than showing a placeholder in the card.
export function displayText(value) {
  if (typeof value !== "string") {
    return "";
  }

  const trimmed = value.trim();
  if (trimmed === "" || MISSING_TRANSLATION.test(trimmed)) {
    return "";
  }

  return trimmed;
}

export function decorateOneboxCards(root, { baseUrl, source, claim } = {}) {
  if (!root || typeof root.querySelectorAll !== "function") {
    return;
  }

  for (const card of root.querySelectorAll(CARD_SELECTOR)) {
    if (card.classList.contains(DECORATED_CLASS)) {
      continue;
    }
    if (!isOwnShareUrl(card.getAttribute("data-onebox-src"), baseUrl)) {
      continue;
    }

    const title = card.querySelector(".onebox-body h3 a");
    if (!title || !OFFICE_FILE.test(title.textContent.trim())) {
      continue;
    }
    const name = fileNameWithoutUuid(title.textContent);
    if (name) {
      title.textContent = name;
    }

    if (source) {
      const node = card.querySelector("header.source a");
      if (node) {
        node.textContent = source;
      }
    }

    if (claim) {
      const node = card.querySelector(".onebox-body > p");
      if (node) {
        node.textContent = claim;
      }
    }

    card.classList.add(DECORATED_CLASS);
  }
}

function parseUrl(value) {
  if (typeof value !== "string" || value === "") {
    return null;
  }

  try {
    return new URL(value);
  } catch {
    return null;
  }
}
