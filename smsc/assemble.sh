#!/bin/bash
# assemble.sh DEST [--fetch] - the source tree of gsup-smsc-proto: the message centre the bench
# talks to over GSUP (proto-smsc-daemon, proto-smsc-sendmt) and the SMS PDU tools its scripts
# call (sms-encode-text, sms-gen-tpdu, gen-sms-deliver-pdu). The sources are Mychaela Falconia's,
# kept in Mercurial at freecalypso.org (no archive served there): they are copied in src/ at the
# revisions of SOURCES, unmodified. Nothing is fetched: --fetch changes nothing.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${1:?assemble.sh DEST [--fetch]}"
mkdir -p "$DEST"
cp -r "$HERE/debian" "$HERE/src" "$HERE/SOURCES" "$DEST/"
