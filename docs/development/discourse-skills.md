# Offizielle Discourse-Skills

Die sechs ausgewählten Skills ergänzen unsere Projektregeln um ausführliche
Discourse-Konventionen. Sie sind Entwicklungskontext, keine Plugin-Abhängigkeit
und keine Freigabe für Befehle, Migrationen, Commits oder Deployments.

## Auswahl und Verwendung

Vor einschlägiger Codearbeit oder einem Review den passenden Skill mit dem
OpenCode-`skill`-Werkzeug laden; mehrere Skills nur bei tatsächlich betroffenen
Bereichen. Explizit ist das auch mit `@<skill-id>` möglich.

| Skill-ID | Laden bei | Mitgelieferte Referenzen |
| --- | --- | --- |
| `discourse-frontend-conventions` | JS/TS-/Glimmer-Klassen und Templates | keine |
| `discourse-writing-html-css` | Markup, SCSS, Layout, FormKit-Styling, Accessibility | fünf Dateien unter `references/` |
| `discourse-writing-js-tests` | QUnit-Unit-, Komponenten- und Acceptance-Tests | keine |
| `discourse-writing-rspec-tests` | Ruby-, Request-, Job- und Systemtests | vier Dateien unter `references/` |
| `discourse-site-settings` | neue/geänderte Settings und deren Review | keine |
| `discourse-migration` | vor Schreiben oder Review einer Datenbankmigration | keine |

Die jeweils relevante Referenzdatei zusätzlich lesen, z. B.
`references/accessibility.md` oder `references/request-specs.md`. Die Dateien
werden nicht schon durch das Laden des Skills vollständig in den Kontext geladen.

## OpenCode-Anbindung

