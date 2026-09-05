#!/usr/bin/env bash
# Debian host bootstrap — run once as root on a fresh install.
# Recommended checkout location: /opt/homelab (config/code; state lives in /srv).
set -euo pipefail

# base packages first — minimal Debian ships without curl/git
apt-get update
apt-get install -y curl ca-certificates git rsync unattended-upgrades

# docker engine + compose plugin
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh

# let the invoking user run docker without sudo (applies from next login)
[ -n "${SUDO_USER:-}" ] && usermod -aG docker "$SUDO_USER"

# automatic OS security updates
dpkg-reconfigure -f noninteractive unattended-upgrades

# data roots (see .env.example); media lives on the NVMe unless a USB HDD is mounted at /srv/media
mkdir -p /srv/appdata/rclone /srv/photos /srv/shares/scans /srv/shares/documents-mirror \
  /srv/media/video /srv/media/music /srv/media/downloads
# media + shares are written by containers running as the login user (PUID)
[ -n "${SUDO_USER:-}" ] && chown -R "$SUDO_USER": /srv/media /srv/shares

# optional: mount a USB HDD at /srv/media via fstab (by UUID, nofail) — see INSTALL.md step 4
# TODO: WireGuard config (or confirm it stays on the FritzBox)
# TODO: cp .env.example .env and fill in secrets
# rclone.conf (Nextcloud WebDAV remote) is created into /srv/appdata/rclone — see INSTALL.md step 6

echo "bootstrap done — next: fill .env, then 'docker compose up -d'"
