# Spec Delta

## Purpose

Nextcloud-Office-Fassungen können als Discourse-Anhang übernommen werden,
ohne Dateien oder Freigaben in Nextcloud zu verändern.

## ADDED Requirements

### Requirement: Anhangsübernahme nur mit Beitrags- und Share-Zugriff
Berechtigte Beitragsautoren und Staff mit Sicht- und Bearbeitungsrecht
SHALL eine im Beitrag vorhandene Nextcloud-Office-Referenz als Anhang
übernehmen können. Die Übernahme MUST auf die normalen Leserechte des
Share-Links beschränkt bleiben.

#### Scenario: Berechtigter Autor übernimmt einen lesbaren Share
- **WHEN** ein berechtigter Nutzer die Übernahme einer vorhandenen und öffentlich lesbaren Office-Referenz bestätigt
- **THEN** wird eine Kopie als Anhang gespeichert; die Nextcloud-Datei und ihre Shares bleiben unverändert

#### Scenario: Vorlage ohne Discourse-Upload
- **WHEN** die Office-Datei ursprünglich aus einer Vorlage stammt
- **THEN** kann sie nach denselben Regeln als neuer Discourse-Anhang übernommen werden

#### Scenario: Fremder Nutzer oder fehlende Referenz
- **WHEN** ein unberechtigter Nutzer anfragt oder die ausgewählte Referenz nicht im Beitrag steht
- **THEN** erfolgen kein Download, Upload und keine Beitragsänderung

#### Scenario: Share erfordert Passwort oder erlaubt keinen Download
- **WHEN** die öffentliche Freigabe keinen Download ohne zusätzliche Berechtigung erlaubt
- **THEN** bleibt der Beitrag unverändert und der Nutzer erhält eine verständliche Meldung
- **AND** es erfolgt kein privilegierter Ersatzdownload

### Requirement: Übernahme als zugängliche Beitragsaktion
Die Beitragsaktionen SHALL als Icons mit Tooltip und zugänglichem Namen
erscheinen. Die Übernahme MUST eine vorhandene Nextcloud-Referenz voraussetzen.

#### Scenario: Menü ohne Nextcloud-Referenz
- **WHEN** ein Beitrag nur einen normalen Office-Anhang enthält
- **THEN** erscheint nur „gemeinsam online bearbeiten“

#### Scenario: Menü mit Nextcloud-Referenz
- **WHEN** der Beitrag die geeignete Nextcloud-Referenz enthält
- **THEN** ist „Als Discourse-Anhang übernehmen“ per Tastatur und Screenreader unterscheidbar
- **AND** der Dialog erklärt, dass Datei und Freigaben in Nextcloud bestehen bleiben

### Requirement: Übernahme ohne Änderungen in Nextcloud
Die Übernahme MUST die geladene Fassung begrenzt herunterladen, als Office-Paket
prüfen und die ausgewählte Referenz durch einen nativen Anhang ersetzen.
Das Plugin MUST dabei jede Änderung in Nextcloud unterlassen.

#### Scenario: Erfolgreiche Rückübernahme
- **WHEN** Download, Prüfung und Upload gelingen und der Beitrag unverändert ist
- **THEN** ersetzt die native Anhangsreferenz die gewählte Referenz als eigener Absatz
- **AND** anderer Text, andere Vorkommen, andere Beiträge, Nextcloud-Datei und Freigaben bleiben unverändert

#### Scenario: Download, Prüfung oder Upload schlägt fehl
- **WHEN** der Download, die Inhaltsprüfung oder das Speichern des Uploads fehlschlägt
- **THEN** bleibt der Beitrag unverändert; Nextcloud wird nicht geändert

### Requirement: Übernahmeversuche erzeugen keine Duplikate
Der Vorgang MUST einen vorhandenen Upload für dieselbe Übernahme wiederverwenden,
falls die Beitragsänderung noch nicht gespeichert wurde. Eine bereits
ersetzte Referenz SHALL nicht erneut übernommen werden.

#### Scenario: Wiederholung nach erzeugtem Upload
- **WHEN** der Upload existiert, aber die Beitragsänderung nicht gespeichert wurde und die Referenz weiterhin passt
- **THEN** verwendet der Retry den vorhandenen Upload

#### Scenario: Beitrag zwischenzeitlich geändert
- **WHEN** der Beitrag während Download oder Upload geändert wurde
- **THEN** wird die Änderung nicht überschrieben; die Nextcloud-Kopie bleibt erhalten

#### Scenario: Verlorene Erfolgsantwort
- **WHEN** der Beitrag bereits den Anhang statt der gewählten Referenz enthält
- **THEN** führt der alte Auftrag keine zweite Beitragsänderung aus

### Requirement: Übernommener Anhang bleibt überführbar
Nach der Übernahme SHALL der normale Anhang erneut überführt werden können.
Die frühere Nextcloud-Freigabe bleibt unabhängig davon bestehen.

#### Scenario: Erneutes Aktivieren
- **WHEN** der Nutzer den übernommenen Anhang erneut nach Nextcloud überführt
- **THEN** entsteht eine neue Kopie mit neuer Referenz
- **AND** die vorhandene Nextcloud-Datei und ihre Freigaben bleiben unverändert
