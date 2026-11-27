# Entwicklung

Dieses Projekt besitzt einen Discourse-spezifischen Harness. Er dokumentiert
Regeln und Nachweise, ersetzt aber keine Tests und keine CI-Gates.

## Orientierung

- [Discourse-Standards](discourse-standards.md): verbindliche Vorgaben für neue Arbeit.
- [Offizielle Discourse-Skills](discourse-skills.md): Auswahl, Laden in OpenCode,
  Ziel-Core-Grenzen, Herkunft und Pflege.
- [Quellenregister](upstream-sources.md): geprüfter offizieller Stand und Aktualisierung.
- [Verifikation](verification.md): verfügbare Checks, Lücken und zukünftige Abnahme.
- [Serververtrag](server-contract.md): Endpoints, Settings, Auth- und Fehlerformat.
- [Abnahmematrix](acceptance-matrix.md): Spec-Szenarien und ihre Nachweise.
- [Betrieb](operations.md): Installation, Abnahme auf Testinstanz, Incident, Rollback.
- [Architekturvorschläge und Status](../adr/README.md).
- Ursprung und Freigabe: [Bootstrap-Plan](../plans/2026-10-28-discourse-harness.md).
- Aktueller Change:
  [establish-discourse-development-harness](../../openspec/changes/establish-discourse-development-harness/proposal.md).

## Zielpfad: Plugin

```text
Discourse-Composer (Plugin) → Plugin-Endpoint → Nextcloud WebDAV + OCS → Share-Link
                                                                         ↓
                                                             Collabora über Nextcloud
```

Das Plugin (`discourse-nextcloud-office`) ersetzt die alte Theme-Component plus
PHP-Middleware. Es bietet Vorlagenerstellung, optionales Share-Passwort und die
einmalige Übertragung von sechs Office-Formaten aus dem Composer. Kein
dauerhafter Dateiabgleich und keine Bindung der Shares an Discourse-Gruppen-/
Topic-Rechte (Phase 2). Zielversionen von Discourse/Nextcloud/Collabora und
bisherige Abnahmen auf der Testinstanz stehen in [operations.md](operations.md)
und [verification.md](verification.md); die dort genannten offenen Grenzen
bleiben bestehen und sind keine vollständige Produktionsfreigabe.

Der Legacy-Code der früheren Theme-Component und PHP-Middleware wurde auf
Nutzerwunsch aus dem Repository entfernt. Bestehende Installationen bleiben
davon unberührt.

Für Plugin-Reviews sind `plugin.rb`, `app/`, `assets/`, `config/`, `db/`,
`lib/`, `templates/`, `spec/` und `test/javascripts/` maßgeblich. Das Plugin
ist lokal gegen Core `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` getestet;
spätere Core-Versionen sind nicht automatisch abgedeckt. Der offizielle
Plugin-CI-Workflow ist angelegt, aber noch nicht auf GitHub ausgeführt.

## Arbeitsablauf

1. Anforderung klären; relevante Quellen, Specs, aktive Changes und ADRs lesen.
2. Aktuelle offizielle Discourse-Quellen prüfen und den Stand festhalten.
3. Optional `/opsx-explore`, dann `/opsx-propose <idee>` für relevante Änderungen.
   Proposal, Specs, Design und kleine prüfbare Tasks beschreiben genau einen Scope.
4. Plan vor Umsetzung ausdrücklich freigeben lassen. Kleine risikoarme Fixes
   benötigen keine Pflicht-Spec; Sicherheits-/Datenverlustrisiken bleiben explizit.
5. `/opsx-apply <change>`: unitweise umsetzen, prüfen und erst dann Tasks abhaken.
   Scope-Abweichungen erneut abstimmen; nach drei Fehlversuchen derselben Einheit stoppen.
6. Review und strikte OpenSpec-Validierung plus passende echte Produktchecks.
7. Nur nach weiterer ausdrücklicher Freigabe `/opsx-archive <change>`.
   Das aktualisiert Soll-Specs und archiviert; keine vorzeitige manuelle Kopie.

Offiziell generiert sind außerdem `/opsx-update` und `/opsx-sync`. Änderungen am
Vertrag gehören weiterhin zur abgestimmten Planung; Sync ist keine Umgehung der
Review-/Freigabegrenzen. Die generierten Commands und Skills bleiben unverändert.

OpenSpec-CLI-Aufrufe dieses Projekts nutzen die exakte Version:

```sh
npx --yes @fission-ai/openspec@1.15.0 list --json
npx --yes @fission-ai/openspec@1.15.0 validate --all --strict --no-interactive
```

Node.js/npm und Registry-Zugriff beziehungsweise ein vorhandener npm-Cache sind
dafür nötig. Die Einrichtung wurde mit Node 24.16.0 ausgeführt. Der globale
OpenSpec-Stand 1.14.1 wurde nicht ersetzt; generierte Anweisungen mit `openspec`
sind bei CLI-Ausführung auf den obigen exakt versionierten Aufruf abzubilden.

## Entwicklungsumgebung und Prüfeinstieg

Lokale, isolierte Testumgebung: [local-tests.md](local-tests.md).
Gesamteinstieg für alle Checks: `bash script/check` (siehe
[verification.md](verification.md)); `--fast` überspringt Datenbank und Browser.
Die bisherige Abnahme auf der Testinstanz ist in [operations.md](operations.md)
beschrieben; nicht geprüfte Szenarien bleiben in der Prüfmatrix offen.

Nie Produktionszugänge oder echte Dokumente als Fixtures verwenden. Ein Betrieb
auf einer Testinstanz nur mit synthetischen Dokumenten und ausdrücklich
freigegebenen Zugängen.

Die im alten Theme-/PHP-Weg bekannten Risiken (Überschreiben gleicher Pfade,
öffentlicher Browser-Key, Passwortdaten im Share-Fehlerlog, permissive
MIME-Prüfung, Uploadfehler-Fallback, Entwurfswechsel während asynchroner
Übertragung) adressiert das Plugin. Der nicht mehr gepflegte Legacy-Code und
seine Middleware-Dokumentation wurden auf Nutzerwunsch entfernt.
