#!/bin/sh
# Run from the repository root. Keep the high-bitrate master outside Git.
set -eu
out=$1
mkdir -p film/renders
render() {
    bloodshot project render "$out/$1-print.json" --engine metal \
        --codec h264_videotoolbox --video-mbps "$2" --progress --replace -o "$3"
}
case "$2" in
    x) render feed 13 film/renders/x.mp4 ;;
    linkedin) render single 9 film/renders/linkedin.mp4 ;;
    tiktok) render portrait 13 film/renders/tiktok.mp4 ;;
    master)
        render album 32 "$out/Bloodson.mp4"
        bloodshot project still "$out/album-print.json" --at f113 --replace -o "$out/Bloodson-poster.png"
        ;;
    hd)
        ffmpeg -v error -y -i "$out/Bloodson.mp4" -codec:v libx264 -threads 2 -preset fast -crf 18 \
            -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 \
            -codec:a copy -movflags +faststart -map_metadata -1 film/renders/bloodson.mp4
        ;;
    web)
        ffmpeg -v error -y -i "$out/Bloodson.mp4" -vf 'fps=30,scale=1280:720:flags=lanczos' \
            -codec:v libx264 -threads 2 -preset fast -crf 21 -pix_fmt yuv420p -color_primaries bt709 \
            -color_trc bt709 -colorspace bt709 -codec:a copy -movflags +faststart \
            -map_metadata -1 docs/bloodson.mp4
        ffmpeg -v error -y -ss 3.50 -i "$out/Bloodson.mp4" -frames:v 1 -q:v 2 \
            -vf 'scale=1440:810:flags=lanczos' docs/bloodson-film.jpg
        ffmpeg -v error -y -i "$out/Bloodson-poster.png" -frames:v 1 -q:v 2 film/renders/poster.jpg
        ;;
    *) echo "usage: film/encode.sh EXPORT_FOLDER master|hd|web|x|linkedin|tiktok" >&2; exit 2 ;;
esac
