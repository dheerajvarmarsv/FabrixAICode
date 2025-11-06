#!/usr/bin/env bash
set -euo pipefail

# Complete Windows build pipeline for FabCode:
# 1. Update icons to use fabcoder.png
# 2. Rebrand and build VSCodium as FabCode
# 3. Bundle the Fabaio (RooCode) extension
# 4. Generate Windows installers
#
# Intended to be run from Git Bash on Windows.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VSCODIUM_DIR="$ROOT_DIR/vscodium"
ROO_DIR="$ROOT_DIR/roo-code"

ARCH_OVERRIDE=""
SKIP_BUNDLE="false"
SKIP_REBRAND="false"
SKIP_BUILD="false"

usage() {
  cat <<USAGE
Usage: scripts/package_windows_app.sh [OPTIONS]

OPTIONS:
  --arch x64|arm64     Override architecture detection
  --skip-bundle        Skip bundling the Fabaio extension
  --skip-rebrand       Skip icon update and rebranding (use existing build)
  --skip-build         Skip VSCodium build (use existing build)
  -h, --help          Show this help

EXAMPLES:
  # Full build from scratch (recommended):
  ./scripts/package_windows_app.sh --arch x64

  # Only package (if build already exists):
  ./scripts/package_windows_app.sh --arch x64 --skip-rebrand --skip-build

NOTES:
- Run this from Git Bash on Windows
- Produces System and User installers under dist/windows/
- Bundles the local Fabaio (roo-cline) extension by default
- First-time builds may take 30-60 minutes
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
    --skip-rebrand)
      SKIP_REBRAND="true"
      shift
      ;;
    --skip-build)
      SKIP_BUILD="true"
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

# Branding configuration (must match rebrand-build-windows.sh)
export APP_NAME="${APP_NAME:-FabCode}"
export BINARY_NAME="${BINARY_NAME:-fabcode}"
export ORG_NAME="${ORG_NAME:-FabCode}"

# Derived branding variables
export APP_NAME_LC="$(echo "${APP_NAME}" | awk '{print tolower($0)}')"
export TUNNEL_APP_NAME="${TUNNEL_APP_NAME:-${BINARY_NAME}-tunnel}"

# Determine arch
UNAME_ARCH="$(uname -m 2>/dev/null || echo x86_64)"
case "${ARCH_OVERRIDE:-$UNAME_ARCH}" in
  x86_64|x64) VSC_ARCH="x64" ;;
  aarch64|arm64) VSC_ARCH="arm64" ;;
  *) echo "Unsupported/unknown Windows arch: ${ARCH_OVERRIDE:-$UNAME_ARCH}" >&2; exit 1 ;;
esac

BUILD_DIR="$VSCODIUM_DIR/VSCode-win32-${VSC_ARCH}"

# Step 1: Update icons (use fabcoder.png for all app icons)
if [[ "$SKIP_REBRAND" != "true" ]]; then
  echo "========================================="
  echo "Step 1/4: Updating app icons"
  echo "========================================="
  "$ROOT_DIR/scripts/update_app_icons_windows.sh"
  echo ""
fi

# Step 2: Rebrand and build FabCode
if [[ "$SKIP_BUILD" != "true" ]]; then
  if [[ ! -d "$BUILD_DIR" ]] || [[ "$SKIP_REBRAND" != "true" ]]; then
    echo "========================================="
    echo "Step 2/4: Building FabCode for Windows ${VSC_ARCH}"
    echo "========================================="
    echo "This may take 30-60 minutes on first build..."
    echo ""
    
    # Run the rebrand + build script
    "$ROOT_DIR/scripts/rebrand-build-windows.sh" --arch "$VSC_ARCH"
    echo ""
  else
    echo "Build dir exists ($BUILD_DIR), skipping build step."
  fi
else
  echo "Skipping build step (--skip-build specified)."
fi

