# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

- **Pause and rewind FLAC stations on Android** too, plain or in Ogg.
- **Surround Ogg on Windows and Linux**: Opus and Vorbis up to 7.1 play,
  mixed into stereo; so do chained Ogg files (several streams one after the
  other), and Ogg books stream from a server without downloading first.
- **Live radio on iPhone, iPad and Mac shows how long it has played**: the
  position stayed at 0, so pausing and rewinding a station could not tell
  where the listener was. Fixed in the bundled just_audio.
- **Ogg Vorbis and Opus on Windows and Linux**: radio stations, with their
  titles, and local `.ogg` and `.opus` files, with seeking. Decoded by Glint
  (MIT), like MP3 and FLAC.
- **Pause and rewind Ogg Vorbis and Opus stations** on Android, Windows and
  Linux, like MP3 and AAC.
- **FLAC radio on Windows and Linux**, plain or in Ogg, and Ogg FLAC files
  (`.oga`). FLAC stations can be paused and rewound: in Ogg on every
  platform that keeps Ogg, plain FLAC on Windows and Linux.
- **Radio on Windows and Linux**: MP3, AAC, AAC+ and HLS stations
  play, with titles.
- **Pause and rewind live radio**: up to 30 minutes are kept in memory. Go back
  30 seconds, continue after a pause, or return to live. Covers MP3 and
  AAC stations, including HLS. CLI: `radio-rewind`,
  `radio-live`.
- **AAC on Windows and Linux** now uses the system's decoder. Windows has one;
  on Linux, M4B/M4A books and AAC stations need GStreamer's AAC plugin
  (`gstreamer1.0-libav` on Debian and Ubuntu). The app says so if it is missing.
- **HE-AAC books on Windows and Linux** (often small M4B files at low
  bitrates) play, with exact seeking.
- **No more short silences between M4B/M4A files from Apple's encoders** on
  Windows and Linux: their `iTunSMPB` tag is applied.
- **Stream on Windows and Linux**: M4B/M4A, FLAC, WAV and
  constant-bitrate MP3 books from your server play without downloading first.
  MP3 books with a variable bitrate still download.
- **Read PDFs aloud**: text-based PDFs, by chapter, without running heads
  or page numbers. `crisperplayer read-text FILE` shows what will be read.
- **Read aloud on Windows and Linux**: Windows' built-in voices, and
  espeak-ng on Linux.
- **Browser player**: sleep timer (minutes or end of track), A–B replay and
  bookmark notes, bookmarks and notes exported as Markdown, and a
  listening map of what you heard.
- **Share your listening journal** between your devices (opt-in,
  encrypted, without titles).
- **Share your listening map** between your devices (opt-in, encrypted):
  see what you have heard of a book, wherever you heard it.
- **Up next syncs** through your encrypted cloud folder: queue on one
  device, find the same order on the others, even offline.
- **Stream from Plex** without downloading first; your Plex token never
  appears in a player URL.
- **Return Trail recap**: with a transcript, each passage to revisit shows
  what was said in it; only what you actually heard, never what you skipped.
- **Search by meaning** (desktop): find a passage in a transcript by what
  it is about, with CrispEmbed on your computer, and jump to it.
- **On-device transcription** (desktop): transcribe your downloaded books
  with CrispASR, search the text and jump to any line.
- **On-device transcription on phones**: the same on Android (64-bit) and iOS,
  with the recognizer built in. Pick a model in Settings; it is downloaded only
  when you tap it, and your audio stays on the phone.
- **Search by meaning on phones**: the same on Android (64-bit) and iOS. The
  model for all languages also finds passages in another language than the
  question.
- **Search by meaning** on the desktop now tells passages from questions for
  models that expect it (E5, BGE, Nomic, Jina v5 and others). Books indexed
  with such a model are indexed again.
- **A–B replay**: mark a passage and have it repeat.
- **Notes as Markdown**: export a book's bookmarks and notes by chapter,
  with timestamps.
- **Browser player reads aloud**: open a DRM-free EPUB or text file and
  have it read by a voice on your device; your place is remembered.
- **Read aloud**: import your own DRM-free EPUB or text files and have
  them read by a voice on your device; your place is kept by sentence.
- **Stream from WebDAV and Nextcloud** without downloading first; your
  password never appears in a player URL.
- **Jellyfin**: stream or download audiobooks and albums from your Jellyfin
  server, respecting its download permission, and resume on another
  device through Jellyfin progress sync.
- **Bookmarks sync** through your encrypted cloud folder: add, edit and
  delete on one device, see it on the others. Offline edits are never lost.
- **Shortcuts to other services**: keep a title's share link from another
  app; it opens there, labeled with where it goes.
