# FabCode Build Summary

Complete build workflows for macOS and Windows versions of FabCode with full rebranding and the Fabaio extension.

## Quick Start

### macOS Build

```bash
# Full production build
./BUILD_MACOS_FABCODE.sh
```

**Output:** `FabCode-Signed.dmg` (notarized and stapled)

### Windows Build

```bash
# Full production build (run in Git Bash on Windows)
./BUILD_WINDOWS_FABCODE.sh --arch x64
```

**Output:** `dist/windows/FabCode-Setup-x64-{version}-{timestamp}.exe`

## Build Comparison

| Feature | macOS | Windows |
|---------|-------|---------|
| **Rebranding** | ✅ FabCode | ✅ FabCode |
| **Icon** | ✅ fabcoder.png | ✅ fabcoder.png |
| **Extension** | ✅ Fabaio (pre-installed) | ✅ Fabaio (pre-installed) |
| **Binary Name** | `fabcode` | `fabcode.exe` |
| **Output Format** | `.dmg` (disk image) | `.exe` (installer) |
| **Code Signing** | ✅ Deep signed + notarized | ⚠️ Manual (certificate required) |
| **Build Time (first)** | 30-60 minutes | 30-60 minutes |
| **Build Time (incremental)** | 5-10 minutes | 5-10 minutes |

## Detailed Workflows

### macOS Production Workflow

```bash
# Step 1: Update app icons (fabrixaiapp.ico → code.icns)
./scripts/update_app_icons_macos.sh

# Step 2: Rebrand and build (FabCode, not VSCodium)
./scripts/rebrand-build-macos.sh

# Step 3: Package DMG and bundle Fabaio extension
./scripts/package_macos_app.sh

# Step 4: Sign and notarize for distribution
./scripts/deep_sign_app.sh
```

**Output:** `FabCode-Signed.dmg`

### Windows Production Workflow

```bash
# Step 1: Update app icons (fabcoder.png → code.ico)
./scripts/update_app_icons_windows.sh

# Step 2: Rebrand and build (FabCode, not VSCodium)
./scripts/rebrand-build-windows.sh --arch x64

# Step 3: Package installer and bundle Fabaio extension
./scripts/package_windows_app.sh --arch x64
```

**Output:** `dist/windows/FabCode-Setup-x64-*.exe`

## All-in-One Build Scripts

For convenience, use these wrapper scripts:

### macOS

```bash
./BUILD_MACOS_FABCODE.sh
```

Automatically runs all 4 steps and produces a signed, notarized DMG.

### Windows

```bash
./BUILD_WINDOWS_FABCODE.sh --arch x64
```

Automatically runs all 3 steps and produces Windows installers.

## Directory Structure

```
FabrixAICode/
├── icons/
│   ├── fabcoder.png          # Main app icon (PNG)
│   ├── fabcoder.svg          # App icon (SVG)
│   └── fabrixaiapp.ico       # App icon (ICO, macOS source)
│
├── scripts/
│   ├── update_app_icons_macos.sh      # Convert ICO to ICNS
│   ├── update_app_icons_windows.sh    # Convert PNG to ICO
│   ├── rebrand-build-macos.sh         # Build macOS FabCode
│   ├── rebrand-build-windows.sh       # Build Windows FabCode
│   ├── package_macos_app.sh           # Create DMG + bundle extension
│   ├── package_windows_app.sh         # Create EXE + bundle extension
│   └── deep_sign_app.sh               # Sign + notarize macOS app
│
├── BUILD_MACOS_FABCODE.sh             # All-in-one macOS build
├── BUILD_WINDOWS_FABCODE.sh           # All-in-one Windows build
│
├── roo-code/                          # Fabaio extension source
├── vscodium/                          # VSCodium/VSCode source
│
├── dist/
│   ├── macos/
│   │   └── FabCode-{version}-arm64.dmg
│   └── windows/
│       ├── FabCode-Setup-x64-*.exe
│       └── FabCode-UserSetup-x64-*.exe
│
└── FabCode-Signed.dmg                 # Final macOS output
```

## Environment Variables

Both platforms use the same branding configuration:

