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
- **Pause** [keeps your place](#pause-and-rewind), and you can go back in the
  broadcast. Where a station cannot be kept, the button is **Stop**: it
  releases the connection, and **Play** joins the live broadcast again.
- If the stream ends or fails while playing, the app reconnects after 1, 2, 4,
  8 and 16 seconds. A stream that played for at least 30 seconds starts again
  with fresh attempts. After the last attempt the error is shown and Play tries
  again.
- Speed stays at 1.0× and skip-silence is off. There is no seek position or
  duration to show.
- The sleep timer offers its duration presets. End-of-chapter/track modes are
  hidden, because a live stream has no such boundary.
- Opening a book or album, or **Close radio**, leaves the station.
- Some streams keep the native player in "buffering" while audio is already
  audible (seen on iOS with several AAC/ICY stations). When the playback
  position keeps advancing, the station is shown as playing; if it stops
  advancing for three seconds, "Connecting…" returns.

## Station details, badges and logos

Every station, in the gallery and in **My stations**, shows compact badges:
country flag and code, a lock for an encrypted (HTTPS) stream or a red
**HTTP** badge, the audio format (MP3, AAC, OGG, OPUS, FLAC), the bitrate with
a quality hint (High, Standard or Low; AAC and Opus count as about 1.5× as
efficient as MP3), and **HLS** for adaptive streams. Tapping a gallery station,
or the info button of a saved one, opens its details: connection, format,
quality, country, languages, genres, the stream link (copyable) and website.

Saved stations keep these details (schema 12 adds `codec`, `bitrate`, `hls`,
`country_code`, `language`, `tags`, `logo_url` and `directory_uuid`). A station
added by link records what its stream announces: the format from the
`Content-Type` and the bitrate from `icy-br`. Saving a known stream again
fills only what is still unknown. Older backups restore with empty details.

**Logos.** Radio Browser lists the address of each station's own logo, kept
only when it is HTTPS (about 17,500 of the 30,000 bundled stations). The logos
themselves are the stations' marks, not openly licensed, so none are bundled
or cached on disk. **Settings → Show radio station logos** (off by default)
loads them from the stations' servers, which then see the listener's IP
address; otherwise a colored initial stands in.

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
crisperplayer radio-play STATION_ID                 # plays it in the app
crisperplayer radio-favorite STATION_ID off
crisperplayer radio-rename STATION_ID New Name
crisperplayer radio-rewind 60                       # default 30
crisperplayer radio-live                            # back to the broadcast
crisperplayer radio-stop
crisperplayer radio-delete STATION_ID
crisperplayer sleep 1800                            # duration timers only
```

`status` includes a `station` object (id, name, now-playing text,
reconnecting, `canRewind`, `behindMs`) while radio plays. The same operations are available as
`call radio-… JSON`.

## Platforms

| Platform | Station list | Playback |
| --- | --- | --- |
| Android | yes | Media3/ExoPlayer through just_audio |
| iOS, macOS | yes | AVPlayer through just_audio. With an optional portable speed processor selected, radio uses a second, standard player, because those processors read downloaded files only. |
| Windows, Linux | yes | Native decoder: MP3, AAC, AAC+, Ogg Vorbis, Opus, FLAC and HLS stations ([limits](#windows-and-linux)) |

Apple builds set `NSAllowsArbitraryLoadsForMedia` so that plain-HTTP stations
can play. This exception covers AVFoundation media loads only, not other app
traffic. Android already permits cleartext traffic for local servers.

## Pause and rewind

The app keeps the last part of the station you are listening to, in memory
only (`lib/services/radio/live_recording.dart`):

- The radio card has **Back 30 seconds** and, once you are behind,
  **Forward 30 seconds** and **Back to live**. It shows how far behind you are.
- Pause keeps receiving, and Play continues where you paused. After 30 minutes
  of pause the download ends; Play then joins the broadcast.
- Up to 30 minutes or 48 MB are kept, whichever is reached first. At 320 kbit/s
  that is about 20 minutes. Nothing is written to disk, and closing the radio or
  changing the station forgets it. So does the sleep timer, which also ends the
  download.
- If the station drops the connection, the app reconnects to the broadcast and
  starts keeping anew.
- Phones and tablets keep at most 32 MB (about 30 minutes at 128 kbit/s) and end
  the download after 10 minutes of pause. Until then a paused station goes on
  using data. iOS may put a paused app to sleep sooner; Play then continues with
  what was kept, or joins the broadcast.

Tried on 2026-12-14 on Ubuntu 24.04 with 40 random catalogue stations (ten each
of MP3, AAC, AAC+ and HLS): 37 were kept at the broadcast's pace and could be
read from 30 seconds back; the other three refused the connection.

On Android, iOS and macOS the platform player hears the kept station through
the app's loopback relay. This works for MP3, AAC and AAC+ stations, including
[HLS](#hls), and on Android, Windows and Linux also for Ogg Vorbis, Opus and
FLAC.
Ogg stations are timed by the granule positions of their pages; the first
audio page after joining a Vorbis stream has none before it, so up to about a
second is not counted. A listener who goes back into the middle of a stream
first gets its header pages again. AVPlayer rewinds Ogg Opus stations through
the relay on macOS 26 and iOS 26 (the radio test passed in the macOS app and on
an iOS 26.3 simulator). On iOS 18.6 it refuses Ogg from the relay ("Operation
Stopped"), so before iOS 26 Ogg stations play directly and cannot be rewound. FLAC stations, and any the app cannot open itself,
play directly everywhere.

A kept HLS station plays in one quality, the best it offers. If it stands still
for 8 seconds, the platform player takes over, which adapts the quality to a weak
connection but cannot rewind; after an hour the station is kept again the next
time it is opened.

Tried on 2026-12-14 with AVPlayer on macOS: six catalogue stations sending MP3,
AAC or AAC+, and eight sending HLS, played from up to 20 seconds back. Ten rewinds in a row
took just over a second each. `integration_test/live_rewind_test.dart` pauses
and rewinds an MP3, an AAC and an HLS test station: on an Android emulator for pull
requests, on an iOS simulator when CI is started by hand, and passed in the
macOS app on 2026-12-15. Before that day just_audio reported a live stream's
duration on Apple platforms as 0, which held the position at 0. A physical phone,
AirPlay and a car remain to be tried.

## Windows and Linux

The native decoder plays MP3, AAC and AAC+ stations through the app's
loopback relay, which handles HTTPS and redirects. It joins a broadcast
mid-frame, removes ICY metadata and shows each title when its audio is
reached. It never blocks on a quiet station: Stop is immediate and also ends
the download. A station that sends nothing for 10 seconds counts as dropped,
and the usual automatic reconnect takes over.

AAC and AAC+ are decoded by the system: by Windows itself (N editions need the
Media Feature Pack), and on Linux by GStreamer's AAC plugin, which many desktops
already have (`gstreamer1.0-libav` on Debian and Ubuntu). Without it, the app
names the package to install; MP3 stations play regardless.

Ogg Vorbis and Opus stations play too, decoded by Glint like MP3. Stations
start a new Ogg stream at each change of title, and its comment header names
the title. Surround Opus and Vorbis (up to 7.1) are mixed into stereo. FLAC
stations play as well, plain or in Ogg (mono or stereo, up to 24 bits). Ogg
FLAC stations can be rewound like Vorbis and Opus, and on Windows, Linux and
Android plain FLAC stations too: they are cut at their frames, which end where
the next CRC-checked frame header begins. Android's player times FLAC by the
frames' numbers, so the relay renumbers the frames it sends a listener who
starts within the stream, renewing both CRCs, as it moves Ogg granules. FLAC takes about 1 Mbit/s, so the 48 MB kept hold some six minutes.

### HLS

About 7% of the catalogue's stations use HLS. The relay turns them into one
continuous stream (`lib/services/radio/hls_*.dart`, plain Dart). On Android, iOS
and macOS the platform player plays whatever this cannot:

- It picks the best audio the decoder can play. When every choice carries
  video, it takes the smallest and uses only its sound.
- It reads MPEG-TS, fragmented MP4 and plain MP3 or AAC segments, and
  decrypts standard AES-128. Other protection (SAMPLE-AES, DRM) is refused.
- Titles come from the playlist or from ID3 tags and appear when their audio
  is reached.
- Playback starts three segments before the live end. A lost segment is
  skipped; a listener who falls behind rejoins near the live end.

Tried on 2026-12-14 on Ubuntu 24.04 with 27 random HLS stations from the
catalogue, a minute each: 23 kept pace with the broadcast. The other four were
down themselves. This checked the decoded signal; nobody listened to it.

Very old SHOUTcast servers that answer `ICY 200 OK` instead of HTTP are
refused by the relay's HTTP client.

Tried on 2026-12-14 with catalogue stations: HTTPS stations on the macOS build
of the native library, plain-HTTP ones on Ubuntu 24.04 through PulseAudio (a
virtual output). Of 32 random AAC and AAC+ stations, 30 decoded on Ubuntu
24.04 on 2026-12-14. A Windows machine and physical sound cards remain to be tried.

## Browsing and filters

**Browse stations** opens on the most played stations. Typing narrows the list
as you go, matching every word against station names and genres (offline,
about 120 ms after the last key; online, after a 600 ms pause so each
keystroke is not a request). Filters combine:

- **Region**: your device region first, then every country in the catalogue,
  by number of stations, with flags;
- **Language**: languages with at least five stations;
- **Quality**: at least 64, 128, 192 or 320 kbps;
- **Sort**: most played, name, or best quality;
- **HTTPS only**, and a row of the most common genres.

The same filter drives the offline catalogue and the online directory
(`countrycode`, `language`, `tag`, `bitrateMin`, `is_https`, `order`).

## Offline catalogue

**Browse stations** uses a bundled snapshot by default: the 30,000 most
played stations that passed the directory's last check (about 2.8 MB,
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
describes which decoder each platform uses.

## Stored data

Schema version 12 adds format, quality, region, language, genre, logo address
and directory id to stations (see above). Schema version 9 adds `radio_stations`: id, name, stream URL, optional
homepage, favorite flag, added time and last played time. Metadata backups
include stations (`radioStations`). A restore validates every row and rejects
non-HTTP(S) locators and locators with embedded credentials.

## Not yet done

- A generated live fixture that disconnects and resumes, exercised on each
  device target. The reconnect policy is covered by unit tests in
  `test/radio_playback_test.dart`.
- Device evidence for AirPlay 2 routing, the radio card picker and the
  separate live player under each portable processor.
