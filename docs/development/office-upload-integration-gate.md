# Upload-Zielwahl: Sicherheitsgate, 2026-11-10

## Aktualisierung: vollständig nachgelagerte Variante B

Der Nutzer hat den Ansatz mit wartendem Resolver verworfen und die lokale
Plugin-only-Umsetzung mit vollständig abgeschlossenem nativem Upload
bestätigt. Der ursprüngliche Befund unten bleibt unverändert gültig, wird
aber vom neuen Ablauf nicht mehr ausgelöst.

Neue Bausteine: `OfficeUploadObserver` über die öffentliche
`UploadPreProcessorPlugin`-Schnittstelle beobachtet nur native Ereignisse;
er gibt die Vorverarbeitung sofort frei. Er bindet das konkrete Antwortobjekt
an das ursprüngliche Composer-Modell und den Draft-Key. Erst die native
`upload-success`-Abschlussmeldung nach der Anhangseinfügung erzeugt eine
separate Referenzbindung. Kein eigener Markdown-Resolver wartet auf den Dialog.

`OfficeUploadReference` identifiziert die tatsächlich neu eingefügte Referenz
am begrenzten Textdelta und dem nativen Upload-Markdown, nicht allein anhand
des Dateinamens. Der separate Austausch prüft Modell, Draft-Key, erwarteten
Text und Zielbereich unmittelbar vor `composer:replace-text`. Die native
API ersetzt genau das ausgewählte Vorkommen und übernimmt die interne
Rich-Text-Serialisierung; keine eigene DOM-/Controller-Manipulation.
Bekannte native Einfügungen und eigene Ersetzungen können weitere eindeutige
Referenzbindungen aktualisieren. Andere Änderungen führen zum Konflikt.

Neue fokussierte Integration:
`test/javascripts/integration/office-upload-completion-test.gjs`, echte
`DEditor`-Instanzen mit nativer Uploadpipeline, echte Markdown-/ProseMirror-
Ersetzung und synthetische HTTP-Antworten. **12 Tests bestanden**: beide
Editoren, vollständiger Abschluss/kein Busy-Zustand vor Entscheidung,
Duplikatvorkommen, gleiche Namen/IDs, verspätete Entscheidung, entfernte
Referenz, Wechsel während verzögerter Uploadantwort, weitere Resolver und
native Format-Ablehnung. Dieser Nachweis betrifft die Integrationsbausteine;
Produktdialog, Backend-Transfer und veröffentlichte Beiträge folgen noch.

```sh
OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES TEST_SERVER_PORT=56381 OFFICE_TEST_PLUGIN=1 \
  bash script/local-core bin/qunit --standalone --target discourse-nextcloud-office \
  --filter 'Completed native upload' --parallel 1
```

## Historischer Befund: wartender Resolver

Change: [choose-office-upload-destination](../../openspec/changes/choose-office-upload-destination/proposal.md).
Vor der Umplanung war die lokale MVP-Implementierung an Aufgabe 1.1
angehalten. Keine Core-/Serveränderung oder Deployment wurde dafür vorgenommen.
Die bestehenden automatischen Uploads waren noch nicht umgestellt.

## Nachgewiesener Befund

Quelle: offizielles `frontend/discourse/app/lib/uppy/composer-upload.js` am
Ziel-Core `05445c3bf999c5502ccbe1e13539a15e88d9c9a9` (Discourse 2026.10.0)
und aktuelles `main`, erneut am 2026-11-10 abgerufen. Nach `await` auf den
Upload-Markdown-Resolver wird die dann aktuelle `textManipulation` verwendet.
Es gibt dort keine erneute Prüfung der Uploadinstanz-/Editoridentität. Der
Resolver erhält nur das Upload-Ergebnis, keinen ursprünglichen Entwurfs-
oder Platzhalterkontext. Eine Lifecycle-/Preprocessor-Anbindung allein kann
die anschließende native Fortsetzung nicht sicher verwerfen.

