#!/usr/bin/env python3
"""Procedural audio generator for The Rise of Tamilan.
Synthesizes all music loops and sound effects with numpy only (no samples)."""
import os, wave, math
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(108)


def t_axis(dur):
    return np.arange(int(dur * SR), dtype=np.float64) / SR


def write_wav(name, data, stereo=False):
    data = np.asarray(data, dtype=np.float64)
    peak = np.max(np.abs(data)) + 1e-9
    data = data / peak * 0.86
    pcm = np.int16(np.clip(data, -1.0, 1.0) * 32767)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(2 if stereo else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.astype("<i2").tobytes() if not stereo else np.stack([pcm, pcm], axis=-1).astype("<i2").tobytes())
    print(f"  {name}.wav  {len(pcm) / SR:.2f}s")


def midi(m):
    return 440.0 * (2.0 ** ((m - 69) / 12.0))


def env(n, a=0.01, d=0.1, s=0.7, r=0.1, hold=0.0):
    """ADSR envelope with exponential-ish decay; total length n."""
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    e = np.ones(n) * s
    if a_n > 0:
        e[:min(a_n, n)] = np.linspace(0, 1, min(a_n, n), endpoint=False)
    if d_n > 0 and a_n < n:
        seg = np.linspace(1, s, min(d_n, n - a_n), endpoint=False)
        e[a_n:a_n + len(seg)] = seg
    if r_n > 0:
        r_n = min(r_n, n)
        e[n - r_n:] *= np.linspace(1, 0, r_n) ** 1.6
    return e


def sine(freq, dur):
    return np.sin(2 * np.pi * freq * t_axis(dur))


def saw(freq, dur, nharm=10, detune=0.0):
    t = t_axis(dur)
    out = np.zeros_like(t)
    for h in range(1, nharm + 1):
        if freq * h > SR * 0.45:
            break
        out += np.sin(2 * np.pi * freq * h * (1.0 + detune * h * 0.0007) * t + h * 0.37) / h
    return out * 0.6


def lowpass(x, cutoff):
    # one-pole lowpass; cutoff in Hz
    a = math.exp(-2 * math.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def fast_lowpass(x, cutoff):
    # FFT brick-ish lowpass for long buffers
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    X *= 1.0 / (1.0 + (f / cutoff) ** 4)
    return np.fft.irfft(X, len(x))


def bandpass(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    X *= 1.0 / (1.0 + (f / hi) ** 4) * (1.0 - 1.0 / (1.0 + (f / max(lo, 1.0)) ** 4))
    return np.fft.irfft(X, len(x))


def reverb(x, decay=1.8, mix=0.28, wrap=False):
    n_ir = int(decay * SR)
    t = np.arange(n_ir) / SR
    ir = rng.standard_normal(n_ir) * np.exp(-t * (6.9 / decay))
    ir = fast_lowpass(ir, 5200)
    ir[:int(0.012 * SR)] *= 0.2
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    nfft = 1
    need = len(x) + len(ir) - 1
    while nfft < need:
        nfft *= 2
    wet = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:need]
    n = len(x)
    if wrap:
        tail = wet[n:n + n]
        wet = wet[:n].copy()
        wet[:len(tail)] += tail
        out = x + wet * mix
    else:
        out = np.zeros(len(wet))
        out[:n] += x
        out += wet * mix
    return out


def add(buf, x, start):
    s = int(start * SR)
    if s >= len(buf):
        return
    e = min(len(buf), s + len(x))
    buf[s:e] += x[:e - s]


def make_loop(length, fn):
    buf = np.zeros(int(length * SR))
    fn(buf)
    return buf


def flute(freq, dur, amp=0.5, vibrato=5.2, breath=0.14):
    t = t_axis(dur)
    vib = 1.0 + 0.012 * np.sin(2 * np.pi * vibrato * t) * np.clip((t - 0.12) / 0.35, 0, 1)
    ph = 2 * np.pi * np.cumsum(freq * vib) / SR
    y = np.sin(ph) + 0.34 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph) + 0.05 * np.sin(4 * ph)
    y += breath * bandpass(rng.standard_normal(len(t)), freq * 1.2, min(freq * 5, 7000))
    return y * env(len(t), 0.08, 0.12, 0.82, 0.18) * amp


