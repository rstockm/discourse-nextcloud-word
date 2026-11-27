# Tasks

## 1. Quellen und sichere Client-Konfiguration

- [x] 1.1 Aktuelle offizielle Plugin-Vorlage, Client-Exposition und Onebox-/Modal-APIs mit Ziel-Core vergleichen; Quellenstand und Abweichungen in `docs/development/upstream-sources.md` dokumentieren.
- [x] 1.2 Rohes Base-URL-Setting aus Client-Settings entfernen und ausschließlich validierten Origin über eine belegte öffentliche API bereitstellen; Requesttests mit synthetischen Zugangsdaten, Pfad, Query und gültigem Origin bestehen.
- [x] 1.3 Initializer auf validierten Origin umstellen; Tests für fehlende und gültige Konfiguration sowie deaktiviertes Plugin bestehen.

## 2. Office-Karten

- [x] 2.1 Erkennung auf DOCX, XLSX, PPTX, ODT, ODS und ODP begrenzen; QUnit deckt Groß-/Kleinschreibung, UUID, fremde Origin, Namen ohne Office-Endung und fehlende Titel ab. Die akzeptierte Mehrdeutigkeit bei Ordnern mit Office-Endung dokumentieren.
- [x] 2.2 Tatsächliches Core-Onebox-Rendering und Dekoration im Integrationstest untersuchen; Attribute und fremde Karten bleiben unverändert; nicht mögliche Tests als offen dokumentieren.
- [x] 2.3 `label-office-onebox-cards` und Betriebsdokumentation hinsichtlich eingeschränkter Erkennung und Grenzen konsistent aktualisieren; Spezifikationskonflikt vor Archivierung auflösen.

## 3. Paket und UI

- [x] 3.1 MIT-`LICENSE` unverändert in Runtime-Archiv aufnehmen und `script/test-package-plugin` um bytegleichen Lizenznachweis erweitern; Pakettest besteht.
- [x] 3.2 Office-Dialoge mit tatsächlich aktiviertem Foundation Theme bei Desktop, Tablet und 320 px im Browser auf Padding, Überlauf und Überlappung prüfen; relevante Regressionstests ergänzen und Ergebnisse dokumentieren.

## 4. Review und Integration

- [x] 4.1 Entwicklungsdokumentation hinsichtlich Legacy-Abgrenzung, aktuellem Live-/Teststand, CI-Grenzen und unterstütztem Core-Stand aktualisieren; Widersprüche anhand vorhandener Nachweise prüfen.
- [x] 4.2 Fokussierte Tests, `bash script/check`, strikte Change-Validierung und `git diff --check` ausführen und tatsächliche Ergebnisse dokumentieren.
- [x] 4.3 GitHub-CI- und Update-Nachweis prüfen; ohne Push-Freigabe fehlenden Lauf ausdrücklich als offen dokumentieren.

## Workflow follow-up

- Push, Deployment und Archivierung nur nach jeweiliger ausdrücklicher Freigabe.
