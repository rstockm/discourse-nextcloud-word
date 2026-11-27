# Spec Delta

## Purpose

Nutzer wählen nach einem normalen Office-Upload bewusst zwischen einem
Discourse-Anhang und einer öffentlichen kollaborativen Nextcloud-Kopie,
ohne andere Dateien oder Entwürfe unbeabsichtigt zu verändern.

## ADDED Requirements

### Requirement: Nativer Upload vor bewusster Zielwahl
Das Plugin SHALL erlaubte Office-Dateien zunächst regulär in Discourse
hochladen, als normale Anhänge einfügen und den nativen Upload abschließen
lassen. Erst danach beginnt die unabhängige Zielwahl. Vor ausdrücklicher
Nextcloud-Bestätigung MUST jede entfernte Mutation unterbleiben.

#### Scenario: Drag und Drop oder Dateiauswahl
- **WHEN** DOCX, XLSX, PPTX, ODT, ODS oder ODP über Drag und Drop oder Dateiauswahl erfolgreich hochgeladen wurde
- **THEN** bietet ein Dialog „Im Forum behalten“ und „In Nextcloud gemeinsam bearbeiten“ an
- **AND** steht der normale Anhang bereits im Entwurf; der native Upload wartet nicht auf den Dialog oder Nextcloud
- **AND** wurden bis dahin weder Nextcloud-Datei noch Share angelegt

#### Scenario: Nicht unterstützte Datei oder ausgeschaltetes Plugin
- **WHEN** eine andere Datei hochgeladen wird oder das Plugin deaktiviert ist
- **THEN** gilt unverändert der normale Discourse-Upload ohne Office-Zielwahldialog

#### Scenario: Native Upload-Ablehnung
- **WHEN** Discourse den Upload wegen Berechtigung, Format oder Größe ablehnt
- **THEN** erfolgt weder Office-Zielwahl noch Nextcloud-Transfer als Umgehung

#### Scenario: Zielwahl oder Nextcloud-Antwort verzögert
- **WHEN** der Nutzer die Zielwahl offen lässt oder ein bestätigter Nextcloud-Aufruf lange dauert
- **THEN** bleibt der native Upload abgeschlossen und keine native Upload-Fortsetzung wartet auf diese Entscheidung
- **AND** kann ein verspätetes Ergebnis nur über einen separat geprüften Referenzwechsel angewendet werden

### Requirement: Forum und Abbruch bleiben ohne Nextcloud-Seiteneffekt
Bei Forum-Auswahl, Dialogschließen oder Abbruch SHALL der normale Anhang im
auslösenden Entwurf erhalten bleiben. Ein abgebrochener Dialog MUST alle
betroffenen Uploads freigeben, ohne blockierten Veröffentlichungszustand.

#### Scenario: Forum auswählen oder Dialog schließen
- **WHEN** der Nutzer vor einer Nextcloud-Bestätigung „Im Forum behalten“ wählt, Escape drückt oder den Dialog schließt
- **THEN** bleibt die native Anhangsreferenz erhalten und es gibt keinen Nextcloud-Aufruf
- **AND** kann der Nutzer normal weiterschreiben und veröffentlichen

#### Scenario: Abbruch nach bereits gestartetem Transfer
- **WHEN** der Nutzer nach bestätigtem Transferbeginn abbricht oder den Entwurf schließt
- **THEN** bleibt die ursprüngliche Referenz erhalten und wird kein neuer Entwurf verändert
- **AND** wird keine erfolgreiche Remote-Rücknahme behauptet; ein fertiges Ergebnis bleibt berechtigt wiederauffindbar

### Requirement: Upload-ID ohne Rechtebeleg gewährt keinen Transfer
Der Transfer eines nativen Uploads MUST eine gültige Nutzersitzung, CSRF-
Schutz, Upload-Sichtbarkeit und einen Beleg der eigenen Upload-Erstellung
verlangen. Zulässige deduplizierte eigene Uploads SHALL weiter verwendbar sein.

#### Scenario: Fremde ID oder fehlende Sitzungsberechtigung
- **WHEN** eine fremde Upload-ID ohne eigenen Upload-Nachweis, eine anonyme Anfrage oder ein Aufruf ohne CSRF-Nachweis eingereicht wird
- **THEN** wird die Übertragung ohne Nextcloud-Mutation abgelehnt

#### Scenario: Identische Datei erneut selbst hochgeladen
- **WHEN** Discourse für einen zulässigen eigenen Upload eine bereits vorhandene identische Datei wiederverwendet
- **THEN** erlaubt der belegte eigene Upload die Zielwahl, ohne aus dem ursprünglichen Upload-Eigentümer allein einen Fehler abzuleiten

### Requirement: Bestätigte Nextcloud-Kopie ersetzt nur die Zielreferenz
Nach erfolgreicher Inhalts- und Share-Verifikation SHALL ausschließlich die
betreffende Uploadreferenz im auslösenden Entwurf durch die unveränderte
Office-URL in einem eigenen Absatz ersetzt werden. Andere Anhänge und
angrenzender Text MUST unverändert bleiben.

