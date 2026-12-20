# OpenClaw AI assistant: hardened setup (2026-12-12 → removed 2026-12-20)

An AI assistant on Telegram, running on the board. Built with security first, then removed because it wasn't useful enough for the ~0.5-1.5 GB RAM it used.

## Setup
- Official arm64 image `ghcr.io/openclaw/openclaw` (not the old image from the vendor guide, which had known holes).
- All ports (18789, 18790, 3978) bound to **127.0.0.1**. Dashboard only through an SSH tunnel.
- `mem_limit` 1.5 GB (1 GB was too little), `cpus: 2`, `no-new-privileges`, Docker socket **not** mounted.
- Model: Claude Haiku through a prepaid API key (auto-reload off, spend capped), model allowlist = Haiku only, prompt caching short. Memory "dreaming" cron off. No skills from the public skill hub.
- Telegram: `dmPolicy=allowlist` with only my user ID, bot can't be added to groups, privacy mode on.
- Tools: messaging profile, file tools limited to one workspace folder, no shell/automation, `elevated` off, browser control off, gateway auth rate limit (10 tries / 60 s, 5 min lockout).
- `security audit --deep`: **0 critical, 0 warnings**.

## File access with an approval guard
- The NAS data folder was mounted into the workspace so the bot could summarise, edit and send files.
- A small **plugin** (`before_tool_call` hook) asked for **Allow / Deny on Telegram** before any write, edit, patch, file send, or read inside the private folder (5 min timeout = block). The plugin source lived outside the workspace so the bot couldn't change it.

## Lessons
- `models status --probe` only worked with the gateway stopped.
- Never use a consumer subscription login (OAuth) for third-party agents; use an API key with a spend limit.
- Removing it cleanly meant also removing it from the OLED dashboard, web dashboard, Telegram bot and Uptime Kuma, and **never** deleting the bind-mounted data folder.