- **Report plays to Navidrome/Subsonic** (opt-in per server): each
  finished track is reported once, also when it was played offline.
- **Navidrome/Subsonic playlists**: stream or download a playlist in its
  own order.
- **Audiobookshelf progress sync**: share your place and listening time
  with the server; another device resumes in the right track. Concurrent
  changes ask which to keep; an open book is never moved; replayed uploads
  never double-count listening time.
- **Stream from Audiobookshelf and Navidrome/Subsonic** without
  downloading first (Android, iOS, macOS with the standard speed processor).
  Download later for offline listening: the book keeps its place, bookmarks
  and listening record. CLI: `stream`, `download-streamed`; `status` shows
  `streaming` and `canStream`.
- **`crisperplayer direct`**: browse, inspect and download from any
  supported server straight from the command line in pure Dart, without the
  app running or a saved connection (secrets via stdin).
- Audiobookshelf v2.39.0 and Navidrome 0.65.0 verified live; an unscanned
  Navidrome library now shows as empty instead of an error.
- **Audiobookshelf** (CP-03a): connect as a normal user (password, or API
  key), browse book libraries page by page, and download a book's tracks in
  server order with its title, authors and chapters. Downloads happen once;
  listen-only accounts get a clear refusal. Shared with the CLI.
- **Navidrome / Subsonic** servers: browse artists, albums and songs and
  download albums as offline music (salted-token or API-key sign-in; the
  password is never sent). Accounts without the download role are told so.
- **Podcast automatic downloads** per show, on refresh, newest first (three
  per show and refresh), within a storage limit set in Settings (default
  1 GB, usage shown); nothing is deleted automatically. CLI: `podcast-auto`.
- **Podcast chapters and transcripts** (Podcasting 2.0): publisher JSON
  chapters replace embedded ones on download; timed transcripts (WebVTT, SRT,
  JSON) open from the player, follow playback and seek on tap. A missing or
  broken extra file never blocks the episode. Database schema 14.
- **Find podcasts**: search Apple Podcasts (no account) or Podcast Index
  (with your own free API key, kept in secure storage; trending shows when
  nothing is typed), see details and subscribe to the publisher's RSS feed.
  Feeds' Podcasting 2.0 `podcast:license` is stored and shown (schema 13).
  Optional podcast artwork shares the station-logo setting.
- **Radio station gallery**: type to filter instantly by name or genre;
  filter by region (with flags), language and minimum bitrate; sort by
  popularity, name or quality; HTTPS only. Stations show badges for country,
  connection (HTTPS/HTTP), format, bitrate/quality and HLS, and tapping one
  opens its details. Saved stations keep these details (schema 12); stations
  added by link record the format and bitrate their stream announces.
  Optional station logos (Settings, off by default; loaded from the stations'
  own servers).
- Fixed stations that stayed on "Connecting…" while already playing: an
  advancing position now counts as playing.
- iOS onboarding no longer asks for Android-only notification and audio-file
  permissions, which iOS could never grant (and which therefore never
  appeared in Settings). It explains that iOS asks for Local Network access
  when you first connect to a NAS or Plex server.
- Added **LibriVox** search and import (CP-05): search public-domain
  audiobooks by title or author with a language filter, see readers,
  translators and the catalog link, and add a project as one offline
  multi-part book in catalog order. A title imports once (database schema
  11). CLI: `librivox-search`, `librivox-import`.
- Added a bundled **offline station catalogue**: the 30,000 most played
  stations from the public-domain Radio Browser data, searched locally by
  default (no network, no play reports); **Online directory** and
  `radio-search --online` reach the live directory. Rebuilt with
  `tool/build_radio_catalogue.dart`. About and the license page credit Radio
  Browser.
- Added **podcast subscriptions** by publisher RSS link (CP-04a): episodes
  newest first, conditional refresh (ETag/Last-Modified), GUIDs scoped per
  feed with enclosure fallback, and on-demand offline download into the
  library (author set to the show). Repeated or concurrent downloads reuse one
  book. **Private feeds** keep their link in secure storage only; neither the
  link nor its episodes enter backups, the database or CLI output. Desktop CLI:
  `podcasts`, `podcast-subscribe`, `podcast-refresh`, `podcast-episodes`,
  `podcast-download`, `podcast-unsubscribe`. Database schema 10.
- Added **OPML** import and export of podcast subscriptions (GUI toolbar and
  `podcast-import-opml` / `podcast-export-opml`). Export never includes
  private feeds; import merges duplicates and reports unreachable feeds.
- Added desktop CLI **radio** commands (`radio`, `radio-add`, `radio-import`,
  `radio-export`, `radio-search`, `radio-play`, `radio-stop`,
  `radio-favorite`, `radio-rename`, `radio-delete`); `status` reports the
  playing station and `sleep` accepts stations.
