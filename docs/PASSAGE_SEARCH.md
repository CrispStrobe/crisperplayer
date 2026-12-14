# Search by meaning (part of CP-12)

A transcript can be searched by what a passage is about, not only by its
words: "ships caught in bad weather" finds "A storm rolled in and the
fishing boats raced for the harbour." Everything runs on this computer
with CrispEmbed (MIT licence). Neither the transcript nor the query leaves
the device.

It works with any transcript the book has: one made on this device
([Transcription](TRANSCRIPTION.md)) or a podcast publisher's.

## Set up (desktop)

1. Build or download CrispEmbed and get a text-embedding model in GGUF
   format. `all-MiniLM-L6-v2` (Apache 2.0, 19 MB) works well for English;
   `crispembed -m all-MiniLM-L6-v2 "hello"` downloads it once into
   `~/.cache/crispembed/`. Each model has its own licence, shown in
   `crispembed --list-models`.
2. In **Settings → Search by meaning**, choose the `crispembed` program
   and the `.gguf` model.

The app bundles and downloads nothing itself.

## Use

Open a book's transcript and press the search-by-meaning button next to
the search field. Type what you are looking for and press Enter. The
first search indexes the book once: the transcript is split into passages
of about 30 seconds, never across a pause longer than 10 seconds, and each
passage is embedded. The ten closest passages are listed with their time.
Tapping one plays from the start of that passage.

The index is a file per book in the app's support folder
(`passages/`). It holds the passage text, times and vectors, and records
the model and a hash of the transcript it was built from. If the
transcript changes or another model is chosen, the book is indexed again
on the next search. Deleting a generated transcript deletes its index.

## CLI

With the desktop app running:

```sh
dart run bin/crisperplayer.dart passage-index BOOK_ID --wait
dart run bin/crisperplayer.dart passage-search ships in a storm --book BOOK_ID
dart run bin/crisperplayer.dart passage-search ships in a storm --limit 5
dart run bin/crisperplayer.dart passage-index-status BOOK_ID
dart run bin/crisperplayer.dart passage-index-delete BOOK_ID
```

Without `--book`, `passage-search` searches every book indexed with the
current model. Each hit has `bookId`, `startMs`, `endMs`, `text` and
`score` (cosine similarity).

## Retrieval check

`test/passage_search_live_test.dart` runs the real CrispEmbed over five
passages and a fixed set of eight known queries worded unlike their
passages. It requires every answer in the top three and at most one miss
at the top:

```sh
CRISPER_EMBED_BIN=/path/to/crispembed \
CRISPER_EMBED_MODEL=~/.cache/crispembed/all-MiniLM-L6-v2-iq4_xs.gguf \
  flutter test test/passage_search_live_test.dart
```

With CrispEmbed built from source (Metal) and `all-MiniLM-L6-v2` IQ4_XS
it found all eight at rank 1.

## Notes

- English models do poorly on other languages. For German and other
  languages choose a multilingual model; models of the E5 family expect
  `query: ` and `passage: ` prefixes, which are not added yet.
- Mobile is not supported: like the transcriber, CrispEmbed runs as a
  separate program.
- The Return Trail shows what was said in each heard passage; see
  [Return Trail](RETURN_TRAIL.md#transcript-recap).
