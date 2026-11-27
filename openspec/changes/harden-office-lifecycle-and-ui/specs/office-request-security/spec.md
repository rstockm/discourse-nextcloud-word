# Spec Delta

## Purpose

Rückholung und Inventur erhalten dieselben kontrollierten Authentifizierungs-
und Ressourcengrenzen wie die übrigen Office-Anfragen.

## ADDED Requirements

### Requirement: Rückholung verwendet gemeinsame Mutationsbudgets
Rückholanfragen MUST die bestehenden JSON-Body-, nutzer-/instanzbezogenen
Mutationsraten und Parallelitätsgrenzen einschließlich Staff beachten.
Inventuren SHALL das vorhandene separate Lesebudget verwenden.
Abgewiesene Anfragen dürfen keine Datei- oder Beitragsarbeit starten.

#### Scenario: Rückholung überschreitet ein Budget
- **WHEN** der Rückholrequest größer als 16 KiB ist oder die Mutationsrate bzw. Slotgrenze erreicht ist
- **THEN** wird kontrolliert mit 413 beziehungsweise 429 und gegebenenfalls Retry-After abgebrochen
- **AND** entstehen weder Remote-Zugriff noch Upload oder Beitragsrevision

#### Scenario: Inventur erreicht das Leselimit
- **WHEN** ein Nutzer oder die Instanz das Lesebudget für Anhangs- oder Rückholinventuren erschöpft
- **THEN** wird weitere Inventurarbeit mit 429 begrenzt
- **AND** bleibt das Mutationsbudget davon getrennt

#### Scenario: Arbeit endet durch Fehler oder Timeout
- **WHEN** eine begonnene Rückholanfrage fehlschlägt oder ihr Zeitbudget überschreitet
- **THEN** werden ihre eigenen belegten Slots freigegeben
- **AND** werden keine Slots anderer oder späterer Anfragen freigegeben

### Requirement: Autorisierung geht der Rückübernahme voraus
Vor Download und Beitragsrevision MUST die aktuelle Nutzerberechtigung
für den Beitrag geprüft werden. Die gewählte Referenz MUST im Beitrag
vorhanden sein. Inventur-GETs SHALL ausschließlich lesen.

#### Scenario: Fremdzugriff auf nicht synchronisierten Beitrag
- **WHEN** ein unberechtigter Nutzer eine Inventur oder Rückholung für einen Beitrag mit Office-URL aufruft
- **THEN** wird der Zugriff ohne Existenz- oder Tokenoffenlegung abgewiesen
- **AND** entstehen weder neue Zeilen noch Zustandswechsel, Netzwerkabrufe oder Dateien

#### Scenario: Zulässiger GET wiederholt sich
- **WHEN** ein berechtigter Nutzer dieselbe Inventur mehrfach abfragt
- **THEN** erhält er den aktuellen zulässigen Zustand ohne Datenänderung
- **AND** wird keine Übernahme allein durch den GET gestartet

#### Scenario: Rechte ändern sich während der Operation
- **WHEN** nach der Ausgangsprüfung Sicht- oder Bearbeitungsrechte entzogen werden
- **THEN** wird vor der Revision erneut geprüft
- **AND** führen die früheren Rechte nicht zu einer nachträglichen Mutation
