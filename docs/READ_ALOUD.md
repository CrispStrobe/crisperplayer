# Read aloud (CP-10)

**Settings → Read aloud** imports your own DRM-free **EPUB** (2 or 3) or
**plain-text** files (`.txt`, `.md`) and reads them with a voice installed
on the device.

## How it works

- **Parsing:** EPUB is read in spine order. Non-linear items, such as a
  navigation page, are skipped. Each spine document becomes a chapter, named
  after its first heading. Its paragraphs are block elements (`p`,
  headings, list items, quotes…), split into sentences. Plain text splits
  into paragraphs at blank lines.
- **Protection:** a book with `META-INF/encryption.xml` or `rights.xml` is
  refused as protected.
- **No new dependencies:** the zip container is read with `dart:io`'s
  raw-deflate decoder plus the existing `xml` package.
- **Your place** is a *(chapter, paragraph, sentence)* triple, saved after
  every sentence (`texts/<id>/state.json` in app storage):
  - It never depends on the voice or speed.
  - Changing either restarts the same sentence.
  - A restart resumes there.
- **Controls:**
  - previous/next sentence and paragraph, and a chapter menu;
  - tapping a paragraph starts there;
  - voice and speed (0.75–2×) choices.

  Each control has a screen-reader label. The current place is announced
  as a live region ("Chapter One, paragraph 2 of 3").
- **Voices:**
  - Apple platforms use `AVSpeechSynthesizer`; Android uses the system
    `TextToSpeech` engine (offline voices only).
  - Both are small channels in the app's own Runner code, with no
    third-party plugin.
  - If the chosen voice was removed, the system voice is used and you are
    told.
  - Without any voice (Windows and Linux for now, or a device with none
    installed), the text stays readable and keeps its place, and reading
    aloud is disabled with an explanation.

## Tests and open items

`test/read_aloud_test.dart` covers:

- a generated multi-chapter EPUB (spine order, non-linear items, a deflated
  entry, DRM refusal, broken input);
- plain text;
- reading across chapters, and restart at the saved place;
- pause, speed and voice changes keeping the sentence;
- navigation;
- a missing voice, and no voice at all;
- the reader's screen-reader labels.

Still open:

- on-device checks of the native voices (macOS, iOS, Android);
- Windows/Linux voices;
- text-based PDF, which comes separately once its reading order is tested.
