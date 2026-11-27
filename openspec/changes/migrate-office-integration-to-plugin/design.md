# Design

## Nextcloud-Office-Selbstnachrichten 2026-11-07 (Fix freigegeben)

Office 12.0.1 leitet im eigenständigen Dokument-Tab Meldungen an
`window.parent` weiter, obwohl das `window` selbst ist. Messung: 56.629
Nachrichten, davon 56.619 mit `event.source === window`, in wenigen Sekunden;
CPU-Profil durch Nachrichten-Dispatch dominiert. Chromium zeigt trotzdem
Cursorlatenzen um 120 ms; der vom Nutzer beobachtete Unterschied zwischen
Discourse-Klick und manueller URL ist damit noch nicht vollständig erklärt.

Minimaler temporärer Nextcloud-Patch: in `PostMessageService.sendPostMessage`
nur dann abbrechen, wenn das Ziel `parent` und das aufgelöste Fenster
`window` selbst ist. Echte Elternfenster und das Collabora-Iframe bleiben
unverändert; keine Origin-/Passwort-/Share-Prüfung wird verändert.
Der Patch baut auf dem bereits freigegebenen `_.bind`-Backport auf.
Exakten Bundle-Hash und genau eine Fundstelle prüfen, vorherige Datei
außerhalb des Webroots sichern und atomar ersetzen. Integritätsprüfung
bleibt aktiv; genau eine geänderte Bundle-Datei wird erwartet. Nach einem
offiziellen Update weder Patch noch Backup blind über neue Dateien kopieren.
Keine behauptete offizielle Upstream-Korrektur: der zusätzliche Guard ist
eine lokale Übergangslösung. Gegenprobe zunächst nur im Testbrowser mit
identischen geladenen Bytes und synthetischem DOCX; anschließend Regression
für Parent-/Iframe-Kommunikation und realen Speicher-Roundtrip.

## Unbeschriftete URL-Einfügung 2026-11-07 (inklusive Deployment freigegeben)

Neue Vorlagen und Uploads verwenden einen gemeinsamen Formatter für eine
unveränderte Ergebnis-URL zwischen Leerzeilen, ohne Markdown-Linklabel.
Der Dialog nutzt wie der Upload den nativen `composer:insert-text`-Weg:
am Ziel-Core setzt ProseMirror `insertText` einen Block ein, während
Toolbar-`addText` nur Absatzinhalt einfügt. Der bestehende Entwurfs-/Key-Schutz
bleibt erhalten. Keine Migration, keine eigenen Onebox-Daten oder garantierte
Vorschau; Metadaten, Gastzugriff und Discourse-Regeln bestimmen die Anzeige.
Systemtests prüfen das serialisierte Markdown beider Editoren und angrenzenden
Text; QUnit prüft genaue Einfügetexte für Vorlagen, sechs Uploadtypen und Retry.

## Dialogüberarbeitung 2026-11-07 (vom Nutzer zur Umsetzung und zum Deployment freigegeben)

Der native Glimmer-/FormKit-Dialog verwendet den vorhandenen übersetzten
Formatnamen als Titel, volle bündige Feldbreiten und FormKit `@after` für
die feste Dateiendung. Nur der Stamm wird bearbeitet. Vor dem API-Aufruf
wird eine passende eingegebene Endung bereinigt und genau einmal ergänzt;
der Server bleibt Validierungsgrenze. Pending-Namen mit Endung werden beim
Wiederöffnen als Stamm dargestellt, ohne Key- oder Fingerprint-Migration.
FormKit Actions bündelt Abbrechen/Erstellen am Formularende; der separate
Modal-Footer erscheint nur beim fertigen Ergebnis. Der öffentliche Hinweis
bleibt vollständig erhalten. Layout-CSS bleibt auf den Plugin-Dialog begrenzt.
Tests decken alle drei Typen, Retry, Tastatur und tatsächliche Feldgeometrie
auf Desktop/Tablet/320 px ab. Deployment erst nach grünen Checks, mit
gesichertem bisherigen Runtime-Paket und anschließendem Healthcheck.

## Context

Siehe [Proposal](proposal.md) für Ziele, Funktionserhalt und Nicht-Ziele;
[research.md](research.md) dokumentiert die aktuelle offizielle Quellenprüfung.
Der Nutzer hat ein vollständiges Plugin gewählt. Es gibt bisher keine produktiven
Specs oder Testplattform; der Harness-Change ist fertig, aber noch nicht archiviert.

## Goals / Non-Goals

