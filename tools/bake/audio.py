"""Makes every sound and piece of music in the game from scratch.

uv run --with numpy,scipy,soundfile tools/bake/audio.py <output folder> [trailer output wav]
"""
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
rng = np.random.default_rng(7)
NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    return 440.0 * 2 ** ((NOTE[name[:-1]] + 12 * int(name[-1]) - 57) / 12)


def t_(seconds):
    return np.arange(int(seconds * SR)) / SR


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)


def low(x, f, order=2):
    return sosfilt(butter(order, f, "low", fs=SR, output="sos"), x)


def high(x, f, order=2):
    return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)


def room(x, seconds=1.8, wet=.25, dark=4500):
    """Stereo reverb from shaped noise."""
    n = int(seconds * SR)
    out = []
    for _ in range(2):
        ir = low(rng.standard_normal(n) * np.exp(-np.arange(n) / SR * 6.0 / seconds), dark)
        ir /= np.sqrt((ir ** 2).sum())
        out.append(fftconvolve(x if x.ndim == 1 else x[len(out)], ir)[: x.shape[-1]])
    dry = np.stack([x, x]) if x.ndim == 1 else x
    return dry * (1 - wet) + np.stack(out) * wet


def save(x, path, peak=.85, quality=5, loop=False):
    x = np.atleast_2d(x)
    x = x / np.abs(x).max() * peak
    if not loop:
        n = min(200, x.shape[1] // 8)
        x[:, -n:] *= np.linspace(1, 0, n)
    x = x.T.astype(np.float32)
    if path.endswith(".wav"):
        sf.write(path, x, SR, "PCM_16")
        return
    with sf.SoundFile(path, "w", SR, x.shape[1], format="OGG", subtype="VORBIS", compression_level=1 - quality / 10) as f:
        for i in range(0, len(x), 8192):  # long single writes crash the encoder
            f.write(x[i:i + 8192])


def seamless(x, fade=2.0):
    """Blend the tail into the head, so the sound loops without a seam."""
    n = int(fade * SR)
    k = np.linspace(0, 1, n)
    out = x[..., :-n].copy()
    out[..., :n] = x[..., :n] * np.sqrt(k) + x[..., -n:] * np.sqrt(1 - k)
    return out


# --- The crowd ------------------------------------------------------------

def voices(seconds, count, pitch, vowel, spread=.18, vib=5.0, breath=.25, env=None):
    """Many people holding a vowel. vowel lists formant centres."""
    t = t_(seconds)
    out = np.zeros((2, len(t)))
    for i in range(count):
        f = pitch * 2 ** (rng.normal(0, spread)) * (2 if rng.random() < .22 else 1)
        wob = 1 + .012 * np.sin(2 * np.pi * (vib + rng.normal(0, .6)) * t + rng.random() * 6) + np.cumsum(rng.standard_normal(len(t))) * 1e-6
        ph = np.cumsum(f * wob) / SR
        s = 2 * (ph % 1) - 1 + breath * rng.standard_normal(len(t))
        late = int(rng.random() * .09 * SR)
        s = np.concatenate([np.zeros(late), s])[: len(t)] * rng.uniform(.5, 1)
        pan = rng.random()
        out[0] += s * np.sqrt(1 - pan)
        out[1] += s * np.sqrt(pan)
    shaped = sum(np.stack([band(o, f * .82, f * 1.2) for o in out]) * g for f, g in vowel)
    return shaped if env is None else shaped * env(t)


AH = [(700, 1.0), (1150, .7), (2500, .25)]
OH = [(480, 1.0), (850, .7), (2400, .12)]


def murmur(seconds, bright=1.0):
    n = int(seconds * SR)
    out = []
    for _ in range(2):
        a = band(rng.standard_normal(n), 220, 900) + band(rng.standard_normal(n), 900, 2400) * .35 * bright
        slow = low(rng.standard_normal(n), .8)
        out.append(a * (1 + .35 * slow / np.abs(slow).max()))
    return np.stack(out)


def clap(level=1.0):
    t = t_(.16)
    x = np.zeros(len(t))
    for d in (0, .009, .019):
        k = int(d * SR)
        x[k:] += rng.standard_normal(len(t) - k) * np.exp(-t[: len(t) - k] * 60)
    return band(x, 900, 5200) * level


def crowd_claps(count=40, spread=.035):
    out = np.zeros((2, int(.5 * SR)))
    for _ in range(count):
        c = clap(rng.uniform(.3, 1))
        at, pan = int(abs(rng.normal(0, spread)) * SR), rng.random()
        out[0, at:at + len(c)] += c * (1 - pan)
        out[1, at:at + len(c)] += c * pan
    return out


def mix_in(track, x, at, gain=1.0):
    k = int(at * SR)
    x = np.atleast_2d(x)
    if x.shape[0] == 1 and track.shape[0] == 2:
        x = np.repeat(x, 2, 0)
    n = min(x.shape[1], track.shape[1] - k)
    if n > 0:
        track[:, k:k + n] += x[:, :n] * gain


def drum(f=62, seconds=.5, snap=.25):
    t = t_(seconds)
    return np.sin(2 * np.pi * (f * t + 26 * (1 - np.exp(-t * 28)) / 28 * 4)) * np.exp(-t * 9) + snap * low(rng.standard_normal(len(t)), 1800) * np.exp(-t * 55)


def crowd(out):
    save(seamless(room(murmur(22), 1.2, .3)), f"{out}/crowd.ogg", .5, 3, True)
    swell = lambda t: np.minimum(1, t / .25) * np.exp(-np.maximum(0, t - 1.6) / 1.9)
    cheer = voices(6.5, 70, 235, AH, .3, env=swell) / 8 + murmur(6.5, 2.4) * swell(t_(6.5)) * 1.1
    save(room(cheer, 1.6, .3), f"{out}/goal.ogg", .95, 5)
    dip = lambda t: np.minimum(1, t / .12) * np.exp(-np.maximum(0, t - .55) / .45)
    ooh = voices(2.4, 50, 210, OH, .2, env=dip)
    save(room(ooh, 1.4, .3), f"{out}/ooh.ogg", .7, 4)
    t = 2.4
    groan = voices(2.6, 40, 150, OH, .2, env=lambda s: np.minimum(1, s / .3) * np.exp(-np.maximum(0, s - .8) / .5))
    save(room(groan, 1.4, .3), f"{out}/groan.ogg", .55, 4)
    # The end sings: Mateo's song. Slow, on five notes, with claps and one drum.
    beat = 60 / 104
    song = np.zeros((2, int(beat * 32 * SR) + 2 * SR))
    line = [("A3", 0, 2), ("A3", 2, 1), ("B3", 3, 1), ("D4", 4, 3), ("B3", 8, 2), ("B3", 10, 1), ("A3", 11, 1), ("F#3", 12, 3),
            ("A3", 16, 2), ("A3", 18, 1), ("B3", 19, 1), ("D4", 20, 2), ("E4", 22, 2), ("D4", 24, 4)]
    for n, at, long in line:
        d = long * beat
        v = voices(d + .25, 34, hz(n), OH if long < 3 else AH, .025, env=lambda s, d=d: np.minimum(1, s / .06) * np.clip((d + .2 - s) / .22, 0, 1))
        mix_in(song, v, at * beat, 1)
    for b in range(32):
        if b % 4 in (0, 2):
            mix_in(song, drum(70, .5), b * beat, 5)
        if b % 8 in (5, 6, 7) or b % 8 == 6:
            mix_in(song, crowd_claps(30), b * beat, 1.4)
            if b % 8 == 6:
                mix_in(song, crowd_claps(30), (b + .5) * beat, 1.4)
    n = int(beat * 32 * SR)
    song[:, :2 * SR] += song[:, n:n + 2 * SR]
    save(room(song[:, :n], 1.8, .4), f"{out}/song.ogg", .6, 4, True)


def effects(out):
    t = t_(.22)
    thump = np.sin(2 * np.pi * (170 * t - 260 * t * t)) * np.exp(-t * 32)
    slap = band(rng.standard_normal(len(t)), 700, 5000) * np.exp(-t * 95)
    save(thump + slap * .55, f"{out}/kick.ogg", .9)
    save(thump * .8 + slap * 1.3 + low(rng.standard_normal(len(t)), 300) * np.exp(-t * 20) * .6, f"{out}/shot.ogg", .98)
    t = t_(1.1)
    ring = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) * g for f, d, g in [(612, 6, 1), (1480, 8, .6), (2570, 12, .4), (3890, 18, .2)])
    save(ring + band(rng.standard_normal(len(t)), 500, 4000) * np.exp(-t * 80), f"{out}/post.ogg", .8)
    t = t_(.55)
    save(band(rng.standard_normal(len(t)), 1800, 9000) * np.exp(-((t - .09) / .09) ** 2) + low(rng.standard_normal(len(t)), 500) * np.exp(-t * 12) * .5, f"{out}/net.ogg", .6)
    t = t_(.3)
    save(low(rng.standard_normal(len(t)), 900) * np.exp(-t * 18) + band(rng.standard_normal(len(t)), 2000, 7000) * np.exp(-t * 25) * .3, f"{out}/tackle.ogg", .7)
    for name, seconds in (("whistle", .42), ("whistle_long", 1.25)):
        t = t_(seconds)
        warble = 1 + .022 * np.sin(2 * np.pi * 41 * t)
        s = np.sin(2 * np.pi * np.cumsum(2830 * warble) / SR) + .7 * np.sin(2 * np.pi * np.cumsum(2965 * warble) / SR)
        s = (s + band(rng.standard_normal(len(t)), 2200, 5000) * .5) * np.minimum(1, t * 60) * np.minimum(1, (seconds - t) * 25)
        save(room(s, .9, .25), f"{out}/{name}.ogg", .55)
    t = t_(.05)
    save(np.sin(2 * np.pi * 950 * t) * np.exp(-t * 110), f"{out}/tick.ogg", .3)
    t = t_(.14)
    save((np.sin(2 * np.pi * 520 * t) + .5 * np.sin(2 * np.pi * 1040 * t)) * np.exp(-t * 34), f"{out}/press.ogg", .45)
    chime = np.zeros((1, int(2.2 * SR)))
    for i, n in enumerate(["D5", "F#5", "A5", "D6"]):
        mix_in(chime, bell(hz(n), 1.6), i * .09)
    save(room(chime[0], 1.5, .3), f"{out}/quest.ogg", .6)


