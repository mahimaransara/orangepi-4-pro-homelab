# Nextcloud on the Orange Pi (2026-12-14)

**Goal:** a Google Drive replacement with a phone app, share links and access from any connection.

## Setup
- Nextcloud 35 in Docker at `/opt/nextcloud`: `docker-compose.yml` + `docker-compose.override.yml` + `.env` (`chmod 600`, random DB passwords)
  - `nextcloud` (Apache, `127.0.0.1:8085`, 768 MB limit), `nextcloud-db` (MariaDB 11.4, 64 MB buffer pool, 256 MB), `nextcloud-redis` (64 MB), `nextcloud-cron` (256 MB)
  - app + data on the NVMe. RAM after install: app ~420 MB, DB ~137 MB, Redis/cron ~6 MB each.
- Admin account with **TOTP 2FA**.
- `occ`: background jobs = cron, phone region LK, maintenance window at night, missing DB indices, repair.
- Apps: two-factor TOTP, Calendar, Contacts, Notes, External storage.

## The whole NAS inside Nextcloud
- External storage mount `/NAS` → the SMB `data` share, so anything copied from the laptop over SMB shows up in Nextcloud.
- Changes detected on access + nightly `occ files:scan --all` at 04:00.
- ACLs give `www-data` rwX on the share (with default ACLs for new files), **except the private folder**, where `www-data` has no access at all. The scan logs 2 expected "Permission denied" lines for it.
- Share links expire after 7 days by default, public upload off.

## Public access
- `tailscale funnel` → `127.0.0.1:8085` on HTTPS 443. Only Nextcloud and Vaultwarden are public.
- Undo: `tailscale funnel --https=443 off`, then `tailscale serve --bg 8085` for tailnet-only.

## Lessons
- While the board was on the iPhone's own hotspot, iPhone → board Tailscale traffic only went through a DERP relay and the `.ts.net` tailnet path failed in the app. Funnel solved it.
- The board cannot resolve its own `.ts.net` name with its default resolver; scripts use Tailscale IPs or `tailscale status --json`.
- Google Drive's `.tmp.driveupload` temp chunks (~45 GB) inside a synced folder also showed up in Nextcloud until deleted.

## Later
- Joplin (notes + journal) syncs to a Nextcloud WebDAV folder; iPhone Reminders sync over CalDAV. Each uses its own app password.
- Monthly update: `docker compose pull && docker compose up -d`.