**Goals:** ein installierbarer Plugin-Bestand, sicherer gleich-originiger
Serververtrag, kleine fachliche Bausteine, echte Tests vor Entfernung des Altcodes.

**Non-Goals:** Weiterbetrieb zweier produktiver Schreibwege, alte PHP-API
emulieren, zusätzliche SPA/Queue-Plattform, Topic-ACL oder nachträgliche
Änderung alter Dokumente/Posts. Synthetische Testumgebung statt Produktionszugriff.

## Decisions

### Verbindliche KISS-Vereinfachung (2026-10-29)

Vom Nutzer zur Umsetzung freigegeben: kleines Journal und Abgleich vor Wiederholung bleiben, aber
Abgleich erfolgt bei erneuter Anfrage/Statusabfrage. Kein periodischer
Remote-Job, keine automatische entfernte Löschung, kein `cleanup_pending`.
Unvollständige Fälle bleiben für gezielte Betreiberbereinigung sichtbar;
nur abgeschlossene lokale Journaldaten werden nach Frist entfernt.

Transport nur für interne relative API-Pfade und explizite Query-Parameter;
kein generischer URL-Resolver oder Blacklist-Framework. JSON explizit anfordern,
kein spekulativer XML-Fallback. Erfolgsantwort als Hash, Share-URL-Prüfung einmal
im OCS-Adapter statt zusätzlicher DTO-Klasse. Echte Gesamtdauergrenze und
besitzgebundene Parallelitäts-Leases; private Ziele nur nach expliziter Freigabe.
ZIP-Sicherheitsprüfungen bleiben; vor Erweiterung des rohen Verzeichnislesers
Bibliotheksmöglichkeiten prüfen. Vertrag zentral im Serververtrag dokumentieren.

### 1. Plugin und aktuelles Skeleton

Pluginname zunächst `discourse-nextcloud-office`, Ruby-Namespace
`DiscourseNextcloudOffice`, Plugin an der Repository-Wurzel. Namenswahl ist eine
Planungsannahme; GitHub-Repository wird nicht ungefragt umbenannt.

Aktuelles offizielles Plugin-Skeleton statt Theme-Skeleton verwenden. Gemeinsame
Frontend-Werkzeuge bleiben gleich, Pfade/CI/i18n folgen den Plugin-Konventionen:

```text
plugin.rb
lib/discourse_nextcloud_office/engine.rb
lib/discourse_nextcloud_office/       # Nextcloud-Client, Validierung, Orchestrierung
app/controllers/discourse_nextcloud_office/
app/models/discourse_nextcloud_office/
assets/javascripts/discourse/        # Initializer, Service, Glimmer-Dialog
assets/stylesheets/common/
config/routes.rb
config/settings.yml
config/locales/{client,server}.{en,de}.yml
db/migrate/
templates/                          # synthetische makrofreie Office-Vorlagen, kein Alt-HBS
spec/{requests,lib,models,system}/
test/javascripts/
.github/workflows/discourse-plugin.yml
```

Vor Umsetzung Quellen erneut prüfen; initiale Core-Testbaseline ist
`adf7244270b88a5485b32c7e815217e35c68b4e4`. Keine alte Mindestversion 2.8 übernehmen.
Skeleton-Versionen inklusive ausdrücklich markierter TypeScript-Vorabversion
laut Recherche zunächst als zusammenhängendes Setup übernehmen, mit Lockfiles
und tatsächlicher Typprüfung. Keine pauschalen Lint-/Typ-Unterdrückungen.

Zielkorrektur vom Nutzer am 2026-11-06 zur Umsetzung freigegeben: Cloudron
bleibt auf Discourse `2026.10.0`, Core-SHA
`05445c3bf999c5502ccbe1e13539a15e88d9c9a9`. Lokaler Testwrapper und CI werden
auf diesen exakten Stand gepinnt; Mindestversion `2026.10.0` erst nach
erfolgreicher Verifikation als nachgewiesen behandeln. Keine Legacy-UI und
keine zusätzlichen Dependencies. Der
[Quellvergleich](../../../docs/development/discourse-2026-10-compatibility.md)
belegt identische unmittelbar verwendete APIs; vollständige Checks sind
zusätzlich nötig. Die bisherige Baseline bleibt historischer Nachweis.

Architekturrichtung: [ADR 0002](../../../docs/adr/0002-middleware-runtime.md).
Vorgangsspeicherung: [ADR 0003](../../../docs/adr/0003-office-operation-journal.md).
Beide bleiben bis zur menschlichen Zustimmung `proposed`.

