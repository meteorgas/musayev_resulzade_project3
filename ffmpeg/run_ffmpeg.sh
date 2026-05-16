#!/bin/bash
# Wrap the patched FFmpeg invocation for the low-latency DASH packaging step.
#
# Pipeline:
#   OBS (RTMP push) -> rtmp://0.0.0.0:1935/live/test
#                  -> this FFmpeg listens and demuxes
#                  -> remuxes (copies, no re-encode) into DASH at /workspace/server/stream/
#                  -> node-gpac-dash sees the growing segment files via fs.watchFile
#                  -> serves them to dash.js with chunked transfer encoding
#
# Usage:
#   run_ffmpeg.sh <seg_duration_sec> [frag_duration_sec]
#
# If frag_duration is supplied, we add `-frag_type duration -frag_duration <sec>` so
# every fragment within a segment is flushed after that many seconds. This is what
# experiment 2 sweeps.
#
# If frag_duration is omitted, we use `-frag_type every_frame` (a fragment per frame
# = ~33ms at 30fps) which is the most aggressive low-latency setup; that's what
# experiment 1 uses while we vary the segment duration.

set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <seg_duration_sec> [frag_duration_sec]" >&2
  exit 1
fi

SEG_DURATION="$1"
FRAG_DURATION="${2:-}"

STREAM_DIR="/workspace/server/stream"
mkdir -p "$STREAM_DIR"
# Clear stale segments from prior runs.
find "$STREAM_DIR" -maxdepth 1 \( -name '*.m4s' -o -name '*.mpd' -o -name '*.tmp' -o -name 'init-*' -o -name 'chunk-*' \) -delete

# Build the fragment-related arguments conditionally.
FRAG_ARGS=()
if [[ -n "$FRAG_DURATION" ]]; then
  # Time-based fragmenting: flush every $FRAG_DURATION seconds.
  FRAG_ARGS+=( -frag_type duration -frag_duration "$FRAG_DURATION" )
else
  # Frame-based fragmenting: flush every frame (~33ms at 30fps). Maximum chunking.
  FRAG_ARGS+=( -frag_type every_frame )
fi

# Log to a file inside the workspace so we can inspect it from the Mac side too.
LOG="/workspace/server/logs/ffmpeg.log"
mkdir -p /workspace/server/logs

echo "[ffmpeg] seg_duration=${SEG_DURATION}  frag_duration=${FRAG_DURATION:-every_frame}"
echo "[ffmpeg] log: $LOG"

exec /root/bin/ffmpeg \
  -hide_banner \
  -listen 1 \
  -i rtmp://0.0.0.0:1935/live/test \
  -c copy \
  -map 0 \
  -f dash \
  -seg_duration "$SEG_DURATION" \
  "${FRAG_ARGS[@]}" \
  -window_size 5 \
  -extra_window_size 2 \
  -streaming 1 \
  -ldash 1 \
  -use_template 1 \
  -use_timeline 0 \
  -write_prft 1 \
  -target_latency 1 \
  -utc_timing_url "https://time.akamai.com/?iso" \
  -index_correction 1 \
  -fflags +nobuffer+flush_packets \
  -avioflags direct \
  "$STREAM_DIR/dash.mpd" \
  2>&1 | tee "$LOG"
