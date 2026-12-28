#!/usr/bin/env python3
"""Erzeugt die Gruselklänge und die Musik in assets/audio/ (selbst synthetisiert, frei nutzbar).
Aufruf:  python3 tools/make_sounds.py      (braucht numpy und ffmpeg)"""
import os, subprocess, tempfile, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = np.random.default_rng(1922)

def t_(dur): return np.arange(int(dur * SR)) / SR
def noise(n): return rng.uniform(-1, 1, n)

def band(x, lo=0.0, hi=SR / 2, soft=1.25):
    """Weicher Bandpass im Frequenzbereich (zirkulär, also auch für Schleifen)."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = np.ones_like(f)
    if lo > 0: g *= 1 / (1 + (lo / np.maximum(f, 1e-3)) ** (4 * soft))
    if hi < SR / 2: g *= 1 / (1 + (f / hi) ** (4 * soft))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))

def reso(x, freq, q=12.0):
    """Resonanz um eine Frequenz (Formant, Holz, Metall)."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / np.sqrt(1 + (q * (f / freq - freq / np.maximum(f, 1e-3))) ** 2)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))

def reverb(x, sec=1.6, wet=0.3, tone=3500, loop=False):
    ir_t = t_(sec)
    ir = band(noise(len(ir_t)) * np.exp(-ir_t * 6.0 / sec), 80, tone)
    ir[: int(0.012 * SR)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    n = len(x) if loop else len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    dry = np.zeros(n); dry[: len(x)] = x
    return dry * (1 - wet) + y * wet

def norm(x, peak=0.9): return x * peak / (np.max(np.abs(x)) + 1e-9)
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def fade(x, a=0.005, r=0.02):
    x = x.copy()
    na, nr = int(a * SR), int(r * SR)
    x[:na] *= np.linspace(0, 1, na); x[-nr:] *= np.linspace(1, 0, nr)
    return x

def saw(phase): return 2 * ((phase / (2 * np.pi)) % 1.0) - 1
def phase_of(freq): return np.cumsum(2 * np.pi * freq / SR)

def put(b, at, x, gain=1.0):
    """Mischt x bei Sekunde at in b; läuft am Ende um (nahtlose Schleifen)."""
    i = (int(at * SR) + np.arange(len(x))) % len(b)
    np.add.at(b, i, x * gain)

def save(name, x, peak=0.9):
    x = norm(x, peak)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "3",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(path)

# ------------------------------------------------------------ Geräusche

def scream():
    t = t_(1.7); n = len(t); p = t / t[-1]
    f0 = np.interp(p, [0, 0.08, 0.5, 1], [420, 1050, 1180, 520]) * (1 + 0.035 * np.sin(2 * np.pi * 7.5 * t)) * (1 + 0.02 * band(noise(n), 0, 40) * 8)
    v = saw(phase_of(f0)) + 0.6 * saw(phase_of(f0 * 1.013)) + 0.35 * saw(phase_of(f0 * 0.502))
    voice = reso(v, 950, 5) + 0.9 * reso(v, 1500, 7) + 0.7 * reso(v, 2900, 9) + 0.25 * v
    voice += 0.5 * band(noise(n), 1800, 7000)
    voice = drive(norm(voice), 3.2) * np.interp(p, [0, 0.03, 0.75, 1], [0, 1, 0.8, 0])
    boom = np.sin(phase_of(np.interp(p, [0, 0.4, 1], [90, 38, 30]))) * np.exp(-t * 3.5)
    return reverb(voice + 0.55 * boom, 1.4, 0.22)

def growl():
    t = t_(1.8); n = len(t); p = t / t[-1]
    f0 = 58 + 14 * np.sin(2 * np.pi * 0.7 * t) + 60 * band(noise(n), 0, 12)
    v = saw(phase_of(f0)) + 0.7 * noise(n)
    fry = 0.55 + 0.45 * np.sign(np.sin(phase_of(27 + 6 * np.sin(2 * np.pi * 1.3 * t))))
    y = (reso(v, 160, 3) + 0.8 * reso(v, 520, 5) + 0.35 * reso(v, 1150, 6)) * fry
    return reverb(drive(norm(y), 2.6) * np.sin(np.pi * p) ** 0.6, 1.2, 0.2, 2500)

def whisper():
    b = np.zeros(int(3.2 * SR))
    at = 0.05
    while at < 2.7:
        d = rng.uniform(0.09, 0.26)
        x = noise(int(d * SR))
        f1, f2 = rng.choice([380, 520, 700, 850]), rng.choice([1100, 1700, 2300])
        y = reso(x, f1, 6) + reso(x, f2, 8) + 0.25 * band(x, 4500, 8000)
        put(b, at, y * np.hanning(len(x)), rng.uniform(0.5, 1.0))
        if rng.random() < 0.4: put(b, at + 0.04, np.roll(y, 300) * np.hanning(len(x)), 0.5)
        at += d * rng.uniform(0.7, 1.15)
    return reverb(b, 2.0, 0.42, 6000)

def creak():
    t = t_(1.6); n = len(t); p = t / t[-1]
    rate = 28 + 70 * np.sin(np.pi * p) ** 2 + 260 * band(noise(n), 0, 9)
    ph = phase_of(np.maximum(rate, 8))
    pulses = np.zeros(n)
    pulses[1:][np.diff(np.floor(ph / (2 * np.pi))) > 0] = 1
    pulses *= 0.6 + 0.8 * rng.random(n)
    y = reso(pulses, 420, 22) + 0.8 * reso(pulses, 940, 30) + 0.5 * reso(pulses, 1830, 36)
    return reverb(norm(y) * np.sin(np.pi * p) ** 0.4, 1.2, 0.25)

def wood_hit(f):
    t = t_(0.35)
    y = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d) for m, a, d in [(1, 1.0, 22), (2.4, 0.6, 30), (4.1, 0.35, 45)])
    return y + band(noise(len(t)), 200, 3000) * np.exp(-t * 60)

