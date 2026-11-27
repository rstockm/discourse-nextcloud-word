# Proposal: Kanonische Share-Links statt Editor-Direktlinks

## Why

Der richdocuments-Direktlink liefert keine OpenGraph-Daten. Deshalb pflegte das
Plugin eine eigene Onebox-Engine samt CSS und einem Geometrietest gegen
Discourse-Interna. Die kanonische Nextcloud-Share-URL liefert diese Metadaten
selbst und öffnet die Datei weiterhin im Editor. Die Vorschau kann damit wieder
vollständig bei Discourse liegen.

## What Changes

- `Shares#public_share_url` erzeugt für ungeschützte Ergebnisse die kanonische
  Form `/s/<token>` statt des Editor-Direktlinks.
- Die plugin-eigene Onebox-Engine, ihre Specs, das Onebox-CSS und der
  Geometrietest werden ersatzlos entfernt.
- Eine idempotente Migration stellt bestehende Beiträge mit Direktlink auf die
  kanonische Form um. Sie schreibt den Rohtext direkt, damit
  `CollaborationRestore`-Zustände wie `ended` erhalten bleiben.
- Die Wiederverwendung einer bereits angewendeten Anhang-Überführung vergleicht
  künftig den Share-Token statt der exakten URL, damit die migrierte Linkform
  keinen zweiten Nextcloud-Upload auslöst.
- Beide URL-Formen bleiben als Eingabe erkennbar; Altdirektlinks und ein
  Rollback auf die vorherige Plugin-Version funktionieren weiter.
- Beim ersten Öffnen eines kanonischen Links pro Browser fragt Nextcloud einmalig
  nach einem vorausgefüllten Gastnamen. Danach öffnet sich der Editor ohne
  weiteren Klick. Das ist eine Eigenschaft der Nextcloud-Share-Seite, keine
  Plugin-Interaktion.

## Capabilities

**New Capabilities:**
- `office-composer`: Dokumentlinks, Vorschau und Erhalt bestehender
  Rückholbindungen.

**Modified Capabilities:**
- Keine. `openspec/specs/` ist derzeit leer; die Delta-Spec legt die neue
  Capability an.

## Impact

- Code: `lib/discourse_nextcloud_office/shares.rb`, `office_url.rb`,
  `attachment_promotion_service.rb`, neuer
  `share_link_migration.rb`, `lib/tasks/nextcloud_office.rake`, `plugin.rb`,
  Onebox-CSS.
- Daten: `posts.raw` und `nextcloud_office_collaboration_restores` der
  Direktlink-Beiträge. Promotion-Zeilen bleiben gebunden; nur ihr
  Wiederverwendungsvergleich ändert sich.
- Betrieb: neuer Rake-Task `nextcloud_office:migrate_share_links` mit
  `DRY_RUN=1`, Deployment auf der Testinstanz, Rückweg über die vorherige
  Plugin-Version.
- Nicht betroffen: Discourse-Uploads, fremde Nextcloud-Dateien und die
  Dateirechte-Ableitung.
