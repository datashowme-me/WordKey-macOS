#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

SDK_26="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
if [[ -d "$SDK_26" ]] && [[ ! -f "/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/libSwiftUIMacros.dylib" ]]; then
  export SDKROOT="$SDK_26"
fi

EXTRA_FLAGS=()
TESTING_PLUGINS="/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing"
if [[ -d "$TESTING_PLUGINS" ]]; then
  EXTRA_FLAGS+=(-Xswiftc -plugin-path -Xswiftc "$TESTING_PLUGINS")
fi

TMP_STATE="$(mktemp -d /tmp/fountype-bench-state.XXXXXX)"
trap 'rm -rf "$TMP_STATE"' EXIT

FOUNTYPE_BENCHMARK=1 FOUNTYPE_STATE_DIR="$TMP_STATE" \
  swift test -c release --disable-sandbox "${EXTRA_FLAGS[@]}" --filter FountypePerformanceBenchmarks
