# Spec Delta

## Purpose

Ergebnis- und Historienzugänge bleiben während einer Composer-Sitzung
verlässlich nutzbar, ohne Abhängigkeit von zufälligen Modellwechseln.

## ADDED Requirements

### Requirement: Stabile Ergebniszugänge mit lokalisiertem Leerzustand
Bei aktivem Plugin und angemeldetem Nutzer SHALL das native Composer-Menü
die Zugänge zum letzten Office-Ergebnis und zur Office-Upload-Historie
stabil anbieten. Fehlen Daten, MUST ein lokalisierter Leerzustand ohne
Mutation, Fehlerdialog oder Phantom-Dokument erscheinen.

#### Scenario: Vor dem ersten Ergebnis
- **WHEN** der Nutzer einen der Ergebniszugänge bei leerem Sitzungsbestand öffnet
- **THEN** sieht er eine verständliche deutsche oder englische Leermeldung und kann den Dialog schließen
- **AND** werden weder Office-Erstellung noch Transfer oder Editoränderung ausgelöst

#### Scenario: Erstes Ergebnis bei unverändertem Composer
- **WHEN** die erste Vorlage oder der erste Office-Upload im bereits geöffneten Composer fertig wird
- **THEN** ist das Ergebnis sofort über den tatsächlichen Toolbar-Menüweg erreichbar
- **AND** sind weder Neuladen noch Themen-/Entwurfswechsel oder direkte Service-Aufrufe erforderlich

#### Scenario: Beide Editoren und späterer Entwurfswechsel
- **WHEN** der Nutzer Markdown oder Rich Text verwendet und nach einem Ergebnis den Entwurf wechselt
- **THEN** bleiben die Sitzungszugänge funktionsfähig
- **AND** verändert das Öffnen eines alten Ergebnisses keinen fremden Entwurf

#### Scenario: Plugin ausgeschaltet oder nicht angemeldet
- **WHEN** der Composer ohne aktiviertes Office-Plugin oder ohne angemeldeten Nutzer verwendet wird
- **THEN** werden keine Office-Ergebniszugänge registriert
