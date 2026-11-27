# Vendorte Discourse-Skills

Unveränderte Quelldateien aus dem offiziellen Repository
[`discourse/discourse`](https://github.com/discourse/discourse/tree/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/.skills),
Commit `97a293bfc64a3f82f2a907aeb2b74abc0063c22d`, geprüft am 2026-11-16.
Autoren sind die jeweiligen Discourse-Mitwirkenden; dies sind keine von uns
erstellten oder offiziell für dieses Plugin zertifizierten Skills.

## Lizenz und Bestand

Die Originalkopien unter `skills/` sowie `COPYRIGHT.md` und `LICENSE.txt`
behalten ihre Upstream-Lizenzhinweise und sind **nicht unter der MIT-Lizenz
des Plugin-Projekts** lizenziert. Grundlage ist GPL-2.0-or-later gemäß dem
unverändert mitgelieferten [Legal Notice](COPYRIGHT.md) und
[Lizenztext](LICENSE.txt). In den ausgewählten Skill-Dateien wurden keine
abweichenden Einzel-Lizenzhinweise gefunden.

[`manifest.json`](manifest.json) ordnet jeder der 17 Originaldateien ihren
ursprünglichen Repository-Pfad und SHA-256-Wert zu. Nur `.skills/` wurde
beim Import in `skills/` umbenannt; Dateiinhalte bleiben byteidentisch.
Diese README und das Manifest sind lokale Begleitdateien.
Kein automatisches Formatieren oder Korrigieren der Originale.

## Pflege

Updates nur nach ausdrücklichem Auftrag auf einen konkreten offiziellen Commit:

1. Die sechs ausgewählten Verzeichnisse vollständig einschließlich Referenzen
   und Lizenzänderungen vergleichen; neue Skripte nicht ungeprüft ausführen.
2. Vollständigen Bestand und Manifest gemeinsam aktualisieren; entfernte Dateien
   gezielt prüfen, nicht pauschal das Verzeichnis überschreiben.
3. Originalbytes und SHA-256-Werte gegen den gewählten Commit prüfen.
4. Alle sechs IDs in OpenCode laden, mitgelieferte Referenzen lesen und den
   Nachweis in der Projekt-Prüfmatrix aktualisieren.

Die lokale Integrationsanleitung
[`docs/development/discourse-skills.md`](../../docs/development/discourse-skills.md)
beschreibt Verwendung, Pfadübersetzung, Konflikte und Ziel-Core-Grenzen.
Der Bestand gehört nur zur Entwicklung und nicht ins Plugin-Runtime-Paket.

Lokale Integritätsprüfung von der Projektwurzel:

```sh
python3 - <<'PY'
import hashlib
import json
from pathlib import Path

root = Path("vendor/discourse-skills")
manifest = json.loads((root / "manifest.json").read_text())
for entry in manifest["files"]:
    actual = hashlib.sha256((root / entry["path"]).read_bytes()).hexdigest()
    assert actual == entry["sha256"], entry["path"]
print(f'{len(manifest["files"])} Originaldateien unverändert.')
PY
```
