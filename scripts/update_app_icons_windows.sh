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

# Helper function to convert Unix path to Windows path for native Windows tools
win_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -w "$1"
  else
    # Fallback for MINGW/Git Bash: convert /c/path to C:/path
    echo "$1" | sed -e 's|^/\([a-z]\)/|\U\1:/|'
  fi
}

# Detect ImageMagick and which command to use
MAGICK_CMD=""
if command -v magick >/dev/null 2>&1; then
  # Test if it's actually ImageMagick by checking version
  if magick -version 2>&1 | grep -q "ImageMagick"; then
    MAGICK_CMD="magick"
    echo "Using ImageMagick 7+ (magick command)..."
  fi
fi

# If magick not found, check for convert (but verify it's ImageMagick, not Windows convert.exe)
if [[ -z "$MAGICK_CMD" ]] && command -v convert >/dev/null 2>&1; then
  if convert -version 2>&1 | grep -q "ImageMagick"; then
    MAGICK_CMD="convert"
    echo "Using ImageMagick (convert command)..."
  fi
fi

# Generate icon file
if [[ -n "$MAGICK_CMD" ]]; then
  PNG_SRC_WIN="$(win_path "$PNG_SRC")"
  ICO_DST_WIN="$(win_path "$ICO_DST")"
  
  if [[ "$MAGICK_CMD" == "magick" ]]; then
    magick "$PNG_SRC_WIN" -define icon:auto-resize=256,128,64,48,32,16 "$ICO_DST_WIN"
  else
    convert "$PNG_SRC_WIN" -define icon:auto-resize=256,128,64,48,32,16 "$ICO_DST_WIN"
  fi
else
  # Fallback: just copy the existing fabrixaiapp.ico if available
  if [[ -f "$ROOT_DIR/icons/fabrixaiapp.ico" ]]; then
    echo "Warning: ImageMagick not found. Using fabrixaiapp.ico as fallback." >&2
    cp "$ROOT_DIR/icons/fabrixaiapp.ico" "$ICO_DST"
  else
    echo "ERROR: ImageMagick not found and no fallback icon available." >&2
    echo "Please install ImageMagick: https://imagemagick.org/script/download.php#windows" >&2
    echo "" >&2
    echo "Download from: https://imagemagick.org/script/download.php#windows" >&2
    echo "Make sure to check 'Add to PATH' during installation." >&2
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

# Update installer bitmaps for Inno Setup (if we have ImageMagick)
if [[ -n "$MAGICK_CMD" ]]; then
  INNO_DIR="$ROOT_DIR/vscodium/src/stable/resources/win32"
  PNG_SRC_WIN="$(win_path "$PNG_SRC")"
  
  # Create big installer bitmap (164x314 pixels, multiple DPI scales)
  for scale in 100 125 150 175 200 225 250; do
    width=$((164 * scale / 100))
    height=$((314 * scale / 100))
    bmp_file="$INNO_DIR/inno-big-${scale}.bmp"
    bmp_file_win="$(win_path "$bmp_file")"
    
    if [[ "$MAGICK_CMD" == "magick" ]]; then
      magick "$PNG_SRC_WIN" -resize "${width}x${height}!" -define bmp:format=bmp3 "$bmp_file_win" 2>/dev/null || true
    else
      convert "$PNG_SRC_WIN" -resize "${width}x${height}!" -define bmp:format=bmp3 "$bmp_file_win" 2>/dev/null || true
    fi
  done
  
  # Create small installer bitmap (55x55 pixels, multiple DPI scales)
  for scale in 100 125 150 175 200 225 250; do
    size=$((55 * scale / 100))
    bmp_file="$INNO_DIR/inno-small-${scale}.bmp"
    bmp_file_win="$(win_path "$bmp_file")"
    
    if [[ "$MAGICK_CMD" == "magick" ]]; then
      magick "$PNG_SRC_WIN" -resize "${size}x${size}!" -define bmp:format=bmp3 "$bmp_file_win" 2>/dev/null || true
    else
      convert "$PNG_SRC_WIN" -resize "${size}x${size}!" -define bmp:format=bmp3 "$bmp_file_win" 2>/dev/null || true
    fi
  done
  
  echo "Updated Inno Setup installer bitmaps"
fi

