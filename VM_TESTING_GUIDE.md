# FabrixAI Code VM Testing Guide

## VM Setup Complete!

Your Ubuntu VM "FabrixAI-TestVM" is ready for testing.

## Step-by-Step Testing Process:

### 1. Start the VM
```bash
VBoxManage startvm "FabrixAI-TestVM" --type gui
```

### 2. Install Ubuntu
- Follow the Ubuntu installation wizard
- Create a user account (remember the username/password)
- Complete installation and restart

### 3. Copy Test Script to VM
**Option A: Copy via shared folder**
- VM Settings → Shared Folders → Add your project folder
- Inside VM: Access via /media/sf_[folder-name]

**Option B: Download directly in VM**
```bash
# Inside Ubuntu VM terminal
wget -O vm_test_fabrixai.sh [URL to your script]
chmod +x vm_test_fabrixai.sh
./vm_test_fabrixai.sh
```

### 4. Copy Your Package to VM
**Option A: Via shared folder**
```bash
cp /media/sf_[shared-folder]/dist/linux/FabrixAICode-linux-x64-*.tar.gz ~/fabrixai-test/
```

**Option B: Via SCP (if SSH enabled)**
```bash
# From your Mac
scp -P 2222 dist/linux/FabrixAICode-linux-x64-*.tar.gz user@localhost:~/fabrixai-test/
```

### 5. Test Your Application
```bash
# Inside Ubuntu VM
cd ~/fabrixai-test
test_fabrixai_package
```

## What You Should See:

✅ **FabrixAI Code window opens**
✅ **"FabrixAI Code" in window title** (not VSCodium)
✅ **Fabaio extension visible in left sidebar**
✅ **Custom FabrixAI icons and branding**
✅ **Working AI assistant functionality**

## Package Details:

- **Built on:** Fri Sep 26 15:31:35 PDT 2025
- **Location:** dist/linux/FabrixAICode-linux-x64-*.tar.gz
- **Includes:** Custom Fabaio extension, FabrixAI branding, icons

## Troubleshooting:

If the application doesn't start:
1. Check dependencies: `ldd ./codium`
2. Run with verbose output: `./codium --verbose`
3. Check extension loading: `./codium --list-extensions`

Your application should work perfectly in this real Linux environment!
