#!/usr/bin/env bash
set -euo pipefail

# Clean up all problematic files and start fresh
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "=== Cleaning Up FabrixAI Code Build Environment ==="

# Remove all Linux packages
echo "Removing all Linux packages..."
rm -rf "$ROOT_DIR/dist/linux"/*

# Remove test scripts that didn't work
echo "Removing problematic test scripts..."
rm -f "$ROOT_DIR/scripts/quick_test.sh"
rm -f "$ROOT_DIR/scripts/test_correct_structure.sh"
rm -f "$ROOT_DIR/scripts/test_full_environment.sh"
rm -f "$ROOT_DIR/scripts/fix_linux_package.sh"

# Remove temp files
echo "Cleaning temporary files..."
rm -rf /tmp/fabrixai-* 2>/dev/null || true

# Clean any macOS extended attributes from remaining files
echo "Cleaning macOS extended attributes..."
find "$ROOT_DIR" -name "*.tar.gz" -exec xattr -c {} \; 2>/dev/null || true

echo "✅ Cleanup complete"
echo ""
echo "Ready for fresh VM-based build and test approach"
