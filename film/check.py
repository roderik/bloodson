"""Check delivered files, scene timing and the benchmark against this checkout."""

import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def check_edit(out, name):
    project = json.loads((out / f"{name}-print.json").read_text())
    readme = (ROOT / "README.md").read_text().replace("**", "")
    full = name == "album"
    frames = 3600 if full else 1200
    assert all(f % 30 == 0 for f in project["markers"].values()), f"{name}: off-beat cut"
    markers = project["markers"]
    expected = {
        "album": {"Lyrics", "Artist", "Album", "History", "QuietHours", "Speaker", "Terminal", "Agent"},
        "feed": {"Artist", "Album"},
        "portrait": {"Lyrics"},
        "single": {"History"},
    }
    assert expected[name] <= markers.keys(), f"{name}: missing {expected[name] - markers.keys()}"
    if full:
        chapter_file = (ROOT / "docs/bloodson-chapters.vtt").read_text()
        starts = re.findall(r"^(\d+:\d+\.\d+) -->", chapter_file, re.MULTILINE)
        chapters = {round(seconds(start) * 60) for start in starts}
        assert chapters <= set(markers.values()), "chapter without a matching shot"
        for scene in ("Lyrics", "Artist", "History", "QuietHours", "CPU"):
            assert markers[scene] in chapters, f"missing chapter for {scene}"
        site = (ROOT / "site/index.html").read_text()
        seek = markers["CPU"] // 60
        assert f"bloodson.mp4#t={seek}" in site and f"?t={seek}#film" in readme
        assert "docs/bloodson-watch.jpg" in readme and (ROOT / "docs/bloodson-watch.jpg").is_file()
        assert 'id="film"' in site and 'src="docs/bloodson.mp4"' in site
        for sec in re.findall(r'href="docs/bloodson.mp4#t=(\d+)"', site):
            assert int(sec) * 60 in markers.values(), f"site link without a shot at {sec}s"
        assert f"Watch the comparison at 0:{seek:02}" in site
    else:
        assert markers["CPU"] == 720
    backgrounds = sorted((c["at"], c["duration"]) for c in project["clips"] if c["track"] == 0)
    position = 0
    for start, duration in backgrounds:
        assert start == position, f"{name}: picture gap or overlap at frame {position}"
        position += duration
    assert position == frames
    mix = [c for c in project["clips"] if c.get("audio")]
    assert len(mix) == 1 and mix[0]["src"] == "master" and mix[0]["duration"] == frames

    # In particular, catch a measurement update on main before re-exporting.
    lines = {m["text"] for m in project["media"].values() if isinstance(m, dict) and "text" in m}
    for row in ["Memory", "Processor time in 30 s"] + (["Size on disk", "Threads"] if full else []):
        raw = next(s for s in readme.splitlines() if s.startswith(f"| {row} |"))
        for value in raw.split("|")[2:4]:
            label = value.strip()
            if row == "Threads":
                label += " threads"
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
    # A frame count alone will miss a repeated frame timestamp at an edit.
    pts = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-select_streams",
            "v:0",
            "-show_entries",
            "packet=pts",
            "-of",
            "csv=p=0",
            path,
        ]
    )
    num, den = map(int, video["time_base"].split("/"))
    times = sorted(map(int, pts.splitlines()))
    assert len(times) == fps * duration
    assert all(t * num * fps == i * den for i, t in enumerate(times)), f"{path}: irregular timestamps"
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
    for name in ("tiktok", "tiktok-voiceover", "tiktok-voiceover-benchmarks"):
        check_video(renders / f"{name}.mp4", 1080, 1920, 60, 20)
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
