# On-device transcription (CP-11)

The desktop app (macOS, Windows, Linux) can turn your own downloaded
recordings into timed text with [CrispASR](https://github.com/CrispStrobe/CrispASR).
The text can be searched literally, and a tap jumps to that moment.

## Setup

**Settings → On-device transcription**: choose a `crispasr` program and a
model, and optionally a language (`auto` or a code such as `en`). The app
bundles, downloads and uploads nothing:

- It runs the program you chose, on this computer, on the audio files that
  are already here.
- **Licences:** CrispASR is MIT-licensed. Each model has its own licence,
  stated on its download page: for example, OpenAI's Whisper weights
  (`ggml-*.bin`) are MIT. You fetch the model and accept its terms.
- **Only paths are stored** (in the app's preferences). No credentials are
  involved.

## Use

In the player's menu, **Transcribe on this device** works through the
book's files one at a time:

- **Progress:** the menu shows how many tracks are done.
- **While it runs:** playback, bookmarks and everything else keep working.
  It is a separate process.
- **Cancel transcription** stops the process. Nothing is stored, and the
  temporary output is deleted.

When it finishes:

- Each line's time is shifted into book time, so a line in the third file
  seeks to the right place in the book.
- The transcript button opens it:
  - It follows playback.
  - **Search the transcript** lists every line containing your text, with
    its time; tap one to play from there.
  - The bin button deletes a transcript made on this device. The audio, your
    place and your bookmarks stay.

What is refused:

- **A publisher's transcript** (from a podcast feed) is never overwritten or
  deleted by this feature.
- **Streamed books** must be downloaded first; their audio stays on the
  server.
- **Multi-file books** with unknown track lengths must be played once first.

The CLI has the same steps:

```sh
crisperplayer transcribe BOOK_ID --wait     # progress on stderr
crisperplayer transcribe-cancel
crisperplayer transcript BOOK_ID --search "lighthouse"
crisperplayer transcript-delete BOOK_ID
```

## Tests

`test/transcription_test.dart` replaces the program with a fake and covers:

- book-time mapping across tracks;
- the arguments passed to the program;
- cancelling while playback and a new bookmark carry on (nothing is
  stored, and a later run works);
- a publisher transcript kept;
- missing setup, streamed audio, a failing program and a bad language code.

`test/transcript_search_test.dart` covers search, jumping to a match and
deleting.

`test/transcription_live_test.dart` runs the real program on two passages
spoken with macOS `say` (a WAV and an M4A), and checks that both are
recognised and placed in book time. It is opt-in:

```sh
CRISPER_ASR_BIN=/path/to/crispasr CRISPER_ASR_MODEL=/path/to/ggml-tiny.bin \
  flutter test test/transcription_live_test.dart
```

It passed with CrispASR 0.8.55 and `ggml-tiny.bin`.

A transcript can also be searched by meaning: see
[Search by meaning](PASSAGE_SEARCH.md).

Still open:

- mobile, which needs the library embedded rather than a separate program;
- transcript recaps for the Return Trail.
