# Discourse Nextcloud Office

Ein Discourse-Plugin, das Office-Dokumente aus dem Composer heraus in Nextcloud
erstellt und hochgeladene Office-Dateien in bearbeitbare Nextcloud-Links
überführt. Collabora wird über Nextcloud geöffnet.

Status: **Entwicklungs-MVP**. Erstellen, Hochladen, Wiederanlauf und
Fehlerbehandlung sind lokal gegen synthetische Nextcloud-Antworten und in
Chromium und auf einer Testinstanz geprüft. Der frühere Theme-/PHP-Weg wurde
aus dem Repository entfernt; die dokumentierten Einschränkungen bleiben bestehen.

## Funktionen

Englische Review-Unterlagen: [Funktionsleitfaden mit Klickstrecken](docs/review/functional-guide.md)
und [technische Referenz](docs/review/technical-reference.md).

- Word-, Excel- und PowerPoint-Vorlage direkt im Composer erstellen
  (Plugin-Menü im Toolbar-Popup), Dateiname wird aus Thementitel und Datum
  vorgeschlagen.
- Optionales Passwort für den Nextcloud-Share.
- Hochladen von `.docx`, `.xlsx`, `.pptx`, `.odt`, `.ods` und `.odp` direkt aus
  dem Composer. Die Datei wird zunächst **normal** als Discourse-Anhang
  hochgeladen und eingefügt; erst danach fragt ein Dialog „Im Forum behalten“
  oder „In Nextcloud gemeinsam bearbeiten“. Ohne ausdrückliche Bestätigung
  wird nichts nach Nextcloud übertragen. Bei Nextcloud-Auswahl wird nur die
  eigene neue Anhangsreferenz durch die bearbeitbare URL ersetzt; Abbruch oder
  Fehler lassen den Anhang unverändert.
- Mehrere Office-Dateien werden nacheinander in einer begrenzten Warteschlange
  angeboten (maximal 32 pro Sitzung). Fertige Kopien bleiben über „Office-Uploads
  prüfen“ erreichbar, auch wenn der Entwurf gewechselt oder die Referenz entfernt
  wurde.
- Ergebnis-Link wird über die native Editor-API eingefügt und bleibt bei einem
  Entwurfswechsel außerhalb des Editors über „Letztes Office-Dokument öffnen“
  erreichbar.
- Sicherheit: nur Browser-Sitzung mit CSRF (keine API-Keys), begrenzter
  Nextcloud-Transport, kollisionsfreie Zielpfade ohne Überschreiben,
  Paketprüfung der Office-Dateien, Journal mit idempotenten Wiederholungen.
  Die Discourse-Quelldatei wird weder gelöscht noch mit Nextcloud synchronisiert.

Phase 1 bleibt bewusst so: Der Share ist öffentlich bearbeitbar. Discourse-
Themen- und Gruppenrechte schützen ihn **nicht**, es gibt keine automatische
Löschung in Nextcloud und keinen Dateiabgleich. Eine Ableitung von
Discourse-Rechten wäre Phase 2.

## Voraussetzungen

- Discourse ab `2026.10.0`; Ziel-Testbaseline ist der Cloudron-Core-SHA
  `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`.
- Nextcloud mit aktivem Collabora-Anschluss (Nextcloud Office).
- Ein Nextcloud-Dienstkonto mit App-Passwort und Schreibrecht auf den Zielordner.
- HTTPS für Discourse und Nextcloud; Nextcloud muss vom Discourse-Server aus
  erreichbar sein.
- Die Office-Endungen müssen in Discourse als Anhänge erlaubt sein
  (`authorized_extensions`), sonst lehnt das Plugin den Upload ab.

## Installation

1. Plugin über den zur Installation passenden Server-/Cloudron-Weg einrichten
   (siehe [Betrieb](docs/development/operations.md)); ein Git-Installationsdialog
   im Discourse-Adminbereich wird nicht vorausgesetzt.
2. Plugin aktivieren und in den Einstellungen konfigurieren:

   | Setting | Bedeutung |
   | --- | --- |
   | `nextcloud_office_enabled` | Schaltet die Integration ein (Standard: aus) |
   | `nextcloud_office_base_url` | `https://cloud.example.com`, ohne Pfad/Query/Zugangsdaten |
   | `nextcloud_office_username` | Nextcloud-Dienstkonto |
   | `nextcloud_office_app_password` | App-Passwort, nur serverseitig gespeichert |
   | `nextcloud_office_folder` | Zielordner relativ zu den Dateien des Kontos |
   | `nextcloud_office_max_file_size_mb` | Obergrenze, wirksam bis zur maximalen Anhangsgröße |

3. Erst danach `nextcloud_office_enabled` einschalten; ohne vollständige
   Konfiguration antworten die Endpoints mit `not_configured`.
4. Bei privaten Nextcloud-Zielen die Freigabe in den Server-Einstellungen
   beachten (siehe [Serververtrag](docs/development/server-contract.md)).

Details zu Endpoints, Fehlercodes, Limits und Sicherheitsgrenzen:
[docs/development/server-contract.md](docs/development/server-contract.md).
Betrieb, Cutover und Rollback: [docs/development/operations.md](docs/development/operations.md).

## Verwendung

### Neues Dokument

1. Composer öffnen, im Toolbar-Popup „Word-Dokument erstellen“ (oder Excel/
   PowerPoint) wählen.
