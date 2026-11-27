# Design

## Context

Motivation und Umfang: [proposal.md](proposal.md). Basis ist das vorhandene
Plugin auf Discourse 2026.10.0, Core-SHA
`05445c3bf999c5502ccbe1e13539a15e88d9c9a9`. Der bestehende Handler in
`assets/javascripts/discourse/api-initializers/nextcloud-office.js` nimmt
Office-Dateien vor dem nativen Upload heraus und überträgt Browser-Bytes.
`OperationRunner` bietet Paket-/Transportgrenzen und ein nutzergebundenes
Journal; abgeschlossene Ergebnisse und vorhandene Links dürfen nicht migriert
werden. Zu Fehlerfenstern und Journalgrenzen siehe
[ADR 0003 (proposed)](../../../docs/adr/0003-office-operation-journal.md).

Quellprüfung am 2026-11-10:

- Offizielles `frontend/discourse/app/lib/uppy/composer-upload.js` am Ziel-SHA
  und auf aktuellem `main` erneut abgerufen: synchroner Upload-Handler,
  abgewarteter Upload-Markdown-Resolver, native Platzhalterauflösung.
- Lokal am Ziel-SHA geprüft: Plugin-API für Upload-Resolver/Preprocessor,
  `Guardian#can_edit_post?`, `can_see_upload?`, `UploadCreator` mit
  `UserUpload` bei Deduplication, `UploadReference`, `PostRevisor` mit
  `expected_raw`, `FileStore::BaseStore#download!` und `CleanUpUploads`.
- Native Beitragsaktion über `post-menu-buttons`-Value-Transformer und eine
  Glimmer-Buttonkomponente; `addPostMenuButton` ist am Ziel-Core stillgelegt.
- Die Haupt-Specs sind noch leer. Der aktive
  [Migrations-Change](../migrate-office-integration-to-plugin/proposal.md)
  beschreibt teilweise automatische Transfers. Dieses neue Soll ersetzt
  gezielt dessen Upload-Zielverhalten, nicht dessen übrige Sicherheits- und
  Vorlagenanforderungen. Keine gleichzeitige ungeprüfte Umsetzung beider
  Uploadpfade; gemeinsame Spec-Konsolidierung braucht später eigene Freigabe.

Offizielle Referenzen: [Uploadpipeline](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/lib/uppy/composer-upload.js),
[PostRevisor](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/lib/post_revisor.rb),
[Uploadbereinigung](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/app/jobs/scheduled/clean_up_uploads.rb).

## Goals / Non-Goals

**Goals:** Nach nativem Upload genau eine Datei-/Entwurfsentscheidung treffen;
beim veröffentlichten Beitrag Transfer und Referenzwechsel getrennt absichern.
Alle Änderungen bleiben kompatibel zum Ziel-Core, ohne neue Dependency oder
Abschwächung von Sitzungs-, CSRF-, Upload- und Share-Prüfungen.

**Non-Goals:** Kein eigenes Dateisystem, keine globale Uploadbereinigung,
keine atomare Transaktion über Nextcloud und Discourse. Keine Garantie, dass
eine verbleibende Discourse-Kopie dauerhaft aufbewahrt wird. Keine Änderungen
an älteren Revisionen, anderen Beiträgen oder vorhandenen Nextcloud-Dokumenten.

## Decisions

### 1. Native Uploadpipeline mit nachgelagerter Entscheidung

Den bisherigen direkten Office-Upload-Handler nicht parallel weiterbetreiben.
Dateien durchlaufen den normalen Discourse-Upload einschließlich Storage,
Zulassungsprüfung und vollständiger nativer Platzhalterauflösung. Erst nach
dem nativen Abschluss startet eine davon unabhängige Zielwahl. Kein eigener
Upload-Markdown-Resolver wartet auf Dialog oder Transfer; vorhandene Resolver
anderer Erweiterungen bleiben unangetastet. Forum/Abbruch brauchen deshalb
überhaupt keine Rückschreibung. Browser-Direkttransfer entfällt für diesen
UI-Pfad; bestehende abgeschlossene Operationen bleiben lesbar.

