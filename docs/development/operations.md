# Betrieb: Discourse Nextcloud Office

Dieses Runbook beschreibt die Einrichtung für eine eigene Testinstanz. Die
[englische Funktionsanleitung](../review/functional-guide.md) enthält die
vollständigen Klickstrecken und Einstellungen.

## Voraussetzungen und Installation

- Discourse 2026.10.0, lokal geprüft gegen
  `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`. Andere Versionen vor Nutzung prüfen.
- Nextcloud mit WebDAV, OCS v2 und aktiviertem Nextcloud Office mit Collabora.
  Discourse erreicht Nextcloud per HTTPS mit gültiger Zertifikatskette.
- Ein Nextcloud-Dienstkonto mit Schreibrecht auf den bereits bestehenden
  Zielordner und einem eigenen App-Passwort. Der Betrieb speichert das
  App-Passwort nur in der serverseitigen Discourse-Site-Einstellung.
- Office-Dateiendungen in `authorized_extensions` zulassen. Bei einem privaten
  Nextcloud-Ziel den einzelnen Host bei Bedarf in `allowed_internal_hosts`
  eintragen. Der allgemeine Schutz für ausgehende Verbindungen bleibt aktiv.

1. Discourse sichern. Den gewünschten, geprüften Plugin-Commit auswählen und
   das Plugin über den für die Instanz unterstützten Plugin-Installationsweg
   in `plugins/discourse-nextcloud-office` einrichten.
2. Alternativ `bash script/test-package-plugin` ausführen und das dadurch
   erzeugte Laufzeitarchiv `dist/discourse-nextcloud-office-<version>.tar.gz`
   verwenden. Anschließend den normalen Discourse-Rebuild und die additiven
   Datenbankmigrationen des Hosting-Setups durchführen.
3. In **Admin → Site settings → Plugins** nach `nextcloud_office` suchen.
   Basis-URL (z. B. `https://cloud.example.com`), Dienstkonto, App-Passwort,
   Zielordner und Dateilimit setzen. Erst danach `nextcloud_office_enabled`
   einschalten. Der Proxy muss das konfigurierte Dateilimit plus Multipart-
   Overhead sowie das Budget laufender Office-Anfragen zulassen.
4. Für die optionale Kategorie-Beschränkung zuerst die native Gruppenmoderation
   einschalten und die Moderationsgruppen pro Kategorie zuweisen. Danach
   `nextcloud_office_category_moderators_only` einschalten. Das ändert keine
   bestehenden Shares. In einem neuen Thema bleibt der normale Upload erhalten.

## Abnahme auf einer Testinstanz

Nur synthetische Dateien und dedizierte Testkonten verwenden. Die
[Abnahmematrix](acceptance-matrix.md) trennt automatisierte und offene Prüfungen.
Für einen durchgängigen Test in beiden Composer-Editoren:

1. Word, Excel und PowerPoint je aus Vorlage erstellen, Links öffnen und eine
   Änderung in Collabora speichern; anschließend die gespeicherte Fassung erneut
   öffnen. Zwei gleiche Dateinamen müssen getrennte Dateien/Links erzeugen.
2. Eine Office-Datei regulär anhängen, einmal im Forum belassen und einmal
   explizit nach Nextcloud kopieren. Passwortschutz und Neustart einer
   unbestätigten Anfrage mit demselben Vorgang prüfen.
3. In einem veröffentlichten Beitrag genau eine von mehreren Referenzen
   umwandeln. Einen ungeschützten Office-Link anschließend als neuen
   Discourse-Anhang übernehmen und prüfen, dass Datei und Freigabe in
   Nextcloud bestehen bleiben. Ein geschützter Link muss beim Import
   kontrolliert abgewiesen werden.
4. Den Beschränkungsschalter mit einem Kategorie-Mod, einem Admin und einem
   regulären Autor prüfen. Die normalen Discourse-Anhänge müssen weiterhin
   möglich sein. Konfigurations-, Fehler-, Fokus- und Mobilfälle getrennt
   dokumentieren.

## Unbestätigter Vorgang und Rückweg

Einen unbestätigten Vorgang mit denselben Eingaben wiederholen. Keine neue
Operation starten, nur weil die Antwort fehlt. Bei anhaltendem Konflikt
nutzergebundenen Status, Korrelations-ID und das lokale Vorgangsjournal
auswerten. Vor manueller Bereinigung eine etwaige Datei und Freigabe in
Nextcloud mit dem eindeutig zugeordneten Vorgang abgleichen. Antworten und
Diagnoseberichte dürfen keine App-Passwörter, Share-Passwörter oder
Zugriffslinks enthalten.

Bei Problemen `nextcloud_office_enabled` deaktivieren und bei Bedarf den
zuvor gesicherten Runtime-Stand wiederherstellen. Die Deaktivierung löscht
keine Beiträge, Uploads, Nextcloud-Dateien oder Freigaben. Die früheren Theme-
und PHP-Pfade sollten bei einer Umstellung nicht parallel aktiv sein.
