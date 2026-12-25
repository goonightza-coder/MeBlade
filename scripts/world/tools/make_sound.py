"""Composes every tune and noise of the world. Nothing is sampled, so nothing belongs to anyone else.
python3 make_sound.py <folder for the ogg files> [name ...]
Everything is mixed on a circle: the tail of the last note rings on into the first bar, so loops have no seam."""
import sys, os, subprocess, tempfile, wave
import numpy as np
SR = 44100
OUT = sys.argv[1]
ONLY = sys.argv[2:]
rng = np.random.default_rng(7)
TAU = 2 * np.pi

def f(m): return 440.0 * 2 ** ((m - 69) / 12.0)
def env(n, a, r, hold=None):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(a, 1e-4))
    end = n / SR
    return e * np.minimum(1.0, np.maximum(0.0, (end - t)) / max(r, 1e-4))
def harm(freq, n, amps, vib=0.0, rate=5.2, det=0.0, late=0.25):
    t = np.arange(n) / SR
    v = vib * np.sin(TAU * rate * t + rng.random() * 6) * np.minimum(1, t / late)
    ph = TAU * np.cumsum(freq * (1 + det) * (1 + v)) / SR
    y = np.zeros(n)
    for k, a in enumerate(amps, 1):
        if a > 0.0005 and freq * k < 15000: y += a * np.sin(k * ph + k * 0.7)
    return y
def noise(n): return rng.standard_normal(n)
def band(x, lo, hi):
    X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (q / hi) ** 4) * (q / lo) ** 2 / (1 + (q / lo) ** 2) if lo > 0 else 1 / (1 + (q / hi) ** 4)
    return np.fft.irfft(X * g, len(x))

# ------------------------------------------------------------ instruments: (pitch, seconds) -> sound
def pad(m, d):
    n = int((d + 1.6) * SR); a = [1 / k ** 1.75 for k in range(1, 11)]
    return sum(harm(f(m), n, a, 0.002, 4.1, x) for x in (-0.0035, 0.0, 0.0038)) * env(n, 0.9, 1.6) * 0.16
def strings(m, d):
    n = int((d + 0.35) * SR); a = [1 / k ** 1.25 * (0.8 if k % 2 else 1) for k in range(1, 15)]
    return sum(harm(f(m), n, a, 0.004, 5.6, x) for x in (-0.0025, 0.0028)) * env(n, 0.09, 0.35) * 0.15
def short(m, d):
    n = int((min(d, 0.22) + 0.16) * SR); a = [1 / k ** 1.05 for k in range(1, 14)]
    return sum(harm(f(m), n, a, 0, 5, x) for x in (-0.002, 0.002)) * env(n, 0.008, 0.2) * 0.15
def choir(m, d):
    n = int((d + 0.9) * SR); q = f(m)
    a = [(np.exp(-((q * k - 650) / 260) ** 2) + 0.55 * np.exp(-((q * k - 1080) / 230) ** 2) + 0.16 * np.exp(-((q * k - 2700) / 500) ** 2) + 0.10 / k) for k in range(1, 26)]
    return sum(harm(q, n, a, 0.006, 4.6 + i * 0.5, x) for i, x in enumerate((-0.005, 0.001, 0.0055))) * env(n, 0.35, 0.9) * 0.17
def organ(m, d):
    n = int((d + 0.3) * SR); a = [1, .7, .35, .5, .08, .2, .02, .28]
    return (harm(f(m), n, a) + harm(f(m) * 1.002, n, a) * 0.6) * env(n, 0.03, 0.3) * 0.11
def brass(m, d):
    n = int((d + 0.2) * SR); t = np.arange(n) / SR; b = np.minimum(1, t / 0.12)
    lo = harm(f(m), n, [1, .6, .3, .1], 0.003); hi = harm(f(m), n, [0, 0, .4, .5, .45, .35, .28, .2, .15, .1], 0.003)
    return (lo + hi * b * np.exp(-t * 0.8)) * env(n, 0.05, 0.2) * 0.22
def flute(m, d):
    n = int((d + 0.14) * SR)
    return (harm(f(m), n, [1, .28, .10, .03], 0.007, 5.0, 0, 0.4) + band(noise(n), f(m), f(m) * 2.5) * 0.10) * env(n, 0.07, 0.14) * 0.27
def ring(m, d, parts, dec):
    n = int(min(5.0, d + dec * 3.2) * SR); t = np.arange(n) / SR
    y = sum(a * np.sin(TAU * f(m) * r * t) * np.exp(-t / (dec / r ** 0.75)) for r, a in parts if f(m) * r < 16000)
    return y * np.minimum(1, t / 0.002) * env(n, 0.001, 0.05)
