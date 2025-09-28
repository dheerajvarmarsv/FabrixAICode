#!/usr/bin/env bash
set -euo pipefail

# FabrixAI Code - VM Test Environment Setup Script
# This script sets up a VirtualBox VM to test your Linux packages

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

VM_NAME="FabrixAI-Test-VM"
ISO_PATH="$HOME/Downloads/ubuntu-22.04.3-desktop-amd64.iso"
VM_PATH="$HOME/VirtualBox VMs/$VM_NAME"

echo "=== FabrixAI Code VM Test Environment Setup ==="
echo "This script will help you set up a Ubuntu VM to test your Linux packages"
echo ""

# Check if VirtualBox is installed
check_virtualbox() {
    if ! command -v VBoxManage >/dev/null 2>&1; then
        echo "❌ VirtualBox not found"
        echo ""
        echo "Please install VirtualBox first:"
        echo "1. Visit: https://www.virtualbox.org/wiki/Downloads"
        echo "2. Download VirtualBox for macOS"
        echo "3. Install and restart this script"
        echo ""
        echo "Or install via Homebrew:"
        echo "   brew install --cask virtualbox"
        exit 1
    else
        echo "✅ VirtualBox found: $(VBoxManage --version)"
    fi
}

# Download Ubuntu ISO if needed
download_ubuntu() {
    if [ ! -f "$ISO_PATH" ]; then
        echo "📥 Downloading Ubuntu 22.04 LTS Desktop..."
        echo "This may take 10-30 minutes depending on your connection"
        
        mkdir -p "$(dirname "$ISO_PATH")"
        curl -L -o "$ISO_PATH" "https://releases.ubuntu.com/22.04.3/ubuntu-22.04.3-desktop-amd64.iso"
        
        echo "✅ Ubuntu ISO downloaded"
    else
        echo "✅ Ubuntu ISO already exists"
    fi
}

# Create VM
create_vm() {
    echo "🖥️  Creating Virtual Machine..."
    
    # Remove existing VM if it exists
    if VBoxManage list vms | grep -q "$VM_NAME"; then
        echo "Removing existing VM..."
        VBoxManage controlvm "$VM_NAME" poweroff 2>/dev/null || true
        sleep 2
        VBoxManage unregistervm "$VM_NAME" --delete 2>/dev/null || true
    fi
    
    # Create new VM
    VBoxManage createvm --name "$VM_NAME" --ostype "Ubuntu_64" --register
    
    # Configure VM settings
    VBoxManage modifyvm "$VM_NAME" \
        --memory 4096 \
        --cpus 2 \
        --vram 128 \
        --graphicscontroller vmsvga \
        --accelerate3d on \
        --audio coreaudio \
        --audiocontroller hda \
        --nic1 nat \
        --natpf1 "ssh,tcp,,2222,,22"
    
    # Create and attach hard disk
    VBoxManage createhd --filename "$VM_PATH/$VM_NAME.vdi" --size 25600 --format VDI
    VBoxManage storagectl "$VM_NAME" --name "SATA Controller" --add sata --controller IntelAhci
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$VM_PATH/$VM_NAME.vdi"
    
    # Attach Ubuntu ISO
    VBoxManage storagectl "$VM_NAME" --name "IDE Controller" --add ide --controller PIIX4
    VBoxManage storageattach "$VM_NAME" --storagectl "IDE Controller" --port 1 --device 0 --type dvddrive --medium "$ISO_PATH"
    
    # Set boot order
    VBoxManage modifyvm "$VM_NAME" --boot1 dvd --boot2 disk --boot3 none --boot4 none
    
    echo "✅ VM created successfully"
}

