# crisper_audio

Direct Dart FFI playback for CrisperPlayer's Windows and Linux applications.
Dart owns transport and feeds a bounded decode → DSP → output pipeline in a
worker isolate. A native miniaudio callback consumes prepared float PCM from a
bounded ring. The callback never invokes Dart, decodes a file, runs a stretch
engine, allocates memory, or takes a control-thread lock.

The package builds one library, `crisper_audio.dll` or `libcrisper_audio.so`,
containing Glint's MP3 and FLAC decoders, the existing four-engine
`just_audio/native/crisper_dsp` core, and the output host. It does not use mpv,
FFmpeg, or SoLoud, and contains no AAC decoder: `native/system_aac.h` reaches
Media Foundation on Windows and an installed GStreamer plugin on Linux. Apple and Android keep their existing playback adapters;
this plugin is not registered on those platforms. The native CMake project
can also build on macOS for host tests.

## Player and decoder support

`NativeAudioPlayer` supports load, play/pause, stop, source-time seek, volume,
and pitch-preserving speed changes from 0.50× to 3.00×. Choose Sonic, Chromium
WSOLA, Signalsmith Stretch or Bungee Basic when constructing the player. The
worker owns decoder, DSP and output handles, checks cancellation during long
scans, and closes its resources before disposal completes. Metadata and
waveform probes use the same bounded decoder.

| Input | Current supported scope |
| --- | --- |
| WAV | Mono/stereo integer PCM 8/16/24/32-bit and float 32/64-bit, including compatible extensible WAV |
| MP3 | MPEG-1/2/2.5 Layer III; Xing/LAME delay and padding; reservoir and synthesis preroll for seeks |
| ADTS AAC | Mono/stereo AAC-LC and HE-AAC v1/v2 through the system decoder; packet-frame duration and seek preroll |
| M4A/M4B/MP4 | Local, unencrypted, non-fragmented AAC-LC and HE-AAC v1/v2; paged sample tables, 64-bit chunk offsets and supported `elst`/`stts` presentation trims |
| Native FLAC | Mono/stereo, 4–24-bit PCM, known STREAMINFO length; bounded frame decoding and CRC-validated frame seeking |

Playback is limited by the shared DSP's 8–192 kHz sample-rate range. The
decoder never holds a whole book's compressed data or PCM. MP3/ADTS indexes
retain at most 16,384 checkpoints. FLAC retains a 2 MiB compressed window and
one block of at most 65,535 frames; larger compressed frames fail explicitly.

ALAC, encrypted/fragmented MP4, multichannel audio, complex edit lists, Ogg Vorbis/Opus/Ogg-FLAC, unknown-length or 32-bit FLAC, and negative
FLAC LPC shifts are outside this decoder's current scope. MP4 gapless trimming
uses edit/sample timing or, without an edit list, an `iTunSMPB` tag whose numbers
add up to the packets.
Unsupported streams report an error. Apple/Android codec support is unchanged
because those platforms use their own playback adapters.

HE-AAC positions and durations count frames at the rate it plays, twice that of
its AAC-LC core. When a low-rate file does not say whether it is HE-AAC, its
first packets are decoded to find out. After a seek, HE-AAC v1 decodes 16 packets
of history and v2 48, because they repeat their parameters only now and then.

## Network sources

`PcmDecoder.open` also takes an `http://` URL (CP-02d). `HttpRangeSource`
reads it with `Range` requests on one kept-alive `RawSynchronousSocket`, in
64 KiB blocks with up to eight blocks of read-ahead, holding at most 8 MiB
(`bufferLimit`). Short or dropped responses are retried three times on a new
connection before `NetworkSourceException`. `https` is refused: the app
passes remote URLs through its loopback relay, which owns TLS, credentials
and a stall timeout, because a synchronous socket has no read timeout of its
own. Constant-bitrate MP3
streams with computed frame positions, verified at three points and at the
end; other MP3 and ADTS are refused, because their seek index needs a full
scan. MP4/M4A/M4B, FLAC and WAV are supported.
`test/network_source_test.dart` compares network and file decoding after
seeks, checks the buffer limit and the bytes read for a start and a seek, and
covers dropped connections, chunked responses and servers without ranges.

## Live streams

`NativeAudioPlayer.loadLive` plays an endless `http://` stream of MP3 or ADTS
AAC, including HE-AAC v1 and v2. `LiveHttpStream` takes only what the socket already holds (up to
about 1 MiB), removes chunked coding and ICY blocks, and dates each
`StreamTitle` to its audio. The decoder starts at the first frame followed by
a matching header and skips corrupt frames, up to 100 in a row. Snapshots
report `live`, `title` and no duration; seeking is refused and speed is 1. A
synchronous socket cannot distinguish a quiet peer from a closed one, so 10
silent seconds end the stream; a server that sends in bursts can ask for up to
120 with `X-Live-Patience`. HLS is refused by name: the app's relay turns it
into one continuous stream first.
`test/live_stream_test.dart` covers these against a local station.

## Native output contract

`native/crisper_output.h` defines ABI version 1. All counts are frames, with
interleaved float32 mono/stereo at 8–384 kHz. One Dart worker/control thread
owns a handle. The audio thread is its only consumer.

