#!/usr/bin/env bash
# Download the free files of a pay-what-you-want itch.io page (free tier only).
# usage: fetch_itch.sh <page-url> <out-dir>
set -euo pipefail
P="$1"; OUT="$2"; mkdir -p "$OUT"
J=$(mktemp); trap 'rm -f "$J"' EXIT
T=$(curl -s -c "$J" -b "$J" -m 30 "$P" | grep -o -E 'csrf_token" value="[^"]+"' | head -1 | sed 's/.*value="//;s/"$//')
U=$(curl -s -c "$J" -b "$J" -m 30 -X POST --data-urlencode "csrf_token=$T" "$P/download_url" | python3 -c "import json,sys;print(json.load(sys.stdin)['url'])")
PAGE=$(curl -s -c "$J" -b "$J" -m 30 "$U")
for id in $(echo "$PAGE" | grep -o -E 'data-upload_id="[0-9]+"' | grep -o -E '[0-9]+' | sort -u); do
  F=$(curl -s -c "$J" -b "$J" -m 30 -X POST --data-urlencode "csrf_token=$T" "$P/file/$id?source=game_download" | python3 -c "import json,sys;print(json.load(sys.stdin)['url'])")
  curl -sL -m 600 -OJ --output-dir "$OUT" "$F"
done
ls -la "$OUT"