def box(m, d): return ring(m, d, ((1, 1), (2.0, .22), (3.98, .32), (6.7, .08)), 0.75) * 0.26
def bell(m, d): return ring(m, d, ((1, 1), (2.76, .5), (5.4, .25), (0.5, .4), (8.9, .08)), 1.7) * 0.22
def pluck(m, d): return ring(m, d, tuple((k * (1 + 0.0002 * k * k), 1 / k ** 1.15) for k in range(1, 13)), 0.85) * 0.23
def oud(m, d):
    y = ring(m, d, tuple((k * (1 + 0.0004 * k * k), (1 if k % 3 else .45) / k ** 0.75) for k in range(1, 15)), 0.42) * 0.20
    y[:400] += noise(400) * np.linspace(0.10, 0, 400); return y
def piano(m, d):
    n = int(min(4.5, d + 1.0) * SR); t = np.arange(n) / SR; q = f(m); y = np.zeros(n)
    for k in range(1, 11):
        if q * k < 12000: y += np.sin(TAU * q * k * (1 + 0.00035 * k * k) ** 0.5 * t) / k ** 1.45 * (0.7 * np.exp(-t * (1.6 + k * 0.9) * (q / 260) ** 0.5) + 0.3 * np.exp(-t * (0.5 + k * 0.15)))
    y[:500] += band(noise(2000), 200, 2500)[:500] * np.linspace(0.05, 0, 500)
    return y * np.where(t < d, 1, np.exp(-(t - d) * 7)) * np.minimum(1, t / 0.003) * env(n, 0.001, 0.04) * 0.36
def ep(m, d):
    n = int((d + 0.5) * SR); t = np.arange(n) / SR; q = f(m)
    return np.sin(TAU * q * t + 1.1 * np.exp(-t * 3.5) * np.sin(TAU * q * t) + 0.35 * np.exp(-t * 14) * np.sin(TAU * q * 14 * t)) * np.exp(-t * 0.9) * env(n, 0.004, 0.4) * 0.26
def bass(m, d):
    n = int((d + 0.08) * SR); t = np.arange(n) / SR
    return harm(f(m), n, [1, .5, .22, .08, .03]) * np.exp(-t * 1.1) * env(n, 0.012, 0.08) * 0.42
def sub(m, d):
    n = int((d + 0.6) * SR); return harm(f(m), n, [1, .25, .05]) * env(n, 0.3, 0.6) * 0.34
# drums take loudness only
def kick(m, d):
    n = int(.32 * SR); t = np.arange(n) / SR; return np.sin(TAU * (48 * t + 90 / 26 * (1 - np.exp(-26 * t)))) * np.exp(-t * 11) * 0.8
def taiko(m, d):
    n = int(1.3 * SR); t = np.arange(n) / SR; q = 62 + (m - 36) * 5
    return (np.sin(TAU * (q * t + 40 / 20 * (1 - np.exp(-20 * t)))) * np.exp(-t * 4.6) + band(noise(n), 90, 900) * np.exp(-t * 24) * 0.8) * 0.85
def snare(m, d):
    n = int(.3 * SR); t = np.arange(n) / SR; return (band(noise(n), 900, 7500) * np.exp(-t * 19) * 0.6 + np.sin(TAU * 190 * t) * np.exp(-t * 26) * 0.5) * 0.45
def rim(m, d):
    n = int(.09 * SR); t = np.arange(n) / SR; return (np.sin(TAU * 1700 * t) + np.sin(TAU * 830 * t)) * np.exp(-t * 85) * 0.22
def hat(m, d):
    n = int(.12 * SR); t = np.arange(n) / SR; return band(noise(n), 7000, 15000) * np.exp(-t * (28 if m == 0 else 60)) * 0.28
def shaker(m, d):
    n = int(.13 * SR); t = np.arange(n) / SR; return band(noise(n), 4500, 11000) * np.sin(np.pi * np.minimum(1, t / .13)) ** 2 * 0.22
def frame(m, d):
    n = int(.5 * SR); t = np.arange(n) / SR
    return (np.sin(TAU * 98 * t) * np.exp(-t * 9) * 0.8 if m == 0 else band(noise(n), 1500, 5200) * np.exp(-t * 34) * 0.55) * 0.6

