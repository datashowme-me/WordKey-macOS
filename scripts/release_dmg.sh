#!/usr/bin/env bash
set -euo pipefail

# Production macOS DMG packager + optional Developer ID signing & Apple Notarization
# Usage (local unsigned/ad-hoc test):
#   ./scripts/release_dmg.sh
# Usage (signed + Apple Notarized for GitHub Releases):
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" \
#   NOTARY_PROFILE="fountype-notary" \
#   ./scripts/release_dmg.sh
#
# One-time notarytool keychain profile setup:
#   xcrun notarytool store-credentials "fountype-notary" \
#     --apple-id "you@example.com" --team-id "YOURTEAMID" --password "app-specific-password"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/Fountype.app"
VERSION="${VERSION:-1.0.0}"
DMG_NAME="Fountype-${VERSION}-arm64.dmg"
DMG_PATH="$BUILD_DIR/$DMG_NAME"
STAGING_DIR="$(mktemp -d /tmp/fountype-dmg.XXXXXX)"
trap 'rm -rf "$STAGING_DIR"' EXIT

if [[ "${SKIP_BUILD:-0}" != "1" ]]; then
  echo "==> 1. Building Release Fountype.app..."
  "$SCRIPT_DIR/build_app.sh"
fi

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "==> 2. Signing Fountype.app with Developer ID & Hardened Runtime..."
  codesign --force --deep --options runtime --timestamp \
    --entitlements "$ROOT_DIR/Config/Fountype-Direct.entitlements" \
    --sign "$SIGN_IDENTITY" \
    "$APP_BUNDLE"
  codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"
else
  echo "==> 2. Skipping Developer ID signing (set SIGN_IDENTITY to sign for GitHub Releases)."
fi

echo "==> 3. Creating compressed macOS DMG ($DMG_NAME)..."
rm -f "$DMG_PATH"
cp -R "$APP_BUNDLE" "$STAGING_DIR/Fountype.app"
ln -s /Applications "$STAGING_DIR/Applications"

hdiutil create \
  -volname "Fountype 思涌" \
  -srcfolder "$STAGING_DIR" \
  -ov -format UDZO \
  -imagekey zlib-level=9 \
  "$DMG_PATH"

if [[ -n "${SIGN_IDENTITY:-}" ]]; then
  echo "==> 4. Signing DMG..."
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$DMG_PATH"
fi

if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> 5. Submitting DMG for Apple Notarization (profile: $NOTARY_PROFILE)..."
  xcrun notarytool submit "$DMG_PATH" --keychain-profile "$NOTARY_PROFILE" --wait
  echo "==> 6. Stapling notarization ticket..."
  xcrun stapler staple "$DMG_PATH"
  xcrun stapler validate "$DMG_PATH"
  spctl -a -t open --context context:primary-signature -v "$DMG_PATH" || true
else
  echo "==> 5. Skipping Apple Notarization (set NOTARY_PROFILE to notarize & staple)."
fi

echo "==> Done! Release DMG ready at:"
echo "    $DMG_PATH"
ls -lh "$DMG_PATH"
