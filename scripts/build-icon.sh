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
iconutil -c icns "$iconset" -o "$work/raw.icns"
# Drop duplicate 256/512 @2x chunks (ic13/ic14 mirror ic08/ic09) and encode large chunks as high-quality JP2.
python3 - "$work/raw.icns" "$work" AppIcon.icns <<'PY'
import os, struct, subprocess, sys
src, work, dst = sys.argv[1], sys.argv[2], sys.argv[3]
data = open(src, 'rb').read()
off, chunks = 8, {}
while off < len(data):
    tag = data[off:off+4].decode('latin1')
    sz = struct.unpack('>I', data[off+4:off+8])[0]
    chunks[tag] = data[off+8:off+sz]
    off += sz
out = []
for tag in ('ic04', 'ic05', 'ic11', 'ic12', 'ic07', 'ic08', 'ic09', 'ic10'):
    b = chunks[tag]
    if tag in ('ic08', 'ic09', 'ic10'):
        pin, pout = os.path.join(work, f'{tag}.png'), os.path.join(work, f'{tag}.jp2')
        open(pin, 'wb').write(b)
        subprocess.check_call(['sips', '-s', 'format', 'jp2', '-s', 'formatOptions', 'high', pin, '--out', pout], stdout=subprocess.DEVNULL)
        b = open(pout, 'rb').read()
    out.append(tag.encode('latin1') + struct.pack('>I', len(b) + 8) + b)
body = b''.join(out)
open(dst, 'wb').write(b'icns' + struct.pack('>I', len(body) + 8) + body)
PY
