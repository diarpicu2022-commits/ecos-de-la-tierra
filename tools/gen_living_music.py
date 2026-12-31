"""Una melodía propia para cada región, hecha con síntesis: cuerdas pulsadas, quena, marimba, campana, bombo y colchón.

Cada pieza sale dos veces. «_sick» es la región enferma, con el mismo acompañamiento casi vacío y la melodía apenas insinuada.
La otra es la región sana, con todos los instrumentos. Así la música también reverdece.
Escribe assets/audio/living/music_{village,basin,coast,plain,peak,crypt}{,_sick}.ogg. Necesita ffmpeg.
"""
import subprocess
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import wave

import numpy as np

SR = 44100
OUT = Path(__file__).resolve().parents[1] / "assets/audio/living"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
KINDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10)}

# Pulso en corcheas por minuto, corcheas por compás, acordes, vueltas de melodía y la melodía «nota:corcheas».
SONGS = {
    "village": (276, 6, "G D7 Em C G D7 G G C G D7 G C Am D7 G", 2, """B4:2 D5:1 G5:2 D5:1 F#5:2 E5:1 D5:3 E5:2 D5:1 B4:2 G4:1 C5:3 E5:3
        D5:2 B4:1 G4:2 B4:1 A4:2 C5:1 B4:2 A4:1 G4:6 R:3 D5:1 E5:1 F#5:1 G5:3 E5:2 C5:1 D5:3 B4:3 C5:2 D5:1 F#5:2 A5:1 G5:5 R:1
        E5:2 F#5:1 G5:2 E5:1 C5:2 E5:1 A5:3 F#5:1 E5:1 D5:1 C5:1 A4:1 F#4:1 G4:6"""),
    "basin": (152, 8, "Dm Bb F C Dm Gm A A Bb C F Dm Gm A Dm Dm", 1, """A4:3 F4:1 D4:4 D5:3 C5:1 Bb4:4 A4:2 C5:2 F5:4 E5:3 D5:1 C5:4
        D5:2 F5:2 A5:4 G5:2 F5:1 D5:1 Bb4:4 C#5:4 E5:4 A4:8 Bb4:2 D5:2 F5:4 E5:2 G5:2 E5:4 F5:3 E5:1 C5:4 D5:2 A4:2 F4:4
        G4:2 Bb4:2 D5:4 C#5:2 E5:2 A4:4 D5:8 R:8"""),
    "coast": (196, 8, "Am Am G G F F E E Am C G Am F G Am Am", 1, """A4:1 C5:1 E5:2 D5:1 C5:1 A4:2 R:1 A4:1 C5:1 D5:1 E5:4
        D5:1 B4:1 G4:2 B4:1 D5:1 G5:2 R:1 G5:1 F5:1 E5:1 D5:4 C5:1 F5:1 A5:2 G5:1 F5:1 C5:2 R:1 A4:1 C5:1 F5:1 E5:2 C5:2
        B4:1 E5:1 G#5:2 F5:1 E5:1 D5:2 E5:6 R:2 E5:2 A5:2 G5:1 E5:1 C5:2 E5:2 G5:2 E5:1 D5:1 C5:2 D5:1 E5:1 D5:1 B4:1 G4:2 B4:2
        C5:2 B4:2 A4:4 A4:1 C5:1 F5:2 E5:1 F5:1 A5:2 G5:1 F5:1 D5:2 B4:2 D5:2 E5:1 D5:1 C5:1 B4:1 A4:4 R:8"""),
    "plain": (250, 6, "D A7 D D7 G D A7 D Bm F#m G D Em A7 D D", 2, """F#5:3 E5:1 D5:2 C#5:2 E5:2 A4:2 D5:3 F#5:1 A5:2 C5:2 A4:2 F#4:2
        B4:2 D5:2 G5:2 F#5:3 E5:1 D5:2 E5:1 G5:1 E5:2 C#5:2 D5:6 B4:2 D5:2 F#5:2 A5:4 F#5:2 G5:3 F#5:1 E5:2 F#5:2 D5:2 A4:2
        G4:2 B4:2 E5:2 D5:2 C#5:2 E5:2 D5:6 R:6"""),
    "peak": (138, 8, "Em G D Em C G D Em Em C G D Am C Em Em", 1, """E5:3 G5:1 B5:4 A5:1 G5:1 D5:6 A4:2 D5:2 F#5:4 E5:8
        G5:3 E5:1 C5:4 D5:2 B4:2 G4:4 A4:2 B4:1 D5:1 F#5:4 E5:6 R:2 B5:3 A5:1 G5:4 E5:3 G5:1 E5:4 D5:2 G5:2 B5:4 A5:8
        C5:2 E5:2 A5:4 G5:3 E5:1 C5:4 B4:2 D5:2 E5:4 R:8"""),
    "crypt": (132, 8, "Cm Cm Ab Ab Fm Fm G G Cm Eb Bb Fm Ab G Cm Cm", 1, """G4:4 C5:4 Eb5:6 D5:2 C5:4 Ab4:4 Eb5:8 F5:4 Ab5:4
        G5:2 F5:2 C5:4 D5:4 B4:4 G4:8 Eb5:4 G5:4 Bb5:4 G5:4 F5:4 D5:4 C5:4 Ab4:4 C5:4 Eb5:4 D5:2 C5:2 B4:4 C5:8 R:8"""),
}
LEAD = {"village": "quena", "basin": "quena", "coast": "marimba", "plain": "harp", "peak": "quena", "crypt": "bell"}
SECOND = {"village": "harp", "basin": "marimba", "coast": "quena", "plain": "quena", "peak": "bell", "crypt": "quena"}


