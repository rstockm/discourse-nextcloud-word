# 0004: Dauerhafte Quellenzuordnung für veröffentlichte Anhänge

- Status: proposed
- Datum: 2026-11-10
- Entscheidungsträger: noch nicht bestätigt
- Freigabegrenze: Umsetzung über den Change freigegeben; dieser ADR ist keine
  bestätigte Architekturentscheidung und keine Deployment-Freigabe.

## Kontext und Problem

Die Überführung eines bereits veröffentlichten Office-Anhangs umfasst zwei
nicht-atomare Schritte: den Remote-Transfer mit Inhalts-/Share-Verifikation und
die reguläre, konfliktgeschützte Beitragsrevision. Antworten können verloren
gehen, ein Prozess kann nach dem Transfer oder nach der Revision abbrechen, und
Autor sowie Staff können dieselbe Referenz nahezu gleichzeitig auslösen.

Das bestehende Journal (`nextcloud_office_operations`) ist nutzer- und
operation-key-gebunden und wird nach sieben Tagen für abgeschlossene Einträge
gepurged. Es beantwortet daher nicht, ob eine bestimmte Beitragsreferenz schon
überführt wurde, und verhindert keine parallele Kopie durch einen zweiten
berechtigten Nutzer. Würde der Browser bei jedem Versuch einen neuen
Operation-Key erzeugen, entstünde eine zweite Datei samt Share.

## Betrachtete Optionen

- **Nur Journal/Frontend-Cache**: kein neues Schema, aber keine eindeutige
  Referenzbindung, kein Schutz gegen parallele Autor-/Staff-Auslöser und keine
  Wiederauffindbarkeit nach Journal-Purge.
- **Generische Saga-/Queue-Engine mit periodischen Jobs**: mächtiger, aber
  zusätzliche Infrastruktur, Hintergrundlast und Betriebsfläche ohne Bedarf.
- **Kleine additive Zuordnungstabelle**, deren Schlüssel die Quellreferenz ist:
  ein zusätzliches lokales Modell und eine Migration, dafür DB-Eindeutigkeit,
  nachvollziehbare Zustände und gezielter Wiederanlauf.

## Entscheidung und Begründung

Vorschlag: eine schmale Tabelle `nextcloud_office_attachment_promotions` mit
genau einer Zeile pro `(post_id, upload_id, reference_selector)`. Der
`reference_selector` ist ein serverseitig reproduzierbarer Digest der konkreten
Anhangsreferenz, nicht ein vom Browser frei erfundener Schlüssel. Die Zeile
speichert den ursprünglichen Quelldigest, den auslösenden Nutzer, einen
gebundenen Operation-Key, einen kleinen Zustand (`pending`, `remote_verified`,
`applied`, `conflict`), Zeitpunkte und das **verschlüsselte** Ergebnis.

Der Unique-Index macht die Zuordnung unabhängig davon, wer sie auslöst: Ein
zweiter berechtigter Aufruf findet dieselbe Zeile und setzt den fehlenden
Schritt fort, statt eine weitere Datei anzulegen. Transfer und Revision bleiben
getrennte Schritte; nach `remote_verified` wird nie erneut übertragen. Ist die
Revision bereits erfolgt, verhindern Zustand und Beitragsprüfung eine zweite
Ersetzung. Ein Post-Löschvorgang entfernt die Zuordnung per Fremdschlüssel;
die Quelldatei bleibt unangetastet.

Bewusst nicht gespeichert werden Passwörter, Dokumentbytes oder Klartext-Links.
Das Ergebnis nutzt denselben `secret_key_base`-basierten Schlüsselmechanismus
wie das Journal, aber einen eigenen Zweck; Schlüsselverlust macht es lesbar
neu zu erzeugen, nicht die Nextcloud-Datei unbrauchbar.

## Konsequenzen

- Positiv: eindeutige Referenzbindung unabhängig vom Akteur; Wiederanlauf nach
  Journal-Purge möglich; keine neuen Hintergrundjobs; klare Konfliktzustände.
- Negativ / Trade-offs: zusätzliche lokale Tabelle und Aufbewahrung; der
  Selector muss client- und serverseitig identisch berechnet werden und bei
  Textänderungen als Konflikt statt als Rebase enden. Keine verteilte
  Transaktion; ein abgebrochener Remote-Transfer bleibt als verwaiste Datei
  sichtbar. Fremdschlüssel auf `posts` kaskadiert nur lokal.
- Datenschutz: verschlüsselte Ergebnis-URLs bleiben zugriffsgewährend; kein
  öffentlicher Endpoint, keine Aufnahme in Logs oder Backups außerhalb der
  normalen Discourse-Sicherungsgrenzen.

## Überprüfung

Modelltests prüfen DB-Eindeutigkeit unabhängig vom Akteur, abweichenden
Quelldigest, Zustands-/Ergebnisintegrität und Lesbarkeit nach Journal-Purge.
Folgeeinheiten prüfen Berechtigungen, Revisionskonflikte und Wiederanlauf mit
Fault-Injection. Betrieblich: `state = conflict` bleibt für gezielte Reparatur
sichtbar; keine automatische Löschung von Discourse- oder Nextcloud-Dateien.

## Verknüpfungen

- [Change `choose-office-upload-destination`](../../openspec/changes/choose-office-upload-destination/design.md)
- [Promotion-Spec](../../openspec/changes/choose-office-upload-destination/specs/office-attachment-promotion/spec.md)
- [Journal-ADR 0003](0003-office-operation-journal.md)
