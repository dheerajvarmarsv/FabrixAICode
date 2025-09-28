#!/bin/bash

echo "=== Checking Current Certificate Status ==="
echo ""
echo "Current app signature:"
codesign -dv --verbose=4 vscodium/VSCode-darwin-arm64/FabrixAICode.app

echo ""
echo "=== Available Code Signing Identities ==="
security find-identity -p codesigning -v

echo ""
echo "=== Checking for Developer ID Application Certificate ==="
DEVELOPER_ID=$(security find-identity -p codesigning -v | grep "Developer ID Application")
if [ -z "$DEVELOPER_ID" ]; then
    echo "❌ No 'Developer ID Application' certificate found!"
    echo "You need to create one from your Apple Developer account."
else
    echo "✅ Found Developer ID Application certificate:"
    echo "$DEVELOPER_ID"
fi

echo ""
echo "=== Bundle Identifier ==="
echo "Current bundle ID: com.vscodium"
echo "Consider changing to something like: com.yourdomain.fabrixaicode"
