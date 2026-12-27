# Installation

From blank NUC to running homelab. See README.md for the design rationale.

## 1. Before you start — information to gather

| What | Where you get it | Where it goes |
|---|---|---|
| Zigbee adapter device path | `ls /dev/serial/by-id/` on the NUC | `.env` (`ZIGBEE_ADAPTER`) |
| Nextcloud WebDAV URL | `https://<instance>/remote.php/dav/files/<family-user>` | rclone remote (step 6) |
| Nextcloud family-account app password | Nextcloud → Settings → Security → new app password | rclone remote (step 6) |
| 3 Healthchecks.io check URLs | create checks: docs pull, photo push, backup | `.env` |
| B2 bucket name, key ID, application key | Backblaze B2 console (dedicated app key, scoped to the bucket) | `.env` |
| restic repository password | choose one — **store a copy in a password manager outside the homelab; losing it means losing the entire backup** | `.env` |
| Immich DB password | choose one | `.env` |
| Samba `family` password | choose one (also entered on the scanner) | `.env` |
| MQTT password (user `homelab`) | choose one (also entered in HA's MQTT integration) | `.env` |
| Timezone / UID / GID | e.g. `Europe/Berlin`, `id -u`, `id -g` | `.env` (`TZ`, `PUID`, `PGID`) |
| USB HDD UUID (optional, only if using one) | `blkid` after plugging in | `/etc/fstab` (step 4) |
| Usenet provider + indexer credentials | your provider/indexer accounts | SABnzbd/Sonarr/Radarr web UIs (section 4) |

## 2. Install steps

1. Install Debian stable (minimal + ssh server), log in.
   If you set a root password during install, Debian ships without `sudo`. One-time host prep (asks for the root password; sudo works from the next login on):
   `ssh -t <server> 'su - -c "apt-get install -y sudo rsync && usermod -aG sudo $USER && mkdir -p /opt/homelab && chown $USER: /opt/homelab"'`
2. Clone this repo — recommended location `/opt/homelab` (config/code, distinct from state in `/srv`; the directory was created and chowned in step 1):
   `git clone <repo-url> /opt/homelab && cd /opt/homelab`
3. Run the host bootstrap (docker, unattended-upgrades, `/srv` dirs):
   `sudo bootstrap/setup.sh`
4. Optional — USB HDD for media. By default media (video/music/downloads) lives on the NVMe under `/srv/media`. To spill it to a USB HDD instead, add to `/etc/fstab` (UUID from `blkid`):
   `UUID=<uuid>  /srv/media  ext4  defaults,nofail  0 2` — ideally **before** the stack first starts, or retrofit later (stop the stack, copy `/srv/media` aside, mount, copy back, re-run `sudo bootstrap/setup.sh` for ownership, start).
5. `cp .env.example .env` and fill in every value from the checklist above.
6. Create the rclone Nextcloud remote — the remote **must be named `nextcloud`** (the crontab references it):
   `docker run -it --rm -v /srv/appdata/rclone:/config/rclone rclone/rclone config`
   type `webdav`, vendor `nextcloud`, URL and app password from the checklist.
   (The official rclone image reads `/config/rclone`, the jobs container mounts the same host dir at `/root/.config/rclone` — same `rclone.conf`, different mount points.)
7. Start everything: `docker compose up -d --build`
8. Initialize the restic repository (one-time):
   `docker compose exec jobs restic init`

## 3. Updating the server

One-time SSH setup on the workstation:

```
ssh-keygen -t ed25519                 # if you have no key yet
ssh-copy-id <user>@<server>
```

and a host alias in `~/.ssh/config` (works over WireGuard from anywhere):

```
Host homelab
    HostName <server-ip-or-hostname>
    User <user>
```

The server never contacts GitHub. Deploys go workstation → rsync → server; GitHub only receives pushes from the workstation and serves as backup / disaster-recovery source. The server's git checkout is unused after install and may go stale — that's expected.

**Deploy flow:** commit on the workstation, then with [Task](https://taskfile.dev) installed:

```
task push-and-start
```

This pushes to GitHub (only when the tree is clean — a dirty tree deploys anyway with a warning to commit promptly), rsyncs the tree to the server, and runs `docker compose up -d --build` there. Compose only recreates containers whose definition changed. The rsync excludes protect the server's `.env` and stale `.git`.

`task bump-immich` updates the Immich version pinned in `stacks/photos/compose.yaml` — minors/patches are applied automatically, majors are refused with a pointer to the release notes for manual assessment. Then commit and `task push-and-start`.

Without Task, the equivalent by hand:

```
rsync -av --delete --exclude '.git' --exclude '.env' ./ homelab:/opt/homelab/
ssh homelab 'cd /opt/homelab && docker compose up -d --build'
```

Avoid `scp -r . homelab:/opt/homelab/`: it copies blindly (no excludes, no deltas), overwriting the server's `.env` and `.git`.

## 4. First-run service setup

In this order:

- **Dashboard** (`http://<host>/`): no setup — verify it loads and its links resolve.
- **Immich** (`http://<host>:2283`): create the admin account. Then, **before importing anything**, Admin → System Settings → Storage Template → enable and set `{{y}}/{{MM}}/{{filename}}`. Create the shared family account and set its storage label; set up partner sharing to the parents' accounts. Bulk-importing an existing archive is done with [immich-go](https://github.com/simulot/immich-go) against the family account's API key (the original Nextcloud archive was imported this way, see README → Photos). Verify Admin → System Settings → Backup Settings shows nightly database dumps enabled (default) — restic picks the dumps up from the library.
- **Home Assistant** (`http://<host>:8123`): onboarding, then add the MQTT integration (broker `<host>`, port `1883`). Enable automatic backups (Settings → System → Backups, daily) — **store the backup encryption password in the password manager**; restic picks the backup tars up from the config dir (the live recorder DB is excluded as not restore-safe).
- **Zigbee2MQTT** (`http://<host>:8081`): first check the logs (`docker compose logs zigbee2mqtt`) — a healthy start reports the coordinator firmware version and ends with `Zigbee2MQTT started!`; then pair lights, sensors, remotes. Note: Home Assistant will USB-discover the dongle (via sysfs) and suggest setting up ZHA — dismiss that; Zigbee2MQTT owns the coordinator and HA gets the devices through the MQTT integration.
- **Music Assistant** (via HA or `http://<host>:8095`): add Sonos and ESP32 players, local music (`/media/music`), Spotify.
- **Jellyfin** (`http://<host>:8096`): create libraries from `/media`; enable QuickSync hardware transcoding. Create a user per family member; put adults-only content in a separate library restricted via per-user library access, with a PIN/password on the adult accounts.
- **SABnzbd** (`http://<host>:8085`): Usenet provider credentials; download dir `/media/downloads`.
- **Sonarr** (`http://<host>:8989`): indexer credentials, SABnzbd as download client, library `/media/video`.
- **Radarr** (`http://<host>:7878`): indexer credentials, SABnzbd as download client, library `/media/video/movies`.
- **Scanner**: set scan-to-SMB target to `\\<host>\scans`, user `family`.
- **Healthchecks.io**: set schedule (daily) and grace period on the three checks so a missed run actually alerts.

## 5. Verify

- Run each job once by hand and confirm its Healthchecks ping arrives:
  `docker compose exec jobs sh -c 'rclone sync nextcloud:Documents /data/documents-mirror && curl -fsS "$HEALTHCHECK_URL_DOCS"'`
  (same pattern for the photo push and `/app/backup.sh`)
- Scan a page → it appears under `\\<host>\scans` within seconds.
- `docker compose exec jobs restic snapshots` lists a backup; restore one file as a test:
  `docker compose exec jobs restic restore latest --include /data/scans --target /tmp/restore-test`

## 6. Disaster recovery

1. Reinstall Debian, clone this repo to `/opt/homelab`.
2. Restore `.env` and `rclone.conf` (from password manager / a secure copy).
3. `sudo bootstrap/setup.sh`, re-add the fstab entry.
4. Restore the data **before** first stack start (so services don't initialize fresh state), via a one-off container with rw mounts matching the snapshot layout:
   ```
   docker compose build jobs
   docker run --rm --env-file .env \
     -v /srv/photos:/data/photos -v /srv/shares/scans:/data/scans \
     -v /srv/shares/documents-mirror:/data/documents-mirror -v /srv/appdata:/data/appdata \
     homelab-jobs restic restore latest --target /
   ```
   (the regular jobs container mounts these paths read-only on purpose)
5. `docker compose up -d --build`; verify services and Healthchecks pings.
