#!/usr/bin/env bash
set -euo pipefail

# Build + bundle the RooCode extension, then package Windows installers.
# Intended to be run from Git Bash on Windows.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VSCODIUM_DIR="$ROOT_DIR/vscodium"
ROO_DIR="$ROOT_DIR/roo-code"

ARCH_OVERRIDE=""
SKIP_BUNDLE="false"

usage() {
  cat <<USAGE
Usage: scripts/package_windows_app.sh [--arch x64|arm64] [--skip-bundle]

Notes:
- Run this from Git Bash on Windows. It calls vscodium/dev/build.sh.
- Produces System and User installers under dist/windows/.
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

require_dir() {
  [[ -d "$1" ]] || { echo "Required directory '$1' not found." >&2; exit 1; }
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || { echo "Required command '$1' not found in PATH." >&2; exit 1; }
}

# OS guard
UNAME_S="$(uname -s 2>/dev/null || echo unknown)"
case "$UNAME_S" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) echo "This script must be run on Windows using Git Bash (MINGW/MSYS)." >&2; exit 1 ;;
esac

# Basic checks
require_dir "$VSCODIUM_DIR"
require_dir "$ROO_DIR"
require_cmd node
require_cmd git
require_cmd unzip

# Determine arch
UNAME_ARCH="$(uname -m 2>/dev/null || echo x86_64)"
case "${ARCH_OVERRIDE:-$UNAME_ARCH}" in
  x86_64|x64) VSC_ARCH="x64" ;;
  aarch64|arm64) VSC_ARCH="arm64" ;;
  *) echo "Unsupported/unknown Windows arch: ${ARCH_OVERRIDE:-$UNAME_ARCH}" >&2; exit 1 ;;
esac

echo "Building VSCodium for win32-${VSC_ARCH} (this may take a while)..."
pushd "$VSCODIUM_DIR" >/dev/null
# Ensure VSCodium repo scripts exist (handle submodule not initialized scenario)
if [[ ! -x ./dev/build.sh ]]; then
  echo "VSCodium build scripts not found; fetching repo..."
  if [[ -x ./get_repo.sh ]]; then
    . ./get_repo.sh
  else
    echo "ERROR: vscodium/get_repo.sh missing; ensure submodules are checked out." >&2
    exit 1
  fi
fi
# Ensure VS Code dev dependencies (gulp, etc.) are installed
if [[ ! -f ./vscode/node_modules/gulp/bin/gulp.js ]]; then
  echo "Installing VS Code dev dependencies (yarn classic)..."
  pushd ./vscode >/dev/null
  corepack enable || true
  yarn set version classic || true
  yarn --version || true
  yarn install --frozen-lockfile || yarn install
  popd >/dev/null
fi

./dev/build.sh
popd >/dev/null

BUILD_DIR="$VSCODIUM_DIR/VSCode-win32-${VSC_ARCH}"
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

  # Inject fabcoder icon assets to guarantee branding at runtime
  if [[ -f "$ROOT_DIR/icons/fabcoder.png" ]]; then
    mkdir -p "$EXT_DIR/assets/icons" "$EXT_DIR/assets/images"
    cp -f "$ROOT_DIR/icons/fabcoder.png" "$EXT_DIR/assets/icons/icon.png" || true
    cp -f "$ROOT_DIR/icons/fabcoder.png" "$EXT_DIR/assets/images/fabcoder.png" || true
    # Patch package.json icon reference if needed
    if [[ -f "$EXT_DIR/package.json" ]]; then
      sed -i 's#"icon"[[:space:]]*:[[:space:]]*"assets/icons/[^"]\+"#"icon": "assets/icons/icon.png"#' "$EXT_DIR/package.json" || true
    fi
  fi
fi

# Package installers without rebuilding
echo "Packaging Windows installers for ${VSC_ARCH}..."
pushd "$VSCODIUM_DIR" >/dev/null
./dev/build.sh -op
popd >/dev/null

# Move/rename assets to dist/windows
DIST_DIR="$ROOT_DIR/dist/windows"
mkdir -p "$DIST_DIR"

# Read release version from build env for nice names
RELEASE_VERSION="$(sed -n "s/^RELEASE_VERSION=\"\(.*\)\"/\1/p" "$VSCODIUM_DIR/dev/build.env" | head -n1)"
RELEASE_TAG="$RELEASE_VERSION"
[[ -n "$RELEASE_TAG" ]] || RELEASE_TAG="latest"

shopt -s nullglob
for f in "$VSCODIUM_DIR"/assets/*Setup-${VSC_ARCH}-${RELEASE_VERSION}.exe; do
  base="$(basename "$f")"
  if [[ "$base" == *UserSetup* ]]; then
    out="$DIST_DIR/FabrixAICode-UserSetup-${VSC_ARCH}-${RELEASE_TAG}.exe"
  else
    out="$DIST_DIR/FabrixAICode-Setup-${VSC_ARCH}-${RELEASE_TAG}.exe"
  fi
  echo "Copying $(basename "$f") -> $(basename "$out")"
  cp -f "$f" "$out"
done
shopt -u nullglob

echo "Windows installers ready in: $DIST_DIR"
