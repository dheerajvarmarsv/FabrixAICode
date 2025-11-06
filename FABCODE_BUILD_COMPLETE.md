# FabCode Complete Build Guide

## Overview

This guide covers building **FabCode** with the bundled **Fabaio** extension for all platforms. The build process ensures consistent branding and functionality across Windows, macOS, and Linux.

## What's Included

### FabCode App
- **Application Name**: FabCode
- **Binary Name**: fabcode
- **Branding**: Custom FabCode branding (replaces VS Code branding)
- **Icons**: fabcoder.png/svg for app icons
- **Data Folder**: `.fabcode` (separate from VS Code/VSCodium)
- **Telemetry**: Disabled
- **Auto-updates**: Disabled

### Fabaio Extension (Bundled)
- **Extension Name**: Fabaio (rebranded from Roo Code)
- **Default API Provider**: LiteLLM
- **Logo**: Fabaio branding throughout
- **Welcome Screen**: Custom Fabaio welcome
- **Dashboard**: Fabaio-branded dashboard and modes

## Build Architecture

```
FabCode Build Process
├── 1. Apply Fabaio Extension Branding
│   └── scripts/brand_fabaio_extension.sh
│       ├── Updates extension display name to "Fabaio"
│       ├── Sets LiteLLM as default provider
│       ├── Customizes welcome screen
│       └── Updates all localization files
│
├── 2. Apply FabCode App Branding  
│   └── scripts/apply_fabcode_product_branding.sh
│       ├── Updates product.json with FabCode branding
│       ├── Sets application name, bundle ID
│       ├── Configures data folder location
│       └── Disables telemetry and updates
│
├── 3. Build Platform-Specific App
│   ├── Windows: scripts/rebrand-build-windows.sh
│   ├── macOS: scripts/rebrand-build-macos.sh
│   └── Linux: scripts/build_linux_*.sh
│
└── 4. Package with Bundled Extension
    ├── Windows: scripts/package_windows_app.sh
    ├── macOS: scripts/package_macos_app.sh
    └── Linux: scripts/package_linux_app.sh
```

## Prerequisites

### All Platforms
- **Node.js** 20.x or later
- **pnpm** (will be auto-installed via corepack)
- **Git**
- **Python 3**

### Windows (Git Bash Required)
- **Git Bash** (from Git for Windows)
- **Visual Studio Build Tools** or **Visual Studio 2022** with C++ workload
- **Node.js** native modules support

### macOS
- **Xcode Command Line Tools**: `xcode-select --install`
- **Homebrew** (optional, for dependencies)

### Linux
- **Build essentials**: `build-essential`, `libx11-dev`, `libxkbfile-dev`
- **Additional libs**: `libsecret-1-dev`, `fakeroot`, `rpm`

## Build Commands

### Windows Build

```bash
# Full build from scratch (recommended first time)
./scripts/package_windows_app.sh --arch x64

# Build for ARM64
./scripts/package_windows_app.sh --arch arm64

# Quick rebuild (skip extension bundling)
./scripts/package_windows_app.sh --arch x64 --skip-bundle

# Package only (if build exists)
./scripts/package_windows_app.sh --arch x64 --skip-build --skip-rebrand
```

**Output**: `dist/windows/FabCode-Setup-x64-*.exe` and `FabCode-UserSetup-x64-*.exe`

### macOS Build

```bash
# Full build for ARM64 (Apple Silicon)
scripts/rebrand-build-macos.sh

# Package into DMG with Fabaio extension
scripts/package_macos_app.sh

# Sign and notarize (requires Apple Developer credentials)
./scripts/deep_sign_app.sh
```

**Output**: `dist/macos/FabCode-<version>-arm64.dmg`

### Linux Build

```bash
# Build for x64
scripts/build_linux_local.sh x64

# Build for ARM64
scripts/build_linux_local.sh arm64
```

**Output**: `dist/linux/FabCode-linux-{arch}-*.{deb,rpm,tar.gz}`

## What Gets Applied During Build

### 1. Fabaio Extension Branding (`brand_fabaio_extension.sh`)

**Changes made to `roo-code/` extension:**

- ✅ Display name: "Fabaio"
- ✅ Description: "AI-powered coding assistant with LiteLLM integration"
- ✅ Default API provider: `litellm`
- ✅ Welcome screen: Custom Fabaio greeting
- ✅ Logo: Fabaio branding (using fabcoder.png/svg)
- ✅ All localization files updated
- ✅ Output channel renamed to "Fabaio"

**Files modified:**
```
roo-code/src/package.nls.json          → Localized display names
roo-code/src/package.nls.*.json        → All language localizations
roo-code/src/shared/package.ts         → Output channel name
roo-code/webview-ui/src/components/welcome/RooHero.tsx → Welcome hero
roo-code/webview-ui/src/i18n/locales/*/welcome.json    → Welcome text
roo-code/webview-ui/src/context/ExtensionStateContext.tsx → Default provider
```

### 2. FabCode App Branding (`apply_fabcode_product_branding.sh`)

**Changes made to `vscodium/vscode/product.json`:**

```json
{
  "nameShort": "FabCode",
  "nameLong": "FabCode",
  "applicationName": "fabcode",
  "dataFolderName": ".fabcode",
  "darwinBundleIdentifier": "com.fabcode",
  "win32AppUserModelId": "FabCode.FabCode",
  "urlProtocol": "fabcode",
  "enableTelemetry": false,
  "extensionsGallery": {
    "serviceUrl": "https://open-vsx.org/vscode/gallery",
    ...
  }
}
```

