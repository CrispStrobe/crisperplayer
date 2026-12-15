# Audio codec patents and native decoder direction

Reviewed 11 November 2026; AAC routes updated 14 December 2026. This records the engineering decision and the
limits of the available evidence. It is not a patent clearance opinion.
Source licenses, codec patents, and the exact distributed binary are separate
questions. Passing the source/license audit does not answer all three.

## Current status

No AAC decoder is bundled on any platform. Glint decodes MP3, FLAC, Ogg Vorbis
and Opus on Windows and Linux; its
AAC sources and tables were removed from this repository's build and vendored
closure, and `scripts/audit_native_audio.py` rejects them if they return.
Nothing falls back to a bundled decoder when the system has none: the app says
what to install.

- **Windows:** the Microsoft AAC decoder (Media Foundation).
- **Linux:** the AAC plugin of an installed GStreamer (`avdec_aac`,
  `fdkaacdec` or `faad`), loaded at run time. The app does not ship, install
  or link it. Whether that installation is covered is the concern of whoever
  supplies it; this document does not assert that it is.
- **Android and Apple:** their platform media adapters, as before.

This removes the implementation we distribute from the question. It is not a
patent clearance opinion for the operating systems' decoders.

## Source-license selection is necessary but insufficient

New decoder source closures remain limited to the permissive grants in
[the dependency policy](LICENSE_POLICY.md). Include copied tables and native
transitive dependencies, and preserve their original notices.

