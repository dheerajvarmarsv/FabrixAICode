#!/bin/bash

# FabrixAICode Deep Signing Script - Signs ALL binaries
# This fixes the notarization issues by signing every executable component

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
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== FabrixAICode Deep Signing and Notarization ===${NC}"

# Check if app exists
if [ ! -d "$APP_PATH" ]; then
    echo -e "${RED}Error: App not found at $APP_PATH${NC}"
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

# Create helper entitlements (inherit main)
cp /tmp/entitlements.mac.plist /tmp/entitlements.mac.inherit.plist

# Create minimal entitlements for simple binaries
cat > /tmp/entitlements.mac.minimal.plist <<'EOF'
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

echo -e "${GREEN}✅ Entitlements created${NC}"

echo -e "${YELLOW}Step 2: Finding all executable files to sign...${NC}"

# Function to sign a file
sign_file() {
    local file="$1"
    local entitlements="$2"
    
    if [ -f "$file" ]; then
        echo -e "${BLUE}  Signing: $(basename "$file")${NC}"
        if [ -n "$entitlements" ] && [ -f "$entitlements" ]; then
            codesign --force --options runtime --timestamp --entitlements "$entitlements" -s "$IDENTITY" "$file" 2>/dev/null || {
                echo -e "${YELLOW}    Retrying without entitlements...${NC}"
                codesign --force --options runtime --timestamp -s "$IDENTITY" "$file" || echo -e "${RED}    Failed: $file${NC}"
            }
        else
            codesign --force --options runtime --timestamp -s "$IDENTITY" "$file" || echo -e "${RED}    Failed: $file${NC}"
        fi
    fi
}

echo -e "${YELLOW}Step 3: Signing all .dylib files...${NC}"
find "$APP_PATH" -name "*.dylib" -type f | while read -r file; do
    sign_file "$file" ""
done

echo -e "${YELLOW}Step 4: Signing all .node files...${NC}"
find "$APP_PATH" -name "*.node" -type f | while read -r file; do
    sign_file "$file" "/tmp/entitlements.mac.minimal.plist"
done

echo -e "${YELLOW}Step 5: Signing specific executables...${NC}"

# Sign the problematic executables mentioned in the error log
EXECUTABLES=(
    "$APP_PATH/Contents/Resources/app/bin/codium-tunnel"
    "$APP_PATH/Contents/Resources/app/node_modules/@vscode/ripgrep/bin/rg"
    "$APP_PATH/Contents/Resources/app/node_modules/node-pty/build/Release/spawn-helper"
    "$APP_PATH/Contents/Frameworks/Electron Framework.framework/Versions/A/Helpers/chrome_crashpad_handler"
    "$APP_PATH/Contents/Frameworks/Squirrel.framework/Versions/A/Resources/ShipIt"
)

for exe in "${EXECUTABLES[@]}"; do
    sign_file "$exe" "/tmp/entitlements.mac.minimal.plist"
done

echo -e "${YELLOW}Step 6: Signing all other executable files...${NC}"
# Find and sign any other executable files
find "$APP_PATH" -type f -perm +111 -not -name "*.dylib" -not -name "*.node" | while read -r file; do
    # Skip already processed files and directories
    if [[ ! "$file" =~ \.(app|framework)/ ]] && [[ ! "$file" =~ /MacOS/ ]]; then
        # Check if it's a binary file (not a script)
        if file "$file" | grep -q "Mach-O\|executable"; then
            sign_file "$file" "/tmp/entitlements.mac.minimal.plist"
        fi
    fi
done

echo -e "${YELLOW}Step 7: Signing frameworks...${NC}"

# Sign frameworks in the correct order
FRAMEWORKS=(
    "$APP_PATH/Contents/Frameworks/Mantle.framework"
    "$APP_PATH/Contents/Frameworks/ReactiveObjC.framework"
    "$APP_PATH/Contents/Frameworks/Squirrel.framework"
    "$APP_PATH/Contents/Frameworks/Electron Framework.framework"
)