# --- Instruments ----------------------------------------------------------

def bell(f, seconds):
    t = t_(seconds)
    return (np.sin(2 * np.pi * f * t) + .35 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 5)) * np.exp(-t * 3.2)


def pluck(f, seconds, soft=.5):
    """Karplus-Strong string."""
    n, p = int(seconds * SR), int(round(SR / f - .5))  # the filter adds half a sample
    x = np.zeros(n)
    x[:p] = low(rng.uniform(-1, 1, max(p, 32)), 5200 - 3000 * soft)[:p]
    a = np.zeros(p + 2)
    a[0], a[p], a[p + 1] = 1, -.4985, -.4985
    return lfilter([1], a, x) * np.minimum(1, (seconds - t_(seconds)[:n]) * 12)


def keys(f, seconds, hard=.5):
    t = t_(seconds)
    s = sum(np.sin(2 * np.pi * f * k * np.sqrt(1 + .0004 * k * k) * t) * np.exp(-t * (1.1 + .75 * k)) / k ** (2.2 - hard) for k in range(1, 9))
    return s * np.minimum(1, t * 400) * np.minimum(1, (seconds - t) * 10)


def pad(f, seconds, bright=900):
    t = t_(seconds)
    out = []
    for side in (-1, 1):
        s = sum(2 * ((f * (1 + d * .0035 * side) * t + rng.random()) % 1) - 1 for d in (-2, -1, 0, 1, 2))
        out.append(low(s, bright))
    return np.stack(out) * np.minimum(1, t / .5) * np.minimum(1, (seconds - t) / .5) / 5


