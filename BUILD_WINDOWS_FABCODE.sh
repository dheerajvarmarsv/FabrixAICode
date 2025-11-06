#!/usr/bin/env bash
set -euo pipefail

# Orchestrates a full Windows build for FabCode
# 1) Update Windows icons from icons/fabcoder.png
# 2) Rebrand + build VSCodium as FabCode
# 3) Bundle Fabaio (roo-cline) extension and package installers
#
# Usage:
#   ./BUILD_WINDOWS_FABCODE.sh --arch x64|arm64 [--skip-build] [--skip-bundle]

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCH=""
SKIP_BUILD="false"
SKIP_BUNDLE="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --arch)
      ARCH="${2:-}"
      shift 2
      ;;
    --skip-build)
      SKIP_BUILD="true"
      shift
      ;;
    --skip-bundle)
      SKIP_BUNDLE="true"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 --arch x64|arm64 [--skip-build] [--skip-bundle]"; exit 0 ;;
    *)
      echo "Unknown argument: $1" >&2; exit 1 ;;
  esac
done

if [[ -z "$ARCH" ]]; then
  echo "--arch is required (x64|arm64)" >&2
  exit 1
fi

echo "=== Step 1: Update Windows icons ==="
"$ROOT_DIR/scripts/update_app_icons_windows.sh"

echo "=== Step 2: Rebrand + Build (FabCode) ==="
if [[ "$SKIP_BUILD" != "true" ]]; then
  "$ROOT_DIR/scripts/rebrand-build-windows.sh" --arch "$ARCH"
else
  echo "Skipping build (--skip-build)"
fi

echo "=== Step 3: Bundle extension + Package installers ==="
if [[ "$SKIP_BUNDLE" == "true" ]]; then
  "$ROOT_DIR/scripts/package_windows_app.sh" --arch "$ARCH" --skip-bundle
else
  "$ROOT_DIR/scripts/package_windows_app.sh" --arch "$ARCH"
fi

echo "Done. See dist/windows for installers."

