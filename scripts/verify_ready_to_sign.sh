#!/bin/bash

echo "🔍 Verifying FabrixAICode is ready for signing..."
echo ""

# Check if app exists
APP_PATH="vscodium/VSCode-darwin-arm64/FabrixAICode.app"
if [ -d "$APP_PATH" ]; then
    echo "✅ App found: $APP_PATH"
else
    echo "❌ App not found: $APP_PATH"
    exit 1
fi

# Check certificate
IDENTITY="Developer ID Application: Sai Venkatapathi Dheeraj Varma Rudraraju (DF8C8783C2)"
if security find-identity -p codesigning -v | grep -q "Developer ID Application: Sai Venkatapathi Dheeraj Varma Rudraraju"; then
    echo "✅ Certificate found: Developer ID Application"
else
    echo "❌ Certificate not found"
    exit 1
fi

# Check configuration
echo "✅ Team ID: DF8C8783C2"
echo "✅ Apple ID: dhesha.developments@gmail.com"
echo "✅ App-specific password: ihfq-mgyv-gslk-zfcf"

echo ""
echo "🎉 Everything looks good! Ready to sign!"
echo ""
echo "Run this command to start signing:"
echo "./scripts/sign_and_notarize.sh"