**What this means:**
- App shows "FabCode" instead of "VS Code" or "VSCodium"
- Settings stored in `~/.fabcode/` (not mixed with VS Code)
- No telemetry or tracking
- Uses Open VSX for extensions (not Microsoft marketplace)
- Custom URL protocol: `fabcode://`

### 3. Icon Updates

All app icons updated to use `fabcoder.png`:

**Windows:**
```bash
scripts/update_app_icons_windows.sh
```
- Converts fabcoder.png → .ico for Windows
- Updates all icon sizes in vscodium/src/

**macOS:**
```bash
scripts/update_app_icons_macos.sh
```
- Converts fabcoder.png → .icns for macOS
- Updates FabCode.app icon

## Build Output Structure

```
dist/
├── windows/
│   ├── FabCode-Setup-x64-<version>-<timestamp>.exe          # System installer
│   ├── FabCode-UserSetup-x64-<version>-<timestamp>.exe      # User installer
│   └── FabCode-win32-x64-<version>-<timestamp>.zip          # Portable
├── macos/
│   ├── FabCode-<version>-arm64.dmg                          # Unsigned DMG
│   └── dmg-staging/                                          # Staging area
└── linux/
    ├── FabCode-linux-x64-<timestamp>.deb                     # Debian package
    ├── FabCode-linux-x64-<timestamp>.rpm                     # RPM package
    └── FabCode-linux-x64-<timestamp>.tar.gz                  # Tarball
```

## Verifying the Build

### Check Fabaio Branding

1. **Launch FabCode**
2. **Check Extension**:
   - Open Extensions sidebar (Ctrl/Cmd+Shift+X)
   - Look for "Fabaio" (not "Roo Code")
   - Should show "Fabaio" as the display name
3. **Check Welcome Screen**:
   - Close all tabs to see welcome
   - Should say "Welcome to Fabaio"
4. **Check API Provider**:
   - Open Fabaio settings
   - Default provider should be "LiteLLM"

### Check FabCode App Branding

1. **Window Title**: Should say "FabCode" (not VS Code/VSCodium)
2. **About Dialog**: Help → About → Should show "FabCode"
3. **Data Folder**:
   - Windows: `%APPDATA%\.fabcode\`
   - macOS: `~/.fabcode/`
   - Linux: `~/.fabcode/`
4. **App Icon**: Should show fabcoder icon

## Troubleshooting

### Windows: Build Fails with "pnpm not found"

```bash
# Enable pnpm via corepack
corepack enable pnpm
corepack prepare pnpm@latest --activate
```

### Windows: "node-gyp" errors

Install Visual Studio Build Tools:
```powershell
# Run in elevated PowerShell
winget install Microsoft.VisualStudio.2022.BuildTools
```

### macOS: Code signing fails

Make sure you have:
1. Apple Developer account
2. Developer ID Application certificate installed
3. Keychain profile configured

```bash
# Check certificates
security find-identity -v -p codesigning

# Setup notarization profile
xcrun notarytool store-credentials --apple-id "your@email.com"
```

### Extension shows "Roo Code" instead of "Fabaio"

The branding script needs to run before packaging:
```bash
# Apply branding manually
./scripts/brand_fabaio_extension.sh

# Then rebuild extension
cd roo-code
pnpm install
pnpm vsix
```

### App still shows "VS Code" branding

Product branding needs to be applied:
```bash
# Apply FabCode branding manually
./scripts/apply_fabcode_product_branding.sh

# Then rebuild
cd vscodium
./build.sh
```

## Clean Rebuild

To start completely fresh:

```bash
# Clean everything
rm -rf vscodium/vscode/
rm -rf vscodium/VSCode-*
rm -rf roo-code/node_modules
rm -rf roo-code/dist
rm -rf roo-code/bin

# Rebuild from scratch
./scripts/package_windows_app.sh --arch x64  # Windows
# OR
./scripts/rebrand-build-macos.sh             # macOS
./scripts/package_macos_app.sh
```

## Summary of Key Changes

| Component | Change | Script |
|-----------|--------|--------|
| Extension Name | Roo Code → Fabaio | `brand_fabaio_extension.sh` |
| Default Provider | None → LiteLLM | `brand_fabaio_extension.sh` |
| App Name | VS Code → FabCode | `apply_fabcode_product_branding.sh` |
| App Icon | Default → fabcoder.png | `update_app_icons_*.sh` |
| Data Folder | `.vscode` → `.fabcode` | `apply_fabcode_product_branding.sh` |
| Telemetry | Enabled → Disabled | `apply_fabcode_product_branding.sh` |
| Extension Gallery | MS Marketplace → Open VSX | `apply_fabcode_product_branding.sh` |

## Next Steps

After building:

1. **Test the application** thoroughly on each platform
2. **Verify Fabaio extension** loads and works correctly
3. **Check LiteLLM integration** is functional
4. **Sign and notarize** (macOS/Windows for distribution)
5. **Create installers** (Windows MSI, macOS PKG if needed)
6. **Distribute** to users

## Support

For issues or questions:
- Check existing scripts in `scripts/` directory
- Review build logs for specific errors
- Ensure all prerequisites are installed
- Try a clean rebuild if issues persist

