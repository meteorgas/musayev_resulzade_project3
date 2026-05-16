#!/bin/bash
# Stop nginx, node-gpac-dash, and any ffmpeg inside the container.
set -u
CONTAINER=cs418-p3
docker exec "$CONTAINER" pkill -f "/root/bin/ffmpeg" >/dev/null 2>&1 || true
docker exec "$CONTAINER" pkill -f "gpac-dash.js"      >/dev/null 2>&1 || true
docker exec "$CONTAINER" pkill -f "nginx"             >/dev/null 2>&1 || true
sleep 0.3
echo "[+] all stopped"
docker exec "$CONTAINER" pgrep -af "ffmpeg|nginx|gpac-dash" || echo "(no leftovers)"