def brass(f, seconds):
    t = t_(seconds)
    vib = 1 + .004 * np.sin(2 * np.pi * 5 * t) * np.minimum(1, t * 2)
    s = sum(2 * ((np.cumsum(f * d * vib) / SR) % 1) - 1 for d in (.997, 1.0, 1.004))
    env = np.minimum(1, t / .05) * np.minimum(1, (seconds - t) / .12)
    return (low(s, 900) * .6 + low(s, 2600) * .4 * np.minimum(1, t / .12)) * env / 3


def bass(f, seconds):
    t = t_(seconds)
    return (np.sin(2 * np.pi * f * t) + .4 * np.sin(4 * np.pi * f * t) + .15 * np.sin(6 * np.pi * f * t)) * np.exp(-t * 1.6) * np.minimum(1, t * 200) * np.minimum(1, (seconds - t) * 15)


CHORDS = {"D": ["D3", "F#3", "A3", "D4", "F#4"], "A": ["C#3", "E3", "A3", "C#4", "E4"], "Bm": ["B2", "F#3", "B3", "D4", "F#4"], "G": ["G2", "D3", "G3", "B3", "D4"],
          "Em": ["E3", "G3", "B3", "E4", "G4"], "F#m": ["F#2", "C#3", "A3", "C#4", "F#4"]}
