# Bloodson on your desktop

The Bloodson mark is a set of raised keys on a spinning record. Cut to Now
Playing, jump to a lyric, browse from artist to album and edit the queue.
Use media keys, let Apple Music refill the queue and save radio favorites.
See a week of local history, group rooms, change speaker settings and set
quiet hours. A dinner scene leads to the announcement panel. The last two actions
send computer audio to the speakers from the CLI and set a sleep timer via
an MCP tool. The spectrum is drawn from the score in 24 frequency bands.

| Edition | Run time | Frame | Project |
| --- | --- | --- | --- |
| [Full film](renders/bloodson.mp4) | 60s | 1920 × 1080, 60 fps | album |
| [Website and README](../docs/bloodson.mp4) | 60s | 1280 × 720, 30 fps | album |
| [X](renders/x.mp4) | 20s | 1920 × 1080, 60 fps | feed |
| [LinkedIn](renders/linkedin.mp4) | 20s | 1080 × 1080, 60 fps | single |
| [TikTok](renders/tiktok.mp4) | 20s | 1080 × 1920, 60 fps | portrait |
| [TikTok with voiceover · prototype story](renders/tiktok-voiceover.mp4) | 20s | 1080 × 1920, 60 fps | portrait recut |
| [TikTok with voiceover · CPU and memory](renders/tiktok-voiceover-benchmarks.mp4) | 20s | 1080 × 1920, 60 fps | portrait |

[Poster](renders/poster.jpg) · [English sound captions](../docs/bloodson.vtt) · [Chapters](../docs/bloodson-chapters.vtt)

X cuts from the close-up to the app at two seconds, then opens an album
from its artist page. LinkedIn shows a week of listening history and TikTok
jumps to a line in synced lyrics. The portrait layout keeps the UI
away from the share controls and captions.

The two narrated cuts share [English captions](renders/tiktok-voiceover.srt)
and a voiceover generated with Roderik’s ElevenLabs voice. The prototype
story follows his account of building Bloodson and ends on synced lyrics.
The CPU and memory cut keeps the original TikTok visuals. All other editions
use music and sound effects alone.

## Measurements on screen

At 0:46 the full film compares CPU time, memory, thread count and size on disk.
The short cuts except the prototype story show CPU and memory at 0:12.
The measurements come from the
[README benchmark](../README.md#compared-with-the-official-app) on 31 December
2026. Processor time is for 30 seconds of playback with the screen locked and the firewall on,
converted to milliseconds. Memory shows physical footprint in this run.
The apps had different uptimes, shown beside the figures. The official app
was already open for 14 days and 20 hours, so these values cannot establish
a difference in fresh-start memory. Each chart has its own linear scale.

## Rebuild on Apple silicon

Use the [signed Bloodshot CLI](https://github.com/anomalyco/bloodshot/tree/dev)
(dev release `0.0.0-dev-706`), Python 3.15, librsvg (`rsvg-convert`), jq, FFmpeg
with VideoToolbox (including the `scale_vt` filter) and the standard macOS system fonts. The build uses no
Blood compiler and does not launch the controller. Start at the repository
root and use a fresh output folder outside the checkout.

```sh
export PATH="$HOME/.local/bin:$PATH"
out="$(mktemp -d "$HOME/Movies/Bloodson.XXXXXX")"
python3 -m venv "$out/venv"
"$out/venv/bin/pip" install -r film/requirements.txt
"$out/venv/bin/python" film/studio.py "$out" bridge single3d finale up upend quick --taps 4
"$out/venv/bin/python" film/cut.py "$out"
film/master.sh "$out"
film/encode.sh "$out" master
film/encode.sh "$out" hd
PYTHON="$out/venv/bin/python" film/encode.sh "$out" web
film/encode.sh "$out" x
film/encode.sh "$out" linkedin
film/encode.sh "$out" tiktok
"$out/venv/bin/python" film/check.py "$out"
for video in "$out/Bloodson.mp4" docs/bloodson.mp4 film/renders/*.mp4; do
    bloodshot qa --video "$video" --check-audio
done
```

The commands rebuild the instrumental editions. The narrated TikTok cuts
are finished exports. The raw voice recording is private.

The checked-in editions reuse unchanged footage from the previous cut.
The commands above render every shot from source, so a rebuild can differ
in compression while keeping the same frames, timing and mix.

The master command writes a 1920 × 1080, 60 fps, 32 Mbps MP4 and PNG poster
to the output folder. The other commands replace the checked-in deliveries.
The web copy has a front-loaded MP4 index for streaming. GitHub gets a
separate [linked poster](../docs/bloodson-watch.jpg) with a play button.
Pages copies the whole `docs` directory into the site at deploy time.

## Edit the film

- [studio.metal](studio.metal) defines the geometry, lights and camera.
  [studio.py](studio.py) writes silent ProRes clips. For a lighting test, use
  `film/studio.py "$out" bridge --frames 0 60 160` with the same Python.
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
player, search, grouping, sound, alarms and scenes. The additional
[demo captures](demo/) are from Bloodson on Linux. The film crops the
announcement panel to the controls and omits its former help text.
The CLI and MCP shots illustrate the [actual interface](../terminal.blood)
using computer audio and a 30-minute sleep timer. The commands are typeset,
never executed. Lyrics, queue and room controls are enlarged animations of
[the UI](../view.blood), with secondary controls omitted for readability.
Bloodson is independent of Sonos, Inc.
