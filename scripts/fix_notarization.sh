#!/bin/bash

# Quick Notarization Fix Script
# The signing worked perfectly, now we just need to submit properly

set -e

# Configuration
APP_PATH="vscodium/VSCode-darwin-arm64/FabrixAICode.app"
ZIP_PATH="/tmp/FabrixAICode_v2.zip"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

echo -e "${GREEN}=== FabrixAICode Notarization (Fixed) ===${NC}"

echo -e "${YELLOW}Step 1: Creating fresh zip...${NC}"
rm -f "$ZIP_PATH"
ditto -c -k --keepParent "$APP_PATH" "$ZIP_PATH"
echo -e "${GREEN}✅ Fresh zip created${NC}"

echo -e "${YELLOW}Step 2: Submitting for notarization...${NC}"

# Submit and capture the full output
SUBMISSION_OUTPUT=$(xcrun notarytool submit "$ZIP_PATH" --keychain-profile "notary-profile" --wait 2>&1)
echo "$SUBMISSION_OUTPUT"

# Extract submission ID from the output
SUBMISSION_ID=$(echo "$SUBMISSION_OUTPUT" | grep -E "id: [a-f0-9-]{36}" | head -1 | awk '{print $2}')

if [ -z "$SUBMISSION_ID" ]; then
    echo -e "${RED}Could not extract submission ID. Let's check manually...${NC}"
    echo -e "${YELLOW}Checking recent submissions:${NC}"
    xcrun notarytool history --keychain-profile "notary-profile" --limit 3
    echo ""
    echo "Please find the most recent submission ID and run:"
    echo "xcrun notarytool log YOUR_SUBMISSION_ID --keychain-profile \"notary-profile\""
    exit 1
fi

echo -e "${GREEN}✅ Submission ID: $SUBMISSION_ID${NC}"

echo -e "${YELLOW}Step 3: Getting detailed log...${NC}"
xcrun notarytool log "$SUBMISSION_ID" --keychain-profile "notary-profile"

echo -e "${YELLOW}Step 4: Attempting to staple...${NC}"
if xcrun stapler staple "$APP_PATH"; then
    echo -e "${GREEN}✅ Successfully stapled!${NC}"
    
    echo -e "${YELLOW}Step 5: Final verification...${NC}"
    spctl --assess --type exec --verbose "$APP_PATH"
    
    echo -e "${GREEN}🎉 SUCCESS! Your app is fully signed and notarized!${NC}"
else
    echo -e "${RED}Stapling failed. Check the log above for notarization status.${NC}"
fi

# Cleanup
rm -f "$ZIP_PATH"