ROOT = {"D": "D2", "A": "A1", "Bm": "B1", "G": "G1", "Em": "E2", "F#m": "F#1"}


class Song:
    def __init__(self, bpm, bars):
        self.b = 60 / bpm
        self.x = np.zeros((2, int((bars * 4 * self.b + 4) * SR)))
        self.end = int(bars * 4 * self.b * SR)

    def add(self, s, bar, beat, gain, pan=.5):
        s = np.atleast_2d(s)
        if s.shape[0] == 1:
            s = np.stack([s[0] * np.sqrt(1 - pan), s[0] * np.sqrt(pan)]) * 1.2
        mix_in(self.x, s, (bar * 4 + beat) * self.b, gain)

    def guitar(self, bar, chord, gain=.4, busy=True):
        c = CHORDS[chord]
        for i, k in enumerate([0, 2, 3, 4, 2, 3, 4, 3] if busy else [0, 2, 3, 4]):
            step = .5 if busy else 1
            self.add(pluck(hz(c[k]), 2.2 * self.b), bar, i * step + rng.uniform(0, .012), gain * rng.uniform(.8, 1), .35)

    def chord(self, bar, chord, gain=.2, bright=900):
        for n in CHORDS[chord][:4]:
            self.add(pad(hz(n), 4 * self.b + .5, bright), bar, 0, gain)

    def low(self, bar, chord, gain=.5, drive=False):
        for b in ([0, 1, 2, 3] if drive else [0, 2.5]):
            self.add(bass(hz(ROOT[chord]), (1 if drive else 1.5) * self.b), bar, b, gain)

    def tune(self, bar, notes, voice, gain, pan=.55):
        for n, at, long in notes:
            self.add(voice(hz(n), long * self.b + .15), bar, at, gain, pan)


TUNE_A = [("A4", 0, 1.5), ("B4", 1.5, .5), ("D5", 2, 2), ("C#5", 4, 1.5), ("B4", 5.5, .5), ("A4", 6, 2), ("F#4", 8, 1.5), ("A4", 9.5, .5), ("B4", 10, 2), ("A4", 12, 3)]
TUNE_B = [("D5", 0, 1.5), ("E5", 1.5, .5), ("F#5", 2, 2), ("E5", 4, 1.5), ("D5", 5.5, .5), ("C#5", 6, 2), ("D5", 8, 1), ("B4", 9, 1), ("A4", 10, 2), ("D5", 12, 4)]
TURN = ["D", "A", "Bm", "G"]


