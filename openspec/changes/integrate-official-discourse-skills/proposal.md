# Proposal

## Why

Discourse veröffentlicht spezialisierte Coding-Skills im offiziellen Core-Repository.
Unser Plugin-Harness soll diese gezielt laden können, statt die ausführlichen
Konventionen manuell nachzubauen oder alle Texte dauerhaft in den Prompt zu laden.

## What Changes

- Sechs Skills samt zugehörigen Referenzen unverändert und versionsgebunden übernehmen:
  `discourse-frontend-conventions`, `discourse-writing-html-css`,
  `discourse-writing-js-tests`, `discourse-writing-rspec-tests`,
  `discourse-site-settings` und `discourse-migration`.
- Lokal unter `vendor/discourse-skills/` ablegen und über eine projektlokale
  OpenCode-V2-Konfiguration registrieren; keine generierten OPSX-Dateien ändern.
- Herkunft, Dateiprüfsummen, Lizenz und manuelle Aktualisierung dokumentieren.
- In `AGENTS.md` und Entwicklungsdokumentation die aufgabenbezogene Verwendung,
  Core-Pfadübersetzung und Kompatibilitäts-/Freigabegrenzen beschreiben.

## Capabilities

### New Capabilities

Keine Produkt-Capability: reine Tooling-/Dokumentationserweiterung.
`skip_specs: true` ist gesetzt; es werden keine künstlichen Produktrequirements erzeugt.

### Modified Capabilities

Keine. Der aktive Change `establish-discourse-development-harness` bleibt unverändert.
Seine Quellen-, Sicherheits- und Freigabegrenzen gelten weiter.

## Impact

Betroffen sind ausschließlich Entwicklungsunterlagen, Skill-Dateien und
projektlokale OpenCode-Konfiguration. Keine neuen Runtime-Abhängigkeiten,
Produktänderungen, Core-Updates, CI-Migration, Commits, Pushes oder Deployments.

Risiken: aktuelle Core-Beispiele sind nicht automatisch mit Ziel-Core
`05445c3bf999c5502ccbe1e13539a15e88d9c9a9` kompatibel; Core-Pfade/Befehle passen
nicht unmittelbar zum Plugin. Upstream-Lizenzhinweise müssen neben den Kopien
erhalten bleiben; die MIT-Lizenz des Projekts darf diese nicht überdecken.
Keine Übernahme von Agentenketten oder pauschaler Ausführungsfreigabe.
