# LibriVox audiobooks (CP-05)

**Podcasts → LibriVox** (and `crisperplayer librivox-search`) searches the
[LibriVox catalog](https://librivox.org/api/info) of public-domain audiobooks
read by volunteers. **Add to library** imports a project as one offline,
multi-part book.

## Search

- By **title**, as a prefix (`^alice` in the API), or by **author last name**
  (exact; that is how the API matches authors). Leading articles are not
  part of stored titles: search "Time Machine", not "The Time Machine".
- **Language** narrows each page locally; the API has no language filter.
- Results come 25 per page, with sections, readers and translators
  (`extended=1`). Requests are serialized at least one second apart, a
  `429`/`503` `Retry-After` is honored once, and identical searches are cached
  for ten minutes. The User-Agent names the app and version.

## Import

The project's RSS feed supplies the audio files in catalog order. Each file
is downloaded through the managed offline import: HTTPS only (Internet
Archive links are upgraded), redirects across hosts allowed (archive.org hands
off to its storage nodes), container signatures checked, staging removed
afterwards. The files become one book with the project's title and authors, in
order, named `001 - Section title`. A `catalog_imports` row (schema 11) records
the project id, book, catalog link and credits (readers, translators,
language), so a title imports **once**; repeated or concurrent requests return
the same book. Removing the book removes the record. Imports can be cancelled
between and during files.

## Credits and rights

The details sheet shows authors with their dates, translators, every reader,
language, first publication year, length and a link to the catalog page.
Every LibriVox screen carries the rights note: LibriVox recordings are in the
public domain in the USA, while the underlying text may still be protected
elsewhere, so listeners should check the rules where they live.

## Tests

`test/librivox_test.dart` runs against checked-in fixtures
(`test/fixtures/librivox_search.json`, `librivox_rss_3643.xml`): parsing,
pacing and `Retry-After`, caching and the language filter, a multi-reader
title imported once in catalog order with credits, safe file labels, and the
search and details UI. CI never calls the live service. A live smoke check on
2026-12-13 found project 3643 (German, two readers, one translator), read its
12-part RSS feed and downloaded one 5.3 MB part through archive.org's
redirects.
