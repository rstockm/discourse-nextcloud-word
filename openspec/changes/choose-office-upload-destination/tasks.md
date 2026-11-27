# Tasks

Planung und anschließend lokale MVP-Implementierung vom Nutzer am 2026-11-10
beauftragt. Deployment und Weiterentwicklung anschließend ausdrücklich
freigegeben; der erste Deploymentversuch scheiterte vor jeder Runtime-Änderung
am Cloudron-Backup (Platzmangel). Live-Dokumenttests und Archivierung bleiben
gesondert freizugeben. Siehe Betriebsrunbook.
Specs definieren das Soll, vorhandene Dateien oder historische Tests sind keine
Umsetzung dieses Changes.

Stand 2026-11-10: der wartende Resolver wurde nach einem reproduzierten
Lifecycle-Risiko verworfen. Der Nutzer hat stattdessen Variante B bestätigt:
nativer Upload inklusive Anhangseinfügung vollständig abschließen, danach
unabhängig auswählen und gegebenenfalls separat die Referenz ersetzen.
Kein Core-Patch. Die bisherigen zwei Charakterisierungstests und 18/18 QUnit
sind historische Diagnose, noch kein Erfolg des neuen Gates. Nachweis:
[Gatenachweis](../../../docs/development/office-upload-integration-gate.md).

## 1. Native Uploadbindung nachweisen

- [x] 1.1 Fokussierte Integration auf Core `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` für vollständig abgeschlossenen nativen Upload vor Dialog und separaten gebundenen Referenzwechsel erstellen: Wechsel während Upload/Dialog/Transfer, entfernte Referenzen, identische Upload-IDs und gleiche Namen in beiden Editoren bestehen. Keine native Fortsetzung wartet auf den Dialog; bei fehlender sicherer Bindung stoppen, kein Core-/DOM-/wartender-Resolver-Fallback.
- [x] 1.2 Nach bestandenem Gate die konkrete Lifecycle-/Abschlussanbindung und native Referenzersetzung dokumentieren; Ziel-Core- und aktuelle offizielle Schnittstellen erneut vergleichen. Regression zeigt: Native Upload-Ablehnung und andere Resolver bleiben unverändert, und der Upload ist bereits vor Forum-/Nextcloud-Entscheidung ohne Busy-Zustand abgeschlossen.

## 2. Sichere Übertragung eines vorhandenen Uploads

- [x] 2.1 Upload-ID-basierte Payload/Route und Quellenleser ergänzen; Session/CSRF/Kontostatus, Upload-/UserUpload-Nachweis, Sichtbarkeit, Formate und Limits vor Remote-Mutation prüfen. Requesttests belegen eigenen/deduplizierten Upload, fremde ID, secure Upload, unzulässige URL/Parameter, anonymen Zugriff und Grenzwerte; Routen-/Fehlervertrag dokumentieren.
- [x] 2.2 Begrenzte Quellenlektüre über Discourse-Storage und Tempfile in bestehende Paket-/OperationRunner-/Share-Prüfungen integrieren; optionale Passwortvergabe und SHA-256-Verifikation vor Erfolg ergänzen. Tests für lokale und simulierte externe Stores, sechs echte Format-Fixtures, manipuliertes Paket, falsche Remote-Bytes, Timeout/Retry, Passwortfehler und Tempfile-Cleanup bestehen; Grenzen im Serververtrag festhalten.
- [x] 2.3 Bestehenden Nutzer-Key-/Ergebnisvertrag erhalten; Tests belegen identisches Replay, kontrollierten Konflikt bei geänderter Nutzlast, unveränderte alte Ergebnisse und keine Offenlegung von Passwörtern/Share-URLs in Fehlern oder Logs. Vorlagen-Erstellung bleibt grün.

## 3. Zielwahldialog im Composer

- [x] 3.1 FormKit-/Glimmer-Zielwahl mit Forum-Standard, Nextcloud-Bestätigung, festem Dateisuffix, optionalem Passwort und vollständigem Öffentlichkeitshinweis en/de implementieren; QUnit belegt Forum, Escape/Schließen, Bestätigung, Fehler sowie Abbruch nach Transferbeginn ohne falsche Rücknahmezusage.
- [x] 3.2 Alten direkten Office-Upload-Handler für diesen UI-Pfad ablösen und Zielwahl an den in Gruppe 1 belegten nativen Ablauf anschließen; Tests zeigen genau einen Uploadpfad, korrekte native Anhangsreferenz bei Forum/Fehler und eine alleinstehende URL bei verifiziertem Nextcloud-Erfolg. Originaltext und andere Anhänge bleiben erhalten; README-/Nutzungsbeschreibung aktualisieren.
- [x] 3.3 Begrenzte Dialogwarteschlange und sichere Ergebniswiederaufnahme ergänzen; QUnit-/Systemtests für mehrere gleichnamige/deduplizierte Office-Dateien, gemischte Dateitypen, Entwurfswechsel und entfernte Referenzen bestehen. Kein fremder Entwurf, doppelter Link oder verlorenes fertiges Ergebnis; Verhalten bei privaten Kontexten dokumentieren.