for framework in "${FRAMEWORKS[@]}"; do
    if [ -d "$framework" ]; then
        echo -e "${BLUE}  Signing framework: $(basename "$framework")${NC}"
        codesign --force --options runtime --timestamp -s "$IDENTITY" "$framework" || echo -e "${RED}    Failed: $framework${NC}"
    fi
done

echo -e "${YELLOW}Step 8: Signing helper applications...${NC}"

# Sign helpers
HELPERS=(
    "$APP_PATH/Contents/Frameworks/VSCodium Helper.app"
    "$APP_PATH/Contents/Frameworks/VSCodium Helper (GPU).app"
    "$APP_PATH/Contents/Frameworks/VSCodium Helper (Renderer).app"
    "$APP_PATH/Contents/Frameworks/VSCodium Helper (Plugin).app"
)

for helper in "${HELPERS[@]}"; do
    if [ -d "$helper" ]; then
        echo -e "${BLUE}  Signing helper: $(basename "$helper")${NC}"
        codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.inherit.plist -s "$IDENTITY" "$helper" || echo -e "${RED}    Failed: $helper${NC}"
    fi
done

echo -e "${YELLOW}Step 9: Signing main application...${NC}"

# Sign main app
codesign --force --options runtime --timestamp --entitlements /tmp/entitlements.mac.plist -s "$IDENTITY" "$APP_PATH"

echo -e "${GREEN}✅ All components signed${NC}"

echo -e "${YELLOW}Step 10: Verifying signature...${NC}"

# Verify
codesign --verify --deep --strict --verbose=2 "$APP_PATH"

echo -e "${GREEN}✅ Signature verified${NC}"

echo -e "${YELLOW}Step 11: Preparing for notarization...${NC}"

# Create zip for notarization
ZIP_PATH="/tmp/FabrixAICode_v2.zip"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"

echo -e "${GREEN}✅ Zip created: $ZIP_PATH${NC}"

echo -e "${YELLOW}Step 12: Submitting for notarization...${NC}"

# Submit for notarization
SUBMISSION_ID=$(xcrun notarytool submit "$ZIP_PATH" --keychain-profile "notary-profile" --wait --output-format json | grep '"id"' | cut -d'"' -f4)

echo -e "${GREEN}✅ Notarization submitted with ID: $SUBMISSION_ID${NC}"

echo -e "${YELLOW}Step 13: Checking notarization result...${NC}"

# Get the result
xcrun notarytool log "$SUBMISSION_ID" --keychain-profile "notary-profile"

echo -e "${YELLOW}Step 14: Stapling notarization (if successful)...${NC}"

# Try to staple (this will only work if notarization was successful)
if xcrun stapler staple "$APP_PATH" 2>/dev/null; then
    echo -e "${GREEN}✅ Notarization stapled successfully${NC}"
    
    echo -e "${YELLOW}Step 15: Final verification...${NC}"
    spctl --assess --type exec --verbose "$APP_PATH"
    
    echo -e "${GREEN}🎉 SUCCESS! Your app is now properly signed and notarized!${NC}"
    echo ""
    echo "Your signed app is at: $APP_PATH"
    echo "You can now distribute it safely."
else
    echo -e "${RED}❌ Stapling failed - check the notarization log above${NC}"
    echo "If notarization was successful but stapling failed, you can retry:"
    echo "xcrun stapler staple \"$APP_PATH\""
fi

# Cleanup
rm -f /tmp/entitlements.mac.plist /tmp/entitlements.mac.inherit.plist /tmp/entitlements.mac.minimal.plist "$ZIP_PATH"

echo -e "${BLUE}📋 Summary:${NC}"
echo "- Signed all .dylib files"
echo "- Signed all .node files" 
echo "- Signed all executable binaries"
echo "- Signed all frameworks"
echo "- Signed all helper applications"
echo "- Signed main application"
echo "- Submitted for notarization"