def midi(name):
    n = STEP[name[0]] + name.count("#") - name.count("b")
    return n + 12 * (int(name[-1]) + 1)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def chord(name):
    root = name[:2] if name[1:2] in ("#", "b") else name[:1]
    return (STEP[root[0]] + root.count("#") - root.count("b")) % 12, KINDS[name[len(root):]]


def curve(n, attack, release):
    """Entra y sale suave: sin chasquidos."""
    e = np.ones(n)
    a, r = min(n // 2, int(attack * SR)), min(n // 2, int(release * SR))
    e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    e[n - r:] *= np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return e


def harp(f, dur, rnd, soft=.5):
    """Cuerda pulsada (Karplus-Strong), por períodos enteros y afinada al final."""
    n = int(max(dur, .9) * 1.5 * SR)
    period = int(SR / f)
    s = rnd.uniform(-1, 1, period)
    for _ in range(2 + int(soft * 5)):
        s = .5 * (s + np.roll(s, 1))
    s /= np.abs(s).max()
    rows = []
    keep = .5 ** (1 / (f * .55))  # Las graves duran más.
    for _ in range(int(n / period) + 2):
        rows.append(s)
        s = keep * (.62 * s + .38 * np.roll(s, 1))
    x = np.concatenate(rows)
    real = period + .38  # El filtro alarga un poco cada vuelta.
    t = np.arange(n) * (f * real / SR)
    y = np.interp(t, np.arange(len(x)), x)
    return y * curve(n, .002, .25)


def quena(f, dur, rnd, soft=.5):
    n = int((dur + .12) * SR)
    t = np.arange(n) / SR
    sway = np.clip((t - .28) / .4, 0, 1) * .0055 * np.sin(2 * np.pi * 5.1 * t)
    ph = 2 * np.pi * np.cumsum(f * (1 + sway - .012 * np.exp(-t * 26))) / SR
    y = np.sin(ph) + .30 * np.sin(2 * ph + .4) + .14 * np.sin(3 * ph) + .04 * np.sin(4 * ph)
    air = rnd.normal(0, 1, n)
    air = np.convolve(air, np.ones(7) / 7, "same") - np.convolve(air, np.ones(45) / 45, "same")
    return (y + air * (.20 * np.exp(-t * 14) + .035)) * curve(n, .065, .14) * (.86 + .14 * np.sin(np.pi * np.clip(t / dur, 0, 1))) * .62


def marimba(f, dur, rnd, soft=.5):
    t = np.arange(int(1.1 * SR)) / SR
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 5.2) + .26 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t * 17) + .08 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 46)
    return y * curve(len(t), .002, .3) * .9


