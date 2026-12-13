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

## Next (CP-04b)

User-selected automatic downloads
with a storage limit, and publisher chapters and transcripts from the
Podcasting 2.0 namespace.