def knock():
    b = np.zeros(int(1.3 * SR))
    for at, g in [(0.02, 0.8), (0.34, 0.9), (0.72, 1.0)]:
        put(b, at, wood_hit(105 + rng.uniform(-6, 6)), g)
    return reverb(b, 1.3, 0.3, 2500)

def heart():
    t = t_(0.9)
    b = np.zeros(len(t))
    for at, f, g in [(0.0, 58, 1.0), (0.27, 50, 0.7)]:
        u = t_(0.3)
        put(b, at, np.sin(phase_of(f * np.exp(-u * 4) + 24)) * np.exp(-u * 13) * np.minimum(1, u * 200), g)
    return b

def breath():
    t = t_(2.2); n = len(t)
    env = np.interp(t, [0, 0.35, 0.85, 1.0, 1.25, 1.8, 2.2], [0, 0.8, 0.05, 0, 1.0, 0.35, 0])
    x = noise(n)
    y = reso(x, 600, 3) + 0.8 * reso(x, 1500, 4) + 0.3 * band(x, 3000, 6000)
    rattle = 1 + 0.6 * np.sin(phase_of(31 + 4 * np.sin(2 * np.pi * t))) * (t > 1.1)
    return reverb(y * env * rattle, 0.9, 0.2)

def drip():
    b = np.zeros(int(1.6 * SR))
    for at, f, g in [(0.02, 900, 1.0), (0.55, 1250, 0.5), (0.9, 800, 0.35)]:
        u = t_(0.12)
        put(b, at, np.sin(phase_of(f * (1 + u * 9))) * np.exp(-u * 45), g)
    return reverb(b, 1.8, 0.45, 7000)

def squeak():
    b = np.zeros(int(0.9 * SR))
    at = 0.0
    for _ in range(rng.integers(3, 6)):
        d = rng.uniform(0.05, 0.12)
        u = t_(d)
        f = rng.uniform(2600, 3900) + 900 * np.sin(np.pi * u / d) + 250 * np.sin(2 * np.pi * 70 * u)
        ph = phase_of(f)
        put(b, at, (np.sin(ph) + 0.3 * np.sin(2 * ph)) * np.hanning(len(u)), rng.uniform(0.6, 1))
        at += d + rng.uniform(0.02, 0.08)
    return reverb(b, 0.8, 0.25, 7000)

def ping(f, d, decay):
    u = t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * u + rng.uniform(0, 6)) for m, a in [(1, 1), (2.76, 0.6), (5.4, 0.35), (8.9, 0.2)]) * np.exp(-u * decay)

def chains():
    b = np.zeros(int(2.0 * SR))
    for _ in range(42):
        put(b, rng.uniform(0, 1.6), ping(rng.uniform(500, 1500), 0.25, rng.uniform(18, 40)), rng.uniform(0.2, 1))
    return reverb(b, 1.6, 0.35, 7000)

def scrape():
    t = t_(2.0); n = len(t); p = t / t[-1]
    x = noise(n) * (0.5 + 0.5 * np.sign(np.sin(phase_of(55 + 200 * band(noise(n), 0, 6)))))
    y = reso(x, 2150, 45) + reso(x, 3170, 55) + 0.7 * reso(x, 760, 30)
    return reverb(norm(y) * np.sin(np.pi * p) ** 0.7, 1.8, 0.3, 6000)

