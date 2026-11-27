# Tasks

Planung erstellt am 2026-11-11 auf Nutzerwunsch. Umsetzung, Deployment und
Archivierung erst nach ausdrücklicher Freigabe. Bestehende Changes bleiben
unverändert; die dortige No-Delete-Anforderung wird in diesem Change nur für
die gebundene Nextcloud-Kopie beim Beenden ergänzt.

## 1. Sichtbarkeit und Icon-Darstellung

- [x] 1.1 Serverseitiges Sichtbarkeitsflag `nextcloud_office_collaboration_active` ergänzen: nur bei `applied`-Promotion mit noch vorhandener Ergebnis-URL im Beitrag und gültiger Autor-/Staff-Berechtigung; Request-Spec belegt aktiv, beendet, fremder Nutzer und reine Vorlagen-URL. Erfolg: nur echte, rückführbare Kollaborationen werden angeboten.
- [x] 1.2 Beide Beitragsaktionen im „…“-Menü auf Icon-only mit `@title` und `@ariaLabel` umstellen (`user-pen` für überführen, passendes Icon für beenden); QUnit/Systemtest belegt fehlenden sichtbaren Text, vorhandenen Tooltip/Aria-Label und Tastaturbedienbarkeit. Erfolg: Darstellung wie die übrigen Icon-Aktionen.

## 2. Sichere Rückübernahme

- [x] 2.1 Additive Tabelle `nextcloud_office_collaboration_restores` samt Modell/Zuständen ergänzen und beim Erstellen/Bearbeiten eines Beitrags mit Plugin-URLs synchronisieren (aktiv/entfernt), inklusive verschlüsselter URL, URL-Digest und Unique-Index; Modell-/Request-Specs für Vorlage und überführten Anhang. Erfolg: aktive Kollaborationen sind dauerhaft und ohne Netzaufruf erkennbar.
- [x] 2.2 Zielpfad beim Beenden auflösen: Promotion-Zeile, vorhandenes Journal-Ergebnis des Autors oder OCS-Share-Suche nach Token; Tests für Vorlage ohne Journal, fremde URL, nicht auflösbare URL und abweichenden Eigentümer. Erfolg: nur Servicekonto-Dateien sind löschbar.
- [x] 2.3 Route und Payload für aktive Kollaborationen und das Beenden ergänzen (`GET /posts/:id/office-collaborations`, `POST /posts/:id/office-collaboration-endings`): Upload-ID, Promotion-Selector, erwartete Beitragsfassung, Operation-Key; Session/CSRF/Kontostatus/Berechtigungen wie bei der Überführung. Request-Specs für fremden Nutzer, fehlende/beendete Kollaboration und strukturierte Parameter. Erfolg: kein Download/Löschen ohne Berechtigung.
- [x] 2.4 Begrenzten Download der aktuellen Fassung über den gebundenen Zielpfad mit Größenlimit, SHA-256/ETag und Paketprüfung integrieren; Tests für gültige sechs Formate, zu große/manipulierte Datei, fehlende Datei und Transportfehler. Erfolg: keine Übernahme ohne Inhaltsnachweis, Kopie bleibt bei Fehlern erhalten.
- [x] 2.5 `UploadCreator`-Anlage und `restored_upload_id` vor der Revision persistieren; Retry verwendet den vorhandenen Upload statt eines zweiten. Request-Spec für Absturz zwischen Upload und Revision. Erfolg: höchstens ein wiederhergestellter Upload pro Vorgang.
- [x] 2.6 `PostRevisor`-Revision mit `expected_raw` implementieren, die genau die aktive URL durch die native Anhangsreferenz in einem eigenen Absatz ersetzt – für überführte Anhänge und Vorlagen-Dokumente; Tests für beide Quellen, Nachbartext, andere Vorkommen, Codebeispiele, andere Beiträge, geänderten Beitrag (409, keine Revision) und Editor/Änderungsgrund. Erfolg: nur die gewählte Stelle ändert sich.

## 3. Löschung und Wiederanlauf

- [x] 3.1 Shares am exakten Pfad (Typ 3, Servicekonto) und Datei per WebDAV löschen, Löschung verifizieren und `If-Match` gegen zwischenzeitliche Änderungen nutzen; Tests für Erfolg, 412/Änderung, Transportfehler, fremde Shares und fehlende Datei. Erfolg: keine rekursive oder fremde Löschung.
- [x] 3.2 Wiederanlauf nur für den offenen Schritt implementieren: nach `restored` nur löschen, nach `uploaded` Upload wiederverwenden, nach `ended` nichts mehr tun; Fault-Injection für verlorene Antwort, Crash nach Revision und Löschfehler. Erfolg: keine zweite Datei, keine zweite Revision, kein zweiter Download.
- [x] 3.3 Erneutes Aktivieren nach `ended` testen: neuer Upload/Selector erzeugt eine neue Kopie, alte Zeile bleibt beendet und wird nicht erneut gelöscht; Zyklus überführen → beenden → erneut überführen. Erfolg: An-/Abschalten funktioniert wiederholt.

## 4. Oberfläche und Dialog

- [x] 4.1 Beenden-Dialog (FormKit/Glimmer) mit Dateiname, Ziel-URL, Löschhinweis, Bestätigung, Lade-/Fehlerzustand und en/de-Texten ergänzen; QUnit belegt Abbruch ohne Mutation, Bestätigung, Konfliktfehler und Aktualisierung. Erfolg: keine Löschzusage vor Bestätigung.
- [x] 4.2 Systemtests: Aktion nur bei aktiver Kollaboration sichtbar, Icon/Tooltip, erfolgreicher Zyklus in beiden Editoren, fremder Nutzer ohne Aktion, Fehler ohne Beitrags-/Dateiänderung, Geometrie 1440×1000, 1024×900, 768×1024, 320×800. Erfolg: End-to-End lokal belegt (Nextcloud gestubbt).

## 5. Dokumentation und Abnahme

- [x] 5.1 Serververtrag, README und Runbook ergänzen: Endpunkte, Zustände, ETag-Schutz, Löschgrenzen, Retry/Incident, ausdrückliche Ausnahme von der bisherigen No-Delete-Regel; Speicher-/Rollback-Hinweise aktualisieren. Erfolg: Betrieb und Grenzen nachvollziehbar.
- [x] 5.2 Vollständiges `bash script/check`, strikte OpenSpec-Validierung und `git diff --check` ausführen; Ergebnisse und offene Grenzen dokumentieren. Keine echte Nextcloud-/Collabora-Abnahme behaupten. Erfolg: alle lokal verfügbaren Checks grün oder klar als blockiert benannt.
