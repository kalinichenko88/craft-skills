#!/usr/bin/env bash
# Makes the user of the service, and starts the service when systemd runs.
set -e
if ! getent passwd bookmarks >/dev/null; then
  useradd --system --no-create-home --home-dir /var/lib/bookmarks --shell /usr/sbin/nologin bookmarks
fi
if [ -d /run/systemd/system ]; then
  systemctl daemon-reload
  systemctl enable --now bookmarks.service
fi
