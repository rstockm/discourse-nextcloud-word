# Proposal

## Why

Der [Plugin-Review](../../../docs/development/plugin-skill-review-2026-11-16.md)
zeigt Risiken bei Rückholung, Ressourcenlimits, UI und Topic-Abfragen. Nextcloud
garantiert für den geprüften WebDAV-Pfad keine atomare ETag-gebundene Löschung.

## What Changes

- **BREAKING:** „Als Discourse-Anhang übernehmen“ ersetzt den Link im Beitrag
  durch eine Kopie, beendet die Nextcloud-Zusammenarbeit aber nicht. Datei und
  Freigaben bleiben bestehen; die Oberfläche sagt dies vor der Bestätigung.
- Die Übernahme darf keinen Nextcloud-Schutz umgehen. Ohne nutzbaren öffentlichen
  Lesezugriff gibt es keine Kopie über das Dienstkonto.
- Bestehende Body-, Rate- und Parallelitätslimits auf die Übernahme anwenden
  und Inventur-GETs lesend begrenzen.
- Dateiendung der aktuellen Anhangsauswahl anzeigen, Composer-Ergebniszugänge
  stabil anbieten und Topic-Sichtbarkeitsflags gebündelt laden.

## Capabilities

### New Capabilities

Keine fachlich neue Capability.

### Modified Capabilities

- `office-collaboration-toggle`: nichtdestruktive Übernahme statt Löschung;
  ersetzt den Löschvertrag aus dem noch aktiven Change `toggle-nextcloud-editing`.
- `office-request-security`: Autorisierung und Ressourcenlimits.
- `office-attachment-promotion`: Formatwahl und gebündelte Sichtbarkeitsflags.
- `office-composer`: Ergebnis- und Historienzugänge.

Es gibt noch keine archivierten Hauptspecs; die bisherigen aktiven Changes
bleiben historisch unverändert. Für die Rückholung gilt im aktuellen Change
der neue nichtdestruktive Vertrag anstelle sämtlicher Rückhol-Requirements
von `toggle-nextcloud-editing`. Vor der späteren Archivierung werden beide
Deltas konsolidiert, da es derzeit keine Hauptspec als Ziel für `MODIFIED` gibt.

## Impact

Office-Rückholung, Inventuren, Serializer, Dialoge, Texte und Regressionstests.
Kein Herkunftsregister, keine neuen Schemaänderungen, keine Altlink-Migration
oder Lösch-Retrys. Keine Synchronisation, keine neuen Abhängigkeiten und kein
Deployment. Der vorhandene lokale Snapshot bleibt unverändert.
