# Jellyfin

CrisperPlayer can sign in to a [Jellyfin](https://jellyfin.org/) server as a
normal user and stream or download from its book and music libraries
(CP-07). Add it under **Cloud, servers & NAS → Add → Jellyfin**, or try it
without the app:

```sh
printf '%s' "$PASSWORD" | dart run bin/crisperplayer.dart direct jellyfin \
  https://jellyfin.example/ --user NAME --secret - browse
```

## How it maps

- `/` lists the account's **book, music and folder libraries**; video and
  photo libraries are hidden.
- Deeper paths are Jellyfin item ids, parent to child, down to the audio
  items of a book or album, in disc and track order. Large folders are read
  in pages.
- A book's author comes from its tags, or from the `Author/Title` folder it
  sits in.
- **Streaming** plays the original file (`/Audio/{id}/stream?static=true`),
  so seeking uses the real bytes and range requests. The playback URL is
  made at play time and never stored.
- **Downloads** use `/Items/{id}/Download` and follow the account's
  *Allow media downloading* permission. Without it you get a clear
  "may listen but not download" message, and can stream instead.

## Sign-in

The password signs in through `Users/AuthenticateByName`. The access token
stays in memory; the password stays in the platform credential store. Each
account appears in the server's device list as one stable CrisperPlayer
device. If an admin signs that device out, the next request signs in again
once; a changed password ends the session with a clear message.

Requests send `Authorization: MediaBrowser …, Token="…"` and stream URLs
carry `ApiKey=`. Jellyfin 12 rejects the older `X-Emby-Token` header and
`api_key` parameter, so older clients that use them fail there.

**Server property to know:** Jellyfin 12.4 serves original-file streams
without checking the token at all. Anyone who can reach the server and
knows an item id can fetch that audio. CrisperPlayer still sends the key,
for servers that enforce it, but cannot change this. Keep such a server
behind a VPN or reverse proxy that requires sign-in if that matters.

## Tested

Jellyfin **12.4.0** (macOS arm64 build), run locally with an admin and a
user without download permission. Checked live:

- browsing, durations and author;
- byte-identical downloads, and the restricted user's refusal;
- range streaming (206);
- wrong password;
- sign-out from the device list (401, then sign-in);
- saving a track position through `UserItems/{id}/UserData`, and reading
  it back from the book's track listing.

`test/jellyfin_test.dart` repeats these against a strict fake server, and
`test/server_live_test.dart` runs them against a real one when
`CRISPER_LIVE_JELLYFIN_URL`, `_USER` and `_PASSWORD` are set.

## Progress sync

**Cloud, servers & NAS → Jellyfin progress sync** (CLI: `sync-enable ID
true`, `sync-now`, `sync-resolve BOOK local|remote`) shares your place with
the server for books and albums streamed or downloaded from it, so another
device resumes in the right track. Jellyfin keeps a place per audio item:

- **Reading:** the most recently played track (with a saved position, or
  played to the end) is the book's place. One paged request reads all
  tracks.
- **Writing:** the agreed place goes to its track, with the time it was
  written.

The same three-way merge as Audiobookshelf and Plex applies. Changes on
both sides wait for your choice, an open book is never moved, and a
changed track layout stops sync rather than mapping wrongly. There are no
listening-time uploads for Jellyfin.
