#!/usr/bin/env bash
set -euo pipefail

# Thin wrapper to run the full Windows FabCode build.
# Usage:
#   ./.build_windows_fabcode.sh --arch x64|arm64 [--skip-build] [--skip-bundle]

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

exec "$ROOT_DIR/BUILD_WINDOWS_FABCODE.sh" "$@"

