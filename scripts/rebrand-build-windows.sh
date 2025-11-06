#!/usr/bin/env bash
set -eo pipefail

# Rebrand and build VSCodium (Windows) as FabCode
# Usage: scripts/rebrand-build-windows.sh [--arch x64|arm64]
#
# IMPORTANT: Run this from Git Bash on Windows

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

# Check we're on Windows
UNAME_S="$(uname -s 2>/dev/null || echo unknown)"
case "$UNAME_S" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) echo "This script must be run on Windows using Git Bash (MINGW/MSYS)." >&2; exit 1 ;;
esac

# Parse architecture override
ARCH_OVERRIDE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --arch)
      ARCH_OVERRIDE="${2:-}"
      shift 2
      ;;
    *)
      echo "Unknown argument: $1" >&2
      echo "Usage: $0 [--arch x64|arm64]" >&2
      exit 1
      ;;
  esac
done

# Branding configuration
export APP_NAME="${APP_NAME:-FabCode}"
export BINARY_NAME="${BINARY_NAME:-fabcode}"
export ORG_NAME="${ORG_NAME:-FabCode}"

# Custom identifiers (change these to your own if you have them)
export ASSETS_REPOSITORY="${ASSETS_REPOSITORY:-FabrixAI/fabcode}"
export GH_REPO_PATH="${GH_REPO_PATH:-FabrixAI/fabcode}"

# Build options
export SHOULD_BUILD="yes"
export SHOULD_BUILD_REH="no"
export SHOULD_BUILD_REH_WEB="no"
export CI_BUILD="no"
export OS_NAME="windows"
export VSCODE_QUALITY="stable"
export DISABLE_UPDATE="yes"  # Disable auto-updates for custom builds

# Determine architecture
UNAME_ARCH="$(uname -m 2>/dev/null || echo x86_64)"
case "${ARCH_OVERRIDE:-$UNAME_ARCH}" in
  x86_64|x64) export VSCODE_ARCH="x64" ;;
  aarch64|arm64) export VSCODE_ARCH="arm64" ;;
  *) echo "Unsupported/unknown Windows arch: ${ARCH_OVERRIDE:-$UNAME_ARCH}" >&2; exit 1 ;;
esac

# Release version – reuse VS Code's version in the checked-out source
if [[ -f "vscodium/vscode/product.json" ]]; then
  export RELEASE_VERSION="$(node -p "require('./vscodium/vscode/product.json').version" 2>/dev/null || echo "1.0.0")"
else
  export RELEASE_VERSION="1.0.0"
fi

echo "========================================="
echo "FabCode Windows Build Configuration"
echo "========================================="
echo "Brand: $APP_NAME ($BINARY_NAME)"
echo "Organization: $ORG_NAME"
echo "Repository: $GH_REPO_PATH"
echo "Architecture: $VSCODE_ARCH"
echo "Release: $RELEASE_VERSION"
echo "OS: $OS_NAME"
echo "========================================="

# Apply Fabaio branding to the extension before building
echo "Applying Fabaio branding to extension..."
"$ROOT_DIR/scripts/brand_fabaio_extension.sh"

cd vscodium

# Ensure Microsoft VS Code source exists (get_repo.sh fetches/updates it)
if [[ ! -d vscode/.git ]]; then
  echo "Fetching VS Code source..."
  . ./get_repo.sh
fi

# Apply FabCode product branding to VS Code source
echo "Applying FabCode product branding..."
"$ROOT_DIR/scripts/apply_fabcode_product_branding.sh"

echo "Building Windows ${VSCODE_ARCH}..."
. ./build.sh

BUILD_DIR="VSCode-win32-${VSCODE_ARCH}"
if [[ -d "$BUILD_DIR" ]]; then
  echo ""
  echo "========================================="
  echo "Build Complete!"
  echo "========================================="
  echo "App build directory: $(pwd)/${BUILD_DIR}"
  echo "Executable: ${BUILD_DIR}/${BINARY_NAME}.exe"
  echo ""
  echo "Next steps:"
  echo "1. Bundle the Fabaio extension (run package_windows_app.sh)"
  echo "2. Create Windows installers"
  echo "========================================="
else
  echo "ERROR: Build output directory not found: $BUILD_DIR" >&2
  exit 1
fi
