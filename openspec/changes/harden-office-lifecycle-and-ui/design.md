# Design

## Context

Der [Quellennachweis](../../../docs/development/verification.md#blocker-für-harden-office-lifecycle-and-ui-atomarer-löschschutz)
zeigt, warum `If-Match` für atomaren Löschschutz nicht genügt. Statt einen
zweiten Löschmechanismus zu bauen, entfällt die Remote-Mutation.
Siehe [ADR 0008](../../../docs/adr/0008-non-destructive-office-import.md).

## Goals / Non-Goals

- Bestehende Übernahme auf Kopieren, Paketprüfung und genau eine lokale
  Beitragsrevision beschränken.
- Kein Herkunftsregister, keine neue Tabelle, keine Altlink-Migration und
  kein Hintergrundjob. Keine Änderung von Freigaben oder Discourse-ACLs.

## Decisions

### Übernahme und Berechtigungen

Bestehende Route und Fortschrittszeile weiterverwenden. Inventur und Flags
lesen Referenzen aus dem aktuellen Rohtext; nur der autorisierte POST darf
den Vorgang anlegen. Unter dem vorhandenen Mutex Post und Vorgang neu laden,
Berechtigung und Ausgangsfassung prüfen und vor dem Revidieren erneut prüfen.
Den persistierten Upload bei einem sicheren Retry wiederverwenden; der
Vorgang ist mit der Beitragsrevision abgeschlossen. Keine DELETE-Aufrufe
und kein Zustand „Bereinigung offen“ mehr.

Herunterladen nur über den öffentlichen Share, ohne Cookies, Dienstkonto
oder privilegierten Fallback. Nextcloud v35.0.2 prüft im öffentlichen
[`downloadShare`](https://github.com/nextcloud/server/blob/v35.0.2/apps/files_sharing/lib/Controller/ShareController.php#L324-L406)
Passwort-/Share-Zugriff, Leserecht und Download-Freigabe, bevor es zur
öffentlichen DAV-Adresse weiterleitet. Falls der Adapter den Redirect
unterstützt, nur den erwarteten HTTPS-Pfad derselben Origin für denselben
Token zulassen; keine allgemeinen Redirects oder Folgerequests mit
Dienstkonto. Den kompatiblen Ablauf vor der Umsetzung belegen, andernfalls
Download kontrolliert verweigern. Stream- und Größenlimits, Dateiformat-
und Paketprüfung beibehalten. Dateinamen aus der Antwort nicht ungeprüft
übernehmen.

Bestehende Body-, Rate-, Slot- und Leselimits am Controller wiederverwenden.
UI-Texte auf „Als Discourse-Anhang übernehmen“ umstellen und vor Bestätigung
erklären, dass Nextcloud-Datei und Freigaben bestehen bleiben. Bei unbekannter
Antwort Beitrag neu abrufen, statt einen neuen Auftrag zu starten.

### Unabhängige UI- und Query-Korrekturen

Promotion nutzt die aktuellen FormKit-Draftdaten für die Dateiendung.
Die beiden Composer-Menüeinträge werden stabil registriert und öffnen bei
fehlenden Daten einen lokalisierten nativen Leerzustand.

`TopicView.on_preload` lädt Uploadreferenzen für den aktuellen Postausschnitt
gebündelt; der Serializer liest sie requestlokal und prüft weiterhin
Berechtigung und tatsächliche Rohtextreferenz. Ein Einzelpost behält einen
korrekten Fallback. Kein vollständiger Selector-Aufbau für boolesche Flags.

Die Discourse-Schnittstellen wurden am 2026-11-23 für Ziel-Core
`05445c3bf999c5502ccbe1e13539a15e88d9c9a9` und Upstream-Main
`a672f97a50b352e3ff18caccb6a4cf89c53d115f` geprüft:
[`TopicView`](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/lib/topic_view.rb),
[`FormKit`](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/form-kit/components/fk/form.gjs)
und [`Composer`](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/services/composer.js).

## Risks / Trade-offs

- Gespeicherte Fassung kann direkt nach dem Download älter werden. Der
  Anhang ist eine Momentaufnahme, die Nextcloud-Datei bleibt unberührt.
- Ein öffentlicher Share kann trotz lesbarem Link einen Download verbieten.
  Das ist ein kontrollierter Abbruch, kein Anlass, Dienstrechte einzusetzen.
- Kopien können unterschiedlichen Zugriff haben. Bestehende
  Discourse-Berechtigungen gelten für den neuen Anhang; eine
  Passwortfreigabe wird nicht automatisch in einen Forenanhang umgewandelt.

## Migration Plan

Keine Schema- oder Datenmigration. Tests ausschließlich isoliert mit
synthetischen Fixtures. Kein produktives Rollback auf den alten
destruktiven Pfad; der lokale Snapshot bleibt als Prüfstand erhalten.
