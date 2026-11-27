# Serververtrag: Nextcloud Office

Stand: 2026-10-29. Maßgeblicher Entwicklungsvertrag des Changes
[`migrate-office-integration-to-plugin`](../../openspec/changes/migrate-office-integration-to-plugin/design.md).
Entwicklungs-MVP: Vorlagen-/Transfer-Endpoints erstellen Dateien und Shares,
Status liefert eigene abgeschlossene Ergebnisse, Composer-Dialog und nativer
Datei-Transfer sind implementiert. Nextcloud ist in Tests synthetisch gestubbt;
ein echter Collabora-/Nextcloud-Abnahmelauf fehlt weiterhin.

## Endpoints und Authentifizierung

| Methode/Pfad (Präfix `/nextcloud-office`) | Zweck |
| --- | --- |
| `POST /documents` | Vorlage, JSON |
| `POST /transfers` | Office-Datei, Multipart |
| `POST /upload-transfers` | Bereits abgeschlossener eigener Discourse-Upload, JSON; neue lokale Zielwahl |
| `GET /operations/:operation_key` | eigener Vorgangsstatus |

Discourse-CSRF bleibt aktiv. Plugin muss aktiviert und konfiguriert sein;
erforderlich sind Browser-Sitzung und aktives, nicht gesperrtes Konto. API-Keys
werden abgelehnt, auch wenn Core sie sonst vom CSRF-Schutz ausnimmt. Origin und
der alte Theme-Key sind keine Authentifizierung. CSRF-Token über den nativen
Discourse-AJAX-Weg senden; kein eigenes Browser-Secret.

### Eigener nativer Upload: lokale Erweiterung vom 2026-11-10

Change: [choose-office-upload-destination](../../openspec/changes/choose-office-upload-destination/design.md).
Diese Route ist lokal implementiert, aber noch nicht an den Produktdialog
angeschlossen oder deployed. Der bisherige Browser-Transfer bleibt bis zur
gesondert geprüften UI-Umstellung unverändert.

`POST /nextcloud-office/upload-transfers.json` verlangt Stringfelder
`upload_id` (positive dezimale ID), `destination: "nextcloud"`, `file_name`,
`file_type`, `operation_key` und optional `share_password`. Keine Dateibytes,
Client-Download-URLs oder strukturierten IDs. Forum/Schließen senden keinen POST.
Erfolg: HTTP 200 mit dem unveränderten Office-Ergebnisvertrag; diese Route
ändert selbst weder Beitrag noch Entwurf.

Erforderlich sind Upload-Eigentum oder ein eigener `UserUpload`-Nachweis
(Discourse-Deduplication). Bei gebundenem Zugriffsschutz muss zusätzlich
`Guardian#can_see_upload?` gelten. Ein noch unveröffentlichter eigener secure
Upload ist über den eigenen Uploadnachweis zugänglich; eine bekannte fremde
ID allein berechtigt nie. Fehlende/unzugängliche Quelle: 404
`upload_not_available`, ohne Existenzoffenlegung. Session/Kontostatus/API-Key-
Ausschluss, CSRF, JSON-Body-, Frequenz- und Parallelitätsgrenzen gelten wie
bei den bisherigen Mutationen. Ungültige Parameter: 400; Format-/Paketfehler:
415; Größenüberschreitung: 413; geänderte Nutzlast bei gleichem Key: 409.

Quellen werden über den konfigurierten Discourse-Store gelesen. Lokale Pfade
kommen ausschließlich vom Store, externe/secure Dateien aus `download!`;
keine Client-URLs und keine neue SSRF-Ausnahme. Achtung Ziel-Core: Das Argument
`max_file_size_kb` von `download!` wird dort als **Bytebudget** weitergereicht;
das Ergebnis ist ein gemeinsamer Cachepfad, kein eigenes löschbares Tempfile.
Die Kopie wird nochmals auf tatsächliche Bytes begrenzt, mit `Upload.sha1`
abgeglichen und als Office-Paket geprüft. Nur die eigene temporäre Kopie wird
auch bei Fehlern entfernt; Upload und Cachequelle bleiben unangetastet.

