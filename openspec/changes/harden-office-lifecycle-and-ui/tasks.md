# Tasks

## 1. Nichtdestruktive Übernahme

- [x] 1.1 Übernahme ohne Datei-/Share-Mutationen abschließen, Download auf öffentliche Share-Rechte beschränken und Inventur lesend machen. Request-/Adaptertests prüfen lesbaren Share, Passwort-/Download-Schutz, unerwartete Redirects, unberechtigte Zugriffe, geänderte Beiträge, Retry ohne Duplikat und ausbleibende Remote-Mutationen. Serververtrag aktualisieren.
- [x] 1.2 Bestehende Body-, Rate-, Slot- und Leselimits anwenden; Requesttests für 413/429, Fehler-/Timeout-Freigabe und Seiteneffektfreiheit ausführen.
- [x] 1.3 Native UI en/de als Anhangsübernahme beschriften und auf unveränderte Datei/Freigaben hinweisen. QUnit-/Systemtest für Menü, Warnhinweis, Erfolg und aktualisierten Beitrag.

## 2. Unabhängige Reviewbefunde

- [x] 2.1 Endung an aktuelle FormKit-Auswahl binden; gemischte Formate, eigener Namensstamm und gesendeter Selector in QUnit prüfen.
- [x] 2.2 Beide Composer-Ergebniszugänge stabil registrieren, lokalisierte Leerzustände ohne Mutation; tatsächlichen Toolbar-Weg nach erstem Ergebnis in beiden Editoren testen.
- [x] 2.3 Office-Uploadreferenzen für den Topic-Ausschnitt gebündelt laden, Berechtigung, Rohtextreferenzen und Einzelpost-Fallback testen; Office-Abfragen für 1 und 20 Beiträge zählen und dokumentieren.

## 3. Gesamtverifikation

- [x] 3.1 Fokussierte Request-/QUnit-/Systemtests, bestehende Geometrieprüfung, `bash script/check`, striktes OpenSpec und Whitespace prüfen; Ergebnisse und Grenzen dokumentieren. Snapshot bleibt unverändert.

## Workflow follow-up

- Keine Archivierung, Commits, Pushes oder Deployments ohne Freigabe.
- Vor späterer Archivierung den bereits implementierten Basis-Change
  `toggle-nextcloud-editing` und dieses Delta konsolidieren: Die sechs
  bisherigen Requirements zur Rückholung durch die fünf neuen ersetzen,
  einschließlich Entfernung des Löschvertrags und Anpassung des Purpose.
  Beide Verträge dürfen nicht gleichzeitig Hauptspec werden.
