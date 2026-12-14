# Search by meaning (part of CP-12)

A transcript can be searched by what a passage is about, not only by its
words: "ships caught in bad weather" finds "A storm rolled in and the
fishing boats raced for the harbour." Everything runs on your own device:
on a computer with CrispEmbed (MIT licence), on Android (64-bit) and iOS with
an embedder built into the app. Neither the transcript nor the query leaves
the device.

It works with any transcript the book has: one made on this device
([Transcription](TRANSCRIPTION.md)) or a podcast publisher's.

## Set up (phone)

In **Settings → Search by meaning**, tap a model. Only then is it
downloaded, from huggingface.co, and checked against a fixed checksum:

- **All languages:** multilingual-e5-small (MIT, 132 MB). Question and book
  may be in different languages.
- **English only:** all-MiniLM-L6-v2 (Apache 2.0, 25 MB).

A GGUF file of your own works too, if it is a BERT or XLM-RoBERTa embedding
model.

## Set up (desktop)

1. Build or download CrispEmbed and get a text-embedding model in GGUF
   format. `all-MiniLM-L6-v2` (Apache 2.0, 19 MB) works well for English;
   `crispembed -m all-MiniLM-L6-v2 "hello"` downloads it once into
   `~/.cache/crispembed/`. Each model has its own licence, shown in
   `crispembed --list-models`.
2. In **Settings → Search by meaning**, choose the `crispembed` program
   and the `.gguf` model.

On a computer the app bundles and downloads nothing itself.

## Use

Open a book's transcript and press the search-by-meaning button next to
the search field. Type what you are looking for and press Enter. The
first search indexes the book once: the transcript is split into passages
of about 30 seconds, never across a pause longer than 10 seconds, and each
passage is embedded. This can take minutes for a long book and can be
cancelled. The ten closest passages are listed with their time.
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

The embedder of the phone apps runs in the same test on a computer. Build it
with `cmake -S packages/crisper_speech/native -B build/speech`, and set
`CRISPER_SPEECH_LIBRARY_PATH` to the library instead of `CRISPER_EMBED_BIN`.
On 2026-12-14, on a Mac, all-MiniLM-L6-v2 found all eight at rank 1, and
multilingual-e5-small all eleven, three of them asked in German or French about
the English text. For four test texts in several scripts, its vectors agreed
with CrispEmbed 0.17.21's (cosine similarity above 0.9997).

## Notes

- English models do poorly on other languages. For German and other
  languages choose a multilingual model. Some families (E5, BGE, Arctic
  Embed, Nomic, Jina v5, MOST, F2LLM-v2, LFM2) expect certain words in front of
  a question or a passage. The app adds them if the file's name contains the
  family's name, so keep it when renaming a file. Books indexed with such a
  model by an earlier version are indexed again on the next search.
- Not tried on a physical phone yet, so speed there is unknown.
- The Return Trail shows what was said in each heard passage; see
  [Return Trail](RETURN_TRAIL.md#transcript-recap).