### 2. Serververtrag statt Browser-Secret

Eine isolierte Rails-Engine mit zwei mutierenden Endpoints und einem lesenden
Statusendpoint; alle erfordern Sitzung, zulässiges aktives Konto und aktiviertes,
konfiguriertes Plugin. CSRF nicht deaktivieren. Keine zusätzliche Phase-2-ACL.

| Endpoint, geplant | Eingabe | Ergebnis |
| --- | --- | --- |
| `POST /nextcloud-office/documents` | JSON: `file_name`, `file_type`, optional `share_password`, `operation_key` | Vorlagendatei plus Share |
| `POST /nextcloud-office/transfers` | Multipart: `file`, `file_name`, `file_type`, `operation_key` | bestehende Datei plus Share |
| `GET /nextcloud-office/operations/:operation_key` | keine mutierende Nutzlast | nur eigener Status / eigener Erfolgslink |

Erfolg: `success`, `operation_key`, `url`, `file_name`, `file_type`, `has_password`;
Status-/Erfolgsantworten `Cache-Control: no-store`. Sicherer Fehler: `error_code`,
lokalisierbarer Text, Korrelationskennung, gegebenenfalls `retry_after`.
Keine Rohantworten, Passwörter oder Accountdetails in Fehlerantworten.
Geplante Fehlerklassen: 400 ungültig, 403 nicht berechtigt/CSRF, 404 fremder
Vorgang, 409 Schlüsselkonflikt/in Bearbeitung, 413 zu groß, 415 ungültiges Format,
429 Rate-Limit, 502/504 Nextcloud-Fehler/Timeout. Auth-Details an Core angleichen.

Admin-Settings: Plugin aktiviert (default false), Nextcloud-HTTPS-Basis-URL,
Servicekonto/App-Passwort, Zielordner, Formatauswahl und begrenzte Limits.
Zugangsdaten server-only, Passwort als `secret: true`, niemals `client: true`.
Keine Verschlüsselungsgarantie aus `secret` ableiten; Admin-/DB-/Backup-Schutz
dokumentieren. Nur notwendige UI-Settings und Formatauswahl zum Client geben.

### 3. Uploadquelle: validierte Bytes, keine Download-URL

Native Discourse-Uploads bleiben zuerst bestehen. Der Browser lädt ausschließlich
die vom nativen Upload gelieferten erlaubten Downloadpfade mit den vorgesehenen
Sitzungs-/Signed-URL-Mechanismen und sendet Bytes an den gleich-originigen
Multipart-Endpoint. Cookies nur an die eigene Origin; keine fremden URLs aus
Nutzereingaben. CDN/S3 nur entsprechend tatsächlicher Discourse-Konfiguration.

Bewusster Trade-off: eine zusätzliche Byte-Übertragung wie bisher, dafür keine
neue Upload-ID-Zugriffsprüfung mit Deduplizierungs-/Ownership-Fallen. Der Server
behauptet **nicht**, ein Multipart-Request sei beweisbar zuvor durch Discourse
gelaufen, sondern erzwingt selbst dieselben relevanten Typ-/Größenbeschränkungen
und zusätzliche Office-Prüfung. Direkte Plugin-Anfragen umgehen keine Validierung.
`downloadUrl`/beliebige externe URL-Fallbacks werden nicht übernommen.

### 4. Bausteine und Grenzen

- **Controller:** Sitzung, Pluginzustand, Parameter-/Body-Limits, Rate-Limits und
  sichere Antwort; keine WebDAV-Logik im Controller.
- **Validator:** Unicode-sichere Namen, Byte-/Paketbudgets und formatspezifische
  OOXML-/ODF-Strukturprüfung; keine Office-Ausführung oder Konvertierung.
- **Nextcloud-Client:** Upload mit Vorbedingung, Share anlegen/abfragen/löschen,
  sichere Antwortinterpretation. Kleine Schnittstelle statt generischem SDK.
- **Operationsdienst/-modell:** Zustandsübergänge, Parallelitäts-/Wiederholschutz,
  Abgleich und nachweislich sichere Bereinigung.
- **Frontend-Service/Dialog:** nativer Composer-/Modal-Service, API-Aufrufe,
  Entwurfsbindung und nutzerfreundliche Zustände.

Bestehende Core-/Ruby-Abhängigkeiten für HTTP, sichere XML- und ZIP-Verarbeitung
nutzen. Fehlt etwas, erst konkreten Bedarf und Lizenz im Change begründen;
kein neues Office-SDK, kein LibreOffice-Server und kein separates Backend-Framework.

