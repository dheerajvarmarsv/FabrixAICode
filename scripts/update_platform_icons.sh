#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SVG_SRC="$ROOT_DIR/icons/fabrixaicode.svg"
PNG_SRC="$ROOT_DIR/icons/fabrixai.png"

if [[ ! -f "$SVG_SRC" ]]; then
  echo "SVG source not found: $SVG_SRC" >&2
  exit 1
fi
if [[ ! -f "$PNG_SRC" ]]; then
  echo "PNG source not found: $PNG_SRC" >&2
  exit 1
fi

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Required command '$1' not found in PATH" >&2
    exit 1
  fi
}

require_cmd magick
require_cmd sips
# qlmanage is best for rendering complex SVGs on macOS (works with embedded rasters/filters)
if command -v qlmanage >/dev/null 2>&1; then
  QLMANAGE=1
else
  QLMANAGE=0
fi

# Build a high-quality master PNG (1024x1024) from the SVG using QuickLook if available,
# falling back to ImageMagick only if necessary (IM can misrender some filtered SVGs).
MASTER_PNG="/tmp/fabrixaicode_master_1024.png"
if [[ "$QLMANAGE" -eq 1 ]]; then
  qlmanage -t -s 1024 -o /tmp "$SVG_SRC" >/dev/null 2>&1 || true
  if [[ -f "/tmp/$(basename "$SVG_SRC").png" ]]; then
    cp -f "/tmp/$(basename "$SVG_SRC").png" "$MASTER_PNG"
  fi
fi
if [[ ! -f "$MASTER_PNG" ]]; then
  # Fallback to ImageMagick render
  magick -background none -density 1024 "$SVG_SRC" -resize 1024x1024 -gravity center -extent 1024x1024 PNG32:"$MASTER_PNG"
fi
if [[ ! -f "$MASTER_PNG" ]]; then
  echo "Failed to generate master PNG from $SVG_SRC" >&2
  exit 1
fi

# Linux target (prevents VSCodium from fetching defaults)
LINUX_DIR="$ROOT_DIR/vscodium/src/stable/resources/linux"
mkdir -p "$LINUX_DIR"
echo "Generating Linux code.png (512x512) -> $LINUX_DIR/code.png"
cp -f "$PNG_SRC" /tmp/fabrixai_512.png
sips -Z 512 /tmp/fabrixai_512.png --out "$LINUX_DIR/code.png" >/dev/null

# Windows target (multi-size .ico)
WIN_DIR="$ROOT_DIR/vscodium/src/stable/resources/win32"
mkdir -p "$WIN_DIR"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Generating Windows code.ico (256..16) -> $WIN_DIR/code.ico"
sizes=(256 128 96 64 48 32 24 20 16)
inputs=()
for sz in "${sizes[@]}"; do
  src_png="$TMP_DIR/icon_${sz}.png"
  cp -f "$PNG_SRC" "$src_png"
  sips -Z "$sz" "$src_png" >/dev/null
  inputs+=("$src_png")
done
magick "${inputs[@]}" -colors 256 "$WIN_DIR/code.ico"

# macOS app bundle icon replacement (only if app exists). Keep filename the same for stability.
APP_ICNS="$ROOT_DIR/vscodium/VSCode-darwin-arm64/FabrixAICode.app/Contents/Resources/VSCodium.icns"
if [[ -f "$APP_ICNS" ]]; then
  ICONSET_DIR="$(mktemp -d)/FabrixAICode.iconset"
  mkdir -p "$ICONSET_DIR"
  for sz in 16 32 128 256 512; do
    base="$ICONSET_DIR/icon_${sz}x${sz}.png"
    cp -f "$MASTER_PNG" "$base"
    sips -Z "$sz" "$base" >/dev/null
    if [[ "$sz" -ne 512 ]]; then
      base2="$ICONSET_DIR/icon_${sz}x${sz}@2x.png"
      cp -f "$MASTER_PNG" "$base2"
      sips -Z $((sz*2)) "$base2" >/dev/null
    fi
  done
  iconutil -c icns "$ICONSET_DIR" -o "$APP_ICNS"
fi

echo "Done. Icons updated for Linux/Windows and macOS app (if present)."