[[ -d "$BUILD_DIR" ]] || { 
  echo "ERROR: Build output missing: $BUILD_DIR" >&2
  echo "Try running without --skip-build flag." >&2
  exit 1
}

echo "========================================="
echo "Step 3/4: Bundling Fabaio extension"
echo "========================================="

# Bundle Fabaio (RooCode) VSIX into the built resources
if [[ "$SKIP_BUNDLE" != "true" ]]; then
  # Apply Fabaio branding to extension
  echo "Applying Fabaio branding to extension..."
  "$ROOT_DIR/scripts/brand_fabaio_extension.sh"
  
  if ! command -v pnpm >/dev/null 2>&1; then
    if command -v corepack >/dev/null 2>&1; then
      echo "Enabling pnpm via corepack..."
      corepack enable pnpm
    else
      echo "pnpm not found and corepack is unavailable." >&2
      exit 1
    fi
  fi

  echo "Packaging Fabaio VSIX..."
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

  EXT_DIR="$BUILD_DIR/resources/app/extensions/fabaio"
  rm -rf "$EXT_DIR"
  mkdir -p "$BUILD_DIR/resources/app/extensions"
  mv "$TMP_DIR/extension" "$EXT_DIR"
  echo "✓ Bundled Fabaio (roo-cline) into: $EXT_DIR"

  # Inject fabcoder icon assets to guarantee branding at runtime
  if [[ -f "$ROOT_DIR/icons/fabcoder.png" ]]; then
    mkdir -p "$EXT_DIR/assets/icons" "$EXT_DIR/assets/images"
    cp -f "$ROOT_DIR/icons/fabcoder.png" "$EXT_DIR/assets/icons/icon.png" || true
    cp -f "$ROOT_DIR/icons/fabcoder.png" "$EXT_DIR/assets/images/fabcoder.png" || true
    echo "✓ Injected fabcoder.png into extension assets"

    # Patch package.json icon reference if needed
    if [[ -f "$EXT_DIR/package.json" ]]; then
      sed -i 's#"icon"[[:space:]]*:[[:space:]]*"assets/icons/[^"]\+"#"icon": "assets/icons/icon.png"#' "$EXT_DIR/package.json" || true
    fi
  fi

  # Update core app resources with FabCode icons
  BUILD_RESOURCES_DIR="$BUILD_DIR/resources/app/resources"
  if [[ -d "$BUILD_RESOURCES_DIR" ]]; then
    mkdir -p "$BUILD_RESOURCES_DIR/win32" "$BUILD_RESOURCES_DIR/linux"
    if [[ -f "$ROOT_DIR/icons/fabcoder.png" ]]; then
      cp -f "$ROOT_DIR/icons/fabcoder.png" "$BUILD_RESOURCES_DIR/win32/code.png" || true
      cp -f "$ROOT_DIR/icons/fabcoder.png" "$BUILD_RESOURCES_DIR/linux/code.png" || true
    fi
    if [[ -f "$ROOT_DIR/icons/fabcoder.svg" ]]; then
      cp -f "$ROOT_DIR/icons/fabcoder.svg" "$BUILD_RESOURCES_DIR/code-icon.svg" || true
    fi
    if [[ -f "$ROOT_DIR/vscodium/src/stable/resources/win32/code.ico" ]]; then
      cp -f "$ROOT_DIR/vscodium/src/stable/resources/win32/code.ico" "$BUILD_RESOURCES_DIR/win32/code.ico" || true
    fi
  fi

  # Ensure rebranded product metadata ships with the build
  if [[ -f "$ROOT_DIR/vscodium/vscode/product.json" ]]; then
    cp -f "$ROOT_DIR/vscodium/vscode/product.json" "$BUILD_DIR/resources/app/product.json"
  fi
  
  echo "✓ Extension bundling complete"
else
  echo "Skipping extension bundling (--skip-bundle specified)."
fi

echo ""

echo "========================================="
echo "Step 4/4: Creating Windows installers"
echo "========================================="