### 5. Dateivalidierung und Ressourcenbudgets

Vor jeder entfernten Mutation: Eingaben typisieren, unzulässige Steuerzeichen/
Pfadbestandteile entfernen, Unicode nicht byteweise zerstören, Länge in UTF-8-
Bytes sicher begrenzen. Endung genau einmal und konsistent zum Format anwenden.
Dateinamen und Linklabels kontextgerecht escapen; keine HTML-/Markdown-Injektion.

OOXML: Paket-/Content-Type-/Relationship-Struktur und zugehörige Hauptteile
prüfen (`word/document.xml`, `xl/workbook.xml`, `ppt/presentation.xml`). ODF:
passenden `mimetype`, Manifest und `content.xml` plausibilisieren. Nur ZIP/MIME
zu erkennen genügt nicht. Verschlüsselung, getarnte Makrotypen, Traversal,
Symlinks, doppelte Einträge und gefährliche XML-Deklarationen abweisen. Niemals
frei extrahieren, Makros ausführen oder externe Relationships/Entitäten abrufen.
Das ist kein vollständiger Virenscan und wird nicht als solcher beworben.

Geplante Startwerte (adminseitig innerhalb sicherer Schranken konfigurierbar):

| Grenze | Startwert |
| --- | --- |
| komprimierte Datei | min(25 MiB, Discourse-Anhangslimit); dazu begrenzter Multipart-Overhead |
| entpacktes Gesamtbudget / Einzeleintrag | 250 MiB / 64 MiB, tatsächliche Streaming-Bytes zählen |
| Archiveinträge / Entpackzeit | 10.000 / 5 Sekunden |
| neue Mutationen | 5/Minute/Nutzer und 30/Minute/Instanz; auch Status-/Replayanfragen begrenzen |
| gleichzeitige neue Mutationen | 2/Nutzer und 8/Instanz, instanzübergreifend wirksam |
| Nextcloud-Verbindung / Gesamtdauer | 5 Sekunden Aufbau, 30 Sekunden pro Remote-Aufruf, 90 Sekunden pro Operation |
| Antwortkörper | 1 MiB pro Remote-Antwort |

Keine Persistierung von Datei-/Passwortpayloads für spätere Jobs. Temporärdateien
in `ensure` freigeben. Proxy-/Rack-Bodylimits müssen ebenfalls gesetzt werden:
Controller-Prüfungen allein verhindern keine vorab gepufferte Großdatei.

### 6. Überschreibschutz und Idempotenz

Je Operation ein zufälliger serverseitiger Ziel-Unterordner oder eindeutiger
Dateiname mit erhaltenem bereinigtem Anzeigenamen; keine Account-/Topic-ACL-
Struktur daraus ableiten. Zielpfad einmal im Vorgang festhalten.
WebDAV `PUT` mit `If-None-Match: *`, bei Kollision kein `204` als Neuerstellung
akzeptieren. Auch Verzeichnisanlage und Antwortverlust abgleichen; bloßes HEAD
vor PUT ist nicht race-sicher. Keine bestehenden Dateien für Rollbacks anfassen.

Kleine ActiveRecord-Vorgangstabelle mit Unique-Index auf Nutzer/Operation-Key:
Zustand, Payload-Fingerprint, erzeugter Zielpfad, Dateinachweis/ETag, Share-ID,
geschütztes Ergebnis, Zeitpunkte, sichere Fehlerklasse. Keine Dateiinhalte oder
Klartext-Passwörter. Passwortbestandteil des Fingerprints als serverseitiges HMAC
statt offline erratbarem Klartext-Hash. Status ausschließlich für Eigentümer.

Parallele gleiche Anfragen durch Unique-Index plus Core-geeigneten Lock
serialisieren, keine DB-Transaktion während langer Netzaufrufe halten. Vor einer
erneuten Mutation `unknown`-Zustände gegen Nextcloud abgleichen.
Wiederholungsfenster: sieben Tage; Client versucht danach nicht automatisch
denselben Vorgang erneut. Erfolgreiche Journaldaten danach datensparsam entfernen;
unklare/Bereinigungsfälle bleiben bis zur Auflösung sichtbar. Ein Journal-Purge
darf nie erfolgreich erstellte Dokumente löschen.

### 7. Shares, Teilfehler und Geheimnisschutz