Vor Share-Erstellung erfolgt ein begrenzter SHA-256-Rücklesevergleich vom
exklusiven Nextcloud-Pfad. Falsche Bytes oder Transport-/Sharefehler liefern
keinen Erfolgslink (502 `operation_unknown`, Gesamtbudgetüberschreitung 504).
Die additive nullable Spalte `content_verified_at` hält die erste erfolgreiche
Prüfung fest. Wiederholungen nach Sharefehlern oder späterer gemeinsamer
Bearbeitung verwenden den bestehenden verifizierten Transfer, ohne erneuten
PUT oder Vergleich gegen inzwischen legitim veränderte Remote-Bytes.
Unklare PUTs werden weiterhin über den vorhandenen Digest-Recovery-Pfad
aufgelöst. Passwortfehler erzeugen keinen ungeschützten Erfolgsfallback.

Alte Vorlagen-/Multipart-Routen aktivieren die neue Erstverifikation nicht;
bestehende Journalergebnisse werden nicht migriert oder umgeschrieben.
Status bleibt ausschließlich nutzergebunden. Retention und Grenzen des
bestehenden Journals gelten unverändert; dies ist noch keine dauerhafte
Quellenzuordnung für veröffentlichte Anhänge. Keine aktive Löschung,
Rücksynchronisation oder Garantie dauerhafter Doppelablage.

### Veröffentlichte Anhänge: dauerhafte Zuordnung (lokal, noch ohne Routen)

Additive Tabelle `nextcloud_office_attachment_promotions`, eine Zeile pro
`(post_id, upload_id, reference_selector)` mit Unique-Index. Gespeichert werden
nur Quelldigest (`sha1`, 40 Hexzeichen), auslösender Nutzer, gebundener
Operation-Key, Zustand (`pending`, `remote_verified`, `applied`, `conflict`),
Zeitpunkte und das **verschlüsselte** Ergebnis; keine Passwörter oder Bytes.
`reference_selector` ist ein 64-stelliger Hex-Digest der konkreten Referenz und
soll serverseitig aus Beitrag/Upload/Position reproduziert werden, nicht aus
einem frei erfundenen Browser-Key. Der Unique-Index verhindert doppelte Kopien
durch Autor und Staff. Ein Post-Löschvorgang entfernt die Zuordnung per
`ON DELETE CASCADE`; Nextcloud- und Discourse-Dateien bleiben unangetastet.

Die Modellprüfung belegt: gleiche Zeile unabhängig vom Akteur, DB-Eindeutigkeit,
Konflikt bei abweichendem Quelldigest, keine Regression nach `applied`,
verschlüsseltes Ergebnis bleibt nach `Operation.delete_all` lesbar und es gibt
keine Passwort-/Datei-Spalten. Routen, Selector-Berechnung, Revisionsschutz und
Wiederanlauf folgen in den nächsten Aufgaben. Architekturbegründung:
[ADR 0004](../../adr/0004-attachment-promotion-binding.md) (proposed).

### Routen für veröffentlichte Anhänge (lokal implementiert)

- `GET /posts/:post_id/office-attachments` liefert `post_version`,
  `raw_digest` (SHA-256 des Rohtexts) und pro Office-Vorkommen `upload_id`,
  `file_name`, `file_type`, `selector` (64 Hexzeichen) sowie `occurrence`
  (1-basiert). Der Selector wird serverseitig aus Beitrag, Upload, Position und
  Referenztext berechnet; ein Client kann ihn nicht frei wählen.
- `POST /posts/:post_id/attachment-promotions` verlangt `upload_id`,
  `destination: "nextcloud"`, `reference_selector`, `expected_version`,
  `expected_raw_digest`, `operation_key` und optional `file_name`,
  `share_password`. Antwort enthält das Office-Ergebnis plus
  `promotion_state` und `post_version`.