class Tune:
    def __init__(s, bpm, beats, wet=0.28, size=2.4):
        s.b = 60.0 / bpm; s.n = int(round(beats * s.b * SR)); s.x = np.zeros((2, s.n)); s.dry = np.zeros((2, s.n)); s.wet = wet; s.size = size; s.beats = beats
    def add(s, y, at, vol, pan, wet=1.0):
        i = int(at * s.b * SR) % s.n; l = np.cos((pan + 1) * np.pi / 4) * vol; r = np.sin((pan + 1) * np.pi / 4) * vol
        idx = (np.arange(len(y)) + i) % s.n
        for c, g in ((0, l), (1, r)):
            np.add.at(s.x[c], idx, y * g * wet) if len(y) > s.n else s._put(s.x[c], i, y * g * wet)
            if wet < 1: s._put(s.dry[c], i, y * g * (1 - wet))
    def _put(s, x, i, y):
        k = min(len(y), s.n - i); x[i:i + k] += y[:k]
        if k < len(y): x[:len(y) - k] += y[k:]
    def play(s, inst, notes, vol=1.0, pan=0.0, at=0.0, wet=1.0):
        """notes: (beat, pitch or list, beats, loudness)"""
        for q in notes:
            b, m, d = q[:3]; v = q[3] if len(q) > 3 else 1.0
            for k in (m if isinstance(m, (list, tuple)) else (m,)):
                s.add(inst(k, d * s.b), at + b + rng.normal(0, 0.004), vol * v * rng.uniform(.93, 1.0), pan, wet)
    def seq(s, inst, text, vol=1.0, pan=0.0, at=0.0, wet=1.0):
        """'64:2 67:1 -:1' = pitch:beats"""
        b = 0.0
        for w in text.split():
            p, d = w.split(':'); d = float(d)
            if p != '-': s.play(inst, [(b, int(p), d * 0.97)], vol, pan, at, wet)
            b += d
        return b
    def done(s, loud=0.16):
        n = s.n; k = min(n, int(s.size * 2.2 * SR)); t = np.arange(k) / SR; out = []
        for c in (0, 1):
            ir = np.zeros(n); w = noise(k) * np.exp(-t * 3.0 / s.size) * np.minimum(1, t / 0.02); w = band(w, 180, 5200); ir[:k] = w / np.sqrt((w ** 2).sum())
            rev = np.fft.irfft(np.fft.rfft(s.x[c]) * np.fft.rfft(ir), n)
            out.append(s.x[c] * (1 - s.wet * .4) + s.dry[c] + rev * s.wet * 1.5)
        y = np.array(out); q = (np.fft.rfftfreq(n, 1 / SR) / 3200) ** 2 # a little more air on top
        y = np.array([np.fft.irfft(np.fft.rfft(c) * (1 + 1.3 * q / (1 + q)), n) for c in y])
        y *= loud / np.sqrt((y ** 2).mean()); return np.tanh(y * 1.05)