`shareType=3`, `permissions=3`; Passwort nur im Vorlagenablauf wie bisher.
Kein Downgrade ohne Passwort, falls Nextcloud eine Policy verletzt sieht.
HTTP-Status **und** OCS-Metadaten samt Share-ID, URL, Typ/Rechten und gefordertem
Passwortschutz prüfen. JSON explizit anfordern, kein XML-Fallback.
Antwort-URL nur von der konfigurierten Nextcloud-
Origin akzeptieren; Zugangsdaten nie über Redirects weitergeben.

Fester adminseitiger HTTPS-Endpunkt, TLS-Verifikation aktiv, keine User-URL und
keine Redirect-Folge. Core-Netzwerkschutz verwenden; private Nextcloud-Ziele
nur über explizite operatorseitige Freigabe, nie globale SSRF-Sperren abschalten.

Zustände: `pending`, `file_created`, `completed`, `failed`, `unknown`.
Nach Share-Timeout zunächst Shares am exklusiven Pfad abfragen;
gefundenen passenden Share übernehmen, keine zweite Mutation auf Verdacht.
Bei fehlendem Passwort im Wiederanlauf keine Share-Erstellung im Hintergrund;
derselbe Request muss erneut sicher eingereicht werden. Definitiv abgelehnte
oder unvollständige Vorgänge bleiben für gezielte Betreiberbereinigung sichtbar.

Abgleich erfolgt begrenzt bei erneuter Anfrage oder Statusabfrage. Keine
periodischen Remote-Jobs oder automatischen entfernten Löschungen. Dateien und
Shares werden weder durch TTL noch durch Deaktivierung/Rücknahme gelöscht.
Die URL ist zugriffsgewährendes Ergebnis: ausschließlich serverseitig geschützt
speichern und nur an den authentifizierten Eigentümer zurückgeben; DB-/Backup-
Administratoren bleiben Teil der bestehenden Vertrauensgrenze.

Rails-Parameterfilter, Proxy-/Accesslog-Konfiguration, HTTP-/Job-/Browser-Logging
und Errortracking gemeinsam prüfen. Nur Operation-ID, sichere Fehlerklasse und
Dauer loggen; keine Rohpayloads, Namen/Inhalte, Passwörter oder Share-URLs.

### 8. Modernes Frontend und echte Tests

Plugin-i18n unter `config/locales/client.*`, keine Theme-Präfixe im Plugin.
Glimmer-Dialog über Modal-Service, native Buttons/Inputs und Tokens. Namen aus
Composer-/Topic-Modell statt DOM-Selektoren gewinnen; Kalenderdatum dokumentieren.

Upload-Resolver liefert ein Promise auf Nextcloud-Markdown, bei Fehlern auf
nativen Upload-Markdown. Der Core setzt den Platzhalter in beiden Editoren.
Kein nachträgliches globales RegEx-Replace oder blindes Append. Vor dem ersten
`await` Modell-/Entwurfsidentität erfassen, Lebenszyklus/Editorwechsel/Entfernung
des Platzhalters beachten. Wird der Entwurf verlassen, kein fremdes Modell
ändern; vorhandenes Serverergebnis bleibt per Operation-Key kontrolliert abrufbar.
Zusammenspiel mit weiteren Resolvern und nativen Upload-Abbrüchen durch echte
Integrationstests belegen; bei Core-Lücke stoppen statt heimlich alten Fallback nutzen.

Backend-Request-/Service-/Modelltests mit HTTP-Stubs, QUnit-/Ember-Frontendtests,
Systemtests im echten Discourse-Kontext, offizieller Plugin-CI-Workflow.
Gemeinsamer `make check` führt reale Checks aus oder bricht bei fehlendem
Test-Checkout/Tools ab; Shellwrapper nur wenn erforderlich, keine grüne Attrappe.

Browserprüfung: Markdown/Rich Text, Fokus/Tastatur, deutsch/englisch,
1440×1000, 1024×900, 768×1024, 320×800. Geometrie auf Überlauf/Abschneiden/
unbeabsichtigte Überschneidung messen, Funde schlagen fehl. Nachweise in
git-ignoriertem Artefaktordner. Core-Feature-Smoke aus dem Skeleton erhalten.

### 9. Direkter Office-Einstieg ohne Dateilisten-Zwischenseite (Planergänzung 2026-11-06)

Vom Nutzer zur **Planung** bestätigt; diese Ergänzung implementiert oder
deployed nichts. Variante 1 bleibt bewusst klein: vorhandene öffentliche
Nextcloud-Office-Route statt eigenem Editor, iframe oder zusätzlichem
öffentlichem Discourse-Endpoint. Neue Arbeit wird in Abschnitt 7 der Tasks
geführt; bisherige Checkboxen sind kein Nachweis dieser Ergänzung.

