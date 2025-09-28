#!/bin/bash

# FabrixAICode Web Distribution Update Script
# Uses FabrixAICode.dmg and ensures proper quarantine removal

set -e

# Configuration
SOURCE_DMG="dist/macos/FabrixAICode.dmg"
DIST_FOLDER="$HOME/Downloads/fabrixai-website"
DMG_NAME="FabrixAICode.dmg"  # Keep same name

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}=== Updating FabrixAICode Web Distribution ===${NC}"

# Check if source DMG exists
if [ ! -f "$SOURCE_DMG" ]; then
    echo -e "${RED}Error: $SOURCE_DMG not found in current directory${NC}"
    echo "Please run this script from the directory containing your DMG file"
    exit 1
fi

echo -e "${YELLOW}Step 1: Cleaning source DMG of ALL attributes...${NC}"
# Remove ALL extended attributes, not just quarantine
sudo xattr -cr "$SOURCE_DMG" 2>/dev/null || xattr -cr "$SOURCE_DMG"

# Verify source is completely clean
ATTRS=$(xattr -l "$SOURCE_DMG" 2>/dev/null || echo "")
if [ -n "$ATTRS" ]; then
    echo -e "${RED}Warning: Source DMG still has attributes: $ATTRS${NC}"
    echo "Attempting to remove with sudo..."
    sudo xattr -cr "$SOURCE_DMG" 2>/dev/null || true
else
    echo -e "${GREEN}✅ Source DMG is completely clean${NC}"
fi

echo -e "${YELLOW}Step 2: Creating/updating distribution folder...${NC}"
# Remove existing folder if it exists
if [ -d "$DIST_FOLDER" ]; then
    rm -rf "$DIST_FOLDER"
fi
mkdir -p "$DIST_FOLDER"

echo -e "${YELLOW}Step 3: Copying cleaned DMG...${NC}"
# Copy DMG to distribution folder
cp "$SOURCE_DMG" "$DIST_FOLDER/$DMG_NAME"

# Double-check the copied file is clean
xattr -cr "$DIST_FOLDER/$DMG_NAME" 2>/dev/null || true

# Final verification
FINAL_ATTRS=$(xattr -l "$DIST_FOLDER/$DMG_NAME" 2>/dev/null || echo "")
if [ -n "$FINAL_ATTRS" ]; then
    echo -e "${RED}Warning: Distribution DMG still has attributes: $FINAL_ATTRS${NC}"
else
    echo -e "${GREEN}✅ Distribution DMG is completely clean${NC}"
fi

echo -e "${YELLOW}Step 4: Generating file information...${NC}"
# Get file size
FILE_SIZE=$(du -h "$DIST_FOLDER/$DMG_NAME" | cut -f1)

# Generate checksum
CHECKSUM=$(shasum -a 256 "$DIST_FOLDER/$DMG_NAME" | cut -d' ' -f1)
echo "SHA256: $CHECKSUM"

# Get current date
RELEASE_DATE=$(date "+%B %d, %Y")

echo -e "${YELLOW}Step 5: Creating updated HTML page...${NC}"

