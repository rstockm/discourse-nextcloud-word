# Offizielle Quellen und geprüfter Stand

Ursprüngliche Recherche: **2026-10-28**, Ziel-Core erneut geprüft am
**2026-11-06**. Dieses Register belegt geprüfte Stände, nicht eine dauerhaft
garantierte Aktualität. Tatsächliche Zielversionen und Verbindungsnachweise
stehen im [Betriebsrunbook](operations.md).

## Referenzen

Skill-Einbindung 2026-11-16: sechs offizielle
[Discourse-Skills](https://github.com/discourse/discourse/tree/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/.skills)
am Commit `97a293bfc64a3f82f2a907aeb2b74abc0063c22d` vollständig mit neun
Referenzdateien geprüft und unverändert unter `vendor/discourse-skills/`
übernommen. [Manifest](../../vendor/discourse-skills/manifest.json) mit
Originalpfaden und SHA-256; Original-Lizenz und Copyright sind mitgeliefert.
Die Upstream-Kopien bleiben separat GPL-2.0-or-later lizenziert.
[OpenCode V2 Config](https://opencode.ai/docs/config) und
[Skills](https://opencode.ai/docs/skills) am selben Datum abgerufen:
Root-`opencode.json` registriert eine lokale zusätzliche Skill-Quelle,
relative Skill-Pfade beziehen sich auf die aktive Location.
Auswahl, Inhaltskonflikte, Grenzen und Aktualisierung:
[Integrationsanleitung](discourse-skills.md).
[AI-AGENTS.md](https://github.com/discourse/discourse/blob/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/AI-AGENTS.md)
bleibt nur Quellenreferenz und wird nicht als zusätzliche Anweisung geladen.
Keine Änderung des getesteten Ziel-Core `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`.

Review-Abgleich 2026-11-13: Offizielles Plugin-Skeleton
[`9c79225314c80e3a5328730c51ff00fa5c7984c8`](https://github.com/discourse/discourse-plugin-skeleton/tree/9c79225314c80e3a5328730c51ff00fa5c7984c8)
und Core `main` [`a98de08f3e83c1d98276756c818beffd9bfc6596`](https://github.com/discourse/discourse/tree/a98de08f3e83c1d98276756c818beffd9bfc6596)
gegen Ziel-Core `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` geprüft:
Das Skeleton verwendet `plugin.rb`, `enabled_site_setting` und dieselben
Frontend-Lint-Abhängigkeiten wie dieses Projekt. `add_to_serializer` ist in
beiden Core-Ständen vorhanden; das offizielle `discourse-math` verwendet es
für `:site`. `api.decorateCookedElement` und `DModal` bleiben im aktuellen Core
vorhanden. Das `allowlistedgeneric`-Markup stammt dagegen aus Onebox-Templates
und ist kein stabiler Plugin-API-Vertrag. `register_preloaded_data` existiert im
aktuellen Core, ist aber am gepinnten Ziel-Core nicht belegt und daher keine
Kompatibilitätsgrundlage. Dieser Quellenvergleich ersetzt keinen Test mit dem
aktuellen Core.

Zielwahl-Dialog 2026-11-10: offizielles
[`radio-group.gjs`](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/form-kit/components/fk/control/radio-group.gjs)
am gepinnten Ziel-Core und auf aktuellem `main` erneut abgerufen (identisch).
FormKit bietet native Fieldset-/Radio-
Semantik; lokale offizielle FormKit-/UI-kit-Guides sowie `download-calendar`
und `DModal` am selben Stand geprüft. Neue Zielwahl nutzt FormKit und UI-kit,
keine eigenen Eingabe-/Modalprimitiven.

Nachrichtenprüfung 2026-11-07: offizielle richdocuments-Quellen
[`v12.0.1/src/document.js`](https://github.com/nextcloud/richdocuments/blob/v12.0.1/src/document.js)
und [`src/services/postMessage.tsx`](https://github.com/nextcloud/richdocuments/blob/v12.0.1/src/services/postMessage.tsx)
abgerufen, außerdem beide Dateien auf `stable35` geprüft. Fehlender
Self-Parent-Guard im installierten Bundle verifiziert; kein offizieller
passender Fix nachgewiesen. Deshalb ist der neue Guard ausdrücklich eine
lokale temporäre Korrektur, getrennt vom früheren offiziellen Bind-Backport.

URL-Einfügung 2026-11-07: offizielles
[`ProsemirrorTextManipulation`](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/static/prosemirror/lib/text-manipulation.ts)
erneut abgerufen; am Ziel-Core zusätzlich `d-editor.gjs` und
`textarea-text-manipulation.ts` geprüft. `composer:insert-text` ist der
gemeinsame native Weg: Rich Text ersetzt mit einem geparsten Block,
Textarea fügt den Text inklusive Absatzabständen ein. Toolbar-`addText`
verwendet im Rich-Editor dagegen nur den Inhalt eines Absatzes.

Dialogprüfung 2026-11-07: offizielles FormKit
[`control/input.gjs`](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/form-kit/components/fk/control/input.gjs)
am Ziel-SHA und aktuelles `main` abgerufen. `@after` rendert den nativen
nicht editierbaren Suffix; lokal am Ziel-SHA zusätzlich FormKit-Guide,
`FKSubmit`, `form.Actions` und Container-CSS für `@format="full"` geprüft.
Keine neue Formbibliothek, keine Änderungen an Core oder Testbaseline.

Ergänzung 2026-11-06: tatsächlicher Cloudron-Zielstand ist Discourse
`2026.10.0`, offizieller Core-Commit
`05445c3bf999c5502ccbe1e13539a15e88d9c9a9`. Quellvergleich mit der bisherigen
Testbaseline, direkte SHA-256-Prüfung auf Cloudron und Laufzeitnachweise werden
im [Kompatibilitätsbericht](discourse-2026-10-compatibility.md) geführt.
Lokaler Testwrapper und CI pinnen diesen Zielcommit. Die folgenden
Oktober-Angaben bleiben historische Recherche, nicht der aktuelle CI-Pin.

| Quelle | Geprüfter Stand | Verwendung |
| --- | --- | --- |
| [Theme-Skeleton](https://github.com/discourse/discourse-theme-skeleton) | `ddf372574ecf94f7062659f3498df403a4036907`, 2026-10-19; HEAD am Prüfdatum bestätigt | Struktur, package.json, tsconfig.json, CI-Einstieg |
| [Discourse Core](https://github.com/discourse/discourse) | `ed9ca7fd7542c862ab64b1a71b8b267e03a2ad74`, 2026-10-28 | Offizieller Theme-Einstieg, Quick Reference und konkrete Plugin-API |
| [Theme CLI](https://github.com/discourse/discourse_theme) | `cdc18da0174c2b70989424d5546749063698aed8`; HEAD am Prüfdatum bestätigt | README: watch/upload und rspec mit Checkout oder Docker |
| [Gemeinsamer Theme-CI-Workflow](https://github.com/discourse/.github/blob/main/.github/workflows/discourse-theme.yml) | Repository-HEAD `83e5990bc53a4e0eddabda672558e29382072bd6`, 2026-10-26 | Lint, Typen, Frontend-, Backend- und Systemtest-Erkennung; noch nicht installiert |
| [OpenSpec](https://github.com/Fission-AI/OpenSpec) | npm `latest` = `1.15.0`, lokaler exakt versionierter Aufruf bestätigt | Offizielles Core-Profil und OpenCode-Integration, Schema `spec-driven` |
| [OpenCode V2 Instructions](https://opencode.ai/v2/docs/instructions) | Am Prüfdatum abgerufen, nicht versionierter Webstand | Root-AGENTS.md wird automatisch erkannt |

Konkrete Core-Quellen:

- [Theme-Einstieg](https://github.com/discourse/discourse/blob/ed9ca7fd7542c862ab64b1a71b8b267e03a2ad74/docs/developer-guides/docs/05-themes-components/01-developing-themes.md).
- [Quick Reference](https://github.com/discourse/discourse/blob/ed9ca7fd7542c862ab64b1a71b8b267e03a2ad74/docs/developer-guides/docs/05-themes-components/02-quick-reference.md).
- [Plugin-API](https://github.com/discourse/discourse/blob/ed9ca7fd7542c862ab64b1a71b8b267e03a2ad74/frontend/discourse/app/lib/plugin-api.gjs):
  funktionale Composer-Menü-Actions, Outlets, Transformer und differenzierte
  `modifyClass`-Deprecation. Kein pauschaler Beleg für alle weiteren API-Nutzungen.
- [Moderner Tutorial-Einstieg](https://meta.discourse.org/t/theme-developer-tutorial-1-introduction/357796)
  wird vom offiziellen Einstieg empfohlen; vor Übernahme einzelner Tutorial-Muster erneut lesen.

## Beobachtete Skeleton-Werkzeuge, nicht installierte Projektabhängigkeiten

`package.json` des geprüften Skeleton: Node >=22, pnpm 12.11.2,
`@discourse/lint-configs` 3.8.2, ESLint 10.6.0, Prettier 3.8.1,
Stylelint 17.5.0, `@discourse/types` 2026.10.0-a5125163 und
TypeScript **7.1.0-dev.20260930.4** mit `ember-content-mapper`.
Diese Liste ist ein Recherchebeleg, keine unbesehene Installationsanweisung.

Die TypeScript-Version ist eine Vorabversion. Ein Tooling-Change muss vorab
begründen, ob er das offizielle Setup übernimmt oder eine kompatible Abweichung
vorschlägt; nicht stillschweigend eine alte Vorlage bevorzugen.

## Aktualisierung

1. Vor relevanten Änderungen aktuellen offiziellen Stand und betroffene
   Ziel-Core-Schnittstelle abrufen; bei widersprüchlichen Quellen Konflikt offenlegen.
2. Prüfdatum, Version/SHA und entscheidungsrelevante Unterschiede im Change
   beziehungsweise diesem Register festhalten. Keine Aktualität bei Abruffehlern behaupten.
3. Versionsupdates als expliziten überprüften Diff ausführen, Lockfiles/Tests
   berücksichtigen. Generierte Ergebnisse bei Konflikten nicht überschreiben.
4. OpenSpec-Updates ebenfalls bewusst versionieren und dann offizielle Integration
   erneuern. Keine eigenen Änderungen an generierten Commands/Skills pflegen.

Die ursprünglichen `guidelines/` wurden beim Harness-Aufbau gelesen und später
auf Nutzerwunsch lokal entfernt. Ihr
Vite-/Tailwind- bzw. Django-Referenzstack wird durch das Discourse-Profil ersetzt;
Prozess, Sicherheit und passende Datei-Validierungsregeln werden übernommen.