def theme(out):
    """Menu music: a kitchen-table version of the terrace song."""
    s = Song(84, 32)
    for bar in range(32):
        c = (TURN + ["D", "A", "G", "G"] + TURN + ["Em", "G", "A", "A"])[bar % 16]
        s.guitar(bar, c, .42)
        if bar >= 4:
            s.chord(bar, c, .16)
        if bar >= 8:
            s.low(bar, c, .38)
        if 16 <= bar < 30:
            s.add(drum(58, .5, .1), bar, 0, .45)
            s.add(drum(58, .5, .1), bar, 2.5, .3)
            s.add(crowd_claps(8, .012), bar, 1, .10)
            s.add(crowd_claps(8, .012), bar, 3, .10)
    for bar, tune in ((4, TUNE_A), (8, TUNE_B), (16, TUNE_A), (20, TUNE_B), (24, TUNE_A)):
        s.tune(bar, tune, lambda f, d: keys(f, max(d, 1.2)), .42)
    for bar in (20, 24):
        s.tune(bar, TUNE_B if bar == 20 else TUNE_A, lambda f, d: brass(f / 2, d), .22, .4)
    x = room(s.x, 2.2, .22)
    x[:, :len(x[0]) - s.end] += x[:, s.end:]
    save(x[:, :s.end], f"{out}/theme.ogg", .8, 5, True)


def trailer(path):
    """Sixty-four seconds: quiet, stomp, full, stop, end."""
    s = Song(120, 32)
    b = s.b
    for bar in range(32):
        c = TURN[(bar // 2) % 4] if bar < 8 else TURN[bar % 4]
        full = 16 <= bar < 24 or 25 <= bar < 30
        if bar < 24 or 25 <= bar < 30:
            s.guitar(bar, c, .40 if bar < 8 else .3, bar >= 4)
            s.chord(bar, c, .10 + .010 * min(bar, 16), 700 + 90 * min(bar, 24))
        if 8 <= bar < 24 or 25 <= bar < 30:
            s.low(bar, c, .5, full)
            for beat in (0, 1, 2):  # stomp, stomp, clap
                s.add(drum(52, .6, .4), bar, [0, .5, 2][beat] if not full else [0, 1, 2][beat], .9)
            s.add(crowd_claps(36, .014), bar, 1 if not full else 1, .30)
            s.add(crowd_claps(36, .014), bar, 3, .34)
        if full:
            for k in range(8):
                h = high(rng.standard_normal(int(.06 * SR)), 7000) * np.exp(-t_(.06) * 70)
                s.add(h, bar, k * .5, .10 if k % 2 else .05, .6)
    s.tune(2, TUNE_A[:7], lambda f, d: keys(f, max(d, 1.4)), .42)
    for bar, tune, g in ((8, TUNE_A, .30), (12, TUNE_B, .34), (16, TUNE_A, .5), (20, TUNE_B, .55), (25, TUNE_B, .55)):
        s.tune(bar, tune, lambda f, d: brass(f / 2, d) + brass(f, d) * .5, g * .8, .42)
        s.tune(bar, tune, lambda f, d: keys(f, max(d, 1)), g * .6, .6)
    for bar, tune in ((16, TUNE_A), (20, TUNE_B), (25, TUNE_B)):
        for n, at, long in tune:
            d = long * b
            v = voices(d + .2, 16, hz(n) / 2, AH, .02, env=lambda q, d=d: np.minimum(1, q / .06) * np.clip((d + .15 - q) / .2, 0, 1))
            s.add(v, bar, at, .06)
    rise = high(rng.standard_normal(int(4 * b * SR)), 1500) * np.linspace(0, 1, int(4 * b * SR)) ** 3
    s.add(rise, 7, 0, .22)
    s.add(rise, 15, 0, .3)
    for bar in (8, 16, 25, 30):
        s.add(drum(40, 2.2, .5) * 1.4, bar, 0, 1.0)
        s.add(high(rng.standard_normal(int(2.5 * SR)), 3000) * np.exp(-t_(2.5) * 2.2), bar, 0, .16)
    for n in ("D2", "D3", "A3", "D4", "F#4", "A4"):
        s.add(keys(hz(n), 4), 30, 0, .35)
        s.add(pad(hz(n), 4, 1500), 30, 0, .12)
    x = np.tanh(room(s.x, 1.8, .18)[:, :int(65 * SR)] * .9)
    save(x, path, .9)


if __name__ == "__main__":
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    effects(folder)
    crowd(folder)
    theme(folder)
    if len(sys.argv) > 2:
        trailer(sys.argv[2])
