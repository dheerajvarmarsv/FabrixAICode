#!/usr/bin/env bash
set -euo pipefail

# Build a macOS .icns from icons/fabcoder.png and place it where
# VSCodium expects it so the built app uses the custom icon.

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PNG_SRC="$ROOT_DIR/icons/fabcoder.png"
SVG_SRC="$ROOT_DIR/icons/fabcoder.svg"
OUT_ICNS_SRC="$ROOT_DIR/vscodium/src/stable/resources/darwin/code.icns"
WELCOME_SVG_DST="$ROOT_DIR/vscodium/src/stable/src/vs/workbench/browser/media/code-icon.svg"
TMP_DIR="$(mktemp -d)"
ICONSET_DIR="$TMP_DIR/FabCode.iconset"

cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT

if [[ ! -f "$PNG_SRC" ]]; then
  echo "Icon source not found: $PNG_SRC" >&2
  exit 1
fi

mkdir -p "$ICONSET_DIR"

# Generate required sizes (upscale where needed) from PNG source
BASE_PNG="$TMP_DIR/base.png"
cp "$PNG_SRC" "$BASE_PNG"

gen_icon() {
  local size="$1"
  local name="$2"
  cp "$BASE_PNG" "$ICONSET_DIR/$name"
  sips -Z "$size" "$ICONSET_DIR/$name" >/dev/null
}

gen_icon 16  "icon_16x16.png"
gen_icon 32  "icon_16x16@2x.png"
gen_icon 32  "icon_32x32.png"
gen_icon 64  "icon_32x32@2x.png"
gen_icon 64  "icon_64x64.png"
gen_icon 128 "icon_64x64@2x.png"
gen_icon 128 "icon_128x128.png"
gen_icon 256 "icon_128x128@2x.png"
gen_icon 256 "icon_256x256.png"
gen_icon 512 "icon_256x256@2x.png"
gen_icon 512 "icon_512x512.png"
gen_icon 1024 "icon_512x512@2x.png"

iconutil -c icns "$ICONSET_DIR" -o "$OUT_ICNS_SRC"

echo "Updated macOS icon: $OUT_ICNS_SRC"

# Also replace the workbench welcome icon SVG with our logo
if [[ -f "$SVG_SRC" ]]; then
  install -m 0644 "$SVG_SRC" "$WELCOME_SVG_DST"
  # Ensure a large canvas size to avoid blurriness
  sed -i '' -E 's/width="[0-9]+"/width="1024"/; s/height="[0-9]+"/height="1024"/' "$WELCOME_SVG_DST" || true
  echo "Updated welcome icon SVG: $WELCOME_SVG_DST"
else
  echo "Warning: icons/fabcoder.svg not found; welcome icon unchanged" >&2
fi
