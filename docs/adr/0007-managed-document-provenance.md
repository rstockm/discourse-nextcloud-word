# 0007: Dauerhafte Dokumentherkunft für destruktive Rückholung

- Status: rejected
- Datum: 2026-11-23
- Nicht weiterverfolgt: [ADR 0008](0008-non-destructive-office-import.md)

## Kontext und Problem

Ein kopierter Share-Link kann heute eine Restore-Zeile erzeugen und damit über
einen eigenen Beitrag die Löschung einer fremden Dienstkonto-Datei auslösen.
Öffentliche Bearbeitung bedeutet keine Löschberechtigung. Das Operationsjournal
wird nach sieben Tagen bereinigt und ist deshalb kein dauerhafter Nachweis.
Laut Nutzer gibt es keinen produktiven Bestand; Altlink-Migration entfällt.

## Betrachtete Optionen

- **Status quo / nur Origin und Dienstkonto:** wenig Zustand, aber bekanntes
  Token erlaubt weiterhin fremde destruktive Aktionen.
- **Operationsjournal dauerhaft aufbewahren:** vermeidet eine neue Tabelle,
  koppelt aber Retry-Daten, Retention und Dokumentlebenszyklus; bietet noch
  keine exklusive Beitragsbindung.
- **Dauerhafter Dokumentnachweis plus bestehender Restore-Zustand:** kleine
  zusätzliche Persistenz, aber klare Trennung von Erzeugung, Beitragsbindung
  und idempotenter Rückholung. Deckt Vorlagen und Überführungen gleichermaßen ab.

## Entscheidung und Begründung

Vorschlag: einen vom Plugin beim erfolgreichen Erzeugen gespeicherten
Dokumentnachweis verwenden. Dieser bindet Erzeuger, Nextcloud-Identität,
ursprüngliche Datei/Freigabe und genau einen Ursprungsbeitrag; die
Restore-Zeile referenziert diesen Nachweis, stellt ihn nicht aus einer URL her.
Die Bindung bleibt auch nach Entfernen des Links und Journal-Purge geschützt.
Es gibt keine Adoption unbelegter Links und keine automatische Übernahme
bestehender Testdaten.

Die erste Veröffentlichung einer Composer-Datei darf nur ein eigener Beitrag
des Erzeugers beanspruchen. Eine serverseitig autorisierte Promotion reserviert
ihren konkreten Quellbeitrag bereits während der Erstellung; Staff-Erzeuger und
Beitragsautor dürfen dabei verschieden sein. Ein kopierter Link in einem
anderen Beitrag erbt keine Verfügungsberechtigung. Aktuelle Guardian-Rechte
bleiben für jede Ausführung zusätzlich erforderlich.

## Konsequenzen

- Positiv: keine tokenbasierte Rechteausweitung; einheitlicher dauerhafter
  Nachweis für Vorlagen, Composer-Uploads und veröffentlichte Anhänge.
- Negativ / Trade-offs: zusätzliche Schema-/Lebenszyklusprüfung und atomare
  Claim-Logik; bereits vorhandene unbelegte Testlinks sind nicht rückholbar.
- Die Regel schützt Plugin-Löschoperationen, nicht den öffentlichen Share mit
  einer Discourse-ACL. Ein gelöschter Beitrag gibt die Bindung nicht an andere
  Beiträge frei und löst keine Remote-Löschung aus.
- Keine Speicherung von Passwörtern oder Dateibytes im Nachweis; Share-URL
  verschlüsselt, Token für Nachschlagezwecke nur als Digest.

## Überprüfung

Modell-/Requesttests für fremde kopierte Links, Staff-Promotion,
konkurrierende Claims, verschiedene Origins/Dienstkonten, Journal-Purge,
abgebrochene Erzeugungsantwort und Entfernen/Wiedereinfügen einer Referenz.
Keine Remote-Seiteneffekte bei fehlendem Nachweis.

## Verknüpfungen

- [Change](../../openspec/changes/harden-office-lifecycle-and-ui/proposal.md)
- [ADR 0003](0003-office-operation-journal.md)
- [ADR 0004](0004-attachment-promotion-binding.md)
- [ADR 0005](0005-collaboration-restore-lifecycle.md)
