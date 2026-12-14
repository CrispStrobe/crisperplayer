# Listening progress sync

Sync is optional. Listening and local progress saves work without a network.
The native app supports Plex progress and encrypted progress files in your own
Nextcloud/WebDAV, Filen or Internxt folder. The browser player currently uses
its separate manual progress backup/restore format.

Filen/Internxt currently use the Dart clients. The proposed shared Rust provider
contract must cover these encrypted progress-file writes as well as audiobook
reads; see [storage engines](STORAGE_ENGINE_ARCHITECTURE.md).

## Plex

Download a book from Plex first. In **Cloud, servers & NAS → Plex progress sync**,
enable its connection and press **Sync now**. The Plex music library must have
**Store track progress** enabled. The app verifies that Plex retained a pushed
position; it does not acknowledge a server that silently discards progress.

Progress follows the original Plex album/track identity, disc and track order.
A changed track count, identity or known duration stops syncing that book.
One media part per Plex track is supported. Re-import changed server content.
A durable local baseline compares both sides: changes on one side transfer;
changes on both sides require **Use this device** or **Use Plex**. A rewind is a
valid change, so the larger position does not automatically win. Plex has no
atomic compare-and-swap for this API; simultaneous server writes during a push
remain a limitation. Avoid actively playing the same Plex book on two devices.

Incoming progress never seeks an open book. Close it or use the explicit
**Apply Plex position** action, which reloads it paused. Enabled connections
retry every 30 seconds while the native process is running. These are server
progress writes, not end-to-end encryption against the Plex server owner.

## Encrypted folder sync

1. Add a Nextcloud, WebDAV, Filen or Internxt connection. Nextcloud accepts the
   account base URL and username/app password; its DAV endpoint is added for you.
2. Create a dedicated, existing folder through that provider, then choose
   **Encrypted cloud progress sync → Set up**. Enter that folder's path and a
   shared passphrase of at least 12 characters.
3. Add the corresponding connection/folder on each other native device and use
   the exact same passphrase. Import or download the same audio on each device.
4. Press **Sync now**. Automatic retries run once a minute while the app runs.

The first sync streams SHA-256 over each audio file. Results are cached by path,
size and modification time. A book matches by the ordered content hashes of its
tracks, regardless of local filenames, title or device paths. Re-encoded or
retagged audio has a different identity; it must be copied unchanged to match.
Unknown track durations must be measured through playback before that book syncs.
Only track-relative position, measured durations and vector clocks are synced.
Bookmarks, history, playback preferences, finished overrides, artwork and audio
are not part of this first progress format. Native metadata backups cover those
separately. Do not enable both Plex and folder sync for the same library until
you have chosen which source should own its positions.

Snapshots use AES-256-GCM with fresh nonces, a random 128-bit salt per device and
PBKDF2-HMAC-SHA256 (210,000 iterations). Derivation runs off the UI isolate; derived keys are cached only in memory.
The passphrase stays in platform secure
storage; this Mac's local build uses the explicit Brickwright keychain.
The provider sees encrypted snapshot files. Filen/Internxt also use their own
provider encryption through the same SDK projects as CrispCloud. The shared
passphrase cannot be recovered; keep it safely. Changing it does not decrypt
old snapshots. Use a new dedicated folder for a new passphrase.

Each device has its own random ID and monotonically numbered snapshots.
Progress uses vector clocks, not device wall clocks. Concurrent positions require
an explicit choice. No source wins solely because it is further into the book.
The new encrypted file is read back and authenticated before publication is
acknowledged. A device retains its latest two snapshots and deletes only its own
older snapshots. No audiobook or other user file is deleted by sync.
The folder should be shared only among your own devices; anyone with its
passphrase can read and write progress. Corrupt or unauthenticated snapshots
stop that sync attempt and preserve local progress.

Sync applies matching books that are closed. Open books show an explicit
**Apply incoming** action. Offline changes and clocks are journaled before
network requests and survive process restarts. Background scheduling is best
effort: these timers do not keep a terminated/suspended app alive.

### Bookmarks (CP-13)

Manual bookmarks travel in the same encrypted snapshots as progress
(automatic and Return Trail bookmarks stay on the device). Each has a
stable id and its own vector clock, and is matched to the book by audio
content, like progress. A deleted bookmark leaves a small deletion record so
devices that were offline delete it too. Removing a whole book from one
device deletes no bookmark elsewhere.

Concurrent offline changes merge the same way on every device, without a
prompt and without losing text: an edit beats a delete, and of two edits
one title is chosen by a fixed rule while both notes are kept. Snapshots
keep schema 1; bookmarks are an extra field that older versions ignore,
and progress files written before bookmark sync still load.

### Up next queue

The Up next queue travels in the same encrypted snapshots, as an ordered
list of books by audio content: no titles, paths or other metadata. It has
one vector clock for the whole list.

- A book that another device has and this one does not keeps its place in
  the shared list, so editing the queue on a smaller library never drops
  it. Once the book is imported here, the next sync adds it to this
  device's queue.
- Deleting a book from one device removes it from that device's queue only.
- A book that has no sync identity yet (its length not yet measured) stays
  in this device's queue where it was.