Bei deaktivierter Kategorie-Beschränkung sind nur der Beitragsautor oder
Staff berechtigt, jeweils zusätzlich mit
gültiger Sicht- und Bearbeitungsberechtigung. Andere Wiki-/Gruppeneditoren
erhalten 404. Ein bereits angewendetes Ergebnis wird auch nach einer
erfolgreichen Ersetzung erneut zurückgegeben, ohne Datei, Share oder Revision
zu duplizieren. Weicht der Beitrag seit der Inventur ab, folgt 409
`post_changed`; ein verifiziertes Remote-Ergebnis bleibt erhalten und ein
späterer Retry verwendet es ohne erneuten PUT. Die Revision erfolgt über
`PostRevisor` mit `expected_raw`, dem auslösenden Nutzer als Editor und dem
Grund aus `nextcloud_office.promotion.edit_reason`. Die gesamte native
Anhangsmarkdown-Referenz wird durch die alleinstehende URL in einem eigenen
Absatz ersetzt. Keine Löschung von Discourse- oder Nextcloud-Dateien.

## Settings

| Setting (`nextcloud_office_…`) | Default/Regel |
| --- | --- |
| `enabled` | false; einziges Client-Setting |
| `base_url` | HTTPS-Origin ohne Pfad, Query, Userinfo oder Fragment |
| `username` | Servicekonto, keine Slashes/Steuerzeichen/Rand-Leerzeichen |
| `app_password` | serverseitig, `secret: true`; nicht leer |
| `folder` | `Discourse`; relativer Pfad, kein Traversal |
| `max_file_size_mb` | 25; Bereich 1–100, zusätzlich Discourse-Anhangslimit |

`Configuration.current.status`: `disabled`, `unconfigured` oder `ready`.
`secret: true` ist keine Verschlüsselung: Administratoren, Datenbank und Backups
bleiben Vertrauensgrenzen. Kein Secret in Client-Settings, Logs oder Fehlertexten.

## Eingaben und Namen

Erlaubte Felder: `file_name`, `file_type`, `operation_key`, `share_password`,
bei Transfers `file`. Unbekannte Felder (insbesondere `downloadUrl`) werden
abgelehnt. JSON-Parameterwrapping ist deaktiviert. Stringfelder akzeptieren
keine Arrays/Objekte und müssen gültiges UTF-8 enthalten.

- Vorlagen: docx/xlsx/pptx. Uploads zusätzlich odt/ods/odp.
- `operation_key`: 1–128 Zeichen aus ASCII-Buchstaben, Ziffern, `_`, `-`.
- `share_password`: optional, maximal 256 Bytes, keine Steuer-/Rand-Leerzeichen.
- `file_name`: optional; Default `Document`, beim Upload ursprünglicher Name.
- Namen: NFC, Pfad-/Steuer-/Bidi-Zeichen entfernen, Leerraum zusammenfassen,
  maximal 200 UTF-8-Bytes samt genau einer passenden Endung. Doppelte gleiche
  Endungen werden entfernt; widersprüchliche Office-Endungen abgelehnt.
  Unicode-Leerraum (einschließlich Leerzeilen, CR/LF, Tabs, NBSP, U+202F,
  U+2028/U+2029) wird **vor** der Steuerzeichenentfernung in normale
  Wortabstände umgewandelt. `Projekt\n\nPlan.docx` wird `Projekt Plan.docx`,
  `Plan .docx` wird `Plan.docx`, `.docx` wird `Document.docx`.
  ZWSP/BOM/Bidi-Zeichen werden entfernt; Emoji-ZWJ-Sequenzen bleiben erhalten.
- HTML/Markdown-Escaping ist Aufgabe des jeweiligen Ausgabekontexts, kein
  vorab HTML-kodierter Dateiname. Neue Composer-Einfügungen verwenden seit
  2026-11-07 nur die unveränderte Ergebnis-URL als eigenen Absatz, ohne
  Dateiname/Markdown-Linkbeschreibung. Die native Onebox-Vorschau hängt von
  Discourse und erreichbaren Nextcloud-Metadaten ab; keine Vorschaugarantie.

## Paketprüfung und Budgets

OOXML: Content-Types, Office-Relationship und formatspezifische Hauptteile;
ODF: unkomprimierter erster `mimetype`, Manifest und `content.xml`.
Generische ZIPs, Makro-/Verschlüsselungsmarker, Traversal, Symlinks, doppelte
Einträge, DTD/Entities und defektes XML werden abgewiesen. Keine Extraktion auf
Platte, keine Office-Ausführung oder externen XML-Netzabrufe. **Kein Virenscan.**