Der neue Test
`test/javascripts/unit/office-upload-gate-test.js` benutzt den tatsächlichen
Core-Uploader mit nativen synthetischen Upload-Anfragen und verzögerten
Resolvern. Die Editorgrenze ist bewusst ein kleiner Testadapter, der die
native Platzhaltersemantik „nur vorhandene Datei-ID ersetzen“ abbildet.
Dies ist noch kein UI-Nachweis mit beiden echten Editoren.

Reproduktion:

1. Native Datei `Same.docx` hochladen; der Resolver wartet wie auf einen Dialog.
2. Composer-Modell wechseln, denselben Uploader über dessen `setup`-Lifecycle
   neu aufbauen und eine neue Editorgrenze anbinden.
3. Dieselbe Datei erneut hochladen. Beide Anfragen liefern dieselbe
   deduplizierte Upload-ID; auch die nativen Datei-/Platzhalter-IDs stimmen überein.
4. Zuerst den alten Resolver mit einer synthetischen Office-URL abschließen.
5. Die native Fortsetzung schreibt die alte URL in den neuen Editorplatzhalter.

Damit ist die geforderte Entwurfsisolation an dieser erlaubten
Uploader-Lifecycle-Grenze nicht gewährleistet. Es wird nicht behauptet, dass
diese Sequenz bereits über sämtliche echten Composer-UI-Aktionen reproduziert
wurde oder dass der MVP-Sicherheitstest bestanden ist.

## Tatsächlich ausgeführte Prüfungen

```sh
OFFICE_TEST_PLUGIN=1 bash script/local-core bin/lint --fix \
  plugins/discourse-nextcloud-office/test/javascripts/unit/office-upload-gate-test.js
OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES TEST_SERVER_PORT=56381 OFFICE_TEST_PLUGIN=1 \
  bash script/local-core bin/qunit --standalone --target discourse-nextcloud-office \
  --filter 'Native upload integration gate' --parallel 1
OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES TEST_SERVER_PORT=56381 OFFICE_TEST_PLUGIN=1 \
  bash script/local-core bin/qunit --standalone --target discourse-nextcloud-office --parallel 1
```

- Native gezielte Prettier-/ESLint-Prüfung: grün.
- Zwei Charakterisierungstests: grün, **belegen den Fehler**, nicht dessen Behebung.
- Gesamte Plugin-QUnit-Suite: 18 Tests, 18 bestanden, keine Deprecations.
- Backend-/System-/Geometrietests nicht erneut ausgeführt; keine Backend-/UI-
  Implementierung dieses Changes vorhanden.

## Nötige gesonderte Entscheidung

Empfohlene begrenzte Core-Schnittstellenergänzung:

- Zweiten, rückwärtskompatiblen Resolver-Kontext mit ursprünglicher
  Datei-/Entwurfsidentität und prüfbarer Gültigkeit bereitstellen.
- Nach dem asynchronen Resolver und vor späteren Callback-Mutationen die
  ursprüngliche Uploadgeneration, Editor-/Entwurfsbindung und noch bestehende
  Platzhalteridentität prüfen; veraltete Fortsetzungen dürfen weder eine neue
  Ersetzung ausführen noch einen neuen Uploadbatch zurücksetzen.
- Danach das Plugin-Gate mit echten Markdown-/Rich-Text-Editoren und entfernten
  Platzhaltern, Wechseln sowie gleichen Namen/IDs ergänzen und erneut ausführen.

Das wäre eine neue Core-Änderung mit eigener lokaler Test- und späterer
Ausroll-/Updateverantwortung. Sie wurde **noch nicht** vorgenommen. Alternativ
müsste der Uploadablauf neu abgestimmt werden; keine private Controller-/DOM-
Umgehung, absichtlich nie aufgelöste Promise oder unbemerkte Einschränkung der
Spec-Anforderungen verwenden.
