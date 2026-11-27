# Spec Delta

## ADDED Requirements

### Requirement: Kartenbeschriftung über Plugin-Texte
Die Onebox-Karte eines passenden Nextcloud-Share-Links mit erkennbarer
Office-Dateiendung SHALL ihren
Quelltext und ihre Beschreibung aus den Plugin-Texten
`nextcloud_office.onebox.source` und `nextcloud_office.onebox.claim` beziehen,
sofern diese nicht leer sind. Ohne Überschreibung MUST die von Nextcloud
gelieferte Darstellung sichtbar bleiben. Die Texte MUST über
„Anpassen → Text“ änderbar sein.

#### Scenario: Keine Überschreibung
- **WHEN** beide Plugin-Texte leer sind
- **THEN** zeigt die Karte weiterhin den von Nextcloud gelieferten Quelltext und die Beschreibung

#### Scenario: Überschriebene Texte
- **WHEN** beide Plugin-Texte gesetzt sind
- **THEN** zeigt die Karte genau diese Texte
- **AND** bleibt die Karte ein Link auf dieselbe Share-URL

#### Scenario: Nur ein Text gesetzt
- **WHEN** nur einer der beiden Texte gesetzt ist
- **THEN** ersetzt er ausschließlich seine Stelle
- **AND** bleibt der andere von Nextcloud gelieferte Text sichtbar

#### Scenario: Leeren als Ausschalten
- **WHEN** ein zuvor gesetzter Text wieder geleert wird
- **THEN** erscheint nach dem nächsten Laden wieder der Nextcloud-Text

### Requirement: Dateiname ohne technischen UUID-Präfix
Die Karte einer erkennbaren Office-Datei SHALL den Dateinamen ohne den vom Plugin erzeugten UUID-Präfix
anzeigen. Entfernt wird nur ein vollständiger Präfix `8-4-4-4-12` mit
Bindestrich und nur, wenn ein nicht-leerer Anzeigename übrig bleibt. Linkziel,
`data-onebox-src` und der Beitragsrohtext MUST unverändert bleiben.

#### Scenario: Dateiname mit Präfix
- **WHEN** die Karte `fcddb501-52ec-482a-8ae4-6e6792edc575-Testing.xlsx` anzeigt
- **THEN** zeigt sie `Testing.xlsx`
- **AND** führt der Link weiterhin auf die unveränderte Share-URL

#### Scenario: Dateiname ohne Präfix
- **WHEN** der angezeigte Dateiname mit keinem UUID-Präfix beginnt
- **THEN** bleibt er unverändert

#### Scenario: Nur ein Präfix
- **WHEN** nach dem Präfix kein Anzeigename übrig bleibt
- **THEN** bleibt die Anzeige unverändert

### Requirement: Begrenzung auf eigene Share-Karten
Der Decorator SHALL nur Onebox-Karten verändern, deren Ziel-Origin
`nextcloud_office_base_url` entspricht und deren Pfad die plugin-eigene
Share-Form `/s/<token>` oder `/index.php/s/<token>` hat und deren sichtbarer
Dateiname auf DOCX, XLSX, PPTX, ODT, ODS oder ODP endet. Fehlt ein validierter
Origin oder ein erkennbarer Dateiname, MUST keine Karte verändert werden.
Die Endung beweist nicht den tatsächlichen Dateityp; auch ein Ordner mit
entsprechendem Namen kann dekoriert werden.

#### Scenario: Fremde Onebox im selben Beitrag
- **WHEN** ein Beitrag eine Onebox eines anderen Dienstes enthält
- **THEN** bleiben Quelltext, Beschreibung und Dateiname dieser Karte unverändert

#### Scenario: Ähnlicher Pfad auf fremdem Host
- **WHEN** eine Karte auf `https://fremd.example/s/<token>` zeigt
- **THEN** wird sie nicht verändert

#### Scenario: Keine konfigurierte Base-URL
- **WHEN** `nextcloud_office_base_url` leer ist
- **THEN** wird keine Karte verändert

### Requirement: Robuste, rein sichtbare Anzeige
Die Anzeigeänderung MUST ohne Datenänderung und ohne sichtbare Fehler
auskommen. Sie SHALL idempotent sein, auch für Gäste funktionieren und
fehlende Zielelemente überspringen. Fehler dürfen das Rendern des Beitrags
nicht verhindern.

#### Scenario: Wiederholtes Rendern
- **WHEN** derselbe Beitrag erneut gerendert wird
- **THEN** bleibt die Anzeige identisch
- **AND** entstehen keine doppelten Änderungen

#### Scenario: Nicht angemeldeter Leser
- **WHEN** ein Gast einen Beitrag mit einer eigenen Share-Karte liest
- **THEN** ist die Karte genauso beschriftet wie für angemeldete Nutzer

#### Scenario: Unerwartetes Markup
- **WHEN** ein erwartetes Element in der Karte fehlt
- **THEN** bleiben die übrigen Stellen unverändert
- **AND** erscheint keine Fehlermeldung
