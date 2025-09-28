#!/usr/bin/env bash
set -euo pipefail

# Local Linux package builder using Docker (prebuilt VSCodium + RooCode bundle)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

ARCH="${1:-x64}"  # x64 or arm64
if [[ "$ARCH" != "x64" && "$ARCH" != "arm64" ]]; then
  echo "Usage: $0 [x64|arm64]" >&2
  exit 1
fi

echo "Building Linux $ARCH packages in Docker..."
mkdir -p "$ROOT_DIR/dist/linux"

PLATFORM="linux/amd64"
if [[ "$ARCH" == "arm64" ]]; then PLATFORM="linux/arm64"; fi

docker run --rm \
  --platform "$PLATFORM" \
  -e CI=1 \
  -v "$ROOT_DIR:/workspace-src:ro" \
  -v "$ROOT_DIR/dist:/workspace/dist" \
  -w /workspace \
  ubuntu:22.04 \
  bash /workspace-src/scripts/internal/linux_build_in_container.sh "$ARCH"

echo "Build complete. See dist/linux for outputs."
