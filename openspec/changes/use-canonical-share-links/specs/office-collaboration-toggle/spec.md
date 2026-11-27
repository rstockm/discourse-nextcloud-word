# Spec Delta

## ADDED Requirements

### Requirement: Rückholbindungen überstehen die Linkformänderung
Die Umstellung auf kanonische Share-Links MUST bestehende Rückholbindungen
erhalten: aktive Kollaborationen bleiben beendbar, bereits beendete werden nicht
reaktiviert. Das Plugin MUST weiterhin beide URL-Formen als Dokumentreferenz
erkennen. Die Migration MUST idempotent sein.

#### Scenario: Aktiver Direktlink wird migriert
- **WHEN** ein Beitrag mit aktiv gebundener Direktlink-Referenz migriert wird
- **THEN** verweist die Bindung auf die kanonische URL derselben Datei
- **AND** bleibt „Bearbeitung beenden“ verfügbar und führt zur selben Nextcloud-Kopie

#### Scenario: Bereits beendete Kollaboration wird migriert
- **WHEN** ein Beitrag migriert wird, dessen Kollaboration bereits beendet und rückübernommen wurde
- **THEN** bleibt die Bindung beendet
- **AND** erscheint keine Aktion zum Beenden
- **AND** erfolgen weder Download noch Löschung

#### Scenario: Manuell eingefügter Direktlink
- **WHEN** ein Nutzer einen Direktlink von Hand in einen Beitrag schreibt
- **THEN** wird er weiterhin als Dokumentreferenz erkannt und gebunden

#### Scenario: Wiederholte Migration
- **WHEN** die Migration ein zweites Mal läuft
- **THEN** entstehen keine doppelten Bindungen
- **AND** ändern sich weder Zustand noch Zielpfad bestehender Bindungen

#### Scenario: Migration ohne erreichbare Nextcloud
- **WHEN** die Nextcloud-Instanz während der Migration nicht erreichbar ist
- **THEN** werden Beitragstext und Bindung lokal migriert
- **AND** wird kein Zustand als erfolgreich gemeldet, der einen Abruf voraussetzt
