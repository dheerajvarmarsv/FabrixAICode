#!/bin/bash
set -euo pipefail

echo "=== FabrixAI Code VM Test Script ==="
echo "Run this inside your Ubuntu VM to test FabrixAI Code"
echo ""

# Update system
echo "Updating Ubuntu..."
sudo apt update && sudo apt upgrade -y

# Install dependencies
echo "Installing dependencies for FabrixAI Code..."
sudo apt install -y \
    curl wget \
    libnss3 libgtk-3-0 libxss1 libasound2 \
    libdrm2 libxcomposite1 libxdamage1 libxrandr2 \
    libgbm1 libxkbcommon0 libatspi2.0-0 libgtk-3-bin \
    fonts-liberation libappindicator3-1 xdg-utils \
    ca-certificates

# Create test directory
mkdir -p ~/fabrixai-test
cd ~/fabrixai-test

echo ""
echo "=== Ready to Test FabrixAI Code ==="
echo ""
echo "Next steps:"
echo "1. Copy your FabrixAICode-linux-x64-*.tar.gz to this VM"
echo "2. Run: test_fabrixai_package"
echo ""

# Create test function
test_fabrixai_package() {
    echo "Testing FabrixAI Code package..."
    
    if [ ! -f FabrixAICode-linux-x64-*.tar.gz ]; then
        echo "No FabrixAI Code package found in current directory"
        echo "Please copy your package here first"
        return 1
    fi
    
    # Extract package
    echo "Extracting package..."
    tar -xzf FabrixAICode-linux-x64-*.tar.gz
    
    # Test executable
    echo "Testing executable..."
    chmod +x ./codium
    ./codium --version
    
    # Check extensions
    echo "Checking extensions..."
    ./codium --list-extensions --user-data-dir=./test-data
    
    # Check Fabaio
    if [ -d "resources/app/extensions/roo-cline" ]; then
        echo "✅ Fabaio extension found!"
        FABAIO_NAME=$(grep '"displayName"' resources/app/extensions/roo-cline/package.json | cut -d'"' -f4)
        echo "   Display Name: $FABAIO_NAME"
    else
        echo "❌ Fabaio extension not found"
    fi
    
    echo ""
    echo "🚀 Launching FabrixAI Code..."
    echo "This should open FabrixAI Code with:"
    echo "• Custom FabrixAI branding"
    echo "• Fabaio extension in the sidebar"
    echo "• All your customizations"
    
    # Launch application
    ./codium --user-data-dir=./test-data &
    
    echo ""
    echo "✅ FabrixAI Code launched! Check the application window."
    echo "The Fabaio extension should be visible in the left sidebar."
}

# Make function available
export -f test_fabrixai_package
echo "Test function created. Run 'test_fabrixai_package' when ready."