def bell(f, dur, rnd, soft=.5):
    t = np.arange(int(3.6 * SR)) / SR
    y = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * d) for k, a, d in ((.5, .3, .9), (1, 1, 1.2), (2.0, .5, 1.9), (2.76, .28, 3.1), (4.1, .13, 5.2)))
    return y * curve(len(t), .003, .8) * .5


def pad(f, dur, rnd, soft=.5):
    n = int((dur + .9) * SR)
    t = np.arange(n) / SR
    y = sum(np.sin(2 * np.pi * f * k * t * (1 + e) + k * e * 900) * a for k, a in ((1, 1), (2, .34), (3, .13), (4, .05)) for e in (-.0021, .0019))
    return y * curve(n, .8, .9) * .3


def drum(kind, rnd):
    t = np.arange(int(.42 * SR)) / SR
    if kind == "bombo":
        return np.sin(2 * np.pi * (58 * t + 34 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * 10) * curve(len(t), .002, .1)
    if kind == "rim":
        return (np.sin(2 * np.pi * 410 * t) * .5 + rnd.normal(0, .3, len(t))) * np.exp(-t * 70)
    x = rnd.normal(0, 1, len(t))
    return (x - np.convolve(x, np.ones(5) / 5, "same")) * np.exp(-t * 48) * curve(len(t), .008, .1)


VOICE = {"harp": harp, "quena": quena, "marimba": marimba, "bell": bell, "pad": pad}
BEAT = {"village": (("bombo", 0, 1), ("bombo", 4, .55), ("rim", 2, .5), ("rim", 5, .4)), "coast": (("bombo", 0, .8), ("bombo", 4, .8), ("shake", 0, .3), ("shake", 2, .8), ("shake", 3, .5), ("shake", 6, .8), ("shake", 7, .5), ("rim", 3, .4)),
        "plain": (("bombo", 0, .6), ("shake", 2, .5), ("shake", 4, .5)), "basin": (("bombo", 0, .5),), "peak": (("bombo", 0, .7), ("bombo", 3, .35)), "crypt": (("bombo", 0, .6), ("bombo", 1, .3))}
PLUCK = {"village": (0, 2, 3, 4, 5), "coast": (0, 2, 3, 4, 6, 7), "plain": (0, 1, 2, 3, 4, 5), "basin": (0, 2, 3, 5, 6), "peak": tuple(range(8)), "crypt": (0, 3, 6)}


def song(name, well):
    speed, size, chords, turns, tune = SONGS[name]
    rnd = np.random.default_rng(sum(map(ord, name)) + well)
    unit = 60 / speed
    chords = chords.split()
    notes, at = [], 0.0
    for w in tune.split():
        n, d = w.split(":")
        notes.append((at, None if n == "R" else midi(n), float(d)))
        at += float(d)
    assert at == size * len(chords), (name, at)
    plan = ([1, 0, 2] if turns == 2 else [1, 0]) if well else [0, 3]  # 1 y 2 llevan melodía, 0 descansa y 3 la insinúa.
    bars = sum(8 if p == 0 else 16 for p in plan)
    total = int(bars * size * unit * SR)
    mix = np.zeros((total + 6 * SR, 2))

    def put(y, when, gain, pan):
        i = max(0, int((when * unit + rnd.uniform(0, .008)) * SR))
        mix[i:i + len(y), 0] += y[:len(mix) - i] * gain * np.cos((pan + 1) * np.pi / 4)
        mix[i:i + len(y), 1] += y[:len(mix) - i] * gain * np.sin((pan + 1) * np.pi / 4)

    start = 0
    for part in plan:
        count = 8 if part == 0 else 16
        for b in range(count):
            root, kind = chord(chords[b])
            zero = (start + b) * size
            low = 36 + root if root > 3 else 48 + root
            for k in kind[:3]:
                put(pad(hz(48 + (root + k) % 12 + 7 * (k == 0 and root < 3) * 0), size * unit, rnd), zero, .11 if well else .15, (k - 4) / 9)
            put(harp(hz(low), size * unit * .8, rnd, .9), zero, .50, -.1)
            if well:
                put(harp(hz(low + 7), size * unit * .4, rnd, .9), zero + size / 2, .30, -.1)
                tones = sorted(55 + (root + k - 55) % 12 + o for k in kind for o in (0, 12))
                for j, u in enumerate(PLUCK[name]):
                    step = (0, 2, 4, 3, 1, 2, 4, 3)[(j + b % 2) % 8]
                    put(harp(hz(tones[step % len(tones)]), 1.1, rnd, .35), zero + u, .20 * rnd.uniform(.82, 1.1), .42)
                for what, u, g in BEAT[name]:
                    put(drum(what, rnd), zero + u, g * {"bombo": .5, "rim": .10, "shake": .07}[what], {"bombo": 0, "rim": -.4, "shake": .5}[what])
            elif b % 2 == 0:
                put(bell(hz(60 + (root + kind[1]) % 12), 1, rnd), zero + size * .5, .10, .5)
        if part:
            voice, gain = (VOICE[LEAD[name]], .40) if part == 1 else (VOICE[SECOND[name]], .38)
            for when, m, d in notes:
                if m is None or part == 3 and int(when // size) % 4:
                    continue
                if part == 3:  # Enferma: apenas el comienzo de cada frase, una octava abajo y muy lejos.
                    put(quena(hz(m - 12), d * unit * 1.1, rnd), start * size + when, .16, -.3)
                    continue
                put(voice(hz(m), d * unit * .96, rnd), start * size + when, gain * rnd.uniform(.92, 1.05), -.18)
                if part == 2 or when >= size * 8 and turns == 1:  # La segunda voz entra abajo, sobre una nota del acorde.
                    root, kind = chord(chords[int(when // size)])
                    under = max(q for q in range(m - 9, m - 2) if (q - root) % 12 in kind) if any((q - root) % 12 in kind for q in range(m - 9, m - 2)) else m - 12
                    put(VOICE[SECOND[name] if part == 1 else LEAD[name]](hz(under), d * unit * .9, rnd), start * size + when, .17, .25)
        start += count
    # Sala: una cola corta de reverberación, distinta en cada oído.
    long = {"crypt": 2.6, "peak": 2.4}.get(name, 1.5) * (1.3 if not well else 1)
    size_fft = 1 << int(np.ceil(np.log2(len(mix) + 4 * SR)))
    t = np.arange(int(long * SR)) / SR
    wet = np.zeros_like(mix)
    for c in (0, 1):
        tail = np.random.default_rng(40 + c).normal(0, 1, len(t)) * np.exp(-t * 6.9 / long)
        tail = np.convolve(tail, np.ones(9) / 9, "same")
        tail /= np.sqrt((tail ** 2).sum())
        wet[:, c] = np.fft.irfft(np.fft.rfft(mix[:, c], size_fft) * np.fft.rfft(tail, size_fft), size_fft)[:len(mix)]
    mix += wet * (.22 if well else .42)
    if not well:  # Enferma suena tapada, como detrás de una puerta.
        for c in (0, 1):
            f = np.fft.rfft(mix[:, c])
            q = np.fft.rfftfreq(len(mix), 1 / SR)
            mix[:, c] = np.fft.irfft(f / (1 + (q / 2600) ** 2), len(mix))
    # La cola del final vuelve al principio: así la vuelta no se nota.
    mix[:6 * SR] += mix[total:total + 6 * SR]
    mix = mix[:total]
    mix *= (.135 if well else .085) / np.sqrt((mix ** 2).mean())
    mix = np.tanh(mix * 1.15) / 1.15
    file = f"music_{name}" + ("" if well else "_sick")
    with tempfile.TemporaryDirectory() as d:
        raw = Path(d) / "a.wav"
        with wave.open(str(raw), "wb") as w:
            w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((np.clip(mix, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(raw), "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(OUT / f"{file}.ogg")], check=True)
    peak = np.abs(mix).max()
    seam = np.abs(mix[0] - mix[-1]).max()
    return f"{file:20} {total / SR:5.1f} s  rms {np.sqrt((mix ** 2).mean()):.3f}  pico {peak:.2f}  costura {seam:.3f}"


def job(a):
    return song(*a)


if __name__ == "__main__":
    names = [n for n in sys.argv[1:] if n in SONGS] or list(SONGS)
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(job, [(n, w) for n in names for w in (True, False)]):
            print(line)
