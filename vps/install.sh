#!/bin/bash
# vps/install.sh - on the VPS, as root: installs c54x-build and its nightly timer (03:30), and the token it needs.
# The token (write:package, write:repository of the Gitea user c54x) goes to /etc/c54x-build/token, root only: never in git.
set -eu
install -m 755 "$(dirname "$0")/c54x-build" /usr/local/sbin/c54x-build
mkdir -p /etc/c54x-build
if [ ! -s /etc/c54x-build/token ]; then
  ( umask 077; sudo -u git /usr/local/bin/gitea --config /etc/gitea/app.ini --work-path /var/lib/gitea admin user generate-access-token \
      --username c54x --token-name c54x-build --scopes write:package,read:package,write:repository,read:repository --raw | tail -1 > /etc/c54x-build/token )
fi
cat > /etc/systemd/system/c54x-build.service <<UNIT
[Unit]
Description=Build the bench packages and publish them in the Gitea apt repository
After=gitea.service
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/c54x-build
Nice=10
TimeoutStartSec=6h
UNIT
cat > /etc/systemd/system/c54x-build.timer <<UNIT
[Unit]
Description=Nightly build of the bench packages
[Timer]
OnCalendar=*-*-* 03:30:00
Persistent=true
[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload; systemctl enable --now c54x-build.timer
echo "installed: sudo c54x-build [repo ...] to run it now; log in /opt/c54x-build/last.log"
