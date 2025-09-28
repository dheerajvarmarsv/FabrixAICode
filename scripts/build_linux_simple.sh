#!/usr/bin/env bash
set -euo pipefail

# Ultra-simple Linux package creator
# Downloads VSCodium, adds extension, repackages

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "Creating Linux packages the simple way..."

# Create temp directory
TEMP_DIR="/tmp/fabrixai-build-$$"
mkdir -p "$TEMP_DIR"
cd "$TEMP_DIR"

# Download latest VSCodium for Linux x64
echo "Downloading VSCodium..."
curl -s https://api.github.com/repos/VSCodium/vscodium/releases/latest | \
  grep "VSCodium-linux-x64.*\.tar\.gz" | \
  head -1 | \
  cut -d '"' -f 4 | \
  xargs curl -L -o vscodium-linux-x64.tar.gz

# Extract it
mkdir vscodium-extracted
tar -xzf vscodium-linux-x64.tar.gz -C vscodium-extracted

# Build RooCode extension
echo "Building RooCode extension..."
cd "$ROOT_DIR/roo-code"
npm install
npm run package

# Find the VSIX
VSIX_FILE=$(find . -name "roo-cline-*.vsix" | head -1)
if [ -z "$VSIX_FILE" ]; then
    echo "Error: Could not find VSIX file"
    exit 1
fi

# Extract extension
cd "$TEMP_DIR"
unzip -q "$ROOT_DIR/roo-code/$VSIX_FILE" -d extension-temp

# Install into VSCodium
mkdir -p vscodium-extracted/resources/app/extensions/roo-cline
cp -r extension-temp/extension/* vscodium-extracted/resources/app/extensions/roo-cline/

# Create final package
echo "Creating final package..."
mkdir -p "$ROOT_DIR/dist/linux"
cd vscodium-extracted
tar -czf "$ROOT_DIR/dist/linux/FabrixAICode-linux-x64-$(date +%Y%m%d).tar.gz" .

# Cleanup
rm -rf "$TEMP_DIR"

echo "Done! Package created: dist/linux/FabrixAICode-linux-x64-$(date +%Y%m%d).tar.gz"
echo "To install: Extract the tar.gz and run ./bin/codium"
