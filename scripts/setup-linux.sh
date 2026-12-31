#!/bin/bash
# Installs what the window needs to build on Debian or Ubuntu, and a software renderer for tests without a graphics card. Run as root or with sudo rights.
set -euo pipefail
sudo=""; [ "$(id -u)" = 0 ] || sudo=sudo
$sudo apt-get update -qq
$sudo apt-get install -y -qq --no-install-recommends ca-certificates curl git unzip clang-19 lld-19 pkg-config libwayland-dev libxkbcommon-dev \
  libxcb1-dev libxcb-randr0-dev libfreetype-dev libharfbuzz-dev libfontconfig-dev libdbus-1-dev mesa-vulkan-drivers > /dev/null
case "$(uname -m)" in
  x86_64) sha=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a ;;
  aarch64) sha=015fcdf1dbae82e614a783cc38017e5399ae0927a889fe9b69c9b664bc61b47a ;;
esac
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fsSL --retry 3 "https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-$(uname -m)-release.zip" -o "$work/wgpu.zip"
echo "$sha  $work/wgpu.zip" | sha256sum -c - > /dev/null
unzip -q "$work/wgpu.zip" -d "$work/wgpu"
$sudo mkdir -p /usr/local/include /usr/local/lib
$sudo cp -r "$work/wgpu/include/webgpu" /usr/local/include/
# Only the static library, so that the program carries it.
$sudo cp "$work/wgpu/lib/libwgpu_native.a" /usr/local/lib/
# The toolkit uses C23 `#embed`, which the default clang of Ubuntu 24.04 does not know.
$sudo ln -sf "$(command -v clang-19)" /usr/local/bin/clang
$sudo ln -sf "$(command -v ld.lld-19)" /usr/local/bin/ld.lld