- [Apache-2.0 section 3](https://www.apache.org/licenses/LICENSE-2.0) grants
  contributor-controlled patent claims necessarily infringed by the relevant
  contribution/combination. It cannot grant unrelated third parties' patents.
- MIT/BSD/Unlicense text does not contain an equivalent express patent grant;
  separate grants or other legal rights must not be assumed absent or present
  solely from that label.
- [CC0 section 4(a)](https://creativecommons.org/publicdomain/zero/1.0/legalcode.en)
  expressly leaves patent rights unaffected. Public-domain copyright treatment
  is not a patent license.

The existing Sonic, Chromium WSOLA, Signalsmith and Bungee source reviews are
not independent patent searches. Sonic's Apache grant and Bungee's
[MPL-2.0 contributor grant](https://www.mozilla.org/en-US/MPL/2.0/) have defined
scope. No separate royalty requirement was identified in the reviewed project
materials, but that is not a non-infringement warranty. Existing Bungee/Eigen
MPL code remains within the previously selected DSP scope; MPL is not eligible
for new decoder additions under the owner's stricter rule.

## AAC: do not use age as a clearance test

[Via LA's current AAC program](https://www.via-la.com/licensing-programs/aac/)
expressly includes AAC-LC, HE-AAC v1/v2, xHE-AAC and MPEG-D DRC. Its published
position distinguishes licensing decoder/encoder products from distributing
AAC-encoded content. That does not establish which unexpired claims apply to
this implementation in each jurisdiction, nor whether an existing platform
license covers this app.

Consequently, AAC-LC's age is not sufficient evidence for calling it cleared.
The case for AAC-LC is nevertheless much stronger than for AAC+: Fedora ships
[an LC-only FDK build after Red Hat's legal review](https://bugzilla.redhat.com/show_bug.cgi?id=1501522)
and leaves out SBR and PS. Against that, no licensor states that the AAC-LC
patents have expired, and [a reading of the pool's 2018 list](https://hydrogenaudio.org/index.php/topic,118084.0.html)
puts the last baseline AAC patent in 2028. Bundling AAC-LC again would be a
decision for the owner, not a technical default.
Adding newer AAC tools expands the implementation being assessed; restricting
to LC does not itself establish an exemption. The Apache license on
[Ittiam/AOSP libxaac](https://github.com/ittiam-systems/libxaac) does not resolve
third-party AAC claims. Keep libxaac out of the default additions until the
distribution position is established.

[Fraunhofer's implementation guidance](https://www.iis.fraunhofer.de/en/ff/amm/impl.html)
directs developers to determine whether their application is already covered
by an existing license. Using a shipped OS decoder reduces the implementation
we distribute, but no public source reviewed here establishes universal app
indemnity. Via's Android-OEM warning concerns device manufacturers; it is not
evidence that every app using MediaCodec separately owes a fee.

## Preferred platform routes

All decoder routes produce PCM for the shared speed processors. Choosing an
OS decoder does not require giving up Dart transport or replacing the four
DSP choices with an OS playback-speed implementation.

| Platform | Engineering direction | Evidence and qualification |
| --- | --- | --- |
| Android | Keep Media3/platform MediaCodec decoding and the existing PCM processors. | [Android's format matrix](https://developer.android.com/media/platform/supported-formats) documents AAC-LC and HE-AAC v1/v2 decoding, with xHE-AAC from Android 9. Check the actual device/format capability. Do not copy AOSP codec code into the app merely because it is available. |
| iOS/macOS | Keep AVFoundation/AudioToolbox decoding and the Apple/native processor adapters. | [Apple's WWDC20 explanation](https://developer.apple.com/videos/play/wwdc2020/10158/) dates xHE file playback to iOS 13/macOS Catalina. Availability, channel support and container handling remain platform-specific. |
| Windows | Done: Microsoft's Media Foundation decoder behind the bounded decoder interface. | Microsoft's [AAC transform](https://learn.microsoft.com/en-us/windows/win32/medfound/aac-decoder) provides LC/HE and float PCM. [Fraunhofer confirms](https://www.audioblog.iis.fraunhofer.com/xhe-aac-windows11) Microsoft licensed its xHE implementation for the Windows 11 2022 update. Query capabilities, including [Windows N / Media Feature Pack](https://support.microsoft.com/en-us/windows/experience/platform-variants/media-feature-pack-for-windows-n). Broader AAC support needs its own timing/parser tests. |
| Linux | Done: permissive bundled decoders for the other formats; AAC only through an installed GStreamer plugin. | No universal equivalent OS AAC service has been established for the supported Linux targets. A system FFmpeg/GStreamer installation, dynamically loaded plugin or user-installed codec is not by itself evidence of patent coverage or compliance with the new-decoder source policy. |

### Implementation boundary

`packages/crisper_audio/native/system_aac.h` is the whole interface: raw access
units in, timestamped PCM out. The decoder's timestamps place every block, so
one that buffers packets or drops a broken one cannot shift positions. Tests
cover trim, repeated seeks, corrupt input, AAC+ radio and recordings, and a missing codec on Linux,
Windows and the macOS host build. On Windows the decoder is created in the
process' multithreaded COM apartment, because a Dart isolate has no fixed
thread. xHE-AAC is not supported on either desktop platform.

## Permissive additions with better documented format positions

These are engineering candidates, not a guarantee that no third-party claim
could ever arise. The selected implementation still needs its source and
artifact review.

| Format | Primary-source position | Decision for this app |
| --- | --- | --- |
| FLAC | [Xiph](https://xiph.org/flac/license.html) states no format royalties and no known patents covering the formats or implemented methods. Reference libraries are BSD; some accompanying tools are GPL. | Retain current FLAC and consider a permissive library for wider coverage. |
| Vorbis | [Xiph](https://www.xiph.org/vorbis/faq/) describes a patent/royalty-free format and BSD reference libraries. | Added on Windows and Linux through Glint's clean-room Vorbis I decoder (MIT), 2026-12-15. |
| Opus | [The project](https://opus-codec.org/license/) provides BSD code and explicit royalty-free patent grants with defensive conditions. It is patented, not unpatented. | Added on Windows and Linux through Glint's clean-room decoder (MIT), mono and stereo, 2026-12-15; `DESKTOP-AUDIO.txt` points to the grants. |
| MP3 | [Fraunhofer](https://www.audioblog.iis.fraunhofer.com/mp3-software-patents-licenses) says the last core patent in its Technicolor program expired on 23 April 2017, while distinguishing possible implementation/enhancement claims. | Retain the permissive implementation; describe that portfolio's expiration accurately. |
| ALAC | [Apple's reference implementation](https://macosforge.github.io/alac/) is Apache-2.0, with its contributor patent grant. | Viable additional decoder; this is not proof of universal third-party clearance. |

Opus has an additional nuance: [Vectis's current pool policy](https://www.opuspool.com/home)
targets end-user hardware and says its program is not directed at open-source
software/apps/content distributed independently of hardware. That is a
published program policy, not an irrevocable third-party patent license or
proof of the pool's essentiality claims. Record the standalone-app scope and
reassess if the product is later bundled with hardware.

## Release evidence to retain

For any codec with unresolved asserted patent coverage, record a concrete
decision for the actual decoder/profile, distributed implementation, product
model, target countries and OS versions. A qualified patent adviser can assess
claim scope/expiry and applicable platform or supplier grants; a pool can
confirm the scope of its own agreement. Do not equate an interested party's
marketing page with a legal determination of infringement.

Keep source-license status, patent-review status and packaged-artifact status
separate in the inventory. A source grant becoming reviewed must not silently
promote either of the other statuses. Routine feature-branch testing may
continue while the existing enforced distribution review remains incomplete.
