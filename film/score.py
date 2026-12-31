"""Original score and foley for Bloodson, MIT. No samples. Time is in video frames."""

import wave

import numpy as np

RATE = 48000
STEP = RATE // 60
TAU = 2 * np.pi
WISH = "harbor in the bedroom at 15"
TAPS = [
    0,
    4,
    9,
    12,
    17,
    21,
    25,
    30,
    34,
    38,
    42,
    45,
    48,
    52,
    57,
    60,
    64,
    68,
    71,
    75,
    78,
    82,
    87,
    90,
    94,
    100,
    105,
]


def time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def write(path, signal):
    with wave.open(str(path), "wb") as out:
        out.setparams((2, 2, RATE, 0, "NONE", "NONE"))
        out.writeframes(np.rint(signal * 32767).astype("<i2").tobytes())


def compose(folder, short):
    bars = 10 if short else 30
    rng = np.random.default_rng(247)
    n = bars * 2 * RATE
    music, fx, drums = (np.zeros((n, 2)) for _ in range(3))
    pump = np.ones(n)

    def hit(buf, f, sound, volume, pan=0):
        i = round(f * STEP)
        size = min(n - i, len(sound))
        if size <= 1:
            return
        env = np.minimum(1, np.arange(size)[::-1] / min(480, size / 4))
        wavelet = sound[:size] * env * volume
        buf[i : i + size, 0] += wavelet * np.sqrt(1 - pan)
        buf[i : i + size, 1] += wavelet * np.sqrt(1 + pan)

    def air(t):
        return np.diff(rng.normal(size=len(t) + 1)) * 0.48

    def kick(f, gain=1):
        t = time(0.46)
        body = np.sin(TAU * (51 * t + 1.95 * (1 - np.exp(-t * 36)) + 0.22 * (1 - np.exp(-t * 330))))
        hit(drums, f, np.tanh(1.55 * body) * np.exp(-t * 9) + air(t) * np.exp(-t * 420) * 0.12, 0.64 * gain)
        i = round(f * STEP)
        pump[i : i + len(t)] *= 1 - 0.69 * gain * np.exp(-t * 10)

    def snap(f, pan=0):
        for off, p in [(0, -0.33), (0.52, 0.25), (1.1, 0.12)]:
            t = time(0.2)
            noise = rng.normal(size=len(t))
            body = np.convolve(noise, [1, 1, 0.4, -0.2, -0.9, -0.7, -0.6], "same") * 0.33
            hit(drums, f + off, body * np.exp(-t * (21 if off > 1 else 96)), 0.16, pan + p)
        t = time(0.1)
        hit(drums, f, np.sin(TAU * 188 * t) * np.exp(-41 * t), 0.19)

    def key(f, note, gain, pan, length=1, bright=1):
        t = time(length)
        w = TAU * hz(note) * t
        strike = bright * (1.7 * np.exp(-13 * t) + 0.15) * np.sin(2.005 * w)
        tone = np.sin(w + strike) + 0.43 * np.sin(0.997 * w) + 0.15 * np.sin(3 * w) * np.exp(-5 * t)
        tone *= (1 - np.exp(-t * 350)) * np.exp(-3.4 * t / length)
        hit(music, f, tone, gain, pan)
        hit(music, f + 1.4, tone, gain * 0.21, -0.87)
        hit(music, f + 2.35, tone, gain * 0.19, 0.87)
        hit(music, f + 22.5, tone, gain * 0.19, -pan)
        hit(music, f + 45, tone, gain * 0.074, pan * 0.7)

    def swell(f, length=42):
        t = time(length / 60)
        u = t / t[-1]
        a = rng.normal(size=len(t))
        hiss = np.convolve(a, np.hanning(27) / 7, "same")
        tone = np.sin(TAU * (110 * t + 440 * t * u**3))
        hit(fx, f - length, (hiss + 0.14 * tone) * u**3, 0.175, -0.33)
        hit(fx, f - length + 0.6, hiss * u**3, 0.09, 0.53)

    def switch(f, pitch, pan=0, gain=0.13):
        t = time(0.082)
        hit(
            fx,
            f,
            (
                0.8 * np.sin(TAU * pitch * t)
                + 0.43 * np.sin(TAU * pitch * 2.67 * t)
                + np.convolve(air(t), np.hanning(7) / 3, "same") * 1.5
            )
            * np.exp(-t * 128)
            * np.minimum(1, t * 2200),
            gain,
            pan,
        )
        hit(fx, f + 0.85, np.sin(TAU * pitch * 0.4 * t) * np.exp(-t * 77), gain * 0.5, pan)

    # A loose electric piano against a straight, side-chained bass and kick.
    harmony = [(38, [53, 60, 64, 69]), (34, [53, 57, 60, 62]), (31, [53, 58, 62, 69]), (33, [52, 55, 62, 69])]
    melody = [
        (0, 76),
        (22.5, 81),
        (37.5, 77),
        (75, 72),
        (98, 74),
        (135, 69),
        (158, 72),
        (202.5, 76),
        (218, 74),
    ]
    for b in range(bars):
        start = b * 120
        root, chord = harmony[b % 4]
        last = b == bars - 1
        sparse = b in ((0, 2, 8, 9) if short else (0, 7, 10, 11, 12, 20, 26, 28, 29))
        if b >= bars - 2:
            root, chord = harmony[0]
        if not last:
            for off, level, dur in [(0, 1, 2.1), (52.5, 0.49, 0.59), (82.5, 0.68, 0.87)]:
                if sparse and off:
                    continue
                for j, note in enumerate(chord):
                    key(start + off + 0.49 * j, note, 0.073 * level, -0.48 + j * 0.31, dur, 0.47)
            if b % 2 == 0 and b < bars - 2:
                for k, (off, note) in enumerate(melody):
                    if sparse and k > 2:
                        continue
                    key(start + off, note + (0 if b % 4 == 0 else -2), 0.092, (-1) ** k * 0.32, 0.68)
            for off, delta, dur in [
                (0, 0, 0.43),
                (37.5, 12, 0.14),
                (52.5, 0, 0.35),
                (82.5, 7, 0.17),
                (98, 12, 0.2),
            ]:
                if sparse and off:
                    continue
                t = time(dur)
                w = TAU * hz(root + delta) * t
                pulse = np.sin(w) + 0.35 * np.sin(2 * w) + 0.17 * np.sin(3 * w) * np.exp(-t * 12)
                hit(
                    music,
                    start + off,
                    np.tanh(pulse * 1.55)
                    * (1 - np.exp(-420 * t))
                    * np.exp(-t * 2)
                    * np.minimum(1, (dur - t) * 24),
                    0.31,
                )
        if sparse:
            if not last:
                kick(start, 0.65)
            continue
        for beat in range(4):
            f = start + beat * 30
            if beat == 3 and b % 4 == 1:
                kick(f + 7.5, 0.84)
            else:
                kick(f)
            if beat % 2:
                snap(f)
            t = time(0.19)
            for off, level, rate in [(0, 0.026, 100), (8.25, 0.019, 123), (15, 0.088, 27), (23.5, 0.034, 92)]:
                hit(drums, f + off, air(t) * np.exp(-t * rate), level, rng.uniform(-0.5, 0.5))
        if b % 4 == 3:
            for j in range(3):
                switch(start + 98 + j * 7.5, 540 + j * 82, j * 0.31 - 0.31)

    # Pans follow the app controls. Screens, percussion and the five moving
    # parts of the emblem share a 30-frame beat.
    cuts = (
        [60, 240, 480, 600, 720, 870, 1020]
        if short
        else [
            60,
            240,
            360,
            480,
            720,
            795,
            900,
            1140,
            1260,
            1380,
            1500,
            1620,
            1740,
            1980,
            2100,
            2220,
            2340,
            2520,
            2640,
            2760,
            2910,
            3060,
            3210,
            3360,
        ]
    )
    for frame in cuts:
        swell(frame, 25 if frame % 120 else 36)
    switch(2, 441, -0.22, 0.155)
    if short:
        switch(382, 770, gain=0.21)
        switch(435, 935, gain=0.18)
    else:
        for f in (
            270,
            300,
            330,
            420,
            534,
            651,
            772,
            945,
            990,
            1035,
            1093,
            1100,
            1204,
            1447,
            1668,
            1812,
            1913,
            2040,
            2184,
        ):
            switch(f, 770, gain=0.23)
        for j, offset in enumerate(TAPS):
            switch(2340 + offset, rng.uniform(560, 1020), -0.35 + j * 0.026, 0.126)
        switch(2505, 540, 0.3, 0.24)
        for k in range(2):
            for j in range(8):
                switch(
                    1522 + k * 45 + round(31 * (1 - (1 - j / 8) ** 0.6)),
                    640 + (-1) ** k * j * 62,
                    -0.52 if not k else 0.52,
                    0.08,
                )
        for j, note in enumerate([62, 69, 72, 76, 81]):
            key(3210 + j * 15, note, 0.136, -0.5 + j * 0.25, 1.2)
    for start in [720, 870] if short else [2760, 2910, 3060]:
        switch(start + 8, 1230, -0.36)
        switch(start + 16, 640, 0.36)
    for j, note in enumerate([74, 81, 88]):
        key(n // STEP - (180 if short else 240) + 15 * j, note, 0.105, -0.3 + j * 0.3, 2.75)

    # Preserve the balance between the three editable, sample-aligned stems.
    music *= pump[:, None]
    mix = music + drums + fx
    gain = np.minimum(1, np.arange(n)[::-1] / RATE) ** 2
    gain *= np.clip((np.arange(n) - 1200) / 330, 0, 1)
    gain *= 0.74 / np.max(np.abs(mix))
    for label, track in [("keys", music), ("kit", drums), ("foley", fx)]:
        write(folder / f"{label}.wav", track * gain[:, None])
