#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of the package gr-gsm into DEST: bkerler's gr-gsm at
# the commit of SOURCES, with the bench's patch applied (grgsm-receiver-publish-bsic-fn.patch),
# and debian/ (Ubuntu's packaging of gr-gsm, adapted). Always fetched: the bench keeps no clone.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; D="${1:?assemble.sh DEST}"
read -r name url sha < "$HERE/SOURCES"
t="$(mktemp -d)"; git init -q "$t"; git -C "$t" fetch -q --depth 1 "$url" "$sha" || git -C "$t" fetch -q "$url"
mkdir -p "$D"; git -C "$t" archive "$sha" | tar -C "$D" -xf -; rm -rf "$t"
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
rm -rf "$D/debian"; cp -r "$HERE/debian" "$D/"
