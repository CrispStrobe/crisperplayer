# Crisp packaging patch

This is dart_smb2 0.2.5, retaining its BSD-3-Clause license and upstream authors.
The Dart transport implementation is unchanged. libsmb2 remains LGPL-2.1-or-later.

The upstream Apple binaries cannot accommodate Dart's longer install names in
some checkout paths. The hook now builds Apple assets from the exact r10 source
recipe with `-Wl,-headerpad_max_install_names`. It needs Xcode, Python 3, curl,
make/zip and the command-line tools. Other platforms retain upstream r10's
checksum-verified release binaries. Explicit local-library overrides still work.

`native/` contains the Apple recipe, shared patches, config and license texts from
libsmb2-scripts commit `eca28a3ef007d6c268ebfd4a4950a0c28de6335c`.
`UPSTREAM.json` records each original file's SHA-256. Our recipe changes add header
padding and bounded source-download timeouts. Source is pinned to libsmb2 commit
`4d9ce67863332462236d86bf76c85617a0b2897d`, verified against its archive hash before
patching or compiling. Build variables cannot replace that pin. Each hook build
uses an isolated output tree; original files and the global pub cache are read-only.

The r10 update also includes upstream fixes for encrypted request handling,
malformed replies and NTLM initialization. This preserves the libsmb2 fallback
while updating its native runtime. Final app artifacts must still include the
LGPL notice and corresponding source/build recipe, plus their own binary hashes.

## CrisperPlayer: no libsmb2 in iOS apps

Vendored into CrisperPlayer from CrispCloud `e0d29a7c` (`packages/dart_smb2`).
`hook/build.dart` honours `hooks.user_defines.dart_smb2.skip_ios: true`: for an
iOS target it adds no code asset, so the LGPL-2.1 libsmb2 binary is not in the
App Store build. CrisperPlayer uses the Rust SMB engine (crisp_storage) on iOS.

`skip_macos: true` does the same for macOS targets (since 0.1.0 build 23): a
signed Mac app gives users no practical way to replace the library, which
LGPL-2.1 requires, so macOS also uses only the Rust engine. Android, Linux and
Windows still bundle libsmb2 as a separately replaceable shared library.