[`opencode.json`](../../opencode.json) registriert
`./vendor/discourse-skills/skills` als zusätzliche lokale Skill-Quelle.
OpenCode von der **Projektwurzel** aus verwenden: relative Skill-Quellen werden
laut [V2-Dokumentation](https://opencode.ai/docs/skills) vom aktiven
Arbeitsverzeichnis aus aufgelöst. Beliebige Unterverzeichnis-Locations sind
hier nicht zugesichert. Bei fehlender Erkennung zuerst Location und
Konfiguration prüfen, gegebenenfalls `/reload` verwenden.

Die generierten OPSX-Skills in `.opencode/skills/` bleiben eigenständig und
unverändert. Keine globalen Skill-Pfade, Symlinks auf fremde Checkouts,
Agentenketten oder automatischen Updater sind nötig.

## Anwendung auf unser Plugin

- Upstream-Pin: `97a293bfc64a3f82f2a907aeb2b74abc0063c22d`, geprüft
  **2026-11-16**. Unser getesteter Ziel-Core bleibt
  `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` (Discourse 2026.10.0).
  Der neuere Skill-Stand beweist keine Verfügbarkeit von APIs, Tokens,
  Testhelfern oder Generatoren am Ziel-Core. Diese vor Verwendung dort prüfen.
- Core-Pfade wie `frontend/discourse/`, `app/assets/stylesheets/` und
  `docs/developer-guides/` beziehen sich auf den isolierten Core
  `.local/discourse/`, nicht auf gleichnamige Plugin-Verzeichnisse.
  `plugins/<name>/` entspricht dort
  `plugins/discourse-nextcloud-office/`; in diesem Repository entfällt dieser
  Präfix. Plugin-Styles liegen unter `assets/stylesheets/`, Frontend-Tests unter
  `test/javascripts/`, Settings in `config/settings.yml`.
- Relative Links innerhalb des vendorten Bestands auf `references/` bleiben
  lokal verfügbar. Links wie `../../docs/…` oder `../../../frontend/…` stammen
  aus der Core-Verzeichnisstruktur und sind **keine lokalen Plugin-Links**.
  Den benannten Core-Pfad im Ziel-Checkout lesen oder im
  [offiziellen gepinnten Repository](https://github.com/discourse/discourse/tree/97a293bfc64a3f82f2a907aeb2b74abc0063c22d)
  nachschlagen. Kein vollständiger Core-Dokumentationsbaum wird mitgeliefert.
- Core-`bin/*`-Beispiele über unseren isolierten Wrapper ausführen, soweit im
  Auftrag erforderlich, etwa
  `OFFICE_TEST_PLUGIN=1 bash script/local-core bin/rspec plugins/discourse-nextcloud-office/spec/requests/<datei>`.
  Für QUnit und Systemtests die verifizierten Befehle aus
  [local-tests.md](local-tests.md) verwenden. Gesamteinstieg bleibt
  `bash script/check`; kein zusätzliches Testframework.
- `bin/lint --fix` nur auf konkret auftragsbezogene Dateien begrenzen, nicht
  ungeprüft `--recent` auf fremde Änderungen anwenden. Upstream-Kopien nicht
  formatieren. `pnpm build` aus einem Core-Beispiel ist kein neues
  Plugin-Buildskript; den vorhandenen Asset-/Testweg verwenden.
- Generator-, Schema-Dump-, Datenänderungs- und Löschbeispiele im
  Migrationsskill nur im eigens freigegebenen Migrationsumfang beurteilen.
  Kein Abschalten von Schutzprüfungen oder Ausführen destruktiver SQL-Befehle
  allein aufgrund eines Beispiels. Rollout, Datenverlust und Rückweg gesondert
  prüfen; niemals eine Migration gegen die echte Instanz daraus ableiten.
- S3-/MinIO-Beispiele aus der RSpec-Referenz autorisieren keine Downloads,
  Dienste oder `/etc/hosts`-Änderungen. Theme-Testaufbau nicht auf dieses
  Plugin übertragen; nur synthetische Fixtures verwenden. Diagnose-Logs dürfen
  auch vor ihrer späteren Entfernung keine Secrets oder Share-Tokens enthalten.

## Inhaltsprüfung und Konflikte

Alle sechs `SKILL.md` und neun Referenzdateien wurden vollständig gelesen.
Es wurden darin keine abweichenden Einzel-Lizenzhinweise gefunden.
Die Repository-Lizenzgrundlage und Originalhinweise werden mitgeliefert.

| Bereich | Ergebnis / Umgang |
| --- | --- |
| Frontend | Regeln ausdrücklich auf neue/geänderte Bereiche begrenzen; kein pauschales Umordnen des Bestands. Verweis auf `discourse-writing-typescript` ist nicht installiert und keine Nachinstallationsfreigabe. |
| HTML/CSS | BEM, native Komponenten, FormKit, responsive Layouts und Accessibility passen zum Projekt. Konkrete Token-, Breakpoint-, Service- und Importpfade bleiben am Ziel-Core zu prüfen. |
| JS-Tests | QUnit-/Pretender-Muster passen zum vorhandenen Testweg; neue `tracked()`-/Setup-Helper und Filteroptionen vor Einsatz am Ziel-Core prüfen. |
| RSpec | Öffentliche Verhaltensgrenzen, Fabricators und Page Objects passen; vorhandene Tests nicht allein wegen Namens-/Stilabweichungen umbauen. Tracking-/Zeit-/Request-Helper sind versionsabhängig. |
| Site Settings | Servervalidierung und minimale Client-Freigabe gelten; neue Kategorien-Scope-/Admin-Optionen sind keine Zusage für den Ziel-Core. Verweis auf `discourse-upcoming-changes` bleibt eine nicht installierte optionale Quelle. |
| Migrationen | Pre-/Post-Deploy, Wiederholbarkeit und Rollback prüfen; Rails-Migrationsversion, SafeMigrate-Verhalten und Generatoren aus dem Beispiel nicht blind übernehmen. |

Einzelne Upstream-Aussagen sind untereinander nicht konsistent: Der HTML/CSS-Skill
verbietet neue JSDoc-Kommentare pauschal, der Frontend-Skill verlangt eine
Notwendigkeitsprüfung und beschreibt JSDoc für Deklarationen. Hier gilt:
selbsterklärender Code zuerst, knappe notwendige Vertrags-/Gefahrenhinweise
erhalten; keine Dokumentation bloß wegen einer Quote löschen. Der
Frontend-Skill erlaubt Tests an privaten Membern, die Testskills bevorzugen
öffentliche Verhaltensgrenzen; für neue Tests diese bevorzugen.

Bei Button-Klassen widersprechen sich `@class` im Haupttext und `class`
im Referenzbeispiel. Die tatsächliche DButton-Signatur am Ziel-Core prüfen.
Auch die Accessibility-Referenz ist keine vollständige normative Definition
der Accessible-Name-Berechnung; Namen und Tastaturbedienung tatsächlich prüfen.
Die Aufforderung in `css-repair.md`, Nutzer bei `z-index: 9999` spöttisch zu
beschämen, wird **nicht** übernommen: Probleme sachlich erklären.
Ein fehlerhafter Markdown-Codezaun in derselben Originaldatei bleibt unverändert.

Bei Widersprüchen mit unserem vereinbarten Scope, Sicherheitsregeln oder
Ziel-Core anhalten und den Konflikt offenlegen. Offizielle Herkunft ersetzt
weder Verifikation noch menschliche Zustimmung. Discourses `AI-AGENTS.md`
bleibt eine Quellenreferenz, kein zusätzlich geladener Core-Agentenmodus.

## Herkunft und Pflege

Originale und Lizenzhinweise liegen unter
[`vendor/discourse-skills/`](../../vendor/discourse-skills/README.md).
Das Manifest enthält Originalpfade und SHA-256-Werte. Die GPL-lizenzierten
Upstream-Kopien fallen nicht unter die MIT-Lizenz unseres eigenen Plugin-Codes.
Sie sind nicht im Runtime-Paket enthalten.

Updates nur auf ausdrücklichen Auftrag: neuen offiziellen Commit wählen,
Dateiliste und vollständigen Diff einschließlich Referenzen/Lizenzen prüfen,
Kopien und Manifest gemeinsam aktualisieren und Erkennung/Laden erneut testen.
Keine automatischen `main`-/`latest`-Abrufe beim Projektstart.
