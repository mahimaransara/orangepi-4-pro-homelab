# Orange Pi 4 Pro Homelab

My self-hosted home server on an **Orange Pi 4 Pro (4 GB)**: NAS, private cloud, photo backup, media server, password manager, private search, network-wide ad blocking, monitoring with Telegram alerts, and a few hardware projects (OLED dashboard, RTC, NPU, NRF24 radio). The goal was to replace paid cloud subscriptions and Google services with things I run myself, privately, over a VPN.

This repo is the overview: architecture, setup notes, security choices, backups, and **every real problem I hit and how it was fixed**. The code projects have their own repos (links below).

## Hardware

| Part | Use |
|---|---|
| Orange Pi 4 Pro, Allwinner A733 (2x A76 + 6x A55), 4 GB LPDDR5, 3 TOPS NPU | the server |
| Orange Pi eMMC module (~58 GB usable) | OS (Debian 12 Bookworm, Orange Pi build, kernel 6.6) |
| 256 GB NVMe M.2 2280 PCIe 3.0 | all data: NAS share, Docker app data, backups |
| 32 GB microSD + USB 3.0 card reader | flashing and emergency boot / rescue system |
| 0.96" SSD1306 128x64 I2C OLED (yellow/blue) | live status screen |
| DS3231 RTC (AT24C32) | real-time clock that survives power cuts |
| NRF24L01+PA+LNA with SMA antenna | 2.4 GHz radio experiments |
| Metal case with fan | cooling |
| CH343G USB-TTL, 7" HDMI monitor, Cat6A cable | debugging / setup |

## Code projects

