#!/bin/sh
# Runs a command with rustup's default toolchain first on PATH, for local
# builds that compile the Rust SMB bridge for iOS or Android:
#
#   scripts/with_rustup.sh flutter test integration_test/app_test.dart -d <simulator>
#
# A plain rust found first on PATH (Homebrew's `rust` formula, say) has no
# iOS standard library, even when `rustup target add` installed the target;
# the build then fails with "can't find crate for `std`". crisp_storage's
# build hook makes this choice itself from CrispCloud#291 on; this covers
# the revision pinned until then.
set -eu
rustup=$(command -v rustup || true)
for candidate in /opt/homebrew/opt/rustup/bin/rustup /usr/local/opt/rustup/bin/rustup; do
  [ -n "$rustup" ] && break
  [ -x "$candidate" ] && rustup=$candidate
done
if [ -z "$rustup" ]; then
  echo "with_rustup.sh: rustup not found; install it and the targets in docs/IOS_BUILD.md" >&2
  exit 1
fi
bin=$(dirname "$("$rustup" which rustc)")
PATH="$bin:$PATH" exec "$@"
