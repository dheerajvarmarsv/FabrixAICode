# FabCode Windows Build - Beginner's Step-by-Step Guide

Follow these steps exactly to build FabCode on Windows. This guide assumes you're new to building software.

## Part 1: Install Required Software (One-Time Setup)

### Step 1: Install Git for Windows

1. Go to: https://git-scm.com/download/win
2. Download the 64-bit installer
3. Run the installer
4. **IMPORTANT:** When asked about the default editor, choose any editor (doesn't matter)
5. Keep all other default settings
6. Click "Next" through the installation
7. Click "Finish" when done

### Step 2: Install Node.js

1. Go to: https://nodejs.org/
2. Download the **LTS version** (recommended for most users)
3. Run the installer
4. **IMPORTANT:** Check the box that says "Automatically install the necessary tools"
5. Click "Next" through the installation
6. A PowerShell window will open - let it finish installing Python and other tools (this takes 5-10 minutes)
7. Press any key when it says "Press any key to continue..."

### Step 3: Install Visual Studio Build Tools

1. Go to: https://visualstudio.microsoft.com/downloads/
2. Scroll down to "All Downloads"
3. Expand "Tools for Visual Studio"
4. Download "Build Tools for Visual Studio 2022"
5. Run the installer
6. **IMPORTANT:** Select "Desktop development with C++"
7. Click "Install" (this will take 15-30 minutes)
8. Restart your computer when done

### Step 4: Install ImageMagick (Optional but Recommended)

1. Go to: https://imagemagick.org/script/download.php#windows
2. Download the installer (Windows Binary Release -> x64 static)
3. Run the installer
4. **IMPORTANT:** Check the box "Install legacy utilities (e.g., convert)"
5. Click "Next" through the installation

---

## Part 2: Get the FabCode Source Code

### Step 1: Open Git Bash

1. Press Windows key
2. Type "Git Bash"
3. Click on "Git Bash" application (black terminal icon)
4. A black terminal window will open

### Step 2: Navigate to Your Desired Location

In the Git Bash window, type this (you can change the location if you want):

```bash
cd /c/Users/YOUR_USERNAME/Documents
```

Replace `YOUR_USERNAME` with your actual Windows username.

Or to use Desktop:

```bash
cd /c/Users/YOUR_USERNAME/Desktop
```

### Step 3: Download (Clone) the FabCode Project

Copy and paste this command into Git Bash:

```bash
git clone https://github.com/dheerajvarmarsv/FabrixAICode.git
```

Press Enter and wait for it to download (may take a few minutes).

### Step 4: Enter the Project Folder

```bash
cd FabrixAICode
```

---

## Part 3: Build FabCode (The Main Event!)

### Step 1: Start the Build

In Git Bash (while inside the FabrixAICode folder), run:

```bash
./BUILD_WINDOWS_FABCODE.sh --arch x64
```

**What will happen:**
1. It will check if you have all required software
2. Ask you "Start build? [Y/n]" - **Type: Y** and press Enter
3. Start building (this takes **30-60 minutes** the first time)

**What to do while it's building:**
- Don't close the Git Bash window
- Don't shut down your computer
- Get a coffee ☕ or take a walk
- The terminal will show lots of text - this is normal!

### Step 2: Wait for "BUILD SUCCESSFUL"

You'll see a big success message:

```
╔════════════════════════════════════════════════════════════════╗
║                   BUILD SUCCESSFUL! 🎉                         ║
╚════════════════════════════════════════════════════════════════╝
```

### Step 3: Find Your Installers

The installers are now in: `dist/windows/`

To see them, type:

```bash
ls -lh dist/windows/
```

You'll see files like:
- `FabCode-Setup-x64-{version}-{timestamp}.exe` - **This is your installer!**
- `FabCode-UserSetup-x64-{version}-{timestamp}.exe` - User-only installer

---

## Part 4: Test Your FabCode

### Step 1: Find the Installer in Windows Explorer

1. Open Windows File Explorer
2. Navigate to where you cloned the project
3. Go to `FabrixAICode\dist\windows\`
4. You'll see your `.exe` files

### Step 2: Install FabCode

1. Double-click `FabCode-UserSetup-x64-....exe`
2. Windows might show a SmartScreen warning (because the app isn't signed yet)
   - Click "More info"
   - Click "Run anyway"
3. Follow the installation wizard
4. Click "Finish"

### Step 3: Launch FabCode

1. Press Windows key
2. Type "FabCode"
3. Click on FabCode to launch it

### Step 4: Verify Everything Works

Check these things:

✅ **Branding:** The app should say "FabCode" (not VSCodium)
✅ **Icon:** Should show the FabCode icon
✅ **Extension:** Look for Fabaio extension (already installed)

---

## What If Something Goes Wrong?

### Error: "node: command not found"

**Solution:** Node.js not installed properly
1. Close Git Bash
2. Reinstall Node.js from https://nodejs.org/
3. Restart your computer
4. Open Git Bash again
5. Try again: `./BUILD_WINDOWS_FABCODE.sh --arch x64`

### Error: "python: command not found"

**Solution:** Python not installed
1. Close Git Bash
2. Go to: https://www.python.org/downloads/
3. Download and install Python 3
4. **IMPORTANT:** Check "Add Python to PATH" during installation
5. Restart your computer
6. Try again

### Error: "Build failed" or "compilation error"

**Solution:** Visual Studio Build Tools not installed
1. Install Visual Studio Build Tools (see Part 1, Step 3 above)
2. Make sure you selected "Desktop development with C++"
3. Restart your computer
4. Try a clean build:
   ```bash
   ./BUILD_WINDOWS_FABCODE.sh --arch x64 --clean
   ```

### The Build is Taking Forever

**This is normal!** The first build takes 30-60 minutes. Be patient.

### "No installers found" Warning

If the build completes but says no installers were created:

1. Check if the app built successfully:
   ```bash
   ls -la vscodium/VSCode-win32-x64/
   ```
2. You should see `fabcode.exe` - you can run it directly
3. If it works, the installers might have failed but the app is fine

---

## Quick Reference Commands

```bash
# Update your code from GitHub
git pull

# Start a full build
./BUILD_WINDOWS_FABCODE.sh --arch x64

# Start a clean build (removes everything and rebuilds)
./BUILD_WINDOWS_FABCODE.sh --arch x64 --clean

# See all files in the project
ls -la

# Check what's in the build output
ls -lh dist/windows/

# Get help
./BUILD_WINDOWS_FABCODE.sh --help
```

---

## Daily Workflow (After First Build)

Once you've built successfully once, your daily workflow is much faster:

1. **Open Git Bash**
   ```bash
   cd /c/Users/YOUR_USERNAME/Documents/FabrixAICode
   ```

2. **Get latest changes** (if you made changes on another computer)
   ```bash
   git pull
   ```

3. **Rebuild** (much faster now, 5-10 minutes)
   ```bash
   ./BUILD_WINDOWS_FABCODE.sh --arch x64
   ```

4. **Find your new installer**
   ```bash
   ls -lh dist/windows/
   ```

---

## File Locations Reference

- **Project folder:** `C:\Users\YOUR_USERNAME\Documents\FabrixAICode\`
- **Source code:** `FabrixAICode\vscodium\vscode\`
- **Built app:** `FabrixAICode\vscodium\VSCode-win32-x64\`
- **Installers:** `FabrixAICode\dist\windows\`
- **Icons:** `FabrixAICode\icons\`
- **Extension source:** `FabrixAICode\roo-code\`

---

## Tips for Beginners

1. **Don't close Git Bash while building** - it will stop the build
2. **Save your work often** - commit to git regularly
3. **The first build is slow** - subsequent builds are much faster
4. **Read error messages carefully** - they usually tell you what's wrong
5. **When in doubt, try a clean build** - it solves many issues

---

## Getting Help

If you're stuck:

1. Read the error message carefully
2. Check this guide's "What If Something Goes Wrong?" section
3. Try a clean build: `./BUILD_WINDOWS_FABCODE.sh --arch x64 --clean`
4. Read the detailed guide: `WINDOWS_BUILD_GUIDE.md`
5. Check that all prerequisites are installed

---

## Success! What's Next?

Once you have a working FabCode installer:

1. ✅ Share it with your team
2. ✅ Test all features thoroughly
3. ✅ Consider getting a code signing certificate (removes SmartScreen warnings)
4. ✅ Set up automated builds (if building regularly)

**Congratulations!** You've successfully built FabCode on Windows! 🎉

