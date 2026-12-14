# On-device transcription (CP-11)

The app (macOS, Windows, Linux, Android, iOS) can turn your own downloaded
recordings into timed text with [CrispASR](https://github.com/CrispStrobe/CrispASR).
The text can be searched literally, and a tap jumps to that moment.

## Setup on a computer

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

## Setup on a phone

A phone cannot run a separate program, so the recognizer is part of the app:
CrispASR's Whisper core, about 1.3 MB ([`packages/crisper_speech`](../packages/crisper_speech/README.md)).
No model is included. **Settings → On-device transcription** offers three:

| Model | Download | |
| --- | --- | --- |
| Standard (`base`) | 82 MB | Good accuracy for most recordings |
| Small (`tiny`) | 32 MB | Fastest, with more mistakes |
| Accurate (`small`) | 190 MB | Fewest mistakes, several times slower |

- **Nothing is fetched until you tap a model.** It comes from
  [huggingface.co](https://huggingface.co/ggerganov/whisper.cpp), which sees the
  phone's IP address. The app checks the file against a fixed checksum.
- **Licence:** OpenAI's Whisper weights are MIT.
- **Your own Whisper model** (`ggml-*.bin`) can be used instead, from a file.
- Models stay out of the iCloud backup, and the bin button deletes them.
- Keep the app open, or keep listening, while it works: the system stops apps
  that sit in the background. A long book takes a while and uses the battery.
- 32-bit Android phones are too slow for this; the app does not offer it there.

## Use

In the player's menu, **Transcribe on this device** works through the
book's files one at a time:

- **Progress:** the menu shows how many tracks are done.
- **While it runs:** playback, bookmarks and everything else keep working.
- **Cancel transcription** stops it. Nothing is stored, and the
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

For phones, `test/phone_transcription_test.dart` covers model downloads
(checked, cut short, changed, cancelled), book time, cancelling and the setup
sheet. `.github/workflows/speech.yml` transcribes real speech with the built-in
recognizer on Linux, and a WAV and an AAC recording on an Android emulator.
On 2026-12-14 a 15-minute spoken M4A was transcribed with the Apple build on a
Mac: none of its 130 numbered sentences was lost or repeated where the
five-minute parts meet.

A transcript can also be searched by meaning: see
[Search by meaning](PASSAGE_SEARCH.md).

Still open:

- a run on physical phones;
