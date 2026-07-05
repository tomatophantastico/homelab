#!/bin/sh
set -eu

# Live databases are excluded — raw copies of running DBs are not restore-safe.
# Consistent copies come from the services themselves, both landing inside backed-up paths:
#   - Immich: built-in nightly DB dump (02:00, default-on) -> <library>/backups/
#   - Home Assistant: built-in automatic backup -> <config>/backups/
restic backup \
  --exclude '/data/appdata/immich/postgres' \
  --exclude 'home-assistant_v2.db*' \
  /data/photos \
  /data/scans \
  /data/documents-mirror \
  /data/appdata

restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 12 --prune

curl -fsS "$HEALTHCHECK_URL_BACKUP"
