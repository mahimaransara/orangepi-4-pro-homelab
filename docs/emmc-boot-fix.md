# eMMC Boot Failure – Fix Record (2026-12-12)

## Symptom
After a restart, the board would not boot from eMMC: red LED only, green never came on. Booting from the microSD card worked.

## Root cause
The Allwinner A733 bootloader has two parts written outside the partition:
- `boot0_sdcard.fex` at 8 KB
- `boot_package.fex` at 16400 KB (~16 MB)

The eMMC partition started at sector 8192 (4 MB), so the ~16 MB `boot_package` area sat INSIDE the ext4 filesystem. As data was written (OMV, Docker, etc.) it overwrote the bootloader, and the next reboot failed.
The official SD image layout starts the partition at sector 65536 (32 MB), which leaves room.

## Fix (done from the SD system, eMMC unmounted)
1. Full raw backup of eMMC to NVMe: `dd if=/dev/mmcblk0 | gzip -1 > /mnt/nvme/backup/emmc-2026-12-12.img.gz` (62.5 GB → 5.7 GB)
2. New eMMC partition starting at sector 65536: `echo "65536,,L" | sfdisk /dev/mmcblk0`
3. Restored the filesystem from the backup, skipping the first 4 MB:
   `zcat IMG | dd of=/dev/mmcblk0p1 bs=4M iflag=fullblock,skip_bytes,count_bytes skip=4194304 count=61886955520`
4. `e2fsck -fy` (clean) + `resize2fs`; UUID unchanged (`<emmc-fs-uuid>`), so no config changes needed
5. Wrote bootloader with the OS's own script:
   `source /usr/lib/u-boot/platform_install.sh; write_uboot_platform /usr/lib/linux-u-boot-current-orangepi4pro_1.0.8_arm64 /dev/mmcblk0`
   and verified both parts with `cmp`.
6. Removed SD card → board boots from eMMC on its own. Kernel holds removed.

## Notes for the future
- Keep `/srv/dev-disk-by-uuid-cb678e8e-.../backup/emmc-2026-12-12.img.gz` on the NVMe as an emergency restore image.
- For any future eMMC install, use `sudo nand-sata-install` → "Boot from eMMC - system on eMMC" (manual §3.35), which uses a correct layout.
- Never run `write_uboot_platform` on a disk whose first partition starts before ~18 MB.
- SSH: use Tailscale (`ssh orangepi@<tailscale-ip>`). Wi-Fi/hotspot incoming is blocked by ufw by design. The board's LAN IP  clashes with the laptop's Ethernet IP, so cable SSH to the eMMC system doesn't work until one of them is changed.
- If the eMMC ever fails to boot again: insert the SD card (it has priority), SSH over LAN via laptop ICS, and repair from there.
