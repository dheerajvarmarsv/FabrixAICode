#!/usr/bin/env bash
set -euo pipefail

# Convert fabcoder.png to Windows .ico format and place it where
# VSCodium expects it so the built app uses the custom icon.

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PNG_SRC="$ROOT_DIR/icons/fabcoder.png"
ICO_DST="$ROOT_DIR/vscodium/src/stable/resources/win32/code.ico"
WELCOME_SVG_DST="$ROOT_DIR/vscodium/src/stable/src/vs/workbench/browser/media/code-icon.svg"

if [[ ! -f "$PNG_SRC" ]]; then
  echo "Icon source not found: $PNG_SRC" >&2
  exit 1
fi

# Check if we have ImageMagick (for convert) or need to use Windows tools
if command -v magick >/dev/null 2>&1; then
  # ImageMagick 7+ on Windows (magick command)
  echo "Using ImageMagick to create Windows icon..."
  magick "$PNG_SRC" -define icon:auto-resize=256,128,64,48,32,16 "$ICO_DST"
elif command -v convert >/dev/null 2>&1; then
  # Older ImageMagick (convert command)
  echo "Using ImageMagick convert to create Windows icon..."
  convert "$PNG_SRC" -define icon:auto-resize=256,128,64,48,32,16 "$ICO_DST"
else
  # Fallback: just copy the existing fabrixaiapp.ico if available
  if [[ -f "$ROOT_DIR/icons/fabrixaiapp.ico" ]]; then
    echo "Warning: ImageMagick not found. Using fabrixaiapp.ico as fallback." >&2
    cp "$ROOT_DIR/icons/fabrixaiapp.ico" "$ICO_DST"
  else
    echo "ERROR: ImageMagick not found and no fallback icon available." >&2
    echo "Please install ImageMagick: https://imagemagick.org/script/download.php#windows" >&2
    exit 1
  fi
fi

echo "Updated Windows icon: $ICO_DST"

# Also replace the workbench welcome icon SVG with our logo
if [[ -f "$ROOT_DIR/icons/fabcoder.svg" ]]; then
  install -m 0644 "$ROOT_DIR/icons/fabcoder.svg" "$WELCOME_SVG_DST"
  echo "Updated welcome icon SVG: $WELCOME_SVG_DST"
else
  echo "Warning: icons/fabcoder.svg not found; welcome icon unchanged" >&2
fi

# Update installer bitmaps for Inno Setup (if running on Windows with ImageMagick)
if command -v magick >/dev/null 2>&1 || command -v convert >/dev/null 2>&1; then
  INNO_DIR="$ROOT_DIR/vscodium/src/stable/resources/win32"
  
  # Create big installer bitmap (164x314 pixels, multiple DPI scales)
  for scale in 100 125 150 175 200 225 250; do
    width=$((164 * scale / 100))
    height=$((314 * scale / 100))
    bmp_file="$INNO_DIR/inno-big-${scale}.bmp"
    
    if command -v magick >/dev/null 2>&1; then
      magick "$PNG_SRC" -resize "${width}x${height}!" -define bmp:format=bmp3 "$bmp_file" 2>/dev/null || true
    elif command -v convert >/dev/null 2>&1; then
      convert "$PNG_SRC" -resize "${width}x${height}!" -define bmp:format=bmp3 "$bmp_file" 2>/dev/null || true
    fi
  done
  
  # Create small installer bitmap (55x55 pixels, multiple DPI scales)
  for scale in 100 125 150 175 200 225 250; do
    size=$((55 * scale / 100))
    bmp_file="$INNO_DIR/inno-small-${scale}.bmp"
    
    if command -v magick >/dev/null 2>&1; then
      magick "$PNG_SRC" -resize "${size}x${size}!" -define bmp:format=bmp3 "$bmp_file" 2>/dev/null || true
    elif command -v convert >/dev/null 2>&1; then
      convert "$PNG_SRC" -resize "${size}x${size}!" -define bmp:format=bmp3 "$bmp_file" 2>/dev/null || true
    fi
  done
  
  echo "Updated Inno Setup installer bitmaps"
fi

