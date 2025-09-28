#!/usr/bin/env bash
set -eo pipefail

# Rebrand and build VSCodium (macOS arm64) as FabrixAICode
# Usage: scripts/rebrand-build-macos.sh

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

# Branding
export APP_NAME="${APP_NAME:-FabrixAICode}"
export BINARY_NAME="${BINARY_NAME:-fabrixaicode}"
export ORG_NAME="${ORG_NAME:-FabrixAICode}"

# macOS bundle identifier (change to your Team’s reverse-DNS id)
export DARWIN_BUNDLE_IDENTIFIER="${DARWIN_BUNDLE_IDENTIFIER:-com.fabrixaicode}"

# Build options
export SHOULD_BUILD="yes"
export SHOULD_BUILD_REH="no"
export SHOULD_BUILD_REH_WEB="no"
export CI_BUILD="no"
export OS_NAME="osx"
export VSCODE_ARCH="arm64"
export VSCODE_QUALITY="stable"

# Release version – reuse VS Code’s version in the checked-out source
if [[ -f "vscodium/vscode/product.json" ]]; then
  export RELEASE_VERSION="$(node -p "require('./vscodium/vscode/product.json').version")"
else
  export RELEASE_VERSION="1.0.0"
fi

echo "Brand: $APP_NAME ($BINARY_NAME)"
echo "Bundle ID: $DARWIN_BUNDLE_IDENTIFIER"
echo "Release: $RELEASE_VERSION"

cd vscodium

# Ensure Microsoft VS Code source exists (get_repo.sh fetches/updates it)
if [[ ! -d vscode/.git ]]; then
  echo "Fetching VS Code source..."
  . ./get_repo.sh
fi

echo "Building macOS arm64..."
. ./build.sh

echo "Done. App bundle at: $(pwd)/VSCode-darwin-${VSCODE_ARCH}/${APP_NAME}.app"
echo "Next: sign + notarize the app before distributing."
