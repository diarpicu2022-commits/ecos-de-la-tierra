"""El Desagüe Viejo: cueva de la Cuenca, con canales de piedra por donde baja el alquitrán.

Reutiliza gen_living_cave.py con otro trazado. Escribe assets/world/living/{drain,boom_h,boom_v,roll,tar_spout}.png
y data/world/living_drain.json.
"""
import json
import numpy as np
from PIL import Image, ImageDraw
import gen_living_cave as c
from gen_living_basin_monster import GLOSS, TAR, drip
from gen_living_monster import OUT, ROOT, Page, wave

ROOMS = [(3, 11, 7, 14), (4, 15, 5, 15), (4, 7, 6, 10), (4, 5, 11, 7), (12, 3, 27, 12)]
c.W, c.H = 31, 18
c.FLOOR = {(x, y) for a, b, d, e in ROOMS for x in range(a, d + 1) for y in range(b, e + 1)}
c.FLOOR -= {(12, 3), (27, 3), (12, 12), (27, 12), (3, 11), (7, 14), (3, 14)}
c.BIG_ROOTS, c.LIGHTS, c.TINT = False, ((5, 16),), (.74, .92, 1.10)
SOURCE = (26, 7)
top = [(26, 6), (26, 5), (26, 4)] + [(x, 4) for x in range(25, 14, -1)]
mid = [(x, 7) for x in range(25, 14, -1)]
low = [(26, 8), (26, 9), (26, 10)] + [(x, 10) for x in range(25, 14, -1)]
link = [(21, 5), (21, 6), (18, 8), (18, 9)]
GOALS = [(15, 4), (15, 7), (15, 10)]


def boom(flat):
    """Barrera absorbente: salchicha de tela con cuerda y banderines."""
    im = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(im)
    for k in range(3):
        a = 1 + k * 10
        box = (a, 9, a + 10, 21) if flat else (9, a, 21, a + 10)
        d.rounded_rectangle(box, 4, fill="#e8e0d0" if k % 2 == 0 else "#eab020", outline="#2e2018")
        hi = (a + 2, 11, a + 8, 12) if flat else (11, a + 2, 12, a + 8)
        d.rectangle(hi, fill="#ffffff" if k % 2 == 0 else "#fff0a0")
        lo = (a + 2, 18, a + 8, 19) if flat else (18, a + 2, 19, a + 8)
        d.rectangle(lo, fill="#b8a890" if k % 2 == 0 else "#c88414")
    return im


def main():
    c.cave().save(OUT / "drain.png")
    boom(True).save(OUT / "boom_h.png")
    boom(False).save(OUT / "boom_v.png")
    im = Image.new("RGBA", (38, 18))
    d = ImageDraw.Draw(im)
    for k in range(3):
        d.rounded_rectangle((3 + k * 10, 2, 13 + k * 10, 12), 4, fill="#e8e0d0" if k % 2 == 0 else "#eab020", outline="#2e2018")
        d.line((6 + k * 10, 4, 10 + k * 10, 4), fill="#ffffff")
    im.save(OUT / "roll.png")
    sheet = Image.new("RGBA", (48 * 8, 48))
    for k in range(8):
        p = Page(48, 48, (24, 42))
        t = k / 8
        for r, col in ((17, TAR[0]), (15, TAR[1])):
            p.ink((p.x / r) ** 2 + (p.y / (r * .36)) ** 2 <= 1, col)
        high = 26 + 4 * wave(t)
        p.limb([(0, 0), (wave(t) * 1.5, -high * .5), (wave(t, .3) * 2.5, -high)], [7, 4.4, 6 + wave(t, .5)], TAR, 0, False)
        for i in range(6):
            a = (t + i / 6) % 1
            x, y = (i - 2.5) * 6 * a, -high - 6 * a + 34 * a * a
            p.ink(np.hypot(p.x - x, p.y - y) < 2.4 - a, TAR[2 + i % 2])
        m = (p.px[..., 3] > 0) & (np.abs(p.x + 2 - np.sin(p.y * .2 + t * 6.28) * 2) < 1) & (p.y < -4)
        for i, col in enumerate(GLOSS):
            p.ink(m & (((p.y + k * 3) // 4) % 6 == i), col)
        sheet.paste(p.image(), (k * 48, 0))
    sheet.save(OUT / "tar_spout.png")
    rows = ["".join("0" if (x, y) in c.FLOOR else "X" for x in range(c.W)) for y in range(c.H)]
    (ROOT / "data/world/living_drain.json").write_text(json.dumps({"w": c.W, "h": c.H, "offset": 42, "cells": rows, "source": SOURCE,
        "litter": list(dict.fromkeys(top + mid + low + link)), "goals": GOALS}), encoding="utf8")


if __name__ == "__main__":
    main()
