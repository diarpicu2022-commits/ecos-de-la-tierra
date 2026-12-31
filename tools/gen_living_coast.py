"""La Costa Quebrada: acantilado en diagonal, playa larga y mar abierto, con la planta de plásticos arriba.

Reutiliza el terreno por alturas del Bosque. La arena y el mar se dibujan aquí para que la orilla sea curva.
El río llega limpio de la Cuenca y se ensucia al tocar la playa.
Escribe assets/world/living/{coast_*,...}.png y data/world/living_coast.json.
"""
import json
import math
import random
import numpy as np
from PIL import Image, ImageFilter
import gen_living_basin as b
import gen_living_forest as g
from gen_living_basin import STEEL, box, tank, vines
from gen_living_coast_monster import BLACK, BLUE, CORAL, INK, PINK, RED, VIOLET, WHITE, YELLOW, bale, bottle
from gen_living_monster import BARK, CHAR, FIRE, IRON, LEAF, Page, reach, rgb, wave

W, H, T = 46, 38, 32
TEAL = ["#143038", "#1f5a64", "#2f8890", "#48b0b0", "#80d4c8", "#c8f4e4"]
WOOD = ["#2c1c1e", "#5a4038", "#80604e", "#a48468", "#c8a888", "#e8d0b0"]
FROND = ["#123428", "#1c5c38", "#2c843c", "#50ac44", "#90cc54", "#d0ec84"]
DRY = ["#2a1c1e", "#54392e", "#7c5a3c", "#a07c4c", "#c0a068", "#dcc48c"]
STEPS = ((3, 10), (7, 12), (12, 14), (17, 16), (27, 18), (36, 20), (99, 21))
SHORE = [(0, 19), (4, 21.6), (9, 25.4), (14, 28), (19, 30), (26, 30.6), (31, 31.6), (37, 30.4), (42, 31.2), (46, 29.4)]


def edge2(x):
    return 3 if x < 14 else 4 if x < 28 else 5


def edge1(x):
    return next(y for a, y in STEPS if x < a)


g.W, g.H, g.edge2, g.edge1 = W, H, edge2, edge1
g.M2 = {(x, y) for x in range(W) for y in range(H) if y <= edge2(x)}
g.M1 = {(x, y) for x in range(W) for y in range(H) if y <= edge1(x)}
g.LADDERS = box(39, 6, 40, 8) | box(33, 21, 34, 22) | box(13, 17, 14, 18)
g.FALL_CELLS = {(x, y) for x in range(22, 25) for y in (5, 6, 7, 19, 20)}
g.BRIDGE = (21, 12)
g.CAVE = g.HOLLOW = (30, 6)
river = box(22, 0, 24, 4) | box(22, 8, 24, 18)
xs, ys = zip(*SHORE)
sea = {(x, y) for x in range(W) for y in range(H) if y > edge1(x) + 2 and y + .5 > np.interp(x + .5, xs, ys)}
mouth = box(22, 21, 24, 31)
g.WATER = river | sea | mouth
low = {(x, y) for x in range(W) for y in range(H) if y > edge1(x) + 2}
path = box(39, 0, 40, 5) | box(39, 9, 40, 12) | box(33, 11, 42, 15) | box(33, 15, 34, 20) | box(31, 9, 32, 13) | box(11, 12, 33, 13)
path |= box(7, 10, 14, 13) | box(6, 10, 6, 12) | box(13, 12, 14, 16) | box(26, 14, 28, 14) | box(35, 16, 40, 16)
path -= {(6, 10), (7, 13), (42, 11), (42, 15), (33, 11)}
g.DIRT = (path | low) - g.WATER
g.FACES = g.faces()
g.CLEAR = [(38, 13, 5.2), (31.5, 10.6, 3), (40, 3, 2.6), (9, 11, 4.6), (12, 12.5, 2.8), (18, 13, 2), (28, 13, 2.6), (13.8, 15, 2)]
PIER = (37, 29, 2, 7)


