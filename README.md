## Scope

- home lab serving family needs
- declarative setup: most of the config should live in this repo
- maintainer is familiar with Linux & Docker, but no expert
- expect AI-supported configuration and maintenance

## Platform

Decision: Debian stable + Docker Compose, all service definitions in this repo.

- chosen for skill match, declarativeness (everything in git), and best AI-assistance coverage; Proxmox/NixOS/appliance distros rejected as too much platform for one non-expert node
- host-level setup (packages, mounts, WireGuard) is scripted in this repo so the box is reproducible
- OS updates via unattended-upgrades
- Home Assistant runs as a container; Zigbee2MQTT and MQTT broker as separate containers
- scheduled jobs (rclone syncs, restic backup) run in a small supercronic-based jobs container in the compose stack — the crontab lives in this repo, the rclone config (credentials) in appdata; supercronic skips a run if the previous one is still going (no overlap)
- disaster recovery: reinstall Debian, run bootstrap script, `docker compose up`, restore volumes from backup

## Repository Layout

Installation walkthrough: see [INSTALL.md](INSTALL.md).

```
compose.yaml            # root project: include of all stacks
.env                    # secrets & host paths (gitignored, documented in .env.example)
bootstrap/setup.sh      # host bootstrap: docker, unattended-upgrades, data dirs
stacks/
  home-automation/      # Home Assistant, Mosquitto, Zigbee2MQTT, Music Assistant
  photos/               # Immich
  media/                # Jellyfin, Sonarr, SABnzbd
  documents/            # Samba (scans share, documents mirror)
  jobs/                 # supercronic container: rclone syncs, restic backup
```

Rationale:

- single Compose project split per domain via `include:` — one `docker compose up -d` (keeps disaster recovery a one-liner), service-name DNS between stack services, but small navigable per-domain files instead of one monolith or N independent projects with external-network plumbing; exception: Home Assistant and Music Assistant use host networking for device discovery (mDNS) and reach the broker via its published port
- on the server the checkout lives at `/opt/homelab` (recommendation): config/code under `/opt`, restored via `git clone`; state under `/srv`, restored via restic; secrets in `.env`, restored from the password manager
- the repo holds configuration only; runtime state is bind-mounted under `/srv`: `appdata/` (service state, backed up), `photos/` (Immich library, backed up), `shares/` (scans + documents mirror, backed up), `media/` (USB HDD, expendable)
- secrets live only in the gitignored `.env`; `.env.example` documents every variable
- per-domain files over per-service folders: services in a domain share volumes and context, and 5 files navigate better than 12 folders

## Hardware

Intel N150 NUC-like PC with 16 GB of RAM & 2 TB of NVMe storage in local LAN/WLAN network. Zigbee adapter is present.
Existing Nextcloud hosted on Hetzner.

Brother printer/scanner combo, which can scan to SMB

Sonos speakers in the common room and in two child rooms

additional ESP32-based audio streamer in the master bedroom

## Network

- fritzbox, providing internet access on a 500/50 mbit cable modem
- wireguard allows remote access

## Current Setup

Currently, I have a Raspberry Pi running Home Assistant with a rather neglected configuration, so it makes sense to start from scratch.

Additionally, approx. 500 GB of photos and videos on a Hetzner Nextcloud.

## Backup and Configuration

- in case of disaster, the homelab should be restorable
- documents and photos/videos have to be backed up
- music and videos do not need backup

Proposal

- config resides in GitHub
- sync to the Hetzner Nextcloud instance
- encrypted backup to Backblaze B2 (existing account)
- failure notification: dead-man's switch via Healthchecks.io — every scheduled job pings its own check on success, a missed ping alerts by mail/push (catches dead host and never-ran jobs; external, zero maintenance)

## Local Storage Definitions

- large, expendable content storage (videos, music, downloads) can be spilled to larger external USB HDD

## Services

### Document Scan and Access

- scanner writes to a local Samba `scans/` share; fresh scans are accessed there directly (LAN/WireGuard) — no sync delay
- Nextcloud is the canonical store for filed documents: family files scans into Nextcloud (everywhere access, credentials, sharing already solved there) and cleans the scan share
- nightly one-way `rclone sync` pulls a mirror of the Nextcloud documents tree to the box; the mirror feeds the restic → B2 backup and is exposed read-only via Samba for LAN use
- the scan share itself is included in the restic backup (unfiled scans count as documents)
- consequence: the Hetzner Nextcloud stays permanently (canonical documents + photo folder view)

### Home Automation

mainly Zigbee-based Philips Hue and IKEA lights
some Zigbee temperature and water sensors
shutter control via Shelly 2PM

### Photos

- Immich hosts the photo/video library (migrated from the Hetzner Nextcloud)
- library lives on the NVMe and is included in the backup
- storage template `{{y}}/{{MM}}/{{filename}}` (enable before bulk import) keeps the existing `{year}/{month}` folder layout on disk
- a shared "family" account owns the migrated archive; parents access it via partner sharing, their phone uploads go to their personal accounts

#### Photo sync to Nextcloud

- purpose: everywhere-access folder view of the archive in Nextcloud, not backup (backup is restic → B2)
- scheduled one-way `rclone sync` of the family account's library tree to Nextcloud via WebDAV, followed by the Healthchecks.io ping
- strictly one-way: Immich owns the library tree, the Nextcloud folder is read-only — edits/moves there do not flow back and are overwritten

### Audio Serving

we have a Spotify family account
additionally ~100 GB of audio collection

- Music Assistant serves the local collection and Spotify to the Sonos speakers and the ESP32 streamer, integrated with Home Assistant

### Media Downloading/Serving

- Jellyfin serves the video library (serving only, no downloading)
- Sonarr manages series and hands downloads to SABnzbd (Usenet; requires a paid Usenet provider and an indexer account)
- video library lives on the external USB HDD, explicitly not backed up
- Samba shares: scans (rw, also the scanner's SMB target) and documents mirror (ro) — video is served by Jellyfin only

### User management

- documents and photo services need to be protected by credentials
- videos shall either be accessible for all, or adults only, protected either via pin or password
- audio accessible for all
- home automation is accessible for all
