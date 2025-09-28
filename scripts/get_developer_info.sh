#!/bin/bash

echo "=== FabrixAICode - Apple Developer Information Helper ==="
echo ""

echo "🔍 Finding your Apple Developer details..."
echo ""

echo "1. TEAM ID:"
echo "   Go to: https://developer.apple.com/account/"
echo "   Look under 'Membership Details' for your 10-character Team ID"
echo ""

echo "2. CURRENT CERTIFICATES:"
security find-identity -p codesigning -v
echo ""

echo "3. NEEDED CERTIFICATE:"
DEVELOPER_ID=$(security find-identity -p codesigning -v | grep "Developer ID Application")
if [ -z "$DEVELOPER_ID" ]; then
    echo "   ❌ You need to create a 'Developer ID Application' certificate"
    echo "   📋 Steps:"
    echo "      - Go to: https://developer.apple.com/account/resources/certificates/list"
    echo "      - Click '+' to add certificate"
    echo "      - Select 'Developer ID Application'"
    echo "      - Upload a Certificate Signing Request (CSR)"
    echo "      - Download and install the certificate"
    echo ""
    echo "   📝 To create CSR:"
    echo "      - Open Keychain Access"
    echo "      - Keychain Access → Certificate Assistant → Request a Certificate From a CA..."
    echo "      - Save to disk"
else
    echo "   ✅ Found: $DEVELOPER_ID"
    echo "   📋 Use this exact text in your signing script:"
    echo "   IDENTITY=\"$DEVELOPER_ID\""
fi

echo ""
echo "4. APP-SPECIFIC PASSWORD:"
echo "   Create at: https://appleid.apple.com/account/manage"
echo "   Security → App-Specific Passwords → Generate Password"
echo "   Label: 'FabrixAICode Notarization'"
echo ""

echo "5. CURRENT BUNDLE ID:"
BUNDLE_ID=$(defaults read "$(pwd)/vscodium/VSCode-darwin-arm64/FabrixAICode.app/Contents/Info" CFBundleIdentifier 2>/dev/null)
if [ $? -eq 0 ]; then
    echo "   Current: $BUNDLE_ID"
    if [ "$BUNDLE_ID" = "com.vscodium" ]; then
        echo "   💡 Consider changing to: com.yourdomain.fabrixaicode"
    fi
else
    echo "   Could not read bundle ID from app"
fi

echo ""
echo "📋 NEXT STEPS:"
echo "1. Get your Team ID from the Apple Developer portal"
echo "2. Create the 'Developer ID Application' certificate if missing"
echo "3. Create an app-specific password"
echo "4. Edit scripts/sign_and_notarize.sh with your details"
echo "5. Run: ./scripts/sign_and_notarize.sh"
