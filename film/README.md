# Bloodson • One song, two rooms

The Bloodson mark becomes a set of raised keys on a vinyl record. They hit
in sequence. A sleeve assembles inside Now Playing, then the rings of the
Harbor Jazz cover split into two synchronized records with independent volume.

| Edition | Run time | Frame | Project |
| --- | --- | --- | --- |
| [Full film](renders/bloodson.mp4) | 60s | 1920 × 1080, 60 fps | album |
| [Website and README](../docs/bloodson.mp4) | 60s | 1280 × 720, 30 fps | album |
| [X](renders/x.mp4) | 20s | 1920 × 1080, 60 fps | feed |
| [LinkedIn](renders/linkedin.mp4) | 20s | 1080 × 1080, 60 fps | single |
| [TikTok](renders/tiktok.mp4) | 20s | 1080 × 1920, 60 fps | portrait |

[Poster](renders/poster.jpg) · [English sound captions](../docs/bloodson.vtt)

X cuts from the close-up to the app at two seconds. The square and portrait
edits go straight into the command palette. The portrait layout keeps the UI
away from the share controls and captions. All four editions carry the story
through pictures and type, with no narration.

## Measurements on screen

At 0:40 the full film compares CPU time, memory and size on disk. The short
cuts show CPU and memory at 0:11. The measurements come from the
[README benchmark](../README.md#compared-with-the-official-app) on 31 December
2026. Processor time is for 30 seconds of playback with the clock active,
converted to milliseconds. Memory shows physical footprint in this run.
The apps had different uptimes, shown beside the figures. The official app
was already open for 14 days and 20 hours, so these values cannot establish
a difference in fresh-start memory. Each chart has its own linear scale.

## Rebuild on Apple silicon

Use the [signed Bloodshot CLI](https://github.com/anomalyco/bloodshot/tree/dev)
(dev release `0.0.0-dev-706`), Python 3.15, librsvg (`rsvg-convert`), jq, FFmpeg
with VideoToolbox and the standard macOS system fonts. The build uses no
Blood compiler and does not launch the controller. Start at the repository
root and use a fresh output folder outside the checkout.

```sh
export PATH="$HOME/.local/bin:$PATH"
out="$(mktemp -d "$HOME/Movies/Bloodson.XXXXXX")"
python3 -m venv "$out/venv"
"$out/venv/bin/pip" install -r film/requirements.txt
"$out/venv/bin/python" film/studio.py "$out" needle bridge single3d finale macro up upmacro upend quick --taps 4
"$out/venv/bin/python" film/cut.py "$out"
film/master.sh "$out"
film/encode.sh "$out" master
film/encode.sh "$out" hd
film/encode.sh "$out" web
film/encode.sh "$out" x
film/encode.sh "$out" linkedin
film/encode.sh "$out" tiktok
for video in "$out/Bloodson.mp4" docs/bloodson.mp4 film/renders/*.mp4; do
    bloodshot qa --video "$video" --check-audio
done
```

The master command writes a 1920 × 1080, 60 fps, 32 Mbps MP4 and PNG poster
to the output folder. The other commands replace the checked-in deliveries.
The web copy has a front-loaded MP4 index for streaming. Pages copies the
whole `docs` directory into the site at deploy time.

## Edit the film

- [studio.metal](studio.metal) defines the geometry, lights and camera.
  [studio.py](studio.py) writes silent ProRes clips. For a lighting test, use
  `film/studio.py "$out" needle --frames 0 60 180` with the same Python.
- [art.py](art.py) prepares the demo artwork. [cut.py](cut.py) builds four
  editable Bloodshot projects with frame numbers, markers, movement and
  compositing. Pass `--reuse` to keep existing artwork and stems.
- [score.py](score.py) synthesizes keys, percussion and effects. One beat at
  120 BPM lasts 30 frames. Each frame spans 800 stereo samples at 48 kHz.
  [master.sh](master.sh) uses Bloodshot to master those stems to −16 LUFS
  with a −2 dBTP ceiling. The three shorts share one mix. The `-print.json`
  timelines play the mastered track with the original stems muted.
- [encode.sh](encode.sh) renders each timeline in Bloodshot and makes the
  web delivery with FFmpeg. Keep the captions in sync if timing changes.

## Sources and rights

The original synthesized score, effects, artwork code and timelines are
available under the repository's [MIT license](../LICENSE). No sampled
recordings, third-party covers or font files are bundled. The mark follows
[the icon](../assets/icon/), the wordmark comes from [the site](../site/wordmark.svg),
and the covers and invented names come from [demo mode](../demo.blood).
[Demo screenshots](../docs/) supply Now Playing, the command panel, mini
player and scenes. Queue and room controls are enlarged animations of
[the UI](../view.blood), with secondary controls omitted for readability.
Bloodson is independent of Sonos, Inc.
