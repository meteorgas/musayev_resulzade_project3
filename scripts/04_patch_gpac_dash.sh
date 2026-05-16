#!/bin/bash
# Patch node-gpac-dash to close the HTTP response when the segment file stops
# growing — without this, gpac-dash waits forever for an "eods" marker that
# FFmpeg's dashenc never writes. dash.js would block trying to read a segment
# whose connection never terminates.
#
# Approach: in watchFileListener, when the watchFile poll fires with curr.size ==
# prev.size and curr.mtimeMs == prev.mtimeMs, increment an idle counter. After
# IDLE_POLL_THRESHOLD consecutive idle polls (= ~50 ms at watchFileOptions interval
# of 10 ms), declare the segment complete and end the response.
set -eu

CONTAINER=cs418-p3
SCRIPT=/workspace/server/node-gpac-dash/gpac-dash.js

# Idempotency: don't apply twice.
if docker exec "$CONTAINER" grep -q 'IDLE_POLL_THRESHOLD' "$SCRIPT"; then
  echo "[*] patch already applied"
  exit 0
fi

docker exec "$CONTAINER" cp "$SCRIPT" "$SCRIPT.bak"

# Replace the watchFileListener with a version that tracks idle polls.
docker exec "$CONTAINER" python3 - <<'PY'
import re
path = "/workspace/server/node-gpac-dash/gpac-dash.js"
src = open(path).read()

old = '''function watchFileListener(curr, prev) {
\tvar boxReadingStatus;
\t
\tsendFragmentedFile(this.response, this.filename, this);
}'''

new = '''var IDLE_POLL_THRESHOLD = 5; // ~50ms at watchFileOptions interval=10ms

function watchFileListener(curr, prev) {
\tvar params = this;
\t// First poll the file (sends any new bytes that appeared).
\tsendFragmentedFile(params.response, params.filename, params);
\tif (params.endSent) return;
\t// Detect file going idle: same size & mtime as previous poll.
\tif (curr.size === prev.size && curr.mtimeMs === prev.mtimeMs && curr.size > 0) {
\t\tparams.idle_polls = (params.idle_polls || 0) + 1;
\t\tif (params.idle_polls >= IDLE_POLL_THRESHOLD) {
\t\t\treportMessage(logLevels.INFO, "Idle timeout reached for " + params.filename + ", ending response");
\t\t\ttry { params.response.end(); } catch (e) {}
\t\t\tparams.endSent = true;
\t\t\tif (params.listener) { try { fs.unwatchFile(params.filename); } catch(e) {} params.listener = null; }
\t\t}
\t} else {
\t\tparams.idle_polls = 0;
\t}
}'''

if old not in src:
    print("ERROR: expected watchFileListener block not found", flush=True)
    raise SystemExit(2)

src = src.replace(old, new)
open(path, "w").write(src)
print("[+] patch applied")
PY

# Verify
docker exec "$CONTAINER" grep -n IDLE_POLL_THRESHOLD "$SCRIPT" | head -3