Für neue ungeschützte Ergebnisse soll der eingefügte Link direkt auf
`/index.php/apps/richdocuments/public?shareToken=<token>` am konfigurierten
Nextcloud-Origin zeigen. Zuerst bleibt die vollständige OCS-Prüfung des
kanonischen Share-Links bestehen: HTTPS-Origin, exakter Share-Pfad und Token,
Einzeldatei, Eigentümer, Typ 3, Rechte exakt 3 und Passwortmarker. Erst aus
diesen geprüften Daten wird der neue, feste Office-Pfad mit URL-kodiertem
Token abgeleitet. Keine beliebigen Query-Parameter oder Redirect-Ziele aus
Nutzereingaben; `Shares.validate_url!` nicht pauschal für Queries öffnen.

Der äußere Erfolgsvertrag bleibt gleich (`url` ist der gewählte dauerhafte
Öffnungslink). Neue Ergebnisse werden wie bisher verschlüsselt persistiert;
Status und Replay liefern denselben gespeicherten Link. Keine kurzlebigen
WOPI-/Direct-Editing-Tokens in Beiträgen oder im Journal. Bereits gespeicherte
Ergebnisse, bestehende Beiträge, Dateinamen und Freigaben bleiben unverändert;
kein Massen-Rewrite und keine Neuanlage von Shares zur Linkumstellung.

**Passwortentscheidung (nach Probe ausdrücklich bestätigt):** Ungeschützte
neue Shares verwenden den direkten Office-Einstieg; geschützte Shares behalten
den von OCS gelieferten kanonischen Share-Link und Nextclouds native
Passwortbestätigung. Ein zusätzlicher Datei-Klick ist dort als sichtbare
Einschränkung ausdrücklich akzeptiert. Kein Versuch, die bestätigte
Nextcloud-Sitzung zu erraten oder selbst zu erzeugen. Die konkrete Probe
zeigte HTTP 500 ohne Passwortmaske am direkten Einstieg eines geschützten
Shares, aber 303 zur nativen Passwortabfrage am kanonischen Share-Link.

Der direkte Office-Einstieg prüft eine bereits in
Nextcloud bestätigte Share-Sitzung. Ohne diese Sitzung reicht der neue Link
für geschützte Dateien nicht aus. Ein späterer nahtloser geschützter Ablauf
benötigt eine eigene Planung und Freigabe. Passwort niemals in URL, Referrer,
Journal, Browser-Speicher oder Logs übertragen; keine Dienstkonto-Sitzung
oder automatische Bestätigung mit dem App-Passwort. Neue Gast-Sitzung,
falsches Passwort, Neuladen und mehrere parallele Shares gehören zur
Passwort-Abnahme auf dem kanonischen Weg. Variante 2 (eigene Öffnungs-/
Passwortseite) bleibt außerhalb dieser Umsetzung.

**Sichtbarkeit ist nicht Berechtigung:** Die am Prüfdatum im PoC-Ordner
gefundenen Freigaben waren Einzeldateien (`item_type=file`), kein geteilter
Zielordner. Die öffentliche Dateiliste beweist deshalb keinen Ordnerzugriff.
Trotzdem muss ein frischer anonymer Browser sowie ein öffentlicher DAV-Test
belegen, dass derselbe Token weder Eltern-/Geschwisterdateien auflistet noch
öffnet. Andere Testdateien müssen dabei tatsächlich existieren, damit der
Negativtest aussagekräftig ist. Editor-Schließen/Zurück darf höchstens die
freigegebene Datei zeigen; eine Ordnerfreigabe wird unabhängig von der Optik
abgewiesen. Öffentliche Bearbeitungslinks bleiben ohne Discourse-ACL.

Quellen-/Nachweisstand 2026-11-06, installierte Nextcloud 35.0.2 / Office
12.0.1, zusätzlich offizielle stable35-Quellen:

- `apps/richdocuments/appinfo/routes.php`: `document#publicPage`, Pfad `/public`.
- `apps/richdocuments/lib/Controller/DocumentController.php`:
  `publicPage` und `getFileForShare` (Passwort-Sitzung und Share-Datei).
- `lib/public/AppFramework/AuthPublicShareController.php`: native
  Passwortbestätigung und sitzungsgebundene Rückkehrparameter; ihre sichere
  Nutzbarkeit für die Office-Route ist **noch nicht nachgewiesen**.
- HTTP-Probe des ungeschützten Office-Einstiegs: 200 mit Office-Bootstrap,
  ohne Dateilisten-Bootstrap. Das ist noch kein Browser-/Speichernachweis.

