# Proposal: Office-Onebox-Karten im Plugin beschriften

## Why

Discourses eingebaute Onebox zeigt für kanonische Share-Links die Metadaten der
Nextcloud-Seite: `og:site_name` als Quelle, den Slogan als Beschreibung und
`og:title` als Dateinamen. Auf der Testinstanz erscheinen dadurch „Nextcloud“,
„Nextcloud - ein sicherer Ort für all deine Daten“ und der technische
UUID-Präfix des Dateinamens. Eine Anpassung des Nextcloud-Themings wäre
instanzspezifisch, würde den Namen vor den Slogan zwingen und die
Updatefähigkeit der Cloud berühren.

## What Changes

- Ein neuer Plugin-Initializer dekoriert nach dem Rendern ausschließlich die
  Karten des eigenen Nextcloud-Share-Origins (öffentliche API
  `api.decorateCookedElement`).
- Quelltext und Beschreibung werden über die Plugin-Texte
  `nextcloud_office.onebox.source` und `nextcloud_office.onebox.claim`
  überschreibbar. Die Vorgabe ist bewusst leer: ohne Überschreibung bleiben die
  von Nextcloud gelieferten Texte sichtbar. Leere Werte sind damit auch der
  Ausschalter.
- Der UUID-Präfix verschwindet nur aus dem angezeigten Dateinamen. Rohtext,
  `href`, `data-onebox-src` und der echte Dateiname bleiben unverändert.
- Icon und Vorschaubild bleiben die von Nextcloud gelieferten Ressourcen; es
  wird nichts ersetzt oder gebündelt.
- `nextcloud_office_base_url` wird als Client-Setting exponiert, damit der
  Decorator fremde Oneboxen sicher ausschließen kann.

## Capabilities

**New Capabilities:**
- Keine. Die Darstellung gehört zur bestehenden Capability `office-composer`;
  `openspec/specs/` ist noch leer, die Delta-Spec legt sie an.

**Modified Capabilities:**
- `office-composer`: Ergänzung um die Anzeige-Regeln der Linkkarte.

## Impact

- Code: neuer API-Initializer und Helfer unter `assets/javascripts/`,
  `config/settings.yml`, `config/locales/client.*.yml`.
- Daten: keine. Weder Beitragsrohtext noch Bindungen, Shares oder Dateien
  werden geschrieben.
- Betrieb: reine Anzeigeänderung ohne Migration; Rollback durch Leeren der
  Texte oder Entfernen des Initializers.
- Nicht betroffen: Nextcloud-Theming und -Branding, Share-Links, Uploads,
  Dateirechte.
- Grenze: Der Decorator wirkt nur im Browser. E-Mail, API, RSS und Crawler
  sehen weiterhin die von Nextcloud gelieferten Texte samt UUID-Präfix.
