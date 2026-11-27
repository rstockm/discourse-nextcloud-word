# Proposal

## Why

Die gemeinsame Nextcloud-Bearbeitung ist derzeit eine Einbahnstraße: Nach der
Überführung lässt sich der Beitrag nur noch über den öffentlichen
Nextcloud-Link bearbeiten. Nutzer brauchen einen Weg zurück – die letzte
Fassung wieder als normalen Discourse-Anhang in den Beitrag holen und die
Nextcloud-Kopie erst danach entfernen. So wird die Bearbeitung zu einem
beliebig oft wiederholbaren An-/Abschalten statt einer dauerhaften Auslagerung.
Zusätzlich soll die Beitragsaktion im „…“-Menü wie die übrigen Aktionen nur
noch als Icon mit Tooltip erscheinen.

## What Changes

- Neue berechtigte Beitragsaktion **„Bearbeitung beenden“** (nur Icon mit
  Tooltip): lädt die aktuelle Fassung aus Nextcloud, prüft Paket und Größe,
  erzeugt einen neuen Discourse-Upload und ersetzt die Nextcloud-URL im
  Beitrag durch die native Anhangsreferenz – in einem eigenen Absatz und nur
  an der ausgewählten Fundstelle.
- Erst **nach** erfolgreicher Übernahme in den Beitrag werden die zugehörigen
  Nextcloud-Shares und die Nextcloud-Datei gelöscht und die Löschung geprüft.
  Schlägt Download, Upload, Revision oder Löschung fehl, bleibt der Beitrag
  unverändert bzw. die Nextcloud-Datei erhalten; kein Datenverlust durch
  Teilfehler.
- Dauerhafte, idempotente Zustände für die Rückübernahme (Upload erzeugt,
  Beitrag geändert, entfernt), damit Wiederholungen keine zweite Datei
  erzeugen und nach Abstürzen gezielt fortsetzen.
- Nach Abschluss ist der Anhang wieder ein normaler Discourse-Anhang und kann
  erneut über „gemeinsam online bearbeiten“ in eine **neue**
  Nextcloud-Kopie überführt werden (An-/Abschalten).
- UI: Die bestehende Aktion „gemeinsam online bearbeiten“ zeigt nur noch das
  Icon (`user-pen`) mit Tooltip/Aria-Label; Beschriftung erscheint nicht mehr
  im Menü. Die neue Aktion nutzt ein passendes Icon mit Tooltip.
- **Bewusste Vertragsänderung:** Die bisherige Change-Anforderung „keine aktive
  Löschung“ gilt weiter für Discourse-Uploads und für alle anderen Flows.
  Ausschließlich die beim Beenden gebundene Nextcloud-Datei samt ihrer Shares
  wird nach erfolgreicher Rückübernahme gelöscht. Der ursprüngliche
  Discourse-Upload bleibt unangetastet.
- Auch direkt aus Vorlagen erzeugte Nextcloud-Dokumente ohne Discourse-Upload
  sind rückholbar: Die aktuelle Fassung wird heruntergeladen und als neuer
  Discourse-Anhang in den Beitrag gelegt, danach wird die Nextcloud-Kopie
  gelöscht.
- Nicht-Ziele: automatische Synchronisation, Hintergrundjobs, Konflikt-Rebase,
  Aufräumen fremder Nextcloud-Dateien.

## Capabilities

### New Capabilities

- `office-collaboration-toggle`: Rückübernahme der letzten Nextcloud-Fassung
  in den Beitrag, geprüfte Löschung der Nextcloud-Kopie, idempotenter
  Wiederanlauf und erneute Aktivierbarkeit.

### Modified Capabilities

Keine veröffentlichten Haupt-Specs vorhanden. Der aktive Change
`choose-office-upload-destination` beschreibt die Überführung und das
bisherige No-Delete-Verhalten; die neue Capability ergänzt den Gegenweg.
Vor einer späteren Spec-Konsolidierung ist die dortige No-Delete-Anforderung
gezielt um diese ausdrücklich beauftragte Ausnahme zu ergänzen.

## Impact

- Backend: neue Route(n) für aktive Kollaborationen und das Beenden,
  WebDAV-Download mit Größen-/Paketprüfung, `UploadCreator`, `PostRevisor`,
  Share-/Datei-Löschung über die bestehenden Nextcloud-Adapter, kleine
  Zuordnung probeitrags-URL (Vorlagen und überführte Anhänge), die beim
  Speichern eines Beitrags abgeglichen wird.
- Frontend: zweite Aktion im „…“-Menü, Icon-only mit Tooltip, Bestätigungsdialog,
  Aktualisierung des Beitrags, en/de-Texte.
- Risiken: Datenverlust bei Löschung vor erfolgreicher Übernahme (durch strikte
  Reihenfolge und Zustände begrenzt), konkurrierende Bearbeitung des Beitrags
  (409 ohne Löschung), verwaiste Shares bei Teilfehlern (Retry statt stiller
  Annahme), irrtümliche Löschung fremder Dateien (nur gebundener Zielpfad aus
  dem Journal).
- Keine neue Dependency, kein Hintergrundjob, keine Discourse-ACL-Abbildung.
