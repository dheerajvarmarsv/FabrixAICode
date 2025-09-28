#!/usr/bin/env bash
set -euo pipefail

# Quick test with clean package
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "=== Testing Clean FabrixAI Code Package ==="

# Find the clean package
CLEAN_PACKAGE=$(ls "$ROOT_DIR/dist/linux"/FabrixAICode-linux-x64-clean-*.tar.gz 2>/dev/null | head -1)

if [ -z "$CLEAN_PACKAGE" ]; then
    echo "No clean package found. Please run fix_linux_package.sh first."
    exit 1
fi

echo "Testing package: $(basename "$CLEAN_PACKAGE")"

# Enable X11 forwarding
xhost +localhost >/dev/null 2>&1

# Run test with the clean package
docker run -it --rm \
    --platform linux/amd64 \
    -e DISPLAY=host.docker.internal:0 \
    -v "$ROOT_DIR/dist/linux:/packages" \
    -v /tmp/.X11-unix:/tmp/.X11-unix \
    ubuntu:22.04 \
    bash -c "
set -euo pipefail

echo 'Installing dependencies...'
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
    libnss3 libgtk-3-0 libxss1 libasound2 \
    libdrm2 libxcomposite1 libxdamage1 libxrandr2 \
    libgbm1 libxkbcommon0 libatspi2.0-0

echo 'Extracting clean package...'
cd /packages
tar -xzf \$(ls FabrixAICode-linux-x64-clean-*.tar.gz | head -1)

echo 'Package contents:'
ls -la

# Find the correct directory
if [ -d 'VSCodium-linux-x64' ]; then
    cd VSCodium-linux-x64
elif [ -d 'bin' ]; then
    echo 'Found direct extraction'
else
    echo 'Contents:'
    find . -name 'codium' -type f
    exit 1
fi

echo 'Checking executable:'
ls -la bin/codium

echo 'Testing version:'
./bin/codium --version

echo 'Checking extensions:'
./bin/codium --list-extensions

echo 'Checking for Fabaio:'
if [ -d 'resources/app/extensions/roo-cline' ]; then
    echo '✅ Fabaio extension found'
    cat resources/app/extensions/roo-cline/package.json | grep displayName || echo 'No displayName found'
else
    echo '❌ Fabaio extension missing'
fi

echo ''
echo 'Launching FabrixAI Code with GUI...'
./bin/codium --no-sandbox --disable-dev-shm-usage &

echo 'FabrixAI Code should appear on your Mac screen!'
echo 'Press Ctrl+C to exit...'
sleep 30
"