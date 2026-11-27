# Proposal

## Why

Die Reviewprüfung zeigt Lücken bei Paketlizenz, Client-Konfigurationsgrenze,
Theme-Nachweis und Dokumentation. Die Onebox-Dekoration erfasst außerdem bisher
auch nicht zu Office gehörende Nextcloud-Shares.

## What Changes

- Dekoration auf erkennbare Office-Dateien der konfigurierten Nextcloud begrenzen;
  nicht identifizierbare Karten bleiben unverändert.
- Nur einen validierten Origin statt des rohen Base-URL-Settings exponieren;
  synthetische Negativtests schützen gegen versehentlich offengelegte Zugangsdaten.
- MIT-Lizenz in das Plugin-Runtime-Paket aufnehmen und die Paketprüfung ergänzen.
- Native Discourse-Integration, echte Onebox- und Foundation-Theme-Darstellung
  gezielt prüfen und mit passenden Tests absichern.
- Reviewdokumentation, Update- und CI-Nachweise klären; keine ungefragten
  Commits, Pushes, Deployments oder Löschungen des Legacy-Bestands.

## Capabilities

### New Capabilities

- `office-card-review-safety`: Office-Kartenerkennung und sichere Client-Konfiguration;
  ergänzt die noch nicht archivierte Capability `office-composer` aus
  `label-office-onebox-cards`.

### Modified Capabilities

- Keine Haupt-Spec vorhanden; `openspec/specs/` ist leer.

## Impact

Betroffen sind Plugin-Konfiguration, Onebox-Initializer, Tests, Paketierung und
Entwicklungsdokumentation. Nicht betroffen sind Rohbeiträge, Linkziele, Nextcloud-
Dateien, Berechtigungen und die MIT-Lizenzwahl. Eine Endung ist nur ein Indiz
für einen Dateityp; auch Ordner mit passender Endung können dekoriert werden.
Fehlende oder verdeckte Metadaten werden nicht erraten.
