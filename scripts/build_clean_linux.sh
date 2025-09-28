#!/usr/bin/env bash
set -euo pipefail

# Clean Linux Package Builder for VM Testing
# Creates packages without macOS attributes that work properly in VMs

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

VSCODIUM_VERSION="1.104.26450"
DATE_VERSION="$(date +%Y%m%d.%H%M)"
FABRIXAI_APP="$ROOT_DIR/dist/macos/dmg-staging/FabrixAICode.app"

echo "=== Clean Linux Package Builder for VM Testing ==="
echo "Build version: $DATE_VERSION"

# Verify custom app exists
if [ ! -d "$FABRIXAI_APP" ]; then
    echo "ERROR: Custom FabrixAICode.app not found at: $FABRIXAI_APP"
    echo "Please ensure you have built the macOS version first."
    exit 1
fi

# Create output directories
mkdir -p "$ROOT_DIR/dist/linux"
TEMP_DIR="/tmp/fabrixai-clean-build-$$"
mkdir -p "$TEMP_DIR"

cleanup() {
    echo "Cleaning up..."
    rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

echo ""
echo "=== Building Clean Linux Packages ==="

# Build for x64 (most common)
build_clean_package() {
    local ARCH="x64"
    
    echo ""
    echo "--- Building Clean Package for Linux $ARCH ---"
    
    ARCH_TEMP="$TEMP_DIR/$ARCH"
    mkdir -p "$ARCH_TEMP"
    
    # Download base VSCodium
    echo "Downloading VSCodium $VSCODIUM_VERSION for Linux $ARCH..."
    VSCODIUM_URL="https://github.com/VSCodium/vscodium/releases/download/$VSCODIUM_VERSION/VSCodium-linux-$ARCH-$VSCODIUM_VERSION.tar.gz"
    
    curl -L --fail -o "$ARCH_TEMP/vscodium-base.tar.gz" "$VSCODIUM_URL"
    
    # Extract to staging area
    echo "Extracting base VSCodium..."
    mkdir -p "$ARCH_TEMP/staging"
    cd "$ARCH_TEMP/staging"
    tar -xzf "$ARCH_TEMP/vscodium-base.tar.gz"
    
    # Apply customizations
    echo "Applying FabrixAI customizations..."
    
    # Copy Fabaio extension
    echo "Installing Fabaio extension..."
    rm -rf "resources/app/extensions/roo-cline" 2>/dev/null || true
    cp -r "$FABRIXAI_APP/Contents/Resources/app/extensions/roo-cline" "resources/app/extensions/"
    
    # Copy custom product.json
    if [ -f "$FABRIXAI_APP/Contents/Resources/app/product.json" ]; then
        echo "Applying custom product configuration..."
        cp "$FABRIXAI_APP/Contents/Resources/app/product.json" "resources/app/"
    fi
    
    # Copy custom icons
    echo "Installing custom FabrixAI icons..."
    if [ -f "$ROOT_DIR/icons/fabrixai.png" ]; then
        mkdir -p "resources/app/icons"
        cp "$ROOT_DIR/icons/fabrixai.png" "resources/app/icons/"
        cp "$ROOT_DIR/icons/fabrixaicode.svg" "resources/app/icons/" 2>/dev/null || true
        cp "$ROOT_DIR/icons/fabaiologo.svg" "resources/app/icons/" 2>/dev/null || true
    fi
    
    # Ensure proper permissions
    chmod +x codium bin/codium 2>/dev/null || true
    
    # Create clean package using GNU tar if available, otherwise regular tar
    echo "Creating clean Linux package..."
    if command -v gtar >/dev/null 2>&1; then
        # Use GNU tar to avoid macOS extended attributes
        gtar --no-mac-metadata --no-xattrs -czf "$ROOT_DIR/dist/linux/FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz" .
    else
        # Install GNU tar if needed
        echo "Installing GNU tar for clean package creation..."
        brew install gnu-tar
        gtar --no-mac-metadata --no-xattrs -czf "$ROOT_DIR/dist/linux/FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz" .
    fi
    
    echo "Package created: FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz"
    
    # Verify package
    echo "Verifying package contents..."
    cd "$TEMP_DIR"
    mkdir -p verify
    cd verify
    tar -xzf "$ROOT_DIR/dist/linux/FabrixAICode-linux-$ARCH-$DATE_VERSION.tar.gz"
    
    if [ -f "codium" ] && [ -d "resources/app/extensions/roo-cline" ]; then
        echo "✅ Package verification successful"
        echo "   - Main executable: $(ls -la codium | awk '{print $1, $5, $9}')"
        echo "   - Fabaio extension: $(ls -la resources/app/extensions/roo-cline/package.json | awk '{print $5}') bytes"
        
        # Check Fabaio details
        FABAIO_NAME=$(grep '"displayName"' resources/app/extensions/roo-cline/package.json | sed 's/.*": "\(.*\)".*/\1/')
        echo "   - Extension name: $FABAIO_NAME"
    else
        echo "❌ Package verification failed"
        return 1
    fi
}

# Build the package
build_clean_package

echo ""
echo "=== Package Ready for VM Testing ==="
echo ""
echo "Created package:"
ls -la "$ROOT_DIR/dist/linux/"FabrixAICode-linux-*-"$DATE_VERSION".tar.gz

echo ""
echo "Package details:"
PACKAGE_SIZE=$(ls -lh "$ROOT_DIR/dist/linux/"FabrixAICode-linux-*-"$DATE_VERSION".tar.gz | awk '{print $5}')
echo "Size: $PACKAGE_SIZE"

echo ""
echo "✅ Ready for VM testing!"
echo ""
echo "Next step: Run ./scripts/setup_vm.sh to create your test environment"
