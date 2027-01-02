#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/Fountype.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RES_DIR="$CONTENTS_DIR/Resources"

echo "==> 1. Building Fountype (思涌) native Swift release binary..."
cd "$ROOT_DIR"
SDK_26="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
if [[ -d "$SDK_26" ]] && [[ ! -f "/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/libSwiftUIMacros.dylib" ]]; then
  export SDKROOT="$SDK_26"
  echo "    Using SDK: $SDKROOT"
fi
swift build --disable-sandbox -c release

BIN_PATH="$(swift build --disable-sandbox -c release --show-bin-path)/Fountype"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "Error: compiled binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "==> 2. Generating native macOS AppIcon.icns..."
ICON_SRC="$ROOT_DIR/Resources/icon/fountype_icon_source.jpg"
mkdir -p "$BUILD_DIR"
swift "$SCRIPT_DIR/make_icon.swift" "$ICON_SRC" "$BUILD_DIR/AppIcon.icns"

echo "==> 3. Assembling Fountype.app bundle..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RES_DIR/dicts"

cp "$BIN_PATH" "$MACOS_DIR/Fountype"
chmod +x "$MACOS_DIR/Fountype"
cp "$BUILD_DIR/AppIcon.icns" "$RES_DIR/AppIcon.icns"
rm -f "$BUILD_DIR/AppIcon.icns"

# Bundle MIT-licensed offline dictionaries, original passages & Apple PrivacyInfo manifest
cp -R "$ROOT_DIR/Resources/dicts/." "$RES_DIR/dicts/"
cp "$ROOT_DIR/Resources/PrivacyInfo.xcprivacy" "$RES_DIR/PrivacyInfo.xcprivacy"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleDisplayName</key>
    <string>Fountype</string>
    <key>CFBundleExecutable</key>
    <string>Fountype</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>me.datashowme.fountype</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>Fountype</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$(VERSION)</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.education</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>ITSAppUsesNonExemptEncryption</key>
    <false/>
    <key>NSHumanReadableCopyright</key>
    <string>© 2027 Fountype 思涌. All rights reserved.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

VERSION="${VERSION:-1.0.0}"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$CONTENTS_DIR/Info.plist" >/dev/null

echo "==> 4. Ad-hoc signing Fountype.app..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "==> Done! App bundle ready at:"
echo "    $APP_BUNDLE"
du -sh "$APP_BUNDLE"
