# Abnahmematrix gegen die vier Specs

Die nachfolgenden Tabellen dokumentieren die ursprünglichen Nachweise ab
2026-11-12. Der Review-Branch bestand zusätzlich **294 Backend-, 39 Chromium-
und 68 QUnit-Tests**, einschließlich des zuvor offenen Composer-Menüfalls
bei aktiver Kategorie-Beschränkung. Weitere Details: [Verifikation](verification.md).

Jede Zeile nennt das Szenario aus dem Change und den
Nachweis, der es lokal belegt. „Stub" bedeutet: Nextcloud antwortet über
gestubbte WebDAV-/OCS-Antworten (WebMock), kein echter Server.

## office-upload-destination (Change `choose-office-upload-destination`)

Nachweisstand: 245 Plugin-Specs, 31 Systemtests, 51 QUnit-Tests, Lint/Typen,
Rubocop, OpenSpec strikt, Whitespace (vollständiger `bash script/check` grün).

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Nativer Upload vor Zielwahl | `spec/system/office_document_spec.rb` (Anhang vorhanden, kein Busy-Zustand, dann Entscheidung); `test/javascripts/integration/office-upload-completion-test.gjs` (12 echte Editorfälle) | grün |
| Forum/Abbruch ohne Seiteneffekt | `test/javascripts/acceptance/office-destination-test.js` (Forum-Standard, Escape, Schließen), `office-native-choice-test.js` (Forum lässt Bytes unverändert) | grün |
| Nextcloud ersetzt nur die Zielreferenz | `office-native-choice-test.js` beide Editoren, sechs Formate; Integrationstests für Duplikate/gleiche IDs | grün |
| Transferfehler/unklarer Ausgang | `office-native-choice-test.js` (Fehler, Retry mit gleichem Key), Request-Specs (502/409/504) | grün (Stub) |
| Mehrere gleichnamige Dateien | `office-native-choice-test.js`, Modell-/Request-Specs für Promotion-Eindeutigkeit | grün |
| Entwurfswechsel/entfernte Referenz | `office-native-choice-test.js` (geänderter Entwurf, Referenz entfernt, Ergebnis bleibt über die Liste erreichbar) | grün |
| Fremde Upload-ID / fehlende Sitzung | `spec/requests/office_upload_transfers_spec.rb` (fremd, 404; anonym/API-Key/CSRF; secure Upload; Limits) | grün |
| Öffentlichkeitshinweis, Passwortschutz | QUnit/Systemtests (Hinweis sichtbar), Request-Spec (Passwort-Downgrade abgelehnt) | grün (Stub) |
| Private Kontexte | Systemtest nutzt sichtbaren Hinweis unabhängig vom Kontext; keine Rechteübernahme | grün (Hinweistext) |
| Keine Quelldateilöschung/-synchronisation | `office_upload_transfers_spec.rb` und `office_attachment_promotions_spec.rb` (`no DELETE`, Upload bleibt), README/Runbook | grün |
| Tastatur/Viewports | Systemtests: Fokus im Dialog, Geometrie 1440×1000, 1024×900, 768×1024, 320×800 für Zielwahl und Promotion; Erstellungsdialog zusätzlich Tab/Escape/Enter | grün (lokal) |

## office-attachment-promotion

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Autor/Admin/Moderator berechtigt | `spec/requests/office_attachment_promotions_spec.rb` (Autor, Admin, Moderator) | grün |
| Fremder Nutzer/Wiki-Editor, Editierfrist | dieselbe Datei (404 ohne Mutation) | grün |
| Mehrfachvorkommen/gleiche Datei | dieselbe Datei (nur gewählte Referenz ersetzt) | grün |
| Fremde Upload-/Referenz-ID | dieselbe Datei (404, kein Remote-Aufruf) | grün |
| Verifizierter Transfer vor Revision | dieselbe Datei (Datei/Share verifiziert, dann Revision), Storage-Specs | grün (Stub) |
| Geänderter Beitrag | dieselbe Datei (`post_changed`, keine Revision, Ergebnis bleibt, Retry ohne PUT) | grün |
| Reguläre Revision, eigener Absatz | dieselbe Datei (Editor, Änderungsgrund, Nachbartext, andere Vorkommen/Beiträge/Revisionen unverändert) | grün |
| Doppelaufruf/Replay nach Purge | Request-Spec (ein Ergebnis), Modell-Spec (`Operation.delete_all` danach lesbar) | grün |
| Native Beitragsaktion | `spec/system/office_promotion_spec.rb` (Aktion nur im „…“-Menü, nur bei Office-Anhang, Label „Edit together online“, Autor führt aus, Fremder sieht sie nicht, Fehler ohne Beitragsänderung); `plugin.rb`-Serializerflag | grün |
| Keine Löschung/Synchronisation | Request-/Systemtests (`no DELETE`, Upload bleibt), Runbook | grün |

