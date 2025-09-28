#!/bin/bash

# Fix FabrixAICode Branding Script
# Takes the working 220 MB DMG and fixes the VSCodium branding

set -e

# Configuration
SOURCE_DMG="FabrixAICode.dmg"
TEMP_DIR="/tmp/fabrixai-rebrand"
APP_NAME="FabrixAICode.app"
IDENTITY="Developer ID Application: Sai Venkatapathi Dheeraj Varma Rudraraju (DF8C8783C2)"
APPLE_ID="dhesha.developments@gmail.com"
TEAM_ID="DF8C8783C2"
APP_SPECIFIC_PASSWORD="ihfq-mgyv-gslk-zfcf"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}=== Fixing FabrixAICode Branding ===${NC}"

# Check if source DMG exists
if [ ! -f "$SOURCE_DMG" ]; then
    echo -e "${RED}Error: $SOURCE_DMG not found${NC}"
    exit 1
fi

echo -e "${YELLOW}Step 1: Creating temporary workspace...${NC}"
rm -rf "$TEMP_DIR"
mkdir -p "$TEMP_DIR"

echo -e "${YELLOW}Step 2: Mounting original DMG...${NC}"
hdiutil attach "$SOURCE_DMG" -readonly -mountpoint "$TEMP_DIR/mount"

echo -e "${YELLOW}Step 3: Copying app to workspace...${NC}"
cp -R "$TEMP_DIR/mount/$APP_NAME" "$TEMP_DIR/"

echo -e "${YELLOW}Step 4: Unmounting original DMG...${NC}"
hdiutil detach "$TEMP_DIR/mount"

echo -e "${YELLOW}Step 5: Modifying app branding...${NC}"

# Update Info.plist with FabrixAICode branding
PLIST_PATH="$TEMP_DIR/$APP_NAME/Contents/Info.plist"

# Backup original plist (outside the app bundle)
cp "$PLIST_PATH" "$TEMP_DIR/Info.plist.backup"

# Update the bundle information
echo "  - Changing CFBundleName from VSCodium to FabrixAICode"
/usr/libexec/PlistBuddy -c "Set :CFBundleName FabrixAICode" "$PLIST_PATH"

echo "  - Changing CFBundleIdentifier to com.fabrixaicode"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier com.fabrixaicode" "$PLIST_PATH"

echo "  - Ensuring CFBundleDisplayName is FabrixAICode"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName FabrixAICode" "$PLIST_PATH"

echo -e "${GREEN}✅ Branding updated${NC}"

echo -e "${YELLOW}Step 6: Verifying changes...${NC}"
echo "New bundle info:"
defaults read "$TEMP_DIR/$APP_NAME/Contents/Info" CFBundleName
defaults read "$TEMP_DIR/$APP_NAME/Contents/Info" CFBundleIdentifier
defaults read "$TEMP_DIR/$APP_NAME/Contents/Info" CFBundleDisplayName

echo -e "${YELLOW}Step 7: Re-signing app with new branding...${NC}"

# Remove old signature
codesign --remove-signature "$TEMP_DIR/$APP_NAME" 2>/dev/null || true

# Create entitlements
cat > "$TEMP_DIR/entitlements.plist" << 'EOF'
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

# Sign all components (same as before)
echo "  - Signing frameworks and helpers..."

# Sign frameworks
for framework in "$TEMP_DIR/$APP_NAME/Contents/Frameworks"/*.framework; do
    if [ -d "$framework" ]; then
        echo "    Signing $(basename "$framework")"
        codesign --force --options runtime --timestamp -s "$IDENTITY" "$framework" || echo "    Failed: $framework"
    fi
done

# Sign helpers
for helper in "$TEMP_DIR/$APP_NAME/Contents/Frameworks"/*.app; do
    if [ -d "$helper" ]; then
        echo "    Signing $(basename "$helper")"
        codesign --force --options runtime --timestamp --entitlements "$TEMP_DIR/entitlements.plist" -s "$IDENTITY" "$helper" || echo "    Failed: $helper"
    fi
done

# Sign main app
echo "  - Signing main application..."
codesign --force --options runtime --timestamp --entitlements "$TEMP_DIR/entitlements.plist" -s "$IDENTITY" "$TEMP_DIR/$APP_NAME"

echo -e "${GREEN}✅ App re-signed${NC}"

echo -e "${YELLOW}Step 8: Verifying signature...${NC}"
codesign --verify --deep --strict --verbose=2 "$TEMP_DIR/$APP_NAME"

echo -e "${YELLOW}Step 9: Creating new DMG...${NC}"
NEW_DMG="FabrixAICode-Fixed.dmg"
rm -f "$NEW_DMG"

# Create DMG with Applications symlink (like the 234 MB version)
mkdir -p "$TEMP_DIR/dmg_contents"
cp -R "$TEMP_DIR/$APP_NAME" "$TEMP_DIR/dmg_contents/"
ln -s /Applications "$TEMP_DIR/dmg_contents/Applications"

hdiutil create -volname "FabrixAICode" -srcfolder "$TEMP_DIR/dmg_contents" -ov -format UDZO "$NEW_DMG"

echo -e "${YELLOW}Step 10: Cleaning up temporary files...${NC}"
rm -rf "$TEMP_DIR"

echo -e "${YELLOW}Step 11: Submitting for notarization...${NC}"

# Submit for notarization
ZIP_PATH="/tmp/FabrixAICode-Fixed.zip"
ditto -c -k --keepParent "$NEW_DMG" "$ZIP_PATH"

SUBMISSION_OUTPUT=$(xcrun notarytool submit "$ZIP_PATH" --keychain-profile "notary-profile" --wait 2>&1)
echo "$SUBMISSION_OUTPUT"

# Extract submission ID
SUBMISSION_ID=$(echo "$SUBMISSION_OUTPUT" | grep -E "id: [a-f0-9-]{36}" | head -1 | awk '{print $2}')

if [ -n "$SUBMISSION_ID" ]; then
    echo -e "${GREEN}✅ Notarization submitted: $SUBMISSION_ID${NC}"
    
    echo -e "${YELLOW}Step 12: Checking notarization result...${NC}"
    xcrun notarytool log "$SUBMISSION_ID" --keychain-profile "notary-profile"
    
    echo -e "${YELLOW}Step 13: Stapling notarization...${NC}"
    if xcrun stapler staple "$NEW_DMG"; then
        echo -e "${GREEN}✅ Notarization stapled successfully${NC}"
        
        echo -e "${YELLOW}Step 14: Final verification...${NC}"
        spctl --assess --type exec --verbose "$NEW_DMG"
        
        echo -e "${GREEN}🎉 SUCCESS!${NC}"
        echo ""
        echo "Your rebranded FabrixAICode is ready:"
        echo "File: $NEW_DMG"
        echo ""
        echo "Changes made:"
        echo "- CFBundleName: VSCodium → FabrixAICode"
        echo "- CFBundleIdentifier: com.vscodium → com.fabrixaicode"
        echo "- Properly re-signed and notarized"
        echo "- Professional DMG with Applications symlink"
        
    else
        echo -e "${RED}Stapling failed - check notarization log above${NC}"
    fi
else
    echo -e "${RED}Could not extract submission ID${NC}"
fi

# Cleanup
rm -f "$ZIP_PATH"

echo ""
echo "Test the new DMG:"
echo "open '$NEW_DMG'"
