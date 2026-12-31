#!/bin/bash
# Installs Bloodson for the current user, under ~/.local. Run it again to update.
set -euo pipefail
cd "$(dirname "$0")"
share="${XDG_DATA_HOME:-$HOME/.local/share}"
mkdir -p "$share/bloodson" "$share/applications" "$share/icons/hicolor/256x256/apps" "$HOME/.local/bin"
install -m 755 Bloodson "$share/bloodson/Bloodson"
install -m 644 symbols.ttf "$share/bloodson/symbols.ttf"
install -m 644 bloodson.png "$share/icons/hicolor/256x256/apps/bloodson.png"
sed "s|^Exec=.*|Exec=\"$share/bloodson/Bloodson\"|" bloodson.desktop > "$share/applications/bloodson.desktop"
ln -sf "$share/bloodson/Bloodson" "$HOME/.local/bin/Bloodson"
ln -sf "$share/bloodson/Bloodson" "$HOME/.local/bin/bloodson"
echo "Installed. Start Bloodson from your applications."