## office-collaboration-toggle

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Vorlage ohne Discourse-Upload übernehmen | `spec/requests/office_collaboration_endings_spec.rb` (öffentlicher Download ohne Zugangsdaten, Inhaltsprüfung, neuer Upload, Ersetzung; keine Remote-Mutation) | grün (Stub) |
| Überführten Anhang übernehmen | dieselbe Datei (Link wird ersetzt, kein zweiter Download nach Erfolg) | grün (Stub) |
| Nur berechtigte Nutzer | dieselbe Datei (fremder Nutzer, fremder Digest, 404 ohne Download) | grün |
| Download-/Paket-/Upload-Fehler | dieselbe Datei (geschützte oder gesperrte Freigabe 422, ungültiges Paket 415, Beitrag bleibt) | grün |
| Beitrag geändert | dieselbe Datei (`post_changed`, keine Revision, Link bleibt, Retry ohne zweiten Download) | grün |
| Nextcloud bleibt unverändert | dieselbe Datei (`no DELETE`, keine OCS-Mutation, Systemtest prüft erhaltene Datei/Freigabe) | grün |
| Erneutes Aktivieren | Systemtest (Anhang danach wieder überführbar) | grün |
| Icon-only mit Tooltip | `spec/system/office_end_collaboration_spec.rb`, `office_promotion_spec.rb` | grün |
| Tastatur/Geometrie | `office_end_collaboration_spec.rb`/bestehende Dialogtests | grün (lokal) |

## office-composer: Onebox-Kartenbeschriftung (Change `label-office-onebox-cards`)

Nachweisstand: 275 Backend-, 35 System-, 63 QUnit-Tests, `bash script/check`
grün am 2026-11-12; Live-Prüfung mit einem dedizierten Testkonto und Testthema.

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Keine Überschreibung | QUnit (leere Texte lassen Quelltext und Beschreibung stehen); live zeigen alle vier Karten die Nextcloud-Texte | grün |
| Überschriebene Texte | QUnit (Decorator setzt beide Texte, Linkziel bleibt); i18n-Override-Weg durch den bestehenden Site-Text-Systemtest belegt | grün (lokal) |
| Nur ein Text gesetzt | QUnit (einzeln gesetzte Texte ersetzen nur ihre Stelle) | grün |
| Leeren als Ausschalten | QUnit (`displayText` behandelt leer, leerzeichen-only und fehlend als „kein Override“); Live-Prüfung ohne Override | grün |
| Dateiname mit Präfix | QUnit (UUID-Regel); live `fcddb501-…-Testing.xlsx` → `Testing.xlsx`, `href` unverändert | grün |
| Dateiname ohne Präfix | QUnit (kein Treffer, keine Änderung) | grün |
| Nur ein Präfix | QUnit (kein Anzeigename übrig, unverändert) | grün |
| Fremde Onebox im selben Beitrag | QUnit (fremder Origin, fremder Pfad, andere Onebox-Klasse bleiben unangetastet); live keine fremde Karte im Thema | grün |
| Keine konfigurierte Base-URL | QUnit (keine Änderung) | grün |
| Wiederholtes Rendern | QUnit (zweiter Lauf ändert nichts, genau eine Markerklasse) | grün |
| Nicht angemeldeter Leser | Keine Live-Prüfung möglich (Instanz leitet anonym auf `/login`); Initializer ohne `currentUser`-Bedingung, Dekoration im Unit-Test direkt geprüft | teilweise belegt |
| Unerwartetes Markup | QUnit (fehlendes `p` bricht nicht, übrige Stellen werden gesetzt) | grün |

## Ältere Specs (Migrations-Change)

Weiterhin gültig für `office-composer`, `office-request-security`,
`office-storage-operations`, `office-plugin-lifecycle`; die Upload-Zielwahl
oben ersetzt fachlich den früheren automatischen Upload-Vertrag.

Stand der älteren Nachweise: 2026-11-07 mit damals 203 Plugin-Specs, 28
Systemtests, 16 QUnit-Tests.

Legende: **grün** = automatisierter Nachweis vorhanden, **manuell** = nur auf
einer echten Instanz prüfbar, **offen** = noch nicht geprüft.

