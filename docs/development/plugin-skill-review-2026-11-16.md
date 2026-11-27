# Plugin-Review anhand der Discourse-Skills — 2026-11-16

## Ergebnis und Umfang

Gezielte Korrekturen sind sinnvoll, ein pauschaler Refactor nicht. Die höchste
Priorität haben Löschberechtigung, Änderungsschutz und Wiederanlauf beim
Beenden der Zusammenarbeit. Dies ist ein Schwerpunktsreview, kein vollständiges
Sicherheitsaudit und keine Produktionsfreigabe.

Geprüft wurden Einstieg/Serializer, Controller, wesentliche Transfer- und
Rückholservices, Konfiguration, fünf Migrationen, Composer-Anbindung, Dialoge,
SCSS und ausgewählte Request-/System-/QUnit-Tests. Die sechs zuvor eingebundenen
Skills und ihre einschlägigen Referenzen dienen als Reviewmaßstab.
Bestehende Änderungen der Skill-Einbindung bleiben erhalten.

Quellen: Ziel-Core `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` lokal bestätigt;
offizielle FormKit-/Composer-Quellen zusätzlich gegen den Skill-Pin
`97a293bfc64a3f82f2a907aeb2b74abc0063c22d` abgerufen. Beide Stände behalten
für die hier relevanten Stellen getrennte FormKit-Draftdaten und gecachte
Composer-Menüoptionen:

