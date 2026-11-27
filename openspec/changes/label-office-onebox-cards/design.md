# Design

## Context

Geprüft gegen Discourse 2026.10.0 (lokaler Core `05445c3bf9`, 2026-10-27):

- `api.decorateCookedElement(callback, opts)` ist die öffentliche
  Erweiterungs-API; der Callback erhält das gerenderte Beitragselement.
- `lib/onebox/templates/_layout.mustache` erzeugt
  `aside.onebox.allowlistedgeneric[data-onebox-src]` mit `header.source a`,
  `img.site-icon` und `article.onebox-body`; `allowlistedgeneric.mustache`
  liefert `h3 a` und das Beschreibungs-`p`.
- `allowlisted_generic_onebox.rb` setzt `domain` auf `og:site_name`; damit
  erscheint „Nextcloud“ als Quelle.
- Die Nextcloud-Datei heißt `<uuid>-<originalname>`; die UUID stammt aus
  `Webdav#path` (`SecureRandom.uuid`).
- `nextcloud_office_base_url` ist derzeit nicht `client: true`.

## Goals / Non-Goals

**Goals:**
- Texte im Plugin und über „Anpassen → Text“ überschreibbar machen.
- UUID nur in der Anzeige ausblenden.
- Fremde Oneboxen unangetastet lassen; Fehler dürfen das Rendern nicht stören.

**Non-Goals:**
- E-Mail, API, RSS oder Crawler umschreiben (serverseitig gecachtes
  `post.cooked`).
- Dateinamen in Nextcloud ändern oder die UUID entfernen (Variante C bleibt
  vertagt).
- Icon oder Vorschaubild ersetzen.
- Composer-Vorschau gesondert behandeln; sie nutzt dieselbe Cooked-Pipeline und
  wird bei der Live-Prüfung kontrolliert.

## Decisions

**Decorator statt serverseitiger Cooked-Manipulation.** Serverseitiges
Umschreiben würde Cache-Invalidierung, Rebake und alle Ausgabekanäle berühren
und die Kopplung an Discourse-Interna erhöhen. Der Decorator nutzt eine
öffentliche API, ist billig umkehrbar und ändert keine Daten. Alternative:
eigene Onebox-Engine – bereits verworfen, weil die kanonische URL die Metadaten
selbst liefert.

**Texte als Client-Locale-Keys, Vorgabe leer.** `nextcloud_office.onebox.*`
erscheint in der Standard-Site-Text-Suche und ist sprachweise überschreibbar.
Leer heißt „Nextcloud-Text anzeigen“ und ist gleichzeitig der Ausschalter. Eine
Site-Setting-Lösung wäre nicht übersetzbar und widerspräche der Anforderung.
Hinweis: Der leere Wert muss als `""` in YAML stehen, nicht als `key:`, sonst
entsteht `nil` und der Schlüssel gilt als fehlend.

**Keine zusätzlichen Plugin-Settings (2026-11-12 erneut entschieden).** Zwei
Textfelder in der Plugin-Konfiguration wären bequem, sind aber einsprachig,
kennen weder Zurücksetzen noch Original-Vergleich und würden eine zweite Quelle
mit Vorrangregel schaffen. Für die Overlay-Texte wurde dieser Weg bereits am
2026-11-11 gebaut und bewusst zurückgenommen.

**`nextcloud_office_base_url` client-seitig exponieren.** Der Decorator muss
den eigenen Origin kennen, sonst würde jede `/s/<token>`-Karte fremder Dienste
umetikettiert. Der Hostname ist kein Geheimnis und steht bereits in jedem
Share-Link. Alternative: eigenes Client-Setting – doppelte Konfiguration mit
Drift-Risiko; verworfen.

**Erkennung eng halten.** Nur `aside.onebox.allowlistedgeneric`, deren
`data-onebox-src` denselben Origin wie `nextcloud_office_base_url` hat und deren
Pfad der plugin-eigenen Form `/s/<token>` bzw. `/index.php/s/<token>` entspricht.
Query, Fragment und Zugangsdaten im Link schließen die Dekoration aus. Ist die
Base-URL leer, wird nichts dekoriert.

**UUID-Regel.** Nur ein vollständiger UUID-Präfix
(`8-4-4-4-12`, hexadezimal, mit Bindestrich) wird entfernt, und nur wenn ein
nicht-leerer Anzeigename übrig bleibt. Ein Dateiname ohne Präfix bleibt
unverändert.

**Fail-open und idempotent.** Keine Ausnahme verlässt den Decorator, fehlende
Zielelemente werden übersprungen, und eine Markerklasse verhindert doppelte
Anwendung bei Stream-Rerender. Texte werden ausschließlich per `textContent`
gesetzt; Attribute und Linkziele bleiben unberührt.

## Risks / Trade-offs

- Nur Browser: Benachrichtigungs-Mails und API-Antworten zeigen weiter
  Nextcloud-Texte und UUID. Bewusst akzeptiert; die saubere Alternative wäre
  serverseitig oder ein Dateiname ohne UUID.
- Ein Nutzer könnte einen echten Dateinamen mit UUID-artigem Präfix haben; dann
  wird ein Segment ausgeblendet. Praktisch ausgeschlossen, weil das Plugin
  selbst genau einen Präfix erzeugt.
- `client: true` vergrößert das öffentliche Site-Setting-Payload um einen
  Hostnamen. Kein Sicherheitsgewinn für Angreifer, da Links öffentlich sind.

## Migration / Rollout / Rollback

Keine Migration. Rollout als normales Plugin-Deployment mit Neustart; die
Settings-Änderung greift mit dem neuen Code. Rückweg: vorheriges Plugin-Paket
zurückspielen oder die beiden Texte leeren; es entstehen keine Datenänderungen.