Die ursprüngliche Datei-/Entwurfsbindung wird über den nativen Upload-Lifecycle
erfasst. Eine öffentliche Preprocessor-Anbindung kann die per Uploadinstanz
gebundene Quelle beobachten; Abschlussereignisse liefern das tatsächliche
Upload-Ergebnis. Bindung am konkreten Antwortobjekt statt nur Upload-ID oder
Dateiname hält auch deduplizierte gleiche IDs auseinander. Der Dialog wird
erst nach vollständig beendeter nativer Verarbeitung geöffnet.

Separater Referenzwechsel: ursprüngliches Composer-Modell, Draft-Key und
eindeutig identifizierte eingefügte Referenz plus erwarteten Textzustand
festhalten. Erst nach Remote-Verifikation und erneuter Prüfung über die native
Editor-Ersetzungs-API genau diese Referenz austauschen. Ein zwischenzeitlich
geänderter/geschlossener Entwurf, entfernte oder mehrdeutige Referenz ergibt
einen kontrollierten Konflikt; kein blindes Anhängen oder Wiederherstellen.
Eigene bekannte Ersetzungen dürfen die Bindungen weiterer Warteschlangeneinträge
gezielt aktualisieren. Keine DOM-Suche nach Dateinamen und kein globales
Regex-Ersetzen; die native Editor-API übernimmt ihre interne Serialisierung.

**Aktualisiertes Integrationsgate:** Fokussierte Tests müssen den vollständigen
nativen Abschluss vor Dialogöffnung und den separaten gezielten Referenzwechsel
in beiden Editoren belegen, einschließlich mehrerer gleicher Dateien/IDs und
Entwurfswechsel. Bei nicht sicher erfüllbarer Zielbindung stoppen, nicht auf
einen wartenden Resolver oder Core-Patch zurückfallen.

Der frühere Gatenachweis bleibt historische Charakterisierung des verworfenen
wartenden Resolvers. Er wird nicht als erfolgreicher Sicherheitsnachweis oder
als behobener Core-Fehler umgedeutet. Der Nutzer hat die vollständig
nachgelagerte Variante B am 2026-11-10 bestätigt.

### 2. Ein Dialog, zwei Kontexte

FormKit/Glimmer und Modal-Service des vorhandenen Dialogs wiederverwenden,
jedoch Zielwahl von Vorlagen-Erstellung klar trennen. Planungsannahme für den
MVP: Entscheidungen pro Office-Datei, bei mehreren Uploads nacheinander in
einer begrenzten Warteschlange; kein neuer Stapel-Editor. Standard ist Forum.
Bei Nextcloud werden der bereinigte Name mit fester Endung und ein optionales
Share-Passwort angeboten. Abbruch vor Bestätigung erzeugt keine Remote-Datei.
Nach bereits gestartetem Transfer verspricht die UI keine Rücknahme; der
Anhang bleibt bei Abbruch/Unklarheit erhalten und das Ergebnis bleibt auffindbar.

Ein vollständiger Hinweis auf öffentliche Bearbeitung und fehlende
Discourse-ACL ist vor jeder Bestätigung sichtbar, ausdrücklich auch bei
privaten Themen/PMs. Dies ist eine bewusste Veröffentlichung, keine Phase-2-
Rechteabbildung. Nicht-Office-Uploads und Vorlagenerstellung ändern sich nicht.

### 3. Upload-ID-basierte Quelle statt Browser-Download-URL

Geplante additive Routen unter `/nextcloud-office`:

- `GET /posts/:post_id/office-attachments`: nur berechtigt auswählbare
  Upload-/Referenzmetadaten, keine frei abrufbaren Dateibytes oder fremden Ergebnisse.
- `POST /upload-transfers`: eigener nativer Upload, Upload-ID, normalisierter
  Name, Typ, Operation-Key, explizite Bestätigung und optionales Passwort.
  Antwort: bestehender Office-Erfolgsvertrag; keine serverseitige Entwurfsänderung.
- `POST /posts/:post_id/attachment-promotions`: Upload-ID, eindeutiger
  Referenzselektor, erwartete Beitragsfassung, Operation-Key und Bestätigung.
  Antwort: Office-Ergebnis plus Zustand des Referenzwechsels/aktuelle Revision.
- Berechtigungsgebundene Status-/Retry-Antworten für Überführungen; der alte
  nur-nutzergebundene Operation-Status wird nicht für fremde Nutzer geöffnet.

