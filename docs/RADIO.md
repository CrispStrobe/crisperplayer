# Internet radio

CrisperPlayer keeps a list of live internet radio stations next to the
audiobook and music library. This is the first CP-06 checkpoint in
[`PLAN.md`](../PLAN.md): user-supplied stations, single-station playlists,
favorites, live status, station metadata and the sleep timer. Directory search
comes later.

## Adding stations

Open **Radio** from the library toolbar.

- **Add station** takes a stream link or a playlist link (`http://` or
  `https://`). A playlist link (by `Content-Type`, or a `.m3u`/`.m3u8`/`.pls`
  link served as text) is downloaded, up to 64 KiB, and its first HTTP(S) entry
  becomes the station. An audio link is accepted after reading its response
  headers. The stream body is never buffered. HLS playlists (`#EXT-X-` tags)
  are kept as they are, because the platform player opens them directly.
- **Import** (toolbar) reads an M3U, extended M3U or PLS file and adds every
  HTTP(S) entry in file order, using `#EXTINF`/`TitleN` names.
- **Export** (toolbar) shares the starred stations as an extended M3U file.

Links containing a user name or password are refused, so credentials never
reach the library or a backup. A stream that is already saved is not
duplicated. Plain `http://` stations are marked **not encrypted** in the list.

## Playback

Tap a station to play it. The current book is paused and its place is saved
first. A station is not a book: it records no progress, listening history,
bookmarks, listening-map coverage or journal entries, and launch restore still
reopens the most recent audiobook.

- The player and mini player show **LIVE** with the station name. When the
  station sends ICY `StreamTitle` metadata, that text is shown and published
  to the system media controls.
- **Stop/Pause** releases the connection. **Play** reconnects to the live
  broadcast rather than resuming an old buffer.
- If the stream ends or fails while playing, the app reconnects after 1, 2, 4,
  8 and 16 seconds. A stream that played for at least 30 seconds starts again
  with fresh attempts. After the last attempt the error is shown and Play tries
  again.
- Speed stays at 1.0× and skip-silence is off. There is no seek position or
  duration to show.
- The sleep timer offers its duration presets. End-of-chapter/track modes are
  hidden, because a live stream has no such boundary.
- Opening a book or album, or **Close radio**, leaves the station.

## Platforms

| Platform | Station list | Playback |
| --- | --- | --- |
| Android | yes | Media3/ExoPlayer through just_audio |
| iOS, macOS | yes | AVPlayer through just_audio |
| Windows, Linux | yes | Not yet. The direct native transport reads only local files. Live playback waits for the bounded network reader in CP-02d. |

Apple builds set `NSAllowsArbitraryLoadsForMedia` so that plain-HTTP stations
can play. This exception covers AVFoundation media loads only, not other app
traffic. Android already permits cleartext traffic for local servers.

## Licensing

No dependency was added. Playlist parsing is project code; streams play
through the existing MIT just_audio fork and the platforms' own media
frameworks. The AAC patent note in [`AUDIO_PATENTS.md`](AUDIO_PATENTS.md)
concerns the bundled desktop decoder, which radio does not use.

## Stored data

Schema version 9 adds `radio_stations`: id, name, stream URL, optional
homepage, favorite flag, added time and last played time. Metadata backups
include stations (`radioStations`). A restore validates every row and rejects
non-HTTP(S) locators and locators with embedded credentials.

## Not yet done

- Directory search ([Radio Browser API](https://api.radio-browser.info/)).
  Check a station's authorization and terms before featuring it.
- A generated live fixture that disconnects and resumes, exercised on each
  device target. The reconnect policy is covered by unit tests in
  `test/radio_playback_test.dart`.
- A seekable live window (time-shift), enabled only when one really exists.
- Android Auto/CarPlay station browsing and desktop CLI commands.
