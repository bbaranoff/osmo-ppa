#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of osmo-banc-demo: the demo command (the bench from its
# install to a call to 600, recorded with asciinema, readable in a large room). Nothing fetched or compiled.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${1:?assemble.sh DEST [--fetch]}"
mkdir -p "$DEST"
cp -r "$HERE/debian" "$HERE/bin" "$HERE/README.md" "$DEST/"
