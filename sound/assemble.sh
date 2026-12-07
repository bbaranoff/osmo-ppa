#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of osmo-banc-sound: banc-son (a live microphone for the
# bench), its user service and its settings. Nothing is fetched, nothing is compiled.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${1:?assemble.sh DEST [--fetch]}"
mkdir -p "$DEST"
cp -r "$HERE/debian" "$HERE/bin" "$HERE/default" "$HERE/systemd" "$HERE/README.md" "$DEST/"
