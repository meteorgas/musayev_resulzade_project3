#!/bin/bash
# Install FFmpeg build dependencies from apt (Ubuntu 24.04 noble).
# Replaces the appendix's "build every codec from source" recipe with apt packages —
# much faster and the project's pipeline only ever uses `-c copy` so we don't need
# bleeding-edge encoder builds anyway. The configure flags still mirror the appendix
# so the produced binary advertises the same feature set.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

# Enable multiverse for libfdk-aac-dev (nonfree).
sed -i 's/^Components: main universe$/Components: main universe multiverse restricted/' \
  /etc/apt/sources.list.d/ubuntu.sources || true

apt-get update -qq
apt-get install -y -qq --no-install-recommends \
  nasm yasm cmake meson ninja-build \
  liblzma-dev libunistring-dev libxml2-dev \
  libx264-dev libx265-dev libnuma-dev \
  libfdk-aac-dev libmp3lame-dev libopus-dev libvorbis-dev \
  libaom-dev libdav1d-dev libvpx-dev \
  libass-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libfribidi-dev \
  libgnutls28-dev

echo "--- ffmpeg deps installed ---"
