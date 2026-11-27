# Design

## Context

Motivation: [proposal.md](proposal.md). Dauerhafte Begründung: [ADR 0005](../../../docs/adr/0005-collaboration-restore-lifecycle.md) (proposed). Der bestehende Change
[`choose-office-upload-destination`](../choose-office-upload-destination/design.md)
führt einen veröffentlichten Anhang nach Nextcloud und hält die Zuordnung in
`nextcloud_office_attachment_promotions` (`pending`, `remote_verified`,
`applied`, `conflict`) mit Zielpfad im Journal. Der Beitrag enthält danach nur
noch die Nextcloud-URL. Vorlagen-Dokumente besitzen keinen Discourse-Upload
und sind daher nicht rückführbar.

Für die Rückübernahme gelten die bestehenden Sicherheitsgrenzen: Session/CSRF,
Autor/Staff mit Sicht- und Bearbeitungsrecht, größenbegrenzter Nextcloud-
Transport und Paketprüfung. Die bisherige No-Delete-Anforderung wird nur für
die beim Beenden gebundene Nextcloud-Kopie gelockert; Discourse-Uploads werden
weiterhin nie gelöscht. Rückholbar sind sowohl überführte Anhänge als auch
direkt aus Vorlagen erzeugte Dokumente ohne Discourse-Upload.

## Goals / Non-Goals

**Goals:** Rückübernahme der letzten Fassung mit nachweisbarer Reihenfolge
(Download → Prüfung → Upload → Beitragsänderung → Löschung), idempotenter
Wiederanlauf ohne Duplikate, erneute Aktivierbarkeit, Icon-only-Aktionen mit
Tooltip.

**Non-Goals:** Hintergrund-Synchronisation, Konfliktauflösung durch Rebase,
Rückübernahme von Vorlagen-Dokumenten, Löschung fremder Nextcloud-Dateien,
Änderung der Discourse-Aufbewahrung.

## Decisions

### 1. Aktive Kollaboration pro Beitrags-URL dauerhaft binden

Ein Beitrag gilt als „aktiv“, wenn eine vom Plugin erzeugte Nextcloud-URL
(kanonischer Share oder Direktlink am konfigurierten Origin) in `raw` steht
und eine Zuordnungszeile dies bestätigt. Dafür wird beim Speichern eines
Beitrags (`post_created`, `post_edited`) eine kleine Zeile pro
`(post_id, URL-Digest)` angelegt bzw. als nicht mehr vorhanden markiert. Das
gilt einheitlich für überführte Anhänge **und** für Vorlagen-Dokumente. Der
Zielpfad wird erst beim Beenden aufgelöst: zuerst über eine passende
Promotion-Zeile oder ein vorhandenes Journal-Ergebnis des Autors, sonst über
eine OCS-Share-Suche nach dem Token (nur Shares des Servicekontos). Fremde
Nextcloud-URLs lösen daher nie eine Löschung aus.

### 2. Eigene Rückübernahme-Zeile pro Beitrags-URL

Neue kleine Tabelle `nextcloud_office_collaboration_restores` mit
`post_id`, `url_digest`, verschlüsselter URL, `target_path`, `source_kind`
(`promotion` oder `template`), Zustand (`active`, `downloading`, `uploaded`,
`restored`, `ended`, `detached`, `conflict`), `restored_upload_id`,
Zeitstempeln und Fehlercode; Unique-Index auf `(post_id, url_digest)`. Damit
braucht die Promotion-Tabelle keine nullable Upload-Bezüge und beide Quellen
teilen denselben Wiederanlauf. Beim Löschen des Beitrags verschwindet die
Zuordnung; Nextcloud-Dateien bleiben davon unberührt. Ein neuer Vorgang nach
dem Beenden ist eine neue Zeile, keine Wiederverwendung.

### 3. Strikte Reihenfolge mit dauerhaften Zwischenständen

1. Live-URL in `raw` lokalisieren, Beitragsfassung (`version`, SHA-256)
   prüfen, Promotion autorisieren.
2. Zielpfad auflösen (Promotion, Journal oder OCS-Token), Datei mit
   Größenlimit laden und als Office-Paket prüfen; ETag und SHA-256 merken.
3. `UploadCreator` mit dem aktuellen Nutzer und dem ursprünglichen Dateinamen;
   `restored_upload_id` **vor** der Revision speichern.
