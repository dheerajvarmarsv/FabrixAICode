#!/usr/bin/env bash
set -euo pipefail

# Apply FabCode branding to product.json
# This ensures the VSCode app shows FabCode branding instead of VS Code
# Usage: scripts/apply_fabcode_product_branding.sh

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PRODUCT_JSON="$ROOT_DIR/vscodium/vscode/product.json"

if [[ ! -f "$PRODUCT_JSON" ]]; then
  echo "ERROR: product.json not found at $PRODUCT_JSON" >&2
  echo "Make sure VS Code source is checked out in vscodium/vscode/" >&2
  exit 1
fi

# Convert path to Windows format for Node.js on Windows (use forward slashes)
if command -v cygpath >/dev/null 2>&1; then
  PRODUCT_JSON_FOR_NODE="$(cygpath -w "$PRODUCT_JSON" | sed 's|\\|/|g')"
else
  # Fallback: convert /c/path to C:/path
  PRODUCT_JSON_FOR_NODE="$(echo "$PRODUCT_JSON" | sed -e 's|^/\([a-z]\)/|\U\1:/|')"
fi

echo "========================================="
echo "Applying FabCode Product Branding"
echo "========================================="

# Backup original if it doesn't exist
if [[ ! -f "${PRODUCT_JSON}.original" ]]; then
  cp "$PRODUCT_JSON" "${PRODUCT_JSON}.original"
  echo "✓ Created backup: ${PRODUCT_JSON}.original"
fi

# Use node to update the product.json with proper JSON handling
node -e "
const fs = require('fs');
const path = '$PRODUCT_JSON_FOR_NODE';
const product = JSON.parse(fs.readFileSync(path, 'utf8'));

// FabCode branding
product.nameShort = 'FabCode';
product.nameLong = 'FabCode';
product.applicationName = 'fabcode';
product.dataFolderName = '.fabcode';
product.win32MutexName = 'fabcode';
product.licenseName = 'MIT';
product.licenseUrl = 'https://github.com/FabrixAI/fabcode/blob/main/LICENSE';
product.win32DirName = 'FabCode';
product.win32NameVersion = 'FabCode';
product.win32RegValueName = 'FabCode';
product.win32AppUserModelId = 'FabCode.FabCode';
product.win32ShellNameShort = 'FabCode';
product.darwinBundleIdentifier = 'com.fabcode';
product.linuxIconName = 'fabcode';
product.urlProtocol = 'fabcode';

// Repository and support
product.reportIssueUrl = 'https://github.com/FabrixAI/fabcode/issues/new';
product.reportMarketplaceIssueUrl = 'https://github.com/FabrixAI/fabcode/issues/new';
product.documentationUrl = 'https://github.com/FabrixAI/fabcode/blob/main/README.md';
product.releaseNotesUrl = 'https://github.com/FabrixAI/fabcode/releases';
product.keyboardShortcutsUrlMac = 'https://github.com/FabrixAI/fabcode/blob/main/README.md';
product.keyboardShortcutsUrlLinux = 'https://github.com/FabrixAI/fabcode/blob/main/README.md';
product.keyboardShortcutsUrlWin = 'https://github.com/FabrixAI/fabcode/blob/main/README.md';
product.introductoryVideosUrl = 'https://github.com/FabrixAI/fabcode';
product.twitterUrl = 'https://twitter.com/FabrixAI';
product.requestFeatureUrl = 'https://github.com/FabrixAI/fabcode/issues/new';

// Update checks and telemetry (disabled)
product.updateUrl = undefined;
product.quality = 'stable';
product.enableTelemetry = false;
product.aiConfig = { ariaKey: undefined };
product.sendASmile = undefined;

// Extension gallery (use Open VSX by default)
product.extensionsGallery = {
  serviceUrl: 'https://open-vsx.org/vscode/gallery',
  itemUrl: 'https://open-vsx.org/vscode/item',
  resourceUrlTemplate: 'https://open-vsx.org/vscode/unpkg/{publisher}/{name}/{version}/{path}',
  controlUrl: '',
  nlsBaseUrl: '',
  publisherUrl: ''
};

// Built-in extensions - include Fabaio
if (!product.extensionPackages) {
  product.extensionPackages = [];
}

fs.writeFileSync(path, JSON.stringify(product, null, 2) + '\n');
console.log('✓ FabCode branding applied to product.json');
"

if [[ $? -eq 0 ]]; then
  echo "✓ Product branding updated successfully"
  echo ""
  echo "Key changes applied:"
  echo "  • Application name: FabCode"
  echo "  • Binary name: fabcode"
  echo "  • Bundle ID: com.fabcode"
  echo "  • Data folder: .fabcode"
  echo "  • Telemetry: disabled"
  echo "  • Update checks: disabled"
  echo "========================================="
else
  echo "ERROR: Failed to update product.json" >&2
  if [[ -f "${PRODUCT_JSON}.original" ]]; then
    echo "Restoring original product.json..." >&2
    cp "${PRODUCT_JSON}.original" "$PRODUCT_JSON"
  fi
  exit 1
fi

