# Local VSCodium + Fabaio

This workspace keeps the VSCodium build scripts in `vscodium/` and the Fabaio extension sources in `roo-code/`. Use `scripts/run_vscodium_with_roocode.sh` to build VSCodium, package Fabaio, copy it into the bundled extensions directory, and launch the editor with the extension pre-installed.

## Prerequisites

- macOS or Linux host
- Node.js 20.x (includes `corepack`)
- `git`, `jq`, `python3`, `rustup`, `unzip`
- Build tooling required by VSCodium (see `vscodium/docs/howto-build.md`)

## Usage

```bash
./scripts/run_vscodium_with_roocode.sh
```

The helper does the following:

1. Runs `vscodium/dev/build.sh` if the `VSCode-*` build output is missing.
2. Installs the Fabaio extension dependencies with `pnpm install --frozen-lockfile` and generates a VSIX via `pnpm vsix`.
3. Unpacks the VSIX into VSCodium's `resources/app/extensions/fabaio` directory so the extension is bundled.
4. Launches the freshly built VSCodium application (`open ...` on macOS, `codium` binary on Linux).

Re-run the script whenever you pull updates from either repository; it will rebuild only what is necessary and replace the bundled extension with the latest VSIX.

## macOS Packaging (DMG)

To produce a drag-and-drop DMG containing the app and an Applications link:

```bash
# 1) Bundle the extension and prepare the .app without launching
./scripts/run_vscodium_with_roocode.sh --no-launch

# 2) Create a DMG in dist/macos/
./scripts/package_macos_app.sh
```

This generates a DMG like `dist/macos/FabrixAICode-<version>-arm64.dmg`. Open it and drag the app into Applications to install.

Optional code signing and notarization for production builds:

```bash
export CODESIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)"

# Preferred: use a notarytool keychain profile you’ve already configured
export NOTARY_PROFILE="MyNotaryProfile"

# Or fallback to direct credentials
# export APPLE_ID="you@example.com"
# export APPLE_TEAM_ID="TEAMID"
# export APPLE_APP_PASSWORD="app-specific-password"

./scripts/package_macos_app.sh --sign "$CODESIGN_IDENTITY"
```

Notes:
- Code signing requires Xcode command line tools and a Developer ID Application certificate.
- Notarization requires either a notarytool keychain profile or Apple ID + Team ID + app-specific password.
- The script staples the notarization ticket to the DMG when credentials are provided.

### Mac Universal

To produce a Universal app you need both `VSCode-darwin-arm64` and `VSCode-darwin-x64` builds present under `vscodium/`.

Steps (performed once you have both builds):

```bash
# 1) Ensure both arch builds exist and have the RooCode extension bundled
#    Run the helper on each architecture host:
#    - On Apple Silicon: ./scripts/run_vscodium_with_roocode.sh --no-launch
#    - On Intel mac:     ./scripts/run_vscodium_with_roocode.sh --no-launch

# 2) Create a Universal .app using VS Code's universal bundler
pushd vscodium
VSCODE_ARCH=universal node vscode/build/darwin/create-universal-app.js "$(pwd)"
popd

# 3) Package the resulting app into a DMG
APP_PATH="vscodium/VSCode-darwin-universal/FabrixAICode.app"
if [[ -d "$APP_PATH" ]]; then
  ./scripts/package_macos_app.sh
fi
```

## Windows Packaging (System + User installers)

Build and package on Windows using Git Bash:

```bash
# From Git Bash on Windows
./scripts/package_windows_app.sh
```

Outputs are copied to `dist/windows/` as:
- `FabrixAICode-Setup-<arch>-<version>.exe` (System)
- `FabrixAICode-UserSetup-<arch>-<version>.exe` (User)

Options:
- `--arch x64|arm64` to override detected architecture
- `--skip-bundle` to skip bundling the RooCode extension

Prereqs on Windows: Git for Windows (bash), Node.js 20.x, 7zip (used by VSCodium), Visual Studio Build Tools per VSCodium docs.

## Linux Packaging (.deb, .rpm, .AppImage, .tar.gz)

Build and package on Linux:

```bash
./scripts/package_linux_app.sh
```

Outputs are copied to `dist/linux/` with names like:
- `FabrixAICode-linux-<arch>-<version>.deb`
- `FabrixAICode-linux-<arch>-<version>.rpm`
- `FabrixAICode-linux-<arch>-<version>.AppImage` (x64 only, upstream limitation)
- `FabrixAICode-linux-<arch>-<version>.tar.gz`

Options:
- `--arch x64|arm64` to override detected architecture
- `--skip-bundle` to skip bundling the RooCode extension

Notes:
- AppImage is produced for x64 by VSCodium upstream; ARM64 AppImage may not be available. Use .deb/.rpm on ARM64.
- If you prefer containerized builds, you can run VSCodium’s Linux build agents via Docker; see `vscodium/build/linux/package_reh.sh` for image names.

## Notes

- The first build is resource-intensive and can take several minutes.
- Fabaio stores packaged VSIX files under `roo-code/repo/bin/`; multiple versions may accumulate.
- To use a standalone release VSIX instead, place it in `roo-code/` and adjust the script to point to that file.

## CI Builds

The workflow `.github/workflows/ci-builds.yml` builds installers for:
- macOS: ARM64, x64, and a Universal DMG
- Windows: x64 (System/User) and ARM64 (System/User)
- Linux: x64 and ARM64 (.deb, .rpm, .tar.gz; AppImage for x64)

Triggers: push to `main`, PRs, tags `v*`, and manual `workflow_dispatch`.

Signing/notarization (optional):
- macOS: set secrets `CODESIGN_IDENTITY`, `NOTARY_PROFILE` (or `APPLE_ID`, `APPLE_TEAM_ID`, `APPLE_APP_PASSWORD`) and pass `--sign` in a custom step if required.
- Windows code signing is not configured by default; if desired, integrate a signing step after packaging.

Tagged builds (`v*`) publish a GitHub Release and upload all artifacts.