def save(name, y, q=1.5, mono=False):
    y = np.atleast_2d(y); y = np.clip(y, -1, 1); y = y * min(1.0, 0.97 / max(1e-9, np.abs(y).max()))
    with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as t: p = t.name
    w = wave.open(p, 'wb'); w.setnchannels(len(y)); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y.T * 32767).astype('<i2').tobytes()); w.close()
    o = os.path.join(OUT, name + '.ogg')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p] + (['-ac', '1'] if mono else []) + ['-c:a', 'libvorbis', '-q:a', str(q), o], check=True); os.remove(p)
    print('%-12s %5.1f s %6d KB' % (name, y.shape[1] / SR, os.path.getsize(o) // 1024), flush=True)

# ------------------------------------------------------------ the tunes
CITY = [[48, 55, 64, 71, 74], [45, 52, 60, 67, 71], [41, 48, 57, 64, 67], [43, 50, 59, 62, 69]] # Cmaj9 Am9 Fmaj9 G6/9
CITY2 = [[41, 48, 57, 64, 67], [43, 50, 59, 62, 69], [40, 47, 55, 62, 67], [45, 52, 60, 67, 71]]
SONG = '-:1 67:.5 72:.5 74:1.5 76:.5 71:3 67:1 69:1 72:.5 74:.5 76:1 74:.5 72:.5 74:3 -:1'
SONG2 = '76:1.5 77:.5 79:1 76:1 74:3 71:1 71:1 72:.5 74:.5 79:1 74:1 72:3 -:1'
def city(day):
    t = Tune(96 if day else 76, 64, 0.22 if day else 0.3, 1.9)
    for k in range(4):
        ch = CITY if k in (0, 1) else CITY2
        for i, c in enumerate(ch):
            at = k * 16 + i * 4
            t.play(pad, [(0, c[1:4], 3.9, .6)], .55, -.2, at)
            t.play(bass, [(0, c[0] - 0, 1.4), (1.5, c[0], .5, .6), (2.5, c[0] + 7, .9, .7)], .75, 0, at, .2)
            if day:
                for j, h in enumerate([1, 2, 3, 4, 3, 2, 4, 3]): t.play(pluck, [(j * .5, c[h] + 12, .5, .55 + .3 * (j % 4 == 0))], .55, .45 if j % 2 else -.45, at)
                t.play(piano, [(0, c[2:], 1.4, .8), (1.5, c[2:], .9, .55), (3, c[3:], .8, .6)], .42, -.15, at)
            else:
                t.play(ep, [(0, c[1:], 2.4, .7), (2.75, c[2:], 1.1, .45)], .5, -.15, at)
                if i % 2: t.play(bell, [(1.5, c[3] + 24, 1, .35), (3.25, c[4] + 24, 1, .25)], .4, .5, at)
            for b in range(4):
                if day or k: t.play(kick if b % 2 == 0 else snare, [(b, 0, .3, .8 if day else .55)], .5, 0, at, .15)
                t.play(hat if day else shaker, [(b + .5, 0, .1, .7), (b, 1, .1, .4)], .5, .3, at, .2)
            if day: t.play(kick, [(2.5, 0, .3, .55)], .5, 0, at, .15)
    lead = flute if day else piano
    t.seq(lead, SONG, .62, .1, 16); t.seq(lead, SONG2, .62, .1, 32); t.seq(lead, SONG, .55, .1, 48)
    if day: t.seq(strings, SONG2, .30, -.3, 32); t.seq(strings, SONG, .3, -.3, 48)
    return t.done(.15 if day else .13)
def danger():
    t = Tune(132, 64, .25, 1.8); roots = [38, 38, 34, 36, 38, 41, 34, 33]
    fig = [0, 0, 7, 0, 8, 7, 3, 2]
    for i in range(16):
        r = roots[i % 8]; at = i * 4
        t.play(short, [(j * .5, r + 24 + fig[j], .5, 1 if j % 4 == 0 else .7) for j in range(8)], .8, -.35, at)
        t.play(short, [(j * .5, r + 12, .5, .8) for j in range(8)], .6, .35, at)
        t.play(taiko, [(0, 36, 1), (1.5, 40, 1, .6), (2.5, 38, 1, .8), (3.5, 41, 1, .5)], .8, 0, at, .5)
        t.play(sub, [(0, r, 3.8)], .5, 0, at)
        if i >= 8: t.play(brass, [(0, [r + 12, r + 19], 2.6, .9), (3, r + 20, .8, .7)], .6, .2, at)
        if i % 4 == 3: t.play(taiko, [(3 + j * .25, 40 + j, 1, .5 + j * .12) for j in range(4)], .7, .2, at, .5)
    t.seq(choir, '74:4 72:2 70:2 69:6 65:2 74:3 77:1 76:2 72:2 73:8', .55, 0, 32)
    return t.done(.17)
def tale():
    t = Tune(116, 96, .36, 3.0) # a waltz, 32 bars
    ch = [[45, 60, 64, 69], [40, 59, 64, 68], [41, 60, 65, 69], [48, 60, 64, 67], [38, 57, 62, 65], [45, 60, 64, 69], [40, 59, 62, 68], [45, 60, 64, 69]]
    ch2 = [[41, 57, 60, 65], [43, 59, 62, 67], [48, 60, 64, 67], [45, 60, 64, 69], [41, 57, 60, 65], [38, 57, 62, 65], [40, 56, 59, 64], [40, 56, 59, 62]]
    for k in range(4):
        for i, c in enumerate(ch2 if k == 2 else ch):
            at = (k * 8 + i) * 3
            t.play(pluck, [(0, c[0], 2.6, .9), (1, c[1:], .8, .5), (2, c[1:], .8, .45)], .6, -.3, at)
            t.play(pad, [(0, c[1:], 2.9, .5)], .5 if k else .3, .2, at)
            if k in (2, 3): t.play(strings, [(0, [c[0] + 12, c[2]], 2.9, .6)], .4, .3, at)
    a = '76:2 72:1 71:2 68:1 69:1 72:1 77:1 76:3 74:2 77:1 76:1 72:1 69:1 71:1 74:1 68:1 69:3 '
    b = '77:2 76:1 74:2 71:1 72:1 76:1 79:1 81:3 81:1 79:1 77:1 77:2 74:1 76:2 71:1 68:3 '
    t.seq(box, a.replace('7', '8', 0), .8, .15, 0); t.play(box, [], 0)
    t.seq(box, a, .75, .15, 24); t.seq(flute, a, .4, -.1, 24); t.seq(strings, b, .55, 0, 48); t.seq(box, b, .5, .3, 48); t.seq(box, a, .7, .15, 72); t.seq(choir, a, .28, -.2, 72)
    for i in range(0, 96, 12): t.play(bell, [(i + 2.5, 88, 1, .3), (i + 8.5, 84, 1, .2)], .4, -.5)
    return t.done(.14)
def castle():
    t = Tune(66, 64, .42, 4.0); ch = [[38, 57, 62, 65], [34, 58, 62, 65], [31, 55, 58, 62], [33, 57, 61, 64], [38, 57, 62, 65], [41, 57, 60, 65], [34, 58, 62, 65], [33, 57, 61, 67]]
    for k in range(2):
        for i, c in enumerate(ch):
            at = (k * 8 + i) * 4
            t.play(organ, [(0, [c[0], c[0] + 12], 3.9, .8)], .6, 0, at); t.play(choir, [(0, c[1:], 3.8, .7)], .55, .2, at)
            t.play(taiko, [(0, 36, 1, .9), (2.75, 38, 1, .45), (3, 36, 1, .7)], .7, 0, at, .6)
            t.play(strings, [(j * .5, c[1 + (j % 3)] + (0 if j < 6 else 12), .45, .5) for j in range(8)], .35 if k else .2, -.4, at)
            if i % 2 == 0: t.play(bell, [(0, 50, 3, .9)], .6, .4, at)
    t.seq(brass, '62:3 65:1 69:3 67:1 65:2 62:2 61:4', .5, -.1, 16); t.seq(choir, '74:3 77:1 81:3 79:1 77:2 74:2 73:4 74:3 76:1 77:2 79:2 77:2 74:2 73:4', .6, 0, 32)
    return t.done(.15)
def throne():
    t = Tune(148, 96, .26, 2.2); roots = [38, 38, 41, 36, 34, 34, 33, 33]
    for i in range(24):
        r = roots[i % 8]; at = i * 4; m = 4 if r in (33, 34, 36, 41) else 3
        t.play(short, [(j * .5, r + 24 + [0, 7, 12, 7, 12 + m, 12, 7, m][j], .5, 1 if j % 3 == 0 else .65) for j in range(8)], .75, -.4, at)
        t.play(short, [(j * .5, r + 12, .5, 1 if j % 3 == 0 else .6) for j in range(8)], .75, .4, at)
        t.play(bass, [(j * .5, r, .45, .9) for j in range(8)], .5, 0, at, .2)
        t.play(taiko, [(0, 36, 1), (1.5, 38, 1, .8), (3, 37, 1, .9)] + ([(3.5, 41, 1, .7)] if i % 2 else []), .75, 0, at, .4)
        t.play(snare, [(1, 0, .2, .5), (3, 0, .2, .7)], .5, .1, at, .3); t.play(hat, [(j * .5, 1, .1, .6) for j in range(8)], .4, .3, at, .2)
        if i % 8 == 7: t.play(taiko, [(2 + j * .25, 38 + j, 1, .4 + j * .08) for j in range(8)], .7, .2, at, .4)
        if i >= 8: t.play(choir, [(0, [r + 24, r + 24 + m, r + 31], 3.7, .8)], .5, 0, at)
    a = '62:1.5 65:1.5 69:1 70:3 69:1 65:1.5 67:1.5 65:1 64:4 65:1.5 67:1.5 69:1 70:2 74:2 73:6 -:2'
    t.seq(brass, a, .7, .1, 0); t.seq(brass, a, .7, .1, 32); t.seq(strings, a.replace('6', '7', 0), .45, -.2, 32); t.seq(choir, '74:4 77:2 76:2 72:4 69:4 70:4 74:2 77:2 76:4 73:4', .7, 0, 64); t.seq(brass, '62:4 65:2 64:2 60:4 57:4 58:4 62:2 65:2 64:4 61:4', .5, .2, 64)
    return t.done(.18)
def forest():
    t = Tune(78, 64, .42, 3.6); ch = [[41, 53, 60, 64, 69], [43, 55, 62, 67, 71], [40, 52, 59, 64, 67], [45, 52, 60, 64, 71]]
    for k in range(4):
        for i, c in enumerate(ch):
            at = (k * 4 + i) * 4
            t.play(pad, [(0, c[1:4], 3.9, .7), (0, c[0], 3.9, .6)], .6, 0, at)
            for j, h in enumerate([0, 2, 3, 4, 3, 2, 4, 2]): t.play(pluck, [(j * .5, c[h] + (12 if h else 12), .8, .4 + .3 * (j == 0))], .55, -.5 + j * .14, at)
            if k % 2: t.play(frame, [(0, 0, 1, .6), (1.5, 1, 1, .3), (2.5, 0, 1, .4), (3.5, 1, 1, .3)], .5, .1, at)
            t.play(box, [(1.25 + i * .5, c[4] + 24, 1, .35)], .4, .6 if i % 2 else -.6, at)
    a = '-:1 71:.5 72:.5 76:2 74:1 71:.5 69:.5 67:2 -:.5 64:.5 67:1 71:1.5 69:.5 69:3 -:1 '
    t.seq(flute, a, .62, .15, 16); t.seq(flute, '72:1 74:.5 76:.5 79:2 78:1.5 76:.5 74:2 71:1.5 72:.5 74:1 76:1 71:3 -:1 ', .62, .15, 32); t.seq(flute, a, .55, .15, 48); t.seq(strings, a, .22, -.3, 48)
    return t.done(.13)
def desert():
    t = Tune(92, 64, .30, 2.6); S = [50, 51, 54, 55, 57, 58, 60, 62, 63, 66, 67, 69] # a hot scale on D
    for i in range(16):
        at = i * 4; r = [38, 38, 39, 38][i % 4]
        t.play(sub, [(0, r, 3.9)], .5, 0, at); t.play(strings, [(0, [r + 12, r + 19], 3.9, .5)], .35, .2, at)
        t.play(frame, [(0, 0, 1), (.75, 1, 1, .6), (1.5, 1, 1, .7), (2, 0, 1, .8), (3, 1, 1, .8), (3.5, 1, 1, .4)], .75, -.1, at, .5)
        t.play(shaker, [(j * .5, 0, .1, .6 if j % 2 else .3) for j in range(8)], .4, .4, at, .3)
        p = [[7, 6, 5, 4, 5, 4, 3, 2], [0, 2, 3, 4, 3, 2, 1, 0], [5, 6, 5, 4, 3, 2, 1, 2], [4, 3, 2, 1, 2, 1, 0, 0]][i % 4]
        t.play(oud, [(j * .5, S[p[j]], .5, .9 if j % 2 == 0 else .6) for j in range(8) if not (j == 7 and i % 2)], .7, -.35, at)
    a = '62:2 63:.5 62:.5 60:1 58:1.5 57:.5 58:2 57:1 58:.5 60:.5 58:1 57:1 54:1 55:1 57:2 '
    t.seq(flute, a, .6, .25, 16); t.seq(flute, '69:1.5 67:.5 66:1 67:1 66:1 63:1 62:2 63:.5 66:.5 67:1 66:1 63:1 62:3 -:1', .65, .25, 32); t.seq(flute, a, .55, .25, 48); t.seq(choir, a, .3, -.2, 48)
    return t.done(.14)
def sea():
    t = Tune(60, 64, .55, 5.0); ch = [[36, 55, 59, 64, 66], [33, 52, 57, 59, 64], [41, 53, 57, 60, 64], [38, 54, 57, 61, 64]]
    for k in range(4):
        for i, c in enumerate(ch):
            at = (k * 4 + i) * 4
            t.play(pad, [(0, c[1:], 4.4, .7)], .7, .1, at); t.play(sub, [(0, c[0], 3.8)], .5, 0, at)
            for j in range(5): t.play(bell if j % 2 else box, [(rng.integers(0, 16) * .25, c[rng.integers(1, 5)] + 12 * rng.integers(1, 3), 1, rng.uniform(.2, .5))], .45, rng.uniform(-.8, .8), at)
            if k: t.play(ep, [(0, c[2:], 2, .35), (2, c[1:3], 1.8, .25)], .45, -.3, at)
    t.seq(choir, '71:3 74:1 76:4 72:3 71:1 69:4 71:3 78:1 76:4 73:2 74:2 71:4', .45, 0, 32)
    return t.done(.12)
def station():
    t = Tune(104, 64, .38, 3.2); roots = [33, 33, 36, 31, 33, 33, 29, 32]
    for i in range(16):
        r = roots[i % 8]; at = i * 4; m = 4 if r in (36, 31, 29, 32) else 3
        t.play(sub, [(0, r, 3.8)], .55, 0, at); t.play(pad, [(0, [r + 24, r + 24 + m, r + 31], 3.9, .6)], .4, .15, at)
        t.play(bass, [(j * .5, r + 12 + [0, 0, 12, 0, 7, 0, 10, 0][j], .3, 1 if j % 3 == 0 else .55) for j in range(8)], .55, -.1, at, .3)
        t.play(kick, [(0, 0, .3), (1.5, 0, .3, .7), (2.75, 0, .3, .5)], .6, 0, at, .15); t.play(snare, [(1, 0, .2, .5), (3, 0, .2, .7)], .5, .1, at, .6)
        t.play(hat, [(j * .25, 1, .1, .7 if j % 4 == 2 else .3) for j in range(16)], .35, .35, at, .3)
        if i >= 4: t.play(short, [(j * .75, r + 36 + [0, m, 7, 12, 7][j], .3, .7) for j in range(5)], .5, -.5, at)
        if i % 4 == 3: t.play(bell, [(1.5, r + 48, 2, .5), (3.25, r + 43, 1, .35)], .5, .6, at)
    a = '69:3 72:1 76:4 74:2 72:2 71:4 69:3 72:1 76:2 79:2 77:4 76:2 80:2 '
    t.seq(choir, a, .55, 0, 32); t.seq(strings, a, .4, -.25, 32)
    return t.done(.16)
def ice():
    t = Tune(72, 64, .5, 4.6); ch = [[38, 57, 62, 65, 69], [34, 58, 62, 65, 69], [41, 57, 60, 65, 72], [36, 55, 60, 64, 67]]
    for k in range(4):
        for i, c in enumerate(ch):
            at = (k * 4 + i) * 4
            t.play(pad, [(0, c[1:4], 4.2, .7)], .6, 0, at); t.play(sub, [(0, c[0], 3.8)], .5, 0, at)
            t.play(box, [(j * .5, c[[1, 3, 4, 2, 4, 3, 2, 3][j]] + 24, 1, .35 + .25 * (j == 0)) for j in range(8)], .42, .4 if i % 2 else -.4, at)
            if k: t.play(taiko, [(0, 36, 1, .7), (2.5, 38, 1, .35)], .5, 0, at, .8)
            if k > 1: t.play(short, [(j * .5, c[1 + j % 3] + 12, .4, .5) for j in range(8)], .3, .4, at)
    a = '74:2 77:1 76:1 74:2 70:2 72:3 69:1 67:4 '
    t.seq(flute, a, .5, .1, 16); t.seq(choir, a, .5, 0, 32); t.seq(strings, a.replace('74', '86').replace('77', '89'), .22, -.2, 48); t.seq(choir, a, .55, 0, 48)
    return t.done(.14)
def inside():
    t = Tune(84, 32, .2, 1.2); ch = [[41, 57, 60, 64, 67], [40, 55, 59, 62, 67], [38, 53, 57, 60, 64], [43, 53, 57, 59, 64]]
    for k in range(2):
        for i, c in enumerate(ch):
            at = (k * 4 + i) * 4
            t.play(ep, [(0, c[1:], 1.4, .7), (1.67, c[1:], .5, .45), (3, c[2:], .8, .5)], .5, -.1, at)
            t.play(bass, [(0, c[0], 1.4), (1.67, c[0], .3, .5), (2, c[0] + 7, .9, .7), (3.33, c[0] + 12, .5, .5)], .6, 0, at, .2)
            t.play(rim, [(1, 0, .1, .7), (3, 0, .1, .8)], .5, .2, at, .4); t.play(shaker, [(j / 3 * 2, 0, .1, .5) for j in range(6)], .4, .4, at, .3); t.play(kick, [(0, 0, .1, .6), (2.67, 0, .1, .4)], .4, 0, at, .1)
    t.seq(piano, '-:1 72:.67 74:.33 76:1.67 79:.33 74:3 71:1 72:1 69:.67 67:.33 69:2 71:3 -:1 76:1.67 74:.33 72:1 69:1 71:3 -:1 69:.67 72:.33 76:1 74:1 72:1 71:3 -:1', .6, .15)
    return t.done(.12)

# ------------------------------------------------------------ air and noises
def loop_noise(sec, lo, hi): return band(noise(int(sec * SR)), lo, hi)
def slow(n, k):
    t = np.arange(n) / n * TAU; return sum(np.sin(t * j + rng.random() * 6) / j ** .5 for j in range(1, k)) / k ** .5
def norm(y, r): return y * r / np.sqrt((y ** 2).mean())
def air(kind):
    n = 20 * SR; t = np.arange(n) / SR; out = []
    ev = Tune(60, 20, .35, 1.4)
    for c in range(2):
        if kind == 'a_city': y = norm(loop_noise(20, 40, 420), 1) * (1 + .25 * slow(n, 6)) + norm(loop_noise(20, 500, 1800), .16) * (1 + .5 * slow(n, 9))
        elif kind == 'a_night': y = norm(loop_noise(20, 40, 260), 1) * (1 + .2 * slow(n, 5))
        elif kind == 'a_wind': y = norm(loop_noise(20, 180, 700), .8) * np.exp(.55 * slow(n, 8)) + norm(loop_noise(20, 700, 1500), .22) * np.exp(1.0 * slow(n, 10))
        elif kind == 'a_lava': y = norm(loop_noise(20, 28, 120), 1) * np.exp(.35 * slow(n, 12)) + norm(loop_noise(20, 250, 900), .14) * np.exp(.8 * slow(n, 14))
        elif kind == 'a_forest': y = norm(loop_noise(20, 1200, 5200), .20) * np.exp(.5 * slow(n, 8)) + norm(loop_noise(20, 150, 600), .3)
        else: y = norm(loop_noise(20, 30, 210), 1) * np.exp(.3 * slow(n, 6)) + norm(loop_noise(20, 300, 700), .12) * np.exp(.6 * slow(n, 9))
        out.append(y)
    y = np.array(out) * .10
    def chirp(q0, q1, d, trem=0):
        m = int(d * SR); u = np.arange(m) / m; return np.sin(TAU * np.cumsum(q0 + (q1 - q0) * u + trem * np.sin(u * 60)) / SR) * np.sin(np.pi * u) ** 1.5
    if kind == 'a_forest':
        for i in range(16):
            at = rng.uniform(0, 20); q = rng.uniform(2300, 4600); p = rng.uniform(-.9, .9)
            for j in range(rng.integers(2, 6)): ev.add(chirp(q, q * rng.uniform(.75, 1.35), rng.uniform(.06, .16), 200) * .05, at + j * .17, 1, p)
    if kind == 'a_night':
        for i in range(40):
            for j in range(3): ev.add(chirp(4300, 4350, .035) * .022, i * .5 + j * .05, 1, .5 if i % 2 else -.6)
    if kind == 'a_sea':
        for i in range(22):
            at = rng.uniform(0, 20); p = rng.uniform(-.8, .8)
            for j in range(rng.integers(3, 9)): q = rng.uniform(350, 900); ev.add(chirp(q, q * 1.9, .05) * .07, at + j * .07, 1, p)
        for at in (4, 13): ev.add(chirp(150, 90, 3.2, 14) * .10, at, 1, .3)
    if kind == 'a_lava':
        for i in range(26): q = rng.uniform(70, 160); ev.add(chirp(q, q * 1.7, .16) * .16, rng.uniform(0, 20), 1, rng.uniform(-.8, .8))
    if kind == 'a_city':
        for i in range(5): q = rng.choice([392, 440, 349]); m = int(.32 * SR); ev.add(harm(q, m, [1, .5, .4, .2]) * env(m, .02, .08) * .018, rng.uniform(0, 20), 1, rng.uniform(-.9, .9))
    e = np.array([ev.x[c] for c in (0, 1)]); k = int(1.2 * SR); u = np.arange(k) / SR
    for c in (0, 1):
        ir = np.zeros(n); w = noise(k) * np.exp(-u * 4); ir[:k] = w / np.sqrt((w ** 2).sum()); y[c] += e[c] + .6 * np.fft.irfft(np.fft.rfft(e[c]) * np.fft.rfft(ir), n)
    return y
def once(sec, make):
    t = Tune(60, sec + 1.5, .4, 1.6); make(t); y = t.done(.2); n = y.shape[1]; return y * np.minimum(1, np.linspace(sec + 1.5, 0, n) / .8)
def sweep(q0, q1, d, amps=(1, .5, .3), e=1.0):
    n = int(d * SR); u = np.arange(n) / n; ph = TAU * np.cumsum(q0 * (q1 / q0) ** (u ** e)) / SR
    return sum(a * np.sin(ph * (i + 1)) for i, a in enumerate(amps))
def gate_open(t):
    n = int(2.6 * SR); u = np.arange(n) / n
    t.add(sweep(38, 95, 2.6) * u ** 1.5 * .7, 0, 1, 0); t.add(band(noise(n), 200, 3500) * u ** 3 * .5, 0, 1, .3)
    t.play(taiko, [(2.4, 34, 1, 1.4), (2.42, 38, 1, 1.0)]); t.play(choir, [(1.6, [50, 51, 57], 2.4, .6)]); t.play(bell, [(2.4, 38, 3, .9)])
def gate_close(t):
    n = int(1.8 * SR); u = np.arange(n) / n; t.add(sweep(110, 32, 1.8) * (1 - u) * .8, 0, 1, 0); t.add(band(noise(n), 150, 2000) * (1 - u) ** 2 * .4, 0, 1, -.3); t.play(taiko, [(1.6, 34, 1, .8)])
def crash(t):
    n = int(1.6 * SR); u = np.arange(n) / SR; t.add(band(noise(n), 50, 1400) * np.exp(-u * 3.5) * .9, 0, 1, 0); t.play(taiko, [(0, 34, 1, 1.3)])
    for i in range(18): m = int(.1 * SR); t.add(band(noise(m), 600, 4000) * np.exp(-np.arange(m) / SR * 45) * rng.uniform(.1, .35), rng.uniform(.1, 1.3), 1, rng.uniform(-.8, .8))
def fall(t):
    t.play(box, [(i * .07, 98 - [0, 3, 5, 7, 10][i % 5] - 12 * (i // 5), 1, .7) for i in range(20)], 1, .2); t.play(choir, [(.3, [62, 69, 74], 1.6, .6)]); crash_n = int(1.2 * SR); t.add(band(noise(crash_n), 3000, 9000) * np.exp(-np.arange(crash_n) / SR * 3) * .25, 0, 1, -.2)
def door(t):
    n = int(.8 * SR); u = np.arange(n) / n; t.add(band(noise(n), 300, 1500) * np.sin(np.pi * u) ** 2 * .3, 0, 1, 0); t.play(kick, [(.75, 0, .1, .8)]); t.play(ep, [(.05, 76, .3, .5), (.25, 83, .4, .5)])
def fix(t):
    for i in range(5): t.play(rim, [(i * .28, 0, .1, 1.2)]); t.play(bell, [(i * .28, 90 + (i % 2) * 2, .1, .25)], .5)
    t.play(box, [(1.5, 79, 1), (1.62, 83, 1), (1.74, 86, 1)])
MUSIC = {'m_day': lambda: city(True), 'm_night': lambda: city(False), 'm_danger': danger, 'm_tale': tale, 'm_castle': castle, 'm_throne': throne, 'm_forest': forest, 'm_desert': desert, 'm_sea': sea, 'm_station': station, 'm_ice': ice, 'm_inside': inside}
AIR = ['a_city', 'a_night', 'a_wind', 'a_lava', 'a_forest', 'a_sea']
FX = {'gate_open': (4.2, gate_open), 'gate_close': (2.2, gate_close), 'crash': (1.6, crash), 'seal': (1.7, fall),
      'chest': (1.8, lambda t: (t.play(kick, [(0, 0, .1, .6)]), t.play(box, [(.15 + i * .09, m, 1, .8) for i, m in enumerate([67, 71, 74, 79, 83, 86])]), t.play(pad, [(.2, [67, 74], .8, .8)]))),
      'warp': (1.9, lambda t: (t.play(bell, [(0, 74, 1), (.12, 81, 1, .8), (.24, 86, 1, .7)]), t.play(choir, [(0, [62, 69], .9, .6)]))),
      'door': (.9, door), 'repair': (2.2, fix)}
for k, v in MUSIC.items():
    if not ONLY or k in ONLY: save(k, v(), 1.5)
for k in AIR:
    if not ONLY or k in ONLY: save(k, air(k), 0)
for k, (s, v) in FX.items():
    if not ONLY or k in ONLY: save(k, once(s, v), 1, True)
if not ONLY or 'gate_hum' in ONLY:
    n = 6 * SR; tt = np.arange(n) / SR
    save('gate_hum', norm(loop_noise(6, 60, 500), .06) * (1 + .4 * np.sin(TAU * tt / 1.5)) + sum(a * np.sin(TAU * q * tt) for q, a in ((55, .12), (55.5, .10), (110.5, .05), (164.5, .03))), 0, True)
