# CrisperPlayer privacy policy

Last updated: 13 December 2026.

CrisperPlayer plays audiobooks you choose and keeps its library, bookmarks,
listening history and settings on your device. There are no advertising,
tracking, analytics or crash-reporting services operated by CrisperPlayer.
There is no CrisperPlayer account or hosted sync backend.

## Optional connections and sync

Network access is used when you choose Plex, Filen, Internxt, Nextcloud,
WebDAV, SFTP or SMB for browsing and offline downloads. Those servers/providers
receive the authentication and file requests needed for their service and can
keep their own access logs. Their privacy policies apply to your accounts.
Filen and Internxt downloads are decrypted on your device through their SDKs.
CrisperPlayer does not send your audiobooks to a cloud service as part of importing or progress sync.

Optional Plex progress sync sends track identifiers and listening positions to
your Plex server. The Plex server owner can read that information.

Optional folder progress sync uploads encrypted listening positions, track
content hashes/durations and synchronization counters to the folder you select
in Nextcloud/WebDAV, Filen or Internxt. AES-256-GCM protects the snapshot using
a shared passphrase derived with PBKDF2-HMAC-SHA256. The provider can see file
names, sizes and access times. It cannot read the snapshot without the shared
passphrase; anyone you give the passphrase to can read/write your progress.
There is no passphrase recovery service. See [sync behavior](docs/CLOUD_SYNC.md).

Credentials, provider session keys and sync passphrases are stored through the
platform's secure storage. Local builds on this Mac explicitly use the
Brickwright keychain. SDK configurations use temporary directories and
memory-backed credential stores rather than SDK home-directory credential files.
Temporary decrypted downloads are removed after completion or handled failure;
an abrupt system/process termination can leave disposable staging files until
OS cleanup. The app's persistent library and JSON metadata backups are not
separately encrypted by CrisperPlayer and rely on device/OS protection.

## Internet radio

Playing a station connects to that station's stream server, which receives
your IP address and the usual request headers and may log them. The app
records no listening history for stations; saved stations, their names and
links stay on your device and in your library backups.

**Find stations** searches a catalogue bundled with the app by default, which
sends nothing. When you switch to **Online directory**, what you type is sent
to the community Radio Browser directory (radio-browser.info), together with
your IP address, and playing an online result also tells the directory which
station was played, which it uses to rank popular stations. Nothing from your library is sent. Saved stations do not
contact the directory.

## Podcasts

Subscribing or refreshing contacts the publisher's feed server, and downloading
an episode contacts the publisher's audio host and any measurement or CDN
servers its links redirect through. They receive your IP address and the
usual request headers and may log them. Subscriptions and episode lists stay
on your device and in your library backups. A private feed's link usually
contains a personal access token: the app keeps it in the system's secure
storage, never in backups, and does not show it in the CLI.

**Finding podcasts** sends what you type, and the storefront country, to
Apple (itunes.apple.com), or, if you added your own Podcast Index key, to
api.podcastindex.org together with that key. Both receive your IP address.

## Station logos and podcast artwork

Off by default. When you turn on **Show station logos and podcast artwork**,
each image is loaded from the station's or publisher's server, or Apple's
image servers for search results, which receive your IP address and the usual
request headers. Images are kept only in memory.

## LibriVox

A LibriVox search sends what you type to librivox.org with your IP address.
Adding a title downloads its RSS feed from librivox.org and its audio from the
Internet Archive (archive.org), which receive your IP address and the usual
request headers. Nothing from your library is sent.

## Direct audio links

Opening or downloading a link contacts the audio host, which receives the media request, the URL including any signature, and ordinary network information such as your IP address. Host and browser caching or request logging depend on their policies. The native app retains the imported audio as a managed file. The Pages player holds an opened link for the current session. CrisperPlayer does not include these locators in library backups, listening history or analytics.

## Optional browser uploads

