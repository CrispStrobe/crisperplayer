#!/usr/bin/env bash
# Runs a build command, retrying only when it failed fetching dependencies
# (for example Maven Central answering 429 Too Many Requests to shared CI
# runners). A compile error fails at once.
set -uo pipefail
log=$(mktemp)
for attempt in 1 2 3; do
  "$@" 2>&1 | tee "$log"
  status=${PIPESTATUS[0]}
  [ "$status" -eq 0 ] && exit 0
  if ! grep -qE 'status code 429|Too Many Requests|Could not GET|Could not HEAD|Read timed out|Connection reset' "$log"; then
    exit "$status"
  fi
  [ "$attempt" -eq 3 ] && break
  echo "::warning::Dependency download failed (attempt $attempt); retrying in $((attempt * 90)) s"
  sleep $((attempt * 90))
done
exit "$status"
