#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of « operator-full » (metapackages operator-dsp,
# operator-grgsm, operator-full; the operator-full command): github.com/bbaranoff/operator-full at the
# commit of SOURCES, assembled by its own assemble.sh (the Build-Depends: the union of the core's,
# osmo-ppa's packages read in this tree: OSMO_PPA). Since 2026-12-11 operator-full is its own
# repository; this folder only pins it.
# From the clone $GSM_ROOT/operator-full when there is one (default /opt/GSM), else (or --fetch) from GitHub.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GSM="${GSM_ROOT:-/opt/GSM}"; D="${1:?assemble.sh DEST [--fetch]}"; FETCH=0; [ "${2:-}" = --fetch ] && FETCH=1
read -r _ url sha < <(grep -v '^#' "$HERE/SOURCES")
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
if [ "$FETCH" = 0 ] && [ -d "$GSM/operator-full/.git" ]; then src="$GSM/operator-full"
else src="$t/src"; git init -q "$src"; git -C "$src" fetch -q --depth 1 "$url" "$sha" || git -C "$src" fetch -q "$url"; fi
mkdir -p "$t/tree"; git -C "$src" archive "$sha" | tar -C "$t/tree" -xf -
OSMO_PPA="$(dirname "$HERE")" "$t/tree/assemble.sh" "$D" ${2:-}
