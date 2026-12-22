#!/bin/bash
# Lets NetAlertX send "new device on the network" alerts through the existing Telegram bot.
# Run: sudo bash netalertx-telegram.sh      Undo: add --undo
set -u
[ "$(id -u)" = 0 ] || { echo "Run with sudo"; exit 1; }
ENVF=/etc/opi-bot.env; N=netalertx; CONF=/data/config/app.conf
strip() { docker exec -i $N sh -c "cat $CONF" | grep -vE '^TELEGRAM_(RUN|HOST|URL)='; }
write() { docker exec -i $N sh -c "umask 077; cat > /tmp/app.new && [ -s /tmp/app.new ] && cat /tmp/app.new > $CONF && chmod 600 $CONF; rm -f /tmp/app.new"; }
setting() { docker exec $N python3 -c "import sqlite3;print(sqlite3.connect('/data/db/app.db').execute(\"select setValue from Settings where setKey='TELEGRAM_RUN'\").fetchone()[0])"; }
if [ "${1:-}" = "--undo" ]; then NEW=$(strip) && [ -n "$NEW" ] && printf '%s\n' "$NEW" | write; echo "Telegram alerts removed."; exit 0; fi
val() { grep -E "^$1=" $ENVF | tail -1 | cut -d= -f2- | sed "s/^[\"']//; s/[\"']$//"; }
T=$(val BOT_TOKEN); C=$(val CHAT_ID)
[[ "$T" =~ ^[0-9]+:[A-Za-z0-9_-]+$ && "$C" =~ ^-?[0-9]+$ ]] || { echo "Could not read the bot settings from $ENVF. Nothing changed."; exit 1; }
NEW=$(strip); [ -n "$NEW" ] || { echo "Could not read the NetAlertX config. Nothing changed."; exit 1; }
printf "%s\nTELEGRAM_RUN='on_notification'\nTELEGRAM_HOST='%s'\nTELEGRAM_URL='%s'\n" "$NEW" "$C" "$T" | write
echo "Saved. Waiting for NetAlertX to load it..."
for i in $(seq 20); do sleep 3; [ "$(setting)" = on_notification ] && break; done
[ "$(setting)" = on_notification ] || { echo "NetAlertX did not load the setting yet. Tell Claude."; exit 1; }
sleep 3
docker exec -i $N python3 - <<'P' && echo "OK: test message sent. Check Telegram."
import sys
sys.path.insert(0, "/app/server/plugins/_publisher_telegram")
import json
from tg import send
try:
    out = send("NetAlertX is connected. You will get a message here when a new device joins the network.")
    r = json.loads(out[out.find("{\"ok\""):])  # curl prints its progress before the JSON
    sys.exit(0 if r.get("ok") else 1)
except Exception as e:
    print("Test message failed:", type(e).__name__); sys.exit(1)
P