Vor Live-Freigabe: drei Vorlagen und sechs Uploadformate, anonyme Öffnung,
Bearbeiten/Speichern/erneutes Öffnen, Passwortablauf, Mobilgerät und
Editor-Schließen auf der vorhandenen Version prüfen. Bei abweichender
Nextcloud-Route stoppen statt eine Collabora-URL zu erraten. Rückweg ist die
vorherige geprüfte Plugin-Version für neue Links; bestehende Links/Dateien
nicht ändern. Keine automatische Fallback-Weiterleitung auf fremde Origins.

### 10. Robuste Anzeigenamen und Dateinamenvorschläge (Planergänzung 2026-11-06)

Reproduzierte Ist-Lücken in `FileName.normalize`, ausschließlich synthetisch:

| Eingabe | Aktueller Ausgang | Geplantes Soll |
| --- | --- | --- |
| `Projekt\n\nPlan.docx` | `ProjektPlan.docx` | `Projekt Plan.docx` |
| `Projekt\tPlan.docx` | `ProjektPlan.docx` | `Projekt Plan.docx` |
| Name mit NBSP oder U+2028 zwischen Wörtern | Zeichen bleibt erhalten | ein normales Leerzeichen |
| `Plan .docx` | `Plan .docx` | `Plan.docx` |
| `.docx` | `docx.docx` | `Document.docx` |
| nur Leerraum | `Document.docx` | weiterhin sicherer Server-Fallback |
| `Plan.docx.docx` | `Plan.docx` | unverändert |

Server bleibt maßgeblich; keine zweite unabhängige Sicherheitsvalidierung im
Frontend. Reihenfolge ausdrücklich festlegen:

1. Skalaren String und gültiges UTF-8 prüfen, NFC normalisieren.
2. Unicode-Leerraum einschließlich CR/LF/CRLF, Tabs, NBSP U+00A0, schmalem
   NBSP U+202F, U+2028/U+2029 und Leerzeilen **vor** der Steuerzeichenentfernung
   zu einem ASCII-Leerzeichen zusammenfassen. Wörter nicht zusammenkleben.
3. Verbotene Pfad-/Steuer-/Bidi-Zeichen sowie bisher gefilterte unsichtbare
   Zeichen entfernen; ZWSP/BOM nicht als Wortinhalt erhalten. Keine pauschale
   Entfernung aller Unicode-Formatzeichen, die etwa Emoji-Sequenzen zerstört.
4. Ränder und Punkte/Leerraum am Ende des Stamms bereinigen. Passende
   Endungen case-insensitiv abnehmen, wiederholte passende Endungen
   zusammenfassen und Fremdformat-Konflikte weiter abweisen. Ein ausschließlich
   aus passenden Endungen bestehender Name hat keinen Stamm und nutzt den
   Fallback. Nach Entfernen der Endung erneut trimmen.
5. Stamm an UTF-8-Zeichengrenze kürzen, einschließlich Endung maximal 200
   Bytes, erneut Randpunkte/Leerraum entfernen, bei leerem Stamm `Document`
   wählen und exakt eine passende Endung anhängen. Normalisierung soll
   idempotent sein: `normalize(normalize(name)) == normalize(name)`.

Frontend-Vorschlag: echten Themen-/Antworttitel verwenden, wenn das
Composer-Modell ihn über die Ziel-Core-API bereitstellt, sonst lokalisierten
Default `Dokument`/`Document`. Titel nur aus Leerraum oder gefilterten
unsichtbaren Zeichen zählt als fehlend. Titel mehrzeilig einzeilig bereinigen,
passende Titel-Endung vor dem Anhängen von `_YYYY-MM-DD.<format>` entfernen,
genau eine Endung anzeigen, lokales Kalenderdatum beibehalten. Einen bereits
eingetragenen Nutzernamen beim erneuten Öffnen/Retry nicht durch einen neuen
Tagesvorschlag ersetzen. Manuell vollständig geleerte/leerraumhaltige
Pflichtfelder im Dialog verständlich zurückweisen; direkte API-Anfragen mit
fehlendem oder nach Bereinigung leerem Namen behalten den dokumentierten
Server-Fallback. Unterschied zwischen Vorschlag und API-Fallback testen.