def pluck(freq, dur, amp=0.5, bright=1.0):
    t = t_axis(dur)
    y = np.zeros_like(t)
    for h in range(1, 9):
        if freq * h > SR * 0.45:
            break
        y += np.sin(2 * np.pi * freq * h * t + h * 0.2) * (1.0 / h ** (1.7 - 0.4 * bright)) * np.exp(-t * (1.4 + h * 0.95))
    y += 0.35 * np.sin(2 * np.pi * freq * t) * np.exp(-t * 2.2)
    y[:int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
    return y * amp


def bell(freq, dur=3.0, amp=0.4):
    t = t_axis(dur)
    y = np.zeros_like(t)
    for ratio, a, d in [(1.0, 1.0, 1.2), (2.01, 0.55, 1.7), (2.76, 0.4, 2.2), (4.07, 0.24, 3.0), (5.42, 0.16, 3.6)]:
        y += a * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * d)
    y[:int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
    return y * amp


def drone(freq, dur, amp=0.25, shimmer=True):
    t = t_axis(dur)
    y = np.zeros_like(t)
    for det in (-0.004, 0.0, 0.005):
        f = freq * (1 + det)
        y += np.sin(2 * np.pi * f * t) + 0.45 * np.sin(2 * np.pi * 2 * f * t + 0.4) + 0.25 * np.sin(2 * np.pi * 3 * f * t)
    lfo = 0.82 + 0.18 * np.sin(2 * np.pi * 0.11 * t)
    if shimmer:
        y += 0.18 * np.sin(2 * np.pi * freq * 4.0 * t) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.07 * t))
    return lowpass(y * lfo, 900) * amp


def pad(freqs, dur, amp=0.3, cutoff=1600):
    t = t_axis(dur)
    y = np.zeros_like(t)
    for i, f in enumerate(freqs):
        for det in (-0.006, 0.0, 0.007):
            y += saw(f * (1 + det), dur, 8) * (0.8 + 0.2 * np.sin(2 * np.pi * (0.13 + 0.03 * i) * t + i))
    y = fast_lowpass(y, cutoff) * env(len(t), min(1.5, dur * 0.3), 0.4, 0.85, min(2.2, dur * 0.35))
    return y * amp / max(1, len(freqs))


def kick(dur=0.5, f0=120, f1=42, amp=1.0, click=0.3):
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t * 28)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    n = rng.standard_normal(len(t)) * np.exp(-t * 90) * click
    return (y + n) * amp


def taiko(dur=0.8, f0=95, f1=48, amp=1.0):
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t * 16)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5.5)
    y += 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.52) / SR) * np.exp(-t * 11)
    n = bandpass(rng.standard_normal(len(t)), 120, 900) * np.exp(-t * 24) * 0.55
    return (y + n) * amp


def snare(dur=0.25, amp=0.7):
    t = t_axis(dur)
    n = bandpass(rng.standard_normal(len(t)), 800, 6000) * np.exp(-t * 22)
    y = np.sin(2 * np.pi * 185 * t) * np.exp(-t * 26) * 0.5
    return (n + y) * amp


def noise_hit(dur=0.15, amp=0.5, lo=2000, hi=8000, decay=30):
    t = t_axis(dur)
    return bandpass(rng.standard_normal(len(t)), lo, hi) * np.exp(-t * decay) * amp


def boom(dur=2.2, amp=1.0, f0=130, f1=34):
    t = t_axis(dur)
    f = f1 + (f0 - f1) * np.exp(-t * 6)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.3)
    y += 0.7 * fast_lowpass(rng.standard_normal(len(t)), 260) * np.exp(-t * 4.5)
    y += 0.25 * bandpass(rng.standard_normal(len(t)), 300, 2400) * np.exp(-t * 14)
    return np.tanh(y * 1.8) * amp * 0.7


# ============================================================ music
SCALE = [50, 52, 53, 55, 57, 58, 60, 62, 63, 65, 67, 69, 70, 72, 74]  # D Bhairavi-ish


def compose(name, length, tempo, steps_fn, pads_fn=None, drums_fn=None, lead_fn=None, fx=None):
    def build(buf):
        if pads_fn:
            pads_fn(buf)
        if steps_fn:
            steps_fn(buf)
        if lead_fn:
            lead_fn(buf)
        if drums_fn:
            drums_fn(buf)
        if fx:
            fx(buf)
    mx = make_loop(length, build)
    mx = reverb(mx, 2.4, 0.26, wrap=True)
    if name in ("menu", "kumarikandam", "himavat", "victory", "vindhya"):
        # subtle stereo width
        wet = reverb(np.roll(mx, 331), 1.8, 0.16, wrap=True)
        return np.stack([mx * 0.86 + wet * 0.22, mx * 0.82 + np.roll(wet, 197) * 0.26], axis=-1)
    return mx


def make_menu():
    L = 34.0
    def pads(b):
        add(b, drone(midi(38), L, 0.20), 0.0)
        add(b, pad([midi(50), midi(57), midi(62), midi(65)], L, 0.24, 1500), 0.0)
        add(b, pad([midi(53), midi(60), midi(69)], L * 0.5, 0.15, 1200), 15.0)
    def bells(b):
        seq = [(0.5, 62), (3.2, 69), (6.5, 65), (9.8, 74), (13.0, 69), (16.2, 62), (19.5, 65), (23.0, 60), (27.0, 69), (30.4, 74)]
        for tm, m in seq:
            add(b, bell(midi(m + 12), 4.0, 0.18), tm)
    def lead(b):
        ph = [(1.5, 72, 3.5), (5.0, 74, 1.0), (6.0, 72, 1.0), (7.0, 69, 3.0), (10.5, 67, 1.5), (12.0, 65, 1.0), (13.0, 63, 2.8),
              (18.0, 62, 2.2), (20.2, 65, 1.6), (21.8, 67, 1.0), (22.8, 69, 3.0), (26.5, 67, 1.2), (27.7, 65, 1.2), (28.9, 62, 4.2)]
        for tm, m, d in ph:
            add(b, flute(midi(m), max(d, 0.6) + 0.25, 0.33), tm)
    def drums(b):
        for tm in (0.0, 8.5, 17.0, 25.5):
            add(b, boom(3.2, 0.55, 85, 34), tm)
            add(b, taiko(1.2, 80, 42, 0.4), tm + 0.02)
        for tm in (4.2, 12.7, 21.2, 29.7):
            add(b, taiko(0.9, 90, 48, 0.22), tm)
    return compose("menu", L, 60, bells, pads, drums, lead)


