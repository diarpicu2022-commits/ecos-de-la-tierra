"""La bodega de semillas de Suri y las piezas que necesita la Llanura para jugarse.

Escribe assets/world/living/{cellar,jars,seeds,crops,husk_gate,echo_foe,patch_*}.png, data/world/living_cellar.json,
data/world/living_echo.json y assets/audio/living/amb_wind.ogg.
"""
import json
import subprocess
import tempfile
import wave as wav
from pathlib import Path
import numpy as np
from PIL import Image
import gen_living_cave as c
from gen_living_monster import BARK, FIRE, OUT, ROOT, Page, bind, reach, wave
from gen_living_plain import FADE, GOLD, SERE, SQUASH, bed
from gen_living_plain_monster import CANE, DRY, GREEN, INK, PALE, SILK, blade, cob

ROOMS = [(3, 11, 8, 14), (4, 15, 5, 15), (6, 9, 7, 10), (5, 4, 17, 8)]
CLAY = ["#2a1218", "#7a3a28", "#a4543a", "#c8744c", "#e49a68", "#f8c898"]
# El eco es la misma caña, pero lavada: una copia siempre sale más pálida.
GHOST = ["#22141a", "#7a6048", "#a68a62", "#ccb286", "#e8d6ac", "#fbf0d0"]
STEM = ["#22141a", "#5e463c", "#866650", "#aa8a6a", "#c8ac88", "#e4d0ac"]


def icon(p, kind, x, y):
    """Semillas a tamaño de letrero: mazorca, vaina de fríjol y calabaza."""
    if kind == 0:
        cob(p, x, y, 8, 13, 24, [GOLD])
        p.limb([(x - 3, y + 6), (x - 4, y)], [2, .6], GREEN, 0, False)
    elif kind == 1:
        p.limb([(x - 5, y + 3), (x, y - 1), (x + 5, y - 5)], [1.6, 3, 1.4], GREEN, 0, False)
        for a, b in ((-3, 2), (0, 0), (3, -3)):
            p.dots([(x + a + i, y + b + j - 1) for i in (0, 1) for j in (0, 1)], "#d8483c")
    else:
        p.limb([(x - 3, y + 1), (x + 3, y + 1)], [4.6, 4.6], SQUASH, 0, False)
        for e in (-3, 0, 3):
            p.dots([(x + e, y + 1 + j) for j in range(-3, 4)], SQUASH[2])
        p.limb([(x, y - 4), (x + 1, y - 7)], [1.4, 1], GREEN, 0, False)


