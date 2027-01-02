"""La Sombra de la Avaricia: lo que quedó del Barón Cendral cuando se fue. Chistera, capa, bastón y nadie adentro.

Escribe assets/world/living/{shadow,five_roots}.png y data/world/living_shadow.json.
"""
import json
import math
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from gen_living_monster import LEAF, OUT, ROOT, Page, reach, wave
from gen_living_crypt import GOLD, ROOT_PAL, coin
from gen_living_peak import facet

INK = "#08060e"
CLOAK = ["#08060e", "#260f2c", "#421846", "#632a64", "#8a4688", "#b86eae"]
LINE = ["#1c0814", "#581832", "#8c2444", "#bc3c58", "#e4687a", "#ffa8a4"]
GLOVE = ["#0e0a18", "#8a82a8", "#aca4c4", "#ccc6de", "#e8e4f2", "#ffffff"]
HAT = ["#08060e", "#18122a", "#281e42", "#3c2e5c", "#54447a", "#74649c"]
W, H, FOOT = 260, 262, (130, 224)


def hand(p, x, y, ang, grab, s):
    """Guante largo. Los dedos se abren para pedir y se cierran para quedarse con algo."""
    for i in range(4):
        a = ang + (i - 1.5) * (22 - grab * 12)
        k = reach(x, y, a, 9)
        p.limb([(x, y), k, reach(*k, a + s * grab * 70, 8)], [2.8, 2.3, 1.1], GLOVE, 0, False)
    a = reach(x, y, ang - s * 78, 8)
    p.limb([(x, y), a, reach(*a, ang - s * 30, 5)], [2.6, 2, 1], GLOVE, 0, False)
    p.limb([(x, y), (x + .1, y)], [4.6, 4.6], GLOVE, 0, False)


def cape(p, cx, lean, tick, open_, wrap, crouch):
    """Tela con pliegues que caen desde los hombros. Abierta no muestra cuerpo: adentro no hay nada."""
    top, hem = -126 + crouch, -2
    v = np.clip((p.y - top) / (hem - top), 0, 1)
    mid = cx + lean * (1 - v) + 3.5 * np.sin(v * 4 - tick * math.tau) * v
    half = 25 + 40 * v ** 1.15 * (1 - .28 * wrap) + 9 * np.sin(np.clip(v * 2.2, 0, 1) * math.pi) * (1 - v)
    u = (p.x - mid) / half
    tail = 5 * np.sin(u * 15 + tick * math.tau) + 4 * np.sin(u * 7 - tick * math.tau + 1)
    m = (np.abs(u) <= 1) & (p.y >= top + 9 * np.abs(u) ** 2) & (p.y <= hem + tail - 5 * np.abs(u))
    p.edge(m, CLOAK[0])
    fold = np.sin(u * 13 + np.sin(v * 3 + tick * math.tau) * .7) * (.35 + v * .9)
    tone = 2.35 + fold * 1.25 - u * .75 - np.abs(u) ** 3 * .8 - (v > .9) * .5
    p.px[m] = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] + [255] for c in CLOAK], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]
    trim = m & (p.y > hem + tail - 5 * np.abs(u) - 5)
    p.ink(trim, GOLD[2]); p.ink(trim & (p.y > hem + tail - 5 * np.abs(u) - 2), GOLD[1]); p.ink(trim & (np.sin(u * 40) > .5), GOLD[4])
    # Abertura del centro.
    gap = open_ * 26 * np.sin(np.clip((v - .1) / .86, 0, 1) * math.pi) ** .6 + 1.2
    d = np.abs(p.x - mid)
    seam = m & (v > .08)
    p.ink(seam & (d < gap + 4), LINE[2]); p.ink(seam & (d < gap + 4) & (p.x < mid), LINE[3]); p.ink(seam & (d < gap + 1.4), GOLD[3])
    if open_ > .05:
        p.ink(seam & (d < gap), INK)
        rnd = np.random.default_rng(3)
        for i in range(46):  # Un vacío con motas de luz lejanas.
            a, b = rnd.uniform(-1, 1), rnd.uniform(.16, .9)
            y = top + b * (hem - top) + 2 * wave(tick, i * .17)
            g = open_ * 26 * math.sin(max(0, min(1, (b - .1) / .86)) * math.pi) ** .6
            if abs(a) * g < g - 2:
                p.dots([(cx + lean * (1 - b) + a * g, y)], ("#5a4a8a", "#8c7cc0", "#ffe588")[i % 3])
    return top


