# Proposal

## Why

Betreiber sollen Cloud-Transfers des Office-Plugins auf globale Admins und
die für ein Thema zuständigen Kategorie-Moderatoren beschränken können, ohne
normale Discourse-Anhänge oder allgemeine Beitragsrechte einzuschränken.

## What Changes

- Ein standardmäßig ausgeschalteter Schalter in den Plugin-Einstellungen
  beschränkt bei Aktivierung Vorlagen, Drag & Drop nach Nextcloud, die
  Überführung veröffentlichter Anhänge und die Rückübernahme auf
  globale Admins und Kategorie-Gruppenmoderatoren. Autorenschaft oder die
  globale Moderatorenrolle allein reichen nicht.
- Ein neues Thema muss zuerst veröffentlicht werden. Bei Antworten in
  bestehenden Themen ist deren gespeicherte Kategorie maßgeblich.
- Ausgeschaltet gelten die bisherigen Regeln je Ablauf unverändert.

## Capabilities

### New Capabilities

- `office-category-moderation-policy`: Optionaler, serverseitig erzwungener
  Rollenfilter für Cloud-Aktionen im Composer und an Beiträgen.

### Modified Capabilities

Keine archivierten Haupt-Specs vorhanden. Die neue Policy ergänzt die noch
aktiven Änderungen `migrate-office-integration-to-plugin`,
`choose-office-upload-destination`, `toggle-nextcloud-editing` und
`harden-office-lifecycle-and-ui`; sie ersetzt deren Rollenregeln nur bei
eingeschaltetem Schalter.

## Impact

Betroffen sind Admin-Einstellungen, Plugin-Endpunkte, Composer-Aktionen und
Beitragsmenüs. Globale Admins brauchen keine Moderationsgruppenmitgliedschaft;
die übrigen Prüfungen einschließlich eines veröffentlichten Zielthemas gelten
auch für sie. Der Schalter
ändert keine Nextcloud-Freigaben oder Dateirechte, widerruft keine Links,
löscht keine Dateien und führt keine Synchronisation ein.
