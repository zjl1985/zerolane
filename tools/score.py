"""Synthesize the score and effects from oscillators and filtered noise.
Requires Python, NumPy, SciPy and ffmpeg with libvorbis. No sample libraries.
"""

import subprocess
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / "art/audio"
OUT.mkdir(parents=True, exist_ok=True)
RNG = np.random.default_rng(4139)
TAU = 2 * np.pi
BEAT = 60 / 108


def time(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def tone(pitch):
    return 440.0 * 2 ** ((pitch - 69.0) / 12)


def shape(t, rise, fall):
    return (1.0 - np.exp(-t / rise)) * np.exp(-t / fall)


def noise(t, lower, upper):
    sos = butter(3, [lower, upper], btype="bandpass", fs=RATE, output="sos")
    a = sosfilt(sos, RNG.normal(size=len(t)))
    return a / (np.std(a) + 1e-8)


def render(name, signal, gain=0.8, quality=4):
    if signal.ndim == 1:
        signal = signal[:, None]
    signal[-200:] *= np.linspace(1, 0, 200)[:, None]
    signal[:64] *= np.linspace(0, 1, 64)[:, None]
    signal *= gain / np.max(np.abs(signal))
    subprocess.run(
        [
            "ffmpeg",
            "-loglevel",
            "error",
            "-y",
            "-fflags",
            "+bitexact",
            "-f",
            "f32le",
            "-ar",
            str(RATE),
            "-ac",
            str(signal.shape[1]),
            "-i",
            "pipe:0",
            "-c:a",
            "libvorbis",
            "-q:a",
            str(quality),
            "-flags:a",
            "+bitexact",
            str(OUT / (name + ".ogg")),
        ],
        input=signal.astype("<f4").tobytes(),
        check=True,
    )


def effects():
    t = time(0.269)
    # Each burst consists of a short glassy transient and a bent sine body.
    render(
        "arc",
        (
            0.75 * np.sin(TAU * (226 * t - 32 * np.exp(-t * 28)))
            + 0.289 * np.sin(TAU * (456 * t - 15 * np.exp(-t * 37)))
        )
        * shape(t, 0.0018, 0.046)
        + noise(t, 2200, 7100) * 0.147 * np.exp(-t * 114),
    )
    t = time(0.557)
    render(
        "inbound",
        0.25 * noise(t, 400, 1597) * shape(t, 0.003, 0.079)
        + np.sin(TAU * (114 * t - 43 * np.exp(-t * 13))) * shape(t, 0.002, 0.111),
    )
    t = time(0.248)
    render(
        "spark",
        noise(t, 650, 7800) * shape(t, 0.001, 0.031) + np.sin(t * TAU * 1611) * shape(t, 0.001, 0.043),
    )
    t = time(1.69)
    body = 0.57 * noise(t, 36, 136) * shape(t, 0.042, 0.395) + 0.24 * noise(t, 143, 647) * shape(
        t, 0.011, 0.31
    )
    boom = 1.02 * np.sin(TAU * (43 * t - 9 * np.exp(-t * 21))) * shape(t, 0.002, 0.232)
    grit = 0.32 * noise(t, 680, 6666) * shape(t, 0.007, 0.153)
    for i in range(8):
        onset = RNG.uniform(0.028, 0.64)
        grit += (
            noise(t, 440, 2871) * shape(np.maximum(0.0, t - onset), 0.002, 0.088) * RNG.uniform(0.01, 0.28)
        )
    render("rupture", np.tanh((body + boom + grit) * 1.47), 0.92)
    t = time(0.76)
    render(
        "knock",
        np.tanh(
            noise(t, 55, 834) * shape(t, 0.004, 0.163) * 0.81
            + 0.091 * noise(t, 2117, 4716) * shape(t, 0.0025, 0.096)
            + np.sin(TAU * (69 * t - 13 * np.exp(-t * 31))) * shape(t, 0.004, 0.172)
        ),
        0.85,
    )
    t = time(1.64)
    render(
        "shield",
        (
            0.5 * noise(t, 411, 921)
            + np.sin(TAU * (75 * t - 9 * np.exp(-t * 28)))
            + 0.136 * np.sin(TAU * (330 * t + 31 * t * t))
        )
        * shape(t, 0.013, 0.311)
        + 0.134 * noise(t, 670, 5000) * shape(t, 0.161, 0.39),
    )
    t = time(0.524)
    render(
        "warning",
        np.sin(TAU * 882 * t) * (0.5 + 0.5 * np.sin(TAU * 7 * t)) ** 2 * shape(t, 0.018, 0.27),
        0.47,
    )
    t = time(0.12)
    render(
        "select",
        np.sin(t * TAU * 878) * shape(t, 0.002, 0.025) + 0.18 * noise(t, 3179, 9135) * np.exp(-t * 109),
        0.44,
    )
    t = time(0.378)
    render(
        "hatch",
        noise(t, 119.0, 321.0) * shape(t, 0.009, 0.082)
        + noise(t, 1188.0, 7891.0) * np.exp(-(((t - 0.127) / 0.009) ** 2)) * 0.274,
        0.67,
    )

    def chime(name, notes, space, d):
        t = time(d)
        chord = 0.0
        for j, pitch in enumerate(notes):
            a = np.maximum(t - j * space, 0.0)
            phi = TAU * tone(pitch) * a
            chord += shape(a, 0.008, d * 0.228) * (
                np.sin(phi + 0.24 * np.sin(2 * phi)) + 0.35 * np.sin(2.004 * phi) + 0.12 * np.sin(4.024 * phi)
            )
        render(name, chord, 0.72)

    chime("radio", [75, 82], 0.087, 0.283)
    chime("cache", [62, 69, 74, 76], 0.078, 1.52)
    chime("safe", [50, 57, 64, 69, 72, 76, 81], 0.187, 3.63)
    chime("lost", [45, 48, 40, 33], 0.394, 3.64)


def music(home=False):
    # The score follows the nominal 90-second run. A held encounter can loop
    # seamlessly back into the quieter opening without chasing the game clock.
    bars = 12 if home else 42
    duration = 4 * bars * BEAT
    out = np.zeros((round(duration * RATE), 2))

    def add(sound, beat, volume=1.0, pan=0.0):
        start = round(beat * BEAT * RATE)
        if start >= len(out):
            return
        sound = sound[: len(out) - start]
        if not len(sound):
            return
        out[start : start + len(sound), 0] += volume * sound * np.sqrt(1.0 - pan)
        out[start : start + len(sound), 1] += volume * sound * np.sqrt(1.0 + pan)

    def strings(pitch, beat, dur, level, pan, attack):
        t = time(dur * BEAT)
        freq = tone(pitch)
        amp = (1.0 - np.exp(-t / attack)) * np.minimum(1.0, (dur * BEAT - t) / 1.1) ** 1.6
        a = TAU * freq * t
        section = np.zeros_like(t)
        for j in range(1, 9):
            wave = a * j + 0.06 * j * np.sin(TAU * (5.1 + 0.01 * pitch) * t) + RNG.random() * TAU
            section += np.sin(wave) * j**-1.42
        add(section * amp, beat, level, pan)
        add(np.sin(a * 1.0031 + 0.17 * np.cos(t * 6.5)) * amp, beat, level * 0.49, -pan)

    def pulse(pitch, beat, level, decay=0.14, pan=0.0):
        t = time(6.3 * decay)
        phase = TAU * tone(pitch) * t
        p = np.sin(phase + 1.47 * np.sin(phase * 1.996) * np.exp(-t * 12))
        p += 0.39 * np.sin(phase * 1.005) + 0.19 * np.sin(phase * 3.02)
        add(p * shape(t, 0.0038, decay), beat, level, pan)

    def kick(beat, level):
        t = time(0.823)
        kick = np.sin(TAU * (52.0 * t - 8.0 * np.exp(-t * 28.0)))
        add(kick * shape(t, 0.002, 0.142) + 0.213 * noise(t, 250.0, 1189.0) * np.exp(-t * 44.0), beat, level)

    def impact(beat, level):
        t = time(1.831)
        drum = 0.731 * np.sin(TAU * (65 * t - 5.0 * np.exp(-t * 22))) + 0.297 * noise(t, 76, 261)
        add(drum * shape(t, 0.008, 0.309) + 0.098 * noise(t, 2200, 7100) * shape(t, 0.003, 0.24), beat, level)

    chords = [
        (38, 45, 53, 57, 64),
        (34, 41, 50, 57, 62),
        (29, 36, 48, 55, 60),
        (36, 43, 50, 55, 64),
        (38, 45, 53, 57, 60),
        (34, 41, 50, 53, 60),
        (31, 38, 46, 53, 58),
        (33, 40, 48, 55, 64),
    ]
    melody = [
        (0, 69, 1.0),
        (1.5, 76, 0.64),
        (2.5, 74, 0.74),
        (4, 65, 1.0),
        (6, 69, 0.71),
        (8.5, 67, 0.91),
        (9.5, 72, 0.95),
        (11, 69, 0.75),
        (12, 64, 1.1),
        (14.5, 62, 0.75),
    ]
    for bar in range(bars):
        beat = bar * 4
        chord = chords[bar % 8]
        if not home and bar >= 36:
            chord = chords[[1, 3, 4, 4, 4, 4][bar - 36]]
        drive = (
            0 if home else (0.26 if bar < 3 or 10 <= bar < 16 or bar >= 37 else (1.0 if bar >= 25 else 0.74))
        )
        for j, key in enumerate(chord):
            strings(
                key,
                beat,
                5.77,
                0.077 if j else 0.103,
                0.6 * np.sin(j * 4.22),
                0.44 if drive < 0.67 else 0.207,
            )
        if bar % 4 == 0:
            for offset, key, level in melody:
                pulse(key - (12 if home else 0), beat + offset, 0.125 * level, 0.53, 0.223 * np.sin(offset))
        if home or bar >= 38:
            continue
        for i in range(16):
            if i % 2 and drive < 0.47:
                continue
            if i % 4 == 3 and bar % 2:
                continue
            when = beat + i * 0.25
            note = chord[[0, 3, 1, 2, 0, 1, 4, 1][i % 8]]
            pulse(
                note if i % 4 else chord[0] - 12,
                when,
                (0.122 if i % 4 else 0.211) * drive,
                0.109,
                0.27 * np.sin(i * 2.11),
            )
            if i % 4 == 0 or (i == 11 and bar % 2):
                kick(when, 0.56 * drive)
            if i in (4, 12):
                t = time(0.492)
                noiseburst = noise(t, 563.0, 4817.0) * shape(t, 0.0058, 0.083)
                add(noiseburst, when, 0.103 * drive, 0.1)
            if i % 2:
                t = time(0.162)
                add(
                    noise(t, 6000.0, 11930.0) * shape(t, 0.00076, 0.024),
                    when,
                    0.051 * drive,
                    -0.41 if i % 4 == 1 else 0.41,
                )
        if bar in (0, 2, 3, 6, 9, 16, 17, 20, 24, 25, 29, 31, 34, 36, 37):
            impact(beat, 0.79)
        if bar in (2, 15, 24, 35):
            t = time(4 * BEAT)
            add(noise(t, 400.0, 8134.0) * (t / t[-1]) ** 3.1, beat, 0.157)
    # Stereo early reflections and a diffuse tail.
    clean = out.copy()
    for delay, decay in [
        (0.043, 0.112),
        (0.087, 0.096),
        (0.143, 0.078),
        (BEAT * 0.75, 0.117),
        (BEAT * 1.5, 0.063),
    ]:
        i = round(delay * RATE)
        out[i:] += clean[:-i, ::-1] * decay
    for n in range(31):
        i = round(RNG.uniform(0.157, 1.7) * RATE)
        out[i:] += clean[:-i, ::-1] * RNG.uniform(0.012, 0.048) * np.exp(-i / RATE)
    for channel in range(2):
        out[:, channel] = sosfilt(butter(2, 28.0, fs=RATE, btype="highpass", output="sos"), out[:, channel])
    out[: round(0.36 * RATE)] *= np.linspace(0.0, 1.0, round(0.36 * RATE))[:, None]
    out[-2 * RATE :] *= np.linspace(1.0, 0.0, 2 * RATE)[:, None]
    render("harbor" if home else "eclipse", np.tanh(out * 1.74), 0.85, 3)


if __name__ == "__main__":
    effects()
    music(True)
    music()
