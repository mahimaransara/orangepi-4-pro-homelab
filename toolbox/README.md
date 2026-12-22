# Toolbox: security, design and study apps

Six small self-hosted apps that replace online or paid tools. One Docker Compose file, memory limits on every container.

| App | Replaces | What I use it for | Local port | HTTPS port |
|---|---|---|---|---|
| [CyberChef](https://github.com/gchq/CyberChef) | online decoder / hash sites | decode, encrypt, hash, forensics | 8090 | 7444 |
| [NetAlertX](https://github.com/netalertx/NetAlertX) | Fing | list of every device on my network, new-device records | 20211 | 7449 |
| [BentoPDF](https://github.com/alam00000/bentopdf) | iLovePDF | merge, split, compress, edit PDFs | 8091 | 7445 |
| [ConvertX](https://github.com/C4illin/ConvertX) | CloudConvert | convert images, video, documents | 8092 | 7446 |
| [Excalidraw](https://github.com/excalidraw/excalidraw) | Miro | diagrams and mind maps | 8093 | 7447 |
| [linkding](https://github.com/sissbruecker/linkding) | Raindrop | bookmarks for study | 8094 | 7448 |

## Install

```bash
cp .env.example .env && chmod 600 .env    # fill in the values
bash setup-netalertx.sh                   # login on, own subnets, random password in netalertx-login.txt
docker compose up -d
sudo tailscale serve --bg --https=7444 http://127.0.0.1:8090    # same for the other ports in the table
```

ConvertX lets the first visitor create the only account, so create it straight after the first start.

## New-device alerts in Telegram

`sudo bash netalertx-telegram.sh` connects NetAlertX to the bot whose token and chat ID are in `/etc/opi-bot.env`, then sends a test message (`--undo` removes it). Known devices are named by hand, and only new devices trigger a message.

## Security choices

- Web pages are published on `127.0.0.1` only. HTTPS comes from `tailscale serve`, so only my own devices reach them (no Funnel).
- Login on NetAlertX (its default password is replaced before the first start), ConvertX and linkding. CyberChef, BentoPDF and Excalidraw have no accounts.
- NetAlertX needs host networking and `NET_RAW` for ARP scans. It runs as a non-root user with a read-only filesystem and only the capabilities it needs. Its API port (20212) listens on all interfaces, needs a token, and relies on the host firewall to block Wi-Fi.
- NetAlertX scans with ARP only, so it does not touch the honeypot ports of the [SOC lab](https://github.com/mahimaransara/orangepi-soc-lab).

## Good to know

- Excalidraw keeps drawings in the browser. Save important ones as `.excalidraw` files.
- BentoPDF works on the file inside the browser. Office conversions need HTTPS.
- ConvertX deletes converted files after 24 hours and runs one conversion at a time to protect the 4 GB of RAM.