def echo(arms=(60, 70), lift=0.0, sq=0.0, tick=0.0, lean=0.0, dizzy=False, faint=False):
    """Copia pequeña del Espectro. Tiene su silueta entera: falda de hojas, cañas y cabeza de mazorca."""
    p = Page(64, 72, (32, 62))
    d = np.hypot(p.x / 14, (p.y - 1) / 4)
    p.ink(d <= 1, "#2a1820")
    hy, cy = -15 + sq * .6 - lift, -28 + sq - lift
    for i in (0, 6, 1, 5, 2, 4, 3, 7, 8):
        t = (i / 3 - 1) if i < 7 else (-.5, .5)[i - 7]
        blade(p, t * 6, hy - 4, 90 - t * 38 + 7 * wave(tick, i * .15), (20 if i < 7 else 15) + lift * .4 - sq * .6, 3.6, GHOST if i % 2 else DRY, -t * 16, i)
    for i in (-1, 1, 0):
        p.limb([(i * 3.4, hy + 1), (lean + i * 4.4, cy - 3)], [2.2, 2.4], STEM, i, False)
    p.limb([(-7, hy - 3), (7, hy - 3)], [1.3, 1.3], ["#1c1420", "#3c3444", "#5c5264", "#80748a", "#a89cb0", "#d0c8d8"], 0, False)
    for s, a in ((-1, arms[0]), (1, arms[1])):
        q = a if s > 0 else 180 - a
        sx, sy = lean + s * 7, cy - 1
        elbow = reach(sx, sy, q - 22 * s, 8)
        hand = reach(*elbow, q + 20 * s, 8)
        p.limb([(sx, sy), elbow, hand], [1.9, 1.7, 1.3], STEM, 0, False)
        for e in (-34, -4, 26):
            blade(p, *hand, q + e * s, 9, 1.8, DRY, -s * 46, e)
        for e in (34, 2, -34):
            blade(p, sx, sy - 1, (e if s > 0 else 180 - e), 12, 2.6, GHOST, s * 34, 0)
    hx, ky = lean * 1.3, cy - 14 + (4 if faint else 0)
    tilt = lean * 1.2 + (10 if faint else 3 * wave(tick))
    for a in (-156, -24, -126, -54):
        blade(p, hx, ky + 8, a + tilt, 19, 3.6, DRY, 34 if a < -90 else -34, a)
    for i in (-2, -1, 0, 1, 2):
        x, y = reach(hx, ky, tilt - 90, 10)
        p.limb([(x + i, y + 1), (x + i * 3 + wave(tick, .1 * i), y - 5)], [1, .5], SILK, 0, False)
    cob(p, hx, ky, 18, 23, tilt, [PALE])
    for s in (-1, 1):
        ex, ey = round(hx + s * 4), round(ky - 1)
        if dizzy:
            p.dots([(ex + k, ey + k * e) for k in (-2, -1, 0, 1, 2) for e in (-1, 1)], INK)
            continue
        for i in range(-3, 4):  # Ojos inclinados al centro, como los del grande.
            y = ey - 1 + round(-s * i * .6)
            p.dots([(ex + i, y + j) for j in range(0, 3 if faint else 5 - (abs(i) > 2) * 2)], INK)
            if abs(i) < 2:
                p.dots([(ex + i, y + j) for j in ((1,) if faint else (1, 2, 3))], FIRE[2 if faint else 4])
    for i in range(-5, 6):
        p.dots([(hx + i, ky + 6 + (abs(i) < 4) + j) for j in range(3)], INK)
        if i % 3 == 0:
            p.dots([(hx + i, ky + 7)], PALE[4])
    return p.image()


def husks(k):
    """Rastrojo enredado que el viento amontona en el puente."""
    p = Page(48, 48, (24, 42))
    t = k / 8
    d = np.hypot(p.x / 21, (p.y - 1) / 5)
    p.ink(d <= 1, "#2a1820")
    rnd = np.random.default_rng(9)
    for i in range(38):
        x, y = rnd.uniform(-11, 11), -26 + i * .7 + rnd.uniform(-2, 2)
        a = rnd.uniform(-60, 30) if x > 0 else rnd.uniform(150, 240)
        blade(p, x, y, a + 5 * wave(t, i * .13), rnd.uniform(9, 13), 2.8, (SERE, FADE, DRY)[i % 3], rnd.uniform(-50, 50), i)
    cob(p, -7, -14, 9, 15, 62, [PALE], 2, 3)
    cob(p, 8, -8, 9, 14, -48, [PALE], 5, 4)
    return p.image()


def patch(kind):
    """Parcela sin cerco: el Espectro la siembra en su claro."""
    im = bed(kind)
    p = Page(72, 60, (36, 50))
    r = np.hypot(p.x / 31, (p.y + 18) / 19) + .07 * np.sin(np.arctan2(p.y + 18, p.x) * 7)
    a = np.asarray(im).copy()
    frame = (np.abs(np.abs(p.x) - 33) < 3) | (p.y > 0) | ((p.y < -37) & (p.y > -44) & (r > .8))
    a[(r > 1) | frame & (r > .9)] = 0
    return Image.fromarray(a, "RGBA")


def wind():
    """Viento entre hojas secas. Dos ráfagas en un ciclo de 14 segundos que empata consigo mismo."""
    sr, n = 32000, 32000 * 14
    rnd = np.random.default_rng(8)
    f = np.fft.rfftfreq(n, 1 / sr)

    def tone(lo, hi, q):
        x = np.fft.irfft(np.fft.rfft(rnd.normal(size=n)) * (f > lo) * (f < hi) / np.maximum(f, 40) ** q, n)
        return x / x.std()

    t = np.arange(n) / n
    gust = .35 + .4 * (.5 - .5 * np.cos(t * (2 * np.pi))) + .25 * (.5 - .5 * np.cos(t * (2 * np.pi) * 3 + 1))
    crackle = np.clip(tone(2, 14, 0), 0, None) ** 2
    x = tone(60, 420, .8) * .5 * gust + tone(1800, 7500, .4) * .16 * gust ** 2 * (.4 + crackle)
    x = x / np.abs(x).max() * .5
    with tempfile.TemporaryDirectory() as d:
        path = str(Path(d) / "w.wav")
        with wav.open(path, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "3", str(ROOT / "assets/audio/living/amb_wind.ogg")], check=True)


