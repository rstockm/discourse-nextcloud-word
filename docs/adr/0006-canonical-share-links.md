# 0006: Kanonische Share-Links statt Editor-Direktlinks

- Status: proposed
- Datum: 2026-11-12
- Entscheidungsträger: noch nicht bestätigt
- Freigabegrenze: Variante B (kanonisch, UUID-Präfix bleibt) vom Nutzer am
  2026-11-12 für die Umsetzung freigegeben; dieser ADR ist noch keine bestätigte
  Architekturentscheidung.

## Kontext und Problem

Der richdocuments-Direktlink (`/index.php/apps/richdocuments/public?shareToken=…`)
liefert keine OpenGraph-Daten. Deshalb existierte eine plugin-eigene Onebox-Engine
mit eigenem CSS, das zusätzlich einen Float-Fehler in Discourses
`aspect-image`-Wrapper korrigieren musste. Die kanonische Share-URL
(`/s/<token>`) liefert Titel, Beschreibung und Vorschaubild und öffnet die Datei
über `?openfile=true` automatisch im Editor. Beim ersten Öffnen pro Browser
bestätigt der Gast einmalig einen vorausgefüllten Gastnamen; danach startet der
Editor ohne weiteren Klick. Die Engine war damit eine Kompensation einer eigenen
Entscheidung, keine fehlende Discourse-Funktion.

## Betrachtete Optionen

- **Direktlink plus eigene Engine (Status quo):** sofortiger Editor, sauberer
  Dateiname ohne UUID-Präfix. Preis: eigener Vorschau-Code und Kopplung an
  interne Discourse-Mechanik (`aspect-image`, Engine-Registrierung).
- **Kanonische Share-Links (gewählt):** Vorschau, Layout und Sprache kommen von
  Discourse; das Plugin liefert nur noch URLs. Preis: kurzes Aufblitzen der
  Nextcloud-Share-Seite, einmalige Gastnamen-Bestätigung pro Browser und
  sichtbarer UUID-Präfix im Dateinamen.
- **Kanonisch mit UUID im Ordner statt im Dateinamen:** behebt den Präfix, ändert
  aber WebDAV-Pfade, Restore-Ziele und bestehende Dateien. Vertagt, nicht Teil
  dieser Entscheidung.

## Entscheidung und Begründung

Neue Ergebnisse werden als kanonischer Share-Link eingefügt. Die eigene
Onebox-Engine, ihre Specs und das Onebox-CSS entfallen. Bestehende
Direktlink-Beiträge werden migriert; das Plugin erkennt weiterhin beide
URL-Formen, damit Altdirektlinks und ein Rollback funktionieren.

Begründung: Die Vorschau ist damit Core-Verantwortung statt Plugin-Verantwortung.
Die Zahl eigener Eingriffe in Discourse-Interna sinkt, und die bereits
bestehende Anforderung „Vorschau Discourse überlassen“ gilt wieder. Der
Zwischenschritt auf der Share-Seite kostet beim ersten Link pro Browser eine
Bestätigung des vorausgefüllten Gastnamens, danach nur rund eine Sekunde
Anzeige.

## Konsequenzen

Positiv: weniger eigener Code, keine Pflege von Vorschau-Markup, automatische
Unterstützung künftiger Core-Änderungen, mehrsprachige Metadaten von Nextcloud.

Negativ: Der UUID-Präfix ist in Vorschau, Share-Seite und Editor-Titel sichtbar.
Die Share-Seite erscheint kurz vor dem Editor; beim ersten Link pro Browser ist
eine Gastnamen-Bestätigung nötig. Die Darstellung der Karte liegt nicht mehr in
Plugin-Hand.

## Überprüfung

- Neue Ergebnisse enthalten `/s/<token>`, keine Editor-URL.
- Discourses Onebox zeigt Dateiname und Vorschaubild ohne Plugin-Beteiligung.
- Der erste kanonische Link pro Browser fragt einmalig nach dem vorausgefüllten
  Gastnamen; weitere Links öffnen den Editor ohne Rückfrage.
- Migration erhält aktive Bindungen und reaktiviert beendete nicht.
- Ein Rollback auf die vorherige Plugin-Version bleibt bedienbar.

Verwandt: [0004](0004-attachment-promotion-binding.md),
[0005](0005-collaboration-restore-lifecycle.md), Change
`use-canonical-share-links`.
