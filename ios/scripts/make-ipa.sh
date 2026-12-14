#!/bin/bash
# Builds Prachi Pati and packages it as an unsigned .ipa for AltStore/SideStore,
# which sign it with your Apple ID when they install it.
#
# Usage (from the repository root, on a Mac with Xcode):
#   ./ios/scripts/make-ipa.sh
# Result: ios/build/PrachiPati.ipa
set -euo pipefail

cd "$(dirname "$0")/.."           # the ios/ folder
BUILD_DIR="$PWD/build"
rm -rf "$BUILD_DIR"

xcodebuild \
  -project PrachiPati.xcodeproj \
  -target PrachiPati \
  -configuration Release \
  -sdk iphoneos \
  SYMROOT="$BUILD_DIR" \
  CODE_SIGNING_ALLOWED=NO \
  build | tail -n 5

APP="$BUILD_DIR/Release-iphoneos/PrachiPati.app"
[ -d "$APP" ] || { echo "Build failed: $APP not found"; exit 1; }

mkdir -p "$BUILD_DIR/ipa/Payload"
cp -R "$APP" "$BUILD_DIR/ipa/Payload/"
(cd "$BUILD_DIR/ipa" && zip -qr ../PrachiPati.ipa Payload)
rm -rf "$BUILD_DIR/ipa"

echo
echo "Ready: $BUILD_DIR/PrachiPati.ipa"
echo "AirDrop it to the iPhone (save to Files), then add it in AltStore → My Apps → +."