def sting():
    t = t_(2.4); p = t / t[-1]
    y = sum(saw(phase_of(f * (1 + 0.006 * np.sin(2 * np.pi * (5 + i) * t)))) for i, f in enumerate([311, 330, 440, 466, 622, 659, 932]))
    y = band(y, 250, 5000) * np.exp(-t * 1.4)
    boom = np.sin(phase_of(np.interp(p, [0, 0.3, 1], [110, 36, 28]))) * np.exp(-t * 2.0)
    hit = band(noise(len(t)), 60, 2500) * np.exp(-t * 22)
    return reverb(norm(y) * 0.8 + boom + 0.7 * hit, 2.0, 0.3)

def portal():
    t = t_(2.6); p = t / t[-1]
    y = sum(np.sin(phase_of(f * (1 + p * 1.6) * (1 + 0.01 * np.sin(2 * np.pi * (7 + i) * t)))) for i, f in enumerate([220, 277, 330, 415, 554]))
    wind = band(noise(len(t)), 300, 5000) * (0.5 + 0.5 * np.sin(phase_of(2 + 9 * p)))
    return reverb((norm(y) + 0.6 * wind) * np.sin(np.pi * p) ** 1.2, 2.4, 0.45, 7000)

def splash():
    t = t_(1.4); n = len(t)
    y = band(noise(n), 250, 5500) * np.exp(-t * 4.5) * np.minimum(1, t * 80) + 0.6 * band(noise(n), 40, 400) * np.exp(-t * 7)
    for _ in range(14):
        u = t_(0.07)
        put(y, rng.uniform(0.15, 1.0), np.sin(phase_of(rng.uniform(600, 1600) * (1 + u * 10))) * np.exp(-u * 60), rng.uniform(0.1, 0.35))
    return reverb(y, 1.4, 0.3, 6000)

def static():
    t = t_(1.5); n = len(t)
    y = band(noise(n), 700, 8000) * (0.6 + 0.4 * np.sign(np.sin(phase_of(19 + 40 * band(noise(n), 0, 5)))))
    voice = reso(saw(phase_of(130 + 80 * band(noise(n), 0, 4) * 6)), 800, 8) * (np.sin(2 * np.pi * 2.3 * t) > 0.2)
    return fade(norm(y) * 0.7 + norm(voice) * 0.3)

# ------------------------------------------------------------ Musik (nahtlose Schleifen)

def note(freq, d, decay, harm=(1.0, 0.35, 0.15), det=0.0):
    u = t_(d)
    y = sum(a * np.sin(2 * np.pi * freq * (i + 1) * u * (1 + det * i)) for i, a in enumerate(harm))
    return y * np.exp(-u * decay) * np.minimum(1, u * 300) * np.minimum(1, (d - u) * 40)

def pad(freq, d, detune=0.004):
    u = t_(d)
    y = sum(np.sin(2 * np.pi * freq * m * u + i) for i, m in enumerate([1 - detune, 1, 1 + detune]))
    y += 0.3 * np.sin(2 * np.pi * freq * 2 * u)
    return y * np.sin(np.pi * u / d) ** 1.5

def drone(length, freqs):
    u = t_(length)
    y = np.zeros(len(u))
    for f, a, lfo in freqs:
        f = round(f * length) / length  # ganze Zahl von Schwingungen
        y += a * np.sin(2 * np.pi * f * u) * (0.7 + 0.3 * np.sin(2 * np.pi * lfo / length * u))
    return y

def wind(length, lo, hi, gain, sweeps=2):
    u = t_(length)
    return band(noise(len(u)), lo, hi) * gain * (0.6 + 0.4 * np.sin(2 * np.pi * sweeps / length * u))

def m_night():
    L = 32.0
    b = drone(L, [(41.2, 0.5, 1), (41.6, 0.4, 3), (61.7, 0.15, 2), (43.65, 0.12, 5)]) + wind(L, 120, 900, 0.55, 3)
    for at, f in [(3, 466), (10.5, 440), (17, 311), (24, 329.6), (29, 207.6)]:
        put(b, at, pad(f, 5.5, 0.008), 0.09)
    for at in [6.0, 14.2, 21.7, 27.3]:
        put(b, at, ping(rng.uniform(170, 420), 2.5, 2.2), 0.09)
    for at in [8.0, 25.0]:
        put(b, at, whisper(), 0.06)
    return reverb(b, 3.0, 0.3, 3500, loop=True)