4. `PostRevisor` mit `expected_raw` ersetzt genau die URL-Fundstelle durch die
   native Anhangsreferenz in einem eigenen Absatz; `restored`.
5. Shares am exakten Pfad und Datei löschen; Löschung prüfen; `ended`.
6. Erst HTTP-Erfolg melden, wenn Schritt 5 bestätigt ist.

Schritt 4 und 5 sind getrennt wiederaufnehmbar: Nach `restored` wird nie neu
geladen oder hochgeladen, sondern nur gelöscht. Nach `uploaded` wird der
gespeicherte Upload wiederverwendet. Nach `ended` ist die Aktion nicht mehr
aktiv; ein erneutes Überführen erzeugt eine neue Kopie.

### 4. Vorlagen-Dokumente ohne Quell-Upload

Für Vorlagen existiert kein Discourse-Upload, dessen Referenz ersetzt werden
müsste. Die im Beitrag stehende URL wird an ihrer Fundstelle durch die native
Anhangsreferenz ersetzt, die aus dem heruntergeladenen Inhalt neu erzeugt wird.
Dateiname und Endung stammen aus dem aufgelösten Zielpfad; die
Größen-/Paketprüfung ist identisch. Nach Erfolg ist der Beitrag ein normaler
Anhang und kann erneut überführt werden.

### 5. Löschung nur am gebundenen Pfad, mit Änderungsschutz

Gelöscht werden ausschließlich Shares mit exakt diesem Dateipfad, Typ 3 und
Servicekonto-Eigentümer sowie die Datei per WebDAV `DELETE`. Vor dem Löschen
wird die Datei mit dem beim Download ermittelten ETag verglichen
(`If-Match`); eine zwischenzeitliche kollaborative Änderung führt zu
`end_conflict` statt stillem Verlust. Keine rekursive Ordnerlöschung, keine
Löschung über URL-/Token-Eingaben.

### 6. Client: zwei Icon-Aktionen, Tooltip statt Text

`post-menu-buttons` liefert weiterhin ein Sichtbarkeitsflag für „überführen“
(normaler Office-Anhang) und ergänzt `nextcloud_office_collaboration_active`
aus den Zuordnungszeilen (Vorlage oder Promotion) für „beenden“. Beide Komponenten rendern nur ein Icon mit `@title` und
`@ariaLabel`; sichtbarer Text entfällt. Der Beenden-Dialog zeigt Dateiname und
Ziel-URL zur Bestätigung und weist darauf hin, dass die Nextcloud-Kopie danach
gelöscht wird. Nach Erfolg wird der Beitrag über den Post-Stream aktualisiert.

## Risks / Trade-offs

- [Löschung vor erfolgreicher Übernahme] → Reihenfolge und Zustände erzwingen
  Schritt 4 vor Schritt 5; Fehler in 1–4 lassen die Kopie stehen.
- [Kollaborative Änderung zwischen Download und Löschung] → `If-Match`-Vergleich;
  bei Abweichung `end_conflict`, Datei bleibt erhalten, kein automatisches
  Überschreiben.
- [Verwaiste Shares bei Teilfehler] → gezielte Share-Löschung mit exaktem Pfad,
  Retry nur für die Löschung; unklare Fälle bleiben sichtbar.
- [Doppelte Uploads nach Absturz] → `restored_upload_id` vor der Revision,
  Wiederverwendung bei Retry.
- [Irrtümliche Löschung] → nur Pfad aus der gebundenen Promotion, kein
  Nutzerpfad, keine freie URL, keine Ordnerrekursion.
- [UI ohne Text] → Tooltip allein reicht nicht; `ariaLabel` bleibt gesetzt.

## Migration Plan

Additive Migration auf `nextcloud_office_attachment_promotions`; keine
Backfills, bestehende Zeilen bleiben `end_state = NULL`. Rollback der Runtime
lässt Spalten ungenutzt; kein Down-Migrate, keine Löschung von Nextcloud- oder
Discourse-Dateien. Deployment erst nach lokalem Vollcheck und mit derselben
Rückwegstrategie wie zuvor (Plugin-Archiv, Neustart).

## Open Questions

Keine offenen Fragen, die Spec, Ansatz oder Aufgabenliste ändern würden.
