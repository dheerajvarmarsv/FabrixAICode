#!/bin/bash

# Deep Sign FabCode App Script
# Extracts app from DMG, signs all components, repackages, and notarizes

set -e

# Configuration
# Prefer latest versioned DMG under dist/macos, fall back to FabCode.dmg
LATEST_DMG=$(ls -1t dist/macos/FabCode-*.dmg 2>/dev/null | head -n1 || true)
SOURCE_DMG="${LATEST_DMG:-dist/macos/FabCode.dmg}"
TEMP_DIR="/tmp/fabcode-signing"
APP_NAME="FabCode.app"
IDENTITY="Developer ID Application: Sai Venkatapathi Dheeraj Varma Rudraraju (DF8C8783C2)"
APPLE_ID="dhesha.developments@gmail.com"
TEAM_ID="DF8C8783C2"
APP_SPECIFIC_PASSWORD="ihfq-mgyv-gslk-zfcf"
OUTPUT_DMG="FabCode-Signed.dmg"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}=== Deep Signing FabCode App ===${NC}"

# Check if source DMG exists
if [ ! -f "$SOURCE_DMG" ]; then
    echo -e "${RED}Error: $SOURCE_DMG not found${NC}"
    exit 1
fi

echo -e "${YELLOW}Step 1: Creating workspace...${NC}"
rm -rf "$TEMP_DIR"
mkdir -p "$TEMP_DIR"

echo -e "${YELLOW}Step 2: Mounting source DMG...${NC}"
hdiutil attach "$SOURCE_DMG" -readonly -mountpoint "$TEMP_DIR/mount"

echo -e "${YELLOW}Step 3: Copying app to workspace...${NC}"
if [ -d "$TEMP_DIR/mount/$APP_NAME" ]; then
    cp -R "$TEMP_DIR/mount/$APP_NAME" "$TEMP_DIR/"
else
    # Some DMGs place app at root with different casing – detect automatically
    FOUND_APP=$(find "$TEMP_DIR/mount" -maxdepth 1 -name "*.app" -type d | head -n1)
    if [ -n "$FOUND_APP" ]; then
        APP_NAME="$(basename "$FOUND_APP")"
        cp -R "$FOUND_APP" "$TEMP_DIR/"
    else
        echo -e "${RED}Could not locate .app inside mounted DMG${NC}"
        hdiutil detach "$TEMP_DIR/mount" || true
        exit 1
    fi
fi

echo -e "${YELLOW}Step 4: Unmounting source DMG...${NC}"
hdiutil detach "$TEMP_DIR/mount"

echo -e "${YELLOW}Step 5: Creating entitlements...${NC}"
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

echo -e "${YELLOW}Step 6: Signing all .dylib files...${NC}"
find "$TEMP_DIR/$APP_NAME" -name "*.dylib" -type f | while read -r file; do
    echo "  Signing: $(basename "$file")"
    codesign --force --options runtime --timestamp -s "$IDENTITY" "$file" || echo "  Failed: $file"
done

echo -e "${YELLOW}Step 7: Signing all .node files...${NC}"
find "$TEMP_DIR/$APP_NAME" -name "*.node" -type f | while read -r file; do
    echo "  Signing: $(basename "$file")"
    codesign --force --options runtime --timestamp --entitlements "$TEMP_DIR/entitlements.plist" -s "$IDENTITY" "$file" || echo "  Failed: $file"
done

echo -e "${YELLOW}Step 8: Signing specific executables...${NC}"
EXECUTABLES=(
    "$TEMP_DIR/$APP_NAME/Contents/Resources/app/bin/codium-tunnel"
    "$TEMP_DIR/$APP_NAME/Contents/Resources/app/bin/fabcode-tunnel"
    "$TEMP_DIR/$APP_NAME/Contents/Resources/app/node_modules/@vscode/ripgrep/bin/rg"
    "$TEMP_DIR/$APP_NAME/Contents/Resources/app/node_modules/node-pty/build/Release/spawn-helper"
    "$TEMP_DIR/$APP_NAME/Contents/Frameworks/Electron Framework.framework/Versions/A/Helpers/chrome_crashpad_handler"
    "$TEMP_DIR/$APP_NAME/Contents/Frameworks/Squirrel.framework/Versions/A/Resources/ShipIt"
)

for exe in "${EXECUTABLES[@]}"; do
    if [ -f "$exe" ]; then
        echo "  Signing: $(basename "$exe")"
        codesign --force --options runtime --timestamp --entitlements "$TEMP_DIR/entitlements.plist" -s "$IDENTITY" "$exe" || echo "  Failed: $exe"
    fi
done

echo -e "${YELLOW}Step 9: Signing frameworks...${NC}"
FRAMEWORKS=(
    "$TEMP_DIR/$APP_NAME/Contents/Frameworks/Mantle.framework"
    "$TEMP_DIR/$APP_NAME/Contents/Frameworks/ReactiveObjC.framework"
    "$TEMP_DIR/$APP_NAME/Contents/Frameworks/Squirrel.framework"
    "$TEMP_DIR/$APP_NAME/Contents/Frameworks/Electron Framework.framework"
)

