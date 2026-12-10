#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of the source package « c54x-exe » into DEST:
#   c54x_exe/ (the C54x emulator, dspcon) and grgsm_exe/, with what they compile from elsewhere:
#   the qosmo tree at the root (hw/arm/calypso, contrib/hors-qemu, include - QEMU itself is NOT
#   built here) and deps/libosmocore, built static and linked in (Ubuntu 24.04 has 1.7).
#   Commits: SOURCES. From the clones of $GSM_ROOT (default /opt/GSM); --fetch: from the repositories.
# The TI DSP ROM is NOT in it: dspcon --dl-rom-web fetches it when the user asks.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GSM="${GSM_ROOT:-/opt/GSM}"; D="${1:?assemble.sh DEST [--fetch]}"; FETCH=0; [ "${2:-}" = --fetch ] && FETCH=1
mkdir -p "$D/deps"; : > "$D/deps/VERSIONS"
prendre() {   # name url sha dest
    local src="$GSM/$1"
    if [ "$FETCH" = 1 ]; then
        src="$(mktemp -d)"; git init -q "$src"
        git -C "$src" fetch -q --depth 1 "$2" "$3" || git -C "$src" fetch -q "$2"
    fi
    mkdir -p "$4"; git -C "$src" archive "$3" | tar -C "$4" -xf -
    [ "$FETCH" = 1 ] && rm -rf "$src"; echo "$1 $3" >> "$D/deps/VERSIONS"
}
while read -r name url sha; do
    case "$name" in
        qosmo)       prendre "$name" "$url" "$sha" "$D" ;;
        libosmocore) prendre "$name" "$url" "$sha" "$D/deps/libosmocore"; echo 1.12.1 > "$D/deps/libosmocore/.tarball-version" ;;
        ?*)          prendre "$name" "$url" "$sha" "$D/$name" ;;
    esac
done < "$HERE/SOURCES"
rm -f "$D"/c54x_exe/rom/calypso_dsp.{DROM,PDROM,PROM0,PROM1,PROM2,PROM3}.bin "$D"/c54x_exe/rom/*.txt   # never the ROM
# the free ROM as built here (rom-libre-images/COMMIT): shipped when the build of debian/rules
# (tic54x binutils from binutils-source) fails or gives other bytes
rm -rf "$D/rom-libre-images"; cp -r "$HERE/rom-libre-images" "$D/"
rm -rf "$D/debian"; cp -r "$HERE/debian" "$D/"
