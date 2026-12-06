#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of the source package « qosmo » into DEST:
#   qosmo (QEMU with the Calypso machine, qosmocon) at the root, with the meson subprojects QEMU
#   would download (dtc, berkeley-softfloat-3, berkeley-testfloat-3, keycodemapdb: revisions of their .wrap);
#   c54x_exe/ and grgsm_exe/ (they compile sources of the qosmo tree); deps/libosmocore, built
#   static and linked in (Ubuntu 24.04 has libosmocore 1.7). Commits: SOURCES.
# From the clones of $GSM_ROOT (default /opt/GSM); --fetch: from the repositories (the CI).
# The TI DSP ROM and the firmware are NOT in it (dspcon --dl-rom-web, qosmocon --dl-l1-web).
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
for w in dtc berkeley-softfloat-3 berkeley-testfloat-3 keycodemapdb; do
    f="$D/subprojects/$w.wrap"
    url="$(sed -n 's/^url *= *//p' "$f")"; rev="$(sed -n 's/^revision *= *//p' "$f")"
    if [ "$FETCH" = 1 ]; then
        t="$(mktemp -d)"; git init -q "$t"; git -C "$t" fetch -q --depth 1 "$url" "$rev" || git -C "$t" fetch -q "$url"
        mkdir -p "$D/subprojects/$w"; git -C "$t" archive "$rev" | tar -C "$D/subprojects/$w" -xf -; rm -rf "$t"
    else
        tar -C "$GSM/qosmo/subprojects" --exclude=.git -cf - "$w" | tar -C "$D/subprojects" -xf -
    fi
    # the files meson lays over a wrap (packagefiles)
    [ -d "$D/subprojects/packagefiles/$w" ] && cp -r "$D/subprojects/packagefiles/$w/." "$D/subprojects/$w/"
    echo "$w $rev" >> "$D/deps/VERSIONS"
done
rm -f "$D"/c54x_exe/rom/calypso_dsp.{DROM,PDROM,PROM0,PROM1,PROM2,PROM3}.bin "$D"/c54x_exe/rom/*.txt   # never the ROM
rm -rf "$D/debian"; cp -r "$HERE/debian" "$D/"
