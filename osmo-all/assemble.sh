#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of osmo-all: the three metapackages (osmo-all,
# osmo-dsp, osmo-grgsm), osmo-banc-repo (the Osmocom apt repository and its key) and the osmo-all command. Nothing is fetched, nothing is compiled.
# The firmware is in no package: qosmocon --dl-l1-web takes the layer 1 in
# https://github.com/bbaranoff/firmware (board/compal_e88/layer1.highram.bin and .elf).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${1:?assemble.sh DEST [--fetch]}"
mkdir -p "$DEST"
cp -r "$HERE/debian" "$HERE/repo" "$HERE/perf" "$DEST/"; install -m755 "$HERE/osmo-all" "$DEST/osmo-all"
