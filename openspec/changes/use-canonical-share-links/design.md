# Design

## Context

Siehe `proposal.md` für Motivation und Scope. Maßgeblich sind die am 2026-11-12
gemessenen Eigenschaften:

- `https://<host>/s/<token>` liefert `og:title`, `og:description`, `og:image`
  (publicpreview) und landet über `?dir=/&editing=false&openfile=true` auf einer
  Nextcloud-Share-Seite, die die Datei in einem `.office-viewer` öffnet. Beim
  ersten Öffnen pro Browser bestätigt der Gast einmalig einen vorausgefüllten
  Gastnamen; danach startet der Editor ohne weiteren Klick. Die Bearbeitung
  erfolgt wie beim Direktlink über die Bearbeiten-Schaltfläche von Collabora.
- `https://<host>/index.php/apps/richdocuments/public?shareToken=<token>`
  liefert kein einziges `og:`-Tag; Discourses eingebaute Onebox kann daraus keine
  Vorschau bauen. Genau dafür existiert die plugin-eigene Engine.
- Discourses Onebox erzeugt für die Share-URL bereits heute Bilder und
  Dateinamen; die eigenen Karten brauchten zusätzlich einen Float-Fix, weil
  `aspect-image` nur die Box begrenzt.

Erkennung: `OfficeUrl` akzeptiert beide Formen (`DIRECT_PATH` und `SHARE_PATH`),
`CollaborationRestore` bindet pro Beitrag und `url_digest = SHA256(url)`.

## Goals / Non-Goals

**Goals:**
- Eine einzige erzeugte Linkform, dargestellt von Discourses eigener Onebox.
- Keine plugin-eigene Vorschau mehr: Engine, Specs und Onebox-CSS entfallen.
- Bestehende Beiträge und Rückholbindungen ohne Zustandsverlust überführen.

**Non-Goals:**
- UUID-Präfix aus Nextcloud-Dateinamen entfernen (bewusst vertagt).
- Bestehende Nextcloud-Dateien umbenennen.
- Zusätzliche Metadaten (Dateityp, Größe) in der Vorschau.
- Änderungen an Promotion-Bindungen; sie hängen an Upload und Referenzselektor.

## Decisions

**Kanonische URL an der Erzeugungsstelle.** `Shares#public_office_url` ist die
einzige Stelle, die Links baut; geschützte Shares nutzen bereits `share["url"]`
und sind damit schon kanonisch. Alternative: Linkform im Composer wählen – hätte
zwei Codepfade und inkonsistente Beiträge erzeugt, verworfen.

**Engine ersatzlos entfernen.** Alternative: Engine als Fallback für
Altdirektlinks behalten. Verworfen, weil Rückholung und Promotion unabhängig von
der Vorschau funktionieren und die Migration im selben Release läuft; ein
Fallback würde die Kopplung an interne Discourse-Mechanik dauerhaft
aufrechterhalten.

**Migration über `update_columns`, nicht `post.update!`.** Ein normales Speichern
löst `:post_edited` aus, ruft `sync_for_post!` und würde alte Bindungen auf
`detached` setzen sowie neue als `active`/`unknown` anlegen – beendete
Kollaborationen würden reaktiviert. Stattdessen: Rohtext direkt schreiben,
Restore-Zeile in place umschreiben, danach Onebox-Cache verwerfen und neu backen.

**Digest in place umschreiben.** Neuer Digest ist `SHA256(kanonische URL)`, neu
verschlüsselte URL wird mitgeschrieben. Existiert für denselben Beitrag bereits
eine Bindung mit dem neuen Digest, gewinnt diese Zielzeile und die
Direktlink-Zeile wird `detached`; damit bleibt das Ergebnis identisch zu dem, was
`sync_for_post!` erzeugt hätte. Kein Nextcloud-Aufruf nötig – der Token steckt
bereits in der URL.

**Reihenfolge im Release.** Linkform und Engine-Entfernung werden zusammen
ausgeliefert, die Migration läuft unmittelbar danach. Solange sie nicht lief,
verlieren Altdirektlinks nur ihre Vorschau; Beenden, Überführen und Anzeige
bleiben funktionsfähig.

## Risks / Trade-offs

- Sichtbare Share-Seite vor dem Editor → in der Spec ausdrücklich erlaubt, vom
  Nutzer bestätigt.
- Einmalige Gastnamen-Bestätigung pro Browser → am 2026-11-12 gemessen; der Name
  ist vorausgefüllt, danach öffnen weitere Links ohne Rückfrage. Kein
  Plugin-Eingriff, sondern Verhalten der Nextcloud-Share-Seite.
- UUID-Präfix in Vorschau und Share-Seite → akzeptiert; separate spätere
  Entscheidung.
- Onebox-Cache behält alte Karten → alte und neue URL invalidieren, Beitrag neu
  backen.
- Migration über viele Beiträge → nur Beiträge mit Direktlink, Batch-Verarbeitung
  mit Fortschrittsprotokoll, wiederholbar.
- Verlust des Geometrie-Regressionstests für eigene Karten → entfällt mit dem
  CSS; Kartenlayout ist danach Core-Verantwortung.
- Rückweg: die vorherige Plugin-Version erkennt beide URL-Formen, bereits
  migrierte Beiträge bleiben also nach einem Rollback bedienbar.

## Migration Plan

1. Linkform in `public_office_url` umstellen, Tests anpassen.
2. Engine-Registrierung, Engine-Datei, Engine-Spec und Onebox-CSS entfernen.
3. Datenmigration ausführen: betroffene Beiträge finden, Rohtext ersetzen,
   Restore-Zeilen umschreiben, Onebox-Cache invalidieren, neu backen.
4. Healthcheck und Stichprobe: ein migrierter Beitrag zeigt Vorschau und bietet
   „Bearbeitung beenden“ genau dann, wenn er es vorher tat.
5. Deployment nur auf der Testinstanz und nur nach ausdrücklicher Freigabe;
   vorherige Runtime bleibt als Backup erhalten.

## Open Questions

Keine offenen Fragen, die Spec, Ansatz oder Aufgabenliste ändern würden.
