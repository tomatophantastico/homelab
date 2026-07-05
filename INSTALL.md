# Installation

From blank NUC to running homelab. See README.md for the design rationale.

## 1. Before you start — information to gather

| What | Where you get it | Where it goes |
|---|---|---|
| Zigbee adapter device path | `ls /dev/serial/by-id/` on the NUC | `stacks/home-automation/compose.yaml` (`devices:`) |
| Nextcloud WebDAV URL | `https://<instance>/remote.php/dav/files/<family-user>` | rclone remote (step 6) |
| Nextcloud family-account app password | Nextcloud → Settings → Security → new app password | rclone remote (step 6) |
| 3 Healthchecks.io check URLs | create checks: docs pull, photo push, backup | `.env` |
| B2 bucket name, key ID, application key | Backblaze B2 console (dedicated app key, scoped to the bucket) | `.env` |
| restic repository password | choose one — **store a copy in a password manager outside the homelab; losing it means losing the entire backup** | `.env` |
| Immich DB password | choose one | `.env` |
| Samba `family` password | choose one (also entered on the scanner) | `.env` |
| Timezone / UID | e.g. `Europe/Berlin`, `id -u` | `.env` |
| USB HDD UUID | `blkid` after plugging in | `/etc/fstab` (step 4) |
| Usenet provider + indexer credentials | your provider/indexer accounts | SABnzbd/Sonarr web UIs (section 4) |

## 2. Install steps

1. Install Debian stable (minimal + ssh server), log in.
2. Clone this repo — recommended location `/opt/homelab` (config/code, distinct from state in `/srv`):
   `sudo git clone <repo-url> /opt/homelab && sudo chown -R $USER: /opt/homelab && cd /opt/homelab`
3. Run the host bootstrap (docker, unattended-upgrades, `/srv` dirs):
   `sudo bootstrap/setup.sh`
4. Mount the USB HDD at `/srv/media` — add to `/etc/fstab` (UUID from `blkid`):
   `UUID=<uuid>  /srv/media  ext4  defaults,nofail  0 2`
   then `sudo mount -a` and create `mkdir -p /srv/media/{video,music,downloads}`
5. `cp .env.example .env` and fill in every value from the checklist above.
6. Create the rclone Nextcloud remote — the remote **must be named `nextcloud`** (the crontab references it):
   `docker run -it --rm -v /srv/appdata/rclone:/config/rclone rclone/rclone config`
   type `webdav`, vendor `nextcloud`, URL and app password from the checklist.
7. Uncomment the `devices:` lines in `stacks/home-automation/compose.yaml` with the real Zigbee adapter path.
8. Start everything: `docker compose up -d --build`
9. Initialize the restic repository (one-time):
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

**Normal flow (recommended):** commit and push on the workstation, then on the server:

```
cd /opt/homelab && git pull && docker compose up -d --build
```

Compose only recreates containers whose definition changed. This keeps GitHub the single source of truth — the disaster recovery story depends on it.

**Testing uncommitted changes:** sync directly with rsync (transfers only deltas; the excludes protect the server's checkout state and secrets):

```
rsync -av --exclude '.git' --exclude '.env' ./ homelab:/opt/homelab/
```

then `docker compose up -d --build` on the server. The server is now ahead of git — commit and push promptly, or the next `git pull` diverges.

Avoid `scp -r . homelab:/opt/homelab/`: it copies blindly (no excludes, no deltas), overwriting the server's `.env` and `.git`.

## 4. First-run service setup

In this order:

- **Immich** (`http://<host>:2283`): create the admin account. Then, **before importing anything**, Admin → System Settings → Storage Template → enable and set `{{y}}/{{MM}}/{{filename}}`. Create the shared family account and set its storage label; set up partner sharing to the parents' accounts. Bulk-import the archive with `immich-cli upload` against the family account. Verify Admin → System Settings → Backup Settings shows nightly database dumps enabled (default) — restic picks the dumps up from the library.
- **Home Assistant** (`http://<host>:8123`): onboarding, then add the MQTT integration (broker `<host>`, port `1883`). Enable automatic backups (Settings → System → Backups, daily) — **store the backup encryption password in the password manager**; restic picks the backup tars up from the config dir (the live recorder DB is excluded as not restore-safe).
- **Zigbee2MQTT** (`http://<host>:8081`): pair lights, sensors, remotes.
- **Music Assistant** (via HA or `http://<host>:8095`): add Sonos and ESP32 players, local music (`/media/music`), Spotify.
- **Jellyfin** (`http://<host>:8096`): create libraries from `/media`; enable QuickSync hardware transcoding. Create a user per family member; put adults-only content in a separate library restricted via per-user library access, with a PIN/password on the adult accounts.
- **SABnzbd** (`http://<host>:8085`): Usenet provider credentials; download dir `/media/downloads`.
- **Sonarr** (`http://<host>:8989`): indexer credentials, SABnzbd as download client, library `/media/video`.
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
