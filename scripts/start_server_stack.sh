#!/bin/bash
# Start nginx + node-gpac-dash inside cs418-p3 container, in the background.
# Idempotent: kills any prior copies first.
# Logs land in /workspace/server/logs/.
set -u

CONTAINER=cs418-p3

# Kill any running nginx/node from a prior run (ignore errors).
docker exec "$CONTAINER" pkill -f "nginx -p /workspace/server" >/dev/null 2>&1 || true
docker exec "$CONTAINER" pkill -f "gpac-dash.js"               >/dev/null 2>&1 || true

# Ensure dirs.
docker exec "$CONTAINER" mkdir -p /workspace/server/logs /workspace/server/stream

# Start each server with setsid so it survives the exec shell exiting.
docker exec -d "$CONTAINER" bash -c \
  'setsid /workspace/server/start_gpac_dash.sh </dev/null >/workspace/server/logs/gpac-dash.log 2>&1'
docker exec -d "$CONTAINER" bash -c \
  'setsid /workspace/server/start_nginx.sh    </dev/null >/workspace/server/logs/nginx.log    2>&1'

# Wait up to ~5 s for both to come up.
for _ in $(seq 1 25); do
  sleep 0.2
  GPAC=$(docker exec "$CONTAINER" pgrep -f gpac-dash.js 2>/dev/null | head -1)
  NGX=$(docker exec  "$CONTAINER" pgrep -f "nginx"      2>/dev/null | head -1)
  if [ -n "$GPAC" ] && [ -n "$NGX" ]; then
    echo "[+] node-gpac-dash pid=$GPAC, nginx pid=$NGX"
    # Quick HTTP check (non-fatal).
    code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 2 http://localhost:8080/ 2>/dev/null || echo "000")
    echo "[+] http://localhost:8080/ -> HTTP $code"
    exit 0
  fi
done

echo "[!] Server stack failed to come up — last logs:"
docker exec "$CONTAINER" bash -c 'for f in /workspace/server/logs/*.log; do echo "== $f =="; tail -20 "$f"; done'
exit 1
