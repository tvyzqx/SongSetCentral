#!/usr/bin/env bash
# Fetches sqlite3.wasm and compiles drift_worker.js into web/. Both belong to
# the versions of `sqlite3` and `drift` in pubspec.lock; run it again after
# updating either (the script stops when the pinned version no longer fits).
set -euo pipefail
cd "$(dirname "$0")/.."

SQLITE3_VERSION=3.3.2
SQLITE3_SHA256=cb6b6b3a6d6cd912ef3b95ab995714a4e91694aa9a9d1cd15542314fb44982d0

locked="$(awk '$0=="  sqlite3:"{f=1} f&&/version:/{gsub(/"/,"",$2);print $2;exit}' pubspec.lock)"
if [ "$locked" != "$SQLITE3_VERSION" ]; then
  echo "pubspec.lock has sqlite3 $locked: raise SQLITE3_VERSION and its checksum in $0" >&2
  exit 1
fi
if ! echo "$SQLITE3_SHA256  web/sqlite3.wasm" | sha256sum -c - >/dev/null 2>&1; then
  tmp="$(mktemp)"
  curl -fsSL -o "$tmp" \
    "https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-$SQLITE3_VERSION/sqlite3.wasm"
  echo "$SQLITE3_SHA256  $tmp" | sha256sum -c - >/dev/null
  mv "$tmp" web/sqlite3.wasm
  chmod 644 web/sqlite3.wasm
fi
dart compile js -O4 --no-source-maps -o web/drift_worker.js tool/web/drift_worker.dart
rm -f web/drift_worker.js.deps