| Grenze | Wert |
| --- | --- |
| Datei | min(Plugin-Limit, `max_attachment_size_kb`) |
| JSON-Body | 16 KiB |
| Multipart-Body | Dateilimit + 64 KiB |
| Archiveinträge / zentrales Verzeichnis | 10.000 / 8 MiB |
| entpackter Eintrag / gesamt | 64 MiB / 250 MiB, Streaming-Bytes |
| Entpackzeit / gelesener XML-Teil | 5 s, Prüfung pro Chunk / 1 MiB |
| Mutationen Nutzer/Instanz | 5/30 pro Minute, auch Staff |
| Status Nutzer/Instanz | 30/120 pro Minute |
| parallele Mutationen Nutzer/Instanz | 2/8 |

Transfers beachten `authorized_extensions` und die zusätzliche Staff-Liste,
einschließlich Wildcards. Frequenz über Core-RateLimiter; Slots sind atomare,
besitzgebundene Redis-Leases (2 Minuten), innerhalb der Discourse-DB-Namespace.
Abgelaufene Besitzer können keine später belegten Slots freigeben. Das geplante
Operationsbudget (90 s) muss unter dieser Lease-Dauer liegen.

Rubyzip 3.7.0 verwendet `EntrySet` (Hash nach Name) und verwirft Duplikate.
Deshalb bleibt der begrenzte rohe Verzeichnisleser für Duplikat-/Modusprüfungen
vorerst erhalten. Kein neuer ZIP-Stack; tatsächliches Entpacken bleibt rubyzip.
Fixtures/Herkunft/Hashes: [Fixture-README](../../../spec/fixtures/office/README.md).

## Nextcloud-Transport

`NextcloudClient` akzeptiert nur interne absolute Pfade (`/ocs/…` etc.), keine
vollständigen URLs, `//host`, Backslashes oder eingebetteten Queries/Fragmente.
Query-Parameter werden ausschließlich durch interne Adapter explizit aufgebaut;
Nutzerparameter werden nie pauschal an Nextcloud weitergereicht.

- TLS ≥ 1.2, `VERIFY_PEER`, Hostname bleibt für Zertifikatsprüfung/SNI erhalten.
- DNS-Auflösung und IP-Filter über Core `FinalDestination::SSRFDetector`;
  Verbindung an die geprüfte IP gebunden, kein erneutes DNS-Lookup beim Connect.
- Private Ziele nur über expliziten Eintrag des Nextcloud-Hosts in Core
  `allowed_internal_hosts` (bestehende Core-Ausnahmen gelten ebenfalls).
  Keine globale Abschaltung des SSRF-Schutzes.
- Keine Proxy-Umgebungsvariablen, keine Redirects, keine automatischen Retries.
- 5 s Connect, 30 s Read/Write und **30 s gesamte Anfrage**, einschließlich
  DNS und langsamer stückweiser Antworten; 1 MiB Antwortlimit.
- Basic-Auth nur an den konfigurierten Origin; Fehler verwenden feste Codes,
  keine Rohantworten. OCS wird explizit als JSON angefordert.

