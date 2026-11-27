# Verifikation: Discourse Nextcloud Office

Der vollständige lokale Einstieg ist `bash script/check`; `--fast` führt
Lint und Typprüfung, RuboCop, strikte OpenSpec-Validierung, Whitespace- und
Paketprüfung durch. Der Vollcheck baut zusätzlich die Plugin-Assets und
führt Backend-RSpec, Chromium-Systemtests und QUnit aus. Die isolierte
Umgebung und Befehle sind in [Lokale Tests](local-tests.md) dokumentiert.

## Blocker für `harden-office-lifecycle-and-ui`: atomarer Löschschutz

Quellprüfung vom 23. November 2026, Nextcloud v35.0.2: Der
[SabreDAV-Server](https://github.com/nextcloud/3rdparty/blob/v35.0.2/sabre/dav/lib/DAV/Server.php#L452-L472)
prüft `If-Match` vor Aufruf des DELETE-Handlers. Der
[Handler](https://github.com/nextcloud/3rdparty/blob/v35.0.2/sabre/dav/lib/DAV/CorePlugin.php#L274-L284)
gibt beim Löschen keinen ETag weiter. Nextclouds
[DAV-LockPlugin](https://github.com/nextcloud/server/blob/v35.0.2/apps/dav/lib/Connector/Sabre/LockPlugin.php#L37-L62)
sperrt an dieser Stelle nur bei PUT. Die
[Dateisystemoperation](https://github.com/nextcloud/server/blob/v35.0.2/lib/private/Files/View.php#L1202-L1235)
erwirbt beim DELETE erst später eine Sperre, ohne den ETag erneut zu prüfen.
Damit ist kein atomisches Löschen genau der übernommenen Version belegt.
Stattdessen übernimmt das Plugin eine Version als neuen Discourse-Anhang und
lässt die Nextcloud-Datei und alle Freigaben unverändert.

## Automatisierte Nachweise

- Ziel-Core: Discourse 2026.10.0, `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`
  lokal und als `core_ref` in der GitHub-Konfiguration.
- Die RSpec-Suite deckt Berechtigungen, Paket- und Requestsicherheit,
  WebDAV/OCS, Wiederholungen, Beitragskonflikte und Vorgangszustände ab.
  Die UI-Suiten prüfen beide Editoren, Auswahl und Abbruch, Fehler und
  Wiederholung sowie Fokus, Tastatur und Dialog-Geometrie im Foundation-Theme
  bei 1440×1000, 1024×900, 768×1024 und 320×800. Nextcloud wird in diesen
  automatisierten Läufen gestubbt.
- Am 23. November bestand der damalige Vollcheck nach Umstellung auf die
  nichtdestruktive Übernahme. Mit der nachfolgenden Kategorie-Beschränkung
  bestanden zunächst Backend, Systemtests und statische Checks; ein
  QUnit-Fall zum Vorlagenmenü einer Antwort war zu diesem Zeitpunkt offen.
- Am 27. November wurde dieser Fehler gezielt reproduziert. Nach
  Invalidierung des Composer-Menücaches bei geänderter Zugriffsfreigabe
  bestanden beide fokussierten QUnit-Fälle für die Kategorie-Beschränkung.
- Review-Branch: **294 Backend-, 39 Chromium-System- und 68 QUnit-Tests**,
  jeweils ohne Fehler. Lint, Typen, RuboCop, OpenSpec strikt (zehn Changes),
  Whitespace, Paketprüfung und Asset-Build bestanden. Der erste
  Wrapper-Lauf erreichte während Backend-RSpec sein Zeitlimit; die drei
  Laufzeitsuiten wurden danach vollständig separat ausgeführt.
- Details zur Szenarioabdeckung stehen in der [Abnahmematrix](acceptance-matrix.md).
  Die englische [technische Referenz](../review/technical-reference.md)
  beschreibt den Stand des veröffentlichten Branches.

## Live-Nachweise und Grenzen

Auf einer getrennten Testinstanz mit synthetischen Dokumenten wurden
WebDAV-/OCS-Smokes für die Formatgruppen, ein DOCX-Speichervorgang in
Collabora mit WebDAV-Rückleseprüfung, native Onebox-Karten und ein öffentlicher
Share-Download mit 303-Weiterleitung nachgewiesen. Ein vollständiger aktueller
Composer-/Import-Rundlauf gegen echte Dienste, browserseitige Passworteingabe,
reale Mobilgeräte, Assistenztechnologien und reale Proxy-/Log-Grenzen sind
damit nicht vollständig abgenommen. Der Quellenvergleich mit Discourse
2026.10.2 ersetzt keinen vollständigen Testlauf gegen diese Version.
