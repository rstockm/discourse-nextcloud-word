# Design

## Context

`label-office-onebox-cards` ist aktiv und noch nicht archiviert; dessen bisher
originbasierte Erkennung wird für diesen Change durch die Office-Filterung
eingeschränkt. `OfficeFormat` kennt sechs Formate. Das Client-Setting enthält
derzeit die rohe Base-URL; `Configuration` validiert sie erst bei Verwendung.

## Goals / Non-Goals

**Goals:** Fail-open bei unklarem Kartentyp, sichere öffentliche Konfiguration,
nachvollziehbare Prüf- und Reviewgrenzen.

**Non-Goals:** MIME-Erkennung durch Download, neue Office-Formate, Nextcloud-
Änderungen, Inhaltsmigration oder ein kompletter Rewrite.

## Decisions

- Der vollständige sichtbare Onebox-Dateiname wird vor jeglicher Dekoration auf
  die sechs bestehenden Erweiterungen geprüft. Ein zulässiger Name beweist keinen
  tatsächlichen MIME-Typ; ohne verlässlichen Namen bleibt die Karte unangetastet.
  Direkte Nextcloud-Abfragen oder neue Server-Endpunkte nur zur Erkennung würden
  zusätzliche Datenflüsse und Kopplung erzeugen und werden vermieden.
- Der rohe Settingwert bleibt serverseitig. Ein validierter Origin wird über eine
  im Ziel-Core belegte öffentliche Erweiterung an Clients ausgegeben; falls diese
  dort nicht verfügbar ist, vor neuer Architekturentscheidung stoppen. Keine
  Anmeldedaten, Pfade, Queries oder Fragmente ausliefern. `Configuration` und
  `OfficeUrl` auf konsistente Validierung prüfen.
- MIT-Lizenzdatei unverändert dem Runtime-Archiv beifügen; Pakettest prüft Inhalt.
- Core-Onebox, Foundation Theme und unterstützte Discourse-Version anhand des
  dokumentierten Zielcommits und aktueller offizieller Quellen prüfen. Tests
  belegen echtes Rendering statt lediglich nachgebautes HTML, sofern lokal möglich.
- GitHub-CI bleibt bis zu einem ausdrücklich freigegebenen Push als nicht live
  verifiziert dokumentiert; keine Behauptung über einen erfolgreichen Lauf.

## Risks / Trade-offs

- Nicht verfügbare, abgeschnittene oder passwortgeschützte Dateinamen → keine
  Dekoration; Links bleiben benutzbar.
- Eine erlaubte Endung beweist nicht das Dateiinnere → keine Sicherheits- oder
  Berechtigungsentscheidung daraus ableiten.
- Ein Ordner mit Office-Endung ist anhand des Titels nicht unterscheidbar und
  kann dekoriert werden; diese Einschränkung ist ausdrücklich akzeptiert.
- Gecachte Clients/abweichender Core → beide Konfigurationspfade gezielt testen;
  bei fehlender öffentlicher API nicht raten.

## Migration Plan

Keine Datenmigration. Nach lokalen Prüfungen Rollout nur mit ausdrücklicher
Freigabe und Plugin-Backup. Rückweg ist das vorherige Runtime-Paket; Rohdaten,
Shares und Dateien bleiben unverändert. Der ältere Change muss vor späterer
Archivierung mit dem eingeschränkten Verhalten abgeglichen werden.
