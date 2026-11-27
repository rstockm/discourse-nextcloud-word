# Discourse Nextcloud Office: technical reference

**Review snapshot: 27 November 2026 · Plugin `discourse-nextcloud-office` 0.1.0**

This document describes the Office extension release branch.
The [functional guide](functional-guide.md) describes the
supported user journeys. ToDo Inbox is a separate Discourse theme component;
it and its dedicated system spec are outside the Office plugin's review scope.

## 1. Architecture and runtime boundary

Discourse loads a native Ruby on Rails plugin from `plugin.rb`, using an
isolated Rails engine and Discourse's Ember/Glimmer asset pipeline. The
browser uses the current Discourse session; it never receives the Nextcloud
service credentials. The plugin creates files through Nextcloud WebDAV and
shares them through Nextcloud's OCS Share API. On link open, the browser
goes to Nextcloud, which owns the Collabora integration, authentication,
editing session and saving. The plugin does not embed the editor or implement
a WOPI client or server.

```text
Discourse browser → same-origin Discourse plugin → Nextcloud WebDAV + OCS
Discourse browser → Nextcloud share page → Collabora
Discourse plugin  → public Nextcloud share download → Discourse upload + post revision
```

The declared minimum version in [`plugin.rb`](../../plugin.rb) and the local
test baseline are Discourse `2026.10.0`. The pinned
[Core revision](https://github.com/discourse/discourse/tree/05445c3bf999c5502ccbe1e13539a15e88d9c9a9)
is `05445c3bf999c5502ccbe1e13539a15e88d9c9a9`. A test instance ran Discourse
`2026.10.2`; selected interfaces were compared, rather than re-running the
full suite against that version. The Nextcloud test stack was Nextcloud
`35.0.2`, Nextcloud Office (`richdocuments`) `12.0.1` and Collabora CODE
`26.04.5.2`. These are evidence points, not a claim of compatibility across
all versions or hosting platforms.

### Repository map

| Area | Main components and responsibilities |
| --- | --- |
| Plugin registration | [`plugin.rb`](../../plugin.rb) declares the version and enable flag, registers SCSS, filters sensitive parameters, adds site/post serializer properties and preloads topic data. [`engine.rb`](../../lib/discourse_nextcloud_office/engine.rb) isolates the namespace; [`config/routes.rb`](../../config/routes.rb) mounts it. |
| Browser entry points | [`api-initializers/`](../../assets/javascripts/discourse/api-initializers/) registers Composer popup options and the native upload preprocessor, adds tracked post flags, contributes buttons through the `post-menu-buttons` transformer, and separately decorates cooked Oneboxes. |
| Browser UI and state | [`components/`](../../assets/javascripts/discourse/components/) contains six `.gjs` dialogs (template creation, destination, upload history, latest result, published attachment copy, share import) and two `.gjs` post-action buttons. [`services/`](../../assets/javascripts/discourse/services/) manages requests, draft access, pending creation, latest result and queued upload choices. [`lib/`](../../assets/javascripts/discourse/lib/) contains the upload observer and reference tracker, Composer target binding, filename/Markdown handling, post-action AJAX, error mapping and card labelling. |
| Request handling and policy | [`app/controllers/`](../../app/controllers/discourse_nextcloud_office/) applies authentication, configuration, limits and JSON response handling. `CloudActionPolicy` wraps Core `Guardian`; `PostOperationKey` signs restricted post action keys. `CategoryModeratorsOnlyValidator` enforces the setting prerequisite. Payload classes validate each request shape. |
| File and transport services | [`lib/discourse_nextcloud_office/`](../../lib/discourse_nextcloud_office/) includes `Configuration`, `Limits`, `RateLimits`, `FileName`, `OfficeFormat`, `PackageValidator`, `UploadSource`, `NextcloudClient`, `Webdav`, `Shares`, `OfficeUrl` and `OperationRunner`. |
| Published post services | `PostAttachmentInventory`, `AttachmentPromotionService` and `CollaborationEndService` inventory and revise one post at a time. `CollaborationEndService` is a historical class name: its current mutation is a local import, with no remote deletion or revocation. |
| Persistence | [`app/models/`](../../app/models/discourse_nextcloud_office/) contains `Operation`, `AttachmentPromotion` and `CollaborationRestore`. [`db/migrate/`](../../db/migrate/) creates and extends the three plugin-owned PostgreSQL tables. Core owns posts, upload records, upload references and revision history. Redis supports request limits and distributed locks. |
| Configuration and documents | [`config/settings.yml`](../../config/settings.yml), [`config/locales/`](../../config/locales/), and the three blank Office files under [`templates/`](../../templates/). Site settings and translations use native Discourse admin screens. |
| Development and verification | [`spec/`](../../spec/) for RSpec, [`test/javascripts/`](../../test/javascripts/) for QUnit, [`script/`](../../script/) for the local checks and runtime packaging, [OpenSpec changes](../../openspec/changes/) for behavior and [ADRs](../adr/) for design decisions. |

## 2. Discourse conventions and previous review feedback

| Previous concern | Current implementation and evidence |
| --- | --- |
| Theme component did not follow the Discourse template; a rework was needed | The Office integration now uses the official [Discourse plugin skeleton](https://github.com/discourse/discourse-plugin-skeleton) conventions, including `plugin.rb`, native routes, `config/settings.yml`, locale files, test paths and shared CI. It replaces the former theme/PHP/browser-key route. [Upstream source register](../development/upstream-sources.md) records the skeleton and Core comparisons. See the legacy remnants below. |
| Glimmer component was not in a `.gjs` file | All active Office modals and post-action components are `.gjs` with colocated templates and explicit imports. The latest-result modal uses a template-only component. The UI uses the native modal service, `DModal`, `DButton` and FormKit rather than constructing HTML strings. |
| Large CSS file and `!important` overrides | The [42-line Office stylesheet](../../assets/stylesheets/common/nextcloud-office.scss) is registered by the plugin, scoped to Office dialogs and has no `!important`. It uses Discourse palette, type and spacing variables, a bounded modal width and wrapping form actions. Some selectors still depend on Core modal/FormKit class names; check these on Core upgrades. |
| `pauseNotificationsValue` ignored the user's input | There is no notification-pause feature or `pauseNotificationsValue` in this plugin. The analogous review criterion is that the current forms use the values submitted by FormKit. File name, password, destination, attachment occurrence and link selection travel from the respective submit handler to server validation. **Keep in the forum** returns without a transfer. The server rejects an unexpected destination or file type and checks that the share's returned password marker matches the requested protection. |
| Changes were hard to read; too many comments, in German | Runtime responsibilities are separated into components, services, policy, payloads, transports and models. Code and inline comments are in English by convention; user-facing English and German strings live in locale files. Comments should explain a non-obvious constraint or trade-off, not narrate a method. The project's [Discourse standards](../development/discourse-standards.md) and [frontend conventions](../../vendor/discourse-skills/skills/discourse-frontend-conventions/SKILL.md) describe expectations for private members, grouping, template attribute order and comments. These are review conventions, not a claim of an exhaustive style audit. |
| Broken right padding in the Foundation theme | Chromium system tests select Foundation and measure actual element bounds at `1440×1000`, `1024×900`, `768×1024` and `320×800`. The template, published-attachment and import forms include explicit right-padding checks. The suite also checks overflow and visible controls in the destination and history flows. The history geometry test opens it through the service; it does not prove toolbar discoverability there. |
| Missing tests, linting, CI and licence | RSpec, Chromium system tests and QUnit are present; the local lint stack and official reusable GitHub Actions workflow are configured. The plugin is licensed under [MIT](../../LICENSE). See [verification and release status](#7-verification-and-release-status) for the actual results and remaining gaps. |

The [source register](../development/upstream-sources.md) also identifies the
checked Discourse APIs and source revisions. Namespaced keys under
`js.nextcloud_office` supply browser strings through `discourse-i18n`; server
errors and settings descriptions have their own locale keys. The plugin uses
native Discourse admin text overrides, native form semantics, tooltips and
accessible names for icon-only post actions. The import dialog uses the Core
accessibility service to announce success. These measures and keyboard tests
do not constitute a full assistive-technology accessibility audit.

## 3. Browser integration and post revision flows

- **Create from template.** The Composer initializer opens the format-specific
  dialog. It captures the original Composer model and draft key (and permitted
  target when restricted). The filename input edits the stem and displays a
  fixed suffix. After a confirmed result, `composer:insert-text` inserts the
  standalone share URL in the original draft if it still matches. Otherwise
  the session's latest result exposes the confirmed URL outside the editor.
  On the pinned Core version, the [Composer caches popup conditions](https://github.com/discourse/discourse/blob/05445c3bf999c5502ccbe1e13539a15e88d9c9a9/frontend/discourse/app/services/composer.js#L518-L590). The
  service invalidates that cache when restricted access is cleared or
  confirmed, so the menu reflects the asynchronous permission result.
- **Copy a new upload.** `OfficeUploadObserver` preserves the native upload
  pipeline and associates its actual response object with the originating
  draft. This matters because Discourse can deduplicate files to the same
  upload ID. After Core inserts the attachment, `office-upload-choices`
  serializes up to 32 choices. `OfficeUploadReference` captures the specific
  occurrence and checks the draft and text before safe replacement, with
  separate Markdown and rich-text handling. The transfer request contains a
  Discourse upload ID; the browser does not relay the finished attachment's
  bytes to the plugin. Completed and pending entries are in memory only.
- **Copy a published attachment.** A read-only inventory derives a reference
  selector for each eligible occurrence in the current post. A POST copies
  validated bytes and verifies the new Nextcloud file and share before
  replacing the occurrence. The service rechecks authorization and the
  expected post version and raw-text digest. Core `PostRevisor` records the
  actor and a localized edit reason, using `expected_raw`. A verified copy
  can survive a failed revision and be reused for the same reference.
- **Import a published share.** Inventory reads the post source only. It
  lists recognized same-origin URLs, including supported older direct-editor
  links, without probing their accessibility or proving their provenance.
  The POST fetches the file with anonymous share access and creates a
  regular Discourse upload for the post author through `UploadCreator`.
  Authorization and post version/digest are checked again before revision.
  The revision and completed import state are saved together. A verified
  public-download upload can be reused after a conflict; older uploads
  recorded as having used the service account are not reused. The Nextcloud
  file and its shares are untouched.
- **Visibility and link cards.** Topic preloading batches the attachment
  lookup for Office promotion. Serializers expose only action visibility
  flags, and requests recheck rights. The separate Onebox initializer works
  without requiring the reader to be signed in. It decorates only existing
  native `allowlistedgeneric` cards for recognized Office files from the
  configured origin. It writes text with `textContent`, preserving the link,
  preview image, favicon, Onebox source and post body. It depends on the
  Core card markup and Nextcloud metadata; the plugin has no separate
  preview engine.

## 4. Endpoints, configuration and authorization

All routes are under `/nextcloud-office`. The suffix `.json` may be used.
These are browser-session endpoints; there is no public plugin API.

| Method and path | Input and purpose |
| --- | --- |
| `POST /documents` | `file_type`, `operation_key`, optional `file_name` and `share_password`; create from a bundled DOCX, XLSX or PPTX template. |
| `POST /upload-transfers` | `upload_id`, `destination: "nextcloud"`, file name/type, operation key, optional share password; copy an eligible upload the actor owns or can prove they uploaded. The normal Composer flow uses this route. |
| `POST /transfers` | Multipart file plus name/type, operation key and optional share password. Retained for compatibility and tested; the normal Composer upload no longer uses it. |
| `GET /composer-access` | Returns `{ "allowed": true/false }` for showing the restricted Composer controls. It is not an authorization token. |
| `GET /operations/:operation_key` | Returns the requesting user's completed creation or transfer result. A missing key gives `404`; an unconfirmed operation gives `409`. The latest-result UI instead uses in-memory state. |
| `GET /posts/:post_id/office-attachments` | Eligible attachment occurrences, each with upload ID, filename, type, selector and occurrence number. |
| `POST /posts/:post_id/attachment-promotions` | `upload_id`, `destination: "nextcloud"`, `reference_selector`, expected post version and digest, operation key and optional name/password; copy and revise one reference. |
| `GET /posts/:post_id/office-collaborations` | Recognized Nextcloud URL candidates, their digests and inventory state. |
| `POST /posts/:post_id/office-collaboration-endings` | `url_digest`, expected post version and digest, and operation key; download and import one share. The historical route name does not imply revocation. |

Inventory responses include `post_version` and `raw_digest`. Post mutations
submit `expected_version` and `expected_raw_digest`. In restricted mode both
inventories issue an HMAC-bound operation key for the user, post and action.
Composer permission checks and mutations require exactly one saved `topic_id`
(reply) or `post_id` (edit). The server resolves the saved category, relies on
Core group moderation and native posting permissions, and binds Composer
operation fingerprints to that target. Changing the target therefore cannot
replay a result under the same key. With the policy off, published actions
require author or staff status and native visibility/edit rights; Composer
requests do not require a target ID.

Every endpoint requires an enabled, configured plugin and a signed-in,
active, non-suspended user. Native CSRF protection applies; API and user API
keys are explicitly rejected. Upload-source checks distinguish ownership
and Core deduplication from simply knowing an ID, and apply visibility rules
for protected uploads. `UploadSource` uses the configured Discourse store
for local or remote storage; it never accepts a client-supplied download URL.

The [admin settings table](functional-guide.md#8-configure-and-administer-the-plugin)
lists all seven settings and defaults. Only enablement and the category
restriction are client site settings. The validated Nextcloud origin is
separately serialized on `site` for Onebox matching. The username, app
password, target folder and plugin size limit remain server-side. The
app-password setting is marked `secret: true`; this is not database encryption.

A successful file/share result contains `success`, `operation_key`, `url`,
`file_name`, `file_type` and `has_password`; published promotion also returns
`promotion_state` and `post_version`. Import returns the saved upload details
and post version. Plugin errors return `success: false`, an `error_code`, a
localized `error` and a `correlation_id`; the correlation ID is also a response
header. The plugin uses `Cache-Control: no-store` and supplies `Retry-After`
for throttling. Errors distinguish invalid requests, disallowed sources,
stale data, oversized or unsupported files, uncertain upstream results and
missing configuration. Upstream response bodies are not forwarded.

## 5. Validation, Nextcloud transport and persistence

**Inputs and budgets.** Strict payload schemas reject unknown fields, wrong
types and invalid encodings. File names are normalized to NFC, cleaned of
unsafe path/control characters and bounded to 200 UTF-8 bytes including the
correct suffix. Share passwords are optional, limited to 256 bytes and
reject control characters and leading/trailing whitespace. The package
validator uses rubyzip and Nokogiri and checks the Office Open
XML (OOXML) or OpenDocument Format (ODF) package structure and required parts;
it rejects malformed packages, macro/encryption markers and unsafe archive
or XML constructs. It bounds directory size, entry counts, expanded bytes
and parsing time. It does not execute Office content or provide malware
scanning. The limits are shared by the relevant routes:

| Limit | Policy |
| --- | --- |
| File | Lower of the configured Office limit and Discourse's attachment limit; the configured default is 25 MiB |
| Mutation body | 16 KiB JSON, or file cap plus 64 KiB for multipart; reverse proxies still need their own body limits |
| Archive | Up to 10,000 entries and an 8 MiB central directory; 64 MiB expanded per entry, 250 MiB expanded overall; five-second entry-validation budget and a 1 MiB cap per XML part read |
| Per minute: mutations | 5 per user, 30 per site; includes staff |
| Per minute: reads | 30 per user, 120 per site, shared by the inventories, status and Composer access |
| Concurrent mutations | 2 per user, 8 per site; Redis lease with a two-minute TTL |
| Time | 90-second operation timeout in orchestration services; 5-second connect and 30-second total per Nextcloud request |

**Nextcloud access.** Same-origin HTTPS (TLS 1.2 or later, certificate
verification) is enforced. The client resolves DNS through Core's SSRF
filter and connects to the checked IP. Private hosts require the relevant
Core allowlist. There is no general redirect following, automatic transport
retry or use of environment proxies. Service-account Basic authentication
is used only on the configured origin. Public import sends neither that
credential nor cookies. Its sole redirect exception is a single `302` or
`303` to the exact same-origin public WebDAV path for the same share token.
Public file downloads and checksum reads are streamed and byte-bounded.

**WebDAV and OCS.** New files receive a UUID-prefixed path in the configured
folder and are created with `If-None-Match: *`. Names do not collide and
unexpected responses do not count as confirmed creation. Upload transfers
read and compare a SHA-256 digest before the first confirmed share; the
native source reader also checks the original Discourse upload checksum.
OCS requests JSON and uses public-link type `3` and permission bitmask `3`
(read and update). The server verifies the returned file, owner,
permissions, password marker and URL before returning the link. It will not
accept widened permissions or silently downgrade a password request. New
links point to the canonical Nextcloud share page (`/s/<token>` or
`/index.php/s/<token>`); older links are recognized but not rewritten.

**Journal and recovery.** `nextcloud_office_operations` has unique keys per
user/operation and per target path. An HMAC-SHA256 fingerprint covers the
normalized request, source digest, password input, and Composer target if
applicable. Before PUT the runner persists an uncertain state. On retry it
checks the existing path by checksum, and checks for an existing valid share
before creating one. A completed replay returns the original result;
mismatched inputs conflict. The SQL journal is not held open across the
network calls. `Operation.purge_completed!` provides local cleanup (up to 500
completed rows older than seven days per call); the plugin does not schedule
it or clean up remote files. A partial failure can leave a remote copy for
operator investigation.

**Published post state.** `nextcloud_office_attachment_promotions` binds a
post, upload and exact reference independently of the actor; it stores
verification/application state and an encrypted share result. The unique
binding and distributed lock limit duplicate preparation. The import table,
`nextcloud_office_collaboration_restores`, binds a post and URL digest and
keeps an encrypted URL and the restored upload reference. Historical fields
for the previous destructive flow remain; `ended` means the import was
applied. The five additive Rails migrations create the three tables and
add verification/post-version columns. The promotion and restore tables
have post foreign keys with `ON DELETE CASCADE`, declared without initial
validation. That cascade removes local bookkeeping on physical post deletion;
it does not touch Nextcloud files or shares.

**Secrets and trust.** Persisted share-result/URL payloads are encrypted
with AES-256-GCM and purpose-specific keys derived from the Discourse instance
secret. A key change can make old journal results unreadable. File bytes and
plaintext share passwords
are not stored in the journal. Rails filters the app- and share-password
parameters. Results sent to the browser and links saved in posts contain the
share URL, which itself grants access under Nextcloud's rules. Treat proxy,
application and browser diagnostics and backups as separate trust boundaries.
This is a copy-and-share integration with no Discourse-to-Nextcloud permission
synchronization and no automatic remote deletion. See
[ADR 0008](../adr/0008-non-destructive-office-import.md) for the import decision.

## 6. Build, installation, maintenance and licensing

- **Build:** native Discourse Ruby/Rails, Ember/Glimmer and SCSS. The local
  development manifest requires Node.js 22 or newer and pins pnpm `12.11.2`.
  The JavaScript/Ruby lockfiles pin development dependencies; the runtime
  runs inside the chosen Discourse installation. Project tooling includes
  `@discourse/lint-configs`, ESLint, Stylelint, Prettier, TypeScript checks
  and RuboCop. There is no separate frontend bundler or PHP service.
- **Install:** install the plugin at the repository root under Discourse's
  plugins directory and use the host's normal rebuild/migration process.
  [`script/package-plugin`](../../script/package-plugin) can build a
  runtime-only tarball for a controlled test install. It includes `plugin.rb`,
  `LICENSE`, `app/`, `assets/`, `config/`, `db/`, `lib/` and the three runtime
  Office templates. Disable the plugin to stop new actions; existing posts
  and shares are not migrated or removed. The
  [operations runbook](../development/operations.md) records deployment and
  rollback details for the test environment.
- **License and provenance:** the Office plugin is MIT-licensed. The blank
  document templates and test files are generated synthetically; their
  [fixture inventory](../../spec/fixtures/office/README.md) records how to
  regenerate them and their checksums. The vendored Discourse development
  skills have separate GPL-2.0-or-later notices and are outside the runtime
  archive. Nextcloud and Collabora are independently installed services.
- **Legacy remnants in this snapshot:** the unused
  [`templates/modal/nextcloud-file-name-modal.hbs`](../../templates/modal/nextcloud-file-name-modal.hbs)
  has no current caller and is excluded from the runtime archive.
  [`lib/tasks/nextcloud_office.rake`](../../lib/tasks/nextcloud_office.rake)
  still declares a share-link migration that references the removed
  `ShareLinkMigration` class. The file is included by the `lib/` archive
  allowlist; the task is not a supported migration path. The runtime package
  test does not validate Rake task invocation.

## 7. Verification and release status

From the repository root with the isolated environment running:

```sh
bash script/check
bash script/check --fast
```

The full wrapper runs lint/types, RuboCop, strict OpenSpec validation,
whitespace and runtime archive checks, then builds the plugin assets and runs
backend RSpec, Chromium system specs and browser QUnit. `--fast` runs the
static and archive checks only. Setup for the pinned Core, isolated PostgreSQL
and Redis, and Playwright Chromium is in the [local test guide](../development/local-tests.md).

| Test layer | Good starting points |
| --- | --- |
| Ruby unit and model | `spec/lib/discourse_nextcloud_office/` and `spec/models/discourse_nextcloud_office/`: format validation, transport and share handling, secrets, limits, journal lifetime and state transitions |
| Request | `spec/requests/`: session/CSRF, permissions and secure uploads, all three templates and six formats across the suite, replay, share failures, concurrent post changes and batched topic flags |
| System (Chromium) | [Composer/dialogs](../../spec/system/office_document_spec.rb), [promotion](../../spec/system/office_promotion_spec.rb), [import](../../spec/system/office_end_collaboration_spec.rb), [link cards](../../spec/system/office_onebox_card_spec.rb) and [category setting](../../spec/system/office_category_moderation_setting_spec.rb) |
| QUnit | [`test/javascripts/`](../../test/javascripts/): filename and link-card helpers, both editors' upload/reference integration, form submissions, cancellation, recovery, draft switching and category restriction |

**Recorded local results.** The earlier 23 November full check for
non-destructive import passed, before the category-policy changes. The
latest recorded full working-tree run passed **298 backend and 43 system
examples**; **67 of 68 QUnit tests passed**. The failing test expected the
template action to appear when opening the restricted reply Composer's
toolbar immediately. The later `--fast` run passed. System totals are for
the repository wrapper, which also discovers the separate ToDo Inbox spec
when present. See the [verification history](../development/verification.md)
for the dated evidence. No fresh end-to-end pass is claimed here.

**GitHub CI.** The [repository workflow](../../.github/workflows/discourse-plugin.yml)
calls Discourse's official reusable `discourse-plugin.yml@v1` for pull
requests and pushes to `main`, with the Core SHA and plugin name as inputs.
The [upstream workflow definition](https://github.com/discourse/.github/blob/9d7a97d72bcd9e5243436051bd4c66ae55f45368/.github/workflows/discourse-plugin.yml)
was checked for this review; it selects lint and test jobs, including a model
annotation check when applicable. The upstream `v1` reference itself can
move. GitHub returned no workflow runs on 27 November 2026, so hosted
execution, annotations and a passing CI result remain unverified.

**Integration evidence and limits.** Automated tests use synthetic documents
and stubbed Nextcloud responses. Historical live probes established selected
Nextcloud/Collabora behaviors, including a DOCX save with a WebDAV persistence
check, native Onebox rendering, and a real public download redirect with
file bytes. They do not establish a full current Composer-to-Collabora
round trip or a full authenticated import run. Password entry end to end,
real mobile devices, assistive technology and production proxy/log behavior
remain outside the verified scope. The [acceptance matrix](../development/acceptance-matrix.md)
distinguishes automated, live and open scenarios; its historical rows should
be read alongside the current working-tree results above.
