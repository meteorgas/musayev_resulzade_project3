#!/bin/bash
# Smoke-test the pipeline without OBS: spawn a synthetic RTMP publisher
# (testsrc + drawtext overlay showing wallclock) that pushes into the FFmpeg
# DASH listener. Lets us verify nginx + node-gpac-dash + the DASH muxer end-to-end
# before involving the GUI.
#
# Usage: smoke_synthetic_source.sh [seg_duration_sec]
#
# Run start_server_stack.sh first.
set -u

CONTAINER=cs418-p3
SEG_DURATION="${1:-2}"

echo "[*] killing any prior ffmpeg in container..."
docker exec "$CONTAINER" pkill -f "/root/bin/ffmpeg" >/dev/null 2>&1 || true
sleep 0.5

# Start the DASH-packaging listener in the background.
echo "[*] starting DASH listener FFmpeg (seg_duration=$SEG_DURATION)..."
docker exec -d "$CONTAINER" bash -c \
  "setsid /workspace/ffmpeg/run_ffmpeg.sh $SEG_DURATION </dev/null >/workspace/server/logs/ffmpeg-listener.log 2>&1"

# Wait for the listener to bind to 1935.
for _ in $(seq 1 30); do
  sleep 0.3
  if docker exec "$CONTAINER" bash -c 'ss -ltn 2>/dev/null | grep -q ":1935"'; then
    echo "[+] listener bound to 1935"
    break
  fi
done

echo "[*] starting synthetic RTMP publisher (testsrc + wallclock overlay)..."
chmod +x /workspace/scripts/publish_synthetic.sh 2>/dev/null || true
docker exec -d "$CONTAINER" bash -c \
  'setsid /workspace/scripts/publish_synthetic.sh </dev/null >/workspace/server/logs/ffmpeg-publisher.log 2>&1'

# Wait for the MPD to appear.
echo "[*] waiting for /workspace/server/stream/dash.mpd to appear..."
for _ in $(seq 1 60); do
  sleep 0.5
  if docker exec "$CONTAINER" test -f /workspace/server/stream/dash.mpd; then
    echo "[+] dash.mpd created"
    break
  fi
done

echo "[*] /workspace/server/stream/ contents:"
docker exec "$CONTAINER" ls -la /workspace/server/stream/ | head -20

echo "[*] fetching MPD via http://localhost:8080/stream/dash.mpd:"
curl -sS --max-time 5 http://localhost:8080/stream/dash.mpd | head -30 || echo "(no MPD)"

echo
echo "[*] open http://localhost:8080/ in your browser to see the test stream"
echo "[*] to stop everything: scripts/stop_all.sh"