- Concurrent offline changes merge against the last list both devices
  started from: a removal on either side sticks, an addition on either side
  is kept, and the order follows a fixed content rule. Every device ends
  with the same list, without a prompt.

Snapshots written before queue sync still load, and older clients ignore
the extra field.

### Listening map (opt-in)

**Share the listening map** (off by default, in the sync panel) adds each
book's [listening map](LISTENING_MAP.md) to the encrypted snapshots: per
track, the ranges heard, in milliseconds, matched by audio content. It
travels only between devices that both have it turned on.

- Ranges heard on different devices are joined. A gap is never filled.
- Clearing a book's history on one device clears its shared map on all of
  them. Listening on another device that had not yet synced since that
  clear is cleared with it. Two devices clearing at the same time keep what
  each heard afterwards.
- Turning sharing off keeps the local map. The next sync publishes a
  snapshot without it and removes this device's older snapshots, so no copy
  stays in the folder.
- At most 4,000 ranges per track are kept. Gapless listening needs one.

### Listening journal (opt-in)

**Share the listening journal** (off by default) adds your
[listening journal](LISTENING_JOURNAL.md) entries to the encrypted
snapshots. It travels only between devices that both have it on.

- Entries name the track by position in the book, matched by audio
  content. Book and chapter titles are not synced; the receiving device
  shows its own book title.
- An entry that keeps growing while you listen arrives with its latest end.
- Clearing a book's journal or history on one device removes the entries
  that started before then on every device. Entries recorded afterwards
  stay.
- Only the newest 5,000 entries across all books are shared. Older entries
  stay on the devices that have them and are not deleted anywhere.
- Turning sharing off keeps the local journal and removes it from the
  folder at the next sync, older snapshots included.

## Desktop CLI

Use `call … -` to read JSON from stdin, particularly for credentials/passphrases.
The running app owns the same services used by the GUI.

```sh
crisperplayer call sync-status '{}'
crisperplayer call sync-enable '{"connectionId":"ID","enabled":true}'
crisperplayer call sync-now '{}'
crisperplayer call sync-resolve '{"bookId":"ID","choice":"local"}'

crisperplayer call folder-sync-status '{}'
crisperplayer call folder-sync-configure -
# stdin: {"connectionId":"ID","folder":"/CrisperPlayerSync","passphrase":"YOUR SHARED PASSPHRASE"}
crisperplayer call folder-sync-now '{}'
crisperplayer call folder-sync-coverage '{"enabled":true}'  # share the listening map
crisperplayer call folder-sync-journal '{"enabled":true}'   # share the listening journal
crisperplayer call folder-sync-resolve '{"bookId":"ID","choice":"local"}'
# To choose an incoming candidate, use its opaque `choice` from folder-sync-status.
crisperplayer call folder-sync-configure '{}'
# Empty configuration disables folder sync; local progress remains.
```

The older hosted-account/backend proposal is archived as
[an unimplemented design](design/HOSTED_SYNC_PROPOSAL.md). It describes no active
service and should not be used as a statement of current encryption or features.

## Local live-account checks

`python3 scripts/live_cloud_tests.py` loads only the Filen credentials and the
Internxt **test** account variables from `../.env` into the local test process.
It refuses to run in CI and never uploads credentials or the `.env` file. The
Flutter tests otherwise skip unless explicitly opted in.

On 19 October 2026, both providers passed real login, generated WAV upload,
offline import, encrypted two-library progress and explicit conflict resolution.
Internxt also passed forced near-expiry renewal, credential-store writeback and
subsequent download/sync with the renewed session.
Each run owns a fresh UUID-named root folder and moves only that folder to trash
in cleanup. Existing account files and personal Internxt credentials are unused.
SDK config directories and app libraries are disposable and credential stores
are memory-backed for these checks.

These checks found and fixed Filen's empty root ID after login and Internxt's
separate filename/extension fields and original-basename download behavior.
Internxt renews near-expiry sessions and retries an authenticated request once
after HTTP 401. Renewal uses the login hydration endpoint with its required CLI
header; the newer CLI-specific endpoint rejects this test account with HTTP 402.
Rotated credentials are written back to platform secure storage. A revoked
session requires reconnecting; account passwords are not retained.
Nextcloud endpoint handling and WebDAV transfers have fixture coverage; a live
Nextcloud account check remains pending because the parent `.env` provides no
Nextcloud URL/account and the former localhost:8888 test instance is offline.

The Mac app carries the same small Filen 0.2.2 compatibility patch as CrispCloud.
It avoids probing external Homebrew OpenSSL libraries from the sandbox and uses
the standard cryptography backend instead. A Brickwright-signed native Mac test
verified initialization, an AES-GCM round trip and rejection of altered ciphertext.
Filen’s live account check also passed again with that backend: login, offline
import, encrypted progress and conflict resolution. The patched MPL source and
its license are in `packages/filen_client`.

Re-run the native sandbox check locally with
`python3 scripts/macos_local.py test --test-file integration_test/cloud_sdk_test.dart`,
then restore the normal app with `python3 scripts/macos_local.py build`.
