# Spec Delta

## Purpose

Die Composer-Integration erhält die bisherigen Office-Abläufe in Markdown und
Rich Text, ohne Entwürfe zu verwechseln oder fehlgeschlagene Übertragungen zu kaschieren.

## ADDED Requirements

### Requirement: Vorlagenablauf erhalten
Das Plugin SHALL Word-, Excel- und PowerPoint-Dokumente aus gültigen Vorlagen
erzeugen lassen, einen Dateinamen aus Topic-Titel/Datum vorschlagen und ein
optionales Share-Passwort entgegennehmen.

#### Scenario: Neue Datei in beiden Editoren
- **WHEN** ein angemeldeter Nutzer docx, xlsx oder pptx bestätigt
- **THEN** entsteht das gewählte leere Format in Nextcloud
- **AND** der bearbeitbare Link wird im auslösenden Entwurf eingefügt
- **AND** ein angegebenes Passwort schützt den Share, ein leeres Feld erzwingt keines

#### Scenario: Abbrechen oder Fehler
- **WHEN** der Nutzer den Dialog abbricht oder die Erstellung fehlschlägt
- **THEN** wird kein falscher Erfolgslink eingefügt
- **AND** Fehler und Ladezustand sind verständlich, ohne Passwort oder internen Response-Dump

### Requirement: Unbeschriftete Dokument-URLs für native Vorschauen
Neue Vorlagen- und Upload-Ergebnisse SHALL in beiden Editoren als alleinstehende
URL ohne Markdown-Linkbeschreibung eingefügt werden. Bestehende Beiträge,
gespeicherte Ergebnisse und Nextcloud-Shares MUST unverändert bleiben.
Die tatsächliche Vorschau SHALL weiterhin Discourse und den verfügbaren
Nextcloud-Metadaten überlassen bleiben, ohne eigene Vorschau-Implementierung.

#### Scenario: Dokument oder Upload erfolgreich
- **WHEN** ein neues Office-Ergebnis in den auslösenden Entwurf eingefügt wird
- **THEN** steht die unveränderte Ergebnis-URL in einer eigenen Zeile beziehungsweise einem eigenen Rich-Text-Absatz ohne Dateiname als Linktext
- **AND** bleiben angrenzender Entwurfstext, Passwort-Fallback und Schutz vor Doppelaktionen oder Entwurfswechsel erhalten

### Requirement: Direkte Office-Öffnung ohne Dateilisten-Zwischenschritt
Neu erzeugte ungeschützte Dokumentlinks SHALL die einzelne freigegebene Datei
direkt in Nextcloud Office/Collabora öffnen, ohne vorgeschaltete Nextcloud-Dateiliste.
Das Plugin MUST dauerhafte Links verwenden und darf keine kurzlebigen
Editor-Zugangstokens in Beiträgen persistieren. Bestehende Beiträge und Links
SHALL unverändert bleiben.

#### Scenario: Eigenständiger Office-Tab ohne Nachrichtenschleife
- **WHEN** der öffentliche Office-Einstieg als eigenständiger Tab geöffnet wird
- **THEN** darf die Nextcloud-Office-Weiterleitung an den Host nicht wiederholt Nachrichten an dasselbe Fenster senden
- **AND** bleiben eingebettete Host-/Editor-Kommunikation, Speichern und bestehende Zugriffsgrenzen erhalten

#### Scenario: Ungeschütztes Dokument anonym öffnen
- **WHEN** ein Gast einen neu erzeugten Office-Link ohne Passwort öffnet
- **THEN** startet der Editor für genau die freigegebene Datei ohne zusätzlichen Datei-Klick
- **AND** kann die Datei bearbeitet, gespeichert und über denselben Link erneut geöffnet werden

#### Scenario: Expliziter Passwort-Fallback
- **WHEN** ein Gast ohne bestätigte Nextcloud-Share-Sitzung einen geschützten neuen Link öffnet
- **THEN** wird der kanonische Nextcloud-Share-Link verwendet und Nextcloud fordert das Share-Passwort an
- **AND** ein falsches Passwort liefert weder Dokumentinhalt noch Zugriff auf andere Dateien
- **AND** ein zusätzlicher Datei-Klick nach korrekter Bestätigung ist als ausdrücklich akzeptierte Einschränkung erlaubt

#### Scenario: Native Passwortfortsetzung nicht nachweisbar
- **WHEN** die Zielversion keine sicher belegte native Fortsetzung von Passwortabfrage zu Editor erlaubt
- **THEN** bleibt die geschützte Datei auf dem ausdrücklich akzeptierten kanonischen Passwortweg
- **AND** werden weder Passwortschutz umgangen noch eine eigene öffentliche Öffnungsseite eingeführt

