"""Synthesize short original Cognivia cues as deterministic mono PCM."""

import argparse
import hashlib
import math
import struct
import wave
from pathlib import Path


RATE = 24_000
CUES = {
    "correct": (220, ((0, 523.25, 145, 0.30), (65, 659.25, 150, 0.24))),
    "review": (180, ((0, 392.00, 125, 0.25), (49, 349.23, 124, 0.17))),
    "complete": (370, ((0, 523.25, 195, 0.25), (53, 659.25, 228, 0.22),
                       (118, 783.99, 240, 0.21))),
}


def sample(time, note):
    start_ms, frequency, length_ms, gain = note
    local = time - start_ms / 1000
    length = length_ms / 1000
    if local <= 0 or local >= length:
        return 0.0
    attack = math.sin(math.pi / 2 * min(local / 0.014, 1.0)) ** 2
    release = (1 - local / length) ** 2.2
    angle = 2 * math.pi * frequency * local
    voice = math.sin(angle) + .16 * math.sin(2 * angle) + .045 * math.sin(3 * angle)
    return gain * attack * release * voice


def render(destination):
    destination.mkdir(parents=True, exist_ok=True)
    for name, (length_ms, notes) in CUES.items():
        count = RATE * length_ms // 1000
        amplitudes = [sum(sample(index / RATE, note) for note in notes)
                      for index in range(count)]
        assert max(map(abs, amplitudes)) < .57
        pcm = struct.pack(f"<{count}h", *(round(value * 32767) for value in amplitudes))
        target = destination / f"{name}.wav"
        with wave.open(str(target), "wb") as output:
            output.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            output.writeframes(pcm)
        digest = hashlib.sha256(target.read_bytes()).hexdigest()
        print(f"{target.name} {length_ms} ms {len(pcm)} bytes {digest}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--destination", type=Path, default=Path("assets/audio"))
    args = parser.parse_args()
    render(args.destination)


if __name__ == "__main__":
    main()
