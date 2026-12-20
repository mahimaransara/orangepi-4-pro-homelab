#!/bin/bash
# First backup method (2026-12-13): daily rsync snapshots of the eMMC system to the NVMe,
# unchanged files hard-linked to the previous snapshot, 7 kept, plus the boot area.
# Later replaced by a nightly tar.zst export that a laptop script copies to an external HDD.
set -euo pipefail
NVME=$(ls -d /srv/dev-disk-by-uuid-* | head -n1)
DEST="$NVME/backup/emmc"
KEEP=7
TODAY=$(date +%F)
mkdir -p "$DEST"

# 1) Boot area: partition table + bootloader (first 32 MB, before the partition)
dd if=/dev/mmcblk0 of="$DEST/boot-area-32M.img" bs=1M count=32 status=none
sfdisk -d /dev/mmcblk0 > "$DEST/partition-table.txt"
dpkg --get-selections > "$DEST/packages.txt"

# 2) Root filesystem snapshot (only Docker volumes from /var/lib/docker)
LINK=""
[ -d "$DEST/latest" ] && LINK="--link-dest=$DEST/latest"
rsync -aHAX --numeric-ids --delete --one-file-system $LINK \
  --include=/var/lib/docker/ --include='/var/lib/docker/volumes/***' --exclude='/var/lib/docker/*' \
  --exclude=/tmp/ --exclude=/lost+found --exclude='/var/cache/apt/archives/*.deb' \
  --exclude='/var/log/journal/*' \
  / "$DEST/$TODAY/"

ln -sfn "$DEST/$TODAY" "$DEST/latest"

# 3) Keep only the newest $KEEP snapshots
ls -1d "$DEST"/20??-??-?? | head -n -$KEEP | xargs -r rm -rf

echo "$(date) backup OK"
# cron: 30 3 * * * root /usr/local/bin/emmc-backup.sh >> /var/log/emmc-backup.log 2>&1