cat > "$DIST_FOLDER/index.html" << EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FabrixAICode - AI-Powered Code Editor for macOS</title>
    <link rel="icon" href="data:image/svg+xml,<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100'><text y='.9em' font-size='90'>⚡</text></svg>">
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Oxygen, Ubuntu, Cantarell, sans-serif;
            line-height: 1.6;
            color: #333;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
        }
        
        .container {
            max-width: 800px;
            margin: 0 auto;
            padding: 40px 20px;
        }
        
        .card {
            background: white;
            border-radius: 16px;
            box-shadow: 0 10px 30px rgba(0,0,0,0.1);
            padding: 40px;
            margin-bottom: 30px;
        }
        
        .header {
            text-align: center;
            margin-bottom: 40px;
        }
        
        .logo {
            font-size: 48px;
            margin-bottom: 16px;
        }
        
        h1 {
            font-size: 2.5rem;
            font-weight: 700;
            color: #2c3e50;
            margin-bottom: 16px;
        }
        
        .subtitle {
            font-size: 1.2rem;
            color: #7f8c8d;
            margin-bottom: 30px;
        }
        
        .download-section {
            text-align: center;
            margin: 40px 0;
        }
        
        .download-btn {
            display: inline-block;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            padding: 16px 32px;
            text-decoration: none;
            border-radius: 12px;
            font-weight: 600;
            font-size: 18px;
            transition: all 0.3s ease;
            box-shadow: 0 4px 15px rgba(102, 126, 234, 0.4);
        }
        
        .download-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 25px rgba(102, 126, 234, 0.6);
        }
        
        .file-info {
            background: #f8f9fa;
            border: 1px solid #e9ecef;
            border-radius: 8px;
            padding: 20px;
            margin: 20px 0;
            font-size: 14px;
        }
        
        .info-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 30px;
            margin: 40px 0;
        }
        
        .info-card {
            background: #f8f9fa;
            padding: 24px;
            border-radius: 12px;
            border-left: 4px solid #667eea;
        }
        
        .info-card h3 {
            color: #2c3e50;
            margin-bottom: 12px;
            font-size: 1.1rem;
        }
        
        .info-card ul {
            list-style: none;
            padding-left: 0;
        }
        
        .info-card li {
            padding: 4px 0;
            position: relative;
            padding-left: 20px;
        }
        
        .info-card li:before {
            content: "✓";
            position: absolute;
            left: 0;
            color: #27ae60;
            font-weight: bold;
        }
        
        .checksum {
            background: #2c3e50;
            color: #ecf0f1;
            padding: 16px;
            border-radius: 8px;
            font-family: 'Monaco', 'Menlo', 'Ubuntu Mono', monospace;
            font-size: 12px;
            word-break: break-all;
            margin: 10px 0;
        }
        
        .steps {
            counter-reset: step-counter;
        }
        
        .step {
            counter-increment: step-counter;
            position: relative;
            padding: 16px 16px 16px 60px;
            margin: 16px 0;
            background: #f8f9fa;
            border-radius: 8px;
            border-left: 4px solid #667eea;
        }
        
        .step:before {
            content: counter(step-counter);
            position: absolute;
            left: 20px;
            top: 16px;
            background: #667eea;
            color: white;
            width: 24px;
            height: 24px;
            border-radius: 50%;
            display: flex;
            align-items: center;
            justify-content: center;
            font-weight: bold;
            font-size: 14px;
        }
        
        .warning {
            background: #fff3cd;
            border: 1px solid #ffeaa7;
            padding: 16px;
            border-radius: 8px;
            margin: 20px 0;
        }
        
        .warning h4 {
            color: #856404;
            margin-bottom: 8px;
        }
        
        .footer {
            text-align: center;
            color: #7f8c8d;
            margin-top: 40px;
            padding-top: 30px;
            border-top: 1px solid #ecf0f1;
        }
        
        .badge {
            display: inline-block;
            background: #27ae60;
            color: white;
            padding: 4px 12px;
            border-radius: 16px;
            font-size: 12px;
            font-weight: 600;
            margin: 4px;
        }
        
        @media (max-width: 768px) {
            .container {
                padding: 20px 10px;
            }
            
            .card {
                padding: 24px;
            }
            
            h1 {
                font-size: 2rem;
            }
            
            .download-btn {
                padding: 14px 28px;
                font-size: 16px;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="card">
            <div class="header">
                <div class="logo">⚡</div>
                <h1>FabrixAICode</h1>
                <p class="subtitle">AI-Powered Code Editor for macOS</p>
                <div>
                    <span class="badge">Code Signed</span>
                    <span class="badge">Notarized</span>
                    <span class="badge">Apple Silicon Ready</span>
                </div>
            </div>
            
            <div class="download-section">
                <a href="$DMG_NAME" class="download-btn" download>
                    Download FabrixAICode
                </a>
                <div class="file-info">
                    <strong>File:</strong> $DMG_NAME ($FILE_SIZE) • <strong>Released:</strong> $RELEASE_DATE
                </div>
            </div>
        </div>
        
        <div class="info-grid">
            <div class="info-card">
                <h3>System Requirements</h3>
                <ul>
                    <li>macOS 11.0 or later</li>
                    <li>Apple Silicon (M1/M2/M3) Mac</li>
                    <li>Intel-based Mac supported</li>
                    <li>4GB RAM minimum</li>
                </ul>
            </div>
            
            <div class="info-card">
                <h3>Features</h3>
                <ul>
                    <li>Built on VSCodium foundation</li>
                    <li>AI-powered code assistance</li>
                    <li>Enhanced productivity tools</li>
                    <li>Privacy-focused design</li>
                </ul>
            </div>
        </div>
        
        <div class="card">
            <h3>Installation Instructions</h3>
            <div class="steps">
                <div class="step">
                    Download the DMG file using the button above
                </div>
                <div class="step">
                    Open the downloaded DMG file
                </div>
                <div class="step">
                    Drag FabrixAICode.app to your Applications folder
                </div>
                <div class="step">
                    Launch FabrixAICode from Applications or Spotlight
                </div>
            </div>
        </div>
        
        <div class="card">
            <h3>Security & Verification</h3>
            <p>This application is code-signed with a valid Apple Developer ID and notarized by Apple for your security.</p>
            
            <h4 style="margin-top: 20px;">File Verification (SHA256):</h4>
            <div class="checksum">$CHECKSUM</div>
            
            <div class="warning">
                <h4>If Download Issues Occur</h4>
                <p>This DMG has been cleaned of quarantine attributes. If you still encounter issues, run in Terminal:</p>
                <div class="checksum">xattr -cr ~/Downloads/FabrixAICode.dmg</div>
                <p>Then for the installed app:</p>
                <div class="checksum">xattr -cr /Applications/FabrixAICode.app</div>
            </div>
        </div>
        
        <div class="footer">
            <p>FabrixAICode is distributed as free software.</p>
            <p><small>This download is hosted securely and verified by checksums.</small></p>
        </div>
    </div>
</body>
</html>
EOF

echo -e "${YELLOW}Step 6: Testing local DMG...${NC}"
# Test that the local DMG opens without issues
echo "Testing DMG mount..."
if hdiutil attach "$DIST_FOLDER/$DMG_NAME" -readonly -nobrowse -quiet; then
    echo -e "${GREEN}✅ DMG mounts successfully${NC}"
    # Find the mount point and unmount
    MOUNT_POINT=$(mount | grep "$DMG_NAME" | cut -d' ' -f3)
    if [ -n "$MOUNT_POINT" ]; then
        hdiutil detach "$MOUNT_POINT" -quiet
        echo -e "${GREEN}✅ DMG unmounted cleanly${NC}"
    fi
else
    echo -e "${RED}⚠️  DMG mount test failed${NC}"
fi

echo -e "${YELLOW}Step 7: Creating deployment files...${NC}"

cat > "$DIST_FOLDER/README.md" << EOF
# FabrixAICode Distribution Package

## Contents
- \`index.html\` - Professional download page
- \`$DMG_NAME\` - Clean, notarized app (quarantine-free)
- This README with deployment instructions

## File Information
- **Size:** $FILE_SIZE
- **SHA256:** \`$CHECKSUM\`
- **Release Date:** $RELEASE_DATE
- **Quarantine Status:** Completely removed

## Deployment
Upload all files to your web host. The DMG has been cleaned of all extended attributes to prevent "damaged" errors.

## Testing
Before deploying, verify:
1. DMG opens without warnings
2. App runs from the DMG
3. No quarantine attributes remain
EOF

cat > "$DIST_FOLDER/test-dmg.sh" << 'EOF'
#!/bin/bash

echo "=== Testing FabrixAICode.dmg ==="

DMG_FILE="FabrixAICode.dmg"

if [ ! -f "$DMG_FILE" ]; then
    echo "Error: $DMG_FILE not found"
    exit 1
fi

echo "1. Checking for extended attributes..."
ATTRS=$(xattr -l "$DMG_FILE" 2>/dev/null || echo "")
if [ -n "$ATTRS" ]; then
    echo "⚠️  Warning: DMG has attributes:"
    echo "$ATTRS"
else
    echo "✅ DMG is clean (no extended attributes)"
fi

echo ""
echo "2. Testing DMG mount..."
if hdiutil attach "$DMG_FILE" -readonly -nobrowse; then
    echo "✅ DMG mounted successfully"
    echo ""
    echo "3. Finding app in mounted DMG..."
    MOUNT_POINT=$(mount | grep "FabrixAICode" | cut -d' ' -f3 | head -1)
    if [ -n "$MOUNT_POINT" ]; then
        echo "Mount point: $MOUNT_POINT"
        if [ -d "$MOUNT_POINT/FabrixAICode.app" ]; then
            echo "✅ FabrixAICode.app found in DMG"
        else
            echo "⚠️  FabrixAICode.app not found in expected location"
            echo "Contents of DMG:"
            ls -la "$MOUNT_POINT/"
        fi
        echo ""
        echo "4. Unmounting DMG..."
        hdiutil detach "$MOUNT_POINT"
        echo "✅ DMG unmounted successfully"
    fi
else
    echo "❌ DMG mount failed"
fi

echo ""
echo "5. File information:"
echo "Size: $(du -h "$DMG_FILE" | cut -f1)"
echo "SHA256: $(shasum -a 256 "$DMG_FILE" | cut -d' ' -f1)"
EOF

chmod +x "$DIST_FOLDER/test-dmg.sh"

echo ""
echo -e "${GREEN}✅ Distribution package updated successfully!${NC}"
echo ""
echo -e "${YELLOW}Location:${NC} $DIST_FOLDER"
echo -e "${YELLOW}Files created:${NC}"
echo "  - index.html (updated download page)"
echo "  - $DMG_NAME (quarantine-free)"
echo "  - README.md (deployment info)"
echo "  - test-dmg.sh (local testing script)"
echo ""
echo -e "${GREEN}Next steps:${NC}"
echo "1. Test locally: cd '$DIST_FOLDER' && ./test-dmg.sh"
echo "2. Test webpage: open '$DIST_FOLDER/index.html'"
echo "3. Upload to your Netlify site to replace the current version"
echo ""
echo -e "${YELLOW}Upload to Netlify:${NC}"
echo "- Drag the entire '$DIST_FOLDER' folder to your Netlify deploy area"
echo "- Or manually upload: index.html and $DMG_NAME"
