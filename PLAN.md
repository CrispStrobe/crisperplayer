# CrisperPlayer development plan

CrisperPlayer is a local-first player for audiobooks and other long-form listening. The next milestone is to let someone open an audio link, listen from their own audiobook server and subscribe to a publisher's feed. The test of each addition is whether the listener can start, stop and find their place again.

The native apps already import files and download from Plex, WebDAV, SFTP, SMB, Filen, Internxt and Nextcloud. They share playback coordination, a SQLite library and desktop CLI operations. The Pages site is a separately deployed browser player with IndexedDB. Keep the existing progress, bookmarks, Return Trail, listening map, opt-in journal and personal-cloud sync usable for existing libraries. [Native architecture](docs/ARCHITECTURE.md) · [Browser player](docs/WEB_PLAYER.md) · [Sync](docs/CLOUD_SYNC.md)

## First delivery

The native SMB restore, temporary browser playback and native/CLI offline import are implemented. Their regression tests live in `test/database_migration_test.dart`, `tests/web/player.spec.js`, `test/direct_audio_import_test.dart`, `test/desktop_control_test.dart` and `test/library_browser_test.dart`. The next native playback task is CP-01b together with CP-02c. CP-03a and CP-04a can start independently using offline import.

| ID | Work and starting point | Done when |
| --- | --- | --- |
| CP-01a | Repair native source identity on metadata restore. Compare the origins written by the server download service with the schemes accepted by the database importer. Start with SMB. | A backup containing a downloaded SMB book, its original server/item identity, a bookmark and a second book restores into a fresh database. An invalid origin rolls back the import. Restoring metadata makes no network requests and requires no account secrets. |
| CP-02a | Add **Open audio link** to the Pages player. Use the browser's media element for a user-supplied direct HTTPS audio resource. The first delivery is a temporary listening session. Keep the locator out of the local library and metadata exports. | A browser test opens an HTTPS WAV fixture, observes advancing playback, pauses and seeks when the media supports it. Invalid input and unavailable media give a recoverable error. Live/unknown-duration media has honest controls. Returning to a local book restores its place and bookmarks, and a reload forgets the link. |
| CP-02b | Add **Download audio link** to native Import and the desktop CLI for a finite, authorized audio file. Reuse managed import, chapter extraction and existing format support. Accept URLs with expiring signatures without storing the locator. | GUI and CLI reach the same downloader and return an offline book. Test a finite WAV, redirect handling, truncated/oversized input and failure cleanup. A signed URL and its query stay out of status, history, logs and backup. A slow transfer can be cancelled without interrupting playback. |

## Native streaming and source identity

Implement these tasks alongside the first server integration. Introduce interfaces when the second playback path needs them. A local file path, the stable identity of a provider's item/track, and a temporary media URL have different lifetimes.

| ID | Depends on | Scope | Definition of done |
| --- | --- | --- | --- |
| CP-01b | First tracked stream | Extend the native library representation with stable source and track identities, optional managed file and an ephemeral playback locator. Resolve capabilities per item, account, active backend and actual media response. Reuse the existing coordinator for play, pause and navigation. | Migrate an existing SQLite library and round-trip an older backup. Switching one recording from streamed to downloaded preserves its resume point, bookmarks and recorded coverage. Unknown duration, seek support, offline permission, waveform eligibility and available speed processing surface consistently in GUI, CLI and system controls. |
| CP-02c | CP-01b | Implement direct seekable network playback first on a native backend with URL support. Exercise Android Media3 and Apple AVQueuePlayer separately. The existing portable Apple processors and Windows/Linux Glint pipeline read local files. Use explicit offline import on these paths until a bounded network reader is separately qualified. | A range-capable fixture starts before the complete book transfers, seeks into a later chapter, resumes after interruption and records only played ranges. Verify absent range support, changed media, expired credentials, buffering and an interrupted connection. Show actual availability on each target. Preserve the chosen speed processor and never send credentials on an unauthorized redirect. |
| CP-02d | CP-02c | Qualify a bounded seekable network reader for desktop against the existing decoder, with the same source clock used for local playback. | On Windows and Linux a long supported recording starts before download finishes, seeks correctly and obeys a measured buffer limit. Match a known local fixture after seeks, handle lost connections, and document the tested profiles and runtime restrictions. |

