#!/usr/bin/env bash
set -euxo pipefail

ARCH="${1:?arch required (x64|arm64)}"

apt-get update
apt-get install -y curl jq unzip ca-certificates gnupg git xz-utils file zsync rpm ruby ruby-dev build-essential libfuse2

curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs
export CI=1
corepack enable || true
corepack prepare pnpm@10.17.1 --activate || true
if ! command -v pnpm >/dev/null 2>&1; then
  npm i -g pnpm@10.17.1
fi
hash -r
pnpm --version

echo "Node: $(node --version)"
echo "pnpm: $(pnpm --version)"

echo "Fetching latest VSCodium for $ARCH..."
LATEST_RELEASE=$(curl -s https://api.github.com/repos/VSCodium/vscodium/releases/latest | jq -r '.tag_name')
ASSET_NAME="VSCodium-linux-$ARCH-$LATEST_RELEASE.tar.gz"
curl -L -o /tmp/vscodium-base.tar.gz "https://github.com/VSCodium/vscodium/releases/download/$LATEST_RELEASE/$ASSET_NAME"

mkdir -p /tmp/vscodium-extracted
tar -xzf /tmp/vscodium-base.tar.gz -C /tmp/vscodium-extracted

cp -r /workspace-src/roo-code /tmp/roo-code-build
rm -rf /tmp/roo-code-build/**/node_modules || true

pushd /tmp/roo-code-build >/dev/null
PNPM_CONFIG_ENGINE_STRICT=false pnpm install --frozen-lockfile --reporter=append-only --color=never
pnpm vsix
VSIX_PATH=""
if compgen -G "bin/roo-cline-*.vsix" > /dev/null; then
  VSIX_PATH=$(ls -1t bin/roo-cline-*.vsix | head -n1)
elif compgen -G "roo-cline-*.vsix" > /dev/null; then
  VSIX_PATH=$(ls -1t roo-cline-*.vsix | head -n1)
fi
popd >/dev/null

test -n "$VSIX_PATH"
unzip -q "/tmp/roo-code-build/$VSIX_PATH" -d /tmp/vsix-temp
mkdir -p /tmp/vscodium-extracted/resources/app/extensions/roo-cline
cp -r /tmp/vsix-temp/extension/* /tmp/vscodium-extracted/resources/app/extensions/roo-cline/

VERSION=$(date +%Y%m%d.%H%M)

# Tarball
tar -czf "/workspace/dist/linux/FabrixAICode-linux-$ARCH-$VERSION.tar.gz" -C /tmp/vscodium-extracted .

# Common package root
PKGROOT=/tmp/pkgroot
mkdir -p "$PKGROOT/opt/fabrixaicode" "$PKGROOT/usr/share/applications" "$PKGROOT/usr/share/pixmaps" "$PKGROOT/usr/bin"
cp -r /tmp/vscodium-extracted/* "$PKGROOT/opt/fabrixaicode/"

ICON_CANDIDATE="$PKGROOT/opt/fabrixaicode/resources/app/resources/linux/code.png"
if [[ -f "$ICON_CANDIDATE" ]]; then
  cp -f "$ICON_CANDIDATE" "$PKGROOT/usr/share/pixmaps/fabrixaicode.png"
fi

cat > "$PKGROOT/usr/share/applications/fabrixaicode.desktop" <<EOF
[Desktop Entry]
Name=FabrixAI Code
Comment=AI-powered code editor
Exec=/usr/bin/fabrixaicode %F
Icon=fabrixaicode
Type=Application
StartupNotify=true
Categories=Development;IDE;
MimeType=text/plain;inode/directory;
EOF

ln -sf /opt/fabrixaicode/bin/codium "$PKGROOT/usr/bin/fabrixaicode"

if [[ "$ARCH" == "x64" ]]; then
  DEB_ARCH=amd64; RPM_ARCH=x86_64; APPIMAGE_ARCH=x86_64
else
  DEB_ARCH=arm64; RPM_ARCH=aarch64; APPIMAGE_ARCH=aarch64
fi

gem install --no-document fpm

fpm -s dir -t deb -n fabrixaicode -v "$VERSION" \
  --architecture "$DEB_ARCH" \
  --description "FabrixAI Code - AI-powered editor (VSCodium base + RooCode bundled)" \
  --license MIT \
  --maintainer "FabrixAI <support@fabrixai.com>" \
  --depends libnss3 --depends libgtk-3-0 --depends libxss1 --depends libasound2 \
  -C "$PKGROOT" --deb-compression gz --deb-priority optional --prefix / . \
  -p "/workspace/dist/linux/FabrixAICode-linux-$ARCH-$VERSION.deb"

fpm -s dir -t rpm -n fabrixaicode -v "$VERSION" \
  --architecture "$RPM_ARCH" \
  --description "FabrixAI Code - AI-powered editor (VSCodium base + RooCode bundled)" \
  --license MIT \
  --maintainer "FabrixAI <support@fabrixai.com>" \
  --depends libnss3 --depends gtk3 --depends libXScrnSaver --depends alsa-lib \
  -C "$PKGROOT" --prefix / . \
  -p "/workspace/dist/linux/FabrixAICode-linux-$ARCH-$VERSION.rpm"

# AppImage
APPDIR=/tmp/AppDir
rm -rf "$APPDIR" && mkdir -p "$APPDIR/opt/fabrixaicode"
cp -r /tmp/vscodium-extracted/* "$APPDIR/opt/fabrixaicode/"
cat > "$APPDIR/AppRun" <<'EOF'
#!/bin/sh
exec "$APPDIR/opt/fabrixaicode/bin/codium" "$@"
EOF
chmod +x "$APPDIR/AppRun"
cp -f "$PKGROOT/usr/share/applications/fabrixaicode.desktop" "$APPDIR/fabrixaicode.desktop"
if [[ -f "$PKGROOT/usr/share/pixmaps/fabrixaicode.png" ]]; then
  cp -f "$PKGROOT/usr/share/pixmaps/fabrixaicode.png" "$APPDIR/fabrixaicode.png"
fi

AI_URL="https://github.com/AppImage/AppImageKit/releases/download/13/appimagetool-$APPIMAGE_ARCH.AppImage"
curl -L -o /tmp/appimagetool.AppImage "$AI_URL"
chmod +x /tmp/appimagetool.AppImage

APPIMAGE_EXTRACT_AND_RUN=1 ARCH=$APPIMAGE_ARCH /tmp/appimagetool.AppImage "$APPDIR" \
  "/workspace/dist/linux/FabrixAICode-linux-$ARCH-$VERSION.AppImage" || echo "AppImage build skipped"

ls -la /workspace/dist/linux/