- [FormKit-Datenmodell](https://github.com/discourse/discourse/blob/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/frontend/discourse/app/form-kit/lib/fk-form-data.js)
- [Composer-Service](https://github.com/discourse/discourse/blob/97a293bfc64a3f82f2a907aeb2b74abc0063c22d/frontend/discourse/app/services/composer.js)
- [Menüregistrierung am Ziel-Core](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/lib/composer/custom-popup-menu-options.js)

P1 = vor weiterer Ausrollfreigabe beheben; P2 = gezielt einplanen.
Soweit angegeben beruhen Befunde auf Codepfad und isolierten Proben,
nicht auf einem neuen vollständigen Browser-/Request-Lauf.

## 1. P1 — Kopierter Share-Link reicht zur destruktiven Rückholung

Stellen:
[CollaborationRestore](../../app/models/discourse_nextcloud_office/collaboration_restore.rb),
Zeilen 21–38;
[AttachmentPromotionService](../../lib/discourse_nextcloud_office/attachment_promotion_service.rb),
71–75;
[CollaborationEndService](../../lib/discourse_nextcloud_office/collaboration_end_service.rb),
174–188;
[Shares](../../lib/discourse_nextcloud_office/shares.rb), 74–93.

`sync_for_post!` erzeugt aus einer passenden URL im Beitrag eine aktive Zeile.
Die Autorisierung prüft den **Beitrag**, nicht die Herkunft der Nextcloud-Datei.
Die Token-Suche prüft nur Dienstkonto, Share-Typ und Dateityp. Eine fehlende
Promotion-Bindung wird anschließend als `source_kind: "template"` behandelt.

Damit kann Nutzer B einen bekannten Dokumentlink von Nutzer A desselben
Dienstkontos in einen eigenen bearbeitbaren Beitrag kopieren und über diesen
Beitrag die Rückholung samt Löschung der Datei anstoßen. Ein öffentlicher
Bearbeitungslink ist keine Zustimmung zur Dateilöschung; das Problem ist
deshalb nicht durch die bewusst fehlende Discourse-ACL für Shares erledigt.

Nachweis: isolierte Probe mit den tatsächlichen Methoden `authorize!`,
`resolve_target!` und `Shares#path_for_token`, synthetischem Post/OCS-Ergebnis
und gestubbter Metadatenabfrage akzeptiert die fremde Datei als Vorlage.
Kein HTTP-Request an Rails oder Nextcloud und keine Löschung ausgeführt.
Der vollständige Zwei-Nutzer-Requesttest steht aus.

Empfehlung: serverseitige Herkunfts-/Verfügungsbindung unabhängig vom bloßen
Linkbesitz nachweisen. Altlinks ohne belastbaren Nachweis nicht automatisch
als löschbare Vorlagen behandeln; dafür eine ausdrücklich bestätigte
Migrations-/Adminregel festlegen. Zwei Nutzer, kopierter Link, fremdes
Dienstkonto-Dokument und mehrere Beiträge mit derselben Datei testen.
Dies berührt Sicherheitsmodell und Altbestand: Scope vor Umsetzung abstimmen.

## 2. P1 — Löschschutz fällt ohne ETag weg; Shares werden vor Konfliktprüfung entfernt

Stellen:
[Webdav](../../lib/discourse_nextcloud_office/webdav.rb), 64–66;
[CollaborationEndService](../../lib/discourse_nextcloud_office/collaboration_end_service.rb),
95–100 und 152–165.

Ein fehlendes Download-ETag wird akzeptiert und `delete!` sendet dann ein
unbedingtes DELETE. `remote_sha256` wird gespeichert, aber nicht als Ersatz
für einen atomaren Änderungsschutz eingesetzt. Wenn nach dem Download eine
neuere Fassung entsteht, fehlt in diesem Fall die zugesagte 412-Sicherung.

Zudem löscht `delete_remote!` zuerst die Shares, erst danach prüft das
Datei-DELETE per `If-Match` auf Änderungen. Bei 412 bleibt die Datei, die
Bearbeitungslinks sind aber bereits entfernt. Dies ist nicht bloß Styling.

Nachweis: tatsächliches `Webdav#delete!` sendet bei `etag: nil` leere
Header an einen synthetischen Client. Tatsächliches `delete_remote!` ruft
Share-Löschung vor einem synthetischen `remote_changed` auf.

Empfehlung: ohne belastbaren Versionsnachweis keine Löschung (fail closed);
Konfliktprüfung und Share-Bereinigung so gestalten, dass ein abgewiesenes
Datei-DELETE nicht vorher fremde/laufende Zusammenarbeit zerstört. Fehlendes,
leeres und veraltetes ETag sowie Reihenfolge der Seiteneffekte testen.

## 3. P1 — Rückholung ist nach Löschfehler nicht über die bestehende UI wiederholbar

Stellen:
[CollaborationEndService](../../lib/discourse_nextcloud_office/collaboration_end_service.rb),
33–36, 125–149 und 260–265;
[End-Dialog](../../assets/javascripts/discourse/components/modal/nextcloud-office-end.gjs),
41–57;
[Serializer](../../plugin.rb), 41–50.

Nach erfolgreicher Revision und fehlgeschlagener Nextcloud-Löschung ist der
Post bereits eine Version weiter. Der Dialog sendet beim Retry trotzdem
`expected_version` und Digest aus der ursprünglichen Inventur. Die erneute
Prüfung vor dem Zustandsautomaten antwortet `post_changed`; der gespeicherte
Zustand `restored` hilft dabei nicht.

Nach Neuladen fehlt außerdem der Menüeintrag, weil das Sichtbarkeitsflag nur
noch nach einer URL in `post.raw` sucht. Im Beitrag steht jetzt der Anhang.

Der vorhandene Requesttest
[`office_collaboration_endings_spec.rb`](../../spec/requests/office_collaboration_endings_spec.rb),
254–283, verwendet für den zweiten Aufruf ein bereits nachgeladenes Postobjekt
und dessen neue Version. Er bildet den unveränderten UI-Payload nicht ab.

Nachweis: die tatsächliche Versions-/Digestprüfung akzeptiert den ursprünglichen
Post und lehnt denselben Payload nach der Rückholrevision mit `post_changed` ab.

Empfehlung: kontrollierten Wiederanlauf des gespeicherten Restschritts anbieten,
ohne allgemeine Konfliktprüfungen aufzuweichen. Offene Bereinigung sichtbar
halten. Browser-/Requesttest mit einmaligem DELETE-Fehler und **unverändertem**
Wiederholungs-Payload; kein zweiter Download/Upload und keine zweite Revision.

## 4. P1 — Neuer Rückhol-Endpunkt umgeht Plugin-Mutationslimits

Stelle:
[OperationsController](../../app/controllers/discourse_nextcloud_office/operations_controller.rb),
8–18 und 109–119.

`create_collaboration_ending` fehlt in `MUTATING_ACTIONS`. Deshalb greifen dort
weder das Plugin-Bodylimit noch Mutationsrate und globale/nutzerbezogene Slots.
Ein Mutex pro Restore-Zeile ersetzt kein Instanzlimit für verschiedene Dateien.
Gemeinsame Auth-/Session-/Konfigurationsprüfungen greifen weiterhin;
dies ist keine Behauptung eines anonymen Endpunkts.

Zusätzlich läuft `sync_for_post!` bei dieser POST-Action vor der
Beitragsautorisierung im Service. Unberechtigte Anfragen können dadurch
Bindungszeilen erzeugen/reaktivieren, obwohl anschließend 404 folgt.

Empfehlung: Rückholung in die vorhandenen Ressourcengrenzen aufnehmen und
Beitragsberechtigung vor jedem Seiteneffekt prüfen. Erschöpfte Slots,
Rate-Limit, Übergröße und Fremdzugriff ohne DB-/Netzwerkänderung testen.
Inventur-GETs separat auf passende Leselimits prüfen.

## 5. P2 — FormKit-Auswahl und angezeigte Dateiendung laufen auseinander

Stelle:
[Promotion-Dialog](../../assets/javascripts/discourse/components/modal/nextcloud-office-promotion.gjs),
29–33 und 142–145.

`selected` liest `this.formData.selector`, FormKit schreibt aber in seinen
eigenen `draftData`-Changeset. Nach Wechsel vom ersten DOCX-Anhang auf einen
XLSX-Anhang bleibt deshalb `.docx` als Suffix sichtbar. Der Server bestimmt
das Format weiterhin aus dem ausgewählten Upload; der Befund betrifft
irreführende Anzeige und möglicherweise den falschen vorgeschlagenen Namen,
nicht eine bewiesene Formatkonvertierung.

Nachweis: isolierte Node-Probe mit tatsächlichem FKFormData-Code des Ziel-Core,
Immer und dem tatsächlichen `selected`-Getter. Auswahl im FormKit-Draft
`second/xlsx`, Getter weiterhin `first/docx`, auch nach `save()`.
Für die Probe wurden nur Imports/Tracking-Dekoratoren zur Ausführung außerhalb
Embers entfernt; dies ersetzt keinen Renderingtest.
Bestehende QUnit-Fixture enthält ausschließlich zwei DOCX-Vorkommen.

Empfehlung: Auswahl/Suffix über die von FormKit bereitgestellten aktuellen
Daten ableiten. Gemischte Formate und Namensänderungen als Renderingtest ergänzen.

## 6. P2 — Dynamische Composer-Menüeinträge bleiben im gecachten Zustand

Stelle:
[Initializer](../../assets/javascripts/discourse/api-initializers/nextcloud-office.js),
49–64.

Die `condition` liest `office.lastResult` bzw. `choices.entries/overflow`.
Core berechnet `popupMenuOptions` aber als klassische Computed Property
mit Composer-Modellabhängigkeiten und wandelt die Funktion beim Setup in
einen booleschen Wert um. Änderungen an diesen Plugin-Services allein
invalidieren den Cache nicht verlässlich. Dadurch können „Letztes
Office-Dokument“ und „Office-Uploads prüfen“ nach dem ersten Ergebnis fehlen,
bis eine relevante Composer-Modelländerung stattfindet.

Dies erklärt den bereits dokumentierten fehlenden Historien-Menüweg;
der bisherige Systemtest umgeht ihn mit direktem `openHistory()`-Serviceaufruf.
Kein neuer vollständiger Browsernachweis in diesem Review.

Empfehlung: einen am Ziel-Core belegten dynamischen Menüweg verwenden oder
den Zugang stabil anbieten und einen leeren Zustand darstellen. Nicht
pauschal interne Core-Caches patchen. Echten Toolbar-Zugang unmittelbar nach
erstem Upload/Ergebnis in beiden Editoren testen.

## 7. P2 — Upload-Inventur im Post-Serializer erzeugt zusätzliche Queries pro Beitrag

Stellen:
[Serializer](../../plugin.rb), 32–39;
[PostAttachmentInventory](../../lib/discourse_nextcloud_office/post_attachment_inventory.rb),
19–20 und 60–66.

Für jeden berechtigten Post wird `entries(post).any?` ausgewertet. Die Inventur
führt jeweils eine eigene Upload-/Referenz-Join-Abfrage aus und erzeugt alle
Vorkommenseinträge. Bei Staff ist das auf vielen Posts einer Topic-Seite möglich.
Das ist ein codebelegtes Query-Wachstum, aber noch keine gemessene
Latenz-/Queryzahl für eine komplette Topic-Antwort.

Empfehlung: Inventur für die Detailansicht behalten, Sichtbarkeitsprüfung über
gebündelt vorgeladene Daten oder einen leichteren zielgenauen Pfad lösen.
Nicht nur `.exists?` auf Uploads wechseln: die tatsächliche Referenz im
Beitragsrohtext muss weiterhin geprüft werden. Query-Count-Regression für
1 gegenüber mehreren Posts sowie unveränderte Berechtigungsflags ergänzen.

## Weitere sinnvolle, aber nachrangige Verbesserungen

- **Accessibility:** dynamisch erzeugte `role="status"`-/Alert-Elemente werden
  bisher nicht über den am Ziel-Core vorhandenen `a11y`-Service angekündigt.
  Den Service für asynchrone Ergebnisse/Fehler gezielt nutzen; sichtbare
  Rückmeldungen behalten, doppelte Ansagen vermeiden und mit Hilfsmitteln prüfen.
  Noch kein nachgewiesenes Screenreader-Versagen.
- **CSS:** die auf unseren Dialog begrenzten FormKit-Width-/Wrapper-Overrides in
  `assets/stylesheets/common/nextcloud-office.scss:13–29` sind keine globale
  Leckage, koppeln aber an Interna. Bei nächster Dialogarbeit native
  `@format`-/Token-Möglichkeiten prüfen. Bestehende Geometrie-Fixes nicht ohne
  Gegenbeweis entfernen; Theme, Dark Mode, lange Namen und 320 px nachtesten.
- **Tests:** rohe Selektoren und wiederholte Geometrieskripte in Systemspecs
  bei betroffener Arbeit in kleine Page Objects/benutzte Messhelfer verlagern.
  Wichtiger als Umbenennungen sind die oben fehlenden Fehlerpfade.
- **Settings:** Secret serverseitig, minimale Clientfreigabe und Laufzeitprüfung
  sind sinnvoll. Admin-Validatoren für URL/Pfad und „Aktivieren nur vollständig
  konfiguriert“ verbessern Fehlernähe, ersetzen aber keine Requestvalidierung.
- **Migrationen:** keine erkennbare destruktive Schemaoperation in den fünf
  gelesenen Migrationen. `ActiveRecord::Migration[8.1]` nicht wegen eines
  `[8.0]`-Skillbeispiels ändern; angewandte Migrationen nicht stilistisch
  umschreiben. Bestehende FK-Cascades vor künftigen Schemaänderungen gegen den
  vorgesehenen Lebenszyklus prüfen, nicht pauschal entfernen.
- Kein pauschaler Wechsel auf TypeScript, `Service::Base`, neue Abstraktionen
  oder flächendeckendes Umsortieren/Entfernen von Kommentaren allein wegen Skills.

## Verifikation und Grenzen

- `bash script/check --fast` erneut erfolgreich: JS/CSS-/Prettier-/Typprüfung,
  RuboCop 63 Dateien, OpenSpec 8/8, Whitespace und Runtime-Paketprüfung.
  Log: `.local/discourse-skills-plugin-review-fast.log` (git-ignoriert).
- Isolierte Node- und Ruby-Proben bestätigen FormKit-Auswahldrift, fehlenden
  If-Match-Header, Share-Löschung vor 412, alte Retry-Version und fehlende
  Herkunftsprüfung an den genannten Methodengrenzen. Externe/DB-Grenzen sind
  synthetisch ersetzt; keine vollständigen Rails- oder Browsertests.
- Lokaler PostgreSQL-Testport 55432 antwortete nicht; auch Redis 56379 war
  nicht erreichbar. Keine Dienste neu gestartet. Backend-, System- und
  QUnit-Suiten wurden nicht erneut ausgeführt. Die grünen statischen Checks
  widerlegen die funktionalen Befunde nicht.
- Keine Plugin-Codeänderungen, produktiven Requests, Migrationen, Commits,
  Pushes oder Deployments. Nur dieser Reviewbericht wurde hinzugefügt.

## Empfohlener nächster Umfang

Zuerst einen klar abgegrenzten Sicherheits-/Recovery-Change für Befunde 1–4
planen, einschließlich Herkunftsregel und Altlink-Verhalten. Danach kleine
UI-Korrekturen für 5–6 samt echten Rendering-/Toolbar-Tests.
Queryoptimierung 7 messen und separat umsetzen. Nachrangige Aufräumarbeiten
nur mit angrenzender fachlicher Arbeit verbinden.
