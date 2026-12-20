# Self-hosted Google replacements (2026-12-14)

All in one compose project `/opt/selfhost` with a `.env` (`chmod 600`). Data on `NVMe/apps/<service>`. Each container bound to `127.0.0.1` with a memory limit; HTTPS by Tailscale.

| Service | Replaces | Local port | Access | RAM limit |
|---|---|---|---|---|
| Vaultwarden | Google Password Manager | 8086 | Funnel (public) :8443, 2FA | 128 MB |
| SearXNG | Google Search | 8087 | `tailscale serve` :8888, browser default search | 256 MB |
| opi-dash (own code) | Homer start page | 8088 | `tailscale serve` :7443 | — |
| Scrutiny | — (NVMe SMART health) | 8089 | `tailscale serve` :9443 | — |

Dropped: Navidrome (not needed), Radicale and Memos (Nextcloud already has Calendar, Contacts, Notes), FreshRSS (Nextcloud News instead).

## Bitwarden app notes
- The Bitwarden apps need an **HTTPS URL**, not an IP: Self-hosted → server URL = the Funnel address with `:8443`.
- 2FA codes stored in the Bitwarden password manager (an item's "Authenticator key") sync to the server; codes saved in the separate **Bitwarden Authenticator** app stay on the phone only. The code for Vaultwarden itself is kept outside the vault on purpose.

## Backup
`apps-export.sh` (03:40) exports Nextcloud DB + files and the Vaultwarden SQLite DB (`sqlite3 .backup`, safe while running). The laptop script copies them to the HDD.
