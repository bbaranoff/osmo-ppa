#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of osmo-norf: the metapackages osmo-norf-dsp and
# osmo-norf-all, the osmo-all command, and osmo-norf-firmware: five OsmocomBB firmware images
# of the Compal E88 (layer1, trx, loader, hello_world, rssi - highram, .bin and .elf) taken
# ALREADY BUILT from the firmware repository at the commit of SOURCES. Nothing is compiled.
# Without --fetch: from $GSM_ROOT/firmware (default /opt/GSM). With: cloned from GitHub.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${1:?assemble.sh DEST [--fetch]}"; FETCH="${2:-}"
read -r _ url sha < "$HERE/SOURCES"
mkdir -p "$DEST/firmware/board/compal_e88"
cp -r "$HERE/debian" "$DEST/"; install -m755 "$HERE/osmo-all" "$DEST/osmo-all"
if [ "$FETCH" = --fetch ]; then
    T="$(mktemp -d)"; git clone -q "$url" "$T/fw"; git -C "$T/fw" checkout -q "$sha"; SRC="$T/fw"
else SRC="${GSM_ROOT:-/opt/GSM}/firmware"; fi
for f in layer1 trx loader hello_world rssi; do for e in bin elf; do
    git -C "$SRC" show "$sha:board/compal_e88/$f.highram.$e" > "$DEST/firmware/board/compal_e88/$f.highram.$e"
done; done
( cd "$DEST/firmware" && sha256sum board/compal_e88/* > SHA256SUMS && echo "$url $sha" > SOURCE )
[ -z "${T:-}" ] || rm -rf "$T"
