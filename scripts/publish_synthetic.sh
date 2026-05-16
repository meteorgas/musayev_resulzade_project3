#!/bin/bash
# Spawn a synthetic RTMP publisher: testsrc + drawtext wallclock overlay,
# pushed to rtmp://localhost:1935/live/test.
# Runs inside cs418-p3 container.
#
# Usage: publish_synthetic.sh
set -eu

exec /root/bin/ffmpeg \
  -hide_banner -loglevel warning \
  -re \
  -f lavfi -i "testsrc2=size=854x480:rate=30" \
  -f lavfi -i "sine=frequency=1000:sample_rate=44100" \
  -c:v libx264 -preset veryfast -tune zerolatency -profile:v main \
  -x264-params "keyint=60:min-keyint=60:scenecut=0" \
  -b:v 1500k -maxrate 1500k -bufsize 3000k \
  -c:a aac -b:a 96k \
  -f flv rtmp://localhost:1935/live/test
