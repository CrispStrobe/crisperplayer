# Browser player and progress backups

The [GitHub Pages player](https://crispstrobe.github.io/crisperplayer/) stores audio
and listening metadata locally in IndexedDB. Browser audio decoders determine codec
support. Import one book at a time; multiple files use natural filename order.
Use a regular browser window to save audio. WebKit private sessions cannot persist
audio blobs in IndexedDB ([upstream report](https://github.com/microsoft/playwright/issues/42795)).

## Open an audio link

Choose **Open audio link**, enter a direct HTTPS URL for audio you may access, and choose **Open link**. Press **Play** to listen. The browser contacts the host after you submit. The host sees the request and any access token already in the URL. The page uses a no-referrer policy. A provider's catalog page requires its own player.

Linked audio uses the browser's decoder. A finite recording can be paused and sought within the ranges reported by the browser. A live stream shows **Live** when the browser identifies it, or **Duration unknown** while its length is unavailable. Jump and skip controls follow the available seek window.

A linked session stays out of IndexedDB and progress backups. Browser and server HTTP caching still follow their own policies. Choose **Return to book** to reopen the previous offline book at its saved position, or **Close audio link** if you started with an empty library. Reloading the page discards the session. If the host refuses a request, a signed link expires or the browser cannot decode the audio, open another link or return to the library.

## Read a book aloud

Under **Read a book aloud**, choose **Open EPUB or text** and pick a DRM-free
EPUB (2 or 3) or a plain-text file (`.txt`, `.md`). The browser reads it with
a voice installed on this device, using the Web Speech API:

- **Parsing:** the EPUB is read in spine order and non-linear items are
  skipped. A book with `encryption.xml` or `rights.xml` is refused as
  protected. Deflated entries need `DecompressionStream('deflate-raw')`
  (Chrome 103+, Firefox 113+, Safari 16.4+). Plain text splits into
  paragraphs at blank lines.
- **On-device voices only:** voices that send text to a network service
  (`localService: false`) are not offered. The text is never uploaded, and
  it is not stored either; open the file again to continue.
- **Your place:** a chapter/paragraph/sentence triple, plus the voice and
  speed, saved in `localStorage` under a SHA-256 of the file's bytes. The
  same file resumes in the same place; an edited file starts over.
- **A voice that is gone:** the default voice is used and you are told.
- **No voice at all:** the text and its place still work; reading aloud is
  disabled with an explanation.
- **Storage blocked:** reading still works, and the page says that your
  place will not be saved.

The installed apps do the same with the system voices
([Read aloud](READ_ALOUD.md)) and also keep a library of texts.

## What the browser player can and cannot do

| Capability | Browser | Installed apps |
|---|---|---|
| Local audio files, tracks, speed, resume, bookmarks | yes (IndexedDB) | yes |
| Sleep timer (minutes or end of track), A–B replay | yes, within one track | yes, A–B across files |
| Bookmark notes | yes, kept in progress backups | yes |
| Notes as Markdown | bookmarks and notes by track | bookmarks and notes by chapter |
| Listening map | yes, per track, this browser only (not in progress backups) | yes, with dates in the optional journal and opt-in sync |
| Direct HTTPS audio links | yes, for the session | yes |
| Progress backup and restore | yes (browser format) | yes (library export) |
| Read EPUB/text aloud | yes, on-device Web Speech voices, place only | yes, system voices, with a text library |
| Embedded M4B chapters, gapless and speed processing | browser decoder only | yes |
| NAS, WebDAV, SMB, Audiobookshelf, Jellyfin, Subsonic, Plex | no (no credentials leave the apps; cross-origin servers rarely allow it) | yes |
| Progress and bookmark sync | no | yes |
| Background and lock-screen playback | depends on the browser | yes |

Capabilities are detected, not assumed. A missing Web Speech API, a missing
decompressor, refused storage or a blocked origin each show a message and leave
the rest of the page working.

## Back up and restore

1. Select a book and choose **Export progress**. Keep that JSON file and the original audio.
2. On another browser, or after clearing browser storage, add the original audio files again.
3. Select the imported book and choose **Restore progress**. Pick its JSON backup.
4. Review the matching tracks, position, speed, volume and number of bookmarks to add.
5. Choose **Restore this book**. Playback pauses at the restored position.

Cancel leaves playback and metadata untouched. Existing bookmarks are retained;
restored entries with the same track, position and label are deduplicated. The
browser's local book ID is retained, so a backup can be used after reimporting audio.
Audio files, other books and the local title are preserved. Individual bookmark labels
can be edited, and individual bookmarks can be deleted.

A restore validates track order, numeric ranges, bookmark positions and readable audio
metadata before showing the preview. New backups also check file sizes and audio
fingerprints. Wrong recordings and out-of-range positions are rejected before applying
changes. Storage errors roll back the pending metadata changes. Switching books while
a backup is being checked cancels that restore.

## Format and limits

Browser exports use `browserPlayer: true` and `schema: 2`, with track names, current
track/position in seconds, playback speed, volume/mute-restoration level, bookmarks,
and a `files` array containing sizes and fingerprints. No audio bytes are exported.

`fingerprintAlgorithm: sha256-first-last-128k-v1` hashes the first and last 128 KiB
of each track with SHA-256. Overlapping portions of short files are read once. Checks
run sequentially and read at most 256 KiB per track. Changes solely in the middle of
a larger track are outside this check. Keep the original audio as part of your backup.

Earlier `schema: 1` browser exports remain supported. Their preview explains that
only filenames and order can be checked; verify that the selected recording is the
original. Position and bookmark-duration validation still applies. A legacy backup
without volume fields preserves the current volume.

Backups are limited to 5 MiB, 10,000 tracks and 10,000 bookmarks. Labels are limited
to 200 characters. Imports accept finite positions, track indices in range, speeds
from 0.5 to 3.0, and volume from 0 to 1. Unknown backup versions are rejected.
Native app library exports use a separate format and are restored through the native app.

## Privacy and deployment

File checks, fingerprints, previews and restores run entirely in the browser. Neither
audio nor backups are uploaded. There are no third-party runtime JavaScript libraries
or listening analytics. GitHub Pages may keep normal hosting logs. The About dialog
contains provider/contact, privacy, source and license details.

The browser player is deployed independently of native binary releases. Changes to
`site/` run real-browser checks before the Pages deployment. Tests cover playback,
backup round trips, reimports, mute restoration, invalid input, wrong audio, failed
storage writes, interrupted restores, bookmark editing and small-screen layout.
`tests/web/read-aloud.spec.js` covers read-aloud with scripted speech: spine order,
a deflated entry, DRM and wrong-type refusal, voice and speed, pause, tapping a
paragraph, resuming after a reload, no voices, a vanished voice, denied storage and
no outside requests.

For local browser checks, use the pinned dependencies from `package-lock.json`:

```sh
npm ci
npx playwright install chromium webkit
npm test
npm test -- --browser=webkit
```

WebKit tests use a new, temporary regular profile for each test so file storage
matches normal Safari browsing. The fixture deletes its own profile after the test
and never opens a user's Safari profile. Chromium tests use isolated contexts.
