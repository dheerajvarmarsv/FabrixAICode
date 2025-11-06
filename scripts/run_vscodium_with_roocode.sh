#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VSCODIUM_DIR="$ROOT_DIR/vscodium"
ROO_DIR="$ROOT_DIR/roo-code"

NO_LAUNCH="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-launch|--bundle-only)
      NO_LAUNCH="true"
      shift
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

require_dir() {
  if [[ ! -d "$1" ]]; then
    echo "Required directory '$1' not found." >&2
    exit 1
  fi
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Required command '$1' not available in PATH." >&2
    exit 1
  fi
}

require_dir "$VSCODIUM_DIR"
require_dir "$ROO_DIR"
require_cmd node
require_cmd git
require_cmd python3
require_cmd jq
require_cmd rustup
require_cmd unzip

if ! command -v pnpm >/dev/null 2>&1; then
  if command -v corepack >/dev/null 2>&1; then
    echo "Enabling pnpm via corepack..."
    corepack enable pnpm
  else
    echo "pnpm not found and corepack is unavailable." >&2
    exit 1
  fi
fi

OS_NAME="$(uname -s)"
ARCH_NAME="$(uname -m)"
BUILD_DIR=""
APP_PATH=""
EXTENSIONS_DIR=""
LAUNCH_CMD=()

case "$OS_NAME" in
  Darwin)
    case "$ARCH_NAME" in
      arm64) BUILD_DIR="$VSCODIUM_DIR/VSCode-darwin-arm64" ;;
      x86_64) BUILD_DIR="$VSCODIUM_DIR/VSCode-darwin-x64" ;;
      *) echo "Unsupported macOS architecture: $ARCH_NAME" >&2; exit 1 ;;
    esac
    ;;
  Linux*)
    case "$ARCH_NAME" in
      x86_64) BUILD_DIR="$VSCODIUM_DIR/VSCode-linux-x64" ;;
      arm64|aarch64) BUILD_DIR="$VSCODIUM_DIR/VSCode-linux-arm64" ;;
      *) echo "Unsupported Linux architecture: $ARCH_NAME" >&2; exit 1 ;;
    esac
    ;;
  MINGW*|MSYS*|CYGWIN*)
    echo "This helper currently supports macOS and Linux builds only." >&2
    exit 1
    ;;
  *)
    echo "Unsupported operating system: $OS_NAME" >&2
    exit 1
    ;;
esac

if [[ ! -d "$BUILD_DIR" ]]; then
  echo "VSCodium build output missing, invoking dev/build.sh (this can take a while)..."
  pushd "$VSCODIUM_DIR" >/dev/null
  ./dev/build.sh
  popd >/dev/null
fi

require_dir "$BUILD_DIR"

echo "Applying Fabaio branding to extension before bundling..."
"$ROOT_DIR/scripts/brand_fabaio_extension.sh"

if [[ "$OS_NAME" == "Darwin" ]]; then
  # Prefer rebranded app name if present
  if [[ -d "$BUILD_DIR/FabCode.app" ]]; then
    APP_PATH="$BUILD_DIR/FabCode.app"
  elif [[ -d "$BUILD_DIR/FabrixAICode.app" ]]; then
    APP_PATH="$BUILD_DIR/FabrixAICode.app"
  else
    APP_PATH="$BUILD_DIR/VSCodium.app"
  fi
  EXTENSIONS_DIR="$APP_PATH/Contents/Resources/app/extensions"
  LAUNCH_CMD=(open "$APP_PATH")
elif [[ "$OS_NAME" == "Linux"* ]]; then
  APP_PATH="$BUILD_DIR/codium"
  EXTENSIONS_DIR="$BUILD_DIR/resources/app/extensions"
  LAUNCH_CMD=("$APP_PATH")
fi

require_dir "$EXTENSIONS_DIR"

echo "Installing Fabaio dependencies and packaging VSIX..."
pushd "$ROO_DIR" >/dev/null
pnpm install --frozen-lockfile
pnpm vsix

# Locate the newest VSIX from expected locations
VSIX_PATH=""
if compgen -G "$ROO_DIR/bin/roo-cline-*.vsix" > /dev/null; then
  VSIX_PATH="$(ls -1t "$ROO_DIR"/bin/roo-cline-*.vsix | head -n1)"
elif compgen -G "$ROO_DIR/roo-cline-*.vsix" > /dev/null; then
  VSIX_PATH="$(ls -1t "$ROO_DIR"/roo-cline-*.vsix | head -n1)"
fi
popd >/dev/null

if [[ -z "$VSIX_PATH" ]]; then
  echo "Failed to locate generated Fabaio VSIX." >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

unzip -q "$VSIX_PATH" -d "$TMP_DIR"
if [[ ! -d "$TMP_DIR/extension" ]]; then
  echo "VSIX archive missing expected 'extension' folder." >&2
  exit 1
fi

TARGET_DIR="$EXTENSIONS_DIR/fabaio"
rm -rf "$TARGET_DIR"
mkdir -p "$EXTENSIONS_DIR"
mv "$TMP_DIR/extension" "$TARGET_DIR"

cat <<MSG
Bundled Fabaio extension into: $TARGET_DIR
VSIX source: $VSIX_PATH
MSG

if [[ "$NO_LAUNCH" == "true" ]]; then
  echo "Prepared application at: $APP_PATH"
  exit 0
fi

if [[ ${#LAUNCH_CMD[@]} -gt 0 ]]; then
  echo "Launching VSCodium..."
  "${LAUNCH_CMD[@]}"
else
  echo "VSCodium binary prepared at: $APP_PATH"
fi
