#!/bin/bash
# Fetch FFmpeg snapshot and apply the dashenc.c .tmp-path patch from the project appendix.
# Runs inside cs418-p3 container.
set -euo pipefail

SRC_DIR="${HOME}/ffmpeg_sources"
mkdir -p "$SRC_DIR"
cd "$SRC_DIR"

if [[ ! -d ffmpeg ]]; then
  echo "[*] Downloading ffmpeg snapshot..."
  wget -q -O ffmpeg-snapshot.tar.bz2 https://ffmpeg.org/releases/ffmpeg-snapshot.tar.bz2
  echo "[*] Extracting..."
  tar xjf ffmpeg-snapshot.tar.bz2
else
  echo "[*] ffmpeg source already present at $SRC_DIR/ffmpeg"
fi

DASHENC="$SRC_DIR/ffmpeg/libavformat/dashenc.c"
[[ -f "$DASHENC" ]] || { echo "ERROR: $DASHENC not found"; exit 1; }

# The patch: in the snprintf that builds os->temp_path from os->full_path, replace
# the `"%s.tmp" : "%s"` ternary with `"%s" : "%s"` so segments are written directly
# (no .tmp suffix) — required for node-gpac-dash to see them. The appendix only
# changes THIS one line; other snprintf calls in the file are left untouched.
TARGET_PATTERN='use_rename ? "%s\.tmp" : "%s", os->full_path'
if grep -q "$TARGET_PATTERN" "$DASHENC"; then
  echo "[*] Applying targeted dashenc.c os->full_path patch..."
  [[ -f "$DASHENC.bak" ]] || cp "$DASHENC" "$DASHENC.bak"
  sed -i 's|use_rename ? "%s\.tmp" : "%s", os->full_path|use_rename ? "%s" : "%s", os->full_path|' "$DASHENC"
  echo "[+] Patch applied."
elif grep -q 'use_rename ? "%s" : "%s", os->full_path' "$DASHENC"; then
  echo "[*] Patch already applied."
else
  echo "ERROR: expected snprintf+os->full_path pattern not found in dashenc.c — manual inspection needed."
  grep -n 'os->full_path' "$DASHENC" | head
  exit 2
fi

# Confirm
echo "--- Verification (should show patched line, no .tmp) ---"
grep -n 'use_rename ? "%s' "$DASHENC"
echo "--- Patch step done ---"