### Requirement: Lesbare einzeilige Dateinamenvorschläge
Dateinamenvorschläge SHALL aus dem verfügbaren Themen-/Antworttitel und dem
lokalen Datum entstehen. Leerraum, Leerzeilen und ausschließlich unsichtbare
Titel MUST zu einem lesbaren einzeiligen Vorschlag oder einem lokalisierten
Default führen. Vorschlag und endgültiger Servername SHALL genau eine passende
Endung haben; der Server bleibt die maßgebliche Validierungsgrenze.

#### Scenario: Mehrzeiliger oder leerer Titel
- **WHEN** der Titel Zeilenumbrüche, Tabs, Unicode-Leerraum oder nur unsichtbare Zeichen enthält
- **THEN** wird Leerraum zwischen Wörtern zu einem normalen Leerzeichen zusammengefasst oder bei fehlendem Titel der lokalisierte Default verwendet
- **AND** enthält der Vorschlag weder Zeilenumbrüche noch eine doppelte passende Endung vor oder nach dem Datum

#### Scenario: Leeres manuelles Pflichtfeld
- **WHEN** der Nutzer das Namensfeld vollständig leert oder nur Leerraum einträgt
- **THEN** zeigt der Dialog einen lokalisierten Validierungshinweis und startet keine Mutation

#### Scenario: Namensvorschlag bei Retry
- **WHEN** ein unbestätigter Vorgang später erneut geöffnet wird, auch nach einem Datumswechsel
- **THEN** bleiben eingegebener Name und Operation-Key erhalten statt durch einen neuen Vorschlag ersetzt zu werden

### Requirement: Nativen Upload übertragen
Das Plugin SHALL nach erfolgreichem nativem Discourse-Upload erlaubte Office-
Dateien einmalig zu Nextcloud übertragen und den Anhang bei Erfolg durch den
bearbeitbaren Link ersetzen. Standardformate sind docx/xlsx/pptx/odt/ods/odp;
die konfigurierbare Auswahl MUST auf serverseitig unterstützte Formate begrenzt bleiben.

#### Scenario: Erfolgreiche Übertragung
- **WHEN** ein konfiguriertes Office-Format erfolgreich übertragen wurde
- **THEN** erscheint genau ein Nextcloud-Link anstelle des betreffenden Anhangs
- **AND** dies funktioniert im Markdown- und Rich-Text-Editor
- **AND** andere Anhänge und selbst eingegebener Text bleiben unverändert

#### Scenario: Download oder Übertragung fehlgeschlagen
- **WHEN** Datei-Download, Validierung, Upload oder Share-Erstellung fehlschlägt
- **THEN** bleibt der native Discourse-Anhang erhalten
- **AND** wird kein leeres Vorlagendokument als Ersatz erstellt
- **AND** erhält der Nutzer einen lokalisierten Hinweis

### Requirement: Entwurf und Operation eindeutig binden
Die Integration MUST Ergebnisse dem auslösenden Entwurf und Upload zuordnen.
Mehrfachklicks, gleichnamige Dateien und verspätete Antworten SHALL keine
Doppel-Links oder Änderungen an einem anderen Entwurf auslösen.

#### Scenario: Entwurfswechsel während einer Anfrage
- **WHEN** vor der Antwort der Composer geschlossen oder ein anderer Entwurf geöffnet wird
- **THEN** wird dessen Inhalt nicht verändert
- **AND** kann eine bereits serverseitig fertige Operation kontrolliert wiedergefunden werden

#### Scenario: Zwei Dateien mit gleichem Namen
- **WHEN** zwei gleichnamige Office-Dateien parallel übertragen werden
- **THEN** wird jeder Link ausschließlich seinem ursprünglichen Anhang zugeordnet

### Requirement: Native lokalisierte und zugängliche Oberfläche
Die Oberfläche SHALL Discourse-native Dialog-/Formularkonventionen sowie
deutsche und englische Übersetzungen bieten. Zentrale Abläufe MUST per Tastatur
und ab 320 CSS-Pixeln ohne Funktionsverlust bedienbar sein.

#### Scenario: Übersichtlicher Erstellungsdialog mit fester Endung
- **WHEN** ein Nutzer Word, Excel oder PowerPoint ausgewählt hat
- **THEN** nennt der Dialogtitel den gewählten Dokumenttyp und zeigt die passende Endung als nicht editierbaren Zusatz zum Namensfeld
- **AND** sind Namens- und Passwortfeld über die Formularbreite bündig ausgerichtet
- **AND** stehen Abbrechen und Erstellen in einer gemeinsamen Aktionsleiste, ohne separaten Schließen-Bereich
- **AND** bleibt der Hinweis auf öffentliche Bearbeitungsrechte sichtbar; beim Senden wird genau eine passende Endung ergänzt und Retry behält Name und Operation-Key

#### Scenario: Dialog per Tastatur
- **WHEN** der Nutzer öffnet, bestätigt oder schließt den Dialog per Tastatur
- **THEN** sind Labels, sichtbarer Fokus, Lade-/Fehlerzustände und Fokusrückgabe vorhanden
- **AND** verdecken oder beschneiden sich zentrale Bedienelemente in den Pflicht-Viewports nicht