Session, Kontostatus, CSRF, Body-/Datei-/Paket-/Frequenzgrenzen gelten weiter.
Beim eigenen Upload sind Upload-Erstellung durch den Nutzer oder ein
entsprechender `UserUpload`-Nachweis und Upload-Sichtbarkeit erforderlich;
`Upload.user_id` allein würde legitime deduplizierte Uploads ausschließen.
Beim veröffentlichten Anhang gelten stattdessen Autor/Staff, Guardian und
tatsächliche Quellenreferenz im Beitrag. Eine bekannte ID reicht nie aus.

Der Server liest über den vorhandenen Discourse-Store und ein begrenztes
Tempfile (`download!`-Vertrag am Ziel-Core prüfen). S3/secure Uploads werden
nicht über beliebige Client-URLs abgerufen. Tempfiles in jedem Ausgang
schließen/entfernen; keine neuen globalen SSRF-Ausnahmen.

### 4. Verifizierter Transfer und reguläre Beitragsrevision

Den vorhandenen OperationRunner/Nextcloud-Adapter nutzen; Upload-ID-basierte
Payloads ergänzen, nicht einen zweiten HTTP-/ZIP-Stack bauen. Vor erstmaligem
Referenzwechsel übertragenen Inhalt per SHA-256-Rücklesevergleich und die
OCS-Einzeldateifreigabe vollständig prüfen. Name, Format, Passwortmarker,
Origin und Rechte bleiben an die Anfrage gebunden. HTTP 200 ist kein
Inhaltsnachweis und kein Beleg für einen echten Editor-Speichertest.

Nach erfolgreichem Transfer Rechte und Beitrag neu laden. Ausgewählte echte
Uploadreferenz anhand der geprüften Ausgangsfassung eindeutig lokalisieren;
bei Mehrdeutigkeit nicht alle Vorkommen ersetzen. Der Referenzselektor muss
auch mehrere Vorkommen derselben Upload-ID unterscheiden. Codebeispiele,
sonstige Links und weitere Beiträge bleiben unverändert. Reguläre Revision
über `PostRevisor.revise!` mit `expected_raw`, auslösendem Nutzer als Editor und verständlichem
Änderungsgrund. Keine direkten SQL-Updates und keine globalen String-Replaces.
Die Office-URL wird als eigener Absatz ohne Markdown-Label eingefügt.

Bei abweichender Fassung 409-Konflikt ohne automatisches Rebase. Ein späterer
expliziter Retry kann die noch vorhandene unveränderte Quelle neu auswählen
und das bereits verifizierte Remote-Ergebnis verwenden. Netzwerkzugriffe
finden außerhalb langer Beitrags-DB-Transaktionen statt.

### 5. Kleine dauerhafte Quellenzuordnung, kein neuer Workflow-Stack

Für veröffentlichte Anhänge eine schmale lokale Zuordnung ergänzen:
Beitrag, Upload, eindeutige Referenzidentität, ursprünglicher Quelldigest,
auslösender Nutzer, zugehörige Office-Operation und Referenzwechselzustand
(`pending`, `remote_verified`, `applied`, `conflict`). Sperre und DB-Unique-
Constraint verhindern parallele Kopien durch Autor und Staff. Der zentrale
Schlüssel ist nicht nur ein vom jeweiligen Browser neu erzeugter Nutzer-Key.
Passwort und Dokumentbytes werden nicht persistiert; Ergebnislinks bleiben
geschützt. Eine erfolgreiche Quellenzuordnung muss einen Retry auch nach
normalem Journal-Purge erkennen können; Retention/Fremdschlüssel in der
Migration entsprechend testen, keine existierenden Vorgänge umschlüsseln.

Die Zuordnung trennt Remote-Transfer vom Referenzwechsel. Bei Crash nach
Beitragsrevision prüft Recovery zuerst die bereits eingefügte Zielreferenz,
bevor eine zweite Revision entsteht. Nach Remote-Erfolg wird nicht erneut
übertragen, nur weil die Beitragsänderung scheiterte. Bereits kollaborativ
veränderte Dateien werden bei Replay weder neu befüllt noch erneut gegen
ihre anfänglichen Bytes als unveränderlicher Snapshot geprüft.

