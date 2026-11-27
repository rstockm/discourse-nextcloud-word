# Spec Delta

## Purpose

Betreiber können Cloud-Transfers des Office-Plugins auf globale Admins und
die zuständigen Kategorie-Gruppenmoderatoren beschränken, ohne die Dateirechte
in Discourse oder Nextcloud zu ändern.

## ADDED Requirements

### Requirement: Opt-in in den Plugin-Einstellungen

Das Plugin SHALL im Discourse-Adminbereich einen standardmäßig deaktivierten
Schalter für die Beschränkung auf globale Admins und Kategorie-Gruppenmoderatoren
anbieten.

#### Scenario: Deaktivierter Schalter erhält die bisherigen Rechte

- **WHEN** der Schalter nicht aktiviert ist oder wieder deaktiviert wird
- **THEN** gelten unverändert die bisherigen Rechte je Ablauf: im Composer die bisherigen Anmelde- und gegebenenfalls Upload-Besitzprüfungen, bei Überführung und Rückübernahme Autor oder Staff mit den bisherigen Sicht- und Bearbeitungsrechten

#### Scenario: Discourse-Kategoriegruppenmoderation ist deaktiviert

- **WHEN** ein Admin den Plugin-Schalter einschalten will, während die Discourse-Kategoriegruppenmoderation deaktiviert ist
- **THEN** weist das Plugin die Aktivierung mit einem Hinweis auf die Voraussetzung zurück
- **AND** wird die Discourse-Kategoriegruppenmoderation bei bereits aktivem Plugin-Schalter später deaktiviert, bleiben die beschränkten Cloud-Aktionen nur für globale Admins mit den nötigen Zielrechten verfügbar; es gibt keinen Rückfall auf die bisherigen Rechte

### Requirement: Cloud-Aktionen nutzen die aktuelle Kategorie des tatsächlichen Ziels

Bei aktivem Schalter MUST der Server für Vorlagenerstellung, Drag-&-Drop-
Transfer, Überführung und Rückübernahme die aktuelle Kategorie aus einem
veröffentlichten Thema ableiten. Er MUST einen globalen Admin oder ein Mitglied
einer eingetragenen Moderationsgruppe dieser Kategorie verlangen. Für beide
Rollen gelten die nativen Sicht- und für den Vorgang nötigen Schreibrechte.

#### Scenario: Moderator darf am sichtbaren Ziel arbeiten

- **WHEN** ein Kategorie-Gruppenmoderator in einem bestehenden sichtbaren Thema antworten oder den betroffenen Beitrag bearbeiten darf
- **THEN** stehen die dafür vorgesehenen Composer- bzw. Beitragsaktionen auch ohne Autorenschaft oder globale Staff-Rolle zur Verfügung
- **AND** bestehende Prüfungen zu Upload-Besitz im Composer, Anhang, Freigabe, Version und Dateiformat bleiben bestehen

#### Scenario: Globaler Admin ohne passende Gruppenmitgliedschaft

- **WHEN** ein globaler Admin ohne passende Gruppenmitgliedschaft eine der vier Cloud-Aktionen für ein veröffentlichtes Ziel mit Kategorie aufruft
- **THEN** ist die Aktion bei gültigen Sicht-, Schreib- und sonstigen Vorgangsrechten erlaubt

#### Scenario: Autor oder globaler Moderator ohne passende Gruppenmitgliedschaft

- **WHEN** ein Beitragsautor oder globaler Moderator kein globaler Admin ist und keiner für die tatsächliche Kategorie eingetragenen Moderationsgruppe angehört
- **THEN** erhält er keine beschränkte Aktion, auch nicht durch einen direkten API-Aufruf
- **AND** die Ablehnung löst keinen Cloud-Transfer aus und ändert keinen Beitrag

#### Scenario: Fremde oder unzureichende Kategorie

- **WHEN** eine Anfrage eine passende Kategorie behauptet, ihr Ziel aber in einer anderen Kategorie liegt, oder der Nutzer das tatsächliche Ziel nicht sehen oder dort nicht schreiben darf
- **THEN** lehnt das Plugin die Aktion ab, ohne geschützte Beitrags- oder Freigabedaten offenzulegen

#### Scenario: Kein veröffentlichtes Ziel mit Kategorie

- **WHEN** ein neues Thema noch unveröffentlicht ist, ein Zielkontext fehlt oder das Ziel eine private Nachricht ist
- **THEN** sind Cloud-Aktionen auch für globale Admins nicht verfügbar, selbst wenn im neuen Entwurf bereits eine passende Kategorie ausgewählt wurde
- **AND** der normale Discourse-Upload einschließlich Drag & Drop bleibt nach den Discourse-Regeln möglich

### Requirement: Aktuelle Rechte gelten auch für Wiederholungen

Bei aktivem Schalter MUST der Server die Berechtigung bei jedem Versuch und
vor dem Ersetzen der Referenz im Beitrag prüfen. Eine Wiederholung MUST an das
ursprüngliche Ziel gebunden bleiben und darf die Prüfung nicht umgehen.

#### Scenario: Rechteänderung seit Öffnen des Dialogs oder vor einem Retry

- **WHEN** sich die Kategorie, die Moderationszuordnung, die Admin-Rolle oder die nativen Rechte so ändern, dass der Nutzer die Aktion am Ziel nicht mehr ausführen darf
- **THEN** startet oder wiederholt das Plugin für diesen Nutzer keinen Cloud-Transfer am Ziel
- **AND** nach erkanntem Rechteverlust ändert das Plugin den Beitrag nicht; bereits erzeugte Dateien und Links werden nicht automatisch widerrufen oder gelöscht

#### Scenario: Wiederholung mit ausgetauschtem Ziel

- **WHEN** derselbe Nutzer einen bereits an ein Ziel gebundenen Vorgang mit einem anderen Beitrags- oder Themenkontext wiederholt
- **THEN** erhält er über diesen Aufruf weder ein altes Ergebnis für das neue Ziel noch einen zweiten Transfer

### Requirement: Oberfläche bietet nur die passenden Cloud-Aktionen an

Bei aktivem Schalter SHALL die Oberfläche Cloud-Aktionen nur im berechtigten
Kontext anbieten. Die serverseitige Entscheidung bleibt maßgeblich.

#### Scenario: Fehlende Berechtigung oder fehlendes Thema im Composer

- **WHEN** ein Nutzer im aktuellen Composer-Kontext keine Cloud-Berechtigung hat
- **THEN** sind Vorlagen- und Nextcloud-Zielwahl nicht ausführbar; der normale Forum-Anhang bleibt verfügbar

#### Scenario: Berechtigung ändert sich während der Bedienung

- **WHEN** eine bereits angebotene Aktion serverseitig abgelehnt wird
- **THEN** wird der Grund verständlich angezeigt und das Plugin ersetzt keinen Entwurfstext oder vorhandenen Anhang durch ein vermeintliches Cloud-Ergebnis
