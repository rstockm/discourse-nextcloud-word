# Spec Delta

## Purpose

Die Auswahl veröffentlichter Anhänge zeigt das richtige Dateiformat;
Topic-Sichtbarkeitsflags bleiben korrekt, ohne pro Beitrag dieselbe
Inventurarbeit erneut auszuführen.

## ADDED Requirements

### Requirement: Dateisuffix folgt der aktuellen Anhangsauswahl
Der Promotionsdialog SHALL das nicht editierbare Suffix aus der aktuell
ausgewählten Anhangsreferenz ableiten. Beim Wechsel der Auswahl MUST ein
manuell bearbeiteter Namensstamm erhalten bleiben; die Serverprüfung des
tatsächlichen Uploadformats bleibt maßgeblich.

#### Scenario: Von DOCX auf XLSX und zurück wechseln
- **WHEN** der Nutzer in derselben Auswahl zwischen Anhängen verschiedener unterstützter Formate wechselt
- **THEN** stimmt das Suffix vor dem Absenden mit dem aktuell ausgewählten Upload überein
- **AND** übermittelt die Bestätigung genau dessen Referenz, nicht die ursprünglich erste Auswahl

#### Scenario: Benutzer hat den Namen angepasst
- **WHEN** der Nutzer einen eigenen Namensstamm eingibt und danach die Anhangsauswahl ändert
- **THEN** bleibt der eingegebene Stamm erhalten und nur die Formatzuordnung folgt der aktuellen Auswahl
- **AND** entsteht nach serverseitiger Normalisierung genau eine passende Dateiendung

### Requirement: Topic-Sichtbarkeitsflags ohne beitragslineare Inventurabfragen
Die Office-Sichtbarkeitsflags einer geladenen Topic-Postmenge MUST mit einer
von der Postanzahl unabhängigen Zahl zusätzlicher Office-Datenbankabfragen
ermittelt werden. Berechtigung und aktuelle Rohtextreferenzen SHALL
dabei unverändert korrekt abgebildet werden.

#### Scenario: Ein gegenüber mehreren Posts für Staff
- **WHEN** Staff eine Topic-Antwort mit einem und anschließend mehreren Posts mit gemischten Office-Zuständen erhält
- **THEN** wächst die Zahl zusätzlicher Office-Abfragen für die Flags nicht mit jedem Post
- **AND** bleiben normale Anhänge, nicht referenzierte Uploads und Nextcloud-Referenzen unterscheidbar

#### Scenario: Anonym, fremder Nutzer und deaktiviertes Plugin
- **WHEN** ein nicht berechtigter Nutzer oder ein Nutzer bei deaktiviertem Plugin die Posts lädt
- **THEN** werden keine unzulässigen Aktionen oder Vorgangsdetails offengelegt
- **AND** erzeugt eine vorgeladene Sichtbarkeit keine abweichende serverseitige Ausführungsberechtigung

#### Scenario: Einzelpost und neu geladener Ausschnitt
- **WHEN** ein einzelner Post ohne Topic-Kontext oder ein anderer Postausschnitt geladen wird
- **THEN** bleiben die Flags korrekt und enthalten keine Zustände eines vorherigen Requests oder Ausschnitts
