"""La Bodega de la Marea: cueva de la Costa donde Nix separa. También las piezas sueltas y el sonido del mar.

Escribe assets/world/living/{hold,sort_items,bins,bale_gate}.png, data/world/living_hold.json y assets/audio/living/amb_sea.ogg.
"""
import json
import subprocess
import tempfile
import wave as wav
from pathlib import Path
import numpy as np
from PIL import Image
import gen_living_cave as c
from gen_living_coast_monster import BLUE, INK, RED, WHITE, YELLOW, bale, bottle
from gen_living_monster import IRON, OUT, ROOT, Page, wave

ROOMS = [(3, 11, 7, 14), (4, 15, 5, 15), (4, 7, 6, 10), (4, 5, 11, 7), (12, 3, 27, 12)]
LEAF_DRY = ["#4a2a10", "#8a5424", "#b87c30", "#dca444", "#f4cc6c", "#fff0b0"]


def item(p, kind, y=0):
    if kind == 0:
        bottle(p, -8, y - 6, -20, 18, BLUE, 4.6)
    elif kind == 1:
        p.limb([(-6, y - 6), (6, y - 6)], [5, 5], IRON + [IRON[4]], 0, False)
        p.ink((np.abs(p.x + 1) < 3) & (np.abs(p.y - y + 6) < 5), RED[3])
        p.disc(7, y - 6, 2.6, 4.6, [INK, IRON[3], IRON[3], IRON[4], IRON[4]], False)
    else:
        p.limb([(-9, y - 3), (0, y - 7), (9, y - 9)], [1, 5.6, .8], LEAF_DRY, 0, False)
        p.dots([(-9 + i, y - 3 - round(i * .36)) for i in range(18)], LEAF_DRY[1])


def sea():
    """Ola tras ola: ruido suave que sube y baja en un ciclo de 12 segundos."""
    sr, n = 32000, 32000 * 12
    rnd = np.random.default_rng(4)
    f = np.fft.rfftfreq(n, 1 / sr)
    tone = lambda lo, hi, p: np.fft.irfft(np.fft.rfft(rnd.normal(size=n)) * (f > lo) * (f < hi) / np.maximum(f, 40) ** p, n)
    low, high = tone(40, 700, .9), tone(500, 6000, .6)
    low, high = low / low.std(), high / high.std()
    t = np.arange(n) / n
    swell = sum(a * np.clip(np.sin(np.pi * ((t * 1 - s) % 1) ** .55), 0, 1) ** 3 for a, s in ((1, 0), (.7, .36), (.85, .68)))
    x = low * (.35 + .45 * swell) + high * .5 * swell ** 1.6
    x = x / np.abs(x).max() * .5
    with tempfile.TemporaryDirectory() as d:
        path = str(Path(d) / "s.wav")
        with wav.open(path, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "3", str(ROOT / "assets/audio/living/amb_sea.ogg")], check=True)


def main():
    c.W, c.H = 31, 18
    c.FLOOR = {(x, y) for a, b, d, e in ROOMS for x in range(a, d + 1) for y in range(b, e + 1)}
    c.FLOOR -= {(12, 3), (27, 3), (12, 12), (27, 12), (3, 11), (7, 14), (3, 14)}
    c.BIG_ROOTS, c.LIGHTS, c.TINT = False, ((5, 16),), (1.08, 1.0, .98)
    c.cave().save(OUT / "hold.png")
    sheet = Image.new("RGBA", (128, 32))
    for k in range(4):
        p = Page(32, 32, (16, 26))
        item(p, k) if k < 3 else bale(p, 0, -9, 24, 19, 0, 90)
        sheet.paste(p.image(), (k * 32, 0))
    sheet.save(OUT / "sort_items.png")
    bins = Image.new("RGBA", (48 * 3, 56))
    for k, pal in enumerate((BLUE, IRON + [IRON[4]], LEAF_DRY)):
        p = Page(48, 56, (24, 48))
        m = (np.abs(p.x) < 18 + (p.y + 30) * -.06) & (p.y > -30) & (p.y < 3)
        p.edge(m, INK)
        tone = np.clip(np.rint(3.4 - p.x / 18 * 1.5), 1, 5).astype(int)
        p.px[m] = np.array([(*(int(q[i:i + 2], 16) for i in (1, 3, 5)), 255) for q in pal], np.uint8)[tone[m]]
        p.ink(m & (p.y > -2), pal[1])
        lid = (np.abs(p.x) < 21) & (np.abs(p.y + 31) < 3)
        p.edge(lid, INK); p.ink(lid, pal[4]); p.ink((np.abs(p.x) < 15) & (np.abs(p.y + 31) < 2), INK)
        tag = np.hypot(p.x / 13, (p.y + 14) / 10) < 1
        p.edge(tag, INK); p.ink(tag, WHITE[4])
        item(p, k, -8)
        bins.paste(p.image(), (k * 48, 0))
    bins.save(OUT / "bins.png")
    gate = Image.new("RGBA", (48 * 8, 48))
    for k in range(8):
        p = Page(48, 48, (24, 42))
        bale(p, 0, -13, 38, 27, 2 * wave(k / 8), 77)
        bottle(p, -6, -28, -30 + 12 * wave(k / 8), 14, YELLOW, 3.4)
        gate.paste(p.image(), (k * 48, 0))
    gate.save(OUT / "bale_gate.png")
    rows = ["".join("0" if (x, y) in c.FLOOR else "X" for x in range(c.W)) for y in range(c.H)]
    (ROOT / "data/world/living_hold.json").write_text(json.dumps({"w": c.W, "h": c.H, "offset": 46, "cells": rows}), encoding="utf8")
    sea()


if __name__ == "__main__":
    main()
