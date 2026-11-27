# Design

## Context

Die Composer-Endpunkte in `operations_controller.rb` haben derzeit keinen
Beitrags- oder Themenkontext. Die Überführung und Rückübernahme teilen sich
die Autor-/Staff-Prüfung in `AttachmentPromotionService`. Die Topic-Flags in
`plugin.rb` nutzen heute unter anderem einen Autor-/Staff-Vorfilter. Die
Rückübernahme bleibt rein lesend gegenüber Nextcloud, siehe
[ADR 0008](../../../docs/adr/0008-non-destructive-office-import.md).

Quellprüfung am 2026-11-23, Discourse 2026.10.0 (`05445c3bf9`):
[Guardian-Gruppenprüfung](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/lib/guardian.rb#L156-L162),
[native Schreibrechte am Beitrag](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/lib/guardian/post_guardian.rb)
und [Composer-Kontext](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/models/composer.js)
sind am gepinnten Ziel-Core vorhanden.
Der entsprechende [Validator-Vertrag](https://github.com/discourse/discourse/blob/6909203b9a0edd64f818886c0b5bbd1df595782c/lib/validators/reply_by_email_enabled_validator.rb),
der Guardian und der nach TypeScript verschobene
[Composer](https://github.com/discourse/discourse/blob/6909203b9a0edd64f818886c0b5bbd1df595782c/frontend/discourse/app/models/composer.ts)
wurden am selben Tag auch gegen `main` (`6909203b9a`) geprüft.

## Goals / Non-Goals

- Eine gemeinsame serverseitige Policy für die Zulassungsentscheidung;
  Transport-, Upload-Besitz- und Konfliktprüfungen bleiben separat.
- Keine Rechteentscheidung aus Client-Kategorie, öffentlicher Moderatorenliste
  oder bloßer Sichtbarkeit eines Buttons. Keine Änderung an Core- oder
  Nextcloud-ACLs und kein Widerruf bereits ausgegebener Share-Links.

## Decisions

1. **Boolesches Plugin-Setting:** `nextcloud_office_category_moderators_only`
   in `config/settings.yml`, Default `false`, Admin-Beschreibung auf Deutsch und
   Englisch mit Hinweis auf die Admin-Ausnahme und Verweis auf
   `enable_category_group_moderation`. Die Aktivierung prüft die Voraussetzung.
   Wird die Core-Option später deaktiviert, bleibt ausschließlich der
   Admin-Zweig der Policy wirksam. Nur wenn nötig den booleschen Modus an den
   Client geben, keine Gruppenlisten.
2. **Ziel serverseitig laden:** Bei Antwortentwürfen ein bestehendes Thema
   über seine ID auflösen und natives Lese-/Antwortrecht prüfen. Bei
   Beitragsbearbeitung, Überführung und Rückübernahme den tatsächlichen Post
   auflösen und natives Lese-/Bearbeitungsrecht prüfen. Die Kategorie kommt
   ausschließlich vom geladenen Thema. Für die Rollenprüfung gilt explizit
   globaler Admin oder `Guardian#is_category_group_moderator?`. Die Ausnahme
   betrifft nur die Gruppenmitgliedschaft und gilt nicht pauschal für Staff
   oder TL4; Zielkontext und native Rechte bleiben auch für Admins Pflicht.
   Ein neues Thema ohne gespeichertes Ziel wird nicht aus der Kategorieauswahl
   oder einem eventuell im Composer sichtbaren Bezugsthema autorisiert.
3. **Alle Zugänge prüfen:** Vorlagen, nativer Upload-Transfer und der ältere
   Multipart-Transfer gehen durch dieselbe Policy. Ein älterer Request ohne
   Ziel bleibt im ausgeschalteten Modus kompatibel und wird im aktiven Modus
   abgelehnt. Inventur, Rückholliste und Beitrags-Flags verwenden dieselbe
   Entscheidung wie die Mutation; unberechtigte Antworten verraten keine
   geschützten Zieldaten. Im Composer dient eine vom Server bestätigte
   Berechtigung für den aktiven Kontext als Anzeigehinweis, nicht als
   Freigabe für die Mutation. Alte Hinweise nicht auf andere Entwürfe
   übertragen. Das native Upload-Verhalten bleibt unabhängig davon.
4. **Wiederholungen ans Ziel binden:** Den autorisierten Composer-Zieltyp und
   die stabile Themen- bzw. Beitrags-ID im vorhandenen Operations-Fingerprint
   berücksichtigen; keine neue Tabelle. Historische kontextlose Fingerprints
   nicht als Nachweis für ein neues Ziel akzeptieren. Mutierende Wiederholungen
   prüfen die aktuellen Rechte erneut; bei Überführung und Rückübernahme auch
   vor der Beitragsänderung. Ihre Inventur stellt im aktiven Modus pro
   Dialog einen signierten Vorgangsschlüssel für Nutzer, Aktion und Beitrag
   bereit; damit braucht die Rückübernahme kein neues Operationsjournal.
   Die bestehende rein lesende, eigentümergebundene
   Statusroute startet weder einen Transfer noch stellt sie einen Share neu aus.

## Risks / Trade-offs

- **Stale UI oder Rechteentzug während eines Transfers** → Die nächste
  serverseitige Prüfung entscheidet. Eine bereits erfolgte externe Aktion
  wird nicht rückgängig gemacht; nach erkanntem Rechteverlust keine Änderung
  am Beitrag. Keine Sperre über Discourse und Nextcloud hinweg behaupten.
- **Private Kategorien und große Themen** → Keine Gruppen-Mitgliederlisten
  an den Client ausliefern. Die Kategorie-Rollenprüfung für Topic-Antworten
  gemeinsam auswerten und die bestehende Abfragebündelung der Office-Inventur
  erhalten; mit einem und mehreren Beiträgen nachweisen.
- **Extern nutzbare Links** → Der Schalter schützt Plugin-Aktionen, nicht
  die spätere Nutzung eines Share-Links oder dessen manuelles Kopieren.

## Migration Plan

Keine Datenbankmigration vorgesehen. Auslieferung mit Default `false`; ein
Admin aktiviert den Modus erst nach Einrichtung der Discourse-Moderationsgruppen.
Deaktivierung stellt die bisherigen Rollenregeln wieder her und ändert keine
vorhandenen Dateien, Freigaben oder Beiträge.
