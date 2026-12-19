#!/usr/bin/env bash
set -euo pipefail

echo "=== RolexUltraWatch — One-Command macOS Installer ==="

if [[ "$(uname)" != "Darwin" ]]; then
  echo "Error: This script must be run on macOS with Xcode installed."
  exit 1
fi

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "Error: Xcode is not installed. Please install Xcode from the Mac App Store."
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Installing xcodegen via Homebrew..."
  brew install xcodegen
fi

# Detect Apple Developer Team ID from local signing identities
TEAM_ID="${DEVELOPMENT_TEAM:-}"
if [[ -z "$TEAM_ID" ]]; then
  TEAM_ID=$(security find-identity -v -p codesigning 2>/dev/null \
    | grep -oE '\([A-Z0-9]{10}\)' | head -n 1 | tr -d '()' || true)
fi

if [[ -z "$TEAM_ID" ]]; then
  echo ""
  echo "Could not auto-detect your Apple Developer Team ID."
  echo "Sign in to Xcode (Xcode -> Settings -> Accounts) first, or enter your 10-character Team ID:"
  read -r -p "Team ID: " TEAM_ID
fi

echo "Using Development Team ID: $TEAM_ID"

echo "Generating Xcode project..."
xcodegen generate

echo "Building RolexUltraWatch for watchOS..."
xcodebuild -project RolexUltraWatch.xcodeproj \
  -scheme RolexUltraWatch \
  -destination 'generic/platform=watchOS' \
  -configuration Debug \
  -derivedDataPath build \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  -allowProvisioningUpdates \
  build

echo ""
echo "Available Apple devices:"
xcrun devicectl list devices

echo ""
read -r -p "Paste your Apple Watch Ultra Identifier (UUID) from the list above: " WATCH_ID

echo "Installing RolexUltraWatch onto your Apple Watch Ultra..."
xcrun devicectl device install app \
  --device "$WATCH_ID" \
  build/Build/Products/Debug-watchos/RolexUltraWatch.app

echo ""
echo "Done! Open RolexUltraWatch on your Apple Watch Ultra."
