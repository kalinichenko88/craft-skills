#!/usr/bin/env bash
# Stops the service before its files go. The database in /var/lib/bookmarks stays.
set -e
if [ -d /run/systemd/system ]; then
  systemctl disable --now bookmarks.service || true
fi
