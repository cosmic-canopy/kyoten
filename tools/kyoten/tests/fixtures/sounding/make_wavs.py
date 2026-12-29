"""Writes the fixture's sounds, each one steady level, so how loud a frame is heard can be worked out by hand.

    python3 -I make_wavs.py <sounds folder>

Each is a mono 16-bit PCM WAV at 48 kHz, `level` of full scale for `frames` frames: 800 frames are one display frame at
60 Hz, so `short` and `low` end half way through the frame after the one they begin in, and `long` half way through its fifth.
"""
import struct
import sys

SOUNDS = {"short": (0.5, 1200), "low": (0.25, 1200), "long": (0.5, 3600), "unheard": (0.5, 1200)}


def wav(level, frames):
    data = struct.pack("<h", int(level * 32768)) * frames
    fmt = struct.pack("<HHIIHH", 1, 1, 48000, 96000, 2, 16)
    body = b"WAVE" + b"fmt " + struct.pack("<I", len(fmt)) + fmt + b"data" + struct.pack("<I", len(data)) + data
    return b"RIFF" + struct.pack("<I", len(body)) + body


for name, (level, frames) in SOUNDS.items():
    with open(sys.argv[1] + "/" + name + ".wav", "wb") as f:
        f.write(wav(level, frames))
