# Proposal

## Why

Office-Anhänge sollen nicht ungefragt in öffentliche Nextcloud-Freigaben
überführt werden. Nutzer brauchen die Wahl zwischen einem normalen
Discourse-Anhang und kollaborativer Bearbeitung sowie einen sicheren Weg,
bereits veröffentlichte Anhänge später nach Nextcloud zu übernehmen.

## What Changes

- **Geändertes Standardverhalten:** Office-Dateien werden zunächst regulär
  nach Discourse hochgeladen und als normaler Anhang im Entwurf eingefügt.
  Erst nach vollständigem nativem Abschluss bietet ein Dialog „Im Forum
  behalten“ oder „In Nextcloud gemeinsam bearbeiten“ an; ohne ausdrückliche
  Nextcloud-Bestätigung findet keine entfernte Mutation statt.
- Bei Nextcloud-Auswahl: vorhandenen Upload übertragen, Inhalt und Share
  verifizieren und ausschließlich seine Referenz im auslösenden Entwurf
  durch die alleinstehende Office-URL ersetzen. Abbruch/Fehler behalten den
  normalen Anhang; keine parallele automatische Transfer-Registrierung.
- Bereits veröffentlichte Office-Anhänge erhalten eine native Beitragsaktion
  mit Dateiauswahl und demselben Bestätigungsdialog. Berechtigt sind der
  Beitragsautor und Staff, zusätzlich zu geltenden Sicht-/Bearbeitungsrechten.
- Serverseitige Upload-/Beitragsbindung, Rechteprüfung, konfliktgeschützte
  Beitragsrevision sowie wiederholbare Transfer-/Ersetzungsschritte.
- **Keine aktive Löschung:** Uploads werden weder gelöscht noch zur Löschung
  vorgemerkt. Discourse-eigene Bereinigungsregeln bleiben unverändert; eine
  verbliebene Quelldatei wird nicht mit Nextcloud synchronisiert.
- Unterstützt bleiben DOCX/XLSX/PPTX/ODT/ODS/ODP, Markdown und Rich Text,
  optionale Share-Passwörter, öffentliche Bearbeitungslinks und der bestehende
  kanonische Passwort-Fallback. Der Vorlagen-Erstellungsablauf bleibt erhalten.

Nicht-Ziele: Speicherplatzbereinigung, ACL-Abbildung/SSO, Synchronisation,
Massenmigration vorhandener Beiträge, automatische Remote-Löschung,
Nextcloud-/Collabora-Änderungen oder garantierte Onebox-Vorschauen.

## Capabilities

### New Capabilities

- `office-upload-destination`: bewusste Speicherzielwahl nach nativem Upload,
  draft-/dateigebundene Einfügung, sichere Fehler-/Abbruchbehandlung.
- `office-attachment-promotion`: berechtigte Überführung eines veröffentlichten
  Anhangs mit verifizierter Kopie, gezielter Beitragsrevision und Wiederanlauf
  ohne Quelldateilöschung.

### Modified Capabilities

Keine bereits veröffentlichten Haupt-Specs vorhanden (`openspec/specs/` leer).
Der aktive Change `migrate-office-integration-to-plugin` enthält jedoch unter
`office-composer` einen konkurrierenden automatischen Upload-Vertrag. Dieser
Change ersetzt dessen Upload-Zielverhalten fachlich; vor gemeinsamer
Spec-Konsolidierung muss der Widerspruch gezielt aufgelöst werden. Historische
Nachweise und übrige Anforderungen des Migrations-Changes bleiben erhalten.

## Impact

- Frontend: bisherigen `addComposerUploadHandler` ablösen; native Abschlussereignisse,
  Office-Service, FormKit-/Glimmer-Dialog und native Beitragsaktion; en/de.
- Backend: neue Upload-ID-basierte Transfer-/Überführungsrouten, lokale
  Storage-Lesewege, Guardian, bestehende Paket-/Transportgrenzen und
  OperationRunner; kleine dauerhafte Zuordnung für Transfer und Ersetzung.
- Discourse-Referenzen und Revisionen werden regulär aktualisiert. Keine
  direkten SQL-Ersetzungen, frei wählbaren Download-URLs oder neuen Dependencies.
- Risiken: unbeabsichtigte Veröffentlichung privater Anhänge, Mehrfachverwendung
  eines Uploads, konkurrierende Beitragseingriffe, abgebrochene Transferantworten,
  mehrere gleichnamige Dateien und verwaiste Nextcloud-Ergebnisse. Explizite
  Bestätigung, Quellenbindung, Verifikation und zweistufiger Wiederanlauf
  begrenzen diese Risiken; keine verteilte atomare Transaktion behaupten.
- Planung und lokale Implementierung bestätigt am 2026-11-10; anschließend
  Variante B mit vollständig abgeschlossenem Upload und separater Zielwahl
  bestätigt. Kein wartender Upload-Markdown-Resolver und kein Core-Patch.
  Deployment und Weiterentwicklung wurden anschließend ausdrücklich freigegeben;
  der erste Deploymentversuch wurde wegen fehlgeschlagenem Cloudron-Backup
  (Platzmangel) vor jeder Runtime-Änderung angehalten. Live-Dokumenttests und
  Archivierung bleiben gesondert freizugeben.
