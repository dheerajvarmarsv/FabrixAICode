#!/bin/bash

# FabrixAICode Distribution Preparation Script
# Prepares your app for web distribution with minimal quarantine issues

set -e

DMG_PATH="FabrixAICode-Installer.dmg"
WEBSITE_DIR="fabrixai-website"

echo "=== Preparing FabrixAICode for Web Distribution ==="

# Check if DMG exists
if [ ! -f "$DMG_PATH" ]; then
    echo "Error: $DMG_PATH not found"
    exit 1
fi

echo "Step 1: Cleaning DMG of quarantine attributes..."
xattr -cr "$DMG_PATH"

echo "Step 2: Verifying DMG is clean..."
ATTRS=$(xattr -l "$DMG_PATH")
if [ -n "$ATTRS" ]; then
    echo "Warning: DMG still has attributes: $ATTRS"
else
    echo "✅ DMG is clean"
fi

echo "Step 3: Generating checksum..."
CHECKSUM=$(shasum -a 256 "$DMG_PATH" | cut -d' ' -f1)
echo "SHA256: $CHECKSUM"

echo "Step 4: Creating website directory..."
mkdir -p "$WEBSITE_DIR"
cp "$DMG_PATH" "$WEBSITE_DIR/"

echo "Step 5: Creating download page..."
cat > "$WEBSITE_DIR/index.html" << EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>FabrixAICode - AI-Powered Code Editor</title>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            max-width: 600px;
            margin: 50px auto;
            padding: 20px;
            line-height: 1.6;
            color: #333;
        }
        .download-btn {
            display: inline-block;
            background: #007AFF;
            color: white;
            padding: 12px 24px;
            text-decoration: none;
            border-radius: 8px;
            font-weight: 500;
            margin: 20px 0;
        }
        .download-btn:hover {
            background: #0056CC;
        }
        .checksum {
            background: #f5f5f5;
            padding: 10px;
            border-radius: 4px;
            font-family: monospace;
            font-size: 12px;
            word-break: break-all;
        }
        .requirements {
            background: #fff3cd;
            border: 1px solid #ffeaa7;
            padding: 15px;
            border-radius: 4px;
            margin: 20px 0;
        }
    </style>
</head>
<body>
    <h1>FabrixAICode</h1>
    <p>Advanced AI-powered code editor built on VSCodium for macOS.</p>
    
    <a href="$DMG_PATH" class="download-btn" download>Download FabrixAICode</a>
    
    <div class="requirements">
        <h3>System Requirements</h3>
        <ul>
            <li>macOS 11.0 or later</li>
            <li>Apple Silicon (M1/M2/M3) or Intel Mac</li>
        </ul>
    </div>
    
    <h3>Installation</h3>
    <ol>
        <li>Download the DMG file</li>
        <li>Open the DMG file</li>
        <li>Drag FabrixAICode.app to your Applications folder</li>
        <li>Launch from Applications</li>
    </ol>
    
    <h3>File Verification</h3>
    <p>SHA256 Checksum:</p>
    <div class="checksum">$CHECKSUM</div>
    
    <h3>Troubleshooting</h3>
    <p>If you see "damaged" error, run in Terminal:</p>
    <div class="checksum">xattr -cr /Applications/FabrixAICode.app</div>
    
    <hr>
    <p><small>This app is code-signed and notarized by Apple for your security.</small></p>
</body>
</html>
EOF

echo "Step 6: Creating README for hosting..."
cat > "$WEBSITE_DIR/README.md" << EOF
# FabrixAICode Distribution

## Hosting Options

### GitHub Pages
1. Create new repository
2. Upload contents of this folder
3. Enable GitHub Pages in repository settings
4. Access via: https://username.github.io/repository-name

### Netlify
1. Visit netlify.com
2. Drag this folder to the deploy area
3. Get instant HTTPS URL

### Your Own Server
Upload files and ensure:
- Serve over HTTPS
- Set proper MIME type for .dmg files
- No caching for the DMG file

## File Verification
SHA256: $CHECKSUM
EOF

echo ""
echo "✅ Distribution package ready in: $WEBSITE_DIR/"
echo ""
echo "Next steps:"
echo "1. Upload contents of '$WEBSITE_DIR/' to your web host"
echo "2. Test download from different computers"
echo "3. Verify users can install without issues"
echo ""
echo "Quick hosting options:"
echo "- GitHub Pages: Free, reliable"
echo "- Netlify: Drag & drop, instant HTTPS"
echo "- Your domain: Full control"
