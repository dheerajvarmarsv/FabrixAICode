#!/usr/bin/env bash
set -euo pipefail

# Build a macOS .icns from icons/fabrixaiapp.ico and place it where
# VSCodium expects it so the built app uses the custom icon.

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
ICO_SRC="$ROOT_DIR/icons/fabrixaiapp.ico"
OUT_ICNS_SRC="$ROOT_DIR/vscodium/src/stable/resources/darwin/code.icns"
WELCOME_SVG_DST="$ROOT_DIR/vscodium/src/stable/src/vs/workbench/browser/media/code-icon.svg"
TMP_DIR="$(mktemp -d)"
ICONSET_DIR="$TMP_DIR/FabrixAICode.iconset"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

if [[ ! -f "$ICO_SRC" ]]; then
  echo "Icon source not found: $ICO_SRC" >&2
  exit 1
fi

mkdir -p "$ICONSET_DIR"

# Convert ICO to a base PNG. sips can read .ico; result is often 256x256.
BASE_PNG="$TMP_DIR/base.png"
sips -s format png "$ICO_SRC" --out "$BASE_PNG" >/dev/null

# Generate required sizes (upscale where needed)
gen() { local size=$1; local name=$2; sips -z "$size" "$size" "$BASE_PNG" --out "$ICONSET_DIR/$name" >/dev/null; }

gen 16  "icon_16x16.png"
gen 32  "icon_16x16@2x.png"
gen 32  "icon_32x32.png"
gen 64  "icon_32x32@2x.png"
gen 64  "icon_64x64.png"
gen 128 "icon_64x64@2x.png"
gen 128 "icon_128x128.png"
gen 256 "icon_128x128@2x.png"
gen 256 "icon_256x256.png"
gen 512 "icon_256x256@2x.png"
gen 512 "icon_512x512.png"
gen 1024 "icon_512x512@2x.png"

iconutil -c icns "$ICONSET_DIR" -o "$OUT_ICNS_SRC"

echo "Updated macOS icon: $OUT_ICNS_SRC"

# Also replace the workbench welcome icon SVG with our logo
if [[ -f "$ROOT_DIR/icons/fabaiologo.svg" ]]; then
  install -m 0644 "$ROOT_DIR/icons/fabaiologo.svg" "$WELCOME_SVG_DST"
  # Ensure a large canvas size to avoid blurriness
  sed -i '' -E 's/width="[0-9]+"/width="1024"/; s/height="[0-9]+"/height="1024"/' "$WELCOME_SVG_DST" || true
  echo "Updated welcome icon SVG: $WELCOME_SVG_DST"
else
  echo "Warning: icons/fabaiologo.svg not found; welcome icon unchanged" >&2
fi
