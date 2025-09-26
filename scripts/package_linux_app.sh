#!/usr/bin/env bash
set -euo pipefail

# Build + bundle the RooCode extension, then package Linux artifacts (.deb, .rpm, .AppImage*).
# Run on a Linux host for best results. AppImage is built for x64 by upstream.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VSCODIUM_DIR="$ROOT_DIR/vscodium"
ROO_DIR="$ROOT_DIR/roo-code"

ARCH_OVERRIDE=""
SKIP_BUNDLE="false"

usage() {
  cat <<USAGE
Usage: scripts/package_linux_app.sh [--arch x64|arm64] [--skip-bundle]

Notes:
- Produces .deb, .rpm, .tar.gz and AppImage (x64 only) under dist/linux/.
- Bundles the local RooCode extension inside the app before packaging.
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --arch)
      ARCH_OVERRIDE="${2:-}"
      shift 2
      ;;
    --skip-bundle)
      SKIP_BUNDLE="true"
      shift
      ;;
    -h|--help)
      usage; exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage; exit 1
      ;;
  esac
done

require_dir() { [[ -d "$1" ]] || { echo "Required directory '$1' not found." >&2; exit 1; }; }
require_cmd() { command -v "$1" >/dev/null 2>&1 || { echo "Required command '$1' not found." >&2; exit 1; }; }

UNAME_S="$(uname -s 2>/dev/null || echo unknown)"
if [[ "$UNAME_S" != Linux* ]]; then
  echo "This script must be run on a Linux host." >&2
  exit 1
fi

require_dir "$VSCODIUM_DIR"
require_dir "$ROO_DIR"
require_cmd node
require_cmd git
require_cmd unzip

UNAME_ARCH="$(uname -m 2>/dev/null || echo x86_64)"
case "${ARCH_OVERRIDE:-$UNAME_ARCH}" in
  x86_64|x64) VSC_ARCH="x64" ;;
  aarch64|arm64) VSC_ARCH="arm64" ;;
  *) echo "Unsupported Linux arch: ${ARCH_OVERRIDE:-$UNAME_ARCH}" >&2; exit 1 ;;
esac

echo "Building VSCodium for linux-${VSC_ARCH} (this may take a while)..."
pushd "$VSCODIUM_DIR" >/dev/null
./dev/build.sh
popd >/dev/null

BUILD_DIR="$VSCODIUM_DIR/VSCode-linux-${VSC_ARCH}"
[[ -d "$BUILD_DIR" ]] || { echo "Build output missing: $BUILD_DIR" >&2; exit 1; }

# Bundle RooCode VSIX into the built resources
if [[ "$SKIP_BUNDLE" != "true" ]]; then
  if ! command -v pnpm >/dev/null 2>&1; then
    if command -v corepack >/dev/null 2>&1; then
      echo "Enabling pnpm via corepack..."
      corepack enable pnpm
    else
      echo "pnpm not found and corepack is unavailable." >&2
      exit 1
    fi
  fi

  echo "Packaging RooCode VSIX..."
  pushd "$ROO_DIR" >/dev/null
  pnpm install --frozen-lockfile
  pnpm vsix

  VSIX_PATH=""
  if compgen -G "$ROO_DIR/bin/roo-cline-*.vsix" > /dev/null; then
    VSIX_PATH="$(ls -1t "$ROO_DIR"/bin/roo-cline-*.vsix | head -n1)"
  elif compgen -G "$ROO_DIR/roo-cline-*.vsix" > /dev/null; then
    VSIX_PATH="$(ls -1t "$ROO_DIR"/roo-cline-*.vsix | head -n1)"
  fi
  popd >/dev/null

  [[ -n "$VSIX_PATH" ]] || { echo "Failed to locate generated RooCode VSIX." >&2; exit 1; }

  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT
  unzip -q "$VSIX_PATH" -d "$TMP_DIR"
  [[ -d "$TMP_DIR/extension" ]] || { echo "VSIX missing 'extension' dir." >&2; exit 1; }

  EXT_DIR="$BUILD_DIR/resources/app/extensions/roo-cline"
  rm -rf "$EXT_DIR"
  mkdir -p "$BUILD_DIR/resources/app/extensions"
  mv "$TMP_DIR/extension" "$EXT_DIR"
  echo "Bundled RooCode into: $EXT_DIR"
fi

# Prepare all formats. AppImage will be skipped for non-x64 by upstream.
export SHOULD_BUILD_TAR="yes"
export SHOULD_BUILD_DEB="yes"
export SHOULD_BUILD_RPM="yes"
export SHOULD_BUILD_APPIMAGE="yes"

echo "Packaging Linux artifacts for ${VSC_ARCH}..."
pushd "$VSCODIUM_DIR" >/dev/null
./dev/build.sh -op
popd >/dev/null

DIST_DIR="$ROOT_DIR/dist/linux"
mkdir -p "$DIST_DIR"

RELEASE_VERSION="$(sed -n "s/^RELEASE_VERSION=\"\(.*\)\"/\1/p" "$VSCODIUM_DIR/dev/build.env" | head -n1)"
RELEASE_TAG="$RELEASE_VERSION"
[[ -n "$RELEASE_TAG" ]] || RELEASE_TAG="latest"

copy_matching() {
  local glob="$1" suffix="$2"
  shopt -s nullglob
  for f in $glob; do
    local ext="${f##*.}"
    local out="$DIST_DIR/FabrixAICode-linux-${VSC_ARCH}-${RELEASE_TAG}.${suffix}"
    echo "Copying $(basename "$f") -> $(basename "$out")"
    cp -f "$f" "$out"
  done
  shopt -u nullglob
}

copy_matching "$VSCODIUM_DIR/assets/*.deb" "deb"
copy_matching "$VSCODIUM_DIR/assets/*.rpm" "rpm"
copy_matching "$VSCODIUM_DIR/assets/*.AppImage" "AppImage"
copy_matching "$VSCODIUM_DIR/assets/*linux-${VSC_ARCH}-${RELEASE_VERSION}.tar.gz" "tar.gz"

echo "Linux packages ready in: $DIST_DIR"
