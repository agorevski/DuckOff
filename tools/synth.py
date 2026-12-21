"""Render the original Duck Off! soundtrack. Requires numpy, scipy and soundfile."""
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt
import soundfile as sf


OUT = Path(__file__).resolve().parents[1] / "assets/audio"
SR = 32000
TAU = 2 * np.pi
BEAT = 60 / 128
rng = np.random.default_rng(412)


def clock(seconds):
    return np.arange(round(SR * seconds)) / SR


def envelope(t, attack=.003, release=.018):
    return np.minimum(t / attack, 1) * np.minimum((t[-1] - t) / release, 1)


def pitch(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def phase(freq):
    return np.cumsum(freq) * TAU / SR


def noise(t, low, high):
    filt = butter(2, (low, high), fs=SR, btype="bandpass", output="sos")
    x = sosfilt(filt, rng.normal(size=t.size))
    return x / x.std()


def reed(goose):
    # Glide through nasal resonances, then abruptly shut the bill.
    t = clock(.41 if goose else .195)
    u = t / t[-1]
    hz = np.interp(u, [0, .12, .28, .67, .9, 1],
                   [195, 335, 365, 345, 260, 175] if goose
                   else [290, 595, 510, 375, 310, 240])
    hz *= 1 + .029 * np.sin(109 * t) + .018 * noise(t, 25, 140)
    p = phase(hz)
    x = .38 * np.sin(p) + .12 * noise(t, 1200, 4300)
    for n in range(2, 13):
        f = hz * n
        weight = np.exp(-((f - (970 if goose else 1400)) / 475) ** 2)
        weight += .43 * np.exp(-((f - 2450 + u * 520) / 520) ** 2)
        x += weight * np.sin(n * p)
    if goose:
        x += .65 * np.sin(1.49 * p) + .4 * np.sin(.5 * p)
    return np.tanh(x * .85) * envelope(t, .018, .06) * (1 - .42 * u)


def chime(notes, step, tail, depth, bend=0):
    result = np.zeros(round(SR * (len(notes) * step + tail)))
    t = clock(tail)
    for i, note in enumerate(notes):
        p = phase(pitch(note) * (1 + bend * t / tail))
        x = np.sin(p + depth * np.exp(-22 * t) * np.sin(2.01 * p))
        x += .22 * np.sin(3 * p) + .15 * np.sin(1.005 * p)
        start = round(i * step * SR)
        result[start:start + len(t)] += x * envelope(t) * np.exp(-4 * t / tail)
    return result[:start + len(t)]


def effects():
    def save(key, x, peak=.54):
        sf.write(OUT / (key + ".wav"), x * peak / np.max(np.abs(x)), SR)

    save("quack", reed(False), .33)
    save("honk", reed(True), .44)
    t = clock(.16)
    sweep = np.sin(phase(4000 * np.exp(-19 * t)))
    air = noise(t, 3800, 11000) * np.exp(-32 * t) + noise(t, 650, 4200)
    save("slice", (air + .8 * sweep) * envelope(t, .021) * np.exp(-20 * t), .46)
    t = clock(.71)
    rumble = np.sin(phase(46 + 173 * np.exp(-22 * t))) + noise(t, 60, 280)
    blast = rumble * np.exp(-6 * t) + noise(t, 100, 5700) * np.exp(-16 * t)
    save("boom", np.tanh(blast * 1.7) * envelope(t, .001, .1), .56)
    t = clock(.24)
    clang = sum(np.sin(TAU * f * t) for f in [535, 795, 1382, 2511])
    save("hit", (clang * np.exp(-19 * t) + 3 * noise(t, 150, 1500)
                 * np.exp(-68 * t)) * envelope(t, .001), .71)
    save("ui", chime([76, 83], .036, .09, .6), .31)
    save("golden", chime([79, 83, 86, 90, 93, 98], .057, .62, 1.2), .48)
    save("combo", chime([71, 74, 79], .061, .24, .65), .42)
    save("power", chime([55, 62, 67, 71, 74, 79, 83], .048, .32, 2, .2))
    save("event", chime([74, 74, 79, 78], .115, .26, 1.8))
    save("over", chime([71, 67, 64, 61, 55], .159, .65, 1, -.36))


def music():
    """Puddle Strut: 32 bars of swung chip funk with a half-time bridge."""
    mix = np.zeros((round(SR * BEAT * 128), 2))

    def add(tick, x, gain, pan=0):
        # Wrap pickups, echoes and ringing tails across the loop seam.
        pos = round((tick + .14 * (tick % 2)) * BEAT * SR / 4) % len(mix)
        stereo = gain * x[:, None] * np.sqrt([1 - pan, 1 + pan])
        n = min(len(x), len(mix) - pos)
        mix[pos:pos + n] += stereo[:n]
        mix[:len(x) - n] += stereo[n:]

    # Roots, compact keyboard voicings, and two-bar call/response phrases.
    chords = [(43, (59, 62, 69)), (40, (55, 59, 62)), (45, (60, 64, 67)),
              (38, (54, 60, 64)), (36, (55, 59, 64)), (47, (57, 62, 66)),
              (41, (57, 60, 67)), (40, (56, 62, 65))]
    form = [0, 1, 2, 3, 0, 7, 2, 3, 0, 1, 2, 3, 5, 1, 2, 3,
            4, 5, 2, 0, 4, 5, 6, 3, 0, 1, 2, 3, 5, 7, 2, 3]
    phrases = [
        [71, 74, 76, 74, 79, 76], [71, 67, 69, 71, 74, 0],
        [72, 76, 79, 81, 79, 76], [74, 69, 72, 71, 69, 66],
        [67, 71, 74, 76, 79, 83], [80, 76, 74, 71, 68, 0],
        [69, 72, 76, 74, 72, 69], [66, 69, 72, 81, 78, 74],
        [76, 79, 83, 81, 79, 76], [74, 71, 69, 66, 69, 71],
        [72, 76, 79, 76, 74, 72], [71, 67, 62, 67, 69, 71],
        [72, 71, 67, 64, 67, 72], [71, 74, 78, 81, 78, 74],
        [77, 76, 72, 69, 72, 77], [78, 81, 84, 81, 78, 74],
    ]
    t = clock(.27)
    kick = np.sin(phase(57 + 176 * np.exp(-45 * t))) * np.exp(-14 * t)
    kick *= envelope(t, .001)
    snare = (noise(t, 950, 7200) * .39 + np.sin(TAU * 190 * t)) * np.exp(-23 * t)
    snare *= envelope(t, .001)
    for bar, chord in enumerate(form):
        root, keys = chords[chord]
        base = bar * 16
        bridge = 16 <= bar < 24
        fill = bar % 8 == 7
        for step in ([0, 6, 11] if bridge else [0, 7, 10]):
            add(base + step, kick, .57)
        for step in ([8] if bridge else [4, 12]):
            add(base + step, snare, .32, -.09)
        if fill:
            for step in [13, 14, 15]:
                add(base + step, snare, .10 + .06 * (step - 13), .23)
        for step in range(0, 16, 2):
            t = clock(.14)
            hat = noise(t, 6500, 12500) * envelope(t, .001)
            add(base + step, hat * np.exp((-27 if step % 4 else -68) * t),
                .056 if step % 4 else .034, .32)
        for step, note, length in [(0, root, 4), (6, root + 12, 1), (7, root, 2),
                                    (10, root + 7, 3), (14, root, 1)]:
            t = clock(length * BEAT / 4)
            p = TAU * pitch(note) * t
            bass = np.sin(p + .76 * np.sin(p) * np.exp(-9 * t)) + .24 * np.sin(2 * p)
            add(base + step, bass * envelope(t) * np.exp(-3 * t), .32)
        for step in ([0, 10] if bridge else [2, 6, 11, 14]):
            t = clock(.45 if bridge else .18)
            stab = sum(np.sin(TAU * pitch(n) * t + .45 * np.sin(TAU * pitch(n) * 3 * t))
                       for n in keys)
            add(base + step, stab * envelope(t) * np.exp(-11 * t), .067, -.32)
        phrase = phrases[8 + bar % 8 if bridge else bar % 8]
        if chord == 5 and not bridge:
            phrase = phrases[9]
        elif chord == 1 and bar % 8 == 5:
            phrase = phrases[1]
        rhythm = [0, 3, 6, 7, 10, 14] if bar % 2 == 0 else [0, 2, 5, 8, 10, 13]
        if 8 <= bar < 16:
            rhythm = [1, 2, 4, 7, 9, 12]
        for i, (step, note) in enumerate(zip(rhythm, phrase)):
            if not note or (fill and step > 11):
                continue
            t = clock((rhythm[i + 1] - step if i < 5 else 2) * .108)
            p = phase(pitch(note) * (1 - .055 * np.exp(-81 * t) + .005 * np.sin(34 * t)))
            if bridge or 8 <= bar < 16:
                lead = np.sin(p + 1.4 * np.sin(2 * p) * np.exp(-18 * t))
            else:
                lead = np.tanh(1.55 * np.sin(p)) + .23 * np.sin(2 * p)
            lead *= envelope(t, .005, .032) * np.exp(-4 * t)
            add(base + step, lead, .157, .1)
            add(base + step + 3, lead, .039, -.48)
            if bar >= 24 and i in (0, 4):
                add(base + step, np.sin(.5 * p) * envelope(t), .072, .47)
    sf.write(OUT / "puddle_strut.ogg", .78 * np.tanh(mix), SR, format="OGG", subtype="VORBIS")


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    effects()
    music()