def make_chapter(track):
    cfg = {
        "kumarikandam": dict(L=32.0, bpm=84, root=38, scale_off=0, pad_notes=[50, 57, 62, 65], lead=[(1.0, 69, 2.2), (3.6, 67, 1.1), (4.9, 65, 1.0), (6.1, 63, 2.6), (9.2, 62, 1.6), (11.0, 65, 1.2), (12.4, 67, 1.0), (13.6, 69, 2.8), (17.2, 72, 1.4), (18.8, 70, 1.0), (20.0, 69, 1.0), (21.2, 67, 2.2), (24.0, 65, 1.1), (25.3, 63, 1.1), (26.6, 62, 3.6)], drums="slow"),
        "vindhya": dict(L=32.0, bpm=92, root=41, scale_off=2, pad_notes=[53, 60, 65, 69], lead=[(0.8, 72, 1.8), (2.8, 74, 0.9), (3.9, 72, 0.9), (5.0, 69, 2.4), (8.0, 67, 1.0), (9.2, 69, 1.0), (10.4, 72, 1.8), (12.6, 74, 0.8), (13.6, 77, 2.6), (17.0, 76, 1.0), (18.2, 74, 1.0), (19.4, 72, 1.0), (20.6, 69, 2.2), (23.8, 67, 1.2), (25.2, 69, 1.2), (26.6, 72, 3.8)], drums="light"),
        "agni": dict(L=32.0, bpm=108, root=36, scale_off=0, pad_notes=[48, 55, 60, 63], lead=[(0.5, 74, 1.2), (1.8, 72, 0.6), (2.5, 70, 0.6), (3.2, 69, 1.4), (4.8, 67, 0.6), (5.5, 69, 0.6), (6.2, 70, 1.8), (8.2, 74, 1.0), (9.4, 77, 2.0), (11.8, 75, 0.7), (12.6, 74, 0.7), (13.4, 72, 1.4), (15.2, 70, 0.7), (16.0, 69, 0.7), (16.8, 67, 2.2), (19.5, 69, 1.0), (20.6, 70, 1.0), (21.8, 72, 1.0), (23.0, 74, 0.8), (24.0, 77, 0.8), (25.0, 79, 2.6), (28.2, 77, 0.9), (29.2, 74, 0.9), (30.3, 72, 1.8)], drums="war"),
        "himavat": dict(L=34.0, bpm=76, root=34, scale_off=0, pad_notes=[46, 53, 58, 62, 65], lead=[(1.0, 74, 2.4), (3.8, 72, 1.2), (5.2, 70, 1.2), (6.6, 69, 3.0), (10.2, 67, 1.5), (12.0, 69, 1.2), (13.4, 70, 1.2), (14.8, 74, 3.0), (18.6, 77, 1.4), (20.2, 75, 1.2), (21.6, 74, 1.2), (23.0, 72, 2.6), (26.0, 70, 1.4), (27.6, 69, 1.4), (29.2, 67, 1.2), (30.6, 65, 3.4)], drums="deep"),
    }[track]
    L, bpm, root = cfg["L"], cfg["bpm"], cfg["root"]
    beat = 60.0 / bpm
    off = cfg["scale_off"]
    def pads(b):
        add(b, drone(midi(root), L, 0.20), 0.0)
        add(b, pad([midi(n + off) for n in cfg["pad_notes"]], L * 0.56, 0.28, 1400), 0.0)
        add(b, pad([midi(n + off) for n in cfg["pad_notes"][1:]] + [midi(cfg["pad_notes"][-1] + 5)], L * 0.5, 0.22, 1600), L * 0.5)
    def bass_line(b):
        t = 0.0
        pat = [0, 0, 7, 0, 3, 0, 5, 3]
        i = 0
        while t < L - beat:
            m = root + pat[i % len(pat)]
            y = pluck(midi(m), beat * 1.8, 0.42, 0.3)
            add(b, lowpass(y, 500), t)
            i += 1
            t += beat
    def drums(b):
        style = cfg["drums"]
        if style == "slow":
            for i in range(int(L / (beat * 2))):
                tm = i * beat * 2
                add(b, taiko(0.9, 86, 44, 0.38 if i % 4 == 0 else 0.24), tm)
                if i % 2 == 1:
                    add(b, noise_hit(0.12, 0.12, 2500, 8000, 34), tm + beat)
        elif style == "light":
            for i in range(int(L / beat)):
                tm = i * beat
                if i % 4 == 0:
                    add(b, taiko(0.7, 82, 46, 0.34), tm)
                if i % 4 == 2:
                    add(b, noise_hit(0.14, 0.14, 1800, 7000, 30), tm)
                if i % 8 == 6:
                    add(b, taiko(0.5, 100, 52, 0.2), tm + beat * 0.5)
        elif style == "war":
            for i in range(int(L / beat)):
                tm = i * beat
                if i % 2 == 0:
                    add(b, taiko(0.65, 98, 44, 0.42), tm)
                if i % 4 == 1:
                    add(b, noise_hit(0.12, 0.17, 1800, 6500, 28), tm)
                if i % 4 == 3:
                    add(b, taiko(0.35, 120, 60, 0.25), tm + beat * 0.5)
        else:
            for i in range(int(L / (beat * 2))):
                tm = i * beat * 2
                add(b, taiko(1.1, 76, 38, 0.46 if i % 4 == 0 else 0.28), tm)
                add(b, boom(2.6, 0.25, 70, 32), tm) if i % 4 == 0 else None
                if i % 2 == 1:
                    add(b, noise_hit(0.16, 0.12, 2200, 7000, 25), tm + beat)
    def lead(b):
        for tm, m, d in cfg["lead"]:
            add(b, flute(midi(m + off), d * 0.9 * beat * 1.35 + 0.5, 0.30), tm)
            if track in ("agni", "himavat", "kumarikandam"):
                add(b, pluck(midi(m + off - 12), d * beat * 1.2 + 0.8, 0.22, 0.8), tm)
    def fx(b):
        if track in ("kumarikandam", "himavat", "vindhya"):
            for k in range(int(L / 5.0) + 1):
                add(b, bell(midi(74 + off + (k % 3) * 2), 3.2, 0.10), (k * 5.0 + 1.3) % L)
        if track == "agni":
            for k in range(int(L / 4.0)):
                add(b, noise_hit(0.5, 0.08, 300, 1800, 4), k * 4.0 + 0.2)
    mx = compose(track, L, bpm, bass_line, pads, drums, lead, fx)
    return mx


