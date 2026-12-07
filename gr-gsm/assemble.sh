#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of the package gr-gsm into DEST: bkerler's gr-gsm at
# the commit of SOURCES, with the bench's patch applied (grgsm-receiver-publish-bsic-fn.patch),
# grgsm_decode's UDP server made optional, grgsm_livemon's --args passed to the osmosdr source,
# and debian/ (Ubuntu's packaging of gr-gsm, adapted). Always fetched: the bench keeps no clone.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; D="${1:?assemble.sh DEST}"
prendre() {   # url sha dest
    local t; t="$(mktemp -d)"; git init -q "$t"; git -C "$t" fetch -q --depth 1 "$1" "$2" || git -C "$t" fetch -q "$1"
    mkdir -p "$3"; git -C "$t" archive "$2" | tar -C "$3" -xf -; rm -rf "$t"
}
# gr-gsm, then deps/libosmocore: built static and linked in (debian/rules). Ubuntu's libosmocore
# (1.7) and Osmocom's (the network of the bench) share the soname libosmocoding.so.0: linked
# against the shared ones, gr-gsm loaded BOTH generations in one process and died at import
# (« Assert failed osmo_fsm_register(&iuup_fsm) == 0 »).
while read -r name url sha; do
    case "$name" in
        gr-gsm)      prendre "$url" "$sha" "$D" ;;
        libosmocore) prendre "$url" "$sha" "$D/deps/libosmocore"; echo 1.12.1 > "$D/deps/libosmocore/.tarball-version" ;;
    esac
done < "$HERE/SOURCES"
( cd "$D" && patch -s -p1 < "$HERE/grgsm-receiver-publish-bsic-fn.patch" )
# grgsm_decode opens a UDP server on 4729 only to swallow its own GSMTAP; on the bench that port
# is already listened to (the GSMTAP sink) and grgsm_decode died there: the server becomes optional.
python3 - "$D/apps/grgsm_decode" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = '        self.socket_pdu_server = network.socket_pdu("UDP_SERVER", "127.0.0.1", "4729", 10000)'
assert s.count(old) == 1, "grgsm_decode: the UDP server line moved"
new = ('        try:\n    ' + old + '\n'
       '        except Exception:\n'
       '            self.socket_pdu_server = None   # udp 4729 already listened to: nothing to swallow\n        pass')
open(p, "w").write(s.replace(old, new))
PY
# grgsm_livemon.grc names a module (grgsm) its flowgraph never imports: grcc cannot evaluate the
# expression and writes it as a quoted string, so --args never reaches the osmosdr source.
python3 - "$D/apps/grgsm_livemon.grc" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = '    args: str(grgsm.device.get_default_args(args))'
assert s.count(old) == 1, "grgsm_livemon.grc: the args line moved"
open(p, "w").write(s.replace(old, '    args: args'))
PY
rm -rf "$D/debian"; cp -r "$HERE/debian" "$D/"
