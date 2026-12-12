#!/bin/bash
# =============================================================================
#  ppa.sh - the repositories of the GSM bench, as source packages for a Launchpad PPA (osmo-ppa)
# =============================================================================
#
#  Each repository (operator, pbx, interface, osmo-gtk, pmos,
#  calamares, addition, firmware) carries its debian/ (arch all, installed into
#  /opt/GSM/<name>). Launchpad takes SOURCE packages only and builds them itself:
#  this script makes them, signed, and uploads them.
#
#      ./ppa.sh                         builds the source packages into ./ppa/, from /opt/GSM
#      ./ppa.sh --clone                 from fresh clones of github.com/<--owner>/<name> (the CI does this)
#                                       (unsigned: a dry run, nothing leaves the machine)
#      ./ppa.sh --key <GPG id>          signs them with your Launchpad key
#      ./ppa.sh --key <id> --upload ppa:<you>/<ppa>     and uploads them (dput)
#      ./ppa.sh --only operator,interface some of them
#      ./ppa.sh --modules               the modules taken out of osmo-operator (osmo-banc-<module>)
#      ./ppa.sh --series noble --rev 2  another series / a re-upload of the same commit
#      ./ppa.sh --binary --suffix +local1 --out DIR
#                                       BINARY packages (.deb, unsigned) instead, for this machine
#                                       (operator-full install git); the build dependencies must be
#                                       installed. --suffix: appended to the version, so that a local
#                                       build passes before the PPA's for the same commit
#      ./ppa.sh --fetch                 the packages assembled here take their pinned sources from
#                                       the network (as --clone does), the bench repositories from /opt/GSM
#
#  Version: 0.1+git<date>.<commit>~<series><rev> - from git, debian/changelog is rewritten
#  in the copy that is built (the repository is not touched). An upload of a version
#  Launchpad already has is refused: --rev 2.
#
#  Once, before the first upload (see README « PPA »): a Launchpad account, your GPG key
#  registered there, the PPA created. Tools: dpkg-dev, debhelper, dput, gnupg (devscripts
#  for debsign is not needed: dpkg-buildpackage signs).
# -----------------------------------------------------------------------------
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GSM="${GSM_ROOT:-/opt/GSM}"
# [2026-12-06] what the PPA carries: four bench repositories (their own debian/), then the packages
# assembled here: osmocom-bb (host programs, make nofirmware), qosmo (QEMU Calypso, qosmocon), c54x (c54x-exe, grgsm-exe),
# gr-gsm (with its Python environment), sound (osmo-banc-sound: a live microphone, banc-son),
# osmo-all (osmo-dsp, osmo-grgsm, osmo-all, the osmo-all command), demo (osmo-banc-demo: the demo command).
# Versions carry the commit date AND time (git202612061412.<sha>): two commits of one day stay ordered.
# addition, firmware keep their debian/ (--only takes them): not sent. [2026-12-12] pmos and calamares are sent (MODULES).
# operator-full (operator-dsp, operator-grgsm, operator-full; the operator-full command): the metapackage of the migration of
# osmo-operator to independent packages (github.com/bbaranoff/operator-full, MIGRATION.md).
# [2026-12-09] smsc (gsup-smsc-proto: proto-smsc-daemon, the SMS PDU tools): what osmo-banc-sms starts; without it
# the HLR has no route for the SMSC and every SMS of a mobile is rejected.
# [2026-12-12] osmo-gtk (the window; its tools: operator-tools), operator-iso, operator-arm, operator-docker (the images: they call
# operator-full iso / arm / docker), each its own repository with its debian/.
REPOS="operator pbx interface osmocom-bb qosmo c54x gr-gsm sound smsc osmo-all demo operator-full operator-tools osmo-gtk operator-iso operator-arm operator-docker"
# [2026-12-07] the logical modules taken out of osmo-operator (one repository each, package osmo-banc-<module>,
# installed into /opt/GSM/<module>): --modules takes them all, --only some. Not in REPOS: their scripts
# still expect the osmo-operator tree (github.com/bbaranoff/operator-full, MIGRATION.md).
MODULES="4g build calamares capture ciphering desktop doc dongle fft fleet gapk gprs ism lora-link magnetite node ofono perf pmos rescue scheduler security sim sms ss7 transceiver wan wireguard"
OUT="$HERE/ppa"; KEY=""; PPA=""; ONLY=""; SERIES=noble; REV=1; CLONE=0; OWNER=bbaranoff; BINARY=0; SUFFIX=""; FETCH=0
while [ $# -gt 0 ]; do
    case "$1" in
        --key)    KEY="${2:?}"; shift ;;
        --upload) PPA="${2:?}"; shift ;;
        --only)   ONLY="${2:?}"; shift ;;
        --series) SERIES="${2:?}"; shift ;;
        --rev)    REV="${2:?}"; shift ;;
        --out)    OUT="${2:?}"; shift ;;
        --clone)  CLONE=1; FETCH=1 ;;
        --fetch)  FETCH=1 ;;
        --modules) ONLY="${MODULES// /,}" ;;
        --binary) BINARY=1 ;;
        --suffix) SUFFIX="${2:?}"; shift ;;
        --owner)  OWNER="${2:?}"; shift ;;
        -h|--help) sed -n '2,34p' "$0" | sed 's/^#\{1,2\} \{0,1\}//'; exit 0 ;;
        *) echo "option inconnue : $1 (--help)" >&2; exit 2 ;;
    esac
    shift
