# Spec Delta

## Purpose

Berechtigte Nutzer beenden die gemeinsame Nextcloud-Bearbeitung, indem die
letzte Fassung wieder als Discourse-Anhang im Beitrag landet und erst danach
die gebundene Nextcloud-Kopie entfernt wird; der Vorgang ist wiederholbar und
idempotent.

## ADDED Requirements

### Requirement: Beenden nur für berechtigte aktive Kollaborationen
Das Plugin SHALL das Beenden für Beiträge anbieten, die eine vom Plugin
erzeugte, noch vorhandene Nextcloud-Referenz enthalten – unabhängig davon, ob
sie aus einem überführten Anhang oder direkt aus einer Vorlage stammt. Die
Ausführung MUST serverseitig auf Beitragsautor oder Staff mit gültiger Sicht-
und Bearbeitungsberechtigung begrenzt bleiben.

#### Scenario: Berechtigter Autor beendet eine aktive Kollaboration
- **WHEN** ein Beitragsautor oder Staff-Mitglied mit Bearbeitungsrecht eine aktive, vom Plugin erzeugte Nextcloud-Referenz beendet
- **THEN** wird die Aktion ausgeführt und die zugehörige Nextcloud-Kopie nach erfolgreicher Rückübernahme entfernt

#### Scenario: Vorlage ohne Discourse-Upload
- **WHEN** ein berechtigter Nutzer ein direkt aus einer Vorlage erzeugtes Nextcloud-Dokument beendet
- **THEN** wird die aktuelle Fassung heruntergeladen und als neuer Discourse-Anhang in den Beitrag gelegt
- **AND** wird die Nextcloud-Kopie erst nach erfolgreicher Übernahme gelöscht

#### Scenario: Fremder Nutzer oder fehlende Referenz
- **WHEN** ein anderer Nutzer oder ein Beitrag ohne aktive, vom Plugin erzeugte Nextcloud-Referenz das Beenden anfragt
- **THEN** wird die Anfrage abgewiesen
- **AND** erfolgen weder Download, Upload, Beitragsänderung noch Löschung

### Requirement: Aktionen erscheinen als Icon mit Tooltip
Die Beitragsaktionen SHALL im „…“-Menü ohne sichtbaren Text als Icon erscheinen
und über Tooltip sowie zugänglichen Namen beschriftet sein; die Aktion zum
Beenden MUST nur bei aktiver Kollaboration angeboten werden.

#### Scenario: Menü ohne aktive Kollaboration
- **WHEN** ein Beitrag nur einen normalen Office-Anhang enthält
- **THEN** erscheint ausschließlich die Aktion „gemeinsam online bearbeiten“ als Icon mit Tooltip

#### Scenario: Menü mit aktiver Kollaboration
- **WHEN** der Beitrag eine aktive Nextcloud-Referenz enthält
- **THEN** erscheint zusätzlich die Aktion „Bearbeitung beenden“ als Icon mit Tooltip
- **AND** sind beide Aktionen über Tastatur und Screenreader unterscheidbar

### Requirement: Rückübernahme vor jeder Löschung
Das Plugin MUST die aktuelle Nextcloud-Fassung begrenzt herunterladen, als
erlaubtes Office-Paket prüfen, als neuen Discourse-Upload anlegen und die
betreffende Referenz im Beitrag durch die native Anhangsreferenz ersetzen,
bevor es die Nextcloud-Kopie löscht. Eine bloße Download-Antwort SHALL kein
Inhaltsnachweis sein.

#### Scenario: Erfolgreiche Rückübernahme
- **WHEN** Download, Paketprüfung und Upload gelingen und der Beitrag unverändert ist
- **THEN** steht an der ausgewählten Stelle die native Anhangsreferenz in einem eigenen Absatz
- **AND** bleiben anderer Text, andere Vorkommen und andere Beiträge unverändert

#### Scenario: Download, Prüfung oder Upload schlägt fehl
- **WHEN** die Nextcloud-Fassung nicht geladen, nicht als Office-Paket bestätigt oder nicht als Upload gespeichert werden kann
- **THEN** bleibt der Beitrag unverändert und die Nextcloud-Kopie erhalten
- **AND** wird kein Löschauftrag ausgeführt

### Requirement: Nur die gebundene Nextcloud-Kopie löschen
Nach erfolgreicher Beitragsänderung SHALL das Plugin ausschließlich die im
Vorgang gebundene Nextcloud-Datei und die zu dieser Datei gehörenden
Plugin-Shares löschen. Fremde Dateien, andere Beiträge und Discourse-Uploads
MUST unverändert bleiben.

#### Scenario: Gebundene Kopie entfernt
- **WHEN** die native Anhangsreferenz erfolgreich im Beitrag gespeichert ist
- **THEN** werden die zugehörigen Shares und die Datei am gebundenen Zielpfad gelöscht
- **AND** wird die Löschung nachgewiesen, bevor Erfolg gemeldet wird

#### Scenario: Löschung schlägt fehl oder ist unklar
- **WHEN** Share- oder Dateilöschung fehlschlägt oder unbestätigt bleibt
- **THEN** bleibt der Beitrag mit dem wiederhergestellten Anhang gültig
- **AND** wird kein erneuter Download oder eine neue Datei erzeugt; ein Retry setzt nur die Löschung fort

### Requirement: Wiederanlauf erzeugt keine Duplikate
Der Rückübernahme-Vorgang MUST seinen Fortschritt dauerhaft festhalten, sodass
Wiederholungen nach verlorener Antwort, Absturz oder Konflikt höchstens einen
wiederhergestellten Anhang, eine Beitragsänderung und eine Löschung bewirken.

#### Scenario: Wiederholung nach erzeugtem Upload
- **WHEN** ein Upload bereits angelegt, die Beitragsänderung aber nicht bestätigt ist
- **THEN** verwendet der Retry diesen Upload statt einen zweiten anzulegen

#### Scenario: Beitrag zwischenzeitlich geändert
- **WHEN** der Beitrag während Download oder Upload geändert wurde
- **THEN** wird die Beitragsänderung ohne Überschreiben abgebrochen
- **AND** bleiben Nextcloud-Kopie und erzeugter Upload für einen kontrollierten Retry erhalten

### Requirement: Bearbeitung erneut aktivierbar
Nach erfolgreichem Beenden SHALL der Beitrag wieder einen normalen
Office-Anhang enthalten, der erneut in eine neue Nextcloud-Kopie überführt
werden kann; die frühere Kollaboration MUST als beendet gelten.

#### Scenario: Erneutes Aktivieren
- **WHEN** der Nutzer nach dem Beenden die Aktion „gemeinsam online bearbeiten“ erneut bestätigt
- **THEN** entsteht eine neue Nextcloud-Kopie mit neuer Referenz
- **AND** wird die beendete Kollaboration nicht wiederverwendet oder doppelt gelöscht