2. Dateiname prüfen und optional ein Share-Passwort setzen.
3. „Dokument erstellen“ – die Nextcloud-URL erscheint ohne Beschreibung in
   einem eigenen Absatz. Discourse kann daraus eine native Onebox-Vorschau
   erzeugen, sofern Nextcloud passende öffentlich erreichbare Metadaten liefert.

Wird die Bestätigung nicht empfangen (z. B. Timeout), zeigt der Dialog das an.
Erneut senden setzt **denselben** Vorgang fort; kein neues Dokument, kein
zweiter Share.

### Bestehende Datei

Eine Office-Datei in den Composer ziehen oder über den Anhangs-Button wählen.
Die Datei wird zuerst normal als Discourse-Anhang hochgeladen und eingefügt.
Danach fragt der Dialog nach dem Speicherziel:

- **Im Forum behalten** (Standard) oder Schließen/Escape: Der Anhang bleibt
  unverändert, es findet kein Nextcloud-Aufruf statt.
- **In Nextcloud gemeinsam bearbeiten**: Nach ausdrücklicher Bestätigung wird
  der Anhang übertragen, der Inhalt geprüft und genau die neue Anhangsreferenz
  durch die bearbeitbare URL ersetzt. Schlägt etwas fehl, bleibt der Anhang
  stehen; eine Wiederholung verwendet denselben Vorgang.

Der Hinweis im Dialog gilt auch für private Themen und persönliche Nachrichten:
Der Nextcloud-Link ist öffentlich bearbeitbar und übernimmt keine
Discourse-Rechte. Andere Dateitypen und andere Anhänge bleiben unberührt.
Fertige Kopien und offene Zielwahlen findest du im Toolbar-Popup unter
„Office-Uploads prüfen“ (nur für die aktuelle Browsersitzung).

Die Discourse-Quelldatei wird nicht gelöscht und nicht mit Nextcloud
synchronisiert; Discourse kann sie später nach eigenen Regeln bereinigen.

### Bereits veröffentlichter Beitrag

Beitragsautor und Staff (mit Bearbeitungsrecht) finden im „…“-Menü des
Beitrags „gemeinsam online bearbeiten“. Die Aktion erscheint nur, wenn der
Beitrag tatsächlich mindestens einen Office-Anhang enthält. Sie listet die
Office-Anhänge des Beitrags; jede Fundstelle ist einzeln auswählbar. Nach
Bestätigung wird der Inhalt geprüft, die Kopie freigegeben und **nur die
ausgewählte Referenz** durch die alleinstehende URL ersetzt. Andere Vorkommen,
benachbarter Text und andere Beiträge bleiben unverändert.

Wurde der Beitrag zwischenzeitlich geändert, bricht die Ersetzung mit einem
verständlichen Hinweis ab. Die Originaldatei und eine bereits erzeugte Kopie
bleiben erhalten; nach erneutem Öffnen kann derselbe Anhang ohne neue Kopie
überführt werden. Die Discourse-Quelldatei wird auch hier nicht gelöscht.

### Nextcloud-Fassung als Anhang übernehmen

Im „…“-Menü steht „Als Discourse-Anhang übernehmen“ als Icon mit Tooltip. Das
gilt für überführte Anhänge **und** für Dokumente, die direkt aus einer Vorlage
erzeugt wurden. Die Aktion lädt die Fassung, die der Link öffentlich freigibt,
prüft sie und ersetzt den ausgewählten Link durch einen normalen
Discourse-Anhang. **Die Nextcloud-Datei und ihre Freigaben bleiben unverändert.**
Geschützte Freigaben oder Freigaben ohne Download lassen sich so nicht
übernehmen; der Dialog weist vor der Bestätigung darauf hin. Ein
zwischenzeitlich geänderter Beitrag wird nicht überschrieben. Der Anhang ist
eine eigenständige Kopie ohne Synchronisation und kann erneut „gemeinsam online
bearbeitet“ werden.

Beide Beitragsaktionen erscheinen wie die übrigen Aktionen nur als Icon; die
Beschriftung steht im Tooltip und im zugänglichen Namen.

### Texte anpassen

Alle Overlay-Texte (Dialogtitel, Hinweise, Tooltips, dort angezeigte
Fehlermeldungen) lassen sich mit dem normalen Discourse-Mechanismus pro
Sprache überschreiben: **Admin → Anpassen → Text**, Suche nach
`nextcloud_office`. Die Schlüssel erscheinen dort als
`js.nextcloud_office.…` (z. B. `js.nextcloud_office.public_link` oder
`js.nextcloud_office.errors.post_changed`) und können je Locale bearbeitet
oder zurückgesetzt werden. Es gibt dafür keine eigenen Plugin-Settings.

## Prüfen

```sh
bash script/check          # Lint, Rubocop, OpenSpec, Plugin-Specs inkl. Chromium, QUnit
bash script/check --fast   # nur statische Prüfungen
```

Die Testumgebung (Postgres 55432, Redis 56379) ist in
[docs/development/local-tests.md](docs/development/local-tests.md) beschrieben.
Was die Checks belegen und was nicht: [docs/development/verification.md](docs/development/verification.md).

## Legacy: Theme und PHP

Die frühere Theme-Component und die PHP-Middleware wurden aus dem Repository
entfernt. Bestehende Installationen werden dadurch nicht automatisch verändert.

## Support & Lizenz

Issues bitte im GitHub-Repository. MIT License, siehe [LICENSE](LICENSE).