def m_day():
    L = 25.6
    b = drone(L, [(55.0, 0.16, 2), (82.4, 0.07, 3)]) + wind(L, 200, 700, 0.08)
    mel = [440, 523, 659, 523, 587, 698, 659, 494, 440, 523, 659, 880, 831, 659, 587, 494,
           440, 523, 659, 523, 587, 698, 784, 698, 659, 587, 523, 494, 466, 440, 415, 440]
    for i, f in enumerate(mel):
        wrong = 0.985 if i in (11, 27, 30) else 1.0
        put(b, i * 0.8 + rng.uniform(0, 0.02), note(f * wrong, 2.0, 2.6, (1, 0.15, 0.3, 0.1)), 0.2)
        if i % 4 == 0:
            put(b, i * 0.8, note([110, 146.8, 110, 164.8][(i // 4) % 4], 3.2, 0.9), 0.18)
    return reverb(b, 2.2, 0.3, 5000, loop=True)

def m_chase():
    L = 6.4
    b = drone(L, [(55, 0.25, 8), (58.3, 0.2, 4)])
    for i in range(32):
        u = t_(0.22)
        kick = np.sin(phase_of(150 * np.exp(-u * 25) + 42)) * np.exp(-u * 18)
        if i % 4 in (0, 3): put(b, i * 0.2, kick, 0.9)
        put(b, i * 0.2, band(noise(len(u)), 3000, 9000) * np.exp(-u * 45), 0.16 if i % 2 else 0.3)
        f = [110, 110, 116.5, 110, 110, 130.8, 116.5, 103.8][i % 8]
        put(b, i * 0.2, band(saw(phase_of(np.full(len(u), f))), 60, 1800) * np.exp(-u * 9), 0.42)
    u = t_(L)
    strings = sum(saw(2 * np.pi * (round(f * L) / L) * u) for f in [622.3, 659.3, 932.3])
    b += band(strings, 500, 4000) * 0.075 * (0.4 + 0.6 * (np.sin(2 * np.pi * 8 * u) > 0))
    return reverb(b, 0.8, 0.18, 4000, loop=True)

def m_market():
    L = 19.2
    b = drone(L, [(98, 0.06, 1)]) + wind(L, 2500, 6000, 0.02)
    chords = [(261.6, 329.6, 392), (220, 261.6, 329.6), (174.6, 220, 261.6), (196, 246.9, 293.7)]
    mel = [523, 659, 784, 659, 587, 740, 880, 740, 494, 587, 784, 587, 523, 494, 440, 392, 523, 659, 784, 988, 880, 740, 659, 622]
    for i, f in enumerate(mel):
        put(b, i * 0.8, note(f, 1.1, 3.2, (1, 0.5, 0.2)), 0.16)
        put(b, i * 0.8 + 0.4, note(f * 0.5, 0.45, 6), 0.09)
    for i in range(12):
        for f in chords[(i // 3) % 4]:
            put(b, i * 1.6, pad(f * 0.5, 1.8), 0.035)
    # Leiern wie ein altes Band.
    u = np.arange(len(b)) + 45 * np.sin(2 * np.pi * 5 * np.arange(len(b)) / len(b))
    b = np.interp(u % len(b), np.arange(len(b)), b)
    return reverb(b, 1.6, 0.25, 4000, loop=True)

def m_school():
    L = 19.2
    b = drone(L, [(65.4, 0.14, 2), (69.3, 0.07, 1)])
    mel = [784, 659, 698, 523, 784, 880, 698, 659, 587, 523, 587, 494]
    for i, f in enumerate(mel):
        put(b, i * 1.6, note(f, 2.4, 2.0, (1, 0.05, 0.25, 0.0, 0.1)), 0.2)
        put(b, i * 1.6 + 0.8, note(f * (0.749 if i % 3 else 0.707), 1.6, 2.6, (1, 0.05, 0.2)), 0.08)
    for at in [4.6, 14.2]:
        put(b, at, note(1046, 3.0, 1.2, (1, 0, 0.3), 0.003)[::-1], 0.09)
    return reverb(b, 2.6, 0.38, 6000, loop=True)

def m_menu():
    L = 32.0
    b = drone(L, [(65.4, 0.3, 2), (98, 0.12, 3), (66.2, 0.18, 1)]) + wind(L, 150, 600, 0.18)
    for i, f in enumerate([523, 622, 784, 740, 523, 622, 415, 392, 523, 622, 932, 880, 784, 622, 587, 523]):
        put(b, i * 2.0, note(f, 3.5, 1.3, (1, 0.45, 0.2, 0.1), 0.001), 0.13)
    for at, f in [(0, 130.8), (8, 103.8), (16, 116.5), (24, 98)]:
        put(b, at, pad(f, 9.0), 0.12)
    put(b, 30.0, heart(), 0.3)
    return reverb(b, 3.2, 0.35, 4500, loop=True)

def m_sewer():
    L = 28.8
    b = drone(L, [(36.7, 0.5, 2), (37.1, 0.35, 1), (55, 0.1, 3)]) + wind(L, 300, 1600, 0.16, 5) + wind(L, 60, 220, 0.5, 2)
    for _ in range(34):
        u = t_(0.12)
        put(b, rng.uniform(0, L), np.sin(phase_of(rng.uniform(700, 1800) * (1 + u * 9))) * np.exp(-u * 45), rng.uniform(0.05, 0.3))
    for i, f in enumerate([196, 233, 220, 185, 196, 175, 165, 185]):
        put(b, i * 3.6, note(f, 3.6, 0.9, (1, 0.6, 0.3, 0.2), 0.002), 0.09)
    put(b, 11.0, squeak(), 0.12); put(b, 23.0, chains(), 0.07)
    return reverb(b, 3.2, 0.42, 3000, loop=True)

def m_hotel():
    L = 28.8  # langsamer Walzer
    b = drone(L, [(55, 0.12, 1)])
    bass = [110, 87.3, 98, 82.4]
    mel = [(0, 440), (1.2, 523), (1.8, 494), (2.4, 440), (3.6, 415), (4.8, 440), (7.2, 349), (8.4, 440), (9.0, 415), (9.6, 349),
           (10.8, 330), (14.4, 392), (15.6, 494), (16.2, 466), (16.8, 440), (18.0, 392), (19.2, 330), (21.6, 415), (22.8, 494), (24.0, 523), (25.2, 494), (26.4, 415)]
    for i in range(16):
        at = i * 1.8
        root = bass[(i // 4) % 4]
        put(b, at, note(root, 0.9, 3.5), 0.26)
        for k in (0.6, 1.2):
            for m in (2.0, 2.378, 3.0):
                put(b, at + k, note(root * m, 0.4, 7), 0.05)
    for at, f in mel:
        put(b, at, note(f * 1.0, 1.6, 2.0, (1, 0.5, 0.25, 0.1), 0.0015), 0.14)
    u = np.arange(len(b)) + 60 * np.sin(2 * np.pi * 11 * np.arange(len(b)) / len(b))
    b = np.interp(u % len(b), np.arange(len(b)), b)
    crackle = np.zeros(len(b))
    crackle[rng.integers(0, len(b), 500)] = rng.uniform(-0.35, 0.35, 500)
    return reverb(band(b, 150, 3200), 1.8, 0.3, 3000, loop=True) + crackle

def m_astral():
    L = 32.0
    b = drone(L, [(55, 0.2, 1), (82.4, 0.12, 2), (110.3, 0.08, 3)]) + wind(L, 2000, 7000, 0.04, 3)
    for i, chord in enumerate([(220, 277.2, 415.3), (174.6, 261.6, 329.6), (196, 293.7, 369.9), (164.8, 246.9, 311.1)]):
        for f in chord:
            put(b, i * 8.0 - 1.0, pad(f, 10.0, 0.003), 0.09)
    scale = [880, 988, 1108, 1319, 1480, 1760, 2217]
    for i in range(46):
        put(b, i * 0.7 + rng.uniform(0, 0.3), note(float(rng.choice(scale)), 1.6, 2.6, (1, 0.1)), rng.uniform(0.02, 0.07))
    return reverb(b, 4.0, 0.5, 8000, loop=True)

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, fn, peak in [("scream", scream, 0.95), ("growl", growl, 0.85), ("whisper", whisper, 0.7), ("creak", creak, 0.7),
            ("knock", knock, 0.9), ("heart", heart, 0.9), ("breath", breath, 0.6), ("drip", drip, 0.6), ("squeak", squeak, 0.55),
            ("chains", chains, 0.65), ("scrape", scrape, 0.6), ("sting", sting, 0.9), ("portal", portal, 0.75), ("splash", splash, 0.75),
            ("static", static, 0.45)]:
        save(name, fn(), peak)
    for name, fn, peak in [("night", m_night, 0.6), ("day", m_day, 0.55), ("chase", m_chase, 0.75), ("market", m_market, 0.5),
            ("school", m_school, 0.5), ("menu", m_menu, 0.65), ("sewer", m_sewer, 0.65), ("hotel", m_hotel, 0.55), ("astral", m_astral, 0.55)]:
        save("music_" + name, fn(), peak)
    print("fertig:", len(os.listdir(OUT)), "Dateien in", os.path.normpath(OUT))
