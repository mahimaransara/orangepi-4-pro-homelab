#!/bin/bash
# Writes the first NetAlertX config: login on, subnets of this board, no internet lookups.
# Change SCAN_SUBNETS below to your own network(s) and interface(s) first.
set -eu; cd "$(dirname "$0")"; umask 077
[ -f netalertx-login.txt ] || { P=$(openssl rand -base64 15 | tr '+/' 'xy'); printf 'NetAlertX password: %s\n' "$P" > netalertx-login.txt; }
H=$(sed 's/^NetAlertX password: //' netalertx-login.txt | tr -d '\n' | sha256sum | cut -d' ' -f1)
docker run --rm -i --user 20211:20211 -e H="$H" -v toolbox_netalertx_data:/data --entrypoint sh ghcr.io/netalertx/netalertx:latest -s <<'S'
set -eu; mkdir -p /data/config /data/db; F=/data/config/app.conf; [ -f $F ] && cp $F $F.bak-setup
sed -e "s#^SCAN_SUBNETS=.*#SCAN_SUBNETS=['192.168.1.0/24 --interface=wlan0']#" \
 -e "s#^TIMEZONE=.*#TIMEZONE='Asia/Colombo'#" -e "s#'INTRNT', ##" -e "s#'SMTP', 'SYNC', ##" -e "s#^INTRNT_RUN=.*#INTRNT_RUN='disabled'#" /app/back/app.conf > $F
printf "\nSETPWD_enable_password=True\nSETPWD_password='%s'\n" "$H" >> $F
grep -E "^(SCAN_SUB|TIMEZ|LOADED|SETPWD_en)" $F
S