## Audiobookshelf, podcasts and public catalogs

| ID | Depends on | Scope | Definition of done |
| --- | --- | --- | --- |
| CP-03a | Existing managed import | Add Audiobookshelf to Servers & NAS. Authenticate as a normal user, store credentials in the platform store, paginate books, display editions, tracks and chapters, and download when that user has permission. Share it with the CLI. Pin a released server version as the contract fixture. | Test login/refresh/revocation, two pages of results, a multi-track book, duplicate download and a streaming-only account. Compare chapter order against the server. A completed download plays in airplane mode. Record the tested server version. [Client FAQ](https://audiobookshelf.org/docs/faq/app/) · [Authentication](https://audiobookshelf.org/docs/documentation/server-management/api-keys/) |
| CP-03b | CP-03a, CP-02c | Add Audiobookshelf playback sessions and progress exchange. Map server book time to physical track offsets. Reuse the conflict-handling conventions from Plex/folder sync. | Two clients resume the same recording across a track boundary. Offline changes and simultaneous updates produce a predictable conflict choice. Replayed requests do not duplicate play time. Remote progress never silently seeks an active local session. Compare current tagged server behavior with the [API reference](https://api.audiobookshelf.org/), which upstream labels unmaintained. |
| CP-04a | Existing managed import | Subscribe by publisher-provided RSS URL. Parse ordered audio enclosures, scope episode GUIDs to the subscription, fall back to enclosure identity when needed, and refresh conditionally. Offer on-demand authorized offline import in native GUI and CLI. | A fixture feed with repeated GUIDs across feeds, missing GUID, changed title, malformed episodes and multiple updates produces the expected library. Refresh and retry do not duplicate downloads. Private feed locators remain in secure storage and out of ordinary exports and diagnostics. [RSS 2.0](https://www.rssboard.org/rss-specification) |
| CP-04b | CP-04a | Import/export public subscriptions with OPML, add user-selected automatic downloads with a storage limit, and display publisher-provided chapters and timed transcripts. | OPML round-trips public subscriptions, duplicates merge, private feed URLs are excluded by default, the download limit is enforced, and a timed chapter/transcript opens at the correct moment. A missing auxiliary file leaves the episode playable. [Podcast namespace](https://podcasting2.org/docs/podcast-namespace) |
| CP-05 | CP-04a | Search LibriVox by title, author and language, then open the selected project's RSS feed through the same audio import path. Display the catalog link, readers and translator where supplied, plus the territorial scope of the public-domain information. | A multi-reader title imports once with catalog order and credits. Cache results, paginate within the documented limit and honor server pacing. Use a checked-in metadata fixture in CI and record a separate live smoke check. [Catalog API](https://librivox.org/api/info) · [Territorial rights](https://librivox.org/pages/public-domain/) |

## Subsequent independently shippable tasks

Select one track per PR after the dependencies are available. These use the user's own media, publisher-authorized delivery, openly licensed inputs, or the provider's official playback facility.

| ID | Depends on | Scope and acceptance criteria |
| --- | --- | --- |
| CP-06 | CP-02c | Live radio. Add a user-supplied station URL, single-station M3U/PLS support and favorites before adding directory search. Exercise a generated live fixture that disconnects and resumes. Show live status, station metadata and sleep timer. Enable seek only when a real seekable window exists. Verify an authorized station and its terms before featuring it. [Radio Browser API](https://api.radio-browser.info/) |
| CP-07 | CP-01b, CP-02c | Jellyfin. Browse a user's own audio library, resolve direct play, honor download permissions and report position. Test a restricted user, expiry, a multi-track recording and two-device resume against a pinned server. [Jellyfin API](https://api.jellyfin.org/) |
| CP-08 | CP-01b, CP-02c | OpenSubsonic. Use a pinned Navidrome server for artist/album navigation, ordered playlists and streaming. Respect its download role, and report each play once through one supported mechanism. Verify with downloads enabled and disabled. [Navidrome methods](https://www.navidrome.org/docs/developers/subsonic-api/) |
| CP-09 | CP-08 or a local music collection | Add album/artist views and a music queue with shuffle and repeat. Make long-form resume and chapter behavior specific to the selected content. Test returning to a partially heard audiobook after playing an album. Qualify gapless playback with adjacent known samples on each supported backend before advertising it. |
| CP-10 | Local library | Read aloud from user-supplied DRM-free EPUB and plain text using an installed system voice. Retain spine/paragraph/sentence positions independently of voice and speed. Verify a multi-chapter book, restart, screen-reader labels and a missing voice. Add text-based PDF separately once reading order is tested. [EPUB specification](https://www.w3.org/TR/epub-33/) |
| CP-11 | Local library | Optional on-device CrispASR for authorized recordings. Start with timed text, literal search and jump-to-time. Check the actual model and runtime redistribution terms, offer cancellation and transcript deletion, and keep audio local. Test two speech passages and ensure cancelling leaves playback and bookmarks usable. |
| CP-12 | CP-11 or publisher transcripts | Add passage search using an optional local CrispEmbed model, A–B replay, and Markdown export of personal notes with chapter and timestamp. Evaluate retrieval on a fixed set of known queries. Search results must seek to the original passage. For optional Return Trail transcript recaps, constrain input to the recorded heard intervals and test a deliberately skipped spoiler. |
| CP-13 | Existing encrypted folder sync | Extend encrypted personal-folder sync to manual bookmarks first. Give them stable IDs and deletion records. Test offline edit/delete conflicts on two devices and compatibility with old progress files. Queue sync and opt-in journal/coverage roaming each need their own merge, retention and privacy tests. |
| CP-14 | Each released source | Bring supported features to the static browser incrementally. Use browser media, storage and cross-origin capabilities as observed. Test permission denial, a blocked origin and storage loss, preserve local-only operation, and document which capabilities the native editions provide. |
| CP-15 | Optional music track | Prototype Apple Music playback on a supported Apple target using MusicKit, explicit user authorization and subscription checks. Use only MusicKit-exposed controls and provider-owned playback. Test a subscriber, unavailable item and revoked authorization on device. Review the exact distribution terms before proposing additional platforms. [MusicKit](https://developer.apple.com/musickit/) |
| CP-16 | No service credentials | Let users keep ordinary provider-supplied title links as external shortcuts. Label the action with its destination and let the OS open the HTTPS link. A shortcut opens the intended title and contributes no fabricated local progress, playback time or offline availability. |

> **CP-09 local-collection checkpoint.** Album and artist views, explicit music
> import, a track queue, remembered shuffle/repeat, content-specific long-form
> behavior and audiobook-preferring launch restore are implemented. Gapless
> playback is not advertised while backend qualification remains open, and
> CP-08 provider-backed browsing is not included in this checkpoint.

> **CP-06 first checkpoint.** User-supplied station links, single-station
> M3U/PLS resolution and file import, favorites with M3U export, live status,
> ICY now-playing text, bounded automatic reconnect and duration sleep timers
> are implemented on the just_audio backends (Android, iOS, macOS), together
> with Radio Browser directory search, AirPlay (long-form session and an iOS
> route picker), car/watch station access and a separate live player for
> Apple portable processors. MP3 and AAC stations, including HLS, can
> be paused and rewound on every platform; the iOS simulator passes the radio
> test since just_audio reports a live stream's length as unknown. Ogg Vorbis,
> Opus and FLAC stations can be rewound on Android, Windows and Linux, and Ogg
> Vorbis and Opus on macOS and from iOS 26 (iOS 18 plays them directly). Windows and Linux decode Ogg Vorbis, Opus and
> FLAC stations and files with Glint; real stations of each kind were played
> through the decoder. Remaining: AirPlay and a car exercised on device. The
> bundled offline catalogue (30,000 most played stations from the
> public-domain directory data, searched locally by default, rebuilt with
> `tool/build_radio_catalogue.dart`) is done. [Radio](docs/RADIO.md)

> **CP-11 desktop checkpoint.** The user's own CrispASR program and model
> transcribe downloaded books on the computer, track by track into book
> time, with cancellation that stores nothing, deletion of generated
> transcripts, literal search and jump-to-time, in the app and CLI. The
> live test with two spoken passages passed with CrispASR 0.8.55 and
> Whisper tiny. On Android (64-bit) and iOS, CrispASR's Whisper core is built
> into the app, with models downloaded on request. A run on physical phones
> remains.
> [Transcription](docs/TRANSCRIPTION.md)

> **CP-12 partial checkpoint.** A–B replay in book time, across files;
> it jumps back only when playback itself crosses B, and clears when the
> book changes. Personal notes export as Markdown by chapter with
> timestamps, in the app and the CLI. Passage search and transcript recaps
> followed, after CP-11 (below). [Notes and replay](docs/NOTES_AND_REPLAY.md)

> **CP-12 passage search checkpoint.** Any transcript (generated or a
> publisher's) is split into passages of about 30 seconds and embedded on
> the desktop with the user's own CrispEmbed program and model; the index
> is a file per book that records the model and transcript hash and is
> rebuilt when either changes. Results seek to the passage start, in the
> transcript sheet and the CLI (`passage-index`, `passage-search`). A
> fixed set of eight known queries with all-MiniLM-L6-v2 found all eight
> at rank 1. On Android (64-bit) and iOS an embedder is built into the app, with
> models downloaded on request. A run on physical phones remains.

> **CP-12 recap checkpoint.** With a transcript, each Return Trail passage
> shows the lines lying wholly inside its heard, anchor-capped range; the
> transcript's own words, no model. Tests cover a deliberately skipped
> spoiler, a line beyond the place, lines cut by clip edges, unknown earlier
> track lengths and later tracks in book time. CP-12 is complete on the
> desktop. [Return Trail](docs/RETURN_TRAIL.md#transcript-recap)
> [Search by meaning](docs/PASSAGE_SEARCH.md)

> **CP-14 checkpoint.** The browser player reads DRM-free EPUB and text
> aloud with on-device Web Speech voices, keeping the place per file
> without storing the text. No-voice, vanished-voice, denied-storage and
> local-only cases are covered by Playwright; the docs now list what the
> browser and the apps each provide. [Browser player](docs/WEB_PLAYER.md)

> **CP-14 listening tools.** The browser player gains a sleep timer (15–60
> minutes or end of track, which stops the auto-advance), A–B replay within
> a track (cleared on another track) and bookmarks exported as Markdown by
> track, all local; Playwright covers each with a mocked clock. A browser
> listening map records only continuously played ranges per track (a seek
> leaves a gap), persists with the book and can be cleared. Bookmarks take a
> free-text note, kept in progress backups; a restore that meets the same
> bookmark keeps both notes.

> **CP-10 checkpoint.** DRM-free EPUB and plain text read aloud with the
> system voice (AVSpeechSynthesizer, Android TextToSpeech) through the
> app's own channels. The place is kept by chapter/paragraph/sentence
> regardless of voice and speed; restart, a missing voice and screen-reader
> labels are tested. Windows/Linux voices and PDF followed (below);
> on-device voice checks remain. [Read aloud](docs/READ_ALOUD.md)

> **CP-10 desktop voices.** Windows reads with its built-in synthesizer
> through one long-lived PowerShell (text on stdin, data as JSON lines);
> Linux with espeak-ng. Stand-in scripts test both engines, and a live
> espeak-ng run speaks German into a WAV file. PDF followed; an on-device
> Windows check remains.

> **CP-06 Windows/Linux checkpoint.** Live radio plays on the native desktop
> backend: MP3, AAC and AAC+ stations through the relay, ICY titles in time with
> the audio, non-blocking reads, and the existing reconnect. HLS stations
> are joined into one stream by the relay. The last 30 minutes are kept in
> memory, so a station can be paused and rewound. Tried with real catalogue stations on
> Ubuntu. A physical Windows/Linux machine with a sound card remains.
> [Radio](docs/RADIO.md#windows-and-linux)

> **CP-02d checkpoint.** The desktop decoder streams seekable recordings:
> range requests through the loopback relay (which owns TLS and a 20 s stall
> timeout), 64 KiB blocks with read-ahead, at most 8 MiB held, three
> reconnects before an error. Network PCM equals file PCM after seeks (M4B,
> FLAC, WAV); a start and a seek read under 5% of ten minutes of audio; a
> whole recording stays within a 1 MiB test limit. Constant-bitrate
> MP3 streams with computed, verified frame positions; variable-bitrate MP3 and
> ADTS stay download-only (their index needs a full scan). Tested on the
> Windows/Linux CI runners, and with real LibriVox and radio servers on Ubuntu
> through PulseAudio's null sink; a Windows machine and physical sound cards
> remain.
> [Streaming](docs/STREAMING.md#windows-and-linux)

> **CP-10 PDF.** Text-based PDFs read aloud through the app's own PDF
> reader (no renderer, no new package): fonts decoded through ToUnicode or
> their encoding, lines and paragraphs from positions, running heads and
> page numbers dropped, chapters from the outline, empty-password
> encryption opened. Fixtures from Chromium, LibreOffice and qpdf, plus
> hand-built PDFs, are tested; `crisperplayer read-text` shows the result.
> [Read aloud](docs/READ_ALOUD.md)

> **WebDAV/Nextcloud streaming.** Folders stream through a loopback relay
> that adds the credentials, keeps redirects on the server's origin and
> passes ranges; checked live against an rclone WebDAV server. Plex albums
> stream through the same relay with the `X-Plex-Token` header (original
> part files, ranges; no token in any URL), tested against a fake Plex
> server; a live Plex Media Server check remains. [Streaming](docs/STREAMING.md)

> **CP-07 checkpoint.** Jellyfin book and music libraries browse, stream
> (original file, range-seekable) and download per the account's download
> permission; revoked sessions sign in again once. Live-checked on Jellyfin
> 12.4.0 with a restricted user. Two devices resume through the server's
> per-track places with the shared three-way merge. [Jellyfin](docs/JELLYFIN.md)

> **CP-13 checkpoint.** Manual bookmarks sync through encrypted folder sync
> with stable ids, vector clocks and deletion records. Offline edit/delete and
> edit/edit conflicts converge on both devices without losing a note, and
> older progress files and clients stay compatible. Queue sync and journal and
> coverage roaming followed as separate items (below). [Cloud sync](docs/CLOUD_SYNC.md)

> **CP-13 queue checkpoint.** The Up next queue syncs as one ordered list of
> content identities with a vector clock. Books a device lacks, or has not
> measured yet, keep their place; deleting a book locally removes it nowhere
> else; concurrent offline edits merge three-way against the last agreed list
> and converge on both devices. Tests cover order, retention, convergence and
> that no title reaches the folder. Journal and coverage roaming followed.

> **CP-13 coverage checkpoint.** Opt-in **Share the listening map** syncs
> each book's per-track heard ranges by content identity. Ranges join by
> union without filling gaps; a clear on one device (a vector of clears per
> book) clears the shared map everywhere, while concurrent clears keep both
> sides' later listening. Turning it off removes this device's older
> snapshots. Tests cover opt-in on both sides, union, clear propagation and
> the purge.

> **CP-13 journal checkpoint.** Opt-in **Share the listening journal**
> syncs entries by id and content identity, without titles; growing entries
> keep their latest end, a clear removes earlier entries everywhere while
> later ones survive, and only the newest 5,000 are shared (older ones are
> never deleted elsewhere). Turning it off purges this device's snapshots.
> CP-13 is complete.

> **CP-16 checkpoint.** Settings → Shortcuts to other services keeps
> provider share links (HTTPS only; links with credentials or sign-in tokens
> are refused) labeled with their destination and opened by the OS. They
> carry no progress, playback time or offline availability, and travel in
> backups with the same validation.

> **CP-08 checkpoint.** Subsonic albums browse, stream and download, the
> download role is respected, and finished plays are reported once through
> `scrobble` via a durable outbox (live-checked on Navidrome 0.65.0).
> Ordered playlists stream and download in their own order. [Subsonic](docs/SUBSONIC.md)

> **CP-03b checkpoint.** Audiobookshelf progress sync in book time with
> track mapping, the Plex three-way merge and conflict choice, no seeks of
> an open book, and idempotent listening-session upload (checked on
> v2.39.0). Shared panel and CLI with Plex. [Audiobookshelf](docs/AUDIOBOOKSHELF.md)

> **CP-01b / CP-02c checkpoint.** Audiobookshelf and Subsonic books and
> albums stream through just_audio (Android Media3, Apple AVQueuePlayer)
> with stable secret-free track locators, play-time authorized URLs, one
> automatic reconnect and redacted errors; downloading keeps the same book,
> place, bookmarks and coverage; file-only backends refuse clearly. On-device
> qualification remains; Plex and WebDAV streaming followed. [Streaming](docs/STREAMING.md)

> **CP-08 (offline part).** Subsonic/OpenSubsonic servers browse and
> download albums as offline music with token or API-key sign-in and the
> download role respected; live-tested against Navidrome 0.65.0. Streaming
> and play reporting followed with CP-02c.
> [Subsonic](docs/SUBSONIC.md)

> **CP-03a checkpoint.** Audiobookshelf connects as a normal user
> (password with session renewal, or API key), pages through book
> libraries, downloads multi-track books once in server order with server
> chapters, and refuses listen-only accounts clearly; GUI and CLI share the
> connection. Live-tested against Audiobookshelf v2.39.0, including session
> renewal and API-key revocation. [Audiobookshelf](docs/AUDIOBOOKSHELF.md)

> **CP-05 checkpoint.** LibriVox search (title prefix, author, local
> language filter, paced and cached), details with authors, translators,
> readers, catalog link and the territorial rights note, and one-time import
> of a project's RSS audio as one book in catalog order are implemented in
> the GUI and CLI, with fixtures in CI and a recorded live smoke check.
> [LibriVox](docs/LIBRIVOX.md)

> **CP-04a checkpoint.** RSS subscriptions with iTunes fields, per-feed GUID
> scope with enclosure fallback, conditional refresh that keeps episodes a
> publisher removed, de-duplicated on-demand downloads into the library and
> private feeds held only in secure storage (absent from the database,
> backups and CLI output; enclosures re-read at download time) are implemented
> in the native GUI and CLI. Enclosure downloads may follow HTTPS redirects to
> other hosts (measurement prefixes, CDNs); http:// enclosures are fetched
> over https. Parsing was smoke-checked against two large public feeds, and
> a real enclosure's four cross-host HTTPS redirects were traced. CP-04b
> is implemented: OPML import/export of public subscriptions (private feeds
> never exported), per-show automatic downloads within a storage limit that
> never deletes, and publisher JSON chapters and timed transcripts that open
> at the right moment; a missing auxiliary file leaves the episode playable.
> [Podcasts](docs/PODCASTS.md)

## Release and validation work

- **Desktop AAC.** No AAC decoder is bundled any more: Windows uses Media Foundation, Linux an installed GStreamer plugin. AAC-LC and HE-AAC play in recordings and radio. Remaining: a check on a physical Windows PC. [Codec assessment](docs/AUDIO_PATENTS.md) · [Dependency policy](docs/LICENSE_POLICY.md)
- **Accessibility and interruptions.** Exercise adding a book, navigating a chapter, pausing, resuming after an interruption and finding a bookmark with VoiceOver and TalkBack on physical devices. Record device, OS, processor and outcome. Validate car and background controls on their actual targets. [Companions](docs/COMPANIONS.md)
- **Evidence for changes.** Extend the nearest unit or integration tests for each new operation. Use the real CLI/control service for desktop operations and Playwright for Pages. Keep CI independent of personal accounts and public servers. Record which platforms, server versions and device behaviors were exercised in the change that delivers them.

## App Store release status and open tasks (2026-12-26)

**Status.** iOS 0.1.0 (build 22) is `IN_REVIEW` at App Review, submitted 2026-12-25, release type *after approval*: it goes live automatically once approved. Build 22 is on TestFlight for the internal and the approved external group. App Store Connect procedures, credentials locations and symptom fixes are in the owner's `../appstore.md`; never print or commit key material. Since build 22, master also has: Rust-only SMB on macOS, the law-level license gate (#71), Android Maven notices, the hosted-runner store screenshot workflow (#68) and 8 new iPad screenshots (#70). CrispCloud's main CI and nightly are green after its #301/#303.

Each task below is one PR. Machine rules: Flutter runs through `dartrun`; this Mac is often overloaded, so prefer CI for builds; remove worktrees after pushing.

| ID | Scope | Done when |
| --- | --- | --- |
| REL-01 | Watch App Review for 0.1.0. On a rejection, read the Resolution Center message, fix or answer it, and resubmit (submitting is the owner's call; ask first). | The version is `READY_FOR_SALE`, or a rejection is answered with the owner's agreement. `../appstore.md` records the outcome. |
| REL-02 | Next iOS version (0.1.1 or 0.2.0). Bump `pubspec.yaml`, update `docs/TESTFLIGHT_NOTES.txt` and `licensing/dependencies.json` (root pubspec hash), then run `ios-release.yml` **without** `license_gate_override` (the gate now passes on its own); add `xcode26_fallback=true` only if `xcode-27` gets no runner (allowed until 2027-04-01). Create the new App Store version, attach the build, upload `docs/store/screenshots/ipad-13` (8 shots, replacing the 5 in set `APP_IPAD_PRO_3GEN_129`) with `scripts/upload_store_screenshots.py`, keep the Watch screenshot. | A build uploads with the gate enforced, the new version has 8 iPad and 8 iPhone screenshots, and it is ready for the owner to submit. |
| REL-03 | Xcode 27 before April 2027. Apple stops accepting Xcode 26 builds then (ITMS-90725). Get `ios-release.yml` green on the `xcode-27` runner (it has had no-runner and wedged-simulator failures), then delete the `xcode26_fallback` input. | A release run on `xcode-27` uploads a build; the fallback is gone. |
| REL-04 | macOS release with Rust-only SMB. Run `release.yml` for a tag (or `workflow_dispatch` dry run) and confirm the new step "Mac app bundles the Rust SMB bridge and no libsmb2" passes on both Mac architectures. Exercise SMB from the Mac app against a NAS. | Both Mac artifacts pass the step; an SMB library downloads and plays in the Mac app. |
| REL-05 | Clear license advisories (none blocks a release). Run `python3 scripts/check_distribution_licenses.py --strict --platform all` after `flutter pub get`: record per-platform binary hashes for the Flutter engine, SQLite, speed processors, speech recognizer and Rust SMB bridge (iOS build 22 is in `licensing/evidence/ios-0.1.0-22.json`), then set `review_status: reviewed` where the evidence supports it. Do not invent evidence. | `--strict` reports fewer advisories, each removed one backed by a recorded artifact. |
| REL-06 | Device validation follow-ups: speed processors (playback, seek, end of stream, interruption, route change) on an iPhone and a Mac; Rust SMB on a physical iPhone against Windows Server and a Synology/QNAP NAS with SMB3 signing and encryption; AirPlay and CarPlay/Android Auto on device. | Each result is recorded with device, OS and outcome in the relevant doc, and the matching follow-up in `licensing/native_artifacts.json` is updated. |
| REL-07 | Slim the iOS Share Extension. It links every plugin statically (`inherit! :search_paths` plus receive_sharing_intent), so SQLite, the speed processors and whisper/ggml ship twice. Give the extension target only what it uses. | The IPA is smaller, the extension still receives shared audio, and the CI simulator acceptance test passes. |
| REL-08 | Local test hygiene: `scripts/tests/test_distribution_licenses.py::test_file_uris_decode_with_platform_converter_and_reject_remote_hosts` fails on macOS because `/var` is a symlink to `/private/var` (compare resolved paths). CrispCloud's `tool` tests have 13 failures on macOS for the same reason. | Both suites pass on macOS and Linux. |
| REL-09 | Android Maven notice upkeep. `android-audio.yml` regenerates `assets/licenses/ANDROID-MAVEN.txt` and fails when it differs. After a Gradle dependency change, rerun `python3 scripts/android_maven_licenses.py --enforce --output … --notice assets/licenses/ANDROID-MAVEN.txt` in CI and commit the result; add a BSD/MIT text under `licensing/maven-notices/<group>/<artifact>.txt` when an artifact lacks it. | The workflow is green after the dependency change. |

Owner decisions, not agent tasks: whether to delete the six ghost Actions runs that cannot be cancelled (crispwright 2026-09-13 and 2026-12-07, CrispCloud 2026-11-24 ×2, CrispOffice 2026-12-07 ×2); whether to ask the CrispASR/CrispEmbed/crispwright sessions to trim their CI load, which keeps the account's runner queue long.
