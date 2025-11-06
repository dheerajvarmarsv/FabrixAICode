# FabCode Windows Build Guide

Complete guide for building production-ready FabCode Windows installers with full rebranding and the Fabaio extension.

## Overview

This build system creates a Windows version of FabCode that exactly matches the functionality of the signed macOS DMG:
- ✅ Full rebranding to "FabCode" (not VSCodium)
- ✅ Uses `fabcoder.png` for all app icons
- ✅ Bundles the Fabaio (roo-cline) extension
- ✅ Generates both System and User installers (.exe)
- ✅ Production-ready, end-to-end workflow

## Prerequisites

### Required Software

1. **Windows 10/11** (or Windows via VM)
2. **Git Bash** (comes with Git for Windows)
   - Download: https://git-scm.com/download/win
3. **Node.js** (v18 or later)
   - Download: https://nodejs.org/
4. **Python 3** (for node-gyp)
   - Download: https://www.python.org/downloads/
5. **Visual Studio Build Tools** (for native compilation)
   - Download: https://visualstudio.microsoft.com/downloads/
   - Select "Desktop development with C++"

### Optional (for icon generation)

6. **ImageMagick** (for converting PNG to ICO)
   - Download: https://imagemagick.org/script/download.php#windows
   - Choose the portable/static build

### Verify Prerequisites

Open Git Bash and run:

```bash
node --version    # Should show v18+
python --version  # Should show Python 3.x
git --version     # Should show git 2.x+
```

## Build Process

### Step 1: Clean Start (Optional, Recommended for First Build)

```bash
# Remove previous builds if any
cd /c/path/to/FabrixAICode
rm -rf vscodium/vscode vscodium/VSCode-*
```

### Step 2: Run the Complete Build

```bash
# Navigate to your project directory
cd /c/path/to/FabrixAICode

# Run the complete build pipeline
./scripts/package_windows_app.sh --arch x64
```

This single command will:
1. ✅ Update icons to use `fabcoder.png`
2. ✅ Rebrand VSCodium to FabCode
3. ✅ Build FabCode for Windows
4. ✅ Bundle the Fabaio extension
5. ✅ Generate Windows installers

**First-time builds take 30-60 minutes.** Subsequent builds are faster.

### Step 3: Find Your Installers

After successful build:

```bash
ls -lh dist/windows/
```

You'll find:
- `FabCode-Setup-x64-{version}-{timestamp}.exe` - System installer (requires admin)
- `FabCode-UserSetup-x64-{version}-{timestamp}.exe` - User installer (no admin)
- `FabCode-win32-x64-{version}-{timestamp}.zip` - Portable version (optional)

## Advanced Usage

### Build for ARM64

```bash
./scripts/package_windows_app.sh --arch arm64
```

### Incremental Builds

If you've already built once and only want to re-package:

```bash
# Only re-bundle extension and create installers
./scripts/package_windows_app.sh --arch x64 --skip-rebrand --skip-build
```

### Skip Extension Bundling

If you don't want the Fabaio extension:

```bash
./scripts/package_windows_app.sh --arch x64 --skip-bundle
```

## Build Pipeline Details

### Script Breakdown

#### 1. `update_app_icons_windows.sh`
- Converts `icons/fabcoder.png` to Windows `.ico` format
- Updates all icon files in the VSCodium source
- Updates installer bitmaps for Inno Setup

#### 2. `rebrand-build-windows.sh`
- Sets branding environment variables:
  - `APP_NAME="FabCode"`
  - `BINARY_NAME="fabcode"`
  - `ORG_NAME="FabCode"`
- Applies branding patches to VSCode source
- Compiles the complete FabCode application

#### 3. `package_windows_app.sh`
- Orchestrates the complete build pipeline
- Bundles the Fabaio (roo-cline) extension
- Generates Windows installers
- Organizes output files in `dist/windows/`

## Comparison with macOS Build

| Step | macOS | Windows |
|------|-------|---------|
| Update Icons | `update_app_icons_macos.sh` | `update_app_icons_windows.sh` |
| Rebrand + Build | `rebrand-build-macos.sh` | `rebrand-build-windows.sh` |
| Package + Bundle | `package_macos_app.sh` | `package_windows_app.sh` |
| Output | `.dmg` file | `.exe` installers |

Both produce identical functionality with full rebranding and bundled extension.

## Troubleshooting

### "VSIX not found" Error

**Problem:** The Fabaio extension VSIX wasn't built.