Alternative verworfen: ausschließlich vorhandener Nutzer-Key/Frontend-Cache;
dies verhindert keine parallele Autor-/Staff-Übernahme und verliert die
Quellenzuordnung nach Purge. Neue generische Saga-Engine und periodische
Remote-Jobs sind nicht erforderlich. Dauerhafte Architekturbegründung bleibt
an ADR 0003 angebunden; bei Implementierungsreview eine notwendige Erweiterung
der ADRs als `proposed` vorlegen, keine menschliche Akzeptanz vorwegnehmen.

### 6. Keine Quelldateilöschung

Nur die ausgewählte Referenz entfernen. Weder `Upload#destroy`, Storage-
Löschung, Löschmarkierung noch eigener Cleanup-Job gehören zu diesem Change.
Normale Revisionen/Uploadreferenzen aktualisiert Discourse. Bestehende globale
Bereinigung kann ungenutzte Dateien später entfernen; sichere Uploads und
Mehrfachverwendungen besitzen Core-Sonderregeln. UI und Runbook versprechen
daher weder dauerhafte Doppelablage noch sofortige Speicherfreigabe.

## Risks / Trade-offs

- [Private Quelle wird öffentlich bearbeitbar] → explizite Zielbestätigung
  und unübersehbarer Rechtehinweis; serverseitige Quellenrechte trotzdem prüfen.
- [Zwei Systeme, keine gemeinsame Transaktion] → verifizierte Kopie vor
  Revision, dauerhafte Quellenzuordnung, idempotenter Retry, keine Löschung.
- [Nutzer editiert oder entfernt Quelle während Dialog/Transfer] → ursprüngliche
  Draft-/Referenzbindung und `expected_raw`, Ergebnis nicht ungefragt anhängen.
- [Nachgelagerte Referenzbindung reicht nicht aus] → Integrationsgate für
  separat geprüften Referenzwechsel; kein wartender Resolver, Core-/DOM-Workaround.
- [Native Uploads bleiben im Forum] → ausdrücklich akzeptiert; keine Sync-
  Erwartung, keine neuen Aufbewahrungs- oder Bereinigungsregeln.
- [Automatischer Alt-Handler weiterhin aktiv] → beim Umschalten entfernen und
  durch Tests genau einen Upload-/Entscheidungspfad belegen.

## Migration Plan

1. Lokale Implementierung und Variante B sind bestätigt. Aktualisiertes
   Integrationsgate auf dem gepinnten Ziel-Core ausführen; fehlende API-Eignung
   offenlegen und vor Scope-Erweiterung stoppen. Keine aktuelle Server- oder
   Plugin-Konfiguration ändern.
2. Additive Schema-/Routen-/UI-Änderungen lokal implementieren und prüfen.
   Keine Bestandsbeiträge oder vorhandenen Operationen backfillen/umschreiben.
3. Tests für sechs Formate, beide Editoren, Forum/Nextcloud/Abbruch/Fehler,
   Rechte, Konflikte, Deduplication, Retry und unveränderte Quellen ausführen.
   Bestehende Vorlagen-/Link-/Passworttests müssen grün bleiben.
4. Vollständiger `bash script/check`, strikte OpenSpec-Prüfung und native
   Geometrieprüfungen bei 1440×1000, 1024×900, 768×1024 und 320×800.
   Echte Tests mit synthetischen Dateien nur nach eigener Freigabe.
5. Deployment mit Backup und Rückweg wurde nach dem ersten lokalen Zwischenstand
   ausdrücklich freigegeben. Der Versuch vom 2026-11-10 ist vor Runtime-Änderungen
   am Cloudron-Backup (Platzmangel) blockiert; keine Backups ungefragt löschen
   oder Sicherung auslassen. Vor Spec-Sync/Archivierung die konkurrierende
   Uploadanforderung des Migrations-Changes gezielt konsolidieren, ohne dessen
   Historie oder andere Sollanforderungen zu verlieren.
6. Rückweg: neue Überführungen stoppen, UI deaktivieren oder geprüfte vorherige
   Runtime wiederherstellen. Keine Uploads/Nextcloud-Dateien/Zuordnungen löschen;
   bereits ersetzte URLs bleiben gültig. Rückkehr zur vorigen Runtime würde
   den alten automatischen Uploadpfad zurückbringen und muss ausdrücklich
   angekündigt werden. Kein produktiver Down-Migrate zum Aufräumen.
