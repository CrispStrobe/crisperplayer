# Audiobookshelf (CP-03a)

**Servers & NAS → Add → Audiobookshelf** (CLI:
`crisperplayer connect audiobookshelf https://shelf.example/ --name Shelf --user reader --secret -`)
connects as a normal Audiobookshelf user and downloads books for offline
listening. It is part of the shared connection list, so the GUI and the
desktop CLI (`browse`, `download`) use the same saved connection.

## Signing in

- **Username and password** (recommended for apps, as the server's own
  documentation advises): `POST /login` with `x-return-tokens: true`. The
  one-hour access token and the rotating refresh token stay in memory only.
  An expired session is renewed once with `POST /auth/refresh`, then by
  logging in again; a rejected password is reported as such.
- **API key** (or a legacy token): leave the username empty and enter the
  key. It is sent as `Authorization: Bearer`. A revoked or expired key is
  reported plainly.

The password or key is stored with the connection in the platform credential
store, never in backups or status output. HTTPS is required; HTTP needs the
explicit **Allow HTTP on the local network** opt-in and a local address, as
for Plex and WebDAV.

## Browsing and downloading

The account appears as a folder tree: book libraries (podcast libraries are
hidden), then the library's books, fetched 100 per page until the server's
`total`, then a book's audio files in the server's track order (`index`;
excluded and invalid files are skipped). Downloading a book fetches each file
with `GET /api/items/:id/file/:ino/download` into the managed library, then
applies the server's title, authors and chapters. Chapters keep the server's
order and book time and are mapped onto the track each one starts in.

A book downloads **once**: the existing remote-link record returns the same
book on a later request, also after reconnecting. An account without the
download permission gets "may listen but not download" (the server answers
403) and no partial book is left behind. Streaming without download (CP-03b,
with progress exchange) is not implemented yet. A downloaded book is an
ordinary offline book and plays without a network.

## Progress sync (CP-03b)

**Cloud, servers & NAS → Audiobookshelf progress sync** (CLI: `sync-enable
ID true`, `sync-now`, `sync-resolve BOOK local|remote`) shares listening
positions with the server for books streamed or downloaded from it. It
follows the Plex conventions:

- Positions are exchanged in **book time** (`/api/me/progress/:item`) and
  mapped onto (track, offset) with the server's per-file durations, so
  another client resumes in the right track. Sync refuses if the server's
  track layout or durations no longer match the book.
- A durable three-way merge (`abs-progress.json`): a change on one side is
  applied to the other; changes on **both** sides are held as a conflict
  until you choose this device or the server. Neither the larger position
  nor the newer clock wins on its own.
- Incoming positions never move an open book: you are asked to close it.
- Finished local listening sessions (after sync was enabled) are uploaded
  for the server's statistics through `POST /api/session/local`, with ids
  derived from the local history rows. The server stores sessions by id and
  sets their listening time, so a replayed upload never counts time twice
  (verified on v2.39.0). The agreed position is written after the sessions,
  so a session can never override it; on a conflict, sessions wait too.

## Tests and qualification

`test/audiobookshelf_test.dart` runs against a local fake server modeled on
Audiobookshelf 2.26+ (source-verified endpoints): login and session renewal,
wrong password, API key and revocation, two pages of 150 books, a multi-track
book with out-of-order files and chapters, a duplicate download, a
listen-only account, and path validation before any request.

**Live-tested against Audiobookshelf v2.39.0** (tag `v2.39.0`, commit
59fedc7, run from source on Node 24.24.0 on macOS arm64; Node 26 cannot run
it). Verified: password login, a renewed session after the access token
expired (`ACCESS_TOKEN_EXPIRY=3`), the `/auth/refresh` rotation, an API key
and its revocation, the wrong-password message, a two-part book with the
server's per-file chapters (0 s and 30.041 s), byte-identical downloads, and
the listen-only refusal for a user without the download permission.

To repeat: start the server, create a book library and a user, then

    CRISPER_LIVE_ABS_URL=http://127.0.0.1:13378/ CRISPER_LIVE_ABS_USER=… \
    CRISPER_LIVE_ABS_PASSWORD=… flutter test test/server_live_test.dart

or check by hand without the app:
`echo PASSWORD | crisperplayer direct audiobookshelf URL --user U --secret - browse`.