When you start Upload from browser, the installed app receives audio over a
local HTTP server protected by a new per-session access code. HTTP does not
encrypt the code or audio in transit: use a trusted private network. The server
exposes no library downloads or playback controls. It stops when you leave the
transfer screen or background the app. Received files are staged locally and
copied into the library after import. Completed upload chunks stay in the
private inbox for retry during the sharing session; stopping removes that inbox.
Pairing QR codes/links contain the temporary access code in a URL fragment. The
browser reads and removes it from the current history entry; it is not sent in
the page request. Anyone given the pairing link can upload during that session.
Abrupt termination may leave temporary files until OS cleanup. The transfer page
uses no analytics, external resources or persistent browser credential storage.
See [browser uploads](docs/BROWSER_UPLOADS.md).

## Local data and exports

The app copies imported audio into its own storage and records titles, authors,
artwork, chapters, file paths, progress, bookmarks, notes, history and settings
in a local SQLite database and preferences. Originals remain unchanged.
Explicit exports contain metadata, not the audio; you choose where to save/share
them. Anyone with access to an unencrypted export can read its contents.

Return Trail records physical audio-file ranges demonstrated by normal playback,
with local timestamps, to offer short replays of previously played passages. It
retains at most 200 recent ranges per book. The Listening map separately keeps a
cumulative union of played ranges, without timestamps, until history is cleared
or the book is deleted. Replaying an interval does not duplicate its coverage.
These ranges and saved return bookmarks are included in explicit metadata
exports. Clearing listening history also clears both kinds of range data;
deleting a book removes its ranges and bookmarks.
Return Trail does not detect attention, transcribe audio, call an AI service or
upload audio or played passages. The map also operates locally; other-device
resume positions are not inferred as cumulative coverage. Optional progress sync continues to use the
saved normal resume point while a trail is playing.

The optional **Listening journal** is off by default. When enabled, it keeps
dated physical playback intervals and player actions such as pauses, stops,
chapter/track jumps, smart rewind and historical-position navigation. Entries
include book and chapter titles where available, file paths and offsets, UTC
timestamps, the observed local UTC offset, playback speed and action reasons.
Replays remain separate records, including labeled Return Trail replays. No
microphone recording, transcription or attention measurement is involved.

Journal entries have no automatic expiry or count cap. Turning recording off
keeps existing entries and stops future capture. **Clear journal** removes only
the dated journal; **Clear listening history** also removes session history,
Listening map coverage and Return Trail passages. Deleting a book removes its
journal entries. These operations do not erase previously exported backups.
Explicit library metadata backups include journal entries and can restore them
without duplicating stable entry IDs. Journal data is not included in Plex or
folder progress sync and is not uploaded by this feature. The local database
and JSON exports use the device/OS protection described above.

The browser player stores selected audio and progress in that browser's
IndexedDB. Audio is processed locally, without an upload endpoint. Its progress
backups contain metadata and sampled file fingerprints. GitHub hosts the public
Pages site and may log web requests; browser storage can be cleared or evicted.

## Platform features and permissions

- File selection/import uses the operating system's picker and selected files.
- Android requests media/file access as needed, notifications and foreground
  media playback permissions. Internet access supports optional servers/sync.
- iOS uses background audio and local-network access for servers you configure.
  Share intake and the optional iOS widget use a dedicated application group.
- Media controls expose the playing book's title/author/artwork to the operating
  system, lock screen, connected car/headset and media session.
- Android widgets store a small local title/author/play-state snapshot. The
  optional Watch companion sends commands and playback snapshots between your
  paired Apple devices using WatchConnectivity. Companions receive no cloud
  credentials. Their distribution/provisioning status is documented separately.
- The desktop CLI uses an authenticated loopback connection to the running app;
  its local descriptor contains an access token and should be kept private.

No microphone, camera, location, contacts or advertising-tracking permission
is requested for these features.

## Retention and deletion

You can delete books and managed copies, clear history/bookmarks and disconnect
servers in the app. Uninstalling normally removes local app storage; OS secure
storage and user-created exports can survive uninstall. Disabling sync keeps
local progress and existing remote snapshots. Delete the dedicated sync folder
through your provider to erase those remote files. Plex data is managed by your
Plex server. Original audio and your exports are never deleted by book removal.

## Contact

Christian Ströbele — [privacy questions](mailto:postmaster@crispstro.be).
Source and issue tracker: https://github.com/CrispStrobe/crisperplayer
