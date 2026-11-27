# Kompatibilitätsprüfung: Cloudron Discourse 2026.10.0

Prüfdatum: 2026-11-06. Ziel ist die vorhandene Cloudron-Version, kein Upgrade
des Forums. Quellvergleich und Umsetzung sind unten getrennt dokumentiert.

## Vergleichsstände

| Stand | Commit | Herkunft |
| --- | --- | --- |
| Cloudron-Ziel `2026.10.0` | `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` | App-Shell: `git rev-parse HEAD`, `lib/version.rb` |
| Bisherige Testbaseline `2026.11.0-latest` | `adf7244270b88a5485b32c7e815217e35c68b4e4` | isolierter lokaler Core |

Der Zielcommit wurde aus dem offiziellen Repository
`https://github.com/discourse/discourse` abgerufen. Er trägt das Commitdatum
2026-10-27; die Testbaseline stammt vom 2026-10-28. Die Versionsnummern allein
überzeichnen hier den zeitlichen Abstand. Insgesamt unterscheiden sich 634
Dateien, überwiegend außerhalb der vom Plugin verwendeten Schnittstellen.

## Unveränderte Schnittstellen

Mit Git-Objektvergleich auf beiden Commits geprüft:

- `frontend/discourse/app/lib/api.js`, `lib/plugin-api.gjs`, `lib/ajax.js`:
  Initialisierung, Toolbar-Menü und Upload-Registrierung sowie AJAX.
- `components/form.gjs` und der gesamte Verzeichnisbaum `form-kit`.
- Der gesamte Verzeichnisbaum `ui-kit`, insbesondere `d-button.gts`,
  `d-modal.gts` und `d-editor.gjs`.
- `components/composer-editor.gjs`, `lib/uppy/composer-upload.js`,
  `services/composer.js`, `services/modal.js`,
  `lib/textarea-text-manipulation.ts` sowie die Dialog-Service-Pfade.
- Der gesamte Verzeichnisbaum `frontend/discourse-i18n`.
- `lib/final_destination` inklusive SSRF-Prüfung und IP-Freigaben,
  `lib/distributed_mutex.rb`, `lib/rate_limiter.rb`,
  `lib/site_setting_extension.rb`, `lib/plugin.rb`.
- `Gemfile`, `Gemfile.lock`, `pnpm-lock.yaml` und `db/migrate`.

Zusätzlich auf der laufenden Cloudron-App sieben Dateien per SHA-256 gegen
die lokale Testbaseline verglichen: Plugin-API, Form, Modal, Composer-Upload,
SSRFDetector, DistributedMutex und RateLimiter. Alle sieben identisch.

## Relevante Änderungen und Bewertung

| Änderung in der neueren Baseline | Bewertung für dieses Plugin |
| --- | --- |
| `ApplicationController`: neuer Helper für anonyme lokalisierte Crawler-URLs | Kein geänderter Session-/CSRF-Guard im Diff; Helper wird nicht verwendet |
| Composer-Modell: zusätzliche Typdokumentation an `create` | Kein Laufzeitunterschied dieser Methode |
| Rest-/Site-/Store-Modelle auf TypeScript umgestellt | Plugin importiert diese Module nicht direkt; indirekte Nutzung über Composer bleibt ein Laufzeittest |
| Plugin-Build: Bundle-Analyse, Brotli und Behandlung von Produktions-Testbundles | Keine erkennbare zusätzliche API-Anforderung des Plugin-Codes; Assets auf Zielstand trotzdem neu bauen und prüfen |
| Plugin-Instance: neue User-Card-Preloader | Werden nicht verwendet |

Die Cloudron-App meldet Ruby `3.4.9`, Node `24.22.1` und rubyzip `3.7.0`.
Die lokale Dokumentation nennt Ruby `3.4.12`; gleiche Minor-Version ersetzt
keinen Test auf Linux. Besonders wichtig: rubyzip entspricht dem geprüften
Stand des Paketvalidators; kein neuer ZIP-Adapter erforderlich.

## Ergebnis und notwendiger Folgeschritt

**Keine fehlende, vom Plugin unmittelbar benötigte Core-API gefunden.**
Eine Unterstützung von `2026.10.0` erscheint ohne Legacy-UI oder zusätzliche
Abhängigkeiten möglich. Ein Discourse-Upgrade ist aus diesem Vergleich nicht
begründet.

Die bisherige Angabe `required_version: 2026.11.0-latest` in `plugin.rb`
passte nicht zum Ziel. Aus Quellgleichheit allein wird keine erfolgreiche
Zielkompatibilität abgeleitet.

Für die Freigabe des Zielstands:

1. Testbaseline auf den exakten Zielcommit ausrichten, ohne die bisherige
   Testumgebung oder fremde Änderungen zu überschreiben.
2. Plugin-Assetbuild, Backend-, QUnit- und Composer-Systemtests gegen diesen
   Stand ausführen; Mindestversion und CI-Pin konsistent anpassen.
3. Installation und Neustart auf der Cloudron-Testinstanz prüfen, dann den
   echten Nextcloud-/Collabora-Roundtrip in einem dedizierten Testordner durchführen.

### Umsetzung am 2026-11-06

Vom Nutzer ausdrücklich beauftragt. `script/local-core` und der offizielle
Plugin-CI-Workflow pinnen jetzt `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`;
`plugin.rb` nennt `2026.10.0` als Mindestversion. Keine Produktlogik oder
Frontend-API musste geändert werden; Lockfiles sind unverändert.

Der lokale Core wurde bei sauberem getracktem Worktree auf den Zielcommit
gewechselt, ohne Reset oder Löschen der Testdaten. Der bisherige Commit bleibt
im lokalen Git erhalten. Der Core-Build erkannte den geänderten Tree-Hash und
wurde vollständig neu erstellt: keine Wiederverwendung des 2026.11-UI-Builds.
PostgreSQL und Redis laufen ausschließlich auf den dokumentierten
Loopback-Ports, ohne Systemdienste.

Bereits ausgeführt:

- `script/assemble_ember_build.rb` mit Plugin: Core und 47 Plugins gebaut.
- Fokussierte Boot-/Operationstests: 15 Beispiele, 0 Fehler.
- Vollständige Backend-Tests: 192 Beispiele, 0 Fehler (Seed 1043).
- `bash script/check --fast`: Exit 0 (Lint/Typen, Rubocop 40 Dateien,
  strikte OpenSpec-Validierung 2/2, Whitespace).
- Nativer `bin/lint --fix` für `plugin.rb`: erfolgreich.

Abschließender Gesamtlauf `bash script/check` auf dem Zielcommit erfolgreich:

- 192 Backend-Beispiele, 0 Fehler (Seed 9000).
- 26 Chromium-Systemtests, 0 Fehler (Seed 4383), einschließlich beider
  Composer-Editoren, deutscher UI, Tastatur, Retry und Geometrie bei vier
  Viewports.
- 7 QUnit-Tests, 0 Fehler (Seed WHG2vwuL); keine Deprecations protokolliert.
- Lint/Typen, Rubocop (40 Dateien), OpenSpec strikt (2/2), Whitespace und
  Plugin-Assetbuild erfolgreich.

Damit ist die Mindestversion `2026.10.0` auf dem exakten Ziel-Core lokal
verifiziert. GitHub-CI und Installation auf der Cloudron-App sind nicht Teil
dieses lokalen Nachweises. Keine Forum-Einstellungen, Plugins oder Dienste
auf Cloudron wurden geändert; der echte Nextcloud-/Collabora-Roundtrip bleibt
offen.
