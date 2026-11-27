# 0008: Office-Übernahme ohne Änderungen in Nextcloud

- Status: proposed
- Datum: 2026-11-23

## Kontext

Auf dem geprüften Nextcloud-WebDAV-Pfad sind Versionsprüfung und Löschung
[nicht atomar](../development/verification.md#blocker-für-harden-office-lifecycle-and-ui-atomarer-löschschutz).

## Entscheidung

Die Übernahme beschränkt sich auf lesenden Share-Zugriff und erzeugt
einen Discourse-Anhang. Sie löscht weder Datei noch Freigaben. Der Nutzer
sieht diese Grenze vor der Bestätigung.

## Alternativen und Konsequenzen

Der bisherige Löschablauf riskiert Datenverlust. Ein zusätzlicher
serverseitiger Nextcloud-Löschmechanismus erforderte mehr Infrastruktur
und wurde nicht gewählt. Ohne Löschung sind kein Herkunftsregister und
kein Lösch-Retry nötig. Nextcloud-Datei und Anhang sind unabhängige
Fassungen; die Freigabe muss bei Bedarf separat verwaltet werden.

## Verknüpfungen

- [ADR 0005](0005-collaboration-restore-lifecycle.md) (verworfen: Löschung
  setzte einen atomaren ETag-Schutz voraus)
- [Change und Regressionstests](../../openspec/changes/harden-office-lifecycle-and-ui/tasks.md):
Nextcloud bleibt unverändert, auch bei Fehler oder Wiederholung, und
geschützte Shares werden nicht mit Dienstrechten heruntergeladen.
