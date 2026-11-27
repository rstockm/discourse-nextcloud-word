# Discourse Nextcloud Office: functional guide

**Review snapshot: 27 November 2026 · Plugin `discourse-nextcloud-office` 0.1.0**

Discourse Nextcloud Office lets forum users create or copy Office documents into
Nextcloud and share an editing link in a Discourse post. Nextcloud opens the
document in Collabora. In the other direction, the plugin can download a version
exposed by a Nextcloud share and attach that copy to a Discourse post. This guide
covers the Office plugin; ToDo Inbox is a separate project. See the
[technical reference](technical-reference.md) for implementation and test status.

## At a glance

| Starting point | User action | What appears in Discourse |
| --- | --- | --- |
| Composer, no file yet | Create a Word, Excel or PowerPoint file from a bundled blank template | A Nextcloud link in the current draft |
| Composer, new Office attachment | Keep the existing attachment or explicitly copy it to Nextcloud | The original attachment, or a Nextcloud link in its place |
| Published post with an Office attachment | Copy one attachment occurrence to Nextcloud | A new post revision with the link in place of that occurrence |
| Published post with a recognized Nextcloud link | Download the shared version as a Discourse attachment | A new post revision with the attachment in place of the selected link |
| Post containing a Nextcloud link | Open the link or its preview card | Nextcloud handles access and opens Collabora for supported documents |

**Formats.** New documents: `.docx`, `.xlsx`, `.pptx`. Copying from or importing
into Discourse: those three formats plus `.odt`, `.ods`, `.odp`. The plugin
preserves the file format; it does not convert files. Normal Discourse upload
rules still apply, including the site's allowed extensions. The plugin's file
limit is also capped by Discourse's attachment limit.

**Sharing.** Creating or copying to Nextcloud creates an editable public link.
An optional share password is checked by Nextcloud; it is distinct from the
service account's app password. Private topics, personal messages and
Discourse groups do not restrict who can open a Nextcloud link. Access to the
post and access to the shared file are separate. Either direction makes a copy.
The plugin does not synchronize versions, revoke shares or delete either copy.
Discourse can still clean up unreferenced forum uploads under its own rules.

## 1. Open the Composer menu

1. Sign in. Start a new topic, reply to an existing topic, or edit a post.
2. Open **Options** (the circled plus in the Composer toolbar). This is
   separate from the `…` menu on an already published post.
