# Podcasts

CrisperPlayer subscribes to podcasts by the RSS feed link a publisher gives
out. There is no podcast directory or account; nothing polls in the
background.

## Behavior

- **Subscribe** fetches the feed once and lists its audio episodes. Video
  enclosures, items without an enclosure and links that are not http(s) or
  contain credentials are skipped. Subscribing to a feed again returns the
  existing subscription.
- **Episode identity** is the item's GUID, scoped to the subscription, or the
  enclosure link when a GUID is missing. The same GUID in two feeds yields two
  episodes; a repeated GUID within one feed keeps the first item.
- **Refresh** sends `If-None-Match` / `If-Modified-Since`, so an unchanged
  feed costs one small request. New episodes are added, changed titles, dates
  and links are updated, and an episode the publisher removed stays listed,
  along with any downloaded copy.
- **Download** stores the episode as an ordinary library book (author: the
  show), with progress, bookmarks and history like any book. Concurrent or
  repeated downloads of one episode produce one book. Enclosures commonly pass
  through measurement prefixes and CDNs on other hosts, so the download may
  follow HTTPS redirects across hosts; it never follows a redirect to http.
  `http://` enclosures are requested over https, since offline import accepts
  encrypted transfers only.
- **Unsubscribe** removes the episode list; downloaded episodes stay.
- **OPML** import subscribes to every feed in the file (nested categories
  included, at most 500); feeds already subscribed merge without a request, and
  one unreachable feed does not stop the rest. Export writes public
  subscriptions only; private feeds are never included.

## Finding podcasts

**Podcasts → Find podcasts** searches as you type (after a 600 ms pause):

- **Apple Podcasts** (iTunes Search API, no key, by storefront country,
  default the device region). Apple invites third-party podcast apps to use
  this catalog; shows without a public `feedUrl` (Apple-exclusive or
  subscriber-only) are left out, because the app plays only the publisher's
  own RSS feed.
- **Podcast Index** with the listener's **own free API key** (key icon;
  stored in secure storage, sent only to api.podcastindex.org as the signed
  `X-Auth-Key`/`X-Auth-Date`/`Authorization` headers). With an empty search it
  shows trending shows in the device language. Its terms require keys to stay
  confidential and forbid embedding them in open-source apps, so none is built
  in. Dead feeds are skipped.

Tapping a show shows author, genres, episode count, the feed link and, for
Apple, its page; **Subscribe** reads the feed directly. Requests are
serialized at least 500 ms apart and identical searches are cached for ten
minutes. Artwork follows **Settings → Show station logos and podcast
artwork** (off by default), because it loads from Apple's or the publisher's
servers.

**Licenses.** A feed's Podcasting 2.0 `<podcast:license>` (for example
`cc-by-4.0`) is stored with the show (schema 13) and shown in the list. No
license tag does not mean a show may not be heard: public RSS feeds are
published for podcast apps. It means there is no general reuse license.

**Sources considered.** Podcast Index's repository is MIT, but its database
dump (about 5 GB) states no data license of its own, and its API terms forbid
building databases or permanent copies of returned content. So no podcast
catalog is bundled, unlike the public-domain radio snapshot; that would need
written permission. Listen Notes and Spotify have proprietary terms; Spotify
content is not integrated. fyyd (German directory) has an API but no stated
data license.

## Private feeds

Paid and member feeds put a personal token in the link. With **Private feed**
on:

- the link is kept only in the configured secure store (the same backend as
  server credentials), not in the database;
- episode enclosure links are not stored either; a download re-reads the feed
  for the current, possibly signed, link;
- backups contain neither the subscription nor its episodes, and the CLI
  never prints the link;
- the link must be https, and errors do not echo it.

After restoring a backup on another device, subscribe to a private feed again
with the link from the publisher.

## Desktop CLI

```sh
crisperplayer podcasts
crisperplayer podcast-subscribe https://example.org/feed.xml
echo "$PRIVATE_LINK" | crisperplayer podcast-subscribe - --private
crisperplayer podcast-refresh [PODCAST_ID]
crisperplayer podcast-episodes PODCAST_ID
crisperplayer podcast-download EPISODE_ID
crisperplayer podcast-unsubscribe PODCAST_ID
crisperplayer podcast-import-opml subscriptions.opml
crisperplayer podcast-export-opml [FILE]
```

## Automatic downloads

The download icon on a show turns on **automatic downloads** (CLI:
`podcast-auto ID on|off`). When you check for new episodes (refresh, or
refresh all), up to three new episodes per show download, newest first.
Subscribing never downloads anything, and shows are off by default.
**Settings → Podcast download limit** (250 MB to 10 GB, default 1 GB, with
current usage) caps the space used by downloaded episodes still in the
library; an episode of unknown size counts as 60 MB. When the next episode
would exceed the limit, downloading stops and the refresh says "storage limit
reached". Nothing is deleted to make room: removing played episodes stays
your decision. The app still checks feeds only when you ask.

## Chapters and transcripts

Episodes can link Podcasting 2.0 extras, read from the feed and stored per
episode (schema 14; left empty for private feeds, whose links are re-read at
download):

- **`podcast:chapters`** (JSON chapters): on download, the publisher's
  chapters replace any embedded ones. Entries marked `"toc": false` are
  skipped; chapters past the end of the audio are dropped.
- **`podcast:transcript`**: the best *timed* format is chosen, WebVTT first,
  then SRT, then JSON. HTML and plain text are skipped because they carry no
  timing. Cues keep speakers (`<v Name>`, `Name:`, JSON `speaker`), and
  word-level JSON segments are joined into readable lines. The transcript is
  stored with the book (`transcripts` table). It is not in backups; it is
  fetched again when the episode is downloaded on another device.

The player shows a **Transcript** button for such books. The sheet follows
playback and highlights the current line; scrolling pauses following, and
tapping a line plays from there. Auxiliary files are fetched over HTTPS
(http links are upgraded) with size limits (1 MB chapters, 8 MB transcript).
Any failure (missing, unreadable, too large) is ignored: the episode
downloads and plays without it.
