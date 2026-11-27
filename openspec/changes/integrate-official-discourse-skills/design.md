# Design

## Context

Motivation und Umfang: [proposal.md](proposal.md). Der Arbeitsbaum war zu Beginn
sauber. `.opencode/` enthält die generierten OPSX-Commands/-Skills, keine eigene
Konfiguration. Hauptspecs sind noch nicht archiviert; der bestehende
Harness-Change wird nicht nachträglich umgeschrieben.

Geprüfte Quellen am 2026-11-16:

- Discourse Core `97a293bfc64a3f82f2a907aeb2b74abc0063c22d`,
  [Skills](https://github.com/discourse/discourse/tree/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/.skills),
  [COPYRIGHT.md](https://github.com/discourse/discourse/blob/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/COPYRIGHT.md)
  und `LICENSE.txt`: GPL-2.0-or-later als Repository-Lizenzgrundlage, sofern
  einzelne Dateien keine abweichenden Hinweise tragen.
- [OpenCode V2 Skills](https://opencode.ai/docs/skills): zusätzliche lokale
  Skill-Verzeichnisse über `skills`; relative Pfade beziehen sich auf das aktive
  Arbeitsverzeichnis, nicht auf die Konfigurationsdatei.
- `script/package-plugin` verwendet eine explizite Laufzeit-Dateiliste;
  `vendor/` und OpenCode-Konfiguration sind nicht im Runtime-Archiv.
- Unser Projekt besitzt eine MIT-Lizenz. Fremde Skill-Dokumente behalten daher
  ihre eigene Lizenz und werden klar getrennt gekennzeichnet.

## Goals / Non-Goals

**Goals:** lokale, nachvollziehbare und bedarfsgerecht ladbare Upstream-Texte;
keine selbst entwickelten Ersatz-Skills und keine globale Konfigurationsänderung.

**Non-Goals:** Core-Agentenmodus übernehmen, alle 18 Skills installieren, neue
Agenten/MCP-Server/Skriptausführungen autorisieren oder Plugin-Code modernisieren.

## Decisions

1. **Unveränderte Kopien statt Fork oder externer Checkout.**
   `vendor/discourse-skills/skills/<id>/` enthält die sechs ausgewählten
   Skill-Verzeichnisse vollständig. Benachbart liegen `LICENSE.txt`,
   `COPYRIGHT.md`, ein Herkunftsmanifest mit ursprünglichen Pfaden und
   SHA-256-Prüfsummen sowie eine kurze deutsche Pflegeanleitung.
   Vor dem Kopieren alle ausgewählten Inhalte und lokalen Referenzen prüfen.
   Zusätzliche Core-Quellen bleiben verlinkte, am Ziel-Core zu prüfende Quellen;
   sie werden nicht als hier vorhandene Dateien ausgegeben.
   Kein automatischer Updater und kein Submodule.

2. **Projektlokale Registrierung ohne OPSX-Eingriff.**
   Root-`opencode.json` mit veröffentlichtem `$schema` und
   `skills: ["./vendor/discourse-skills/skills"]` verwenden.
   Keine `instructions`-URL auf das bewegliche Discourse-`main`, keine
   Änderungen an generierten `.opencode/`-Dateien.
   Die Quelle setzt Projektwurzel als aktive OpenCode-Location voraus;
   dies dokumentieren und dort prüfen. Kein ungetestetes Versprechen für
   beliebige Unterverzeichnis-Locations. Gegenüber Symlinks auf einen externen
   Checkout bleibt der Bestand reproduzierbar und eigenständig.

3. **Lokaler Adapter ausschließlich in Projektregeln und Dokumentation.**
   `AGENTS.md` nennt passende Auslöser für die sechs Skills und verweist auf eine
   knappe Integrationsanleitung unter `docs/development/`.
   Core-Pfade sind relativ zum isolierten Core zu lesen; Plugin-Pfade entsprechen
   diesem Repository. `bin/*`-Beispiele über `script/local-core` und vorhandene
   Prüfeinstiege ausführen, `--fix` auf auftragsbezogene Dateien beschränken.
   Fehlende API/Helper nicht durch Annahmen ersetzen: Ziel-Core prüfen,
   Konflikte berichten. Keine Erlaubniserweiterung durch Skill-Anweisungen.
   `AI-AGENTS.md` nur als versionierte Quellenreferenz, nicht als geladene
   zusätzliche globale Anweisung verwenden.

4. **Kleine Integration statt neuer Architektur.**
   Kein ADR nötig: keine neue Runtime-/Sicherheitsarchitektur oder strategische
   Tool-Abhängigkeit; bestehende Harness- und Freigaberegeln bleiben bestehen.

## Risks / Trade-offs

- Neuere Core-Beispiele → getesteten Ziel-Core ausdrücklich beibehalten;
  Anwendungsfälle und Abweichungen vor tatsächlicher Codearbeit prüfen.
- Fremdlizenz → Originalhinweise mitliefern und MIT-Ausnahme für diesen
  Verzeichnisbestand dokumentieren; abweichende Einzelhinweise respektieren.
- Referenzen auf nicht installierte Skills → nicht stillschweigend alle weiteren
  Skills nachinstallieren; fehlende Skills/Quellen als solche benennen.
- Instruktionskonflikte und mutierende Beispiele → lokale Grenzen deutlich
  dokumentieren; keine automatischen Befehle aus Dokumenten.
- Skill-Erkennung → tatsächliche OpenCode-Auflistung und Ladevorgang nachweisen;
  Dateiexistenz allein reicht nicht. Fehlende Prüfoption als blockiert ausweisen.

## Migration Plan

Nach Freigabe Kopien und Registrierung hinzufügen, Dokumentation anpassen,
Checks ausführen. Rückweg: ausschließlich in diesem Change eingeführten
Skill-Eintrag, Upstream-Bestand und Dokumentationsergänzungen entfernen.
Keine Datenmigration, globale Konfiguration, Deployment oder Archivierung.
Updates erfolgen nach explizitem Auftrag als Diff mit neuem Commit und Prüfsummen.