done
[ "$BINARY" = 1 ] && [ -n "$PPA$KEY" ] && { echo "ppa.sh : --binary fait des paquets pour cette machine : ni --key ni --upload (Launchpad ne prend que des paquets source)" >&2; exit 2; }
[[ "$SUFFIX" =~ ^[A-Za-z0-9.+~]*$ ]] || { echo "ppa.sh : --suffix : lettres, chiffres, . + ~ seulement" >&2; exit 2; }
[ -n "$PPA" ] && [ -z "$KEY" ] && { echo "ppa.sh : --upload demande --key (Launchpad refuse un envoi non signé)" >&2; exit 2; }
case "$PPA" in ''|ppa:*/*) ;; *) echo "ppa.sh : --upload ppa:<identifiant>/<nom du ppa>" >&2; exit 2 ;; esac
for t in dpkg-buildpackage dh git; do command -v "$t" >/dev/null || { echo "outil manquant : $t (apt install dpkg-dev debhelper git)" >&2; exit 1; }; done
[ -z "$PPA" ] || command -v dput >/dev/null || { echo "outil manquant : dput (apt install dput)" >&2; exit 1; }
[ -n "$ONLY" ] && REPOS="${ONLY//,/ }"
mkdir -p "$OUT"
WORK="$(mktemp -d "${TMPDIR:-/var/tmp}/osmo-ppa.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
if [ "$CLONE" = 1 ]; then
    GSM="$WORK/src"; mkdir -p "$GSM"
    for r in $REPOS; do [ -x "$HERE/$r/assemble.sh" ] && continue
        git clone -q "https://github.com/$OWNER/$r" "$GSM/$r" || { echo "ppa.sh : clone de $OWNER/$r impossible" >&2; exit 1; }; done
fi

faits=()
for r in $REPOS; do
    if [ -x "$HERE/$r/assemble.sh" ]; then
        # a package assembled here ($r/: debian/, SOURCES with pinned commits, patches, VERSION)
        # its debian/control: here, or (a folder that only pins a repository: operator-full) in the tree it assembles
        ctl="$HERE/$r/debian/control"; pre=""
        if [ ! -f "$ctl" ]; then
            pre="$WORK/$r/.assemble"; rm -rf "$pre"; mkdir -p "$WORK/$r"
            if [ "$FETCH" = 1 ]; then GSM_ROOT="$GSM" "$HERE/$r/assemble.sh" "$pre" --fetch; else GSM_ROOT="$GSM" "$HERE/$r/assemble.sh" "$pre"; fi
            ctl="$pre/debian/control"
        fi
        pkg="$(sed -n 's/^Source: //p' "$ctl")"; maint="$(sed -n 's/^Maintainer: //p' "$ctl")"
        sha="$(sed -n '1s/^[^ ]* [^ ]* \(.......\).*/\1/p' "$HERE/$r/SOURCES" 2>/dev/null || true)"; [ -n "$sha" ] || sha="$(git -C "$HERE" log -1 --format=%h -- "$r")"; [ -n "$sha" ] || sha=local
        jour="$(git -C "$HERE" log -1 --format=%cd --date=format:%Y%m%d%H%M -- "$r")"; [ -n "$jour" ] || jour="$(date +%Y%m%d%H%M)"
        ver="$(cat "$HERE/$r/VERSION")+git${jour}.${sha}~${SERIES}${REV}${SUFFIX}"
        d="$WORK/$r/$pkg-$ver"; mkdir -p "$WORK/$r"
        # GSM_ROOT: the tree of the bench repositories of this run (--clone: the fresh clones)
        if [ -n "$pre" ]; then mv "$pre" "$d"
        elif [ "$FETCH" = 1 ]; then GSM_ROOT="$GSM" "$HERE/$r/assemble.sh" "$d" --fetch; else GSM_ROOT="$GSM" "$HERE/$r/assemble.sh" "$d"; fi
        sujet="$r $sha (osmo-ppa/$r)"
    else
    src="$GSM/$r"
    [ -f "$src/debian/control" ] || { echo "ppa.sh : $src/debian/control absent" >&2; exit 1; }
    pkg="$(sed -n 's/^Source: //p' "$src/debian/control")"
    maint="$(sed -n 's/^Maintainer: //p' "$src/debian/control")"
    [ -z "$(git -C "$src" status --porcelain)" ] || echo "ppa.sh : ATTENTION $r a des changements non commités : ils partent dans le paquet"
    sha="$(git -C "$src" rev-parse --short HEAD)"
    jour="$(git -C "$src" log -1 --format=%cd --date=format:%Y%m%d%H%M)"
    ver="0.1+git${jour}.${sha}~${SERIES}${REV}${SUFFIX}"
    d="$WORK/$r/$pkg-$ver"
    mkdir -p "$d"
    tar -C "$src" --exclude=./.git --exclude=./dist -cf - . | tar -C "$d" -xf -
    # 70 CHARACTERS, not bytes: GNU cut -c counts bytes and cut a « in half (2026-12-11:
    # invalid UTF-8 in the .changes, dput refused it)
    sujet="$(git -C "$src" log -1 --format=%s | LC_ALL=C.UTF-8 python3 -I -c 'import sys; print(sys.stdin.read().strip()[:70])')"
    sujet="$r at $sha: $sujet"
    fi
    cat > "$d/debian/changelog" <<EOF