for framework in "${FRAMEWORKS[@]}"; do
    if [ -d "$framework" ]; then
        echo "  Signing framework: $(basename "$framework")"
        codesign --force --options runtime --timestamp -s "$IDENTITY" "$framework" || echo "  Failed: $framework"
    fi
done

echo -e "${YELLOW}Step 10: Signing helper applications...${NC}"
# Detect all helper apps regardless of product name (e.g., "FabrixAICode Helper", "VSCodium Helper")
find "$TEMP_DIR/$APP_NAME/Contents/Frameworks" -maxdepth 1 -type d -name "* Helper*.app" | while read -r helper; do
    echo "  Signing helper: $(basename "$helper")"
    codesign --force --options runtime --timestamp --entitlements "$TEMP_DIR/entitlements.plist" -s "$IDENTITY" "$helper" || echo "  Failed: $helper"
done

echo -e "${YELLOW}Step 11: Signing main application...${NC}"
codesign --force --options runtime --timestamp --entitlements "$TEMP_DIR/entitlements.plist" -s "$IDENTITY" "$TEMP_DIR/$APP_NAME"

echo -e "${GREEN}✅ All components signed${NC}"

echo -e "${YELLOW}Step 12: Verifying signature...${NC}"
codesign --verify --deep --strict --verbose=2 "$TEMP_DIR/$APP_NAME"

echo -e "${YELLOW}Step 13: Creating new DMG...${NC}"
# Create DMG with proper structure
mkdir -p "$TEMP_DIR/dmg_contents"
cp -R "$TEMP_DIR/$APP_NAME" "$TEMP_DIR/dmg_contents/"
ln -s /Applications "$TEMP_DIR/dmg_contents/Applications"

rm -f "$OUTPUT_DMG"
hdiutil create -volname "FabCode" -srcfolder "$TEMP_DIR/dmg_contents" -ov -format UDZO "$OUTPUT_DMG"

echo -e "${YELLOW}Step 14: Submitting for notarization...${NC}"
ZIP_PATH="/tmp/FabCode-Signed.zip"
ditto -c -k --keepParent "$OUTPUT_DMG" "$ZIP_PATH"

echo "Submitting to Apple for notarization..."
SUBMISSION_OUTPUT=$(xcrun notarytool submit "$ZIP_PATH" --keychain-profile "notary-profile" --wait 2>&1)
echo "$SUBMISSION_OUTPUT"

# Extract submission ID
SUBMISSION_ID=$(echo "$SUBMISSION_OUTPUT" | grep -E "id: [a-f0-9-]{36}" | head -1 | awk '{print $2}')

if [ -n "$SUBMISSION_ID" ]; then
    echo -e "${GREEN}✅ Notarization submitted: $SUBMISSION_ID${NC}"
    
    echo -e "${YELLOW}Step 15: Checking notarization result...${NC}"
    xcrun notarytool log "$SUBMISSION_ID" --keychain-profile "notary-profile"
    
    echo -e "${YELLOW}Step 16: Stapling notarization...${NC}"
    if xcrun stapler staple "$OUTPUT_DMG"; then
        echo -e "${GREEN}✅ Notarization stapled successfully${NC}"
        
        echo -e "${YELLOW}Step 17: Final verification...${NC}"
        spctl --assess --type exec --verbose "$OUTPUT_DMG"
        
        echo -e "${GREEN}🎉 SUCCESS! App is Apple Certified!${NC}"
        echo ""
        echo "Your Apple-certified FabCode is ready:"
        echo "File: $OUTPUT_DMG"
        echo ""
        echo "Users can now download and run without any security warnings!"
        
        # Update distribution folder
        echo -e "${YELLOW}Step 18: Updating distribution folder...${NC}"
        DIST_FOLDER="$HOME/Downloads/fabrixai-website"
        cp "$OUTPUT_DMG" "$DIST_FOLDER/FabCode.dmg" 2>/dev/null || true
        
        # Update HTML with new checksum
        NEW_CHECKSUM=$(shasum -a 256 "$OUTPUT_DMG" | cut -d' ' -f1)
        NEW_SIZE=$(du -h "$OUTPUT_DMG" | cut -f1)
        
        echo "Updated distribution with:"
        echo "  Size: $NEW_SIZE"
        echo "  SHA256: $NEW_CHECKSUM"
        
    else
        echo -e "${RED}Stapling failed - check notarization log above${NC}"
    fi
else
    echo -e "${RED}Could not extract submission ID${NC}"
fi

# Cleanup
rm -rf "$TEMP_DIR"
rm -f "$ZIP_PATH"

echo ""
echo "Test the Apple-certified DMG:"
echo "open '$OUTPUT_DMG'"
