#!/bin/bash
# Start nginx in the foreground using our project config.
# Runs inside the container. Listens on 8080 (port-mapped to host).
set -euo pipefail
mkdir -p /workspace/server/logs /workspace/server/stream
exec nginx -p /workspace/server/ -c /workspace/server/nginx.conf
