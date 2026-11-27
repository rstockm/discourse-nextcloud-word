# Tasks

## 1. Linkform umstellen

- [x] 1.1 `Shares#public_office_url` erzeugt die kanonische Form `/s/<token>`; bestehende Erwartungen in Unit-, Request- und Systemtests entsprechend anpassen. Prüfung: `bin/rspec` auf `shares_spec`, betroffene Request- und Systemtests.
- [x] 1.2 Regressionstest ergänzen, dass ein von Hand eingefügter Direktlink weiterhin erkannt und gebunden wird. Prüfung: neuer `OfficeUrl`-/Restore-Test grün.
- [x] 1.3 Sicherstellen, dass geschützte Shares unverändert `share["url"]` verwenden. Prüfung: bestehender Passwort-Test bleibt grün.

## 2. Eigene Vorschau entfernen

- [x] 2.1 Engine-Registrierung in `plugin.rb`, `nextcloud_office_onebox.rb` und deren Spec entfernen.
- [x] 2.2 Onebox-Block aus `assets/stylesheets/common/nextcloud-office.scss` samt Float-Korrektur entfernen; `spec/system/office_onebox_layout_spec.rb` löschen.
- [x] 2.3 Nachweis, dass keine Referenzen übrig sind: `grep -rn "onebox\|Onebox" plugin.rb lib app assets spec` ohne Treffer außer unveränderten Core-Begriffen.

## 3. Bestehende Beiträge migrieren

- [x] 3.1 Idempotente Migration schreiben: Beiträge mit Direktlink finden, Rohtext per `update_columns` ersetzen, Restore-Zeile in place umschreiben (neuer Digest, neue verschlüsselte URL), Onebox-Cache für alte und neue URL verwerfen, Beitrag neu backen. Fortschritt protokollieren, Stapelverarbeitung.
- [x] 3.2 Kollisionsfall behandeln: existiert die Bindung mit dem neuen Digest bereits, gewinnt sie und die Direktlink-Zeile wird `detached`.
- [x] 3.3 Tests mit Fixtures: aktive Bindung, bereits beendete Bindung, gemischte Formen im selben Beitrag, Kollision, zweiter Lauf ohne Änderung.
- [x] 3.4 Trockenlauf und zweifacher echter Lauf gegen die Zieldatenbank (bei Deployment, Task 6.1); Zustände und Zielpfade vorher/nachher vergleichen.

## 4. Verhalten belegen

- [x] 4.1 Vorschau-Nachweis ohne Plugin-Engine. Planabweichung: Core-Oneboxen lassen sich im Plugin-Testlauf nicht verlässlich isoliert stubben, deshalb keine simulierte Erfolgsmeldung. Stattdessen live nach dem Deployment: ein migrierter Beitrag zeigt Dateiname und Vorschaubild, Linkziel bleibt kanonisch.
- [x] 4.2 Systemtest: Beitrag mit kanonischem Link bietet „Bearbeitung beenden“ genau dann, wenn die Bindung aktiv ist.
- [x] 4.3 Vollchecks: `bash script/check`, `openspec validate use-canonical-share-links --strict`, `git diff --check`.

## 5. Dokumentation

- [x] 5.1 `docs/development/operations.md` und `docs/development/verification.md` auf die kanonische Linkform, den Migrationsablauf und den Rückweg aktualisieren; Engine-Kapitel ersetzen statt ergänzen.
- [x] 5.2 ADR `docs/adr/0006-canonical-share-links.md` als `proposed` anlegen (Entscheidung, Alternativen, Konsequenzen inklusive UUID-Präfix und Share-Seite); mit ADR 0004/0005 verlinken.
- [ ] 5.3 Beim späteren Archivieren von `migrate-office-integration-to-plugin` dessen Anforderung „Direkte Office-Öffnung ohne Dateilisten-Zwischenschritt“ durch die neue Vorgabe ersetzen und die Ablösung dokumentieren.

## 6. Deployment (freigabepflichtig)

- [x] 6.1 Deployment auf die Testinstanz nur nach ausdrücklicher Freigabe: Runtime sichern, Paket mit Hash prüfen, Migration ausführen, Healthcheck, Stichprobe an einem migrierten Beitrag. Erledigt am 2026-11-12; Hashes und Stichprobe in `docs/development/operations.md`.
