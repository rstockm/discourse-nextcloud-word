# Tasks

## 1. Anzeige umsetzen

- [x] 1.1 Helfer für UUID-Anzeigename, Origin-/Pfadprüfung und Kartendekoration unter `assets/javascripts/discourse/lib/` anlegen; nur `textContent` setzen, Markerklasse gegen Doppelanwendung.
- [x] 1.2 Eigenen API-Initializer registrieren, der nur bei aktivem Plugin und gesetzter Base-URL läuft und auch für Gäste arbeitet.
- [x] 1.3 `nextcloud_office.onebox.source` und `nextcloud_office.onebox.claim` mit leerer Vorgabe in beiden Client-Locales ergänzen; leere Werte bedeuten „Nextcloud-Text anzeigen“.
- [x] 1.4 `nextcloud_office_base_url` als Client-Setting exponieren.

## 2. Verhalten belegen

- [x] 2.1 QUnit-Unit-Tests für UUID-Regel, Origin-/Pfadprüfung, leere und gesetzte Texte, Idempotenz und unveränderte Attribute.
- [x] 2.2 Request-Test der Site-Text-Suche um beide neuen Schlüssel erweitern.
- [x] 2.3 `bash script/check` inklusive Lint, Rubocop, OpenSpec strikt und QUnit ausführen; Ergebnisse dokumentieren.

## 3. Dokumentation

- [x] 3.1 `docs/development/operations.md` um Anzeige-Regeln, Überschreibweg und Grenzen (E-Mail/API) ergänzen.
- [x] 3.2 `docs/development/verification.md` um den lokalen und den Live-Nachweis erweitern.

## 4. Rollout (freigegeben)

- [x] 4.1 Runtime sichern, Paket bauen und mit SHA-256 prüfen, installieren, Neustart mit Healthcheck.
- [x] 4.2 Live prüfen: eigene Karten zeigen den Dateinamen ohne UUID und die von Nextcloud gelieferten Texte; Linkziele und Favicon unverändert; keine neuen Konsolenfehler; Gästeansicht dokumentiert (Instanz leitet anonym auf `/login`, daher nicht live prüfbar).
- [x] 4.3 Hashes, Prüfungen und Rückweg in `docs/development/operations.md` festhalten.
