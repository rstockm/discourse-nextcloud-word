# 0005: Rückübernahme mit anschließender Löschung der Nextcloud-Kopie

- Status: rejected
- Datum: 2026-11-11
- Entscheidungsträger: noch nicht bestätigt
- Freigabegrenze: Umsetzung über den Change `toggle-nextcloud-editing`
  freigegeben; dieser ADR ist keine bestätigte Architekturentscheidung.
- Abgelöst durch [ADR 0008](0008-non-destructive-office-import.md): Der
  ETag-gebundene Löschschritt ist auf dem geprüften Nextcloud-Pfad nicht
  atomar und wurde verworfen, bevor der Ansatz produktiv wurde.

## Kontext und Problem

Die gemeinsame Bearbeitung war bisher eine Einbahnstraße. Nutzer wollen sie
beenden und die letzte Fassung wieder als normalen Forum-Anhang im Beitrag
haben, danach soll die Nextcloud-Kopie verschwinden. Das berührt zwei Systeme
ohne gemeinsame Transaktion und widerspricht der bisherigen Regel „keine aktive
Löschung“. Zusätzlich existieren Dokumente, die direkt aus einer Vorlage
erzeugt wurden und keinen Discourse-Upload besitzen.

## Betrachtete Optionen

- **Nur Promotion-Zeilen nutzen:** Vorlagen-Dokumente hätten keine Bindung;
  ein Löschen wäre nicht sicher auf die eigene Kopie begrenzbar.
- **URL allein als Schlüssel:** einfach, aber ein beliebig eingefügter Link
  könnte eine Löschung auslösen.
- **Kleine Zuordnung pro Beitrags-URL** mit serverseitiger Auflösung des
  Zielpfads: deckt Vorlagen und überführte Anhänge ab, erlaubt Idempotenz und
  begrenzt die Löschung auf das Servicekonto.

## Entscheidung und Begründung

Vorschlag: Tabelle `nextcloud_office_collaboration_restores` mit einer Zeile
pro `(post_id, URL-Digest)`. Sie speichert die URL verschlüsselt, optional den
Zielpfad, die Quelle (`template`/`promotion`), Zustände und den
wiederhergestellten Upload. Der Zielpfad wird beim Beenden aufgelöst: zuerst
über die Promotion-Bindung oder ein vorhandenes Journal-Ergebnis, sonst über
eine OCS-Share-Suche nach dem Token. Gelöscht werden nur Shares des
Servicekontos (Typ 3) am exakten Pfad und die Datei mit `If-Match`.

Reihenfolge: Download mit Größenlimit → Paketprüfung → `UploadCreator` →
`PostRevisor` mit `expected_raw` → Share-/Dateilöschung → Prüfung. Erst danach
Erfolg. Nach `restored` wird nur noch gelöscht; nach `ended` ist die Aktion
inaktiv. Discourse-Uploads werden weiterhin nie gelöscht; die Ausnahme gilt
ausschließlich für die gebundene Nextcloud-Kopie. Eine zwischenzeitliche
Remote-Änderung führt zu `end_conflict` statt stillem Verlust.

## Konsequenzen

- Positiv: An-/Abschalten der Bearbeitung, Rückgewinn der Datei ins Forum,
  sichere Begrenzung der Löschung, idempotenter Wiederanlauf, Vorlagen
  inklusive.
- Negativ: zusätzliche lokale Tabelle und Zustände; bei einem Konflikt bleibt
  eine Nextcloud-Kopie manuell zu klären; kein automatischer Hintergrundjob.
- Datenschutz: URLs bleiben verschlüsselt; keine Passwörter oder Dateibytes.

## Überprüfung

Requesttests für Vorlage und überführten Anhang, Berechtigungen,
Beitragskonflikt, Paketfehler, 412-Änderung, Löschfehler mit Retry und erneutes
Aktivieren; Systemtests für Icon/Tooltip und den vollständigen Zyklus. Keine
echte Nextcloud-Abnahme behauptet.

## Verknüpfungen

- [Change `toggle-nextcloud-editing`](../../openspec/changes/toggle-nextcloud-editing/design.md)
- [Promotion-Spec](../../openspec/changes/toggle-nextcloud-editing/specs/office-collaboration-toggle/spec.md)
- [ADR 0004](0004-attachment-promotion-binding.md)
