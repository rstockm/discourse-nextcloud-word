# Spec Delta

## ADDED Requirements

### Requirement: Kanonische Share-Links als Dokumentziel
Neu erzeugte Dokumentergebnisse SHALL als kanonische Nextcloud-Share-URL
(`/s/<token>`) in den Beitrag eingefügt werden, nicht als Editor-Direktlink.
Bestehende Beiträge und bereits geteilte Links MUST gültig bleiben. Diese
Anforderung löst die frühere Vorgabe eines Direktlinks ohne Dateilisten-Schritt
ab.

#### Scenario: Dokument aus Vorlage
- **WHEN** ein angemeldeter Nutzer ein neues Dokument aus einer Vorlage erzeugt
- **THEN** enthält der Entwurf eine kanonische Share-URL auf genau diese Datei
- **AND** keine Editor-Direktlink-URL

#### Scenario: Überführter Anhang und Upload-Ergebnis
- **WHEN** ein Ergebnis aus einem überführten Anhang oder einem nativen Upload eingefügt wird
- **THEN** verwendet der eingefügte Link dieselbe kanonische Form

#### Scenario: Passwortgeschützter Share
- **WHEN** ein Ergebnis mit Share-Passwort erzeugt wird
- **THEN** entspricht der eingefügte Link der kanonischen Nextcloud-Share-URL
- **AND** bleibt der Passwortabruf von Nextcloud unverändert

#### Scenario: Bestehender Direktlink bleibt gültig
- **WHEN** ein Beitrag noch einen Editor-Direktlink enthält
- **THEN** bleibt dieser Link aufrufbar und wird weiterhin als Dokumentreferenz erkannt

### Requirement: Öffnen mit einmaliger Gastnamen-Bestätigung
Ein kanonischer Dokumentlink SHALL die Datei nach höchstens einer einmaligen,
vorausgefüllten Gastnamen-Bestätigung pro Browser automatisch im Editor öffnen.
Ein kurzer Aufenthalt auf der Nextcloud-Share-Seite vor dem Start des Editors ist
ausdrücklich zulässig. Die Bearbeitung selbst erfolgt wie beim Direktlink über
die Bearbeiten-Schaltfläche von Collabora.

#### Scenario: Gast öffnet ein Dokument zum ersten Mal
- **WHEN** ein Gast einen kanonischen Link zum ersten Mal in einem Browser öffnet
- **THEN** erscheint die Nextcloud-Share-Seite mit dem Dateieintrag
- **AND** kann Nextcloud einen vorausgefüllten Gastnamen bestätigen lassen
- **AND** öffnet sich der Editor für genau diese Datei danach automatisch

#### Scenario: Weitere Dokumente im selben Browser
- **WHEN** derselbe Gast danach einen weiteren kanonischen Link öffnet
- **THEN** entfällt die Gastnamen-Bestätigung
- **AND** öffnet sich der Editor ohne weiteren Klick

### Requirement: Vorschau ausschließlich durch Discourse
Das Plugin MUST NOT eine eigene Vorschau-Erzeugung für Dokumentlinks
bereitstellen. Vorschau, Titel und Beschreibung SHALL aus Discourses eingebauter
Onebox und den Metadaten der kanonischen Share-Seite folgen.

#### Scenario: Vorschau beim Einfügen
- **WHEN** ein kanonischer Link in einem Beitrag gebacken wird
- **THEN** zeigt die Karte den Nextcloud-Dateinamen und – sofern verfügbar – das Vorschaubild
- **AND** ist das Linkziel unverändert die kanonische Share-URL

#### Scenario: Keine Vorschau verfügbar
- **WHEN** Nextcloud kein Vorschaubild liefert
- **THEN** erscheint die Karte ohne Bild
- **AND** bleibt der Link nutzbar und der Dateiname sichtbar

#### Scenario: Mehrere Dokumente in einem Beitrag
- **WHEN** ein Beitrag mehrere kanonische Links enthält
- **THEN** erhält jede URL ihre eigene Karte
- **AND** überlappen Karten und folgender Text einander nicht
