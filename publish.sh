#!/bin/bash
# publish.sh FILE.deb... - sends .deb packages (e.g. from ./ppa.sh --binary --out DIR) to the apt repository of c54x.org
# (the Gitea registry, distribution noble, component main). GITEA_TOKEN: a token of your Gitea user with write:package.
# Users: sudo curl -fsSL https://c54x.org/git/api/packages/<owner>/debian/repository.key -o /etc/apt/keyrings/<owner>.asc
#        echo "deb [signed-by=/etc/apt/keyrings/<owner>.asc] https://c54x.org/git/api/packages/<owner>/debian noble main" | sudo tee /etc/apt/sources.list.d/<owner>.list
set -eu
: "${GITEA_TOKEN:?GITEA_TOKEN: a Gitea token with write:package}"; OWNER="${GITEA_OWNER:-c54x}"; DIST="${DIST:-noble}"
for f in "$@"; do
  c=$(curl -s -o /dev/null -w "%{http_code}" -H "Authorization: token $GITEA_TOKEN" --upload-file "$f" "https://c54x.org/git/api/packages/$OWNER/debian/pool/$DIST/main/upload")
  case $c in 201) echo "published $(basename "$f")";; 409) echo "already there: $(basename "$f")";; *) echo "FAILED ($c): $f" >&2;; esac
done