Share-URL wird einmal im OCS-Adapter vollständig geprüft (Origin, Schema,
Userinfo, Share-Pfad und Token); kein separates Result-DTO. Erfolgsantwort als Hash:
`success`, `operation_key`, `url`, `file_name`, `file_type`, `has_password`.
Nach dieser Prüfung wird der dauerhafte kanonische Share-Link
`/s/<token>` am konfigurierten Origin verwendet, unabhängig davon, ob ein
Passwort gesetzt ist. Er liefert die Metadaten für Discourses Vorschau und
öffnet die Datei automatisch im Editor. Der frühere Editor-Direktlink
`/index.php/apps/richdocuments/public?shareToken=<token>` wird nicht mehr
erzeugt, bleibt aber als Eingabe erkennbar, damit bestehende Beiträge und ein
Rollback funktionieren. Upstream-Queries bleiben verboten. Kein eigener
öffentlicher Endpoint, kein Passwort oder kurzlebiger WOPI-Token im Link.
Bereits gespeicherte Ergebnisse werden beim Replay/Status nicht umgeschrieben.
Diese Direktlink-Änderung ist lokal verifiziert, aber wegen des beobachteten
Nextcloud-JavaScriptfehlers am Gast-Direkteinstieg noch **nicht deployed**.
Erfolg liefert HTTP 200; `file_name` ist der bereinigte Anzeigename ohne das
zufällige UUID-Präfix des Speicherpfads, damit eingefügte Links lesbar bleiben.
Der tatsächliche Pfad steht nur im Journal (`target_path`). Der konfigurierte
Zielordner muss vorab existieren; das Plugin legt keine Ordnerhierarchie an.
Gleichnamige Dateien erhalten verschiedene Pfade.
PUT nutzt `If-None-Match: *`; ausschließlich 201 gilt als Neuerstellung.
412 ist Konflikt; 204/Timeout ist unklar, niemals Erfolg oder blinder Retry.

OCS nutzt JSON (`format=json`, `OCS-APIRequest: true`), Share-Typ 3 und exakt
permissions=3. HTTP- und OCS-Status sowie Pfad, Eigentümer, Dateityp und
Passwortmarker (`null`/`redacted`) werden geprüft. Kein Passwort-Downgrade.
Wenn Nextcloud Rechte automatisch erweitert (z. B. Federation auf 19), wird
dieser Share nicht als Erfolg freigegeben; Zielkonfiguration separat prüfen.

## Wiederanlauf und Aufbewahrung

`nextcloud_office_operations`: Unique-Indizes pro Nutzer/Operation-Key und
Zielpfad; HMAC-SHA256-Fingerprint aus Anzeigename, Format, Datei-Digest und
optionalem Passwort. Keine Dateipayload und kein Klartextpasswort gespeichert.
Ergebnislink AES-256-GCM-verschlüsselt, Schlüssel aus Discourse secret_key_base.
Schlüsselverlust/-rotation kann Ergebnisse unlesbar machen; kein Datenverlust
an Nextcloud-Dateien, Betreiberreparatur nötig.

Ein Core-DistributedMutex serialisiert denselben Nutzer/Key (100 s Lease),
die Operation hat 90 s Gesamtbudget. Keine lange DB-Transaktion über Netzaufrufe.
Vor PUT wird `unknown` dauerhaft gespeichert. Bei Wiederholung wird die Datei
mit begrenztem Streaming-SHA256 gegen die eingereichten Bytes geprüft; erst
bei Nichtvorhandensein erneut bedingt erzeugt. Vor Share-Erstellung stets
Shares am exklusiven Pfad abfragen; mehrdeutige/abweichende Ergebnisse stoppen.
Status ist eigentümergebunden und rein lesend; unklare Vorgänge liefern 409,
Wiederanlauf benötigt denselben POST mit denselben Bytes/Passwort.
Keine periodischen Remote-Jobs und **keine automatische entfernte Löschung**.
Unklare Fälle bleiben für Betreiberreparatur sichtbar; verwaiste Dateien können
bis zum manuellen Eingriff bestehen. `Operation.purge_completed!` entfernt pro
Aufruf höchstens 500 abgeschlossene lokale Einträge älter als sieben Tage;
kein automatischer Aufruf/Remote-Job. Ungelöste Fälle bleiben erhalten.

Betreiberreparatur: Plugin bei Bedarf deaktivieren, Nutzer/Key und eindeutigen
Zielpfad im Journal bestimmen, Datei und Shares in Nextcloud kontrollieren.
Nur nach manuellem Eigentums-/Inhaltsabgleich ein Ergebnis übernehmen bzw.
verwaiste Ressourcen gezielt entfernen; niemals einen unklaren Vorgang pauschal
löschen und mit neuem Key erneut starten. Bestehende/fertige Dokumente erhalten.

