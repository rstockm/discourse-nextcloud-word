# Tasks

## 1. Offiziellen Skill-Bestand übernehmen

- [x] 1.1 Die sechs ausgewählten Skill-Verzeichnisse am Commit `97a293bfc64a3f82f2a907aeb2b74abc0063c22d` vollständig lesen und auf Einzel-Lizenzen, referenzierte Dateien, Core-Abhängigkeiten und Instruktionskonflikte prüfen; Ergebnisse und Anwendungsgrenzen in der Integrationsanleitung dokumentieren.
- [x] 1.2 Geprüfte Originaldateien unter `vendor/discourse-skills/skills/` mit `LICENSE.txt`, `COPYRIGHT.md`, Herkunftsmanifest und Pflegehinweisen hinzufügen; alle übernommenen Dateien byteweise gegen den Pin und anhand der gespeicherten SHA-256-Prüfsummen prüfen, Lizenzabgrenzung zur Projekt-MIT-Lizenz dokumentieren.

## 2. Registrierung und Projektregeln

- [x] 2.1 Root-`opencode.json` gemäß aktueller offizieller V2-Konfigurationsdokumentation um die lokale Skill-Quelle anlegen; JSON prüfen und in OpenCode an der Projektwurzel alle sechs IDs ohne Überschreiben der bestehenden OPSX-Skills nachweisen.
- [x] 2.2 `AGENTS.md`, `docs/development/README.md`, `discourse-standards.md` und `upstream-sources.md` um Skill-Auslöser und Integrationsanleitung ergänzen; relative Dokumentlinks prüfen und Core-/Plugin-Pfade, lokalen Testwrapper, Ziel-Core, sichere Befehlsausführung und Freigabegrenzen nachvollziehbar abgleichen.

## 3. Integrationsnachweis

- [x] 3.1 Alle sechs Skills tatsächlich mit dem OpenCode-Skill-Werkzeug laden und mindestens eine zugehörige Referenzdatei über den jeweiligen Basisverzeichnis-Pfad lesen; Herkunft, Konflikte, nicht verfügbare Quellen und erfolgreiche oder blockierte Erkennung in `docs/development/verification.md` festhalten.
- [x] 3.2 `bash script/check --fast`, `bash script/test-package-plugin`, `npx --yes @fission-ai/openspec@1.15.0 validate integrate-official-discourse-skills --strict --no-interactive` und `git diff --check` ausführen; neue ungetrackte Plan-/Integrationsdateien zusätzlich auf Whitespace prüfen. Nachweisen, dass generierte `.opencode/`-Dateien unverändert und Skills nicht im Runtime-Paket enthalten sind; keine Plugin-Laufzeittests behaupten.

## Workflow follow-up

- Archivierung nur nach gesonderter ausdrücklicher Freigabe; kein Commit, Push oder Deployment im Rahmen dieses Changes.
