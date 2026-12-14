# Read aloud (CP-10)

**Settings → Read aloud** imports your own DRM-free **EPUB** (2 or 3),
**PDF** with a text layer, or **plain-text** files (`.txt`, `.md`) and reads
them with a voice installed on the device.

## How it works

- **Parsing:** EPUB is read in spine order. Non-linear items, such as a
  navigation page, are skipped. Each spine document becomes a chapter, named
  after its first heading. Its paragraphs are block elements (`p`,
  headings, list items, quotes…), split into sentences. Plain text splits
  into paragraphs at blank lines.
- **PDF:** the app reads the PDF's own text, without rendering pages:
  - Pages in order; text in the order it is drawn, decoded through each
    font's Unicode map or its encoding (ligatures such as "fi" become
    letters again).
  - Lines are joined into paragraphs by line spacing, indents, short last
    lines and font size; headings become their own paragraphs; a word
    hyphenated at a line end is joined. A paragraph that continues on the
    next page stays whole, and two-column pages read column by column.
  - Running headers and footers and page numbers are left out.
  - The PDF's outline names the chapters; without one, every ten pages
    make a section ("Pages 1–10").
  - A PDF encrypted only to restrict printing or copying opens (RC4 and
    AES, 40 to 256 bits). One that needs a password to open is refused, as
    is a scanned PDF without a text layer, each with a message saying so.
  - Parsing runs off the interface thread. Nothing is added to the app:
    the PDF reader is the app's own Dart code.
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
  - **Windows** uses its built-in speech synthesizer (SAPI) through
    PowerShell: one process stays open while reading, so sentences follow
    without a pause. Voices are those in Settings → Time & language →
    Speech.
  - **Linux** uses `espeak-ng` when it is installed (`apt install
    espeak-ng`), one short process per sentence.
  - On both, the text goes in on standard input and the voice name as data,
    never as part of a command line.
  - If the chosen voice was removed, the system voice is used and you are
    told.
  - Without any voice (for example Linux without `espeak-ng`), the text stays readable and keeps its place, and reading
    aloud is disabled with an explanation.

## Seeing what will be read

`crisperplayer read-text FILE [--plain]` prints what read aloud would read
from an EPUB, PDF or text file (title, sections, sentences) without the app
running.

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

`test/pdf_text_test.dart` reads PDFs made by Chromium (one and two
columns), LibreOffice, qpdf (object streams; RC4-40, AES-128 and AES-256
encryption with an empty password) and refuses one that needs a password;
see `test/fixtures/pdf/README.md` for how each was made. Hand-built PDFs
cover simple-font encodings and glyph names, TJ spacing, inline images,
form XObjects, every text filter (Flate, ASCIIHex, ASCII85, LZW), running
heads, page sections, outlines, scanned and broken pages.

`test/command_speech_engine_test.dart` drives the Windows and Linux engines
through stand-in scripts (arguments, stdin, one synthesizer per reading,
stop, failure). With `CRISPER_ESPEAK=/path/to/espeak-ng` it also runs the
real espeak-ng, which lists its voices and speaks German into a WAV file.

Still open:

- on-device checks of the native voices (macOS, iOS, Android);
- an on-device check of the Windows synthesizer (its script is covered only
  by the stand-in);
- PDF: right-to-left and vertical text, tables, and footnotes, which are
  read where they are drawn; the browser player does not read PDFs.
