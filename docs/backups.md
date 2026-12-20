# Backups

## Version 1: eMMC snapshots on the NVMe (2026-12-13)
`scripts/emmc-backup.sh`: daily at 03:30, rsync snapshots with `--link-dest` (unchanged files are hard links), 7 kept, plus the first 32 MB (partition table + bootloader) and the package list. First snapshot 12 GB.

Restore: boot the microSD rescue system, `dd` the boot area back to `/dev/mmcblk0`, `partprobe`, `mkfs.ext4` with the **same UUID**, rsync `latest/` back, recreate `/tmp`.

Problem: backups on the same board as the data are not real backups, and they used NVMe space. Replaced on 2026-12-14.

## Version 2: nightly export + laptop copies to an encrypted HDD (2026-12-14)

Why the laptop: the backup HDD is a 512 GB 2.5" drive that I also use with Windows, **BitLocker-encrypted** and NTFS, so it can't be reformatted. The board's kernel (6.6, sun60iw2) has **no device-mapper**, so `cryptsetup` can't work, and `dislocker` failed with "Unable to compute regions". So the board exports and the laptop copies.

**Board** (`opi-export.sh`, 03:00, root only):
- `system.tar.zst` (eMMC OS + configs + Docker volumes, ~4.8 GB), `boot-area-32M.img`, `partition-table.txt`
- `immich-db.sql.zst` (`pg_dumpall`), `immich-app.tar.zst` (library + settings, without raw Postgres files)
- `apps-export.sh` (03:40): Nextcloud DB dump + files, Vaultwarden SQLite via `.backup`, other app data
- `LAST-EXPORT.txt` marker (shown on the dashboards as "last backup age")
- Export folder shared over SMB: not public, hidden, **transport encryption on**, one user only

**Laptop** (Windows 11, PowerShell, Task Scheduler "at logon + every 10 min"):
- runs only if the HDD is unlocked, the board is reachable and the last backup is older than 20 h
- finds the HDD by a marker file, not a drive letter
- `robocopy /E` the NAS data share to the HDD (never deletes on the HDD)
- copies the export to `system\<date>` (keeps the newest 3), **verifies sizes**, then deletes the export on the board
- Start / OK / FAILED → Telegram alerts bot

First run: 14.3 GB data (1162 files, 0 failed) + 4.8 GB system in 5.5 minutes. NVMe free space went from 152 GB to 170 GB after moving the old images and snapshots to the HDD.
