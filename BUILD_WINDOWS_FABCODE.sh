#!/usr/bin/env bash
set -euo pipefail

###############################################################################
# FabCode Windows Build - Complete Production Pipeline
###############################################################################
#
# This script builds a production-ready FabCode Windows installer that exactly
# matches the functionality of the signed macOS DMG:
#
# ✅ Full rebranding to "FabCode" (not VSCodium)
# ✅ Uses fabcoder.png for all app icons
# ✅ Bundles the Fabaio (roo-cline) extension
# ✅ Generates both System and User .exe installers
#
# PREREQUISITES:
#   - Windows 10/11 with Git Bash
#   - Node.js v18+ (https://nodejs.org/)
#   - Visual Studio Build Tools (for C++ compilation)
#   - Python 3 (for node-gyp)
#   - Optional: ImageMagick (for icon conversion)
#
# USAGE:
#   ./BUILD_WINDOWS_FABCODE.sh [--arch x64|arm64] [--clean]
#
# EXAMPLES:
#   ./BUILD_WINDOWS_FABCODE.sh --arch x64          # Build for x64
#   ./BUILD_WINDOWS_FABCODE.sh --arch arm64        # Build for ARM64
#   ./BUILD_WINDOWS_FABCODE.sh --arch x64 --clean  # Clean build from scratch
#
# OUTPUT:
#   dist/windows/FabCode-Setup-{arch}-{version}-{timestamp}.exe
#   dist/windows/FabCode-UserSetup-{arch}-{version}-{timestamp}.exe
#
# FIRST BUILD: 30-60 minutes (compiles from source)
# INCREMENTAL: 5-10 minutes (reuses previous build)
#
###############################################################################

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info() { echo -e "${BLUE}ℹ${NC} $*"; }
success() { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${YELLOW}⚠${NC} $*"; }
error() { echo -e "${RED}✗${NC} $*" >&2; }

# Check we're on Windows
UNAME_S="$(uname -s 2>/dev/null || echo unknown)"
case "$UNAME_S" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *)
    error "This script must be run on Windows using Git Bash (MINGW/MSYS)."
    error "Download Git for Windows: https://git-scm.com/download/win"
    exit 1
    ;;
esac

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

# Parse arguments
ARCH_ARG=""
CLEAN_BUILD="false"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --arch)
      ARCH_ARG="--arch ${2:-x64}"
      shift 2
      ;;
    --clean)
      CLEAN_BUILD="true"
      shift
      ;;
    -h|--help)
      head -n 42 "$0" | tail -n +3 | sed 's/^# //'
      exit 0
      ;;
    *)
      error "Unknown argument: $1"
      echo "Run with --help for usage information."
      exit 1
      ;;
  esac
done

# Banner
echo ""
echo "╔════════════════════════════════════════════════════════════════╗"
echo "║            FabCode Windows Build Pipeline                     ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

# Prerequisites check
info "Checking prerequisites..."

check_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    error "Required command '$1' not found."
    error "Please install $2"
    return 1
  else
    success "$1 found"
  fi
}

check_cmd node "Node.js from https://nodejs.org/" || exit 1
check_cmd python "Python 3 from https://www.python.org/" || exit 1
check_cmd git "Git from https://git-scm.com/" || exit 1

if ! command -v magick >/dev/null 2>&1 && ! command -v convert >/dev/null 2>&1; then
  warn "ImageMagick not found (optional, will use fallback icons)"
  warn "Download from: https://imagemagick.org/script/download.php#windows"
else
  success "ImageMagick found"
fi

echo ""

# Clean build if requested
if [[ "$CLEAN_BUILD" == "true" ]]; then
  warn "Clean build requested - removing all previous build artifacts..."
  rm -rf vscodium/vscode
  rm -rf vscodium/VSCode-*
  rm -rf vscodium/.build
  success "Clean build preparation complete"
  echo ""
fi

# Build summary
info "Build Configuration:"
echo "  • Project: FabCode (rebranded VSCodium)"
echo "  • Icon: fabcoder.png"
echo "  • Extension: Fabaio (roo-cline)"
echo "  • Architecture: ${ARCH_ARG:-auto-detect}"
echo "  • Clean build: $CLEAN_BUILD"
echo ""

# Estimate build time
if [[ -d "vscodium/VSCode-win32-x64" ]] || [[ -d "vscodium/VSCode-win32-arm64" ]]; then
  info "Existing build found - incremental build (5-10 minutes)"
else
  warn "First build - this will take 30-60 minutes"
  warn "Get a coffee ☕ and let it run..."
fi
echo ""

# Confirmation prompt
read -p "Start build? [Y/n] " -n 1 -r
echo
if [[ $REPLY =~ ^[Nn]$ ]]; then
  info "Build cancelled."
  exit 0
fi

# Run the build
info "Starting FabCode Windows build pipeline..."
echo ""

START_TIME=$(date +%s)

if ./scripts/package_windows_app.sh $ARCH_ARG; then
  END_TIME=$(date +%s)
  ELAPSED=$((END_TIME - START_TIME))
  MINUTES=$((ELAPSED / 60))
  SECONDS=$((ELAPSED % 60))
  
  echo ""
  echo "╔════════════════════════════════════════════════════════════════╗"
  echo "║                   BUILD SUCCESSFUL! 🎉                         ║"
  echo "╚════════════════════════════════════════════════════════════════╝"
  echo ""
  success "Build completed in ${MINUTES}m ${SECONDS}s"
  echo ""
  
  info "Output files:"
  ls -lh dist/windows/FabCode-* 2>/dev/null | tail -3 || true
  echo ""
  
  info "Installation files ready in: dist/windows/"
  echo ""
  echo "Next steps:"
  echo "  1. Test the installer: dist/windows/FabCode-UserSetup-*.exe"
  echo "  2. Verify branding, icon, and Fabaio extension"
  echo "  3. Consider code signing for production distribution"
  echo ""
  
else
  END_TIME=$(date +%s)
  ELAPSED=$((END_TIME - START_TIME))
  MINUTES=$((ELAPSED / 60))
  SECONDS=$((ELAPSED % 60))
  
  echo ""
  echo "╔════════════════════════════════════════════════════════════════╗"
  echo "║                     BUILD FAILED ✗                             ║"
  echo "╚════════════════════════════════════════════════════════════════╝"
  echo ""
  error "Build failed after ${MINUTES}m ${SECONDS}s"
  echo ""
  echo "Troubleshooting:"
  echo "  1. Check the error messages above"
  echo "  2. Verify all prerequisites are installed"
  echo "  3. Try a clean build: $0 --clean $ARCH_ARG"
  echo "  4. Read: WINDOWS_BUILD_GUIDE.md"
  echo ""
  exit 1
fi

