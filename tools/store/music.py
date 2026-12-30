"""The music of the store film, made here so that nobody can claim it: python3 music.py sounds.json out.wav

120 beats a minute: a bar lasts two seconds, and the scenes of the film change on a bar. The melody only uses
the five notes of one pentatonic scale, the drum plays maqsum. `sounds.json` holds the moments of taps and typed
marks that the film writes down.
"""
import json
import sys
import wave

import numpy as np

RATE, BEAT, END = 48000, .5, 30.0
rng = np.random.default_rng(7)
N = int(END * RATE)
music, drums, extra = (np.zeros((N + RATE * 3, 2)) for _ in range(3))
NOTE = {n: i for i, n in enumerate(['C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'])}


def hz(name):
    return 440 * 2 ** ((NOTE[name[:-1]] + 12 * (int(name[-1]) + 1) - 69) / 12)


def time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def put(track, at, sound, gain=1.0, pan=0.0):
    i = int(at * RATE)
    n = min(len(sound), len(track) - i)
    if n > 0:
        track[i:i + n, 0] += sound[:n] * gain * np.cos((pan + 1) * np.pi / 4) * 1.414
        track[i:i + n, 1] += sound[:n] * gain * np.sin((pan + 1) * np.pi / 4) * 1.414


def band(sound, low, high):
    """Keeps what lies between two pitches, with soft edges."""
    f = np.fft.rfftfreq(len(sound), 1 / RATE)
    keep = 1 / (1 + (low / np.maximum(f, 1)) ** 6) / (1 + (f / high) ** 6)
    return np.fft.irfft(np.fft.rfft(sound) * keep, len(sound))


def fade(sound, start=.002, stop=.01):
    a, b = int(start * RATE), int(stop * RATE)
    sound[:a] *= np.linspace(0, 1, a)
    sound[-b:] *= np.linspace(1, 0, b)
    return sound


def pluck(f, seconds=1.3, bright=1.0):
    t = time(seconds)
    return fade(np.sin(2 * np.pi * f * t) * np.exp(-t / .42) + .34 * bright * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t / .19)
                + .13 * bright * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t / .045))


def pad(notes, seconds):
    t = time(seconds)
    out = np.zeros(len(t))
    for n in notes:
        for shift in (-.004, 0, .005):
            f = hz(n) * (1 + shift)
            for k in range(1, 9):
                if k * f < 6000:
                    out += np.sin(2 * np.pi * k * f * t + rng.uniform(0, 6.3)) / k / (1 + (k * f / 900) ** 2)
    return fade(out, .18, .22)


def bass(f, seconds=.42):
    t = time(seconds)
    return fade(np.tanh(1.5 * (np.sin(2 * np.pi * f * t) + .28 * np.sin(4 * np.pi * f * t))) * np.exp(-t / .3), .004, .05)


def dum(seconds=.34):
    t = time(seconds)
    sweep = np.cumsum(64 + 66 * np.exp(-t / .028)) / RATE
    return fade(np.sin(2 * np.pi * sweep) * np.exp(-t / .13) + .10 * band(rng.normal(size=len(t)), 150, 1200) * np.exp(-t / .02), .001)


def tek(seconds=.12):
    t = time(seconds)
    return fade(.8 * band(rng.normal(size=len(t)), 1800, 6500) * np.exp(-t / .018) + .5 * np.sin(2 * np.pi * 860 * t) * np.exp(-t / .024)
                + .25 * np.sin(2 * np.pi * 1530 * t) * np.exp(-t / .016), .0008)


def noise(low, high, decay, seconds):
    t = time(seconds)
    return fade(band(rng.normal(size=len(t)), low, high) * np.exp(-t / decay), .001)


def clap():
    out = noise(900, 3800, .07, .3)
    for d in (.011, .023):
        i = int(d * RATE)
        out[i:] += .8 * noise(900, 3800, .05, .3)[:len(out) - i]
    return out


def whoosh(seconds, low=250, high=3200):
    n = int(seconds * RATE)
    x = np.linspace(0, 1, n)
    a, b = band(rng.normal(size=n), low, high / 4), band(rng.normal(size=n), high / 4, high)
    return fade((a * (1 - x) + b * x) * np.sin(np.pi * x ** 1.6) ** 2, .01, .05)


CHORDS = {'G': ['G3', 'B3', 'D4'], 'D': ['F#3', 'A3', 'D4'], 'Em': ['G3', 'B3', 'E4'], 'C': ['G3', 'C4', 'E4']}
ROOT = {'G': 'G1', 'D': 'D2', 'Em': 'E2', 'C': 'C2'}
SONG = ['G', 'D', 'G', 'D', 'Em', 'C', 'G', 'Em', 'C', 'D', 'G', 'D', 'G', 'C']
# Eight steps a bar, '-' is a rest.
TUNE = {
    'a': 'B4 - D5 - E5 D5 B4 -', 'b': 'A4 - B4 - D5 - A4 -', 'c': 'G4 - B4 - E5 D5 B4 -', 'd': 'G4 A4 B4 - A4 - G4 -',
    'e': 'B4 D5 G5 - E5 - D5 -', 'f': 'D5 - B4 D5 A4 - - -', 'h': 'G5 - E5 G5 D5 - B4 D5', 'i': 'E5 - G5 - A5 G5 E5 -',
}
PLAN = ['a', 'f', 'a', 'b', 'c', 'd', 'e', None, None, None, 'a', 'f', 'h', 'i']