- Added **station search** in the community Radio Browser directory (by name,
  genre, country or language, with an https-only filter). Results can be
  tried without saving or added to your stations. Server discovery, failover,
  a versioned User-Agent and play counting follow the directory's client
  guidance; searches are cached briefly and answers are size-bounded. See the
  privacy policy for what is sent.
- Added **AirPlay**: the audio session now uses the long-form route-sharing
  policy, so iOS offers AirPlay 2 destinations, and the player and radio card
  show the system AirPlay button (iOS). macOS uses the system Sound output.
- Radio now plays on Apple devices with a portable speed processor selected.
  A separate standard player takes the live stream, because portable
  processors read downloaded files only. System controls follow whichever
  player is active and offer no skip/seek for live media.
- Android Auto/CarPlay browsing and search include saved stations, and the
  Watch/widget snapshot shows the station and its now-playing text.
- Added **internet radio** (CP-06, first step). Save stations from a stream link
  or a broadcaster's M3U/PLS playlist link, import M3U/PLS files, star
  favorites and export them as M3U. A station plays as live media: the player
  shows **LIVE** and any ICY now-playing title, pausing releases the stream,
  Play rejoins the broadcast, and a dropped stream reconnects with bounded
  backoff before reporting an error. Stations record no progress, history,
  bookmarks, coverage or journal entries, and the previous book's place is
  saved first. Speed stays at 1.0× and the sleep timer offers duration modes
  only. Stations are included in metadata backups; links with embedded
  credentials are refused. Schema 9 adds the station table. Apple builds allow
  plain-HTTP **media** loads only (`NSAllowsArbitraryLoadsForMedia`). Playback
  is available on Android, iOS and macOS; Windows/Linux await the bounded
  network reader (CP-02d). No new dependency was added. See
  [internet radio](docs/RADIO.md).

- Replaced the macOS credential fallback with an explicit credential backend.
  The default system mode uses the data-protection keychain and never the
  login keychain; **Settings → Credentials** can also select a dedicated
  keychain file or session-only storage. The choice applies after restart, and
  no backend silently falls back when it is unavailable. Local signed builds
  pin the `brickwright-build` keychain through `scripts/macos_local.py`. See
  [credential storage](docs/CREDENTIAL_STORAGE.md).

- Onboarding now offers **Import music album** as well as audiobook import, and
  reports imported books and albums separately.

- Added local **music libraries** alongside audiobooks. Import an album or music
  folder, browse by album or artist, and play a track list with remembered
  shuffle and repeat settings. Embedded title, artist, genre, year, disc and
  track tags order albums and populate editable album details. Music uses
  track navigation and a 1.0× default speed, while chapters, bookmarks, Return
  Trail, the listening map and long-form automatic bookmarks remain
  audiobook-only. Launch restore now prefers the most recently played
  audiobook, so listening to an album preserves a partially heard book's place.
  The schema-8 migration keeps earlier imports as audiobooks. Gapless playback
  remains unadvertised pending backend qualification. See
  [local music behavior](docs/MUSIC.md).

- Added experimental **WSOLA** Android speed processing through a maintained
  portable Chromium BSD-3-Clause fork. The same streaming core supports host
  WAV comparisons. The extraction retains exact upstream sources, Git blob
  hashes, original notices and reproducible reference checks; it adds no
  Chromium browser runtime, mpv, or external GPL/AGPL dependency. Sonic remains
  the default and the selection applies after restart.

- Added final Android APK evidence checks for native hashes/dependencies,
  ABI and 16 KB alignment, loader-reachable JNI exports, retained DEX native
  declarations, exact pinned-NDK C++ runtime bytes and packaged notices.
  Debug, R8 release and actual signed release build paths prepare and verify
  the notices; the reports remain separate from release/license approval.
- Connected **Listening map → Playback dates** to the dated journal for an
  exact physical point or range. Real play-throughs and Return Trail replays
  remain separate; seeks and pauses are excluded. Lookup leaves playback
  unchanged, composes with date filters and preserves safe paused navigation.
- Added complete filtered **CSV and JSON journal reports**, with source and
  destination paths omitted by default, exact UTC/offset/position records,
  streamed encoding and spreadsheet formula protection. Reports are separate
  from restorable library backups. Book deletion now explicitly discloses the
  bookmarks and listening memory it removes.
- Selected Xcode 26.2 in Apple audio CI to satisfy the existing
  `device_info_plus` SDK requirement; macOS native algorithm tests already
  passed on the preceding checkpoint.
- Added experimental **Bungee Basic** and **Signalsmith Stretch** Android speed
  processors through a real Media3/JNI PCM pipeline. Sonic remains the default;
  processor changes apply after restart. Native modes preserve source timing,
  drain/reset buffered audio and retain saved skip-silence preferences while
  explaining that silence removal requires Sonic.
