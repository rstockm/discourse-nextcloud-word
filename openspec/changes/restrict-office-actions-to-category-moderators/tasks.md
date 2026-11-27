# Tasks

## 1. Setting und gemeinsame Policy

- [x] 1.1 Offizielle Discourse-Quellen für Setting-Validierung, Composer-Kontext und Guardian mit Datum und SHA gegen Ziel-Core abgleichen. Boolesches Plugin-Setting mit DE/EN-Text und Abhängigkeitsprüfung hinzufügen; Default, ungültige Aktivierung, ausschließlich Admin-Zugriff nach späterem Entzug der Core-Voraussetzung und Anzeige im Admin-Browser prüfen.
- [x] 1.2 Gemeinsame Policy für gespeicherte Themen und Beiträge mit nativen Sicht-, Antwort- und Bearbeitungsrechten umsetzen. Fokussierte Specs: Kategorie-Mod ohne Staff-Rolle, globaler Admin ohne Gruppenmitgliedschaft, Ablehnung von Autor/globalem Moderator ohne passende Gruppe, falsche oder private Kategorie, private Nachricht, fehlendes Ziel auch für Admins und Kompatibilität bei ausgeschaltetem Schalter.

## 2. Composer und Cloud-Transfers

- [x] 2.1 Vorlagen, Upload-ID-Transfer und Multipart-Transfer serverseitig absichern. Request-Specs belegen berechtigte Aufrufe durch Kategorie-Mods und globale Admins, Ablehnung vor Nextcloud-Zugriff, unveränderten Upload-Besitzschutz, Zielbindung und neu geprüfte Rechte bei Retry. Kontext und Kompatibilität im Serververtrag dokumentieren.
- [ ] 2.2 Vorlagenmenü und Drag-&-Drop-Zielwahl an den bestätigten Composer-Kontext binden. QUnit belegt fehlenden Cloud-Zugang vor Veröffentlichung, normalen Forum-Upload, berechtigte Aktion im bestehenden Thema sowie keine falsche Einfügung nach Kontextwechsel oder serverseitiger Ablehnung.

## 3. Veröffentlichte Beiträge

- [x] 3.1 Überführung, Rückübernahme, beide Inventur-Endpunkte und Beitrags-Flags an die Policy anschließen. Request-Specs belegen Zugriff für Kategorie-Mods und globale Admins, keine Ausnahme für globale Moderatoren, Themenverschiebung, Rechteentzug vor Beitragsänderung und unveränderte Regel bei deaktiviertem Schalter. Bisherige Abfragebündelung für einen und mehrere Beiträge nachweisen.
- [x] 3.2 Beitragsaktionen im isolierten Chromium für berechtigte und unberechtigte Rollen prüfen; Betriebsdokumentation um Aktivierung, Verhalten bei neuen Themen und unveränderte Share-Rechte ergänzen.

## 4. Integrierte Verifikation

- [ ] 4.1 Strikte OpenSpec-Validierung und `bash script/check` ausführen. Ergebnisse und nicht ausführbare Prüfungen in der Projekt-Prüfmatrix festhalten.
