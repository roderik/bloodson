"""Render the original 3D set to silent, frame-addressable plates for Bloodshot."""

import argparse
import struct
import subprocess
from pathlib import Path

import Metal
import objc
from PIL import Image


class Studio:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.device = Metal.MTLCreateSystemDefaultDevice()
        self.queue = self.device.newCommandQueue()
        lib, error = self.device.newLibraryWithSource_options_error_(
            Path(__file__).with_suffix(".metal").read_text(), None, None
        )
        if not lib:
            raise ValueError(error)
        self.pipeline, error = self.device.newComputePipelineStateWithFunction_error_(
            lib.newFunctionWithName_("expose"), None
        )
        if error:
            raise ValueError(error)
        self.buf = self.device.newBufferWithLength_options_(4 * w * h, Metal.MTLResourceStorageModeShared)

    def draw(self, f, shot, taps):
        with objc.autorelease_pool():
            cmd = self.queue.commandBuffer()
            enc = cmd.computeCommandEncoder()
            enc.setComputePipelineState_(self.pipeline)
            enc.setBuffer_offset_atIndex_(self.buf, 0, 0)
            enc.setBytes_length_atIndex_(struct.pack("5I", self.w, self.h, f, shot, taps), 20, 1)
            enc.dispatchThreads_threadsPerThreadgroup_((self.w, self.h, 1), (16, 8, 1))
            enc.endEncoding()
            cmd.commit()
            cmd.waitUntilCompleted()
            if cmd.error():
                raise ValueError(cmd.error())
            return self.buf.contents().as_buffer(4 * self.w * self.h)


SHOTS = {
    "needle": (0, 330),
    "bridge": (1, 240),
    "single3d": (2, 240),
    "finale": (3, 240),
    "macro": (5, 120),
    "up": (6, 240),
    "upmacro": (7, 120),
    "upend": (8, 240),
    "quick": (9, 120),
}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=Path)
    parser.add_argument("shots", nargs="+", choices=SHOTS)
    parser.add_argument("--frames", type=int, nargs="+")
    parser.add_argument("--taps", type=int, default=3)
    args = parser.parse_args()
    for name in args.shots:
        which, n = SHOTS[name]
        h = 540 if args.frames else 1080
        w = h if which in (2, 5, 6, 7, 8) else h * 16 // 9
        if which in (6, 7, 8):
            h = w * 16 // 9
        rig = Studio(w, h)
        if args.frames:
            for f in args.frames:
                im = Image.frombytes("RGBA", (w, h), bytes(rig.draw(f, which, args.taps)))
                im.save(args.folder / f"{name}-{f}.png")
        else:
            cmd = [
                "ffmpeg",
                "-v",
                "error",
                "-y",
                "-f",
                "rawvideo",
                "-pix_fmt",
                "rgba",
                "-s",
                f"{w}x{h}",
                "-r",
                "60",
                "-i",
                "-",
                "-an",
                "-c:v",
                "prores_videotoolbox",
                "-profile:v",
                "3",
                "-pix_fmt",
                "yuv422p10le",
                "-color_primaries",
                "bt709",
                "-color_trc",
                "bt709",
                "-colorspace",
                "bt709",
                str(args.folder / f"{name}.mov"),
            ]
            with subprocess.Popen(cmd, stdin=subprocess.PIPE) as process:
                for f in range(n):
                    process.stdin.write(rig.draw(f, which, args.taps))
                    if f % 60 == 0:
                        print(name, f, flush=True)
                process.stdin.close()
                if process.wait():
                    raise SystemExit(process.returncode)