## 4. Veröffentlichte Anhänge berechtigt überführen

- [x] 4.1 Kleine dauerhafte Quellen-/Ersetzungszuordnung additiv migrieren, ohne alte Operationen zu ändern; Modell-/Migrationstests belegen referenzbezogene DB-Eindeutigkeit unabhängig vom auslösenden Autor/Staff, geschützte Ergebnisse und Wiederauffindbarkeit nach Journal-Purge. Retention/Fremdschlüssel dokumentieren; nötige dauerhafte Architekturergänzung als proposed ADR zur gesonderten Review vorlegen.
- [x] 4.2 Berechtigte Anhangsinventar-/Überführungsrouten und Quellreferenzprüfung ergänzen; Requesttests für Autor, Admin, Moderator, fremden Nutzer, Wiki-Editor, Bearbeitungsfrist/Sperre, gelöschten Beitrag, Rechteentzug und fremde Upload-/Referenz-ID bestehen. Neue Routen/Statusfelder dokumentieren, alten Operation-Status nicht für fremde Nutzer öffnen.
- [x] 4.3 Verifizierten Remote-Transfer mit regulärer gezielter PostRevisor-Revision und erwarteter Ausgangsfassung verbinden; Tests belegen richtigen Editor/Änderungsgrund, genau eine Zielreferenz, eigene URL-Zeile, erhaltene Nachbartexte/Codebeispiele/andere Vorkommen und unveränderte andere Beiträge/ältere Revisionen. Bei geändertem Beitrag 409 statt Überschreiben.
- [x] 4.4 Wiederanlauf getrennt für Remote-Erfolg und Referenzwechsel implementieren; Fault-Injection-/Paralleltests für Autor und Staff, verlorene Antworten, Crash nach Revision, Konflikt und bereits in Nextcloud bearbeitete Datei bestehen. Höchstens ein zugeordnetes Remote-Ergebnis, keine zweite erfolgreiche Ersetzung und keine erneute Befüllung der kollaborativen Datei; Incident-/Retry-Ablauf dokumentieren.
- [x] 4.5 Native Beitragsaktion über `post-menu-buttons` mit Glimmer-Komponente und Dateiauswahl/Bestätigung ergänzen; Systemtests prüfen autorisierte und nicht autorisierte Ansichten, mehrere Office-Anhänge, Mehrfachvorkommen, Abbruch, Transferfehler und Erfolg. Keine Legacy-Menü- oder HTML-String-Injektion; sichtbare Aktion und Rechtehinweis en/de dokumentieren.

## 5. Gesamtintegration und Abnahme

- [x] 5.1 Beide Editoren mit sechs Uploadformaten, privaten Kontexten, Passwort-Fallback und unverändertem Vorlagenablauf integrieren; echte Browser-Geometrie bei 1440×1000, 1024×900, 768×1024 und 320×800 sowie Fokus/Tab/Escape/Enter bestehen. Abnahmematrix den beiden neuen Specs zuordnen; Nachweise nur git-ignoriert und synthetisch.
- [x] 5.2 No-delete-/No-sync-Vertrag durch Integrationsnachweise absichern: Upload/Dateibytes und andere Referenzen bleiben nach Ersetzung vorhanden, kein eigener Löschauftrag und keine globale Cleanup-/Retention-Änderung; normale Discourse-Referenzpflege bleibt erhalten. Speicher-/Rollback-Hinweise in Runbook und README ergänzen.
- [x] 5.3 Vollständiges `bash script/check`, `npx --yes @fission-ai/openspec@1.15.0 validate choose-office-upload-destination --strict --no-interactive` und `git diff --check` ausführen; tatsächliche Ergebnisse und verbleibende Grenzen dokumentieren. Fehlende lokale Voraussetzungen oder echte Nextcloud-Abnahme ausdrücklich offen lassen, nicht als bestanden markieren.

## Workflow follow-up

- Nach Planreview separat die Implementierung beauftragen; keine automatische Apply-Ausführung aus der Planerstellung.
- Synthetische Live-Abnahme, Installation/Deployment mit Backup und Rückweg sowie Archivierung erst nach eigener Freigabe.
- Vor gemeinsamer Spec-Konsolidierung den automatischen Upload-Vertrag im aktiven Migrations-Change gezielt mit diesem neuen Soll versöhnen; übrige Anforderungen und historische Nachweise erhalten. Keine ungefragte Archivierung oder Änderung des alten Changes.
