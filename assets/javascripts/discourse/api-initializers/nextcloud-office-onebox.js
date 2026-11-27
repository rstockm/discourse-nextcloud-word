import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";
import { decorateOneboxCards, displayText } from "../lib/onebox-labels.js";

// Separate initializer on purpose: the composer initializer requires a logged
// in user, while link cards must read the same for guests.
export function registerOfficeOnebox(api) {
  const settings = api.container.lookup("service:site-settings");
  const site = api.container.lookup("service:site");
  if (!settings.nextcloud_office_enabled || !site.nextcloud_office_origin) {
    return;
  }

  const baseUrl = site.nextcloud_office_origin;
  const source = displayText(i18n("nextcloud_office.onebox.source"));
  const claim = displayText(i18n("nextcloud_office.onebox.claim"));

  api.decorateCookedElement((element) => {
    decorateOneboxCards(element, { baseUrl, source, claim });
  });
}

export default apiInitializer(registerOfficeOnebox);
