"""Check delivered files, scene timing and the benchmark against this checkout."""

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def check_edit(out, name):
    project = json.loads((out / f"{name}-print.json").read_text())
    full = name == "album"
    frames = 3600 if full else 1200
    assert all(f % 30 == 0 for f in project["markers"].values()), f"{name}: off-beat cut"
    assert project["markers"]["CPU"] == (2640 if full else 720)
    backgrounds = sorted((c["at"], c["duration"]) for c in project["clips"] if c["track"] == 0)
    position = 0
    for start, duration in backgrounds:
        assert start == position, f"{name}: picture gap or overlap at frame {position}"
        position += duration
    assert position == frames
    mix = [c for c in project["clips"] if c.get("audio")]
    assert len(mix) == 1 and mix[0]["src"] == "master" and mix[0]["duration"] == frames

    # In particular, catch a measurement update on main before re-exporting.
    readme = (ROOT / "README.md").read_text().replace("**", "")
    lines = {m["text"] for m in project["media"].values() if isinstance(m, dict) and "text" in m}
    for row in ["Memory", "Processor time in 30 s"] + (["Size on disk"] if full else []):
        raw = next(s for s in readme.splitlines() if s.startswith(f"| {row} |"))
        for value in raw.split("|")[2:4]:
            label = value.strip()
            if label.endswith(" s"):
                label = f"{float(label[:-2]) * 1000:g} ms"
            assert label in lines, f"{name}: missing {label} from {row}"
    print(name, frames, "frames on the beat, current benchmark")


def check_video(path, w, h, fps, duration):
    result = subprocess.check_output(["ffprobe", "-v", "error", "-show_streams", "-of", "json", path])
    video, audio = json.loads(result)["streams"]
    assert (video["width"], video["height"], video["avg_frame_rate"]) == (w, h, f"{fps}/1")
    assert (video["codec_name"], video["pix_fmt"], int(video["nb_frames"])) == (
        "h264",
        "yuv420p",
        fps * duration,
    )
    assert (audio["codec_name"], audio["channels"], audio["sample_rate"]) == ("aac", 2, "48000")
    assert abs(float(audio["duration"]) - duration) < 0.03
    print(path.name, w, h, fps, duration)


def seconds(stamp):
    m, s = stamp.split(":")
    return 60 * int(m) + float(s)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    for cut in ("album", "feed", "portrait", "single"):
        check_edit(out, cut)
    renders = ROOT / "film/renders"
    check_video(out / "Bloodson.mp4", 1920, 1080, 60, 60)
    check_video(renders / "bloodson.mp4", 1920, 1080, 60, 60)
    check_video(renders / "x.mp4", 1920, 1080, 60, 20)
    check_video(renders / "linkedin.mp4", 1080, 1080, 60, 20)
    check_video(renders / "tiktok.mp4", 1080, 1920, 60, 20)
    web = ROOT / "docs/bloodson.mp4"
    check_video(web, 1280, 720, 30, 60)
    data = web.read_bytes()
    assert 0 < data.find(b"moov") < data.find(b"mdat"), "Web MP4 needs faststart"
    for track in ["bloodson.vtt", "bloodson-chapters.vtt"]:
        cues = (web.parent / track).read_text()
        last = 0
        for a, b in re.findall(r"(\d+:\d+\.\d+) --> (\d+:\d+\.\d+)", cues):
            assert last <= seconds(a) < seconds(b) <= 60
            last = seconds(b)
        assert last == 60
