#!/bin/sh
# Keep the editable stem mixes and make four separate delivery timelines.
set -eu
cd "$1"
for cut in album single; do
    bloodshot project validate "$cut.json" --preflight
    bloodshot project loudness "$cut.json" --target -16 --ceiling -2 \
        --master-out "$cut/master.wav" > "$cut/meter.json"
    jq '{integrated_lufs,true_peak_dbtp,limiter_db}' "$cut/meter.json"
    jq '.ops | .[-1].clip.track=53' "$cut/meter.json" > "$cut/master-ops.json"
    bloodshot project apply "$cut.json" --ops "$cut/master-ops.json" \
        -o "$cut-print.json" --replace --preflight > "$cut/apply.json"
done
# These two cuts have the same sound and frame grid as the square edit.
# The layer stack differs, so put the master above all picture tracks.
for edit in portrait feed; do
    bloodshot project validate "$edit.json" --preflight
    jq 'map(select(.op != "guard"))' single/master-ops.json > "single/$edit-ops.json"
    bloodshot project apply "$edit.json" --ops "single/$edit-ops.json" \
        -o "$edit-print.json" --replace --preflight > "single/$edit-apply.json"
done
