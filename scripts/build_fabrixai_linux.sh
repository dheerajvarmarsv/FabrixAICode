#!/usr/bin/env bash
set -euo pipefail

# FabrixAI Code Linux Package Builder - Fixed Version
# Uses your existing customized FabrixAICode app as the template

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Configuration
VSCODIUM_VERSION="1.104.26450"
DATE_VERSION="$(date +%Y%m%d.%H%M)"  # Fixed: added quotes and parentheses
FABRIXAI_APP="$ROOT_DIR/dist/macos/dmg-staging/FabrixAICode.app"

echo "=== FabrixAI Code Linux Builder ==="
echo "Using your customized app: $FABRIXAI_APP"
echo "VSCodium base version: $VSCODIUM_VERSION"
echo "Build version: $DATE_VERSION"

# Verify your custom app exists
if [ ! -d "$FABRIXAI_APP" ]; then
    echo "ERROR: Custom FabrixAICode.app not found at: $FABRIXAI_APP"
    exit 1
fi

# Create output directories
mkdir -p "$ROOT_DIR/dist/linux"
TEMP_DIR="/tmp/fabrixai-linux-build-$$"
mkdir -p "$TEMP_DIR"

cleanup() {
    echo "Cleaning up..."
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

echo ""
echo "=== Building Linux Packages with Your Custom Branding ==="

# Function to build for specific architecture
build_for_arch() {
    local ARCH="$1"
    
    # Architecture mapping
    if [ "$ARCH" = "x64" ]; then
        DEB_ARCH="amd64"
        RPM_ARCH="x86_64"
        DOCKER_PLATFORM="linux/amd64"
    elif [ "$ARCH" = "arm64" ]; then
        DEB_ARCH="arm64"
        RPM_ARCH="aarch64"
        DOCKER_PLATFORM="linux/arm64"
    else
        echo "Unsupported architecture: $ARCH"
        return 1
    fi
    
    echo ""
    echo "--- Building FabrixAI Code for Linux $ARCH ---"
    
    ARCH_TEMP="$TEMP_DIR/$ARCH"
    mkdir -p "$ARCH_TEMP"
    
    # Download base VSCodium for this architecture
    echo "Downloading VSCodium $VSCODIUM_VERSION for Linux $ARCH..."
    VSCODIUM_URL="https://github.com/VSCodium/vscodium/releases/download/$VSCODIUM_VERSION/VSCodium-linux-$ARCH-$VSCODIUM_VERSION.tar.gz"
    
    curl -L --fail -o "$ARCH_TEMP/vscodium-base.tar.gz" "$VSCODIUM_URL"
    
    # Extract base VSCodium
    echo "Extracting base VSCodium..."
    mkdir -p "$ARCH_TEMP/vscodium-base"
    tar -xzf "$ARCH_TEMP/vscodium-base.tar.gz" -C "$ARCH_TEMP/vscodium-base"
    
    # Copy your custom app structure
    echo "Applying your custom FabrixAI Code branding..."
    mkdir -p "$ARCH_TEMP/fabrixaicode"
    
    # Copy base Linux VSCodium structure
    cp -r "$ARCH_TEMP/vscodium-base/"* "$ARCH_TEMP/fabrixaicode/"
    
    # Apply your custom extensions (including Fabaio)
    echo "Installing your custom Fabaio extension..."
    rm -rf "$ARCH_TEMP/fabrixaicode/resources/app/extensions/roo-cline" 2>/dev/null || true
    cp -r "$FABRIXAI_APP/Contents/Resources/app/extensions/roo-cline" "$ARCH_TEMP/fabrixaicode/resources/app/extensions/"
    
    # Copy your custom product.json if it exists
    if [ -f "$FABRIXAI_APP/Contents/Resources/app/product.json" ]; then
        echo "Applying custom product configuration..."
        cp "$FABRIXAI_APP/Contents/Resources/app/product.json" "$ARCH_TEMP/fabrixaicode/resources/app/"
    fi
    
    # Copy your custom icons
    echo "Installing custom FabrixAI icons..."
    if [ -f "$ROOT_DIR/icons/fabrixai.png" ]; then
        mkdir -p "$ARCH_TEMP/fabrixaicode/resources/app/icons"
        cp "$ROOT_DIR/icons/fabrixai.png" "$ARCH_TEMP/fabrixaicode/resources/app/icons/"
        cp "$ROOT_DIR/icons/fabrixaicode.svg" "$ARCH_TEMP/fabrixaicode/resources/app/icons/" 2>/dev/null || true
    fi
    
    # Create tar.gz first (works without Docker)
    echo "Creating tar.gz archive..."
    cd "$ARCH_TEMP/fabrixaicode"
    tar -czf "$ROOT_DIR/dist/linux/FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz" .
    echo "Created: FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz"
    
    # Create packages using Docker with correct platform and better error handling
    echo "Creating .deb and .rpm packages for $ARCH..."
    
    # Try Docker with platform specification first
    if docker run --rm \
        --platform="$DOCKER_PLATFORM" \
        -v "$ARCH_TEMP:/build" \
        -v "$ROOT_DIR/dist/linux:/output" \
        -v "$ROOT_DIR/icons:/icons:ro" \
        -w /build \
        ubuntu:22.04 \
        bash -c "
    set -euo pipefail
    
    echo 'Installing packaging tools...'
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq dpkg-deb rpm fakeroot binutils
    
    echo 'Creating .deb package...'
    mkdir -p /build/deb/DEBIAN
    mkdir -p /build/deb/opt/fabrixaicode
    mkdir -p /build/deb/usr/share/applications
    mkdir -p /build/deb/usr/share/pixmaps
    mkdir -p /build/deb/usr/bin
    
    # Copy application
    cp -r /build/fabrixaicode/* /build/deb/opt/fabrixaicode/
    
    # Create control file
    cat > /build/deb/DEBIAN/control << 'EOF'
Package: fabrixaicode
Version: $DATE_VERSION
Section: editors
Priority: optional
Architecture: $DEB_ARCH
Depends: libnss3, libgtk-3-0, libxss1, libasound2
Maintainer: FabrixAI <support@fabrixai.com>
Description: FabrixAI Code - AI-powered code editor with Fabaio
 VSCode-based AI coding assistant with integrated Fabaio extension.
EOF
    
    # Install icon
    if [ -f /icons/fabrixai.png ]; then
        cp /icons/fabrixai.png /build/deb/usr/share/pixmaps/fabrixaicode.png
    fi
    
    # Create desktop entry
    cat > /build/deb/usr/share/applications/fabrixaicode.desktop << 'EOF'
[Desktop Entry]
Name=FabrixAI Code
Comment=AI-powered code editor with Fabaio assistant
Exec=/opt/fabrixaicode/bin/codium %F
Icon=fabrixaicode
Type=Application
Categories=Development;IDE;TextEditor;
EOF
    
    # Create launchers
    cat > /build/deb/usr/bin/fabrixaicode << 'EOF'
#!/bin/bash
exec /opt/fabrixaicode/bin/codium \"\$@\"
EOF
    chmod +x /build/deb/usr/bin/fabrixaicode
    
    cat > /build/deb/usr/bin/fabaio << 'EOF'
#!/bin/bash
exec /opt/fabrixaicode/bin/codium \"\$@\"
EOF
    chmod +x /build/deb/usr/bin/fabaio
    
    # Build .deb
    dpkg-deb --build /build/deb \"/output/FabrixAICode-linux-$ARCH-$DATE_VERSION.deb\"
    echo 'Created .deb package'
    
    echo 'Creating .rpm package...'
    mkdir -p /build/rpm/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
    
    # Create RPM spec
    cat > /build/rpm/SPECS/fabrixaicode.spec << 'EOF'
Name: fabrixaicode
Version: $DATE_VERSION
Release: 1
Summary: FabrixAI Code - AI-powered code editor
License: MIT
BuildArch: $RPM_ARCH
Requires: nss, gtk3, libXScrnSaver, alsa-lib

%description
FabrixAI Code with integrated Fabaio AI assistant.

%install
mkdir -p %{buildroot}/opt/fabrixaicode
mkdir -p %{buildroot}/usr/share/applications
mkdir -p %{buildroot}/usr/bin
cp -r /build/fabrixaicode/* %{buildroot}/opt/fabrixaicode/
cp /build/deb/usr/share/applications/fabrixaicode.desktop %{buildroot}/usr/share/applications/
cp /build/deb/usr/bin/fabrixaicode %{buildroot}/usr/bin/
cp /build/deb/usr/bin/fabaio %{buildroot}/usr/bin/

%files
/opt/fabrixaicode
/usr/share/applications/fabrixaicode.desktop
/usr/bin/fabrixaicode
/usr/bin/fabaio

%post
update-desktop-database &> /dev/null || true
EOF
    
    # Build RPM
    rpmbuild --define '_topdir /build/rpm' -bb /build/rpm/SPECS/fabrixaicode.spec
    find /build/rpm/RPMS -name '*.rpm' -exec cp {} \"/output/FabrixAICode-linux-$ARCH-$DATE_VERSION.rpm\" \;
    echo 'Created .rpm package'
    
    echo 'All packages created successfully'
    "; then
        echo "Successfully created .deb and .rpm packages for $ARCH"
    else
        echo "Warning: Docker packaging failed for $ARCH, but tar.gz was created successfully"
    fi
    
    echo "Completed Linux $ARCH build"
}

# Build for both architectures
build_for_arch "x64"
build_for_arch "arm64"

echo ""
echo "=== Build Summary ==="
echo "Generated packages:"
ls -la "$ROOT_DIR/dist/linux/" | grep "$DATE_VERSION" || ls -la "$ROOT_DIR/dist/linux/"

echo ""
echo "Installation:"
echo "  • tar.gz: Extract and run ./bin/codium"  
echo "  • .deb: sudo dpkg -i FabrixAICode-linux-*.deb"
echo "  • .rpm: sudo rpm -i FabrixAICode-linux-*.rpm"
echo ""
echo "Commands after install: 'fabrixaicode' or 'fabaio'"
