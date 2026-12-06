#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of the package osmocom-bb-host into DEST:
#   osmocom-bb at the commit of SOURCES, with local.patch (the bench's changes) applied, and under
#   deps/ the sources of what Ubuntu 24.04 does not have recent enough: libosmocore, libosmo-gprs,
#   osmo-gapk (commits of SOURCES). debian/rules builds them static and links them into the
#   programs: the package depends on no Osmocom library, so it lives beside Ubuntu's or Osmocom's.
# The commits come from the clones of $GSM_ROOT (default /opt/GSM); --fetch: from their
# repositories (the CI). A Launchpad build has no network: everything is in the tree.
# To move to newer sources: edit SOURCES, and on the bench « git -C /opt/GSM/osmocom-bb diff > local.patch ».
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GSM="${GSM_ROOT:-/opt/GSM}"; D="${1:?assemble.sh DEST [--fetch]}"; FETCH=0; [ "${2:-}" = --fetch ] && FETCH=1
mkdir -p "$D/deps"; : > "$D/deps/VERSIONS"
while read -r name url sha; do
    [ -n "$name" ] || continue
    if [ "$FETCH" = 1 ]; then
        src="$(mktemp -d)"; git init -q "$src"
        git -C "$src" fetch -q --depth 1 "$url" "$sha" || git -C "$src" fetch -q "$url"
    else
        src="$GSM/$name"
    fi
    if [ "$name" = osmocom-bb ]; then dst="$D"; else dst="$D/deps/$name"; mkdir -p "$dst"; fi
    git -C "$src" archive "$sha" | tar -C "$dst" -xf -
    echo "$name $sha" >> "$D/deps/VERSIONS"
    [ "$FETCH" = 1 ] && rm -rf "$src"
done < "$HERE/SOURCES"
# the versions configure would ask git for
echo 1.12.1 > "$D/deps/libosmocore/.tarball-version"
echo 0.2.1  > "$D/deps/libosmo-gprs/.tarball-version"
echo 1.1.2  > "$D/deps/osmo-gapk/.tarball-version"
( cd "$D" && patch -s -p1 < "$HERE/local.patch" )
cp "$HERE/local.patch" "$D/deps/osmocom-bb-local.patch"
rm -rf "$D/debian"   # upstream ships its own debian/: ours replaces it
cp -r "$HERE/debian" "$D/"