for bar, chord in enumerate(SONG):
    at, calm, full = bar * 4 * BEAT, bar in (7, 8, 9), bar >= 2 and bar not in (7, 8, 9)
    put(music, at, pad(CHORDS[chord], 2.12), .026 if full else .030)
    high = [n[:-1] + str(int(n[-1]) + 1) for n in CHORDS[chord]]
    for i, k in enumerate([0, 1, 2, 1, 0, 1, 2, 1]):
        put(music, at + i * BEAT / 2, pluck(hz(high[k]), .9, .6), .075 if full else .12, -.45 if i % 2 else .45)
    if PLAN[bar]:
        for i, n in enumerate(TUNE[PLAN[bar]].split()):
            if n != '-':
                put(music, at + i * BEAT / 2, pluck(hz(n), 1.3, 1.5), .30 if full else .22, .05)
    if bar >= 1:
        for step, long, up in ((0, .5, 0), (3, .26, 0), (4, .4, 0), (6, .3, 1)):
            if full or step in (0, 4):
                put(drums, at + step * BEAT / 2, bass(hz(ROOT[chord]) * (2 if up or ROOT[chord] == 'G1' else 1), long), .30)
    # Maqsum: dum tek - tek dum - tek -
    if bar >= 1:
        for step in (0, 4):
            put(drums, at + step * BEAT / 2, dum(), .62 if full else .42)
        for step in (1, 3, 6):
            put(drums, at + step * BEAT / 2, tek(), .34 if full else .20, .25)
    if full:
        for step in (2, 6):
            put(drums, at + step * BEAT / 2, clap(), .20, -.1)
    for i in range(16):
        put(drums, at + i * BEAT / 4 + (.012 if i % 2 else 0), noise(6500, 15000, .022, .07), (.13, .05, .09, .05)[i % 4] * (1 if full else .6), .35)
    if bar in (2, 10, 12):
        put(drums, at, noise(3500, 14000, .5, 1.8), .10 if bar < 12 else .15)
for at in (3.2, 23.1):
    put(extra, at, whoosh(.8), .09)
# The last chord rings out.
for i, n in enumerate(['G2', 'G3', 'D4', 'G4', 'B4', 'D5', 'G5']):
    put(music, 28 + i * .035, pluck(hz(n), 2.0), .24 if i < 6 else .3, (i % 3 - 1) * .4)
put(music, 28, pad(['G3', 'B3', 'D4', 'G4'], 2.0), .034)
put(drums, 28, dum(.5), .6)

keys, scale = 0, ['G5', 'A5', 'B5', 'D6', 'E6', 'G6']
for e in json.load(open(sys.argv[1])):
    at, kind = e['at'], e['kind']
    if kind == 'tap':
        t = time(.05)
        put(extra, at, fade(np.sin(2 * np.pi * (1500 - 9000 * t) * t) * np.exp(-t / .011)), .20)
    elif kind == 'key':
        put(extra, at, pluck(hz(scale[keys % 6]), .35, .5), .075, (keys % 3 - 1) * .3)
        keys += 1
    elif kind == 'rise':
        put(extra, at, whoosh(.75), .10)
    elif kind == 'good':
        for i, n in enumerate(['A5', 'D6']):
            put(extra, at + i * .11, pluck(hz(n), 1.0), .17)
    elif kind == 'win':
        for i, n in enumerate(['G5', 'B5', 'D6', 'G6', 'B6']):
            put(extra, at + i * .075, pluck(hz(n), 1.2), .16, (i - 2) * .25)
        put(extra, at + .1, noise(6000, 16000, .6, 1.8), .035)
    elif kind == 'end':
        put(extra, at, whoosh(.7, 200, 2400), .10)

# The drum pushes the chords down for a moment, as in every pop song.
duck = np.ones(len(music))
for bar in range(1, 14):
    for step in (0, 4):
        i = int((bar * 4 + step / 2) * BEAT * RATE)
        n = int(.24 * RATE)
        duck[i:i + n] = np.minimum(duck[i:i + n], .62 + .38 * np.linspace(0, 1, n) ** 1.5)
mix = music * duck[:, None] + drums + extra

# A small room around it.
n = int(1.1 * RATE)
room = np.stack([band(rng.normal(size=n), 300, 6000) * np.exp(-np.arange(n) / RATE / .23) for _ in 'LR'], 1)
room /= np.sqrt((room ** 2).sum(0))
send = music * .8 + extra + drums * .12
size = len(mix) + n
wet = np.stack([np.fft.irfft(np.fft.rfft(send[:, c], size) * np.fft.rfft(room[:, c], size), size)[:len(mix)] for c in (0, 1)], 1)
mix = (mix + .22 * wet)[:N]
# Small phone speakers live from the middle and the top: less mud, more air.
f = np.fft.rfftfreq(N, 1 / RATE)
shape = (1 - .30 * np.exp(-(np.log2(np.maximum(f, 1) / 280) / .7) ** 2)) * (1 + .75 / (1 + (2600 / np.maximum(f, 1)) ** 2))
shape *= 1 / (1 + (36 / np.maximum(f, 1)) ** 6) / (1 + (f / 17000) ** 8)
mix = np.stack([np.fft.irfft(np.fft.rfft(mix[:, c]) * shape, N) for c in (0, 1)], 1)
# Only the peaks of the drum are rounded off.
level = np.percentile(np.abs(mix), 99.7)
mix = np.tanh(mix / level * .85) / np.tanh(.85 * np.abs(mix).max() / level)
mix[-int(.55 * RATE):] *= np.linspace(1, 0, int(.55 * RATE))[:, None] ** 1.4
mix[:240] *= np.linspace(0, 1, 240)[:, None]
with wave.open(sys.argv[2], 'wb') as w:
    w.setnchannels(2)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes((np.clip(mix * .89, -1, 1) * 32767).astype('<i2').tobytes())
