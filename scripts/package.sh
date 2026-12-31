#!/bin/bash
# Builds dist/Bloodson.app and its zip.
#   SIGN_IDENTITY  certificate to sign with; "-" (the default) signs ad hoc, for local use only
#   SIGN_KEYCHAIN  keychain that holds it, when it is not in the default list
set -euo pipefail
cd "$(dirname "$0")/.."
BLOOD="${BLOOD:-$HOME/.blood/bin/blood}"
version="$(sed -n 's/.*VERSION: str = "\(.*\)"/\1/p' version.blood)"
base="$version"
build="$(sed -n 's/.*BUILD: u64 = \([0-9]*\)$/\1/p' version.blood)"
# The same name that version.blood gives a nightly.
[ "$build" = 0 ] || version="${base%.*}.$((${base##*.} + 1))-nightly.$build"
app=dist/Bloodson.app
rm -rf dist
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
"$BLOOD" build main.blood --release -o "$app/Contents/MacOS/Bloodson"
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
  <key>NSBonjourServices</key><array><string>_sonos._tcp</string></array>
</dict></plist>
PLIST
args=(--force --options runtime --sign "${SIGN_IDENTITY:--}")
[ -n "${SIGN_KEYCHAIN:-}" ] && args+=(--keychain "$SIGN_KEYCHAIN")
codesign "${args[@]}" "$app"
codesign --verify --strict "$app"
zip="Bloodson-$version-macos-arm64.zip"
ditto -c -k --keepParent "$app" "dist/$zip"
(cd dist && shasum -a 256 "$zip" > "$zip.sha256")
echo "$app $version"