$pkg ($ver) $SERIES; urgency=medium

  * $sujet

 -- $maint  $(date -R)
EOF
    if [ "$BINARY" = 1 ]; then
        # the .deb of this machine: build dependencies checked (no -d), nothing signed
        ( cd "$d" && dpkg-buildpackage -b -us -uc > "$WORK/$r.log" 2>&1 ) \
            || { echo "ppa.sh : $r : la construction des paquets binaires a échoué (dépendances de construction : apt-get build-dep $d)" >&2; tail -15 "$WORK/$r.log" >&2; exit 1; }
        cp "$WORK/$r"/*.deb "$OUT"/
        for b in "$WORK/$r"/*.deb; do printf '  %-22s %s\n' "$(dpkg-deb -f "$b" Package)" "$(basename "$b")"; done
        continue
    fi
    if [ -n "$KEY" ]; then sig=(-k"$KEY"); else sig=(-us -uc); fi
    ( cd "$d" && dpkg-buildpackage -S -sa -d "${sig[@]}" > "$WORK/$r.log" 2>&1 ) \
        || { echo "ppa.sh : $r : la construction du paquet source a échoué" >&2; tail -15 "$WORK/$r.log" >&2; exit 1; }
    cp "$WORK/$r"/"${pkg}_${ver}"* "$OUT"/
    faits+=("$OUT/${pkg}_${ver}_source.changes")
    printf '  %-22s %s\n' "$pkg" "$ver"
done

[ "$BINARY" = 1 ] && { echo "paquets binaires dans $OUT (non signés, pour cette machine : apt install ./*.deb)"; exit 0; }

if [ -z "$PPA" ]; then
    echo "paquets source dans $OUT ($([ -n "$KEY" ] && echo "signés $KEY" || echo "NON signés : --key <id GPG>"))"
    echo "envoi : $0 --key <id GPG> --upload ppa:<identifiant>/<ppa>"
    exit 0
fi
for c in "${faits[@]}"; do dput "$PPA" "$c"; done
echo "envoyés à $PPA : Launchpad compile, suivi sur https://launchpad.net/~$(echo "${PPA#ppa:}" | sed "s|/|/+archive/ubuntu/|")";