Keine Änderung an UUID-Pfaden, `If-None-Match`, Formaten, Passwortregeln oder
Markdown-Escaping. Gleiche normalisierte Anzeigenamen dürfen weiterhin nicht
überschreiben. Bestehende Journal-Fingerprints bleiben unverändert. Retry von
vor dem Update begonnenen Vorgängen mit problematischen Namen gesondert
prüfen: niemals neue Keys automatisch erzeugen oder Konflikte durch
Zurücksetzen des Journals umgehen. Falls die alte und neue Normalisierung
nicht zum selben bestehenden Fingerprint führen, kontrolliert ohne neue
Mutation stoppen und den Wiederanlauf-/Rolloutfall dokumentieren.

## Risks / Trade-offs

- [Plugin-Betrieb ist schwerer] → zuerst isoliertes Core-Checkout/Testumgebung
  und CI einrichten; keine Behauptung alter Mindestversion-Kompatibilität.
- [Öffentliche Links bleiben weitergebbar] → ausdrücklich unverändertes Modell;
  vertrauliche Daten/Rechtewiderruf bleiben außerhalb dieser Phase.
- [Sicherheitskorrekturen lehnen früher tolerierte Dateien ab] → Fixtures und
  verständliche Fehlermeldungen, keine ungeprüfte Format-/Makro-Freigabe.
- [Idempotenz braucht lokale Zustandsdaten] → kleines Journal, klare Aufbewahrung,
  keine Datei-/Passwortspeicherung, Migration/Backup und Unique-Index testen.
- [Nextcloud-Crash-/Netzwerkfenster] → beobachtbarer unklarer Zustand statt
  vermeintlicher verteilter Transaktion; Wiederanlauf und Cleanup gezielt testen.
- [Alte Loglecks bleiben historisch] → Betreiber auf Log-Audit und mögliche
  Passwort-/Linkrotation hinweisen; keine automatische Rotation bestehender Links.

## Migration Plan

1. Vor Produktänderung Nutzermaterial/aktuellen Diff erhalten; Legacy-Revision
   dokumentieren. Keine Commits/Tags/Branches/Pushes ohne eigene Zustimmung.
   Für bestehende Theme-Bezieher einen bewusst gewählten Legacy-Ref bzw.
   Update-Stopp vereinbaren, bevor Plugin-Revisionen ihre Theme-Quelle erreichen.
2. Plugin zunächst deaktiviert im Testsystem aufbauen. Makrofreie synthetische
   Vorlagen mit Herkunft/Hashes bereitstellen; leere Dateien öffnen/testen.
3. Vertragstests und alle Sicherheitsregressionen müssen vor produktivem Cutover
   grün sein. Danach synthetischer End-to-End-Test gegen ausdrücklich freigegebene
   Nextcloud-/Collabora-Testinstanz, inklusive lokalem bzw. tatsächlichem Storage.
4. Bestehenden Altcode erst nach verifiziertem Ersatz aus dem aktiven Plugin-
   Bestand entfernen; weder Nutzerdateien noch `guidelines/` löschen.
5. Operatorrunbook: Plugin installieren/rebuilden, serverseitige Settings und
   Least-Privilege-Servicekonto setzen, Body-/Netzlimits prüfen; deaktiviert lassen.
6. Alte Theme Component deaktivieren, laufende Vorgänge beenden/abgleichen,
   PHP-Endpoint serverseitig sperren; keine Übergangsphase mit zwei Schreibern.
   Dann Plugin aktivieren und Smoke-Test durchführen. Alten Browser-Key entfernen,
   offen zugängliche Altlogs prüfen. Produktionsschritte brauchen eigene Freigabe.
7. Bestehende Nextcloud-Dateien, Share-URLs und Postings nicht umschreiben.
   Ausrollfreigabe erst mit dokumentierter tatsächlicher Versionenkombination.
8. Rückweg: Plugin zunächst deaktivieren, neue Vorgänge stoppen und unklare
   Zustände abgleichen; Journal/Dateien erhalten. Schema-Rollback darf keine
   Dokumentlöschung auslösen. Alten unsicheren PHP-Weg nicht automatisch öffnen;
   Wiederherstellung eines Legacy-Schreibwegs erfordert separate Absicherung/Freigabe.

## Open Questions

Für den isolierten Entwicklungsstand wird der recherchierte Core-Commit genutzt.
Tatsächliche Discourse-/Nextcloud-/Collabora-Versionen, Storage, Netzwerk und
Testinstanzzugang sind Rollout-Gates, keine Erlaubnis für Produktionszugriff.
Bei Nicht-Kompatibilität ist der betroffene Umsetzungsteil vor Fortsetzung neu
abzustimmen; es gibt keine pauschale Unterstützung älterer Versionen.
