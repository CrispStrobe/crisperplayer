# Navidrome and Subsonic servers (CP-08, offline part)

**Servers & NAS → Add → Navidrome / Subsonic** (CLI:
`crisperplayer connect subsonic https://music.example/ --name Music --user me --secret -`)
connects to Navidrome, Gonic, Airsonic and other servers speaking the
Subsonic API (OpenSubsonic extensions where offered), and downloads albums
as offline **music albums** (track navigation, no chapters).

## Signing in

- **Username and password**: each request carries a fresh random salt and
  `md5(password + salt)` (Subsonic token auth, API 1.13+). The password itself
  is never sent. Servers that refuse token sign-in (error 41, for example
  LDAP-backed accounts) are reported; use an API key there.
- **API key** (OpenSubsonic `apiKey` extension): leave the username empty.

The password or key stays in the platform credential store. HTTPS is
required unless **Allow HTTP on the local network** is chosen for a local
address. The token is weak against an observer who can see many requests
(MD5 of the password and a visible salt), which is another reason to keep
HTTPS.

## Browsing and downloading

Artists (`getArtists`) → albums by year (`getArtist`) → songs by disc and
track (`getAlbum`). Downloading an album fetches each original file with
`download` and imports them as one music album named by the server, with the
server's album artist. An album downloads once (remote links survive
reconnecting). An account without the download role gets "may listen but
not download"; servers report this as Subsonic error 50, not an HTTP status,
and no partial album is kept.

## Not yet

Albums can also be **streamed** without downloading
([Streaming](STREAMING.md)).

## Reporting plays

**Report plays to Navidrome / Subsonic** (settings, per server; CLI
`call plays-enable {"connectionId":ID,"enabled":true}`) reports each
finished track once, through `scrobble` with `submission=true` at the time
listening began, for streamed and downloaded albums alike. A track counts
when it is at least 30 seconds long and half of it or four minutes was
actually heard (seeks and pauses add nothing); it is reported when it ends,
changes, loops or another book starts. Plays wait in a durable outbox
(`play-reports.json`) while the server is unreachable and are removed as
soon as the server accepts them. Turning reporting off drops unsent plays
for that server. Verified live: Navidrome 0.65.0 raised the song's play count
by one.

## Playlists

The **Playlists** folder at the top lists your playlists. A playlist is
streamed or downloaded like an album, in the playlist's own order, with
files numbered by position. A song listed twice is kept once, so every
track keeps a unique place. Verified live on Navidrome 0.65.0.

## Tested

**Live-tested against Navidrome 0.65.0** (`navidrome_0.65.0_darwin_arm64`,
checksum-verified release binary): token sign-in, the wrong-password message,
artist → album → song browsing, album details, byte-identical downloads, and
`ND_ENABLEDOWNLOADS=false`, which Navidrome reports as HTTP 200 with
Subsonic error 50 ("downloads are disabled"). Before its first library scan
Navidrome answers `getArtists` with error 70; that is shown as an empty
library. `test/subsonic_test.dart` covers the same cases with a local fake,
and `test/server_live_test.dart` repeats them against a configured server
(`CRISPER_LIVE_SUBSONIC_URL`, `_USER`, `_PASSWORD`).

Without the app: `echo PASSWORD | crisperplayer direct subsonic URL --user U --secret - browse`.
