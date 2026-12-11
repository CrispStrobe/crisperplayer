# Music libraries

CrisperPlayer can store local albums alongside audiobooks. Music is imported
explicitly, so a tagged audiobook folder is never guessed into the album views.
Use **Import music album** during onboarding, **Music → Import album**, or
**Import → Import music album** / **Import music folder** in the library.

## Import and metadata

One import becomes one album. Embedded tags supply the album title, artist or
album artist, genre, year, cover and each track's title, disc and track number.
FLAC, Ogg Vorbis/Opus, ID3v2 and MP4 tags are read. Tracks are ordered by disc
and track number when present, with natural filename order as the fallback.

The album sheet offers the normal **Play** and **Shuffle** actions. Album details
can be edited after import, including album artist, genre and year. Audio is
managed in the same application-support library as audiobooks and is included in
the existing metadata export (without embedding audio).

## Playback behavior

Music plays through the same playback coordinator and system media controls as
audiobooks. The album track list navigates between tracks; the queue follows the
album order unless shuffle is enabled. Shuffle and repeat (**off**, **all**,
**one**) are remembered as player settings and are applied only while music is
loaded. Albums start at 1.0× speed unless that album has a saved override.

The chapter-end sleep-timer mode becomes end-of-track for music. Audiobook-only
features are intentionally unavailable: chapters, automatic and manual
bookmarks, Return Trail, the listening map/coverage recorder, smart rewind and
long-form automatic bookmarks do not run for an album.

## Returning to an audiobook

Playing an album does not replace the saved long-form place. Launch restoration
chooses the most recently played **audiobook**, not the most recent album, so a
partially heard book still resumes at its position and chapter after listening
to music. Switching back to the audiobook restores its own speed, chapter and
bookmark state.

## Limits

Gapless playback has not been qualified against adjacent known samples on every
supported backend, so the app does not advertise it. Albums therefore keep the
backend's normal track-boundary behavior. Music is a local-library feature;
provider libraries such as OpenSubsonic remain separate work in `PLAN.md`.