- `write` returns the number of accepted frames. The caller retains and
  retries the remainder. A full queue returns zero without overwriting or
  discarding earlier PCM.
- `start` begins/resumes consuming the ring. `pause` stops consuming new PCM
  and preserves queued audio. The already-submitted backend tail may finish;
  snapshots continue to account for that tail while paused.
- `reset` closes/reopens the backend, flushes the ring and all timing credits,
  and leaves paused with zero counters. Closing is necessary because
  miniaudio's PulseAudio `stop` corks the stream without flushing its PCM.
- Volume is a finite linear gain from zero to one. Muted PCM still advances
  the source position; underrun silence does not.
- Errors are explicit and sticky. A failed device, invalid PCM, reported
  route change, or interruption requires a new handle. The callback cannot
  silently fall back to unprocessed audio.

### Position and latency

Three values have different meanings:

| Value | Meaning |
|---|---|
| `buffered_frames` | Accepted PCM still in the application's bounded ring |
| `rendered_frames` | PCM handed to the native backend; excludes underrun zeros |
| `presented_frames` | Rendered PCM that has crossed an estimated backend delay |

The presentation estimate uses a preallocated per-frame credit delay line.
Every callback frame advances the device timeline, including pause and
underrun zeros. Only frames carrying queued PCM create source credits. This
lets the final audio drain after the ring empties and prevents a late write
after an underrun from jumping ahead on the source clock.

`latency_frames` exposes the delay used by that estimate. At open, it is
derived from miniaudio's actual backend period/count, WASAPI's actual buffer
size where available, the fixed callback buffer, and extra period allowance.
It intentionally trails the known buffering. It is **not a hardware or DAC
timestamp, and is not an absolute acoustic latency bound**: audio servers,
Bluetooth and device hardware may add latency the API does not report.
Nothing extrapolates source progress from a Dart wall clock. The Dart player
maps presented output frames through the DSP's source-frame spans.

Reported device route changes and interruptions fail closed so that a new
handle can establish a fresh timing epoch. Some miniaudio backends do not
report every possible device route event; physical-device checks remain
necessary for platform validation.

## Loading and packaging

`lib/src/library.dart` opens the exact packaged library beside the Windows
executable or inside the Linux bundle's `lib/` directory, then verifies
`ca_output_abi_version() == 1`. It does not search for arbitrary installed
Glint or DSP libraries. Tests can supply an explicit path or set
`CRISPER_AUDIO_LIBRARY_PATH`; an incompatible override fails visibly.

Flutter's Linux/Windows FFI plugin CMake wrappers build and bundle the same
native target. Its source dependencies are in the repository; no build step
downloads codecs, DSP engines, or audio output libraries.

The owned miniaudio configuration disables optional JACK loading. Windows
uses native Windows output APIs; Linux retains its host PulseAudio/ALSA
backends. Those Linux client libraries have their own system licenses and
are not relicensed by the miniaudio wrapper.

## Native tests

From the repository root:

```sh
cmake -S packages/crisper_audio/native -B build/crisper_audio \
  -DCMAKE_BUILD_TYPE=Release -DCRISPER_AUDIO_TESTS=ON
cmake --build build/crisper_audio --config Release --parallel
ctest --test-dir build/crisper_audio -C Release --output-on-failure
```

The manual backend runs the exact callback pump deterministically, with
optional simulated latency. Tests verify frame order, stereo channels,
bounded partial writes and wraparound, pause/resume, volume/mute, seek/reset,
invalid PCM, underruns, delayed final tails, and late writes after silence.
A separate null-device test exercises a real native callback thread and the
start/pause/reset/reopen lifecycle without audio hardware. It is not a speaker
or device-latency test.

For Dart integration tests, set `CRISPER_AUDIO_LIBRARY_PATH` to the resulting
shared library and use the player's manual test output.

## Licenses and source pins

The new host and Dart glue are MIT. `native/vendor/miniaudio.manifest.json`
records the exact unchanged miniaudio 0.11.25 header obtained from CometBeat
commit `a9e4d0e553b94369ad883596c9e686e8581c62a2`, with SHA-256 checksums and
the full MIT-0/public-domain grants. Glint's manifest records its source pin
and any local decoder patches. The shared DSP core retains its own reviewed
vendor manifest and the original Sonic, Chromium WSOLA, Signalsmith Stretch,
Bungee Basic and supporting-library notices.

Glint declares MIT. Its AAC sources are not included, and the audit below
rejects them. Matching sources and functional tests do not replace review of
the exact distributed artifacts.

`scripts/audit_native_audio.py` inspects the actual desktop bundle, rejects
bundled mpv/FFmpeg-family binaries, records the native artifact and source
hashes, and executes the real processor/decoder/output ABI in a child process.
The direct-native CI workflow builds on Linux, Windows and macOS, then runs
the Dart decoder/player/app-adapter tests with a required native library. It
also builds real Linux/Windows Flutter bundles and reruns those tests against
the library inside the bundle. These checks exercise a manual/null output
device; they do not establish physical audio-device latency.
