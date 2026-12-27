#!/usr/bin/env bash
# Debian host bootstrap — run once as root on a fresh install.
# Recommended checkout location: /opt/homelab (config/code; state lives in /srv).
set -euo pipefail

# base packages first — minimal Debian ships without curl/git
apt-get update
apt-get install -y curl ca-certificates git rsync unattended-upgrades

# docker engine + compose plugin
command -v docker >/dev/null || curl -fsSL https://get.docker.com | sh

# The primary NIC is `allow-hotplug`, so it is configured by an async ifup@<if>.service that
# network-online.target does NOT wait for. After the 2026-09-20 power cut docker started ~6s
# before the NIC had carrier and baked an empty /etc/resolv.conf into all 11 containers
# ("DNS resolver has no external nameservers") — Home Assistant had no DNS for 50 minutes.
# Gate docker on a real nameserver existing. The leading "-" plus timeout mean this can never
# block boot: worst case it gives up after 60s and docker starts anyway.
install -d /etc/systemd/system/docker.service.d
cat > /etc/systemd/system/docker.service.d/wait-for-dns.conf <<'EOF'
[Service]
ExecStartPre=-/usr/bin/timeout 60 /bin/sh -c 'until grep -qs ^nameserver /etc/resolv.conf; do sleep 1; done'
EOF

# Belt and braces: pin container DNS to the LAN router with a public fallback, so containers
# keep resolving even if the host file is late or the router's resolver is briefly down.
# Validated before it is left in place — an invalid daemon.json stops dockerd from starting.
gw=$(ip route show default | awk '{print $3; exit}')
install -d /etc/docker
cat > /etc/docker/daemon.json <<EOF
{
  "dns": ["${gw:-192.168.178.1}", "9.9.9.9"]
}
EOF
dockerd --validate --config-file /etc/docker/daemon.json
systemctl daemon-reload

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