def make_battle():
    L = 30.0
    beat = 60.0 / 132
    def bass(b):
        for i in range(int(L / (beat * 0.5))):
            m = 38 + (0 if i % 8 < 5 else (3 if i % 8 < 6 else 5))
            t = i * beat * 0.5
            y = saw(midi(m), beat * 0.5 * 0.95, 6)
            y = fast_lowpass(y, 380) * env(len(y), 0.004, 0.05, 0.8, 0.03)
            add(b, y * 0.42, t)
    def drums(b):
        for i in range(int(L / beat)):
            tm = i * beat
            if i % 2 == 0:
                add(b, kick(0.42, 120, 44, 0.9), tm)
            if i % 4 == 2:
                add(b, snare(0.24, 0.55), tm)
            if i % 8 == 7:
                add(b, snare(0.16, 0.32), tm + beat * 0.5)
        for i in range(int(L / (beat * 0.25))):
            if i % 2 == 0:
                add(b, noise_hit(0.05, 0.10 + 0.04 * (i % 8 == 0), 5000, 10000, 60), i * beat * 0.25)
    def stabs(b):
        pat = [(0.0, [50, 57, 62]), (beat * 3.5, [53, 60, 65]), (beat * 7.0, [55, 62, 67]), (beat * 10.5, [48, 55, 60]), (beat * 14, [50, 57, 65]), (beat * 17.5, [53, 60, 69]), (beat * 21, [55, 62, 70]), (beat * 24.5, [48, 55, 64])]
        for tm, notes in pat:
            for m in notes:
                y = saw(midi(m), 0.9, 8) * env(int(0.9 * SR), 0.005, 0.12, 0.4, 0.5)
                add(b, y * 0.22, tm)
                add(b, y * 0.12, tm + beat * 1.5)
    def riffs(b):
        lead = [(0, 74, 0.5), (0.5, 72, 0.5), (1, 70, 1), (2, 69, 0.5), (2.5, 70, 0.5), (3, 72, 1), (4, 74, 0.5), (4.5, 77, 0.5), (5, 74, 1), (6, 72, 0.5), (6.5, 70, 0.5), (7, 69, 1)]
        for rep in range(int(L / (beat * 8)) + 1):
            for s, m, d in lead:
                tm = rep * beat * 8 + s * beat
                if tm < L:
                    add(b, pluck(midi(m), d * beat * 1.3 + 0.3, 0.22, 1.2), tm)
    mx = compose("battle", L, 132, bass, None, drums, riffs, stabs)
    return mx