3. The Office entries are available in Discourse's Markdown and rich-text
   editors. If **Restrict Office cloud actions** is enabled, the three creation
   entries depend on the current topic, your role and your posting permissions.
   In a new, unpublished topic the entries are unavailable until you publish
   and then reply to the topic or edit its post. See [roles and permissions](#7-roles-and-permissions).

## 2. Create a document from a template

1. In the Composer toolbar popup, choose **Create a Word document**,
   **Create an Excel spreadsheet** or **Create a PowerPoint presentation**.
2. In **File name**, accept or edit the suggested name. It combines the topic
   title, when available, with the current date in the browser's local time
   (for example, `Project plan_2026-11-27`). With no usable title, the English
   fallback is `Document`. The format suffix is displayed separately and is
   fixed. The name must contain more than the suffix.
3. Optionally enter a **Share password**. Read the public-link notice and
   select **Create document**. Before submission, **Cancel** or closing the
   dialog leaves the draft unchanged and creates nothing.
4. On success, the plugin inserts the share URL as a separate paragraph in
   the originating draft. Review the draft and publish it as usual. Creating
   the file and share happens at confirmation, before the post is published.
5. Click the link or preview card to open the document. For alternate ways to
   retrieve it, see [result recovery](#4-find-composer-results-and-retry).

If a request times out or the result is unconfirmed, retry with the **same**
name and password. If you closed the dialog, choose the same template format
again in the same browser session and permitted context. The plugin retains the
pending name and operation for that retry, but you must re-enter the password.
If the operation finishes after you switch drafts, it does not insert the URL
in the other draft; the result remains accessible through **Open last Office document**.

## 3. Upload an existing Office file in the Composer

1. Drag the file into the Composer or select it with the normal upload
   control. Let the Discourse upload finish. Discourse stores and inserts the
   attachment first, using its normal upload process.
2. For an eligible Office file, the plugin opens **Choose where to keep the
   Office file**. If another modal is open or more uploads are still processing,
   check **Review Office uploads** for choices that have been queued.
3. Choose one of the following:
   - **Keep in the forum** is the default. Confirm it, or dismiss the dialog
     without starting a transfer. The existing attachment stays in the draft,
     with no Nextcloud transfer.
   - **Collaborate in Nextcloud** reveals **File name** and **Share password**.
     Review the name, optionally set a password, and select **Copy to Nextcloud
     and replace attachment**. Confirming copies the file as-is and creates a
     share. When the originating draft and attachment occurrence can still be
     matched, only that occurrence is replaced by the share URL. Other
     attachments and surrounding text are preserved.
4. Review the resulting draft before publishing. An upload of another file
   type follows Discourse's normal attachment flow. If category restrictions
   prevent cloud actions, eligible Office files also stay as normal
   attachments without a Nextcloud destination choice.

Transfers are offered one at a time. The upload list holds up to 32 choices
in the current browser session; further files remain normal attachments.
Same-named Office uploads are handled as separate occurrences. Closing the
dialog after a transfer starts leaves the attachment in place; it does not
cancel or undo the copy that may already be in progress. If a copy finishes
but safe replacement is no longer possible, the dialog can show the result
link, and the completed copy also remains in the session's result menus.

## 4. Find Composer results and retry

| Toolbar entry | What to do |
| --- | --- |
| **Open last Office document** | Open the dialog and click the displayed filename to open the latest successful Composer creation or transfer in a new tab. With no result, the dialog shows an empty state. |
| **Review Office uploads** | Open the session's list of upload choices and completed copies. Click a completed filename to open its link in a new tab. To revisit a choice or retry an unfinished transfer, return to the original draft with the attachment still present and eligible, then select its filename. Use the same transfer details and re-enter the same password if one was used. |

These menus use in-memory browser state; reload or a new tab does not restore
the history. They are not a list of all documents in Nextcloud or a substitute
for saving the link. If the draft or attachment has changed so that the plugin
cannot safely match it, it will not start a retry from that entry. Already
created links in saved posts still work according to Nextcloud's share settings.

## 5. Work with a published post

The Office actions are icons in the post's **More (`…`)** menu. Their
tooltips and accessible names identify the action. Availability depends on
the content of that post and the user's permissions.

### Copy one published attachment to Nextcloud

1. Open a post containing an eligible Office attachment. In **More (`…`)**,
   choose the icon with the tooltip **Edit together online in Nextcloud**.
2. In **Move an Office attachment to Nextcloud**, select the attachment
   occurrence. If the same upload appears more than once, use **Reference 1
   in this post**, **Reference 2 in this post**, and so on to choose the
   occurrence. The displayed suffix follows the selected file. Check the
   editable filename, which initially comes from the first listed attachment,
   and optionally set a **Share password**.
3. Select **Copy to Nextcloud and replace this reference**. On confirmation
   of the copy and share, the plugin saves a normal Discourse post revision.
   The selected occurrence becomes a standalone Nextcloud URL. Other
   occurrences and prior revisions are preserved. The result dialog also
   provides the link.
4. If the post changed while the copy was being prepared, inspect the current
   post, reopen the action and retry the same attachment. A previously
   verified copy can be reused when the same source occurrence is still
   identifiable. The original Discourse upload is not deleted.

### Import a shared version as a Discourse attachment

1. Open a post containing a share link on the configured Nextcloud instance.
   In **More (`…`)**, choose **Import as a Discourse attachment**. The link
   may have been produced by this plugin or pasted manually; recognition
   depends on its URL, and the dialog does not guarantee it can be downloaded.
2. In the dialog of the same name, choose the **Nextcloud link** and select
   **Import attachment**. This dialog does not ask for a password. Downloads
   requiring a password, login or unavailable public download access cannot
   be imported. The downloaded file must also pass format and size checks.
3. On success, the post is updated to show a regular Discourse attachment
   containing the version served by the share at download time. The plugin
   replaces the selected link occurrence; if the identical URL appears
   multiple times, the picker lists it once and replaces the first occurrence.
   The Nextcloud file and all its shares remain active and unchanged.
4. If the post changed or the outcome is uncertain, check the refreshed post
   before reopening the action. The plugin will not overwrite a newer post.
   The imported attachment can later be copied to Nextcloud again, subject to
   permissions. That is a new copy, not a reconnection to the existing file.

## 6. Open, edit and preview shared documents

1. Click the Nextcloud URL, the title of its preview card or an available
   result link. For a protected share, enter the **share password** on
   Nextcloud. An anonymous visitor may also see a guest-name prompt, depending
   on the Nextcloud configuration and browser session.
2. Edit and save in Collabora. The saved version lives in Nextcloud; opening a
   separate Discourse attachment does not show subsequent Collabora edits. To
   attach a later version, import from a still-available share.
3. A URL on a line by itself can become a native Discourse link preview
   (**Onebox**) when Nextcloud exposes metadata that Discourse can retrieve.
   A preview image is not guaranteed, and the link can still work without one.
   On matching Office cards, the plugin hides its storage UUID prefix from the
   displayed filename. Optional source and description text overrides affect
   only the card's display. The underlying URL and post source are unchanged.

## 7. Roles and permissions

| Operation | Default settings | With category restriction enabled |
| --- | --- | --- |
| Create from a template or copy a new attachment from the Composer | Available to signed-in, active users who can use the Composer; transfer also requires access to their own upload | Global admins and the relevant category's group moderators, with native reply or edit permission for the existing target |
| Copy a published attachment or import a Nextcloud link | The post author and Discourse staff, if they can view and edit the post | Global admins and the relevant category's group moderators, if they can view and edit the post |
| Upload a regular Discourse attachment | Normal Discourse rules | Same rules, including in unpublished topics |
| Open a shared link, or view a preview in a visible post | Nextcloud controls the link; Discourse controls access to the post | Same rules; the switch does not affect existing shares |

With the restriction on, the saved topic's category is used. Selecting a
category in an unpublished draft does not grant access. Personal messages and
shared drafts are not eligible for cloud actions in this mode. Being the
author, a global moderator, or a wiki editor does not grant restricted access
by itself. An excluded user may still open a share they already have, subject
to Nextcloud's rules.

## 8. Configure and administer the plugin

1. A server operator installs the plugin in Discourse's plugins directory
   and applies the normal Discourse rebuild/migration process for that hosting
   setup. In Nextcloud, enable Nextcloud Office with a working Collabora
   connection, create a service account and app password, and prepare a
   writable target folder. The plugin does not create folders.
2. In Discourse, open **Admin → Site settings → Plugins** (or use
   `/admin/site_settings/category/plugins`) and search for `nextcloud_office`.
   Set the connection details before turning the integration on:

   | Setting | Value or effect |
   | --- | --- |
   | `nextcloud_office_base_url` | HTTPS origin, e.g. `https://cloud.example.com`; no application path, query, fragment or credentials |
   | `nextcloud_office_username` | Nextcloud service account |
   | `nextcloud_office_app_password` | App password for that account, stored server-side |
   | `nextcloud_office_folder` | Folder relative to the account's files; default `Discourse`. Leave blank to use the account's file root. |
   | `nextcloud_office_max_file_size_mb` | Default 25; range 1–100; the effective limit is the lower of this and the Discourse attachment limit |
   | `nextcloud_office_enabled` | Default off. Enable after configuring and checking connectivity. |
   | `nextcloud_office_category_moderators_only` | Default off. Enable only if category-based restrictions are needed. |

3. Check the Office extensions in Discourse's allowed upload settings.
   For a private network Nextcloud deployment, an administrator must allow the
   configured host using Discourse's `allowed_internal_hosts` where required.
4. To enable the category restriction, first enable
   `enable_category_group_moderation` in Discourse. Edit the relevant
   categories, open **Moderation** and assign the groups under **In addition
   to staff, content in this category can also be reviewed by**. Then enable
   `nextcloud_office_category_moderators_only` in the plugin settings. Discourse
   rejects activation if group moderation is disabled. If it is later disabled
   while the plugin switch remains on, only global admins remain eligible.
5. To customize English or German text, open **Admin → Appearance → Site texts**
   (`/admin/customize/site_texts`), select the locale and search for
   `nextcloud_office`. For example, edit `js.nextcloud_office.public_link`
   for the sharing notice, or `js.nextcloud_office.onebox.source` and
   `js.nextcloud_office.onebox.claim` for card source and description. An
   empty or reset card override keeps the corresponding text from Nextcloud.
6. To stop new plugin actions, turn off `nextcloud_office_enabled`. This
   disables the Office UI and routes. It does not change existing Discourse
   posts, attachments, Nextcloud files or shares.

## 9. Check expected errors and outcomes

| What you see | What to check |
| --- | --- |
| No Office menu or action | Check sign-in, plugin enablement, eligible file or link, the post's native permissions and any category restriction. For a restricted reply, the Composer needs an affirmative server permission check before offering creation or transfer. |
| File rejected | Check the extension, actual document format, the Discourse upload allowlist and the effective size limit. A ZIP renamed to `.docx` is not an eligible Office document. |
| Password or share creation rejected | Check Nextcloud's password and public sharing policies. The plugin will not silently create an unprotected replacement for a requested protected share. |
| Cloud copy not confirmed | Retry the same operation with the same inputs. Do not start a separate operation just to recover from a timeout. A copy may exist even when the forum has not received a result. |
| Original draft or post changed | Inspect the original context again. Completed Composer copies can be opened from the result menus; a changed draft or post is not silently overwritten. |
| Share cannot be imported | Check that the link is on the configured Nextcloud instance and exposes a public Office download without additional credentials. A link that opens in Collabora does not necessarily allow import. |
| Too many requests or missing configuration | Wait when rate-limited. For configuration problems or persistent conflicts, contact the administrator. Provide the correlation ID if available, without sending passwords or share links. |