```bash
export APP_NAME="FabCode"              # Display name
export BINARY_NAME="fabcode"           # Executable name
export ORG_NAME="FabCode"              # Organization
export ASSETS_REPOSITORY="FabrixAI/fabcode"
export GH_REPO_PATH="FabrixAI/fabcode"
```

Set these before building to customize branding.

## Build Verification Checklist

After building on either platform, verify:

- [ ] Application name shows "FabCode" (not VSCodium)
- [ ] Application icon matches fabcoder.png design
- [ ] Binary is named `fabcode` (macOS) or `fabcode.exe` (Windows)
- [ ] Fabaio extension is pre-installed
- [ ] Extension icon uses fabcoder.png
- [ ] About dialog shows "FabCode" branding
- [ ] Extension is functional (can open AI chat, execute commands)

## Platform-Specific Notes

### macOS

- **Architecture:** arm64 (Apple Silicon) or x64 (Intel)
- **Requires:** Xcode Command Line Tools
- **Signing:** Requires Apple Developer ID certificate
- **Notarization:** Requires Apple Developer account
- **Output:** Single `.dmg` file with Applications link

### Windows

- **Architecture:** x64 (Intel/AMD) or arm64 (ARM)
- **Requires:** Visual Studio Build Tools, Node.js, Python
- **Signing:** Optional, requires Windows code signing certificate
- **Output:** Two `.exe` files (System and User installers)
- **Run via:** Git Bash (MINGW/MSYS environment)

## Common Issues

### macOS

**Problem:** "Command Line Tools not found"
```bash
xcode-select --install
```

**Problem:** "Notarization failed"
- Verify Apple ID credentials
- Check NOTARY_PROFILE in Keychain Access
- Ensure app is deeply signed

### Windows

**Problem:** "node-gyp rebuild failed"
- Install Visual Studio Build Tools
- Install Python 3
- Set Python path: `npm config set python /c/Python311/python.exe`

**Problem:** "VSIX not found"
```bash
cd roo-code
pnpm install
pnpm vsix
cd ..
```

## Clean Builds

### macOS

```bash
rm -rf vscodium/vscode
rm -rf vscodium/VSCode-darwin-*
./BUILD_MACOS_FABCODE.sh
```

### Windows

```bash
rm -rf vscodium/vscode
rm -rf vscodium/VSCode-win32-*
./BUILD_WINDOWS_FABCODE.sh --arch x64 --clean
```

## Incremental Builds

If you've already built once and only need to re-package:

### macOS

```bash
# Only re-package and sign (skip build)
./scripts/package_macos_app.sh
./scripts/deep_sign_app.sh
```

### Windows

```bash
# Only re-package (skip build and rebrand)
./scripts/package_windows_app.sh --arch x64 --skip-rebrand --skip-build
```

## Documentation

- **macOS:** See Apple's code signing and notarization docs
- **Windows:** `WINDOWS_BUILD_GUIDE.md` (detailed troubleshooting)
- **General:** `README.md` in each script directory

## Distribution

### macOS

✅ **Signed DMG** is ready for distribution:
- Stapled notarization ticket
- Works on macOS 10.15+
- No Gatekeeper warnings

### Windows

⚠️ **Unsigned EXE** will show SmartScreen warning:
- Recommend: Get code signing certificate
- Alternative: Instruct users to bypass warning
- Enterprise: Deploy via group policy

## Next Steps

1. **Test the installers** on clean machines
2. **Document installation** for end users
3. **Set up CI/CD** for automated builds
4. **Code sign Windows** installers (production)
5. **Create update mechanism** for both platforms

## Support

For build issues:

1. Check platform-specific documentation
2. Review error messages carefully
3. Try a clean build
4. Verify prerequisites are properly installed
5. Check that git submodules are initialized

## Version Control

When committing:

```bash
# Don't commit build artifacts
git add scripts/ icons/ *.sh *.md
git commit -m "Update FabCode build system"

# Build artifacts are in .gitignore:
# - vscodium/vscode/
# - vscodium/VSCode-*/
# - dist/
```

---

**Both platforms produce functionally identical applications** with:
- ✅ Full FabCode rebranding
- ✅ fabcoder.png icon throughout
- ✅ Pre-installed Fabaio extension
- ✅ Production-ready packaging