def shadow(la=(70, 84), ra=(70, 60), lean=0.0, crouch=0.0, open_=0.0, wrap=0.0, tick=0.0, nod=0.0, hurt=False, cane=None, grab=(.3, .8), front=False):
    p = Page(W, H, FOOT)
    r = np.hypot(p.x / 58, (p.y - 1) / 11)
    p.ink(r <= 1, "#0a0714")
    for i in range(9):  # Monedas que lo siguen por el piso.
        a = i / 9 * math.tau + tick * math.tau / 9
        coin(p, 60 * math.cos(a), 3 + 9 * math.sin(a))
    cx = lean * .4
    hy = -126 + crouch

    def arms():
        for s, (a, b), g in ((-1, la, grab[0]), (1, ra, grab[1])):
            sx, sy = cx + lean + s * 25, hy + 14
            up = a if s > 0 else 180 - a
            dn = b if s > 0 else 180 - b
            e = reach(sx, sy, up, 32)
            w = reach(*e, dn, 30)
            p.limb([(sx, sy), e, w], [10, 9, 11], CLOAK, s, False)
            c = reach(*w, dn, 2)
            p.limb([w, c], [9, 9], GOLD, 0, False)
            q = reach(*w, dn, 10)
            if s > 0 and cane is not None:
                tip, knob = reach(*q, cane, 62), reach(*q, cane + 180, 14)
                p.limb([knob, tip], [2.4, 1.8], HAT, 0, False)
                p.limb([reach(*q, cane, 56), tip], [2.4, 2], GOLD, 0, False)
                p.disc(*knob, 6, 6, [GOLD[0], GOLD[3], GOLD[4], GOLD[5]], False)
            hand(p, *q, dn, g, -s)
    if not front:
        arms()
    cape(p, cx, lean, tick, open_, wrap, crouch)
    if front:
        arms()
    # Cuello alto y esclavina.
    x = cx + lean
    for s in (-1, 1):
        facet(p, [(x + s * 4, hy + 20), (x + s * 30, hy + 12), (x + s * 27, hy - 4), (x + s * 21, hy - 25), (x + s * 9, hy - 2)], CLOAK, 3.0 - s * .5, (x + s * 17, hy + 2))
        p.limb([(x + s * 21, hy - 25), (x + s * 27, hy - 4), (x + s * 30, hy + 12)], [1.3, 1.3, 1.3], GOLD, 0, False)
    # Cabeza: solo sombra y dos monedas donde irían los ojos.
    hx, ky = x + nod * .35 + (3 if hurt else 0), hy - 13 + nod * .55
    p.ink(np.hypot((p.x - hx) / 13, (p.y - ky) / 15) <= 1, INK)
    p.ink((np.hypot((p.x - hx) / 13, (p.y - ky) / 15) <= 1) & (np.hypot((p.x - hx - 2) / 13, (p.y - ky - 2) / 15) > 1), CLOAK[3])
    for s in (-1, 1):
        ex, ey = hx + s * 5.4, ky - 1
        if hurt or nod > 9:
            p.dots([(ex + i, ey + (i * s) // 2) for i in range(-3, 4)], GOLD[4])
        else:
            p.disc(ex, ey, 3.6, 3.6, [GOLD[1], GOLD[4], GOLD[5], GOLD[4]], False)
            p.dots([(ex, ey - 1), (ex, ey), (ex, ey + 1)], GOLD[1])
    p.dots([(hx + 9 + i * .5, ky + 3 + i) for i in range(16)], GOLD[3])
    t = lambda a, b: (hx + a - b * nod * .012, ky + b + abs(a) * nod * .01)
    facet(p, [t(-15, -12), t(-17, -44), t(17, -44), t(15, -12)], HAT, 2.7, t(-4, -30))
    facet(p, [t(-26, -9), t(-21, -14), t(21, -14), t(26, -9), t(0, -5)], HAT, 3.4, t(0, -11))
    p.limb([t(-14, -18), t(14, -18)], [2.7, 2.7], GOLD, 0, False)
    p.disc(*t(0, -18), 4, 4, LINE[:1] + LINE[2:5], False)
    return p.image()


def baton():
    p = Page(44, 14, (0, 0))
    p.limb([(4, 7), (14, 7)], [2.4, 2.4], LINE, 0, False)
    p.limb([(15, 7), (38, 7)], [2.2, 1.8], HAT, 0, False)
    p.limb([(37, 7), (40, 7)], [2.6, 2.6], GOLD, 0, False)
    return p.image()


def tree(k):
    """El Árbol de las Cinco Raíces: nace donde estaba el vacío. Cinco raíces, cinco tonos de copa."""
    p = Page(W, H, FOOT)
    t = k / 8
    p.ink(np.hypot(p.x / 62, (p.y - 1) / 12) <= 1, "#3a3424")
    for i, a in enumerate((168, 128, 90, 52, 12)):
        q = reach(0, -10, a, 34)
        p.limb([(0, -16), q, (q[0] + (q[0] > 0) * 20 - (q[0] < 0) * 20, min(8, q[1] + 6))], [9, 6, 2], ROOT_PAL, i)
    p.limb([(0, -4), (3, -34), (-3, -66), (1, -94)], [14, 11, 9, 6], ROOT_PAL, 1)
    p.limb([(-1, -58), (-26, -84), (-42, -92)], [6, 4, 2], ROOT_PAL, 3)
    p.limb([(0, -64), (26, -88), (42, -98)], [6, 4, 2], ROOT_PAL, 5)
    tones = {"wood": LEAF, "oil": ["#123038", "#1c5a60", "#2a8480", "#48ac9c", "#84d4b8", "#d0f8e0"], "sea": ["#4a2418", "#8c4a28", "#c07834", "#e4a448", "#f8d078", "#fff4c0"],
             "seed": ["#30401c", "#58782a", "#84a436", "#b0c84c", "#d8e47c", "#f8fac8"], "ice": ["#345070", "#6a94b4", "#94bcd0", "#bcdce6", "#e0f4f6", "#ffffff"]}
    for (x, y, r), n in zip(((-46, -96, 27), (47, -102, 26), (-24, -128, 28), (26, -132, 27), (0, -108, 30)), ("wood", "seed", "ice", "sea", "oil")):
        pal = tones[n]
        cx, cy = x + 1.8 * wave(t, x * .01), y + 1.2 * wave(t, .3 + x * .01)
        ox, oy = p.x - cx, p.y - cy
        m, tone = np.zeros(ox.shape, bool), np.zeros(ox.shape)
        lobes = [(.72 * r * np.cos(a + x), .56 * r * np.sin(a + x), .46 * r) for a in np.arange(7) * 2 * np.pi / 7] + [(0, 0, .74 * r), (-.24 * r, -.34 * r, .42 * r)]
        for lx, ly, lr in sorted(lobes, key=lambda q: -q[1])[:2] + sorted(lobes, key=lambda q: -q[1])[2:]:
            qx, qy = ox - lx, oy - ly
            inside = np.hypot(qx, qy * 1.1) <= lr
            shade = 2.7 - (qx * .6 + qy * .9) / lr * 1.15 - (lx * .4 + ly * .7) / r * 1.3
            tone = np.where(inside, shade, tone)
            m |= inside
        tone = tone + ((np.round(ox + x) * 3 + np.round(oy) * 5) % 11 < 2) * .8
        p.edge(m, pal[0])
        p.px[m] = np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] + [255] for c in pal], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]
    for i in range(9):
        u = (t + i / 9) % 1
        x, y = -50 + i * 12.5 + 5 * wave(u), -70 + u * 60
        p.dots([(x + a, y + b) for a in (0, 1) for b in (0, 1)], ("#ffe588", "#ffffff", "#ffb8c8")[i % 3])
    return p.image()