def make_boss():
    L = 32.0
    beat = 60.0 / 138
    def bass(b):
        for i in range(int(L / (beat * 0.5))):
            m = 34 + ([0, 0, 0, 1, 0, 0, 3, 0][i % 8])
            y = saw(midi(m), beat * 0.5 * 0.95, 8)
            y = fast_lowpass(y, 420) * env(len(y), 0.003, 0.05, 0.75, 0.02)
            add(b, y * 0.48, i * beat * 0.5)
    def choir(b):
        add(b, pad([midi(46), midi(53), midi(58), midi(61)], L * 0.27, 0.36, 1100), 0.0)
        add(b, pad([midi(48), midi(55), midi(60), midi(63)], L * 0.26, 0.36, 1300), L * 0.26)
        add(b, pad([midi(46), midi(53), midi(61), midi(65)], L * 0.26, 0.36, 1500), L * 0.52)
        add(b, pad([midi(44), midi(51), midi(58), midi(62)], L * 0.25, 0.36, 1400), L * 0.77)
    def drums(b):
        for i in range(int(L / beat)):
            tm = i * beat
            add(b, taiko(0.5, 105, 45, 0.62), tm) if i % 2 == 0 else None
            add(b, snare(0.22, 0.5), tm) if i % 4 == 2 else None
            if i % 4 == 3:
                add(b, taiko(0.3, 130, 60, 0.4), tm + beat * 0.5)
                add(b, taiko(0.3, 150, 66, 0.36), tm + beat * 0.75)
        for i in range(int(L / (beat * 0.25))):
            add(b, noise_hit(0.04, 0.08 + 0.05 * (i % 4 == 0), 6000, 11000, 70), i * beat * 0.25)
    def brass(b):
        for rep in range(4):
            base = rep * beat * 8
            for s, notes, d in [(0, [46, 53, 58], 2), (2, [46, 53, 62], 1), (3, [48, 55, 63], 1), (4, [49, 56, 65], 2), (6, [48, 55, 64], 1.5), (7.5, [46, 53, 61], 0.5)]:
                tm = base + s * beat
                if tm >= L:
                    continue
                for m in notes:
                    y = saw(midi(m), d * beat, 10) * env(int(d * beat * SR), 0.03, 0.1, 0.7, 0.18)
                    y = fast_lowpass(y, 1500)
                    add(b, y * 0.17, tm)
    def lead(b):
        melody = [(0, 82, 1), (1, 81, 0.5), (1.5, 79, 0.5), (2, 77, 1), (3, 79, 1), (4, 81, 0.5), (4.5, 82, 0.5), (5, 84, 1), (6, 82, 1), (7, 81, 1)]
        for rep in range(int(L / (beat * 8)) + 1):
            for s, m, d in melody:
                tm = rep * beat * 8 + s * beat
                if tm < L:
                    add(b, pluck(midi(m), d * beat * 1.4 + 0.4, 0.24, 1.4), tm)
                    add(b, flute(midi(m - 12), d * beat + 0.2, 0.16), tm)
    return compose("boss", L, 138, bass, choir, drums, lead, brass)


def make_victory():
    L = 26.0
    beat = 60.0 / 80
    def pads(b):
        add(b, drone(midi(38), L, 0.18), 0.0)
        add(b, pad([midi(50), midi(57), midi(62), midi(66)], L * 0.62, 0.34, 1700), 0.0)
        add(b, pad([midi(53), midi(60), midi(65), midi(69)], L * 0.40, 0.30, 1900), L * 0.6)
    def drums(b):
        for i in range(int(L / beat)):
            tm = i * beat
            if i % 4 == 0:
                add(b, taiko(1.0, 84, 42, 0.42), tm)
                add(b, boom(2.4, 0.26, 80, 34), tm)
            if i % 4 == 2:
                add(b, taiko(0.6, 92, 48, 0.24), tm)
            if i % 2 == 1 and i > 8:
                add(b, noise_hit(0.3, 0.1, 4000, 9000, 14), tm)
    def melody(b):
        notes = [(0.5, 62, 1.2), (1.7, 69, 1.2), (2.9, 74, 1.8), (4.7, 72, 0.8), (5.5, 74, 0.8), (6.3, 77, 1.8), (8.1, 76, 0.9), (9.0, 74, 0.9), (9.9, 72, 1.4), (11.3, 69, 1.2), (12.5, 67, 0.9), (13.4, 69, 0.9), (14.3, 70, 1.2), (15.5, 74, 2.6), (18.1, 77, 1.0), (19.1, 76, 1.0), (20.1, 74, 3.4)]
        for tm, m, d in notes:
            add(b, flute(midi(m), d * beat * 0.85 + 0.6, 0.34), tm)
            add(b, pluck(midi(m - 12), d * beat + 1.0, 0.18, 0.6), tm)
            add(b, bell(midi(m + 12), 3.0, 0.08), tm + 0.05)
    return compose("victory", L, 80, None, pads, drums, melody)


# ============================================================ sound effects
def sfx(name, fn):
    write_wav(name, fn())


def hi_sweep(dur, f0, f1, amp=0.6):
    t = t_axis(dur)
    f = f0 + (f1 - f0) * (t / dur) ** 1.6
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * (3.5 / dur)) * amp