## office-composer

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Neue Datei in beiden Editoren | `spec/system/office_document_spec.rb` (Markdown/Rich, Link + Originaltext) | grün |
| Alleinstehende URL ohne Markdown-Linklabel | Exakter QUnit-Einfügetext; Systemtests für Vorlagen/Uploads in beiden Editoren prüfen serialisiertes Markdown und angrenzenden Text | grün |
| Kanonische Share-Links als Dokumentziel | `shares_spec` (erzeugte URL), Request- und Systemtests für Vorlagen, Uploads und Passwort-Shares | grün (Stub) |
| Öffnen mit einmaliger Gastnamen-Bestätigung | am 2026-11-12 live: erster Link pro Browser bestätigt den vorausgefüllten Gastnamen, danach öffnet der Editor ohne Rückfrage; Direktlink ohne Rückfrage | grün (live) |
| Vorschau ausschließlich durch Discourse | am 2026-11-12 live: `allowlistedgeneric`-Karten mit Dateiname und Bild, kein Plugin-CSS, kein Überlauf | grün (live) |
| Überarbeiteter Erstellungsdialog | QUnit: drei Typen, feste Endung, korrekter Request, Retry; Systemtest: bündige volle Felder, Tastatur, Geometrie auf vier Viewports | grün (lokal) |
| Abbrechen oder Fehler | `test/javascripts/acceptance/office-document-test.js` (cancel, Fehler/Retry), Systemtest deutscher Fehlerfluss | grün |
| Erfolgreiche Übertragung | QUnit (sechs Formate, Multipart), Systemtest ODS-Upload in beiden Editoren | grün (Stub) |
| Download/Übertragung fehlgeschlagen | QUnit (Fehler ohne Link, Key-Wiederverwendung) | grün |
| Entwurfswechsel während einer Anfrage | QUnit (kein Einfügen in fremden Entwurf, `lastResult`) | grün |
| Zwei Dateien mit gleichem Namen | Request-Spec (zwei Pfade, zwei Shares), QUnit (stabiler Key je Datei) | grün (Stub) |
| Dialog per Tastatur | Systemtest: Fokus im Namensfeld, Tab zum Passwort, Escape, Enter sendet | grün |
| Deutsche Oberfläche | Systemtest mit `locale=de`: Titel, Labels, Hinweis, Fehlermeldung | grün |

## office-request-security

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Gefälschter Origin und alter Browser-Key | `spec/requests/operations_controller_spec.rb` (anonym, Origin ohne Token → 403) | grün |
| Fehlender CSRF-Nachweis | dieselbe Datei (`csrf_failed`, echtes `allow_forgery_protection`) | grün |
| API-Key statt Sitzung | `session_required` vor jeder Action | grün |
| Nextcloud mit sensiblen Fehlerdaten | `secret_handling_spec.rb`, `secret_hygiene_spec.rb`, Client-Spec (keine Rohantworten) | grün |
| Fremdes Operationsergebnis | Request-Spec (IDOR → 404, `no-store`) | grün |
| ZIP als docx getarnt | `package_validator_spec.rb`, Request-Spec (415, kein Remote-Call) | grün |
| Gefährliche Paketstruktur | Traversal, Symlink, Duplikate, DTD/Entities, defektes XML | grün |
| Größe/Archivbudget | Limits- und Validator-Specs (413, Budgets) | grün |
| Anfragelimit | Rate-Limit-Specs (429, Retry-After, Slots) | grün |
| Manipulierte URL oder Redirect | `nextcloud_client_spec.rb` (keine Redirects, `downloadUrl` abgelehnt, private IPs) | grün |
| Share-Passwort nicht in Logs/Antworten | Canary-Specs, Parameterfilter | grün (nur Rails-Logs) |

## office-storage-operations

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Kollision oder konkurrierender Upload | `webdav_spec.rb` (If-None-Match, 412, parallele PUTs), Request-Spec gleiche Namen | grün (Stub) |
| Doppelklick oder verlorene Antwort | Request-Spec Replay ohne Mutation, QUnit Doppel-Submit | grün (Stub) |
| Veränderte Nutzlast | Fingerprint-Konflikt → 409 | grün |
| Share-Erstellung erfolgreich | `shares_spec.rb` (JSON, Typ 3, Rechte 3, URL-Prüfung) | grün (Stub) |
| Passwortpolicy nicht erfüllt | Share-Spec (Policy-Fehler, kein Downgrade) | grün (Stub) |
| Share existiert trotz verlorener Antwort | Request-Spec Wiederfindung statt Neuanlage | grün (Stub) |
| Bereinigung nicht möglich | keine automatische Löschung; `purge_completed!` nur lokal | grün |
| Lokale Aufbewahrungsfrist | Modell-Spec (`purge_completed!`, 7 Tage, 500 pro Lauf) | grün |
| Discourse-Mitgliedschaft endet | keine Rechteableitung; Link bleibt öffentlich | Design, nicht testbar |