def w(k, n=8, q=0.0):
    return wave(k / n, q)


CLIPS = {
    "idle": [dict(la=(46 + 4 * w(k), 84 + 5 * w(k, q=.1)), ra=(50 - 3 * w(k), 66), cane=92, tick=k / 8, nod=1.5 * w(k), crouch=1.2 * w(k)) for k in range(8)],
    "walk": [dict(la=(44 + 9 * w(k), 72 + 9 * w(k, q=.15)), ra=(48 - 6 * w(k), 60), cane=92 + 7 * w(k), tick=k / 8, lean=4 * w(k), crouch=2 * abs(w(k))) for k in range(8)],
    "raise": [dict(la=(48, 74), ra=(34 - k * 17, 20 - k * 19), cane=74 - k * 36, tick=k / 6, lean=-k * 1.3, crouch=-k * .6) for k in range(6)],
    "slam": [dict(la=(80, 100), ra=((10, 62, 74, 72, 66)[k], (20, 74, 82, 80, 74)[k]), cane=(20, 80, 96, 94, 92)[k], tick=k / 5, lean=(2, 9, 8, 6, 3)[k], crouch=(0, 9, 11, 8, 4)[k], nod=(0, 6, 6, 4, 2)[k]) for k in range(5)],
    "throw": [dict(la=((120, 150, 40, 14, 40)[k], (170, 200, 20, 2, 50)[k]), ra=(50, 66), cane=92, grab=((1, 1, .2, 0, .2)[k], .8), tick=k / 5, lean=(3, 5, -4, -7, -3)[k]) for k in range(5)],
    "shut": [dict(la=(70 + k * 6, 100 + k * 17), ra=(70 + k * 6, 100 + k * 17), wrap=min(1, k * .3), tick=k / 5, crouch=k * 2, nod=k * 1.4, front=k > 1, grab=(.6, .6)) for k in range(5)],
    "tired": [dict(la=(84 + 3 * w(k, 6), 96), ra=(84 - 3 * w(k, 6), 96), open_=.92 + .08 * w(k, 6), tick=k / 6, crouch=12 + 1.5 * w(k, 6), nod=11, grab=(0, 0)) for k in range(6)],
    "hurt": [dict(la=(24, 6), ra=(20, 0), open_=1.0, tick=.2, crouch=8, lean=-7, hurt=True, grab=(0, 0)), dict(la=(38, 20), ra=(34, 14), open_=1.0, tick=.6, crouch=10, lean=-4, hurt=True, grab=(0, 0))]}


def job(q):
    return tree(q) if isinstance(q, int) else shadow(**CLIPS[q[0]][q[1]])


def main():
    jobs = [(n, k) for n, c in CLIPS.items() for k in range(len(c))]
    with ProcessPoolExecutor(6) as pool:
        frames = list(pool.map(job, jobs + list(range(8)), chunksize=4))
    sheet, info = Image.new("RGBA", (W * 8, H * len(CLIPS))), {"w": W, "h": H}
    for (n, k), im in zip(jobs, frames):
        sheet.paste(im, (k * W, list(CLIPS).index(n) * H))
    for r, (n, c) in enumerate(CLIPS.items()):
        info[n] = [r, len(c)]
    sheet.save(OUT / "shadow.png")
    t = Image.new("RGBA", (W * 8, H))
    for k, im in enumerate(frames[len(jobs):]):
        t.paste(im, (k * W, 0))
    t.save(OUT / "five_roots.png")
    baton().save(OUT / "baton.png")
    (ROOT / "data/world/living_shadow.json").write_text(json.dumps({"shadow": info}), encoding="utf8")


if __name__ == "__main__":
    main()
