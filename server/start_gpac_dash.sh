#!/bin/bash
# Start node-gpac-dash bound to 127.0.0.1:8000 with chunked-media-segments enabled
# and "eods" end-of-segment marker (what the patched FFmpeg writes).
# Serves files from /workspace/server/stream/ (cwd of the node process).
set -euo pipefail
mkdir -p /workspace/server/stream
cd /workspace/server/stream
exec node /workspace/server/node-gpac-dash/gpac-dash.js \
  -ip 127.0.0.1 \
  -port 8000 \
  -chunk-media-segments \
  -segment-marker eods \
  -cors
