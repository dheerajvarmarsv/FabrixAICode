#!/usr/bin/env bash
set -euo pipefail

# Ultimate Linux Package Builder for FabrixAI Code
# Builds extension locally, uses pre-built VSCodium, creates professional packages

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Configuration
VSCODIUM_VERSION="1.104.26450"  # Use specific stable version
DATE_VERSION=$(date +%Y%m%d.%H%M)

echo "=== FabrixAI Code Linux Package Builder ==="
echo "Root directory: $ROOT_DIR"
echo "Building for all Linux architectures..."

# Create output directories
mkdir -p "$ROOT_DIR/dist/linux"
TEMP_DIR="/tmp/fabrixai-build-$$"
mkdir -p "$TEMP_DIR"

cleanup() {
    echo "Cleaning up temporary files..."
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

echo ""
echo "=== Step 1: Building RooCode Extension Locally ==="

cd "$ROOT_DIR/roo-code"

# Check if we have a recent VSIX already
EXISTING_VSIX=""
if ls roo-cline-*.vsix >/dev/null 2>&1; then
    EXISTING_VSIX=$(ls -1t roo-cline-*.vsix | head -n1)
    VSIX_AGE=$(($(date +%s) - $(stat -f %m "$EXISTING_VSIX" 2>/dev/null || stat -c %Y "$EXISTING_VSIX" 2>/dev/null)))
    if [ $VSIX_AGE -lt 3600 ]; then  # Less than 1 hour old
        echo "Using existing VSIX: $EXISTING_VSIX (built $(($VSIX_AGE/60)) minutes ago)"
        VSIX_PATH="$ROOT_DIR/roo-code/$EXISTING_VSIX"
    else
        EXISTING_VSIX=""
    fi
fi

# Build fresh VSIX if needed
if [ -z "$EXISTING_VSIX" ]; then
    echo "Building fresh RooCode extension..."
    
    # Check if dependencies are installed
    if [ ! -d "node_modules" ]; then
        echo "Installing dependencies..."
        pnpm install --frozen-lockfile
    fi
    
    # Clean and build
    echo "Building extension..."
    pnpm clean
    pnpm vsix
    
    # Find the generated VSIX
    if ls roo-cline-*.vsix >/dev/null 2>&1; then
        VSIX_PATH="$ROOT_DIR/roo-code/$(ls -1t roo-cline-*.vsix | head -n1)"
    else
        echo "ERROR: Failed to build VSIX"
        exit 1
    fi
fi

echo "Extension VSIX ready: $(basename "$VSIX_PATH")"

echo ""
echo "=== Step 2: Creating Linux Packages ==="

# Function to build for specific architecture
build_for_arch() {
    local ARCH="$1"
    local LINUX_ARCH="$1"
    
    # Map architectures
    if [ "$ARCH" = "x64" ]; then
        DEB_ARCH="amd64"
    elif [ "$ARCH" = "arm64" ]; then
        DEB_ARCH="arm64"
    else
        echo "Unsupported architecture: $ARCH"
        return 1
    fi
    
    echo ""
    echo "--- Building for Linux $ARCH ---"
    
    ARCH_TEMP="$TEMP_DIR/$ARCH"
    mkdir -p "$ARCH_TEMP"
    
    # Download VSCodium for this architecture
    echo "Downloading VSCodium $VSCODIUM_VERSION for Linux $ARCH..."
    VSCODIUM_URL="https://github.com/VSCodium/vscodium/releases/download/$VSCODIUM_VERSION/VSCodium-linux-$LINUX_ARCH-$VSCODIUM_VERSION.tar.gz"
    
    curl -L --fail -o "$ARCH_TEMP/vscodium.tar.gz" "$VSCODIUM_URL"
    
    # Extract VSCodium
    echo "Extracting VSCodium..."
    mkdir -p "$ARCH_TEMP/vscodium"
    tar -xzf "$ARCH_TEMP/vscodium.tar.gz" -C "$ARCH_TEMP/vscodium"
    
    # Install RooCode extension
    echo "Installing RooCode extension..."
    mkdir -p "$ARCH_TEMP/vscodium/resources/app/extensions"
    cd "$ARCH_TEMP"
    unzip -q "$VSIX_PATH" -d extension-temp
    mv extension-temp/extension "$ARCH_TEMP/vscodium/resources/app/extensions/roo-cline"
    
    # Create packages using Docker (minimal, just for packaging tools)
    echo "Creating Linux packages..."
    
    docker run --rm \
        -v "$ARCH_TEMP:/build" \
        -v "$ROOT_DIR/dist/linux:/output" \
        -w /build \
        ubuntu:22.04 \
        bash -c "
    set -euo pipefail
    
    # Install packaging tools
    apt-get update > /dev/null
    apt-get install -y dpkg-deb rpm fakeroot binutils > /dev/null
    
    echo 'Creating tar.gz archive...'
    cd vscodium
    tar -czf \"/output/FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz\" .
    
    echo 'Creating .deb package...'
    mkdir -p /build/deb/DEBIAN
    mkdir -p /build/deb/opt/fabrixaicode
    mkdir -p /build/deb/usr/share/applications
    mkdir -p /build/deb/usr/bin
    
    # Copy application
    cp -r /build/vscodium/* /build/deb/opt/fabrixaicode/
    
    # Create control file
    cat > /build/deb/DEBIAN/control << EOF
Package: fabrixaicode
Version: $DATE_VERSION
Section: editors
Priority: optional
Architecture: $DEB_ARCH
Depends: libnss3, libgtk-3-0, libxss1, libasound2, libdrm2, libxcomposite1, libxdamage1, libxrandr2, libgbm1, libxkbcommon0, libasound2
Maintainer: FabrixAI <support@fabrixai.com>
Description: FabrixAI Code - AI-powered code editor
 A VSCode-based AI coding assistant with integrated RooCode extension.
 Built on VSCodium with pre-installed AI coding tools.
EOF
    
    # Create desktop entry
    cat > /build/deb/usr/share/applications/fabrixaicode.desktop << 'EOF'
[Desktop Entry]
Name=FabrixAI Code
Comment=AI-powered code editor
Exec=/opt/fabrixaicode/bin/codium %F
Icon=fabrixaicode
Type=Application
StartupNotify=true
Categories=Development;IDE;TextEditor;
MimeType=text/plain;text/x-chdr;text/x-csrc;text/x-c++hdr;text/x-c++src;text/x-java;text/x-dsrc;text/x-pascal;text/x-perl;text/x-python;application/x-php;application/x-httpd-php3;application/x-httpd-php4;application/x-httpd-php5;application/javascript;application/json;text/css;text/html;text/xml;text/markdown;inode/directory;
Keywords=editor;development;ide;
EOF
    
    # Create symlink script
    cat > /build/deb/usr/bin/fabrixaicode << 'EOF'
#!/bin/bash
exec /opt/fabrixaicode/bin/codium \"\$@\"
EOF
    chmod +x /build/deb/usr/bin/fabrixaicode
    
    # Build .deb
    dpkg-deb --build /build/deb \"/output/FabrixAICode-linux-$ARCH-$DATE_VERSION.deb\"
    
    echo 'Creating .rpm package...'
    mkdir -p /build/rpm/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
    
    # Create RPM spec
    cat > /build/rpm/SPECS/fabrixaicode.spec << EOF
Name: fabrixaicode
Version: $DATE_VERSION
Release: 1
Summary: FabrixAI Code - AI-powered code editor
License: MIT
Group: Development/Tools
BuildArch: $LINUX_ARCH
Requires: nss, gtk3, libXScrnSaver, alsa-lib, libdrm, libXcomposite, libXdamage, libXrandr, mesa-libgbm, libxkbcommon, alsa-lib

%description
A VSCode-based AI coding assistant with integrated RooCode extension.
Built on VSCodium with pre-installed AI coding tools.

%install
mkdir -p %{buildroot}/opt/fabrixaicode
mkdir -p %{buildroot}/usr/share/applications
mkdir -p %{buildroot}/usr/bin
cp -r /build/vscodium/* %{buildroot}/opt/fabrixaicode/
cp /build/deb/usr/share/applications/fabrixaicode.desktop %{buildroot}/usr/share/applications/
cp /build/deb/usr/bin/fabrixaicode %{buildroot}/usr/bin/

%files
/opt/fabrixaicode
/usr/share/applications/fabrixaicode.desktop
/usr/bin/fabrixaicode

%post
update-desktop-database &> /dev/null || true

%postun
update-desktop-database &> /dev/null || true
EOF
    
    # Build RPM
    rpmbuild --define \"_topdir /build/rpm\" -bb /build/rpm/SPECS/fabrixaicode.spec
    find /build/rpm/RPMS -name '*.rpm' -exec cp {} \"/output/FabrixAICode-linux-$ARCH-$DATE_VERSION.rpm\" \;
    
    echo \"Packages created for $ARCH\"
    "
    
    echo "Completed Linux $ARCH packages"
}

# Build for both architectures
build_for_arch "x64"
build_for_arch "arm64"

echo ""
echo "=== Build Complete! ==="
echo ""
echo "Generated packages:"
ls -la "$ROOT_DIR/dist/linux/"

echo ""
echo "Package types created:"
echo "  • .tar.gz - Universal Linux archive (extract and run)"
echo "  • .deb    - Debian/Ubuntu installer (dpkg -i)"
echo "  • .rpm    - Red Hat/CentOS installer (rpm -i)"
echo ""
echo "Installation commands:"
echo "  Debian/Ubuntu: sudo dpkg -i FabrixAICode-linux-*-$DATE_VERSION.deb"
echo "  Red Hat/CentOS: sudo rpm -i FabrixAICode-linux-*-$DATE_VERSION.rpm"
echo "  Manual: tar -xzf FabrixAICode-linux-*-$DATE_VERSION.tar.gz && cd VSCodium* && ./bin/codium"
echo ""
echo "All packages include the RooCode extension pre-installed!"