#### Scenario: Erfolgreiche Übertragung in beiden Editoren
- **WHEN** der Nutzer Nextcloud bestätigt und die Kopie sowie die Freigabe nachgewiesen sind
- **THEN** steht im Markdown- wie im Rich-Text-Editor genau eine alleinstehende Office-URL statt der ausgewählten Anhangsreferenz
- **AND** bleiben die übrigen Anhänge und der benachbarte Text erhalten

#### Scenario: Übertragungsfehler oder unklarer Ausgang
- **WHEN** Paketprüfung, Transfer, Inhaltsvergleich oder Share-Verifikation fehlschlagen oder unbestätigt bleiben
- **THEN** bleibt die ursprüngliche Anhangsreferenz erhalten und ein verständlicher lokalisierter Hinweis erscheint
- **AND** erzeugt eine Wiederholung mit identischen Angaben keine weitere Datei oder Freigabe

### Requirement: Entscheidung und Ergebnis bleiben an Datei und Entwurf gebunden
Das Plugin MUST Uploadidentität und auslösenden Entwurf auseinanderhalten,
auch bei gleichen Dateinamen und mehreren Uploads. Verspätete Ergebnisse
SHALL weder andere Entwürfe verändern noch gelöschte Referenzen wiederherstellen.

#### Scenario: Mehrere gleichnamige Office-Dateien
- **WHEN** mehrere Office-Dateien gleichen Namens und andere Anhänge gemeinsam hochgeladen werden
- **THEN** wird jede Office-Datei genau einer eigenen Entscheidung und Referenz zugeordnet
- **AND** bleiben Forum-/Abbruchentscheidungen unabhängig von erfolgreichen Nextcloud-Transfers anderer Dateien

#### Scenario: Entwurfswechsel oder entfernte Referenz
- **WHEN** vor Rückkehr der Zielwahl oder Transferantwort der Entwurf gewechselt oder die Zielreferenz entfernt wurde
- **THEN** verändert das Ergebnis weder den neuen Entwurf noch dessen Inhalt
- **AND** wird ein fertiges Ergebnis für den berechtigten auslösenden Nutzer kontrolliert auffindbar, ohne automatische Neuanlage

### Requirement: Öffentlichkeit bestätigen und Passwortschutz erhalten
Vor dem Transfer SHALL der Dialog erklären, dass Nextcloud-Bearbeitungslinks
keine Discourse-Themen-/Gruppenrechte übernehmen. Nextcloud MUST ausdrücklich
bestätigt werden; ein optional angegebenes Share-Passwort darf bei Fehlern
nicht durch einen ungeschützten Share ersetzt werden.

#### Scenario: Anhang aus privatem Kontext
- **WHEN** eine Office-Datei aus privatem Thema, eingeschränkter Kategorie oder persönlicher Nachricht übertragen werden soll
- **THEN** bleibt der Öffentlichkeitshinweis sichtbar und die Quelle wird nicht allein wegen des Uploads freigegeben
- **AND** bezeichnet die Oberfläche den Nextcloud-Link nicht als Discourse-rechtegeschützt

#### Scenario: Optionales Passwort
- **WHEN** bei Nextcloud-Auswahl ein Passwort angegeben wurde
- **THEN** entsteht nur ein nachgewiesen geschützter Share mit dem bestehenden kanonischen Passwort-Einstieg
- **AND** wird das Passwort weder persistiert noch in Links oder Logs ausgegeben

### Requirement: Keine aktive Quelldateilöschung oder Synchronisation
Das Plugin MUST Discourse-Quelldateien weder löschen noch Löschjobs oder
Löschmarkierungen für sie erzeugen. Discourse-eigene Bereinigungsregeln SHALL
unverändert bleiben; verbleibende Quellen werden nicht synchronisiert.

#### Scenario: URL ersetzt den Anhang
- **WHEN** der Nextcloud-Link im Entwurf gespeichert oder später veröffentlicht wird
- **THEN** entfernt das Plugin keine Quelldatei und verhindert keine normale Discourse-Bereinigung
- **AND** werden spätere Nextcloud-Änderungen nicht in die Discourse-Kopie zurückgeschrieben

### Requirement: Native zugängliche Zielwahl
Der Dialog SHALL auf Deutsch und Englisch, per Tastatur und ab 320 CSS-Pixeln
bedienbar sein und Forum-/Nextcloud-Auswahl, Abbruch, Ladezustand sowie Fehler
eindeutig voneinander unterscheiden.

#### Scenario: Tastatur und schmale Ansicht
- **WHEN** die Zielwahl mit Tastatur oder auf einer schmalen Ansicht bedient wird
- **THEN** sind Fokus, Auswahl, Bestätigung und Abbruch erreichbar, ohne abgeschnittene oder überlappende zentrale Bedienelemente
