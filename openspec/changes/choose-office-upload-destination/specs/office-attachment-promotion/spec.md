# Spec Delta

## Purpose

Berechtigte Autoren und Staff überführen einzelne vorhandene Office-Anhänge
in kollaborative Nextcloud-Kopien und ersetzen gezielt ihre Beitragsreferenz,
ohne konkurrierende Änderungen oder verbleibende Quelldateien zu verlieren.

## ADDED Requirements

### Requirement: Beitragsaktion nur für berechtigte Autoren und Staff
Das Plugin SHALL für geeignete Office-Anhänge eine native Aktion anbieten.
Ausführung und Ergebniszugriff MUST serverseitig auf den Beitragsautor oder
Administratoren/Moderatoren mit jeweils gültigen Sicht- und
Bearbeitungsrechten begrenzt werden.

#### Scenario: Autor oder Staff mit gültigen Rechten
- **WHEN** ein berechtigter Beitragsautor, Administrator oder Moderator die Aktion öffnet
- **THEN** kann er einen vorhandenen unterstützten Office-Anhang auswählen und die Nextcloud-Übernahme bestätigen
- **AND** erzeugt das bloße Öffnen der Aktion noch keine entfernte Mutation

#### Scenario: Andere Bearbeitungsberechtigte und gesperrte Bearbeitung
- **WHEN** ein anderer Nutzer nur Wiki-/Gruppenbearbeitungsrechte besitzt oder der auslösende Nutzer den Beitrag nicht mehr sehen oder bearbeiten darf
- **THEN** werden Ausführung und neue Ergebnisoffenlegung abgewiesen
- **AND** erfolgen keine Nextcloud-Mutation und keine Beitragsänderung

### Requirement: Quelle und Zielreferenz eindeutig prüfen
Das Plugin MUST prüfen, dass die gewählte Datei zur konkreten Referenz im
berechtigten Beitrag gehört und ein erlaubtes Office-Paket ist. Frei wählbare
Download-Ziele oder allein bekannte Upload-IDs SHALL keinen Zugriff gewähren.

#### Scenario: Fremde Upload-ID oder manipulierte Quelle
- **WHEN** eine fremde Upload-ID, ein unzugänglicher Anhang oder eine beliebige Download-URL eingereicht wird
- **THEN** wird die Anfrage vor einem entfernten Schreibzugriff abgelehnt und der Beitrag bleibt unverändert

#### Scenario: Mehrfachverwendete und gleichnamige Anhänge
- **WHEN** mehrere Anhänge gleich heißen oder dieselbe Datei mehrfach verlinkt ist
- **THEN** muss die Zielreferenz eindeutig ausgewählt werden
- **AND** bleiben andere Vorkommen im selben Beitrag und alle anderen Beiträge unverändert

### Requirement: Öffentlichkeit und optionalen Passwortschutz bestätigen
Vor der Überführung SHALL der Dialog die öffentliche Bearbeitbarkeit und die
fehlende Übernahme von Discourse-Rechten klar benennen. Der Nutzer MUST
Nextcloud ausdrücklich bestätigen; optionale Share-Passwörter bleiben ohne
ungeschützten Fehler-Fallback erhalten.

#### Scenario: Privater Beitrag oder geschützter Share
- **WHEN** ein Anhang aus einem eingeschränkten Beitrag übernommen oder ein Share-Passwort gesetzt wird
- **THEN** ist der Rechtewechsel vor Bestätigung sichtbar
- **AND** entsteht bei fehlgeschlagenem Passwortschutz kein ungeschützter Erfolgslink

### Requirement: Kopie und Freigabe vor Referenzwechsel verifizieren
Vor dem Referenzwechsel MUST das Plugin die übertragenen Bytes und die
korrekte Einzeldatei-Freigabe nachweisen. Eine bloße HTTP-Erfolgsantwort
SHALL nicht als Inhaltsnachweis oder erfolgreicher Editor-Speichertest gelten.

