# Glint streaming decoder subset

Source: <https://github.com/CrispStrobe/glint>, commit
`7b458cff0fc9c397f671c422db4770c72fc22f5c` (2026-11-02).
The upstream project declares the MIT license retained in `LICENSE`.
`UPSTREAM.json` records SHA-256 for every original and retained file; the
reproducible local changes are in `UPSTREAM.patch`.

This subset compiles the MPEG-1/2/2.5 Layer III and native FLAC frame decoders,
the Ogg Vorbis I decoder and the Opus decoder (SILK, CELT and hybrid modes;
mono and stereo), and their required tables. It contains no AAC code or tables, encoder objects,
command line tools, WASM, FFmpeg library or resampler. AAC is decoded by the
operating system (`../../system_aac.h`). The upstream FLAC whole-file
convenience function is excluded by `CRISPER_FLAC_FRAME_ONLY`.
The host uses the separate `../../glint_bridge.cpp` bounded-frame ABI.

## Vorbis and Opus

The Vorbis and Opus files are unmodified. Glint's per-packet Vorbis decoder
and setup parser sit in an unnamed namespace of `src/vorbis_decoder.cpp`,
behind its whole-file `decode_ogg()`; `../../glint_ogg.cpp` includes that
source file to reach them, so `glint.cmake` does not compile it on its own.
Opus uses the public `glint::opus::OpusDecoder`. Dart reads the Ogg pages
(`lib/src/decoder_ogg.dart`) and passes one packet per call. Upstream reports
that the Opus decoder passes all 12 RFC 6716/8251 test vectors and that the
Vorbis decoder matches libvorbis. Against libopus's own decoder
(through FFmpeg's `-c:a libopus`), mono SILK at 16 kbit/s decodes to
identical samples and stereo CELT at 64 kbit/s to 81 dB SNR (largest
difference 2.7e-5). An earlier note here reported a two-sample offset for
SILK; that reference had been FFmpeg's own Opus decoder, which resamples
SILK differently (checked 2026-12-22).

## Local decoder changes

The bridge initializes upstream static Huffman/window tables once before
concurrent decoder creation, checks frame sizes and finite output, and keeps
C++ exceptions inside the C ABI. Dart reads one compressed frame at a time.

The FLAC patch exposes its existing independent frame parser and decoder,
including consumed bytes and absolute sample numbers. It preserves header
CRC8 and complete-frame CRC16 verification, supports FLAC's 36-bit sample
number encoding, accepts frames of streams whose STREAMINFO states no total
length (0, as live streams do), bounds predictor output and short-frame warmup, and removes
an upstream 31-bit unary-code restriction that rejected valid Rice residuals.
Signed wasted-bit restoration uses multiplication rather than shifting negative
integers. Only the bounded frame functions are built for this application.

The Dart FLAC path reads STREAMINFO, skips pictures/comments without copying,
and seeks by bounded header search plus CRC-validated frame numbers. It keeps
at most 2 MiB of compressed read-ahead and one PCM block (at most 65,535 frames).
It supports native FLAC, mono/stereo 4–24-bit PCM, 8–384 kHz and the pinned
decoder's supported prediction tools; FLAC in Ogg and streams that state no
length (radio) go through the same frame decoder. 32-bit FLAC and negative LPC
quantization shifts are not supported. Neither opening nor seeking requires whole-file decoding.

The Opus decoder is Glint's clean-room implementation from RFC 6716 and
RFC 7845 (multistream, for surround); no libopus source is included.