| Repo | What it is |
|---|---|
| [orangepi-soc-lab](https://github.com/mahimaransara/orangepi-soc-lab) | SOC lab: Cowrie honeypot + Suricata IDS, AI threat reports (Claude), Kali red-team playbook, detection scorecard |
| [orangepi-devops-platform](https://github.com/mahimaransara/orangepi-devops-platform) | Gitea + CI/CD + registry, k3s, Prometheus + Grafana dashboards |
| [orangepi-mcp-server](https://github.com/mahimaransara/orangepi-mcp-server) | MCP server so Claude can safely observe and operate the server |
| [orangepi-telegram-bot](https://github.com/mahimaransara/orangepi-telegram-bot) | Telegram control bot: status, services on/off, reboot, speed test, password-protected root shell |
| [orangepi-oled-dashboard](https://github.com/mahimaransara/orangepi-oled-dashboard) | Animated multi-page OLED dashboard + DS3231 clock |
| [orangepi-web-dashboard](https://github.com/mahimaransara/orangepi-web-dashboard) | Animated web start page with live stats (replaced Homer) |
| [orangepi-npu-photo-tagger](https://github.com/mahimaransara/orangepi-npu-photo-tagger) | YOLOv5 on the NPU tags NAS photos; `/find dog` in Telegram |
| [orangepi-nrf24-safe](https://github.com/mahimaransara/orangepi-nrf24-safe) | NRF24 driver with an "antenna must be fitted" transmit guard |

## Services

| Service | Replaces | How it runs | Reached via |
|---|---|---|---|
| OpenMediaVault 7 + Samba | NAS / network drive | native | LAN + tailnet |
| Nextcloud 35 (+ MariaDB, Redis, cron) | Google Drive, Calendar, Contacts | Docker, data on NVMe | Tailscale **Funnel** (public HTTPS) |
| Immich (+ machine learning) | Google Photos | Docker | tailnet |
| Jellyfin | Netflix-style media library | native | tailnet |
| Vaultwarden | Google Password Manager | Docker | Tailscale Funnel :8443 |
| SearXNG | Google Search | Docker | tailnet (`tailscale serve`) |
| AdGuard Home | ad blocking on every device | Docker, used as Tailscale DNS | tailnet |
| Uptime Kuma | monitoring, Telegram Down/Up alerts | Docker | tailnet |
| Scrutiny | NVMe health (SMART) | Docker | tailnet |
| CyberChef, NetAlertX, BentoPDF, ConvertX, Excalidraw, linkding | online decoders, Fing, iLovePDF, CloudConvert, Miro, Raindrop | Docker → [toolbox/](toolbox/) | tailnet (`tailscale serve`) |
| Joplin sync + iPhone Reminders | Notion / iCloud Notes | Nextcloud WebDAV / CalDAV | Funnel |
| opi-dash, OLED dashboard, Telegram bot, NPU tagger | my own code | systemd | see repos |

Removed along the way: **OpenClaw** AI assistant (worked, hardened and audited, but not useful enough for the RAM it took; replaced by Joplin for notes). Navidrome was never started.

## Architecture

```
                Internet
                   │
     ┌─────────────┴──────────────┐
     │ Tailscale Funnel (public)  │  only Nextcloud (443) and Vaultwarden (8443)
     └─────────────┬──────────────┘
                   │                         phone / laptop / Chromebook
  4G MiFi (CGNAT) ─┤ Wi-Fi                   ───── Tailscale (WireGuard) ─────┐
  phone hotspot ───┘ (fallback)                                              │
                   │                                                         │
        ┌──────────┴───────────────────── Orange Pi 4 Pro ──────────────────┴──┐
        │ ufw: allow only tailscale0, laptop cable, Docker nets; Wi-Fi in = deny │
        │                                                                        │
        │ every Docker app bound to 127.0.0.1 ── tailscale serve / funnel (HTTPS)│
        │ Nextcloud · Immich · Vaultwarden · SearXNG · Kuma · Scrutiny · AdGuard │
        │ native: OMV/Samba · Jellyfin · SSH (key only) · opi-dash · bots        │
        │                                                                        │
        │ eMMC = OS          NVMe = data/, apps/, nextcloud/, immich/, backup/   │
        │ I2C: OLED, DS3231   SPI3: NRF24   NPU: YOLOv5                          │
        └────────────────────────────────────────────────────────────────────────┘
```

Because the board sits behind the MiFi's carrier-grade NAT, **no port is open to the internet**. Only two services are public, through Tailscale Funnel, and visitors see Tailscale's IP, not mine.

## Security

- SSH: **key-only** (ed25519 keys per device), password and root login off.
- `ufw` firewall: incoming allowed only on `tailscale0`, the laptop cable and Docker networks. Wi-Fi/hotspot incoming blocked, including Docker-published ports via a `DOCKER-USER` rule (Docker normally bypasses ufw).
- Every container port is bound to `127.0.0.1`; HTTPS comes from Tailscale.
- 2FA (TOTP) on Nextcloud and Vaultwarden; Telegram Two-Step Verification.
- Secrets live in `.env` / `/etc/*.env` files with `chmod 600`, never in code or in this repo.
- Memory limits on heavy containers; CPU limits to control temperature.

## Backups

- **Nightly export** (03:00) on the board: eMMC system as `system.tar.zst`, boot area, partition table, Immich DB dump (`pg_dumpall`) and library; 03:40 Nextcloud DB + files and Vaultwarden SQLite (`.backup`).
- A **Windows PowerShell script** on the laptop (Task Scheduler) copies everything over an encrypted, hidden SMB share to a **BitLocker-encrypted USB HDD**, verifies sizes, then deletes the copies on the board to save NVMe space. My own data folders on the board are never deleted. Start/OK/FAILED go to a Telegram alerts bot.
- Details: [docs/backups.md](docs/backups.md).

## Problems I hit and how they were fixed

| # | Problem | Cause | Fix |
|---|---|---|---|
| 1 | HDMI output only worked on and off | board fault | ran headless: laptop LAN cable + Windows Internet Connection Sharing, then SSH |
| 2 | Only one Ethernet port at home, no switch | — | board on Wi-Fi (MiFi, phone hotspot as fallback), laptop cable for rescue |
| 3 | **Board stopped booting from eMMC** (red LED only) after weeks of use | eMMC partition started at 4 MB, but the A733 `boot_package` lives at ~16 MB, so filesystem writes overwrote the bootloader | full image backup to NVMe, repartitioned at 32 MB, restored, rewrote the bootloader, verified with `cmp` → [docs/emmc-boot-fix.md](docs/emmc-boot-fix.md) |
| 4 | Firewall was off after every reboot | kernel lacks the ip6tables `rt` module, so `ufw enable` failed on the IPv6 rules | `IPV6=no` in `/etc/default/ufw` → enabled on startup |
| 5 | Board's LAN IP clashed with the laptop's Ethernet IP | both used the same static address | use Tailscale for SSH |
| 6 | BitLocker backup HDD could not be unlocked on the board | kernel has no device-mapper; `dislocker` failed | moved the backup job to the Windows laptop, which pulls from the board over SMB |
| 7 | iPhone could not reach Nextcloud over the tailnet while on its own hotspot | traffic went through a DERP relay and the `.ts.net` path failed in the app | made Nextcloud public with Tailscale Funnel (2FA on) |
| 8 | Board could not resolve its own `.ts.net` name | default resolver | use `tailscale status --json` / IPs in scripts |
| 9 | **Board rebooted during an Immich photo upload** | system-wide out-of-memory (4 GB) | 2 GB swap file on the NVMe, memory limits on containers |
| 10 | CPU at **85-87 °C** under Immich (server ~350 % + ML ~260 % CPU) | no fan control; Immich used the big cores | `cpus: 2` / `1.5` and `cpuset 0-5` (little cores) for Immich → **65-66 °C** under the same load → [docs/cpu-heat.md](docs/cpu-heat.md) |
| 11 | NPU tagger OOM-killed on big design files | full-size decode | shrink to 1600 px first, skip > 60 MP |
| 12 | Board stayed on the phone hotspot after the MiFi came back | NetworkManager does not switch back by itself | connection priorities + a 2-minute systemd timer that prefers the MiFi |
| 13 | OpenClaw at 1 GB RAM limit was not enough | — | 1.5 GB; later removed completely to free RAM |
| 14 | Nextcloud Tasks app would not install | app store slow / not available for NC 35 | iPhone Reminders over CalDAV instead |
| 15 | Docker ports reachable past the firewall | Docker writes its own iptables rules | bind to `127.0.0.1` + `DOCKER-USER` rule |

## Docs

- [docs/emmc-boot-fix.md](docs/emmc-boot-fix.md): the eMMC bootloader bug, root cause and fix
- [docs/backups.md](docs/backups.md): eMMC snapshots (first version), nightly export, laptop → HDD
- [docs/nextcloud.md](docs/nextcloud.md): Nextcloud on Docker with the whole NAS as external storage
- [docs/selfhosted-services.md](docs/selfhosted-services.md): Vaultwarden, SearXNG, dashboard
- [toolbox/](toolbox/): security, design and study apps (Docker Compose)
- [docs/openclaw.md](docs/openclaw.md): hardened OpenClaw AI assistant (later removed)
- [docs/cpu-heat.md](docs/cpu-heat.md): thermal tuning
- [scripts/emmc-backup.sh](scripts/emmc-backup.sh): first backup script (rsync snapshots with hard links)

Hostnames, IPs, IDs and tokens in these notes are replaced with placeholders.
