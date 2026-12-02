"""Render five stable pitches in three original timbres for Sound Memory."""

import argparse
import hashlib
import math
import struct
import wave
from pathlib import Path


RATE = 24_000
DURATION = 0.24
PITCHES = (392.0, 440.0, 523.25, 587.33, 659.25)
HARMONICS = {
    "soft": (1.0, 0.12, 0.05),
    "bell": (1.0, 0.34, 0.12, 0.17),
    "reed": (1.0, 0.08, 0.33, 0.04, 0.16),
}
TARGET_RMS = 3000


def samples(frequency, harmonics):
    count = round(RATE * DURATION)
    voice = []
    for index in range(count):
        time = index / RATE
        end = (count - 1 - index) / RATE
        attack = math.sin(math.pi * min(time / 0.018, 1) / 2) ** 2
        release = math.sin(math.pi * min(end / 0.062, 1) / 2) ** 2
        value = sum(
            gain * math.sin(math.tau * frequency * time * harmonic)
            for harmonic, gain in enumerate(harmonics, start=1)
        )
        voice.append(value * attack * release)
    rms = math.sqrt(sum(value * value for value in voice) / count)
    pcm = [round(value * TARGET_RMS / rms) for value in voice]
    assert pcm[0] == pcm[-1] == 0
    assert max(map(abs, pcm)) <= 9600
    return pcm


def render(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for timbre, harmonics in HARMONICS.items():
        for pitch, frequency in enumerate(PITCHES, start=1):
            target = destination / f"memory_{timbre}_{pitch}.wav"
            pcm = samples(frequency, harmonics)
            with wave.open(str(target), "wb") as output:
                output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
                output.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))
            print(target.name, hashlib.sha256(target.read_bytes()).hexdigest())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--destination", type=Path, default=Path("assets/audio"))
    args = parser.parse_args()
    render(args.destination)


if __name__ == "__main__":
    main()
