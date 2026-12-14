# A–B replay and Markdown notes (part of CP-12)

These are the parts of CP-12 that need no transcript or model. Passage
search is in [Search by meaning](PASSAGE_SEARCH.md); transcript recaps
are in the [Return Trail](RETURN_TRAIL.md#transcript-recap).

## A–B replay

In the player's menu:

1. Choose **A–B replay: mark A here** where the passage starts.
2. Choose **A–B replay: mark B here** where it ends. B must be at least one
   second after A.
3. Playback returns to A and repeats the passage. A chip above the progress
   bar shows it ("Replaying 12:04–12:31"). Its ✕ button, or **Stop A–B
   replay** in the menu, ends it.

How it behaves:

- **Book time:** A and B are book positions, so a passage may span two
  files.
- **Jumping back:** it happens only when playback itself runs across B. If
  you seek past B on purpose, playback carries on from there.
- **Clearing:** opening another book, or radio, clears the loop. It is not
  saved; a restart begins without it.
- **Not allowed** during a Return Trail, or in a multi-file book whose track
  lengths are unknown.

The desktop CLI has the same steps: `crisperplayer loop-a`, `loop-b` and
`loop-clear`. `status` reports `loopStartMs` and `loopEndMs`.

## Markdown notes

On a book's **Bookmarks** screen, the share button exports your manual
bookmarks and their notes as Markdown:

```markdown
# The Long Book

*Ann Writer*

3 notes, exported from CrisperPlayer on 2026-12-13.

## Chapter One

- **04:10** The argument starts
  > Compare with chapter 3.
```

What goes in:

- Notes are grouped by chapter and sorted by position.
- Automatic bookmarks are left out.
- Characters in your titles and notes that would read as Markdown syntax
  are escaped, so they print as written.

Where it goes:

- **Desktop:** the file goes to a folder you choose.
- **Mobile:** it is saved in the app's documents and offered to the share
  sheet.

`crisperplayer notes [BOOK_ID]` prints the same Markdown, so
`crisperplayer notes > notes.md` writes it to a file.