Namensbereinigung ab Ergänzung 2026-11-06: Bestehende Fingerprints und Zielpfade
werden nicht migriert. Bei früheren Eingaben mit Zeilenumbrüchen oder anderen
jetzt anders normalisierten Namen kann derselbe alte Key einen kontrollierten
409-Konflikt liefern. Kein automatischer neuer Key, kein neuer Upload und kein
Reset des Journals. Betreiber soll anhand des gespeicherten Namens/Zielpfads
den bestehenden Vorgang prüfen; bei noch unverändert passenden Parametern
bleiben Status und Replay wie bisher verfügbar. Nicht auf Verdacht neu senden.

## Antworten und Fehler

Office-Fehler: ausschließlich `success: false`, `error_code`, lokalisierter
`error`, `correlation_id`; Kennung auch in `X-Discourse-Office-Correlation-Id`.
`Cache-Control: no-store`, bei 429 `Retry-After`. Deaktivierung und frühere
Core-Guards können Core-Fehlerantworten liefern.

| Status | Codes |
| --- | --- |
| 400 | invalid_parameters, invalid_file_name, invalid_operation_key, file_extension_mismatch, invalid_share_password |
| 403 | not_logged_in, account_inactive, session_required, csrf_failed |
| 404 | operation_not_found; deaktiviertes Plugin |
| 409 | operation_conflict, operation_failed |
| 413 | request_too_large, file_too_large |
| 415 | unsupported_file_type, invalid_file_content, file_type_not_allowed |
| 429 | rate_limited, too_many_concurrent |
| 502 / 504 | operation_unknown (Nextcloud-Fehler bzw. 90-s-Budget) |
| 503 | not_configured, operation_unavailable |

Transportfehler bleiben intern: nextcloud_timeout, nextcloud_tls_error,
nextcloud_unavailable, nextcloud_redirect_refused, nextcloud_response_too_large,
nextcloud_private_address_refused, invalid_request_path, not_configured sowie die
WebDAV-/OCS-Fehler. Nach außen werden sie zu `operation_unknown` (502/504) oder,
bei nachgewiesenem Konflikt, `operation_conflict` (409); Rohantworten und
Upstream-Texte werden nicht übernommen.

## Composer-Frontend

- Menüaktionen für Word/Excel/PowerPoint; Dateiname wird aus Thementitel und
  lokalem Datum vorgeschlagen, das Share-Passwort ist optional.
  Für Antworten wird auch `composer.model.topic.title` berücksichtigt, falls
  kein eigener Titel vorhanden ist. Titel-Leerraum wird einzeilig normalisiert,
  rein unsichtbare/leere Titel verwenden den lokalisierten Default;
  passende Titel-Endungen werden vor dem Datumszusatz entfernt. Ein leerer
  manueller Pflichtwert wird im Dialog ohne Mutation abgewiesen.
- Der Dialog nutzt Plugin-i18n (en/de), fokussiert das Namensfeld und blockiert
  Doppel-Submits. Bei unklarem Ausgang bleibt derselbe Operation-Key aktiv;
  nach einem Entwurfswechsel wird nichts in den neuen Entwurf eingefügt, das
  Ergebnis bleibt über „Letztes Office-Dokument öffnen“ erreichbar.
- Uploads der sechs Formate werden über `addComposerUploadHandler` direkt aus
  dem Composer als Multipart gesendet (kein serverseitiger Download einer
  Discourse-URL) und über `composer:insert-text` als alleinstehende URL ohne
  Markdown-Linkbeschreibung eingefügt.
  Ein Fehler erzeugt keinen Link und kein Ersatzdokument. Bei aktiviertem Plugin
  gehen diese Endungen immer an Nextcloud; eine Fehlkonfiguration führt zu einer
  Fehlermeldung, nicht zu einem stillen Discourse-Upload. Wiederholte Auswahl
  derselben Datei (Name/Größe/Änderungszeit) verwendet denselben Key.
- Browser/Extensions können eingegebene Passwörter und eingefügte Links sehen;
  das Frontend ist keine zusätzliche Vertrauensgrenze.

## Nachweise und Betriebsgrenzen

