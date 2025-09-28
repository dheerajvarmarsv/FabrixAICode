#!/usr/bin/env bash
set -euo pipefail

# Complete VM Setup for FabrixAI Code Testing
# Creates a VirtualBox VM ready to test your Linux packages

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

VM_NAME="FabrixAI-TestVM"
ISO_PATH="$HOME/Downloads/ubuntu-22.04.3-desktop-amd64.iso"
ISO_URL="https://releases.ubuntu.com/22.04.3/ubuntu-22.04.3-desktop-amd64.iso"

echo "=== FabrixAI Code VM Setup ==="
echo "This will create a Ubuntu VM to test your Linux application"
echo ""

# Check VirtualBox
check_virtualbox() {
    if ! command -v VBoxManage >/dev/null 2>&1; then
        echo "VirtualBox not found. Installing via Homebrew..."
        if ! command -v brew >/dev/null 2>&1; then
            echo "Please install Homebrew first: https://brew.sh"
            exit 1
        fi
        brew install --cask virtualbox
        echo "VirtualBox installed successfully"
    else
        echo "VirtualBox found: $(VBoxManage --version)"
    fi
}

# Download Ubuntu ISO
download_ubuntu() {
    if [ ! -f "$ISO_PATH" ]; then
        echo "Downloading Ubuntu 22.04 LTS Desktop..."
        echo "This will take 10-30 minutes depending on your connection"
        mkdir -p "$(dirname "$ISO_PATH")"
        curl -L -o "$ISO_PATH" "$ISO_URL"
        echo "Ubuntu ISO downloaded successfully"
    else
        echo "Ubuntu ISO already exists"
    fi
}

# Create VM
create_vm() {
    echo "Creating Virtual Machine: $VM_NAME"
    
    # Remove existing VM if it exists
    if VBoxManage list vms | grep -q "\"$VM_NAME\""; then
        echo "Removing existing VM..."
        VBoxManage controlvm "$VM_NAME" poweroff 2>/dev/null || true
        sleep 3
        VBoxManage unregistervm "$VM_NAME" --delete 2>/dev/null || true
    fi
    
    # Create VM
    VBoxManage createvm --name "$VM_NAME" --ostype "Ubuntu_64" --register
    
    # Configure VM settings for optimal GUI performance
    VBoxManage modifyvm "$VM_NAME" \
        --memory 4096 \
        --cpus 2 \
        --vram 128 \
        --graphicscontroller vmsvga \
        --accelerate3d on \
        --accelerate2dvideo on \
        --audio coreaudio \
        --audiocontroller hda \
        --clipboard bidirectional \
        --draganddrop bidirectional \
        --nic1 nat \
        --natpf1 "ssh,tcp,,2222,,22"
    
    # Create hard disk
    VM_DIR="$HOME/VirtualBox VMs/$VM_NAME"
    VBoxManage createhd --filename "$VM_DIR/$VM_NAME.vdi" --size 30720 --format VDI
    
    # Add storage controllers
    VBoxManage storagectl "$VM_NAME" --name "SATA Controller" --add sata --controller IntelAhci
    VBoxManage storageattach "$VM_NAME" --storagectl "SATA Controller" --port 0 --device 0 --type hdd --medium "$VM_DIR/$VM_NAME.vdi"
    
    # Attach Ubuntu ISO
    VBoxManage storagectl "$VM_NAME" --name "IDE Controller" --add ide --controller PIIX4
    VBoxManage storageattach "$VM_NAME" --storagectl "IDE Controller" --port 1 --device 0 --type dvddrive --medium "$ISO_PATH"
    
    # Set boot order
    VBoxManage modifyvm "$VM_NAME" --boot1 dvd --boot2 disk --boot3 none --boot4 none
    
    echo "VM created successfully"
}

# Create VM test script
create_vm_script() {
    cat > "$ROOT_DIR/vm_test_fabrixai.sh" << 'EOF'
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
EOF
    
    chmod +x "$ROOT_DIR/vm_test_fabrixai.sh"
    echo "VM test script created: vm_test_fabrixai.sh"
}

# Create package transfer instructions
create_transfer_guide() {
    cat > "$ROOT_DIR/VM_TESTING_GUIDE.md" << EOF
# FabrixAI Code VM Testing Guide

## VM Setup Complete!

Your Ubuntu VM "$VM_NAME" is ready for testing.

## Step-by-Step Testing Process:

### 1. Start the VM
\`\`\`bash
VBoxManage startvm "$VM_NAME" --type gui
\`\`\`

### 2. Install Ubuntu
- Follow the Ubuntu installation wizard
- Create a user account (remember the username/password)
- Complete installation and restart

### 3. Copy Test Script to VM
**Option A: Copy via shared folder**
- VM Settings → Shared Folders → Add your project folder
- Inside VM: Access via /media/sf_[folder-name]

**Option B: Download directly in VM**
\`\`\`bash
# Inside Ubuntu VM terminal
wget -O vm_test_fabrixai.sh [URL to your script]
chmod +x vm_test_fabrixai.sh
./vm_test_fabrixai.sh
\`\`\`

### 4. Copy Your Package to VM
**Option A: Via shared folder**
\`\`\`bash
cp /media/sf_[shared-folder]/dist/linux/FabrixAICode-linux-x64-*.tar.gz ~/fabrixai-test/
\`\`\`

**Option B: Via SCP (if SSH enabled)**
\`\`\`bash
# From your Mac
scp -P 2222 dist/linux/FabrixAICode-linux-x64-*.tar.gz user@localhost:~/fabrixai-test/
\`\`\`

### 5. Test Your Application
\`\`\`bash
# Inside Ubuntu VM
cd ~/fabrixai-test
test_fabrixai_package
\`\`\`

## What You Should See:

✅ **FabrixAI Code window opens**
✅ **"FabrixAI Code" in window title** (not VSCodium)
✅ **Fabaio extension visible in left sidebar**
✅ **Custom FabrixAI icons and branding**
✅ **Working AI assistant functionality**

## Package Details:

- **Built on:** $(date)
- **Location:** dist/linux/FabrixAICode-linux-x64-*.tar.gz
- **Includes:** Custom Fabaio extension, FabrixAI branding, icons

## Troubleshooting:

If the application doesn't start:
1. Check dependencies: \`ldd ./codium\`
2. Run with verbose output: \`./codium --verbose\`
3. Check extension loading: \`./codium --list-extensions\`

Your application should work perfectly in this real Linux environment!
EOF

    echo "Testing guide created: VM_TESTING_GUIDE.md"
}

# Main setup process
main() {
    echo "Step 1: Checking VirtualBox..."
    check_virtualbox
    
    echo ""
    echo "Step 2: Downloading Ubuntu..."
    download_ubuntu
    
    echo ""
    echo "Step 3: Creating VM..."
    create_vm
    
    echo ""
    echo "Step 4: Creating test tools..."
    create_vm_script
    create_transfer_guide
    
    echo ""
    echo "🎉 VM Setup Complete!"
    echo ""
    echo "=== Next Steps ==="
    echo ""
    echo "1. Build clean Linux package:"
    echo "   ./scripts/build_clean_linux.sh"
    echo ""
    echo "2. Start your VM:"
    echo "   VBoxManage startvm '$VM_NAME' --type gui"
    echo ""
    echo "3. Follow the detailed guide:"
    echo "   cat VM_TESTING_GUIDE.md"
    echo ""
    echo "Your FabrixAI Code with Fabaio will run perfectly in the Ubuntu VM!"
}

# Run setup
main
