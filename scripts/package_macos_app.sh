#!/usr/bin/env bash
set -euo pipefail

# Packages the built macOS app into a DMG with an Applications link.
# Optionally signs the app and notarizes the DMG if credentials are provided.
#
# Usage:
#   scripts/package_macos_app.sh [--sign "Developer ID Application: Your Name (TEAMID)"] [--skip-bundle] [--universal]
#
# Env options:
#   CODESIGN_IDENTITY       Developer ID Application identity string (overridden by --sign)
#   NOTARY_PROFILE          Keychain profile name to use with notarytool (preferred)
#   APPLE_ID               (fallback) Apple ID email for notarytool
#   APPLE_TEAM_ID          (fallback) Apple Team ID for notarytool
#   APPLE_APP_PASSWORD     (fallback) App-specific password for notarytool

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VSCODIUM_DIR="$ROOT_DIR/vscodium"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This packaging script only supports macOS." >&2
  exit 1
fi

SIGN_IDENTITY="${CODESIGN_IDENTITY:-}"
SKIP_BUNDLE="false"
FORCE_UNIVERSAL="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --sign)
      SIGN_IDENTITY="${2:-}"
      if [[ -z "$SIGN_IDENTITY" ]]; then
        echo "--sign requires an identity string." >&2
        exit 1
      fi
      shift 2
      ;;
    --skip-bundle)
      SKIP_BUNDLE="true"
      shift
      ;;
    --universal)
      FORCE_UNIVERSAL="true"
      shift
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

ARCH_NAME="$(uname -m)"
if [[ "$FORCE_UNIVERSAL" == "true" ]]; then
  BUILD_DIR="$VSCODIUM_DIR/VSCode-darwin-universal"
  ARCH_NAME="universal"
else
  case "$ARCH_NAME" in
    arm64) BUILD_DIR="$VSCODIUM_DIR/VSCode-darwin-arm64" ;;
    x86_64) BUILD_DIR="$VSCODIUM_DIR/VSCode-darwin-x64" ;;
    *) echo "Unsupported macOS architecture: $ARCH_NAME" >&2; exit 1 ;;
  esac
fi

if [[ "$SKIP_BUNDLE" != "true" ]]; then
  echo "Updating macOS icon assets..."
  "$ROOT_DIR/scripts/update_app_icons_macos.sh"
  echo "Applying Fabaio branding to extension..."
  "$ROOT_DIR/scripts/brand_fabaio_extension.sh"
  echo "Bundling extension into app (no launch)..."
  "$ROOT_DIR/scripts/run_vscodium_with_roocode.sh" --no-launch
fi

if [[ ! -d "$BUILD_DIR" ]]; then
  echo "Build output directory missing: $BUILD_DIR" >&2
  exit 1
fi

# Detect app path (prefer custom name if present)
if [[ -n "${APP_PATH:-}" && -d "$APP_PATH" ]]; then
  : # Respect provided APP_PATH
elif [[ -d "$BUILD_DIR/FabCode.app" ]]; then
  APP_PATH="$BUILD_DIR/FabCode.app"
elif [[ -d "$BUILD_DIR/FabrixAICode.app" ]]; then
  APP_PATH="$BUILD_DIR/FabrixAICode.app"
elif [[ -d "$BUILD_DIR/VSCodium.app" ]]; then
  APP_PATH="$BUILD_DIR/VSCodium.app"
else
  echo "No .app found in $BUILD_DIR" >&2
  exit 1
fi

APP_DIRNAME="$(basename "$APP_PATH")"
APP_NAME="${APP_DIRNAME%.app}"
APP_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Contents/Info.plist" 2>/dev/null || echo "0.0.0")"

# Ensure app bundle includes branded product metadata
if [[ -f "$ROOT_DIR/vscodium/vscode/product.json" ]]; then
  cp -f "$ROOT_DIR/vscodium/vscode/product.json" "$APP_PATH/Contents/Resources/app/product.json"
fi

echo "App: $APP_NAME ($APP_VERSION) at $APP_PATH"

# Optional code signing
if [[ -n "$SIGN_IDENTITY" ]]; then
  echo "Code signing with identity: $SIGN_IDENTITY"
  # Hardened runtime required for notarization
  codesign --deep --force --timestamp --options runtime -s "$SIGN_IDENTITY" "$APP_PATH"
  codesign --verify --deep --strict --verbose=2 "$APP_PATH"
else
  echo "Skipping code signing (CODESIGN_IDENTITY or --sign not provided)."
fi

# Prepare staging for DMG: copy app and create Applications link
DIST_DIR="$ROOT_DIR/dist/macos"
STAGE_DIR="$DIST_DIR/dmg-staging"
mkdir -p "$DIST_DIR"
rm -rf "$STAGE_DIR"
mkdir -p "$STAGE_DIR"

echo "Copying app into staging..."
rsync -a --delete "$APP_PATH" "$STAGE_DIR/"
ln -sfn /Applications "$STAGE_DIR/Applications"

DMG_NAME="${APP_NAME}-${APP_VERSION}-${ARCH_NAME}.dmg"
OUT_DMG="$DIST_DIR/$DMG_NAME"

echo "Creating DMG: $OUT_DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE_DIR" -ov -format UDZO "$OUT_DMG" >/dev/null

# Optional notarization
if [[ -f "$OUT_DMG" ]]; then
  if [[ -n "${NOTARY_PROFILE:-}" ]]; then
    echo "Submitting DMG for notarization with notarytool profile '$NOTARY_PROFILE' (this can take a few minutes)..."
    xcrun notarytool submit "$OUT_DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    echo "Stapling notarization ticket..."
    xcrun stapler staple "$OUT_DMG"
  elif [[ -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_PASSWORD:-}" ]]; then
    echo "Submitting DMG for notarization with direct credentials (this can take a few minutes)..."
    xcrun notarytool submit "$OUT_DMG" \
      --apple-id "$APPLE_ID" \
      --team-id "$APPLE_TEAM_ID" \
      --password "$APPLE_APP_PASSWORD" \
      --wait
    echo "Stapling notarization ticket..."
    xcrun stapler staple "$OUT_DMG"
  else
    echo "Skipping notarization (NOTARY_PROFILE or APPLE_ID/APPLE_TEAM_ID/APPLE_APP_PASSWORD not set)."
  fi
fi

echo "DMG ready: $OUT_DMG"