# Create test script for inside VM
create_test_script() {
    cat > "$ROOT_DIR/vm-test-script.sh" << 'EOF'
#!/bin/bash
set -euo pipefail

echo "=== FabrixAI Code Testing Script ==="
echo "This script will test your FabrixAI Code package in Ubuntu"

# Update system
echo "📦 Updating Ubuntu packages..."
sudo apt update -qq
sudo apt upgrade -y -qq

# Install dependencies
echo "🔧 Installing dependencies..."
sudo apt install -y \
    curl \
    wget \
    libnss3 \
    libgtk-3-0 \
    libxss1 \
    libasound2 \
    libdrm2 \
    libxcomposite1 \
    libxdamage1 \
    libxrandr2 \
    libgbm1 \
    libxkbcommon0 \
    libatspi2.0-0 \
    libgtk-3-bin

# Create test directory
mkdir -p ~/fabrixai-test
cd ~/fabrixai-test

# Instructions for user
echo ""
echo "=== Ready to Test FabrixAI Code ==="
echo ""
echo "Next steps:"
echo "1. Copy your package from Mac to this VM:"
echo "   scp /path/to/FabrixAICode-linux-x64-*.tar.gz user@localhost:~/fabrixai-test/"
echo ""
echo "2. Or use the shared folder if set up"
echo ""
echo "3. Then run these commands:"
echo "   cd ~/fabrixai-test"
echo "   tar -xzf FabrixAICode-linux-x64-*.tar.gz"
echo "   cd VSCodium-linux-x64"
echo "   ./bin/codium"
echo ""
echo "Your FabrixAI Code should launch with Fabaio extension!"
echo ""

# Function to test the package
test_fabrixai() {
    if [ -f "FabrixAICode-linux-x64-"*.tar.gz ]; then
        echo "📦 Found FabrixAI Code package, extracting..."
        tar -xzf FabrixAICode-linux-x64-*.tar.gz
        cd VSCodium-linux-x64
        
        echo "🧪 Testing FabrixAI Code..."
        
        # Test version
        echo "Version check:"
        ./bin/codium --version
        
        # Test extensions
        echo ""
        echo "Extensions check:"
        ./bin/codium --list-extensions
        
        echo ""
        echo "🚀 Starting FabrixAI Code with GUI..."
        echo "Look for:"
        echo "• FabrixAI Code window title"
        echo "• Fabaio extension in the sidebar"
        echo "• Custom icons and branding"
        
        ./bin/codium &
        
        echo ""
        echo "✅ FabrixAI Code launched! Check the application window."
    else
        echo "❌ No FabrixAI Code package found in ~/fabrixai-test/"
        echo "Please copy your package here first."
    fi
}

# Make test function available
echo "To test your package, run: test_fabrixai"
EOF

    chmod +x "$ROOT_DIR/vm-test-script.sh"
    echo "✅ Test script created: vm-test-script.sh"
}

# Create package transfer script
create_transfer_script() {
    cat > "$ROOT_DIR/transfer-to-vm.sh" << 'EOF'
#!/bin/bash
# Script to transfer FabrixAI Code package to VM

PACKAGE_PATH="/Users/dheerajvarma/FabrixAICode/dist/linux"
VM_USER="user"  # Change this to your Ubuntu username

echo "=== Transfer FabrixAI Code to VM ==="

# Find the package
PACKAGE_FILE=$(ls "$PACKAGE_PATH"/FabrixAICode-linux-x64-*.tar.gz | head -1)

if [ -z "$PACKAGE_FILE" ]; then
    echo "❌ No package found in $PACKAGE_PATH"
    exit 1
fi

echo "📦 Found package: $(basename "$PACKAGE_FILE")"
echo "📤 Transferring to VM..."

# Transfer via SCP (VM should be running with SSH enabled)
scp -P 2222 "$PACKAGE_FILE" $VM_USER@localhost:~/fabrixai-test/

echo "✅ Package transferred successfully"
echo ""
echo "Now SSH into VM and run:"
echo "  ssh -p 2222 $VM_USER@localhost"
echo "  cd ~/fabrixai-test"
echo "  test_fabrixai"
EOF

    chmod +x "$ROOT_DIR/transfer-to-vm.sh"
    echo "✅ Transfer script created: transfer-to-vm.sh"
}

# Main setup process
main() {
    echo "Step 1: Checking prerequisites..."
    check_virtualbox
    
    echo ""
    echo "Step 2: Downloading Ubuntu ISO..."
    download_ubuntu
    
    echo ""
    echo "Step 3: Creating Virtual Machine..."
    create_vm
    
    echo ""
    echo "Step 4: Creating test scripts..."
    create_test_script
    create_transfer_script
    
    echo ""
    echo "🎉 VM Setup Complete!"
    echo ""
    echo "=== Next Steps ==="
    echo ""
    echo "1. Start the VM:"
    echo "   VBoxManage startvm '$VM_NAME' --type gui"
    echo ""
    echo "2. Install Ubuntu (follow the installation wizard)"
    echo "   • Choose 'Install Ubuntu'"
    echo "   • Create user account"
    echo "   • Complete installation and reboot"
    echo ""
    echo "3. In Ubuntu VM, open terminal and run:"
    echo "   wget https://raw.githubusercontent.com/your-repo/vm-test-script.sh"
    echo "   # Or copy the vm-test-script.sh manually"
    echo "   chmod +x vm-test-script.sh"
    echo "   ./vm-test-script.sh"
    echo ""
    echo "4. Transfer your package:"
    echo "   ./transfer-to-vm.sh"
    echo ""
    echo "5. Test in VM:"
    echo "   ssh -p 2222 user@localhost"
    echo "   test_fabrixai"
    echo ""
    echo "Your FabrixAI Code with Fabaio will launch in the Ubuntu desktop!"
}

# Run main function
main