def make_sfx():
    # footsteps / movement
    sfx("step", lambda: np.concatenate([noise_hit(0.07, 0.35, 180, 900, 55), np.sin(2 * np.pi * 70 * t_axis(0.06)) * np.exp(-t_axis(0.06) * 60) * 0.3]))
    def land():
        t = t_axis(0.28)
        return np.concatenate([taiko(0.28, 90, 45, 0.7), noise_hit(0.1, 0.3, 300, 2000, 35)])
    sfx("land", land)
    sfx("jump", lambda: hi_sweep(0.22, 240, 520, 0.35) + np.concatenate([noise_hit(0.08, 0.12, 800, 3500, 40), np.zeros(int(0.14 * SR))]))
    # weapon swings
    def swing(dur, lo, hi, amp):
        t = t_axis(dur)
        n = rng.standard_normal(len(t))
        # sweeping bandpass approximated by multiplying noise with moving envelope and mixing bands
        y = bandpass(n, lo, hi) * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.6
        y += bandpass(n, lo * 2.2, hi * 1.8) * 0.4 * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 2.4
        return y * amp
    sfx("swing_light", lambda: swing(0.26, 300, 2400, 0.75))
    sfx("swing_heavy", lambda: swing(0.46, 150, 1500, 0.95))
    sfx("enemy_swing", lambda: swing(0.32, 180, 1100, 0.7))
    def slam(dur=0.5, amp=1.0):
        t = t_axis(dur)
        y = np.sin(2 * np.pi * np.cumsum(48 + 70 * np.exp(-t * 22)) / SR) * np.exp(-t * 7)
        y += fast_lowpass(rng.standard_normal(len(t)), 500) * np.exp(-t * 13) * 0.7
        y += bandpass(rng.standard_normal(len(t)), 500, 3000) * np.exp(-t * 30) * 0.3
        return np.tanh(y * 1.6) * amp * 0.8
    sfx("slam_light", lambda: slam(0.36, 0.7))
    sfx("slam_heavy", lambda: slam(0.62, 1.0))
    sfx("enemy_windup", lambda: hi_sweep(0.35, 140, 430, 0.35) * (0.7 + 0.3 * np.sin(2 * np.pi * 18 * t_axis(0.35))))
    def dodge():
        t = t_axis(0.36)
        n = bandpass(rng.standard_normal(len(t)), 500, 3200)
        return n * np.exp(-((t - 0.15) ** 2) / 0.012) * 0.55 + hi_sweep(0.36, 320, 160, 0.16)
    sfx("dodge", dodge)
    # elemental powers
    def power_charge():
        t = t_axis(0.9)
        y = np.zeros_like(t)
        for f0, f1, a in [(110, 440, 0.4), (220, 880, 0.25), (330, 1320, 0.16)]:
            f = f0 + (f1 - f0) * (t / 0.9) ** 2
            y += np.sin(2 * np.pi * np.cumsum(f) / SR) * a
        y += bandpass(rng.standard_normal(len(t)), 1500, 6000) * (t / 0.9) ** 2 * 0.25
        return y * np.sin(np.pi * np.clip(t / 0.9, 0, 1)) ** 0.7 * 0.6
    sfx("power_charge", power_charge)
    def power_earth():
        t = t_axis(0.95)
        y = boom(1.25, 1.0, 95, 30)
        crumble = np.convolve(bandpass(rng.standard_normal(int(0.95 * SR)), 150, 1400), np.ones(90) / 90, mode="same") * np.exp(-t * 3.2) * 0.8
        return np.concatenate([y[:int(0.95 * SR)]]) * 0.9 + crumble * 0.5
    sfx("power_earth", power_earth)
    def power_air():
        t = t_axis(1.05)
        n = rng.standard_normal(len(t))
        y = np.zeros_like(t)
        for i, (lo, hi) in enumerate([(200, 900), (500, 1800), (1100, 3600), (2200, 7000)]):
            y += bandpass(n, lo, hi) * np.sin(np.pi * np.clip(t / 1.05, 0, 1)) ** (1.2 + i * 0.3) * (0.5 - i * 0.06)
        y += hi_sweep(1.05, 700, 130, 0.16)
        return y * 0.8
    sfx("power_air", power_air)
    def power_fire():
        t = t_axis(1.15)
        y = boom(1.15, 0.8, 150, 36)
        roar = fast_lowpass(rng.standard_normal(len(t)), 1200) * (np.sin(np.pi * np.clip(t / 1.15, 0, 1)) ** 0.5) * (0.65 + 0.35 * np.sin(2 * np.pi * 23 * t))
        crackle = np.zeros_like(t)
        for k in range(22):
            st = int(rng.uniform(0, 0.95) * SR)
            n = int(rng.uniform(0.01, 0.04) * SR)
            crackle[st:st + n] += rng.standard_normal(n) * np.exp(-np.arange(n) / (n * 0.3)) * rng.uniform(0.3, 0.8)
        return y[:len(t)] * 0.8 + roar * 0.6 + crackle * 0.4
    sfx("power_fire", power_fire)
    def power_water():
        t = t_axis(1.25)
        n = rng.standard_normal(len(t))
        y = np.zeros_like(t)
        for k in range(14):
            f = rng.uniform(900, 3200)
            st = rng.uniform(0, 0.6)
            idx = np.clip((t - st) * SR, 0, None).astype(int)
            mask = t >= st
            a = np.zeros_like(t)
            a[mask] = np.sin(2 * np.pi * np.cumsum(f * (1 - 0.18 * (t[mask] - st))) / SR) * np.exp(-(t[mask] - st) * 11)
            y += a * 0.14
        y += bandpass(n, 400, 2800) * np.exp(-((t - 0.45) ** 2) / 0.08) * 0.6
        y += boom(1.25, 0.4, 90, 40)[:len(t)]
        return y * 0.8
    sfx("power_water", power_water)
    def power_impact():
        t = t_axis(0.7)
        y = np.zeros_like(t)
        for f in (220, 330, 495, 660):
            y += np.sin(2 * np.pi * f * t) * np.exp(-t * 6) * 0.22
        y += boom(0.7, 0.6, 160, 50)
        return y * 0.75
    sfx("power_impact", power_impact)
    sfx("finisher_whoosh", lambda: np.concatenate([swing(0.22, 400, 3000, 0.8), swing(0.3, 250, 1800, 1.0)]))
    def finisher_impact():
        t = t_axis(1.8)
        y = boom(1.8, 1.0, 180, 34)
        y += bandpass(rng.standard_normal(len(t)), 1800, 8000) * np.exp(-np.clip(t - 0.02, 0, None) * 9) * (t >= 0.02) * 0.5
        return y
    sfx("finisher_impact", finisher_impact)
    def fury():
        t = t_axis(1.4)
        y = boom(1.4, 0.8, 130, 36)
        y += np.sin(2 * np.pi * np.cumsum(80 + 260 * (t / 1.4) ** 2) / SR) * np.sin(np.pi * t / 1.4) * 0.3
        y += bandpass(rng.standard_normal(len(t)), 400, 3000) * np.exp(-((t - 0.6) ** 2) / 0.06) * 0.35
        return y * 0.85
    sfx("fury", fury)
    sfx("fury_ready", lambda: np.concatenate([bell(midi(74), 1.2, 0.5), bell(midi(81), 1.2, 0.35)]))
    sfx("element_switch", lambda: np.concatenate([bell(midi(79), 0.5, 0.5), bell(midi(86), 0.6, 0.35)]))
    sfx("ui_deny", lambda: np.concatenate([np.sin(2 * np.pi * 150 * t_axis(0.12)) * 0.5, np.sin(2 * np.pi * 110 * t_axis(0.16)) * 0.5]) * env(int(0.28 * SR), 0.005, 0.05, 0.7, 0.1))
    sfx("unlock", lambda: np.concatenate([bell(midi(62), 2.8, 0.45), bell(midi(69), 2.2, 0.35), bell(midi(74), 2.4, 0.4)]))
    def power_unlock():
        buf = np.zeros(int(3.4 * SR))
        add(buf, bell(midi(50), 3.0, 0.4), 0.0)
        add(buf, bell(midi(62), 2.5, 0.3), 0.15)
        return buf
    sfx("power_unlock", power_unlock)
    # enemy / magic
    def explosion():
        t = t_axis(1.5)
        y = boom(1.5, 1.0, 150, 30)
        y += fast_lowpass(rng.standard_normal(len(t)), 900) * np.exp(-t * 5) * 0.55
        return y * 0.9
    sfx("explosion", explosion)
    sfx("cast_charge", lambda: hi_sweep(0.45, 220, 720, 0.38) * (0.7 + 0.3 * np.sin(2 * np.pi * 22 * t_axis(0.45))))
    def orb_fire():
        t = t_axis(0.34)
        f = 760 - 380 * (t / 0.34)
        return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6) * 0.5 + noise_hit(0.2, 0.2, 1800, 6000, 22)[:len(t)] if False else (np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 6) * 0.5 + bandpass(rng.standard_normal(len(t)), 1800, 6000) * np.exp(-t * 22) * 0.2)
    sfx("orb_fire", orb_fire)
    sfx("orb_hit", lambda: noise_hit(0.25, 0.6, 500, 4000, 18) + np.sin(2 * np.pi * 90 * t_axis(0.25)) * np.exp(-t_axis(0.25) * 20) * 0.5)
    def roar():
        t = t_axis(1.3)
        y = np.zeros_like(t)
        for f0, f1, a in [(85, 52, 0.6), (120, 70, 0.4), (180, 96, 0.2)]:
            f = f0 + (f1 - f0) * (t / 1.3) ** 0.7
            ph = 2 * np.pi * np.cumsum(f) / SR
            y += (np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph)) * a
        y *= (0.7 + 0.3 * np.sin(2 * np.pi * 27 * t)) * np.sin(np.pi * np.clip(t / 1.3, 0, 1)) ** 0.6
        y += bandpass(rng.standard_normal(len(t)), 250, 2200) * 0.4 * np.sin(np.pi * t / 1.3)
        return np.tanh(y) * 0.8
    sfx("roar", roar)
    def boss_roar():
        buf = np.zeros(int(1.75 * SR))
        add(buf, roar() * 0.85, 0.0)
        b = boom(1.4, 0.7, 100, 32)
        add(buf, b[:int(1.4 * SR)] * 0.7, 0.25)
        return buf
    sfx("boss_roar", boss_roar)
    def boss_phase():
        y = boom(2.2, 1.0, 170, 28)
        r = roar() * 0.5
        s = int(0.1 * SR)
        y[s:s + len(r)] += r[:len(y) - s]
        return y
    sfx("boss_phase", boss_phase)
    sfx("boss_slam", lambda: slam(0.85, 1.0) * 1.0 + np.concatenate([np.zeros(int(0.08 * SR)), boom(1.2, 0.7, 110, 30)])[:int(0.85 * SR)])
    sfx("boss_meteor", lambda: np.concatenate([hi_sweep(0.7, 1200, 180, 0.45), boom(1.0, 0.8, 140, 32)])[:int(1.5 * SR)])
    def boss_wave():
        t = t_axis(0.9)
        f = 55 + 35 * np.exp(-t * 3)
        y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.2) * 0.8
        y += bandpass(rng.standard_normal(len(t)), 200, 2000) * np.exp(-((t - 0.25) ** 2) / 0.03) * 0.4
        return y
    sfx("boss_wave", boss_wave)
    def summon():
        t = t_axis(0.9)
        y = hi_sweep(0.9, 90, 360, 0.4) + bandpass(rng.standard_normal(len(t)), 900, 5000) * np.sin(np.pi * t / 0.9) ** 2 * 0.25
        return y
    sfx("summon", summon)
    # hero / impacts
    sfx("hit", lambda: bandpass(rng.standard_normal(int(0.12 * SR)), 500, 4500) * np.exp(-t_axis(0.12) * 38) * 0.5 + np.sin(2 * np.pi * np.cumsum(180 * np.exp(-t_axis(0.12) * 30) + 70) / SR) * np.exp(-t_axis(0.12) * 32) * 0.6)
    def hero_hurt():
        buf = np.zeros(int(0.5 * SR))
        add(buf, roar()[:int(0.5 * SR)] * 0.55, 0.0)
        add(buf, slam(0.3, 0.4), 0.0)
        return buf
    sfx("hero_hurt", hero_hurt)
    sfx("enemy_die", lambda: hi_sweep(0.5, 520, 90, 0.45) + noise_hit(0.3, 0.3, 600, 3200, 15)[:int(0.5 * SR)] if False else np.concatenate([hi_sweep(0.5, 520, 90, 0.45)]) + bandpass(rng.standard_normal(int(0.5 * SR)), 600, 3200) * np.exp(-t_axis(0.5) * 9) * 0.3)
    def barrier_break():
        t = t_axis(1.2)
        y = np.zeros_like(t)
        for k in range(16):
            st = rng.uniform(0, 0.6)
            m = t >= st
            f = rng.uniform(1400, 4200)
            y[m] += np.sin(2 * np.pi * f * (t[m] - st)) * np.exp(-(t[m] - st) * 14) * 0.2
        y += bandpass(rng.standard_normal(len(t)), 1200, 6500) * np.exp(-t * 4) * 0.4 + boom(1.2, 0.6, 130, 40)
        return y * 0.8
    sfx("barrier_break", barrier_break)
    sfx("chapter_complete", lambda: np.concatenate([bell(midi(62), 2.5, 0.4), bell(midi(69), 2.2, 0.35), bell(midi(74), 2.4, 0.4), bell(midi(78), 2.6, 0.3)]))
    # UI
    sfx("ui_move", lambda: bell(midi(86), 0.3, 0.35))
    def ui_select():
        buf = np.zeros(int(1.07 * SR))
        add(buf, bell(midi(69), 1.0, 0.5), 0.0)
        add(buf, bell(midi(76), 1.0, 0.45), 0.07)
        return buf
    sfx("ui_select", ui_select)
    def ui_back():
        buf = np.zeros(int(0.76 * SR))
        add(buf, bell(midi(69), 0.6, 0.4), 0.0)
        add(buf, bell(midi(62), 0.7, 0.4), 0.06)
        return buf
    sfx("ui_back", ui_back)


def main():
    print("Generating music...")
    tracks = {"menu": make_menu, "battle": make_battle, "boss": make_boss, "victory": make_victory}
    for ch in ("kumarikandam", "vindhya", "agni", "himavat"):
        tracks[ch] = (lambda c=ch: make_chapter(c))
    for name, fn in tracks.items():
        mx = fn()
        stereo = mx.ndim == 2
        write_wav(name, mx, stereo=stereo)
    print("Generating SFX...")
    make_sfx()
    print("Done.")


if __name__ == "__main__":
    main()