# Ensure branding env vars are set for installer generation
export APP_NAME="$APP_NAME"
export BINARY_NAME="$BINARY_NAME"
export ORG_NAME="$ORG_NAME"
export ASSETS_REPOSITORY="${ASSETS_REPOSITORY:-FabrixAI/fabcode}"
export GH_REPO_PATH="${GH_REPO_PATH:-FabrixAI/fabcode}"
export OS_NAME="windows"
export VSCODE_ARCH="$VSC_ARCH"
export VSCODE_QUALITY="stable"
export CI_BUILD="no"

# Package installers without rebuilding (skip MSI generation)
echo "Generating User installer (skipping MSI as WiX not required)..."
pushd "$VSCODIUM_DIR" >/dev/null
# Use -s to skip source download, -o to skip build
# Don't use -p flag to avoid MSI generation which requires WiX toolset
./dev/build.sh -so
popd >/dev/null
echo ""

echo "========================================="
echo "Organizing output files"
echo "========================================="

# Move/rename assets to dist/windows
DIST_DIR="$ROOT_DIR/dist/windows"
mkdir -p "$DIST_DIR"

# Read release version from build env for nice names
if [[ -f "$VSCODIUM_DIR/dev/build.env" ]]; then
  RELEASE_VERSION="$(sed -n "s/^RELEASE_VERSION=\"\(.*\)\"/\1/p" "$VSCODIUM_DIR/dev/build.env" 2>/dev/null | head -n1)"
fi
[[ -n "$RELEASE_VERSION" ]] || RELEASE_VERSION="latest"

# Get current timestamp for unique builds
TIMESTAMP="$(date +%Y%m%d.%H%M)"

shopt -s nullglob
FOUND_INSTALLERS=0

# Look for generated installers
for f in "$VSCODIUM_DIR"/assets/*Setup-${VSC_ARCH}-*.exe; do
  base="$(basename "$f")"
  if [[ "$base" == *UserSetup* ]]; then
    out="$DIST_DIR/FabCode-UserSetup-${VSC_ARCH}-${RELEASE_VERSION}-${TIMESTAMP}.exe"
  else
    out="$DIST_DIR/FabCode-Setup-${VSC_ARCH}-${RELEASE_VERSION}-${TIMESTAMP}.exe"
  fi
  echo "✓ $(basename "$f") -> $(basename "$out")"
  cp -f "$f" "$out"
  FOUND_INSTALLERS=$((FOUND_INSTALLERS + 1))
done

# Also copy any ZIP archives that might have been generated
for f in "$VSCODIUM_DIR"/assets/*win32-${VSC_ARCH}-*.zip; do
  base="$(basename "$f")"
  out="$DIST_DIR/FabCode-win32-${VSC_ARCH}-${RELEASE_VERSION}-${TIMESTAMP}.zip"
  echo "✓ $(basename "$f") -> $(basename "$out")"
  cp -f "$f" "$out"
  FOUND_INSTALLERS=$((FOUND_INSTALLERS + 1))
done

shopt -u nullglob

echo ""
echo "========================================="
echo "Build Complete!"
echo "========================================="
echo "Brand: $APP_NAME"
echo "Architecture: $VSC_ARCH"
echo "Version: $RELEASE_VERSION"
echo "Output directory: $DIST_DIR"
echo ""

if [[ $FOUND_INSTALLERS -gt 0 ]]; then
  echo "Generated installers:"
  ls -lh "$DIST_DIR"/FabCode-*${VSC_ARCH}*${TIMESTAMP}* 2>/dev/null || true
  echo ""
  echo "✓ SUCCESS: Windows installers are ready!"
else
  echo "⚠ Warning: No installers found in $VSCODIUM_DIR/assets/"
  echo "The build directory exists at: $BUILD_DIR"
  echo "You can manually test the app by running: $BUILD_DIR/${BINARY_NAME}.exe"
fi

echo "========================================="
