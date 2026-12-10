#!/bin/bash
# Builds a Release archive of Maple Shapes & Colours and exports it for the App Store.
#
#   scripts/archive.sh            archive + export an .ipa to build/export (nothing leaves this Mac)
#   scripts/archive.sh --upload   archive + upload straight to App Store Connect (then TestFlight)
#
# The version (e.g. 1.0) comes from MARKETING_VERSION in project.yml.
# The build number is set here: BUILD_NUMBER=7 scripts/archive.sh, or by default
# the current date and time (YYYYMMDDHHMM), so every upload is higher than the last.
# Uploading uses the Apple ID signed in to Xcode (Settings › Accounts).
set -euo pipefail

cd "$(dirname "$0")/.."

UPLOAD=false
[[ "${1:-}" == "--upload" ]] && UPLOAD=true

BUILD_NUMBER="${BUILD_NUMBER:-$(date +%Y%m%d%H%M)}"
ARCHIVE="build/MapleShapes.xcarchive"
EXPORT_DIR="build/export"
OPTIONS="build/ExportOptions.plist"

echo "› Generating project"
xcodegen generate --quiet

echo "› Running tests"
SIM_ID=$(xcrun simctl list devices available | grep -m1 -E '^ +iPhone' | grep -oE '[0-9A-F-]{36}')
xcodebuild test -scheme MapleShapes \
  -destination "platform=iOS Simulator,id=$SIM_ID" \
  -derivedDataPath build/DerivedData -quiet
xcrun simctl shutdown "$SIM_ID" 2>/dev/null || true

echo "› Archiving (build $BUILD_NUMBER)"
rm -rf "$ARCHIVE"
xcodebuild archive -scheme MapleShapes -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -derivedDataPath build/DerivedData \
  -allowProvisioningUpdates \
  CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
  -quiet

# Kids Category apps may not include third-party ad or analytics SDKs: stop if one slipped in.
APP_DIR="$ARCHIVE/Products/Applications/MapleShapes.app"
if /usr/libexec/PlistBuddy -c "Print :GADApplicationIdentifier" "$APP_DIR/Info.plist" >/dev/null 2>&1 \
  || ls "$APP_DIR/Frameworks" 2>/dev/null | grep -qiE 'GoogleMobileAds|UserMessagingPlatform'; then
  echo "✗ The archive contains an ad SDK. This app ships with no ads (Kids Category)." >&2
  exit 1
fi

cp scripts/ExportOptions.plist "$OPTIONS"
if $UPLOAD; then
  plutil -replace destination -string upload "$OPTIONS"
  echo "› Uploading to App Store Connect"
else
  echo "› Exporting .ipa to $EXPORT_DIR"
fi
rm -rf "$EXPORT_DIR"
xcodebuild -exportArchive \
  -archivePath "$ARCHIVE" \
  -exportOptionsPlist "$OPTIONS" \
  -exportPath "$EXPORT_DIR" \
  -allowProvisioningUpdates \
  -quiet

VERSION=$(/usr/libexec/PlistBuddy -c 'Print :ApplicationProperties:CFBundleShortVersionString' "$ARCHIVE/Info.plist")
if $UPLOAD; then
  echo "✓ Uploaded Maple Shapes & Colours $VERSION ($BUILD_NUMBER). It appears in App Store Connect › TestFlight after processing (usually 10–30 min)."
else
  echo "✓ Exported Maple Shapes & Colours $VERSION ($BUILD_NUMBER) to $EXPORT_DIR. Run with --upload to send it to App Store Connect."
fi