## office-plugin-lifecycle

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Plugin deaktiviert/nicht konfiguriert | `plugin_boot_spec.rb`, `configuration_spec.rb` (503 `not_configured`) | grün |
| Qualitätsprüfung | `bash script/check` (Lint, Typen, Rubocop, OpenSpec, Specs, QUnit) | grün |
| Produktiver Zielstand weicht ab | [operations.md](operations.md) Kompatibilitätsliste | offen (echte Instanz) |
| Erfolgreicher Umstieg | [operations.md](operations.md) Cutover | offen (echte Instanz) |
| Rücknahme der Aktivierung | [operations.md](operations.md) Rollback; Boot-Spec (Deaktivierung löscht nichts) | teilweise grün |

## Echte Testinstanz

Stand: 2026-11-06. Discourse 2026.10.0, Nextcloud 35.0.2, Nextcloud Office
12.0.1, Collabora CODE 26.04.5.2. Nur synthetische Dateien im Ordner
des Testkontos; keine Nutzerdateien. Nachweise sind lokale, nicht
versionierte Probes.

| Szenario | Nachweis | Status |
| --- | --- | --- |
| Backend-Smoke DOCX/XLSX/PPTX inkl. Replay | `office-poc-smoke.rb` (drei Vorgänge `completed`, identische Wiederholung) | grün |
| Share-Rechte unverändert 3 | OCS-Prüfung im Adapter; nach Abschalten der Föderation öffentlicher Links keine Aufweitung | grün |
| Editor öffnen, bearbeiten, speichern | `collabora-poc.cjs` mit `OFFICE_POC_EDIT=1` (Document_Loaded, `Action_Save_Resp` true, Änderung per WebDAV sichtbar) | grün (DOCX) |
| Editor DOCX Persistenz | Nach dem Speichern per WebDAV geladen; Textmarker `PoC-save-format-0-20261106` in `word/document.xml` enthalten | grün |
| Editor XLSX/PPTX öffnen | `collabora-poc.cjs` (HTTP 200, Container sichtbar, `mapLoaded` true) | grün |
| Editor XLSX/PPTX automatisiert bearbeiten/speichern | Selektor `.leaflet-cursor` ist textdokument-spezifisch; nach drei Fehlversuchen gestoppt | offen (Nutzerabnahme) |
| Direkter Office-Link ohne Passwort | `probe-office-isolation.py` (HTTP 200, nur Zieldatei) | grün |
| Passwortgeschützter Direktlink | `probe-office-password.py` (frische anonyme Sitzung: HTTP 500, kein Passwortfeld) | blockiert, Fallback akzeptiert |
| Passwortgeschützter kanonischer Link | `probe-office-password.py` (HTTP 303 → `/authenticate/`) | grün |
| Einzeldatei-Isolation | `probe-office-isolation.py`: zwei Geschwisterdateien; kein Leak über Pfadmanipulation, Token-Tausch (404) oder öffentliches DAV (401) | grün |
| Sechs Uploadformate (Backend) | `office-poc-six-formats.rb`: DOCX/XLSX/PPTX/ODT/ODS/ODP je Direktlink, Replay identisch, Dateien byte-identisch per WebDAV | grün |

## Nicht abgedeckt

- Composer-/Upload-E2E im echten Forum (nur Backend und öffentlicher Link geprüft).
- Reale Mobilgerät-Ansicht (nur lokale Geometrie bei 320 px).
- Passwort-Eingabe im Browser (nur Weiterleitung zur Nextcloud-Anmeldung geprüft).
- Reale Share-Passwortrichtlinien und automatische Rechte-Erweiterungen
  (WebMock-Stubs; ein realer Rechte-Konflikt wurde erkannt und abgeschaltet).
- Reverse Proxy (Body-Limits, Timeouts, TLS-Terminierung).
- Logster-/Proxy-Persistenz jenseits der von Rails erfassten Meldungen.
- Hilfsmittelgestützte WCAG-2.2-AA-Prüfung (bisher nur Fokus/Keyboard/Geometrie).
- Ausführung des CI-Workflows auf GitHub.