def noise(shape, step, seed):
    """Ruido suave: rejilla chica ampliada."""
    r = np.random.default_rng(seed).random((shape[0] // step + 3, shape[1] // step + 3))
    im = Image.fromarray((r * 255).astype(np.uint8)).resize(((shape[1] // step + 3) * step, (shape[0] // step + 3) * step), Image.BICUBIC)
    return np.asarray(im)[:shape[0], :shape[1]] / 255.0


def soft(mask, r):
    pad = Image.fromarray(np.pad(mask, 90, mode="edge").astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(pad)[90:-90, 90:-90] / 255.0


def paint(m, out, tone, ramp):
    pal = np.array([rgb(c) for c in ramp], float)
    out[m] = pal[np.clip(np.rint(tone), 0, len(ramp) - 1).astype(int)[m]]


def shore(frame, well):
    season = "Summer" if well else "Autumn"
    im = g.floor(season, frame).convert("RGB")
    over, rock, foot = g.cliffs(season, (True, False))
    a = np.asarray(im).astype(float)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    lum = a @ np.array([.3, .59, .11])
    is_low = np.zeros((h, w), bool)
    # La playa sigue por debajo del peñasco: la roca se pinta encima, con su propia curva.
    is_low = yy >= g.curve(edge1)[None, :] + 8
    out = a.copy()
    blue = (a[..., 2] > a[..., 0] + 14) & (a[..., 2] > 70)
    keep = blue & ~is_low
    if not well:
        dry = (a * .62 + lum[..., None] * .38) * np.array([.80, .77, .84])
        out = np.where(keep[..., None], a * np.array([.8, .86, .92]), dry)
    # Senderos de arriba: arena mezclada.
    brown = ~is_low & ~keep & (a[..., 0] > a[..., 1] + 8)
    sand = ["#7c5a44", "#b08660", "#d0a874", "#e4c48c", "#f2dca8", "#fcf0cc"] if well else ["#46393e", "#665559", "#7e6b69", "#93807a", "#a8958a", "#c0b0a0"]
    paint(brown, out, (lum - 70) / 26 + 1 if well else (lum - 62) / 30 + .6, sand)
    # Playa: tonos por ruido, rizos del viento y granos sueltos.
    n = noise((h, w), 48, 3) * .6 + noise((h, w), 16, 4) * .4
    tone = 2.5 + (n - .5) * 3.2
    ripple = np.sin(yy * .42 + np.sin(xx * .045 + n * 5) * 2.4 + n * 9)
    tone += np.where((ripple > .93) & (n > .46), .9, 0) - np.where((ripple < -.95) & (n > .46), .8, 0)
    grain = np.random.default_rng(8).random((h, w))
    tone += (grain > .985) * 1.2 - (grain < .012) * 1.3
    paint(is_low, out, np.clip(tone, 1, 5), sand)
    # Mar: la orilla sale de suavizar las celdas, así queda curva.
    cells = np.zeros((h, w), bool)
    for x, y in g.WATER:
        cells[y * T:y * T + T, x * T:x * T + T] = (x, y) in sea or (x, y) in mouth
    wob = (noise((h, w), 24, 6) - .5) * .16 + .035 * np.sin(xx * .05 + yy * .03)
    k = soft(cells, 11) + wob
    # La boca del río serpentea un poco y se abre al llegar al mar.
    mid = 23.5 * T
    fade = np.exp(-((xx - mid) / 120) ** 4) * np.clip((yy - 21.4 * T) / 40, 0, 1)
    wide = 1 + .42 * np.clip((yy - 23.5 * T) / (6.5 * T), 0, 1) ** 1.6 + .07 * np.sin(yy * .055)
    sway = 6 * np.sin(yy * .037) + 2.5 * np.sin(yy * .09 + 1)
    src = xx + fade * ((mid + (xx - mid + sway) / wide) - xx)
    k = k[yy, np.clip(np.rint(src), 0, w - 1).astype(int)]
    wet = is_low & (k > .30)
    paint(wet & (k <= .5), out, np.clip(tone, 1, 5) - 1.4, sand)
    water = is_low & (k > .5)
    deep = soft(cells, 54) + (n - .5) * .16
    ramp = ["#145080", "#1a6c9c", "#2490b4", "#38b4c4", "#68d4cc", "#a4ecd8"] if well else ["#2a2c42", "#363a52", "#454a62", "#575c70", "#6c7080", "#868892"]
    paint(water, out, 5.3 - np.clip((deep - .5) / .48, 0, 1) * 5.0, ramp)
    drift = frame * math.pi * .5
    crest = np.sin(yy * .20 + np.sin(xx * .032 + drift) * 1.7 + np.sin(xx * .011 + yy * .01) * 3 - drift)
    dash = np.sin(xx * .09 + yy * .31 + drift) > .1
    top = water & (k > .74) & (crest > .965) & dash
    out[top] = out[top] * .45 + np.array(rgb("#e8fff8" if well else "#a8aab4")) * .55
    # Espuma de la orilla, en dos líneas que van y vienen.
    push = .012 * np.sin(xx * .07 + drift * 2)
    line = water & (np.abs(k - .525 - push) < .022)
    out[line] = rgb("#f4fff8" if well else "#b4b0b0")
    faint = water & (np.abs(k - .64 - push * 2) < .012) & (np.sin(xx * .13 + yy * .1) > -.3)
    out[faint] = rgb("#c4f4e8" if well else "#8c8c98")
    # Sombra del acantilado sobre la playa.
    out *= (1 - foot[..., None] * np.array([1, .95, .7]))
    # Roca más clara y rosada que la del Bosque, igual en el borde y en la pared.
    c = np.asarray(over).astype(float)
    solid = c[..., 3] > 0
    cl = c[..., :3] @ np.array([.3, .59, .11])
    if not well:
        c[..., :3] = (c[..., :3] * .62 + cl[..., None] * .38) * np.array([.80, .77, .84])
        cl = c[..., :3] @ np.array([.3, .59, .11])
    else_ = solid & ~rock & (c[..., 0] > c[..., 1] + 4)
    if not well:  # Las matas secas del borde toman los tonos de la arena de arriba.
        paint(else_, c[..., :3], (cl - 40) / 26, sand)
    c[rock, :3] = (c[..., :3] * .72 + cl[..., None] * .28)[rock] * np.array([1.18, 1.10, 1.08])
    out[solid] = c[solid][:, :3]
    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")
    pier(im, well)
    if not well:
        scum(im, water & (k > .54), k, frame)
    return im.convert("RGB")


def scum(im, water, k, frame):
    """Basura que flota: más cerca de la orilla y de la boca del río."""
    rnd = random.Random(5)
    h, w = water.shape
    px = im.load()
    for _ in range(9000):
        x, y = rnd.randrange(6, w - 6), rnd.randrange(560, h - 6)
        clump = math.sin(x * .021 + y * .013) + math.sin(y * .05 - x * .009)
        if not water[y, x] or rnd.random() > .52 - (k[y, x] - .5) * .95 + clump * .16:
            continue
        pal = rnd.choice([RED, BLUE, WHITE, WHITE, YELLOW, PINK, BLACK])
        a, b_ = rnd.randint(2, 5), rnd.randint(1, 3)
        y += (frame + _) % 2
        for i in range(a):
            for j in range(b_):
                if x + i < w and y + j < h and water[min(h - 1, y + j), min(w - 1, x + i)]:
                    px[x + i, y + j] = (*rgb(pal[4 if j == 0 else 2]), 255)
        if y + b_ < h:
            for i in range(a):
                px[min(w - 1, x + i), y + b_] = (*rgb(ramp_dark(px[min(w - 1, x + i), y + b_])), 255)


def ramp_dark(c):
    return "#%02x%02x%02x" % tuple(int(v * .6) for v in c[:3])


def pier(im, well):
    x, y, a, n = PIER
    p = Page(a * T + 16, n * T + 20, (8, 6))
    wood = WOOD if well else ["#1e1a22", "#443a40", "#5c5054", "#74686a", "#8e8280", "#b0a49c"]
    for i in range(0, n * T, 9):
        off = (i * 7) % 5 - 2
        if not well and i in (81, 144):
            continue
        p.limb([(2 + off * .4, i + 4), (a * T - 3 + off * .5, i + 4)], [3.4, 3.4], wood, i)
    for i in range(0, n + 1, 2):
        for s in (0, a * T):
            p.limb([(s, i * T + 12), (s, i * T - 1)], [3, 3], wood, i, False)
            p.disc(s, i * T - 2, 3, 2, [wood[0], wood[4], wood[4], wood[5], wood[5]], False)
    im.alpha_composite(p.image(), (x * T - 8, y * T - 6))


def frond(p, x, y, ang, n, pal, droop, seed):
    """Hoja de palma: nervio que cae por su peso y foliolos a los dos lados."""
    pts, a = [(x, y)], ang
    for i in range(7):
        pts.append(reach(*pts[-1], a, n / 7))
        a += droop * (1 if math.cos(math.radians(ang)) >= 0 else -1) * (.6 + i * .22)
    for i, (q, z) in enumerate(zip(pts, pts[1:])):
        t = (i + .5) / 7
        size = 13 * math.sin(math.pi * min(1, t * .8 + .18)) + 2
        for f in (.0, .5):
            cx, cy = q[0] + (z[0] - q[0]) * f, q[1] + (z[1] - q[1]) * f
            along = math.degrees(math.atan2(z[1] - q[1], z[0] - q[0]))
            for s in (-1, 1):
                p.limb([(cx, cy), reach(cx, cy, along + s * 48, size)], [1.9, .5], pal if s < 0 else pal[:1] + pal[:5], seed + i, False)
    p.limb(pts, [1.6] * 7 + [.5], [pal[0], pal[2], pal[3], pal[4], pal[5], pal[5]], seed, False)


def make(kind, well):
    if kind == "palm":
        p = Page(136, 148, (60, 138))
        trunk = WOOD if well else ["#1e161c", "#40322f", "#5c4a42", "#786456", "#94806c", "#b4a48c"]
        pts = [(0, 0), (3, -28), (9, -56), (18, -82)]
        p.limb(pts, [7, 5.2, 4.4, 4], trunk, 1, False)
        for i in range(1, 15):
            t = i / 15 * 3
            j = min(2, int(t))
            x = pts[j][0] + (pts[j + 1][0] - pts[j][0]) * (t - j)
            y = pts[j][1] + (pts[j + 1][1] - pts[j][1]) * (t - j)
            p.dots([(x + d, y + 1 - abs(d) * .2) for d in range(-4, 5) if p.px[int(round(y)) + 138, int(round(x + d)) + 60, 3]], trunk[1])
        pal = FROND if well else DRY
        order = ((-172, 9), (-8, 9), (-150, 8), (-30, 8), (-122, 7), (-58, 7), (-92, 9)) if well else ((168, 6), (12, 6), (-168, 12), (-14, 12), (-140, 14))
        for i, (a, d) in enumerate(order):
            frond(p, 18, -84, a, 50 if well else 42, pal, d, i)
        if well:
            for x, y in ((13, -78), (22, -77), (18, -73)):
                p.disc(x, y, 4, 4, ["#2a1810", "#6a4424", "#6a4424", "#94643a", "#c08c54"], False)
        else:  # Una bolsa enredada en las hojas.
            p.limb([(34, -74), (38, -62), (36, -54)], [2, 5, 3], WHITE, 0, False)
    elif kind == "almond":
        p = Page(128, 128, (64, 118))
        bark = BARK if well else CHAR
        p.limb([(-10, 3), (0, -6), (11, 3)], [3, 5, 3], bark, 0)
        p.limb([(0, 0), (-3, -34), (2, -74)], [7.5, 6, 3], bark, 1)
        tiers = ((-34, 46), (-58, 36), (-80, 23))
        for i, (y, r) in enumerate(tiers):
            for s in (-1, 1):
                p.limb([(0, y + 8), (s * r * .5, y + 1), (s * r * .95, y - 2)], [3.4, 2.2, .9], bark, i + s)
            if well:
                for q in range(-3, 4):
                    p.limb([(q * r / 3.4, y - 3 - (3 - abs(q)) * 1.6), (q * r / 3.4 + 2, y - 5 - (3 - abs(q)) * 1.6)], [r * .27, r * .23], FROND, q + i, False)
                for q in range(-2, 3):
                    p.dots([(q * r / 3 + 3 + e, y - 2 + abs(q)) for e in (0, 1)], "#e8683c")
            else:
                for q in (-1, 0, 1):
                    p.limb([(q * r * .6, y), reach(q * r * .6, y, -90 + q * 35, 13)], [1.4, .5], bark, q, False)
        if not well:
            p.limb([(-30, -40), (-32, -30), (-30, -22)], [1.6, 4.4, 2], BLUE, 0, False)
    elif kind == "heap":
        p = Page(116, 84, (58, 72))
        if well:  # Se clasificó y quedó en jardín: guacales con icaco y uvas de playa.
            for x, y in ((-26, -4), (24, -2), (-2, 6)):
                crate(p, x, y, 38, 20)
                for i in range(6):
                    a, c = x - 14 + i * 5.6, y - 22 - (i * 5 % 7)
                    p.limb([(a, c), (a + 2, c - 3)], [7, 6], FROND, i, False)
                for i in range(4):
                    p.disc(x - 10 + i * 7, y - 22 - (i * 7 % 9), 2.4, 2.4, [INK, PINK[3], PINK[3], PINK[4], PINK[5]], False)
        else:
            for i, (x, y, w, h, t) in enumerate(((-28, -12, 40, 27, -6), (26, -12, 42, 26, 5), (-1, -34, 38, 26, 9))):
                bale(p, x, y, w, h, t, 71 + i)
            for i, (x, y, a, q) in enumerate(((-48, 3, -20, BLUE), (-10, 4, 190, WHITE), (14, 5, 10, YELLOW), (44, 4, 200, RED), (-20, -32, -120, WHITE), (22, -46, -40, BLUE))):
                bottle(p, x, y, a, 17, q, 4)
    elif kind == "bale":
        p = Page(60, 60, (30, 50))
        if well:
            crate(p, 0, 0, 40, 26)
            for i, a in enumerate((-160, -135, -110, -90, -70, -45, -20)):
                p.limb([(0, -24), reach(0, -24, a, 17)], [3, .7], TEAL, i, False)
        else:
            bale(p, 0, -15, 42, 30, 0, 90)
            bottle(p, -22, 2, -15, 15, YELLOW, 3.6)
    elif kind == "press":
        press(p := Page(196, 176, (98, 162)), well)
    elif kind == "hut":
        p = Page(140, 132, (70, 120))
        hut(p, well)
    elif kind == "boat":
        p = Page(120, 64, (60, 50))
        hull = [INK, "#1f5a64", "#2f8890", "#48b0b0", "#80d4c8", "#c8f4e4"] if well else ["#1e1a22", "#443a40", "#5c5054", "#74686a", "#8e8280", "#b0a49c"]
        u = p.x / 54
        top = -22 + 11 * (1 - u ** 2) - 7 * np.abs(u) ** 3
        bot = 3 - 16 * np.abs(u) ** 2.6
        inner = (np.abs(u) < .94) & (np.abs(p.y - top) < 6 * np.sqrt(np.clip(1 - u ** 2, 0, 1)))
        side = (np.abs(u) < 1) & (p.y >= top) & (p.y <= bot)
        p.edge(side | inner, hull[0]); p.ink(inner, WOOD[1])
        for i in (-26, 0, 26):
            p.limb([(i - 4, -15), (i + 4, -8)], [2, 2], WOOD, i, False)
        t = (p.y - top) / np.maximum(1, bot - top)
        tone = np.clip(np.rint(4.4 - t * 2.8 - u * .6), 1, 5).astype(int)
        p.px[side] = np.array([(*rgb(c), 255) for c in hull], np.uint8)[tone[side]]
        for q in (.36, .68):
            p.ink(side & (np.abs(t - q) < .045), hull[1])
        p.ink(side & (t < .16), WOOD[4] if well else hull[5])
        if well:
            p.ink(side & (np.abs(t - .27) < .07), "#f0b830")
            for x in (-20, -14, -8):
                p.dots([(x + i, -4 + j) for i in (0, 1, 2) for j in (0, 1)], "#fff4dc")
        else:
            hole = np.hypot((p.x - 16) / 9, (p.y + 6) / 5) < 1 + .2 * np.sin(np.arctan2(p.y + 6, p.x - 16) * 5)
            p.ink(hole & side, INK)
            for x, a, q in ((-30, -70, RED), (-16, -110, WHITE), (4, -60, BLUE), (30, -120, YELLOW)):
                bottle(p, x, -12, a, 15, q, 3.6)
    elif kind == "nets":
        p = Page(112, 84, (56, 74))
        for x in (-44, 0, 44):
            p.limb([(x, 0), (x + 1, -58)], [2.4, 2], WOOD, x, False)
        p.limb([(-48, -54), (0, -50), (48, -54)], [1.6, 1.6, 1.6], WOOD, 0, False)
        sag = -52 + 4 * (1 - (p.x / 46) ** 2)
        zone = (np.abs(p.x) < 44) & (p.y > sag) & (p.y < -14 + 5 * np.sin(p.x * .16))
        p.ink(zone & (((p.x + p.y) % 6 == 0) | ((p.x - p.y) % 6 == 0)), "#e8dcc0" if well else "#4c5c68")
        if well:
            for i, x in enumerate(range(-38, 40, 13)):
                p.disc(x, -13 + 5 * math.sin(x * .16), 3, 3, [INK, "#d8562c", "#d8562c", "#ff9450", "#ffc49c"], False)
        else:
            for i, (x, y, q) in enumerate(((-34, -30, WHITE), (-20, -20, BLUE), (-8, -34, WHITE), (12, -22, RED), (26, -34, WHITE), (34, -18, YELLOW))):
                p.limb([(x, y), (x + 3, y + 5), (x + 1, y + 11)], [2, 5, 3], q, i, False) if i % 2 == 0 else bottle(p, x, y, 70, 15, q, 3.6)
    else:  # Lo menudo de la playa: envases que se cambian por conchas.
        p = Page(28, 22, (14, 17))
        i = int(kind[-1])
        if well:
            if i == 0:
                p.limb([(-3, -3), (3, -7), (8, -9)], [5, 3, .8], ["#5a3428", "#b07858", "#dca880", "#f4d0a8", "#ffe8cc", "#ffffff"], 0, False)
            elif i == 1:
                for a in range(5):
                    p.limb([(0, -5), reach(0, -5, a * 72 - 90, 8)], [2.6, 1.2], CORAL, a, False)
            elif i == 2:
                for a in range(5):
                    p.limb([(0, 0), reach(0, 0, -150 + a * 30, 9)], [2, 2.2], ["#6a3a4c", "#c07c8c", "#e8a8ac", "#f8ccc8", "#ffe8e0", "#ffffff"], a, False)
            else:
                p.limb([(-6, -1), (-2, -9)], [1.4, .8], FROND, 0, False); p.limb([(0, 0), (2, -11)], [1.6, .8], FROND, 1, False); p.limb([(6, -1), (8, -8)], [1.4, .8], FROND, 2, False)
                p.dots([(2, -13), (3, -13), (2, -12), (3, -12)], VIOLET[4])
        else:
            bottle(p, -7, -3, (-12, 24, -30, 8)[i], 16, (BLUE, WHITE, YELLOW, RED)[i], 4)
            if i % 2:
                p.disc(8, -1, 3, 2, [INK, RED[3], RED[3], RED[4], RED[4]], False)
    return p.image()


def crate(p, x, y, w, h):
    m = (np.abs(p.x - x) <= w / 2) & (p.y <= y) & (p.y >= y - h)
    p.edge(m, WOOD[0]); p.ink(m, WOOD[1])
    for i in range(3):
        q = m & (np.abs(p.y - (y - h * (.17 + i * .33))) < h * .13)
        p.ink(q, WOOD[3]); p.ink(q & (np.abs(p.y - (y - h * (.24 + i * .33))) < 1), WOOD[5])
    for s in (-1, 1):
        q = m & (np.abs(p.x - x - s * (w / 2 - 3)) < 2.4)
        p.ink(q, WOOD[2]); p.ink(q & (p.x < x + s * (w / 2 - 3) - 1), WOOD[4])


def wall(p, x0, x1, y0, y1, pal, plank=7):
    m = (p.x >= x0) & (p.x <= x1) & (p.y >= y0) & (p.y <= y1)
    p.edge(m, pal[0])
    t = (p.x - x0) / (x1 - x0)
    p.px[m] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[np.clip(np.rint(3.8 - t * 1.8), 1, 5).astype(int)[m]]
    p.ink(m & ((p.y - y0) % plank < 1), pal[1])
    p.ink(m & ((p.y - y0) % plank == 1), pal[5])
    return m


def hut(p, well):
    """Casa de pescadores sobre pilotes, con techo de palma."""
    post = WOOD if well else ["#1e1a22", "#443a40", "#5c5054", "#74686a", "#8e8280", "#b0a49c"]
    p.ink((np.abs(p.x) < 50) & (p.y > -16) & (p.y < 0), "#1e1420")
    for x in (-46, -16, 16, 46):
        p.limb([(x, 1), (x, -22)], [3, 3], post, x, False)
    paint_ = [INK, "#1e6c94", "#2c94b8", "#48b4cc", "#84d4dc", "#c8f4ec"] if well else ["#1e1a22", "#4a4c5a", "#626472", "#7a7c88", "#94949c", "#b4b0b0"]
    wall(p, -48, 48, -62, -17, paint_)
    for i in range(3):
        p.limb([(-52, -18 + i * 0), (52, -18)], [3, 3], post, 0, False)
    p.ink((np.abs(p.x + 4) < 10) & (p.y > -50) & (p.y < -20), INK)
    p.ink((np.abs(p.x + 4) < 8) & (p.y > -48) & (p.y < -21), "#c85a34" if well else "#4c3c40")
    p.dots([(1, -34), (2, -34), (1, -33), (2, -33)], "#ffd860")
    for x in (-32, 30):
        p.ink((np.abs(p.x - x) < 9) & (np.abs(p.y + 42) < 8), INK)
        p.ink((np.abs(p.x - x) < 7) & (np.abs(p.y + 42) < 6), "#ffdc84" if well else "#2c2c3c")
        p.ink((np.abs(p.x - x) < 7) & (np.abs(p.y + 42) < 6) & ((np.abs(p.x - x) < 1) | (np.abs(p.y + 42) < 1)), INK)
        if well:
            for k in range(-3, 4):
                p.disc(x + k * 3, -31 - k % 2, 2, 2, [INK, PINK[3], PINK[3], PINK[4], PINK[5]], False)
    thatch = ["#4a2c18", "#8a5c2c", "#b8843c", "#dcac54", "#f4cc78", "#ffe8a8"] if well else ["#241c22", "#4c4044", "#645652", "#7c6c62", "#968676", "#b4a690"]
    u = np.abs(p.x) / 64
    for row in range(4):
        y0, y1 = -104 + row * 12, -88 + row * 12 + (row == 3) * 3
        half = 34 + row * 9
        jag = 3 * np.abs(np.sin(p.x * .45 + row))
        m = (np.abs(p.x) <= half + (p.y - y0) * .5) & (p.y >= y0) & (p.y <= y1 + jag)
        p.edge(m, thatch[0])
        tone = 3.6 - (p.x / 64) * 1.2 + np.sin(p.x * 1.7 + row * 2) * .8 - (p.y - y0) / 20
        p.px[m] = np.array([(*rgb(c), 255) for c in thatch], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]
    if not well:  # Lona y llantas para que no se vuele el techo.
        p.limb([(-30, -92), (-4, -84)], [8, 9], BLUE, 0, False)
        p.disc(28, -80, 9, 5, BLACK[:5], True)


def press(p, well):
    """La prensa de la Compañía: tolva, émbolo y banda. Reconvertida, el taller de Nix."""
    iron = STEEL if not well else ["#1c2a2c", "#2c6468", "#40888a", "#60aca4", "#94d0c0", "#d4f4e4"]
    wall(p, -72, 26, -92, 0, iron, 23)
    for x in (-66, -40, -14, 20):
        p.dots([(x + i, -88 + j * 23) for i in (0, 1) for j in range(4)], iron[5])
    tank(p, -56, -88, 30, 34, iron)
    p.limb([(-24, -90), (-24, -132)], [6, 5], iron, 0, False)
    if not well:
        for i in range(5):
            p.limb([(-24 + i * 4, -138 - i * 5), (-22 + i * 5, -140 - i * 5)], [5 + i * 1.3, 4 + i * 1.3], BLACK, i, False)
    # Tolva.
    for i in range(24):
        w = 26 - i * .55
        p.dots([(6 + d, -118 + i) for d in np.arange(-w, w + 1)], iron[0] if i == 0 else iron[4] if i < 3 else iron[3 if i % 6 else 1])
    p.dots([(6 + s * (26 - i * .55), -118 + i) for i in range(24) for s in (-1, 1)], iron[0])
    if not well:
        for i in range(7):
            bottle(p, -12 + i * 6, -118, -90 + (i * 37) % 60 - 30, 15, (RED, WHITE, BLUE, YELLOW)[i % 4], 3.8)
    # Boca con el émbolo.
    m = (np.abs(p.x + 22) < 29) & (p.y > -62) & (p.y < -10)
    p.edge(m, iron[0]); p.ink(m, "#120e18")
    p.limb([(-22, -60), (-22, -40)], [5, 5], IRON + [IRON[4]], 0, False)
    head = (np.abs(p.x + 22) < 25) & (p.y > -42) & (p.y < -32)
    p.edge(head, INK); p.ink(head, IRON[3]); p.ink(head & (p.y < -39), IRON[4])
    if well:
        crate(p, -22, -11, 40, 17)
    else:
        bale(p, -22, -20, 44, 20, 0, 95)
        for x in range(-50, 6):
            p.dots([(x, -65 + j) for j in range(3)], "#eab020" if (x // 5) % 2 else INK)
    # Luces y palanca.
    for i, c in enumerate(("#d84a40", "#eab020", "#3a3440") if not well else ("#3a3440", "#eab020", "#8cc653")):
        p.disc(14, -76 + i * 10, 3.6, 3.6, [INK, c, c, c, "#ffffff"], False)
    # Banda transportadora.
    p.limb([(30, -14), (84, -14)], [6, 6], BLACK, 0, False)
    for x in range(30, 86, 9):
        p.disc(x, -14, 3, 3, IRON, False)
    for x in (38, 78):
        p.limb([(x, 0), (x, -8)], [2.4, 2.4], iron, 0, False)
    if well:
        for i, x in enumerate((42, 62, 80)):  # Sale teja y juguete en vez de envase.
            p.limb([(x - 5, -24), (x + 5, -24)], [4, 4], (TEAL, CORAL, YELLOW)[i], 0, False)
        vines(p, [(-70, -6, 9), (-72, -30, 7), (-68, -52, 6), (24, -4, 8), (-56, -124, 8), (24, -92, 7), (-40, -92, 6)], 9)
    else:
        bale(p, 58, -30, 30, 20, 0, 97)
        for x, y, n in ((-60, -80, 30), (18, -40, 26), (-4, -88, 20)):
            p.ink((np.abs(p.x - x) < 1.5) & (p.y > y) & (p.y < y + n), "#8c3a28")


SOLID = {"heap": 34, "bale": 17, "press": 40, "boat": 26, "nets": 0}
YARD = [("press", 9.4, 10.1), ("heap", 36.4, 10.7), ("bale", 41.7, 11.4), ("bale", 35.6, 16.6), ("tank", 42.6, 4.6), ("pipe", 17.8, 4.0), ("heap", 28.2, 24.8),
        ("boat", 32.4, 29.6), ("nets", 39.0, 24.9), ("heap", 6.6, 17.4), ("bale", 19.4, 20.9), ("heap", 44.0, 30.2), ("bale", 26.6, 27.4), ("boat", 5.4, 20.9), ("tank", 3.4, 9.6), ("bale", 15.2, 11.6), ("heap", 25.8, 11.6)]
PALMS = [("palm", 26.4, 23.4), ("palm", 3.4, 16.4), ("palm", 11.2, 18.4), ("almond", 30.8, 24.4), ("palm", 20.4, 23.0), ("palm", 27.2, 29.6)]


def main():
    import gen_living_ways as ways
    for name in ("well", "sick"):
        for f in (0, 1):
            ways.paint("coast", shore(f, name == "well"), name == "well").save(g.OUT / f"coast_{name}_{f}.png")
    for kind in [*SOLID, "palm", "almond", "shell0", "shell1", "shell2", "shell3"]:
        for name in ("sick", "well"):
            make(kind, name == "well").save(g.OUT / f"{kind}_{name}.png")
    b.W, b.H = W, H
    b.SOLID.update(SOLID)
    b.YARD = YARD
    b.TALL = ("palm", "almond", "tank", "press", "hut", "hut2")
    rnd = random.Random(12)
    props = [p for p in b.place(rnd, ["palm", "almond", "palm"]) if p["k"] != "lily" and p["y"] < H * T - 8 and (p["x"] // T, p["y"] // T) not in g.WATER]
    props = ways.settle("coast", props)
    used = [(p["x"], p["y"], 40 if p["r"] < 40 else 70) for p in props]
    for k, x, y in PALMS:
        props.append({"k": k, "x": int(x * T), "y": int(y * T), "r": 9})
    for _ in range(900):  # Conchas y envases por toda la playa, más juntos cerca del agua.
        x, y = rnd.uniform(10, W * T - 10), rnd.uniform(400, H * T - 60)
        c = (int(x // T), int(y // T))
        if c not in low or c in g.WATER or (c[0], c[1] - 1) in g.FACES or (c[0], int((y + 14) // T)) in g.WATER:
            continue
        near = min(3, min((abs(c[1] - q) for q in range(H) if (c[0], q) in g.WATER), default=9))
        gap = 26 if near < 2 else 52
        if all((x - a) ** 2 + (y - q) ** 2 > max(gap, r) ** 2 for a, q, r in used):
            props.append({"k": f"shell{rnd.randrange(4)}", "x": int(x), "y": int(y), "r": 0})
            used.append((x, y, 20))
    solid = []
    for y in range(H):
        row = ""
        for x in range(W):
            c = (x, y)
            dock = PIER[0] <= x < PIER[0] + PIER[2] and PIER[1] <= y < PIER[1] + PIER[3]
            row += "L" if c in g.LADDERS else "B" if g.BRIDGE[0] <= x < g.BRIDGE[0] + 5 and y in (12, 13) else "F" if c in g.FACES else "0" if dock \
                else "W" if c in g.WATER else "2" if c in g.M2 else "1" if c in g.M1 else "0"
        solid.append(row)
    data = {"w": W, "h": H, "tile": T, "cells": solid, "falls": [[22, 4, 3], [22, 18, 2]], "bridge": g.BRIDGE, "cave": g.CAVE, "props": sorted(props, key=lambda p: p["y"])}
    data["canopy"] = b.canopies(data["props"])
    (g.ROOT / "data/world/living_coast.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(props), "adornos")


if __name__ == "__main__":
    main()
