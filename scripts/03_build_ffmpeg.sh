#!/bin/bash
# Configure + build patched FFmpeg inside cs418-p3 container.
# Uses apt-installed codec libraries (so we don't compile each codec from source).
# Configure flags mirror the project appendix:
#   --enable-gpl --enable-nonfree --enable-libxml2 --enable-demuxer=dash
# plus all the codec --enable flags. Output binary lands in ~/bin/ffmpeg.
set -euo pipefail

SRC="$HOME/ffmpeg_sources/ffmpeg"
BUILD_PREFIX="$HOME/ffmpeg_build"
BIN_DIR="$HOME/bin"

[[ -d "$SRC" ]] || { echo "ERROR: $SRC missing — run 02_fetch_and_patch_ffmpeg.sh first"; exit 1; }
mkdir -p "$BUILD_PREFIX" "$BIN_DIR"

cd "$SRC"

# Use system pkg-config (no static linking) so we link against apt libs.
echo "[*] Running configure..."
PATH="$BIN_DIR:$PATH" ./configure \
  --prefix="$BUILD_PREFIX" \
  --bindir="$BIN_DIR" \
  --enable-gpl \
  --enable-nonfree \
  --enable-gnutls \
  --enable-libaom \
  --enable-libass \
  --enable-libfdk-aac \
  --enable-libfreetype \
  --enable-libmp3lame \
  --enable-libopus \
  --enable-libdav1d \
  --enable-libvorbis \
  --enable-libvpx \
  --enable-libx264 \
  --enable-libx265 \
  --enable-libharfbuzz \
  --enable-libfontconfig \
  --enable-libfribidi \
  --enable-demuxer=dash \
  --enable-libxml2 \
  2>&1 | tail -30

echo "[*] Compiling (this is the long step)..."
make -j"$(nproc)" 2>&1 | tail -5
echo "[*] Installing..."
make install 2>&1 | tail -3
hash -r

echo "--- BUILD COMPLETE ---"
"$BIN_DIR/ffmpeg" -version | head -3
echo
echo "Verifying DASH-related features present in configuration line:"
"$BIN_DIR/ffmpeg" -version | grep -E '(enable-demuxer=dash|enable-libxml2)' || \
  { echo "ERROR: dash demuxer / libxml2 not in the built config!"; exit 2; }
echo "[+] Patched FFmpeg ready at $BIN_DIR/ffmpeg"
