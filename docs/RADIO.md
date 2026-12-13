# Internet radio

CrisperPlayer keeps a list of live internet radio stations next to the
audiobook and music library. This is the first CP-06 checkpoint in
[`PLAN.md`](../PLAN.md): user-supplied stations, single-station playlists,
favorites, live status, station metadata, the sleep timer, community
directory search, AirPlay and car/watch access.

## Adding stations

Open **Radio** from the library toolbar.

- **Find stations** (toolbar) searches the community
  [Radio Browser](https://www.radio-browser.info/) directory by name, genre/tag,
  country code or language. Results are ordered by popularity and hide
  stations the directory's own checks found broken. **Encrypted (https) only**
  limits results to HTTPS streams. Tap a result to try it without saving it, or
  use **+** to add it to your stations. See [the directory](#community-directory)
  below.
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

## AirPlay

The app configures its audio session for long-form audio
(`AVAudioSessionRouteSharingPolicy.longFormAudio`). On iOS this offers AirPlay 2
destinations, including buffered and multi-room AirPlay and HomePod, for
books, albums and radio alike. The player screen and the radio card show the
system AirPlay button (`AVRoutePickerView`). Picking a destination there, in
Control Center or on the lock screen moves all of the app's audio.

On macOS, choose an AirPlay speaker as the system output in the menu-bar Sound
control. The app has no separate per-player picker there.

With an optional portable speed processor (Sonic, WSOLA, Signalsmith, Bungee)
on Apple, books play through the app's own audio engine. AirPlay routing still
applies, but AirPlay's buffering delay is not compensated in that path. Radio
always uses the standard Apple player.

## Car, Watch and widgets

Android Auto and CarPlay browsing gain a **Radio** folder with favorites
first. Voice and text search match station names as well as books. The Watch
and home-screen widget snapshot shows the station name with its now-playing
text. Skip and seek controls are not offered for live media.

## Desktop CLI

With the CLI enabled, the running desktop app answers:

```sh
crisperplayer radio                                 # saved stations, JSON
crisperplayer radio-add https://example.org/listen.pls --name "My Station"
crisperplayer radio-import stations.m3u
crisperplayer radio-export favorites.m3u            # stdout without FILE
crisperplayer radio-search jazz --field tag --https # queries radio-browser.info
crisperplayer radio-play STATION_ID                 # macOS; Windows/Linux refuse
crisperplayer radio-favorite STATION_ID off
crisperplayer radio-rename STATION_ID New Name
crisperplayer radio-stop
crisperplayer radio-delete STATION_ID
crisperplayer sleep 1800                            # duration timers only
```

`status` includes a `station` object (id, name, now-playing text,
reconnecting) while radio plays. The same operations are available as
`call radio-… JSON`.

## Platforms

| Platform | Station list | Playback |
| --- | --- | --- |
| Android | yes | Media3/ExoPlayer through just_audio |
| iOS, macOS | yes | AVPlayer through just_audio. With an optional portable speed processor selected, radio uses a second, standard player, because those processors read downloaded files only. |
| Windows, Linux | yes | Not yet. The direct native transport reads only local files. Live playback waits for the bounded network reader in CP-02d. |

Apple builds set `NSAllowsArbitraryLoadsForMedia` so that plain-HTTP stations
can play. This exception covers AVFoundation media loads only, not other app
traffic. Android already permits cleartext traffic for local servers.

## Offline catalogue

**Find stations** searches a bundled snapshot by default: the 30,000 most
played stations that passed the directory's last check (about 2.3 MB,
`assets/radio/stations.tsv.gz`, a gzip TSV with a `#snapshot` date). Searching
it sends nothing; only a station you play is contacted, and the directory is
not told about the play. Switch to **Online directory** (CLI: `--online`) for
newer and rarer stations. The snapshot is decoded once, off the UI thread, on
first search.

Regenerate it before a release:

```sh
dart run tool/build_radio_catalogue.dart            # fetches from all.api
dart run tool/build_radio_catalogue.dart --input saved.json --limit 30000
```

The tool keeps only http(s) streams without credentials, de-duplicates
station ids and orders by popularity. Snapshot stream links can go stale;
playback errors and automatic reconnects behave as for any station, and online
search always reflects the live directory. About and the license page credit
Radio Browser and state the public-domain data license.

Other open station lists were considered: Radio Playlists and Verified Radio
Streams (CC0) are derived from Radio Browser and add little; IPRD (MIT)
publishes M3U lists that **Import M3U/PLS** already reads; OpenStations
(CC BY 4.0) would need per-set attribution; Wikidata (CC0) is a candidate for
later metadata enrichment, not streams.

## Community directory

Search uses the public Radio Browser API. Following its client guidance, the
app:

- discovers servers by resolving `all.api.radio-browser.info` and
  reverse-resolving the addresses, in random order, then tries the next
  server when one fails. It never hard-codes a single server.
- sends `CrisperPlayer/<version>` as the User-Agent;
- reports a play started from search results to `/json/url/{stationuuid}`,
  best effort and without delaying playback;
- caches identical searches for 10 minutes and bounds answers to 4 MiB.

Only what the listener types is sent, together with the request's IP address.
Nothing from the library is sent. Saved stations never contact the directory.
The API may be used in free and non-free software, and its data may be
mirrored. The project states "Data license: public domain, software license:
GPL": the maintainer dedicates the collected station data (names, tags, stream
and homepage links, languages, countries) to the public domain. The app talks
to the REST API only and includes none of the GPL server code. A
public-domain declaration is less explicit than CC0 in jurisdictions such as
Germany, so the app still credits radio-browser.info, does not feature stations
editorially, and says that stations are not checked or endorsed. Station
logos and the broadcasts themselves carry their own rights and are not
bundled. CI uses a checked-in response
fixture and never calls the live service.

## Licensing

No dependency was added. Playlist parsing, the directory client and the
AirPlay picker bridge are project code. Streams play through the existing MIT
just_audio fork and the platforms' own media frameworks, and the session policy
is set through the existing MIT `audio_session` package. The AAC patent note in [`AUDIO_PATENTS.md`](AUDIO_PATENTS.md)
concerns the bundled desktop decoder, which radio does not use.

## Stored data

Schema version 9 adds `radio_stations`: id, name, stream URL, optional
homepage, favorite flag, added time and last played time. Metadata backups
include stations (`radioStations`). A restore validates every row and rejects
non-HTTP(S) locators and locators with embedded credentials.

## Not yet done

- A generated live fixture that disconnects and resumes, exercised on each
  device target. The reconnect policy is covered by unit tests in
  `test/radio_playback_test.dart`.
- A seekable live window (time-shift), enabled only when one really exists.
- Device evidence for AirPlay 2 routing, the radio card picker and the
  separate live player under each portable processor.
