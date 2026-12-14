# Streaming from your server (CP-01b, CP-02c)

A book or album on an **Audiobookshelf**, **Jellyfin**, **Plex** or
**Subsonic/Navidrome** server, or a folder on **WebDAV/Nextcloud**, can be
added with **Stream** (server browser, or `crisperplayer stream ID PATH`)
and played without downloading it first. **Download** (book details, or
`crisperplayer download-streamed BOOK`) later makes the same item offline.

## Identity and locators

| What | Where | Lifetime |
| --- | --- | --- |
| Source identity | `remote_links` (server URL, account, item path) | Stable; shared by streaming and downloading, so an item is added once |
| Track identity | `crisper-remote://<connection>/<server path>` in the track list | Stable, secret-free, stored and backed up |
| Managed file | App storage path in the same place, after download | Until the book is deleted |
| Playback locator | Authorized HTTPS URL resolved at play time | Short-lived; handed to the player only, never stored, shown or logged |

Downloading a streamed book rewrites every record that names a track
(resume point, tracks, bookmarks, chapters, played passages, coverage,
journal) from its locator to its file in one transaction, so the place,
bookmarks and recorded listening carry over. The same routine adopts legacy
files. No schema change was needed: existing libraries and older backups
load unchanged, and a restored streamed book plays again once its server is
connected (also if the connection was removed and added again).

## What streams where

| Target | Player | Streaming |
| --- | --- | --- |
| Android | just_audio / Media3 | Yes |
| iOS, macOS, standard speed processor | just_audio / AVQueuePlayer | Yes |
| iOS, macOS, portable speed processor | Portable engine (files only) | No: download, or choose a standard processor |
| Windows, Linux | Native pipeline, bounded network reader | Yes for M4B/M4A, FLAC, WAV and constant-bitrate MP3; other MP3 and raw AAC files: download ([details](#windows-and-linux)) |

`crisperplayer status` reports `streaming` and `canStream`. The chosen speed
processor is never switched silently; a backend that cannot stream says so.
Waveforms are measured from files and appear after download.

## Windows and Linux

The desktop decoder (CP-02d) reads a streamed track with HTTP range
requests through the loopback relay, the same relay that keeps credentials
out of URLs. Every remote URL goes through it, so TLS and stalled servers
are handled there; the decoder itself only reads plain HTTP from
`127.0.0.1`.

- **Starts and seeks without downloading.** Data is read in 64 KiB blocks on a
  kept-alive connection, reading further ahead (up to eight blocks a request)
  the longer playback runs on. In the tests, starting ten minutes of audio read
  under 5% of the file, as did a seek to 90%.
- **Bounded.** At most 8 MiB of the recording is held per track; the oldest
  blocks are dropped first. A test plays a whole recording through a 1 MiB
  limit and checks the peak.
- **Same audio as from a file.** Decoded PCM from the stream equals the local
  file sample for sample, from the start and after seeks (M4B, 16- and 24-bit
  FLAC, WAV), on the same source clock.
- **Lost connections** are retried three times on a new connection, with
  growing pauses, and then reported as an error rather than silence. The
  relay ends a response when the server sends nothing for 20 seconds, so a
  stalled server becomes a retry, not a hang.
- **Formats.** M4B/M4A/MP4 (AAC-LC, `moov` anywhere in the file; on Linux it needs
  [GStreamer's AAC plugin](RADIO.md#windows-and-linux)), FLAC, WAV
  and MP3 with a constant bitrate. For MP3 the position of every frame is
  computed, then checked against the stream at three points and at its exact
  end. If they do not match (a variable bitrate, joined files) the book must be
  downloaded: the coarse seek table in such files would shift resume points
  and bookmarks. Raw ADTS AAC files must be downloaded too. A server that ignores range
  requests can start a track but cannot seek in it.

The relay remembers where a redirect led and asks the original address again
when that one stops working.

Tried on 2026-12-14 on Ubuntu 24.04 through PulseAudio (a virtual output):
ten LibriVox chapters from archive.org opened in 2–4 seconds and seeked in
1–3, with the durations the archive lists. To try a server or an output
device without the app, use `tool/native_play.dart`.

## Servers

- **Audiobookshelf:** `GET /api/items/:id/file/:ino?token=…`, the original
  file with HTTP range support. Password sessions get a freshly renewed
  access token per resolution (one hour by default); API keys are used as is.
  Listen-only accounts may stream but not download.
- **Subsonic:** `stream?id=…&format=raw` (no transcoding, so seeking uses
  the real bytes), with a salted token.

- **Jellyfin:** `Audio/{id}/stream?static=true&ApiKey=…`, the original file
  ([details](JELLYFIN.md)).
- **WebDAV and Nextcloud** authenticate with a header, so the player cannot
  be given a URL for them. Instead a **loopback relay** in the app serves
  each track at `http://127.0.0.1:<port>/<random>/<name>`:
  - It adds the Basic credentials and passes Range/If-Range through.
  - It serves only that unguessable path, only GET and HEAD, for at most
    12 hours.
  - It follows redirects only within the server's own origin, so the
    password never reaches another server.
  - A refused sign-in reaches the player as a status, without the server's
    page.

  Durations come from the player, since file servers do not report them.
- **Plex** music libraries (where audiobooks usually live) stream through
  the same relay. Each track is its original part file
  (`/library/parts/…`), fetched with the `X-Plex-Token` header the download
  path already uses, so the token is in neither the player URL nor the
  server URL. Ranges pass through; durations come from the player.

Audiobookshelf v2.39.0, Navidrome 0.65.0 and Jellyfin 12.4.0 were checked
live: durations for every track, and `206 Partial Content` for range
requests. So was a WebDAV server (rclone): bytes read through the relay match
a direct download.

## Failures

A lost connection or an expired token during playback triggers one
reconnect with fresh URLs at the same position (at most once per 30
seconds); a second failure is reported. Error text is redacted of tokens,
salts and keys before it reaches the screen, CLI status or logs. A book whose
tracks changed on the server is refused with a clear message rather than
mapped wrongly.

## Tests and open items

`test/streaming_playback_test.dart` (resolution, resume point, file-only
refusal, reconnect, redaction) and the streaming cases in
`test/audiobookshelf_test.dart` (add once, chapters, no stored secret, range
fetch, download keeps place/bookmarks/coverage, listen-only, reconnecting a
removed server). `test/server_live_test.dart` repeats the server side
against real servers.

Still open: on-device qualification of the native players (start before the
whole file transfers, seek into a later chapter, buffering, interruption) on
Android Media3 and Apple AVQueuePlayer, and a live check of Plex streaming
against a Plex Media Server. `test/stream_proxy_test.dart` covers the
relay's ranges, refusals, redirects and the stream-then-download path, for
WebDAV and for a Plex album against a fake server that requires the token
header and serves ranges.