#### Scenario: Verifizierter Transfer
- **WHEN** identischer Inhalt am exklusiven Nextcloud-Ziel und eine gültige Freigabe nachgewiesen sind
- **THEN** kann die betreffende Beitragsreferenz ersetzt werden
- **AND** gelten unverändert die Prüfungen für Format, Größe, Origin, Share-Typ, Rechte und Passwortmarker

#### Scenario: Fehlgeschlagene oder unklare Verifikation
- **WHEN** Dateiübertragung, Inhaltsvergleich oder Freigabeprüfung fehlschlagen oder unklar bleiben
- **THEN** bleiben Beitrag und ursprüngliche Referenz unverändert
- **AND** erhält der Nutzer einen sicheren Hinweis ohne interne Zugangsdaten

### Requirement: Beitrag konfliktgeschützt und nachvollziehbar ändern
Die Übernahme SHALL nur die ausgewählte echte Anhangsreferenz durch die
alleinstehende Office-URL ersetzen und eine reguläre nachvollziehbare
Beitragsänderung erzeugen. Zwischenzeitliche Änderungen oder Rechteentzug
MUST vor dem Speichern erneut erkannt werden.

#### Scenario: Erfolgreiche Beitragsänderung
- **WHEN** Beitrag, Referenz und Rechte seit der geprüften Ausgangsfassung unverändert sind
- **THEN** ersetzt eine reguläre Revision die ausgewählte Referenz durch eine Office-URL in einem eigenen Absatz
- **AND** bleiben angrenzender Text, andere Anhänge, Codebeispiele und ältere Revisionen unverändert

#### Scenario: Beitrag geändert, gelöscht oder Referenz entfernt
- **WHEN** während des Transfers der Beitrag geändert oder gelöscht, die Referenz entfernt oder die Berechtigung entzogen wurde
- **THEN** wird die Ersetzung ohne Überschreiben fremder Änderungen abgebrochen
- **AND** bleiben Quelle und ein bereits erzeugtes Nextcloud-Ergebnis erhalten, ohne automatische zweite Übertragung

### Requirement: Transfer und Referenzwechsel getrennt wiederaufnehmen
Wiederholungen und konkurrierende berechtigte Auslöser derselben Überführung
MUST ein verifiziertes Ergebnis wiederverwenden. Ein fertiger Remote-Transfer
SHALL auch dann wiederauffindbar bleiben, wenn die Beitragsrevision scheitert
oder ihre Antwort verloren geht.

#### Scenario: Doppelklick, paralleler Staff-Aufruf oder Antwortverlust
- **WHEN** dieselbe Quelle und Zielreferenz mehrfach bestätigt werden
- **THEN** entstehen höchstens eine zugeordnete Nextcloud-Datei und Freigabe sowie eine erfolgreiche Zielersetzung
- **AND** setzt ein Retry den fehlenden Schritt fort, statt durch neue Schlüssel den vorhandenen Vorgang zu umgehen

#### Scenario: Nextcloud-Datei nach erfolgreicher Übernahme bearbeitet
- **WHEN** die kollaborative Datei bereits bearbeitet wurde und eine identische erfolgreiche Übernahme erneut abgefragt wird
- **THEN** bleibt ihr aktueller Inhalt erhalten und die ursprüngliche Discourse-Datei wird nicht erneut darüberkopiert

### Requirement: Keine aktive Upload-Löschung oder Rücksynchronisation
Das Plugin MUST weder Discourse- noch Nextcloud-Quelldateien automatisch
löschen oder Löschaufträge erzeugen. Discourse-eigene Aufbewahrung und
Bereinigung SHALL unverändert bleiben; es gibt keine dauerhafte Synchronisation.

#### Scenario: Referenz erfolgreich ersetzt und Quelle anderswo genutzt
- **WHEN** die Übernahme abgeschlossen ist und der Upload noch in anderen Beiträgen oder Kontexten verwendet wird
- **THEN** entfernt das Plugin die Quelldatei nicht und ändert diese weiteren Referenzen nicht
- **AND** entsteht weder ein Löschjob noch eine Änderung der globalen Bereinigungseinstellungen
