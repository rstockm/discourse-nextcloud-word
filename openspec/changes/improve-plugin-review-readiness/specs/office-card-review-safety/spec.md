# Spec Delta

## Purpose

Die Darstellung kennzeichnet erkennbare Office-Freigaben, ohne fremde Karten
oder vertrauliche Konfigurationswerte unnötig offenzulegen.

## ADDED Requirements

### Requirement: Office-Karten erkennen
Die Dekoration SHALL ausschließlich für Karten eines passenden Nextcloud-Share-Links mit erkennbarer Dateiendung DOCX, XLSX, PPTX, ODT, ODS oder ODP erfolgen. Die Endung MUST unabhängig von Groß- und Kleinschreibung erkannt werden.

#### Scenario: Unterstütztes Office-Dokument
- **WHEN** eine passende Share-Karte einen erkennbaren Dateinamen `Plan.DOCX` anzeigt
- **THEN** werden die konfigurierten Darstellungsänderungen angewendet

#### Scenario: Nicht unterstützter Dateityp
- **WHEN** eine passende Share-Karte einen Namen ohne unterstützte Office-Endung darstellt
- **THEN** bleiben Quelle, Beschreibung und Dateiname unverändert

#### Scenario: Ordner mit Office-Endung
- **WHEN** eine passende Share-Karte einen Ordnernamen mit unterstützter Office-Endung darstellt
- **THEN** kann die Karte wie eine Office-Datei dekoriert werden, da der Name allein den Typ nicht unterscheidet

#### Scenario: Fehlender oder verdeckter Dateiname
- **WHEN** der Dateiname nicht zuverlässig erkannt werden kann
- **THEN** bleibt die Karte unverändert

#### Scenario: Fremder Origin
- **WHEN** eine Office-Karte auf einen anderen Origin verweist
- **THEN** bleibt die Karte unverändert

### Requirement: Keine Zugangsdaten im Client-Origin
Der Client SHALL ausschließlich einen validierten HTTPS-Origin der Nextcloud-Konfiguration erhalten. Ungültige Konfigurationen MUST ohne Ausgabe von Zugangsdaten oder Pfaden behandelt werden.

#### Scenario: Konfiguration mit Zugangsdaten
- **WHEN** eine Base-URL versehentlich Benutzername und Passwort enthält
- **THEN** gelangen diese nicht in die Client-Konfiguration
- **AND** erfolgt keine Kartendekoration

#### Scenario: Gültiger Origin
- **WHEN** ein gültiger HTTPS-Origin konfiguriert ist
- **THEN** kann der Browser die passenden Share-Karten erkennen

### Requirement: Nutzdaten bleiben unverändert
Die Kartendekoration MUST ausschließlich die Browseranzeige ändern und Rohbeitrag, Linkziel, Onebox-Quellattribut sowie Nextcloud-Datei unverändert lassen.

#### Scenario: Darstellung einer Office-Karte
- **WHEN** eine passende Office-Karte dekoriert wird
- **THEN** bleiben ihre Linkziele und ihr Onebox-Quellattribut unverändert
- **AND** werden weder Beitrag noch Datei geändert
