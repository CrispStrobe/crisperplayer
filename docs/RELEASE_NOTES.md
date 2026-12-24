CrisperPlayer 0.1.0 build 22

- Listening sources: podcasts, LibriVox, a radio station directory with search, and streaming from Audiobookshelf, Subsonic/Navidrome and Plex. Direct HTTPS audio links play, and authorized files can be kept offline.
- Live radio on every platform: pause and rewind live, HLS stations, FLAC and Ogg (Vorbis, Opus, FLAC) stations; a live stream's length is shown as unknown rather than guessed. AirPlay on Apple devices.
- More formats: AAC through the system decoder, HE-AAC books, Ogg Vorbis and Opus files, gapless M4B trimming by the iTunSMPB tag.
- On-device transcription of books on iOS and Android, and transcript search by meaning; no audio leaves the device.
- Read text-based PDFs aloud; A–B replay with notes exported as Markdown; passage search, trail recap and listening-map/journal roaming; queue sync.
- Accessibility: system controls and large-text tap targets tested; the chapter list no longer overflows at large text sizes.
- iOS ships no libsmb2 (LGPL) any more: SMB on iPhone and iPad always uses the bundled Rust engine, which needs SMB3 with signing and, by default, encryption. Saved connections set to libsmb2 or Auto switch to it.
- AirPlay and lock-screen controls: pausing live radio keeps CrisperPlayer as the Now Playing app, so Play on a speaker or receiver resumes it instead of another app.
- The iOS app declares its privacy manifest (no tracking, no collected data).
- Released by owner override of the release license gate, like builds 20 and 21; artifact-level license reviews for the remaining native components (Flutter engine, SQLite, speed processors, Rust SMB, speech recognizer) remain open.

Test radio pause/rewind (also paused from an AirPlay receiver), SMB to a NAS on iOS, a podcast feed, an Audiobookshelf or Subsonic server if you have one, and transcription of a short book on a real device.

CrisperPlayer 0.1.0 build 21

- SMB now uses the Rust engine (crisp_smb / smb2) by default on iOS and macOS, bundled in the app. Saved SMB connections without an explicit choice switch to "Auto": Rust first, libsmb2 only if Rust cannot load (for example on Android). Connections explicitly set to libsmb2 keep it.
- The Rust engine requires SMB3 signing and, by default, encryption, and refuses unencrypted servers unless you opt out. In live tests against an encrypted Samba server it read and wrote byte-exactly and downloaded about three times faster than libsmb2.
- Many parallel transfers in one connection now queue instead of failing.
- About → Licenses lists the Rust crates and their license texts.
- Internal TestFlight build released by owner override of the release license gate; artifact-level license reviews for the native components remain open.

CrisperPlayer 0.1.0 build 20

- Return Trail: protected replay of recently played passages, listening-gap navigation and cumulative coverage, with native controls and CLI support.
- Dated listening journal with passage lookup, backups and filtered report export.
- Optional speed processors (Bungee, Signalsmith, Chromium-derived WSOLA, Apple Spectral) with source-accurate positions; the default playback path is unchanged.
- Desktop playback moved from mpv to bounded Dart/Glint decoding (incl. FLAC) and direct native output.
- SMB: backend settings shared between the Player GUI and the desktop CLI; libsmb2 stays the default and the Rust SMB backend remains experimental and unbundled.
- Internal TestFlight build: the new native components are still pending artifact-level license review; this build was released by explicit owner override of the release license gate.

CrisperPlayer 0.1.0 build 18

- Reused CrispCloud’s Filen macOS sandbox compatibility patch; native encryption/decryption and authentication rejection were verified in the Brickwright-signed Mac app.
- Corrected Apple companion embedding order to avoid a Watch archive dependency cycle. The iOS widget remains deferred.
- Fixed Android startup crash in the release APK; release publication now requires an emulator startup and reinstall check.
- Browser-to-device audiobook uploads over trusted Wi-Fi with QR pairing, access codes, on-device progress, mobile keep-awake and resumable large-file chunks; foreground only.
- Filen, Internxt and Nextcloud join Plex/WebDAV/SFTP/SMB offline libraries, using the SDKs shared with CrispCloud. Cloud credentials and refreshed sessions remain in secure storage. Local live-account tests verified Filen and Internxt import, encrypted progress and conflict resolution, plus Internxt session renewal. Nextcloud live-account testing remains pending.
- Optional Plex listening-position sync with persistent offline baselines, explicit conflicts and protection for open books.
- Encrypted progress sync through your own Nextcloud/WebDAV, Filen or Internxt folder. Content hashes match tracks across devices; vector clocks preserve concurrent edits for a choice. No audio uploads.
- Android Auto library/queue/chapter browsing and voice search; Android home-screen playback widget.
- Shared native commands for CarPlay, iOS widget and Watch remote controls. Apple companion distribution remains gated by its entitlement/profiles; independent builds validate the sources. Watch controls the iPhone, without standalone audio playback.
- Desktop CLI parity for both sync modes and every cloud connection; package/SDK license notices updated.
- Release automation supports verified Developer ID/notarization and Windows Authenticode when the required certificates are configured. Without those credentials, Windows downloads remain unsigned and Mac downloads ad-hoc signed/not notarized.

For folder progress sync use the same existing provider folder and 12+ character
passphrase on each device, with unchanged copies of the same audio. The first
fingerprint pass can take time. Unknown track durations need playback probing.
Plex libraries need Store track progress enabled. Incoming positions apply only
to closed books or through an explicit action that reloads them paused.

Test local/offline and concurrent-device positions, cloud imports, car/widget
commands, timers, interruptions and background playback on real devices.
iOS is delivered separately through internal TestFlight; public App Store
metadata is prepared without submitting review or releasing the app publicly.