Synthetische Tests belegen den vollständigen Ablauf (drei Vorlagen, sechs
Uploadformate, Passwort, Wiederanlauf, Konflikte) gegen gestubbte WebDAV-/OCS-
Antworten sowie beide Composer-Editoren im Browser. **Nicht bewiesen:** echter
Nextcloud-/Collabora-Roundtrip, reale Passwortrichtlinien, Proxy-/Job-/Browser-
Dumps und Logster-Persistenz. Canary-Specs prüfen nur erfasste Rails-Meldungen.
Browser/Erweiterungen können eingegebene Share-Passwörter sehen.

Controller-Prüfungen verhindern keine Vorabpufferung durch Rack/Proxy.
Request-Bodies nicht protokollieren; nginx `client_max_body_size` passend zum
Dateilimit plus Overhead setzen (bei 25 MiB mindestens 26m), Proxy-Timeout über
dem Operationsbudget. Konkrete Konfiguration und Tempfile-Cleanup im späteren
Betriebs-Runbook verifizieren, nicht als bereits getestet behandeln.

Checks: siehe [Verifikation](verification.md) und [lokale Tests](local-tests.md).


### Nextcloud-Fassung als Anhang übernehmen

- `GET /posts/:post_id/office-collaborations` listet geeignete Nextcloud-URLs
  im aktuellen Beitragsrohtext (URL-Digest, URL, Zustand). Der Abruf ist lesend
  und kontaktiert Nextcloud nicht.
- `POST /posts/:post_id/office-collaboration-endings` verlangt `url_digest`,
  `expected_version`, `expected_raw_digest` und `operation_key`. Ohne die
  optionale Kategorie-Beschränkung dürfen nur Autor oder Staff mit Sicht-
  und Bearbeitungsrecht die ausgewählte URL übernehmen.
  Es gelten das 16-KiB-JSON-Limit und die gemeinsamen Mutationsraten und
  Parallelitätsgrenzen. Beide Inventuren teilen das separate Lesebudget.

Der Download erfolgt ohne Cookies und ohne Zugangsdaten über den öffentlichen
Share-Endpunkt. Ausschließlich der erwartete 302/303 auf den öffentlichen DAV-Pfad
für denselben Token an derselben Origin ist zulässig. Nicht lesbare oder
geschützte Freigaben werden mit `share_download_unavailable` (422) abgewiesen.
Nach begrenztem Download, Dateinamens-, Format- und Paketprüfung wird der
Upload erzeugt und die Referenz mit `expected_raw` ersetzt. Bei einer
konkurrierenden Änderung bleibt der Beitrag unverändert; ein erneut
autorisierter Versuch kann den bereits öffentlich geladenen Upload
wiederverwenden. Das bestehende Feld `state: "ended"` signalisiert nur den
abgeschlossenen Import. **Nextcloud-Datei und Freigaben werden nicht geändert.**

## Optionale Kategorie-Beschränkung

Wenn `nextcloud_office_category_moderators_only` aktiv ist, benötigen `documents`,
`transfers` und `upload-transfers` genau eine gespeicherte Ziel-ID: `topic_id`
für eine Antwort oder `post_id` für eine Beitragsbearbeitung. Die Kategorie
wird serverseitig aufgelöst; eine Kategorieauswahl allein reicht nicht.
`GET /nextcloud-office/composer-access.json` mit derselben Ziel-ID liefert
`{ "allowed": true|false }` als Anzeigehinweis. Ein nicht zugelassener Transfer
liefert `403` mit `cloud_action_not_allowed`; ein Vorgangsschlüssel für ein
anderes Ziel liefert bei ansonsten zulässiger Anfrage `409`.
Ohne aktivierten Schalter bleiben Aufrufe ohne Ziel-ID kompatibel.

Im aktiven Modus ersetzen globale Admins und Kategorie-Gruppenmoderatoren
die Autor-/Staff-Regel für veröffentlichte Beiträge. Beide Beitragsinventuren
liefern dann `operation_key` für den nachfolgenden Schreibaufruf; der
Schlüssel ist an Nutzer, Beitrag und Aktion gebunden und wird bei Retry
unverändert gesendet. Er ersetzt weder Sitzung noch Rechteprüfung.
