"""Render phase-aligned companion tracks for Puddle Strut (run after synth.py)."""
import numpy as np
import soundfile as sf

from synth import BEAT, OUT, SR, TAU, clock, envelope, noise, phase, pitch


# Same 32-bar form and swung sixteenths as synth.music().
CHORDS = [(43, 59, 62, 69), (40, 55, 59, 62), (45, 60, 64, 67),
          (38, 54, 60, 64), (36, 55, 59, 64), (47, 57, 62, 66),
          (41, 57, 60, 67), (40, 56, 62, 65)]
FORM = [0, 1, 2, 3, 0, 7, 2, 3, 0, 1, 2, 3, 5, 1, 2, 3,
        4, 5, 2, 0, 4, 5, 6, 3, 0, 1, 2, 3, 5, 7, 2, 3]


def add(track, tick, sound):
    pos = round((tick + .14 * (tick % 2)) * BEAT * SR / 4) % len(track)
    count = min(len(sound), len(track) - pos)
    track[pos:pos + count] += sound[:count]
    track[:len(sound) - count] += sound[count:]


def layers():
    combo, fever, zen = np.zeros((3, round(SR * BEAT * 128)))
    for bar, chord in enumerate(FORM):
        root, *keys = CHORDS[chord]
        base = bar * 16

        # Syncopated pitched woodblocks and shakers answer the main snare.
        t = clock(.14)
        for step, note in zip([2, 5, 8, 11, 14], [1, 2, 0, 2, 1]):
            p = phase(pitch(keys[note]) * (1 + .4 * np.exp(-52 * t)))
            wood = np.sin(p + .9 * np.sin(2.6 * p)) * np.exp(-29 * t)
            add(combo, base + step, .31 * wood * envelope(t))
        for step in range(1, 16, 2):
            shaker = noise(t, 4900, 10500) * envelope(t, .012) * np.exp(-29 * t)
            add(combo, base + step, (.09 if step % 4 == 3 else .055) * shaker)

        # Bright running arpeggio with octave turnarounds and a short slapback.
        t = clock(.13)
        for step, note in enumerate([0, 1, 2, 1, 0, 2, 1, 2] * 2):
            p = TAU * pitch(keys[note] + (24 if step in (7, 15) else 12)) * t
            pulse = np.tanh(2 * np.sin(p)) * envelope(t) * np.exp(-13 * t)
            add(fever, base + step, (.16 if step % 2 else .21) * pulse)
            add(fever, base + step + 3, .043 * pulse)

        # Zen drops percussion altogether: slow pads and a glassy bell canon.
        t = clock(BEAT * 5)
        pad = sum(np.sin(TAU * pitch(n) * t) for n in keys)
        pad += 1.7 * np.sin(TAU * pitch(root) * t)
        add(zen, base, .064 * pad * envelope(t, .39, .64))
        for step, note in zip([0, 6, 10], keys if bar % 2 else reversed(keys)):
            p = TAU * pitch(note + 12) * t
            bell = np.sin(p + .44 * np.sin(2.01 * p)) * np.exp(-3 * t) * envelope(t, .018)
            add(zen, base + step, .18 * bell)
            add(zen, base + step + 6, .059 * bell)

    for name, track in zip(["combo", "fever", "zen"], [combo, fever, zen]):
        sf.write(OUT / f"strut_{name}.ogg", track, SR, subtype="VORBIS")


if __name__ == "__main__":
    layers()
