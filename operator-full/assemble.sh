#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of operator-full: the metapackages (operator-dsp, operator-full), the
# operator-full command and the list of the core (CORE). Nothing is compiled.
# Build-Depends of DEST/debian/control: the union of the Build-Depends of the modules of CORE,
# read in their own debian/control: here for the packages assembled by osmo-ppa (osmo-ppa/<dir>),
# and for the bench repositories in the git clone of $GSM_ROOT (default /opt/GSM; ppa.sh passes
# the tree it builds from, operator-full install git its DIR): the dependencies of the very commit
# that is built. From GitHub only when there is no clone there (/opt/GSM/<name> is where the
# packages install, not a clone). --fetch changes nothing here (nothing pinned to fetch).
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; PPA_TREE="$(dirname "$HERE")"
GSM="${GSM_ROOT:-/opt/GSM}"; DEST="${1:?assemble.sh DEST [--fetch]}"
mkdir -p "$DEST"
cp -r "$HERE/debian" "$DEST/"; install -m755 "$HERE/operator-full" "$DEST/operator-full"; install -m644 "$HERE/CORE" "$DEST/CORE"

champ() {   # control-file field [package]: a field of the source stanza, or of a binary package
    perl -MDpkg::Control::Info -e '
        my $c = Dpkg::Control::Info->new($ARGV[0]);
        my $s = $ARGV[2] ? $c->get_pkg_by_name($ARGV[2]) : $c->get_source();
        print join(",", grep { defined } map { $s->{$_} } split / /, $ARGV[1]), "\n"' "$@"
}
liste() { tr ',' '\n' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/[[:space:]]\{1,\}/ /g' | grep -v '^$' || true; }

# CORE and the Depends of operator-dsp say the same modules (not modules: osmo-banc-repo, osmo-ppa's
# osmo-all source; the osmo-* services, Osmocom's; asterisk, pulseaudio-utils, telnet, Ubuntu's)
core="$(awk '!/^#/ && NF >= 4 { print $4 }' "$HERE/CORE")"
deps="$(champ "$HERE/debian/control" Depends operator-dsp | liste | grep -vxE '\$\{misc:Depends\}|osmo-banc-repo|osmo-(stp|hlr|mgw|msc|bsc|bts-trx|sip-connector)|asterisk|pulseaudio-utils|inetutils-telnet .*')"
[ "$core" = "$deps" ] || { echo "assemble.sh : CORE et les Depends de debian/control diffèrent :"; diff <(echo "$core") <(echo "$deps"); exit 1; } >&2

t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
union="$(
    while read -r module depot _; do
        case "$depot" in
            osmo-ppa/*) f="$PPA_TREE/${depot#osmo-ppa/}/debian/control" ;;
            *)  r="${depot##*/}"
                if [ -d "$GSM/$r/.git" ] && [ -f "$GSM/$r/debian/control" ]; then f="$GSM/$r/debian/control"
                else git clone -q --depth 1 "https://$depot" "$t/$r" >&2; f="$t/$r/debian/control"; fi ;;
        esac
        [ -f "$f" ] || { echo "assemble.sh : $module : $f absent" >&2; exit 1; }
        champ "$f" "Build-Depends Build-Depends-Indep Build-Depends-Arch" | liste
    done < <(awk '!/^#/ && NF >= 4' "$HERE/CORE") | awk '!vu[$0]++'
)"
[ -n "$union" ] || { echo "assemble.sh : aucune dépendance de construction lue" >&2; exit 1; }
# debhelper-compat first (dh), then one per line in the order of CORE
bd="$( { grep '^debhelper-compat' <<<"$union"; grep -v '^debhelper-compat' <<<"$union"; } | sed '$!s/$/,/; 1!s/^/ /')"
python3 - "$DEST/debian/control" "$bd" <<'PY'
import sys
p, bd = sys.argv[1], sys.argv[2]; s = open(p).read()
old = "Build-Depends: debhelper-compat (= 13)\n"
assert s.count(old) == 1, "debian/control: the Build-Depends line moved"
open(p, "w").write(s.replace(old, "Build-Depends: " + bd + "\n"))
PY
