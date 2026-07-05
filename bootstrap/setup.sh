#!/usr/bin/env bash
# Debian host bootstrap — run once as root on a fresh install.
# Recommended checkout location: /opt/homelab (config/code; state lives in /srv).
set -euo pipefail

# docker engine + compose plugin
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh

# automatic OS security updates + rsync (direct sync from the workstation)
apt-get install -y unattended-upgrades rsync
dpkg-reconfigure -f noninteractive unattended-upgrades

# data roots (see .env.example)
mkdir -p /srv/appdata /srv/photos /srv/shares/scans /srv/shares/documents-mirror /srv/media

# TODO: mount USB HDD at /srv/media via fstab (by UUID, nofail)
# TODO: WireGuard config (or confirm it stays on the FritzBox)
# TODO: cp .env.example .env and fill in secrets
# TODO: create ${APPDATA}/rclone/rclone.conf with the Nextcloud WebDAV remote (rclone config)

echo "bootstrap done — next: fill .env, then 'docker compose up -d'"