- Vendored the exact MPL/permissive DSP source closure and original notices,
  with an offline native build, streaming correctness tests, WAV comparison
  renderer and Android compile/JNI CI. No GPL/AGPL external processor was added.
- Corrected the distribution checker to honor the owner's confirmed authority
  and existing App Store permissions for CrisperPlayer and `crisp_storage`.
  External dependencies remain checked independently.
- Added an optional **Apple Spectral** speed processor alongside Time Domain on
  iOS/macOS, using a documented patch to the MIT-licensed just_audio adapter.
  Selection applies after restart and uses the AVFoundation system API.
- Added an external dependency policy excluding GPL-only and AGPL-only grants,
  exact dependency/native evidence checks, and release gates. Project-owned
  CrisperPlayer and `crisp_storage` are covered by the owner's confirmed
  distribution authority; their AGPL notices are preserved and do not block
  the policy. External dependency checks still apply to their complete graph.
- Added an optional **Listening journal** with persistent dated playback,
  separate replays, stops and explicit source/destination jumps; date and book
  filters; a year-ago shortcut; pagination; and paused historical navigation
  protected by a saved-place bookmark. Schema seven adds validated journal
  backups and stable checkpoint IDs without automatic expiry.
- Added exact speed entry and 0.05× adjustments, listening-time estimates and
  supported Windows/Linux Automatic versus Legacy scaletempo processing choices.
  Desktop processor changes apply on restart; platform-specific behavior is
  documented in [speed processing](docs/SPEED_PROCESSING.md).
- Made full metadata exports transactionally consistent and routed history
  clearing through the playback coordinator so pending writes cannot restore
  deleted history. See [journal behavior](docs/LISTENING_JOURNAL.md).
- Added **Listening map** with cumulative played sections, visible gaps, unique
  coverage percentages, per-track timelines and deliberate paused navigation.
  Schema six preserves coverage beyond the recent replay buffer and includes it
  in migration, history deletion, managed-file adoption and metadata backups.
- Added **Return Trail** in the native player and desktop CLI: inspect and replay
  short passages previously played on the device while protecting the normal
  resume point, then return paused or explicitly continue from the reviewed place.
- Added bounded local passage recording, schema-five migration and backup/restore
  support. Clearing listening history also clears recorded passages.
- Added regression coverage for protected progress, decoder failures, transition
  races, sleep timers, unknown durations, source gaps and accessible player controls.
- See [feature behavior](docs/RETURN_TRAIL.md),
  [validation and screenshots](docs/RETURN_TRAIL_VALIDATION.md), and the
  [product rationale](docs/design/RETURN_TRAIL.md).

## [0.1.0]

### Added
- **m4b chapter parsing & cover art** — parse chapter metadata from m4b files and display embedded cover artwork in the player and library
- **Sleep timer with End-of-Chapter (EoC)** — stop playback at the end of the current chapter, in addition to fixed-duration presets (15/30/60 min)
- **Smart rewind** — automatically rewind a configurable number of seconds when resuming playback after a pause, so you never lose your place
- **Onboarding flow** — first-launch experience introducing core features and guiding users to import their audiobooks
- **Library sorting** — sort library by date added, last played, title, author, or duration
- **48 unit and widget tests** covering chapter parsing, database, format utilities, playback logic, sleep timer, and UI widgets

## 0.1.0+18

- Reused the Filen macOS sandbox patch from CrispCloud, avoiding unsafe Homebrew OpenSSL loading; verified native AES-GCM round trips and rejection of modified ciphertext.

## 0.1.0+17

- Corrected companion embedding order before Flutter thinning, fixing the Watch host archive dependency cycle.

## 0.1.0+16

- Added upload QR pairing, mobile keep-awake behavior, on-device progress, resumable large-file chunks and duplicate-import protection.
- Corrected Filen root discovery and Internxt filename/download handling after live-account acceptance tests.

- Fixed Android release startup failure caused by R8 renaming or removing Kotlin coroutine types and runtime helpers used by SharedPreferences JNI; added an emulator startup gate for the release APK.

- Added foreground browser-to-device audiobook uploads with per-session access codes, streaming transfers and normal library import.

- Added Filen, Internxt and Nextcloud offline sources and secure SDK session refresh.
- Added opt-in Plex progress and encrypted provider-folder progress with conflict resolution and CLI parity.
- Added Android Auto browsing, an Android playback widget and native Apple companion integrations with explicit provisioning requirements.
- Prepared draft App Store metadata, corrected privacy documentation and added optional trusted desktop-signing automation.
- Included cloud SDK source/license notices in About and compiled CLI bundles.
