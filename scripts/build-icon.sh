#!/bin/bash
# Rebuild the legacy macOS icon from the SVG layers.
set -euo pipefail
cd "$(dirname "$0")/../assets/icon"

work=$(mktemp -d .build-icon.XXXXXXXX)
trap 'rm -rf "$work"' EXIT
iconset="$work/AppIcon.iconset"
mkdir "$iconset"

for points in 16 32 128 256 512; do
    for scale in 1 2; do
        pixels=$((points * scale))
        suffix=
        if (( scale == 2 )); then suffix=@2x; fi

        # Give the tile a crisp 1 px inset at 16 px and 2 px at 32 px.
        box="0 0 1024 1024"
        if (( pixels <= 32 )); then box="41 41 942 942"; fi
        if (( pixels == 16 )); then
            printf '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16"><svg viewBox="%s">%s</svg>%s</svg>\n' \
                "$box" "$(<background.svg)" "$(<levels-16.svg)"
        else
            printf '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s">%s%s%s</svg>\n' \
                "$box" "$(<background.svg)" "$(<middle.svg)" "$(<foreground.svg)"
        fi | rsvg-convert -w "$pixels" -h "$pixels" \
            -o "$iconset/icon_${points}x${points}${suffix}.png"
    done
done
iconutil -c icns "$iconset" -o AppIcon.icns
