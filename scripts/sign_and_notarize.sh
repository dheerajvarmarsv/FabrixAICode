#!/bin/bash

# FabrixAICode App Signing and Notarization Script
# Make sure you have the "Developer ID Application" certificate installed first!

set -e  # Exit on any error

# Configuration - UPDATED WITH YOUR DETAILS
APP_PATH="vscodium/VSCode-darwin-arm64/FabrixAICode.app"
IDENTITY="Developer ID Application: Sai Venkatapathi Dheeraj Varma Rudraraju (DF8C8783C2)"
APPLE_ID="dhesha.developments@gmail.com"
TEAM_ID="DF8C8783C2"
APP_SPECIFIC_PASSWORD="ihfq-mgyv-gslk-zfcf"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== FabrixAICode Signing and Notarization ===${NC}"

# Check if app exists
if [ ! -d "$APP_PATH" ]; then
    echo -e "${RED}Error: App not found at $APP_PATH${NC}"
    exit 1
fi

# Check if identity is configured
if [[ "$IDENTITY" == *"YOUR_NAME"* ]]; then
    echo -e "${RED}Error: Please update the IDENTITY variable with your actual certificate name${NC}"
    echo "Run this first to see available identities:"
    echo "security find-identity -p codesigning -v | grep 'Developer ID Application'"
    exit 1
fi

echo -e "${YELLOW}Step 1: Creating entitlements files...${NC}"

# Create main app entitlements
cat > /tmp/entitlements.mac.plist <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.security.cs.allow-jit</key>
    <true/>
    <key>com.apple.security.cs.allow-unsigned-executable-memory</key>
    <true/>
    <key>com.apple.security.cs.disable-library-validation</key>
    <true/>
</dict>
</plist>
EOF

# Create helper entitlements (copy of main)
cp /tmp/entitlements.mac.plist /tmp/entitlements.mac.inherit.plist

echo -e "${GREEN}✅ Entitlements created${NC}"

echo -e "${YELLOW}Step 2: Signing frameworks...${NC}"

# Sign frameworks
codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/Mantle.framework" || echo "Mantle.framework not found, skipping..."
codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/ReactiveObjC.framework" || echo "ReactiveObjC.framework not found, skipping..."
codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/Squirrel.framework" || echo "Squirrel.framework not found, skipping..."
codesign --force --options runtime --timestamp -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/Electron Framework.framework"

echo -e "${GREEN}✅ Frameworks signed${NC}"

echo -e "${YELLOW}Step 3: Signing helper applications...${NC}"

# Sign helpers
codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.inherit.plist -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/VSCodium Helper.app" || echo "VSCodium Helper.app not found, skipping..."
codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.inherit.plist -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/VSCodium Helper (GPU).app" || echo "VSCodium Helper (GPU).app not found, skipping..."
codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.inherit.plist -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/VSCodium Helper (Renderer).app" || echo "VSCodium Helper (Renderer).app not found, skipping..."
codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.inherit.plist -s "$IDENTITY" "$APP_PATH/Contents/Frameworks/VSCodium Helper (Plugin).app" || echo "VSCodium Helper (Plugin).app not found, skipping..."

echo -e "${GREEN}✅ Helpers signed${NC}"

echo -e "${YELLOW}Step 4: Signing main application...${NC}"

# Sign main app
codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.plist -s "$IDENTITY" "$APP_PATH"

echo -e "${GREEN}✅ Main app signed${NC}"

echo -e "${YELLOW}Step 5: Verifying signature...${NC}"

# Verify
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

echo -e "${GREEN}✅ Signature verified${NC}"

echo -e "${YELLOW}Step 6: Preparing for notarization...${NC}"

# Create zip for notarization
ZIP_PATH="/tmp/FabrixAICode.zip"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

echo -e "${GREEN}✅ Zip created: $ZIP_PATH${NC}"

echo -e "${YELLOW}Step 7: Setting up notary credentials (one-time setup)...${NC}"

# Check if Apple ID and other credentials are set
if [[ "$APPLE_ID" == "your@email.com" ]]; then
    echo -e "${RED}Error: Please update APPLE_ID, TEAM_ID, and APP_SPECIFIC_PASSWORD variables${NC}"
    echo "Create an app-specific password at: https://appleid.apple.com/account/manage"
    exit 1
fi

# Store credentials (only if not already stored)
if ! xcrun notarytool list-submissions --keychain-profile "notary-profile" &>/dev/null; then
    echo "Setting up notary credentials..."
    xcrun notarytool store-credentials "notary-profile" --apple-id "$APPLE_ID" --team-id "$TEAM_ID" --password "$APP_SPECIFIC_PASSWORD"
fi

echo -e "${GREEN}✅ Notary credentials configured${NC}"

echo -e "${YELLOW}Step 8: Submitting for notarization...${NC}"

# Submit for notarization
xcrun notarytool submit "$ZIP_PATH" --keychain-profile "notary-profile" --wait

echo -e "${GREEN}✅ Notarization complete${NC}"

echo -e "${YELLOW}Step 9: Stapling notarization...${NC}"

# Staple
xcrun stapler staple "$APP_PATH"

echo -e "${GREEN}✅ Notarization stapled${NC}"

echo -e "${YELLOW}Step 10: Final verification...${NC}"

# Final check
spctl --assess --type exec --verbose "$APP_PATH"

echo -e "${GREEN}🎉 SUCCESS! Your app is now properly signed and notarized!${NC}"
echo ""
echo "Your signed app is at: $APP_PATH"
echo "You can now distribute it safely."

# Cleanup
rm -f /tmp/entitlements.mac.plist /tmp/entitlements.mac.inherit.plist "$ZIP_PATH"
