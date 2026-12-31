#!/bin/bash
# Builds dist/Bloodson.app and its zip.
#   SIGN_IDENTITY  certificate to sign with; "-" (the default) signs ad hoc, for local use only
#   SIGN_KEYCHAIN  keychain that holds it, when it is not in the default list
#   NOTARY_KEY     file with an App Store Connect key; with NOTARY_KEY_ID and NOTARY_ISSUER, Apple notarizes the app
set -euo pipefail
cd "$(dirname "$0")/.."
BLOOD="${BLOOD:-$HOME/.blood/bin/blood}"
version="$(scripts/version.sh)"
base="${version%%-*}"
app=dist/Bloodson.app
rm -rf dist
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
"$BLOOD" build main.blood --release --opt z --lto full -o "$app/Contents/MacOS/Bloodson"
[ -f assets/icon/AppIcon.icns ] && cp assets/icon/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>app.bloodson</string>
  <key>CFBundleName</key><string>Bloodson</string>
  <key>CFBundleDisplayName</key><string>Bloodson</string>
  <key>CFBundleExecutable</key><string>Bloodson</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$base</string>
  <key>LSMinimumSystemVersion</key><string>15.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSLocalNetworkUsageDescription</key><string>Bloodson finds and controls the speakers on your home network.</string>
  <key>NSAudioCaptureUsageDescription</key><string>Bloodson plays the sound of this Mac on your speakers, only while you have that turned on.</string>
  <key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><true/></dict>
  <key>NSBonjourServices</key><array><string>_sonos._tcp</string></array>
</dict></plist>
PLIST
args=(--force --options runtime --sign "${SIGN_IDENTITY:--}")
[ -n "${SIGN_KEYCHAIN:-}" ] && args+=(--keychain "$SIGN_KEYCHAIN")
[ -n "${NOTARY_KEY:-}" ] && args+=(--timestamp)
codesign "${args[@]}" "$app"
codesign --verify --strict "$app"
zip="Bloodson-$version-macos-arm64.zip"
ditto -c -k --keepParent "$app" "dist/$zip"
if [ -n "${NOTARY_KEY:-}" ]; then
  auth=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
  # `submit --wait` ends well for a rejected app too, so the status is read.
  reply="$(xcrun notarytool submit "dist/$zip" "${auth[@]}" --wait --timeout 20m --output-format json)"
  echo "$reply"
  if [ "$(plutil -extract status raw - <<< "$reply")" != Accepted ]; then
    xcrun notarytool log "$(plutil -extract id raw - <<< "$reply")" "${auth[@]}"
    exit 1
  fi
  # The approval travels inside the app, so the first start needs no network.
  xcrun stapler staple "$app"
  rm "dist/$zip"
  ditto -c -k --keepParent "$app" "dist/$zip"
  spctl --assess --type execute --verbose "$app"
fi
(cd dist && shasum -a 256 "$zip" > "$zip.sha256")
echo "$app $version"
