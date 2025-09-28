# Apple Developer Certificate Setup Guide for FabrixAICode

## Current Status
- ✅ App Location: `vscodium/VSCode-darwin-arm64/FabrixAICode.app`
- ⚠️  Bundle ID: `com.vscodium` (consider changing to your own)
- ❌ Needs "Developer ID Application" certificate
- ❌ Not yet signed for distribution

## Step-by-Step Process

### 1. Check Current Certificate Status

First, run the check script to see what you currently have:

```bash
chmod +x scripts/check_certificates.sh
./scripts/check_certificates.sh
```

### 2. Get the "Developer ID Application" Certificate

You currently have an "Apple Development" certificate, but you need a "Developer ID Application" certificate for distribution outside the App Store.

**Important:** Only the Account Holder can create this certificate!

#### A. Generate Certificate Signing Request (CSR)
1. Open **Keychain Access** on your Mac
2. Go to **Keychain Access** → **Certificate Assistant** → **Request a Certificate From a Certificate Authority...**
3. Enter your email address and name
4. Select **"Saved to disk"**
5. Click **Continue** and save the `.certSigningRequest` file

#### B. Create Certificate in Developer Portal
1. Go to [Apple Developer Portal](https://developer.apple.com/account/resources/certificates/list)
2. Click the **"+"** button to add a new certificate
3. Select **"Developer ID Application"** under "Production"
4. Upload your `.certSigningRequest` file
5. Download the generated certificate (`.cer` file)
6. Double-click the downloaded certificate to install it in Keychain

#### C. Verify Installation
Run this command to verify the certificate is installed:
```bash
security find-identity -p codesigning -v | grep "Developer ID Application"
```

You should see something like:
```
1) ABC123DEF4 "Developer ID Application: Your Name (TEAMID)"
```

### 3. Configure the Signing Script

Edit the file `scripts/sign_and_notarize.sh` and update these variables:

```bash
# Replace these with your actual values:
IDENTITY="Developer ID Application: Your Name (TEAMID)"  # Exact text from step 2C
APPLE_ID="your@email.com"                               # Your Apple ID
TEAM_ID="TEAMID"                                        # Your 10-character Team ID
APP_SPECIFIC_PASSWORD="your-app-specific-password"      # See step 4
```

### 4. Create App-Specific Password

1. Go to [Apple ID Account Management](https://appleid.apple.com/account/manage)
2. Sign in with your Apple ID
3. In the **Security** section, under **App-Specific Passwords**, click **Generate Password**
4. Enter a label like "FabrixAICode Notarization"
5. Copy the generated password and use it in the script

### 5. Optional: Change Bundle Identifier

Consider changing your bundle ID from `com.vscodium` to something unique like `com.yourdomain.fabrixaicode`:

```bash
# Edit the Info.plist file
nano vscodium/VSCode-darwin-arm64/FabrixAICode.app/Contents/Info.plist
```

Find this line:
```xml
<key>CFBundleIdentifier</key>
<string>com.vscodium</string>
```

Change it to:
```xml
<key>CFBundleIdentifier</key>
<string>com.yourdomain.fabrixaicode</string>
```

### 6. Run the Signing and Notarization Process

```bash
chmod +x scripts/sign_and_notarize.sh
./scripts/sign_and_notarize.sh
```

This script will:
- ✅ Create necessary entitlements
- ✅ Sign all frameworks and helpers
- ✅ Sign the main application
- ✅ Verify the signature
- ✅ Submit for notarization
- ✅ Staple the notarization
- ✅ Perform final verification

### 7. What You Need to Provide

Before running the script, you need:

1. **Team ID**: Find this in your [Apple Developer Account](https://developer.apple.com/account/) under "Membership Details"
2. **Apple ID**: The email you use for your Apple Developer account
3. **App-Specific Password**: Created in step 4
4. **Exact Certificate Name**: From the output of step 2C

## Troubleshooting

### Common Issues:

1. **"No Developer ID Application certificate found"**
   - Make sure you're the Account Holder (only they can create this certificate)
   - Verify the certificate is installed in your login keychain

2. **"Invalid credentials"**
   - Double-check your Apple ID and app-specific password
   - Make sure you're using an app-specific password, not your regular Apple ID password

3. **"Bundle ID already exists"**
   - Consider changing your bundle identifier to something unique

### Getting Help:

If you encounter issues:
1. Run `./scripts/check_certificates.sh` to verify your setup
2. Check the exact error messages
3. Verify all credentials are correct

## Files Created:

- ✅ `scripts/check_certificates.sh` - Check your current certificate status
- ✅ `scripts/sign_and_notarize.sh` - Complete signing and notarization process

Both scripts are ready to use once you have the proper certificate installed!