**Solution:**
```bash
cd roo-code
pnpm install
pnpm vsix
cd ..
./scripts/package_windows_app.sh --arch x64
```

### "Build directory not found" Error

**Problem:** VSCodium build failed.

**Solution:**
1. Check that all prerequisites are installed
2. Verify Node.js version: `node --version` (must be v18+)
3. Check build logs for specific errors
4. Try a clean build:
   ```bash
   rm -rf vscodium/vscode vscodium/VSCode-*
   ./scripts/package_windows_app.sh --arch x64
   ```

### "ImageMagick not found" Warning

**Problem:** Icon conversion tool missing.

**Solution:**
- Either install ImageMagick from https://imagemagick.org/script/download.php#windows
- Or the script will fall back to using the existing `fabrixaiapp.ico`

### Long Build Times

**Normal:** First builds take 30-60 minutes. This is expected.

**Optimization:**
- Use `--skip-build` for subsequent packaging
- Use an SSD for faster compilation
- Close other applications to free up RAM

### Installer Not Generated

**Problem:** Build completed but no `.exe` files in `dist/windows/`.

**Check:**
1. Look in `vscodium/assets/` for the raw installer files
2. Check if there were errors during the packaging step
3. Verify Inno Setup worked correctly (Windows-specific installer tool)

## Testing Your Build

### Quick Test (Portable Mode)

```bash
# Run directly from build directory
cd vscodium/VSCode-win32-x64
./fabcode.exe
```

### Full Test (Install)

1. Double-click `FabCode-UserSetup-x64-*.exe`
2. Complete installation
3. Launch FabCode from Start Menu
4. Verify:
   - App shows "FabCode" branding
   - Icon uses fabcoder.png design
   - Fabaio extension is pre-installed and functional

## Distribution

### For Internal Use

Share the `.exe` installers directly:
- `FabCode-UserSetup-*.exe` - Recommended for most users
- `FabCode-Setup-*.exe` - For IT departments (requires admin)

### For Public Release

Consider code signing your installers:
1. Purchase a Windows code signing certificate
2. Sign with `signtool.exe`:
   ```bash
   signtool sign /f certificate.pfx /p password FabCode-Setup-*.exe
   ```

## Build Verification Checklist

After building, verify:

- [ ] Application name shows "FabCode" (not VSCodium)
- [ ] Application icon uses fabcoder.png design
- [ ] Binary is named `fabcode.exe`
- [ ] Fabaio extension is pre-installed
- [ ] Extension icon uses fabcoder.png
- [ ] About dialog shows "FabCode" branding
- [ ] Windows Start Menu shows "FabCode" entry

## Environment Variables Reference

You can customize the build by setting these before running:

```bash
export APP_NAME="FabCode"              # Application display name
export BINARY_NAME="fabcode"           # Executable name
export ORG_NAME="FabCode"              # Organization name
export ASSETS_REPOSITORY="FabrixAI/fabcode"  # GitHub repo for assets
export GH_REPO_PATH="FabrixAI/fabcode"       # GitHub repo path

./scripts/package_windows_app.sh --arch x64
```

## File Locations

- **Source code:** `vscodium/vscode/`
- **Build output:** `vscodium/VSCode-win32-x64/`
- **Extension source:** `roo-code/`
- **Bundled extension:** `vscodium/VSCode-win32-x64/resources/app/extensions/fabaio/`
- **Installers:** `dist/windows/`
- **Icons:** `icons/fabcoder.png`, `icons/fabcoder.svg`

## Clean Build Command

For a completely fresh build:

```bash
# Remove all build artifacts
rm -rf vscodium/vscode
rm -rf vscodium/VSCode-*
rm -rf vscodium/.build
rm -rf roo-code/node_modules
rm -rf roo-code/bin

# Full rebuild
./scripts/package_windows_app.sh --arch x64
```

## Support

If you encounter issues:

1. Check this guide's troubleshooting section
2. Review build logs for specific error messages
3. Ensure all prerequisites are properly installed
4. Try a clean build from scratch
5. Check that your Git Bash has proper Windows SDK access

## Next Steps

After successful Windows build, you may want to:

1. **Code sign the installer** for production distribution
2. **Create a portable version** (ZIP archive of the build directory)
3. **Set up auto-updates** using VSCodium's update mechanism
4. **Build for ARM64** if targeting ARM Windows devices

---

**Build Time Estimates:**
- First build: 30-60 minutes
- Incremental rebuild: 5-10 minutes
- Packaging only: 1-2 minutes