def main():
    c.W, c.H = 21, 18
    c.FLOOR = {(x, y) for a, b, d, e in ROOMS for x in range(a, d + 1) for y in range(b, e + 1)}
    c.FLOOR -= {(5, 4), (17, 4), (17, 8), (8, 14), (3, 11)}
    c.BIG_ROOTS, c.LIGHTS, c.TINT = False, ((5, 16),), (1.14, 1.0, .9)
    c.cave().save(OUT / "cellar.png")
    rows = ["".join("0" if (x, y) in c.FLOOR else "X" for x in range(c.W)) for y in range(c.H)]
    (ROOT / "data/world/living_cellar.json").write_text(json.dumps({"w": c.W, "h": c.H, "offset": 44, "cells": rows}), encoding="utf8")

    jars = Image.new("RGBA", (48 * 3, 60))
    for k in range(3):
        p = Page(48, 60, (24, 52))
        p.ink(np.hypot(p.x / 19, (p.y - 1) / 5) <= 1, "#1c1220")
        p.limb([(0, -10), (0, -20), (0, -27)], [13, 17, 12], CLAY, k, False)
        p.limb([(-9, -39), (9, -39)], [3, 3], CLAY, 0, False)
        p.ink(np.hypot(p.x / 9, (p.y + 40) / 2.4) <= 1, INK)
        for y in (-29, -10):
            p.dots([(x, y + abs(x) // 7) for x in range(-13, 14)], PALE[3])
        tag = np.hypot(p.x / 10.5, (p.y + 19) / 9.5) < 1
        p.edge(tag, INK); p.ink(tag, PALE[4])
        icon(p, k, 0, -19)
        jars.paste(p.image(), (k * 48, 0))
    jars.save(OUT / "jars.png")
    crops = Image.new("RGBA", (72, 24))
    for k in range(3):
        p = Page(24, 24, (12, 13))
        icon(p, k, 0, 0)
        crops.paste(p.image(), (k * 24, 0))
    crops.save(OUT / "crops.png")
    p = Page(40, 18, (0, 0))  # Bolsa de semillas: lo que lleva Ilan en la mano.
    p.limb([(12, 10), (20, 10)], [6.6, 7], SERE, 0, False)
    p.limb([(25, 7), (29, 5)], [2.6, 3.6], SERE, 0, False)
    p.dots([(25, y) for y in range(5, 11)], SILK[4])
    for (x, y), q in zip(((11, 8), (15, 12), (18, 7)), (GOLD[4], "#d8483c", SQUASH[4])):
        p.dots([(x + i, y + j) for i in (0, 1, 2) for j in (0, 1)], q)
    p.image().save(OUT / "seeds.png")
    gate = Image.new("RGBA", (48 * 8, 48))
    for k in range(8):
        gate.paste(husks(k), (k * 48, 0))
    gate.save(OUT / "husk_gate.png")
    for kind in ("dry", "maize", "bean"):
        patch(kind).save(OUT / f"patch_{kind}.png")
    info = {}
    bind({
        "walk": [echo((58 + 8 * wave(k / 8), 58 - 8 * wave(k / 8)), 2 + 2 * abs(wave(k / 8)), 0, k / 8, 1.4 * wave(k / 8)) for k in range(8)],
        "warn": [echo((50 - k * 24, 50 - k * 24), 0, 3 - k * .6, k / 5) for k in range(5)],
        "leap": [echo((-42, -42), 5, -1, k / 2, -2) for k in range(2)],
        "rest": [echo((76, 76), 0, 6 - k, k / 4, 0, faint=k < 3) for k in range(4)],
        "tired": [echo((78, 78), 0, 4 + wave(k / 6), k / 6, wave(k / 6), faint=True) for k in range(6)],
        "hit": [echo((36, 36), 1, 0, .3, -3, dizzy=True), echo((40, 40), 0, 2, .7, -1, dizzy=True)]}, "echo_foe", info)
    (ROOT / "data/world/living_echo.json").write_text(json.dumps(info), encoding="utf8")
    wind()


if __name__ == "__main__":
    main()
