"""La Llanura Marchita: un solo cultivo en filas exactas que, al sanar, se vuelve milpa de franjas distintas.

Reutiliza el terreno de gen_living_forest.py con otro trazado: una loma al noroeste, la llanura abierta y un bajo al sur.
Escribe assets/world/living/{plain_*,maize*,bed_*,...}.png y data/world/living_plain.json.
"""
import json
import math
import random
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image, ImageFilter
import gen_living_forest as g
import gen_living_basin as b
from gen_living_basin_monster import RUST, drum
from gen_living_coast import noise, wall
from gen_living_monster import BARK, CHAR, IRON, LEAF, Page, reach, rgb, wave

W, H, T = 50, 38, 32
INK = "#1a1018"
STRAW = ["#2c1c18", "#6a4a30", "#947044", "#bc985c", "#dcbe80", "#f4e0ac"]
HUSK = ["#2c1a1a", "#6e5038", "#a07c50", "#c8a468", "#e6c888", "#fff0c0"]
SERE = ["#26170f", "#4e3320", "#70492a", "#906236", "#ac7e46", "#c49a5c"]
FADE = ["#28180e", "#6a4a1e", "#906a26", "#b48a32", "#cca444", "#dcb858"]
OLIVE = ["#241c10", "#544c22", "#746a2c", "#968838", "#b0a046", "#c4b45c"]
GOLD = ["#4a2a10", "#a06414", "#d49420", "#f0b830", "#ffdc60", "#fff4b0"]
SQUASH = ["#4a1c10", "#a8441c", "#d8682a", "#f08c3c", "#ffb460", "#ffdca0"]
BRICK = ["#2a1218", "#6e2c28", "#94403a", "#b85c48", "#d8805c", "#f0ac80"]
LIME = ["#3a2e30", "#a08c84", "#c8b8a4", "#e4d8c0", "#f6eed8", "#ffffff"]
PLUM = ["#2a1024", "#5c2050", "#8a3470", "#b85490", "#e084b4", "#ffc0dc"]
TEAL = ["#12303a", "#1c5560", "#2b8a86", "#4fc0a8", "#7cdcc4", "#b8f4e0"]
STEEL = ["#201a24", "#4c4650", "#6e6870", "#928c90", "#b8b2b0", "#dcd6d0"]


def stairs(steps):
    return lambda x: next(y for a, y in steps if x < a)


edge2 = stairs([(6, 8), (10, 7), (14, 6), (16, 4), (18, 2), (20, 0), (22, -3), (99, -6)])
edge1 = stairs([(6, 44), (9, 36), (12, 34), (15, 32), (18, 30), (21, 28), (30, 26), (42, 25), (99, 27)])


def box(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def disc(cx, cy, rx, ry):
    return {(x, y) for x in range(W) for y in range(H) if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 < 1}


g.W, g.H, g.edge2, g.edge1 = W, H, edge2, edge1
g.M2 = {(x, y) for x in range(W) for y in range(H) if y <= edge2(x)}
g.M1 = {(x, y) for x in range(W) for y in range(H) if y <= edge1(x)}
g.LADDERS = box(7, 8, 8, 10) | box(33, 26, 34, 27)
g.FALL_CELLS = {(x, y) for x in range(11, 14) for y in (7, 8, 9)} | {(x, y) for x in range(24, 27) for y in (27, 28)}
g.BRIDGE = (15, 17)
g.CAVE = g.HOLLOW = (1, 9)
stream = box(11, 0, 13, 6) | box(11, 10, 14, 11) | box(12, 11, 16, 12) | box(14, 13, 18, 13) | box(16, 14, 18, 21) | box(17, 22, 20, 22) | box(18, 23, 22, 23) | box(20, 24, 25, 24) | box(23, 25, 26, 25) | box(24, 26, 26, 26)
lagoon = box(24, 29, 26, 30) | disc(23, 34, 6.2, 3.4)
g.WATER = {c for c in stream | lagoon if 0 <= c[1] < H}
arena = disc(38, 16.5, 6.6, 5.2)
path = box(0, 17, 33, 18) | arena | box(7, 11, 8, 16) | box(2, 3, 8, 6) | box(7, 5, 8, 7) | box(25, 8, 26, 16) | box(23, 7, 30, 8) | box(41, 7, 42, 12) | box(37, 5, 46, 8) | box(33, 20, 34, 25)
path |= box(33, 28, 34, 37) | box(30, 32, 33, 33) | box(4, 18, 10, 19)
path -= {(2, 3), (2, 6), (37, 5), (46, 5), (37, 8), (46, 8), (23, 7), (30, 7)}
g.DIRT = path - g.WATER
g.FACES = g.faces()
BEDS = [(5.0 + i * 2.35, 21.1 + j * 2.0) for j in range(3) for i in range(3)]
g.CLEAR = [(38, 16.5, 6.9), (5.5, 4.6, 3.7), (7.4, 22.8, 4.6), (7.4, 26, 3.6), (26.6, 6.6, 4.2), (41.5, 6.2, 5.4), (2.6, 12.8, 1.9), (31.5, 32.6, 3.4), (20.6, 17.8, 2.2), (13.6, 17.8, 2), (29, 17.8, 2)]
# Donde hay surcos: toda la llanura, menos la loma y el bajo.
FIELD = {(x, y) for x in range(W) for y in range(H) if edge2(x) + 3 < y <= edge1(x)}


def plates(h, w, cell, seed):
    """Barro cuarteado: distancia a la grieta más cercana, con grietas de grosor parejo."""
    rnd = np.random.default_rng(seed)
    gh, gw = h // cell + 3, w // cell + 3
    jx, jy = rnd.random((gh, gw)) * .8 + .1, rnd.random((gh, gw)) * .8 + .1
    yy, xx = np.mgrid[0:h, 0:w]
    cy, cx = yy // cell, xx // cell
    one, two = np.full((h, w), 1e9), np.full((h, w), 1e9)
    who = np.zeros((h, w), int)
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            a, c = cy + i + 1, cx + j + 1
            d = np.hypot(xx - (cx + j + jx[a, c]) * cell, (yy - (cy + i + jy[a, c]) * cell) * 1.25)
            near = d < one
            two = np.where(near, one, np.minimum(two, d))
            who = np.where(near, a * 131 + c, who)
            one = np.where(near, d, one)
    return two - one, who


def soft(cells, r, inset=0):
    m = np.zeros((H, W), np.uint8)
    for x, y in cells:
        if 0 <= x < W and 0 <= y < H:
            m[y, x] = 255
    im = Image.fromarray(np.pad(np.kron(m, np.ones((T, T), np.uint8)), 60, mode="edge")).filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im)[60:-60, 60:-60] / 255.0


def tint(m, out, tone, ramp):
    pal = np.array([rgb(c) for c in ramp], float)
    out[m] = pal[np.clip(np.rint(tone), 0, len(ramp) - 1).astype(int)[m]]


def terrain(frame, well):
    season = "Summer" if well else "Autumn"
    a = np.asarray(g.floor(season, frame).convert("RGB")).astype(float)
    over, rock, foot = g.cliffs(season)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    lum = a @ np.array([.3, .59, .11])
    n = noise((h, w), 64, 21) * .6 + noise((h, w), 20, 22) * .4
    wet = g.field(g.WATER | g.FALL_CELLS) + 8
    blue = (a[..., 2] > a[..., 0] + 14) & (a[..., 2] > 70) & (wet > 4)
    trail = (np.abs(a[..., 0] - a[..., 1]) > 22) & (a[..., 0] > a[..., 1]) & (wet < 6) & (g.field(g.DIRT | g.LADDERS) > -9)
    if well:
        trail &= a[..., 0] > a[..., 1] + 22
    else:
        trail &= a[..., 2] > 48
    out = a.copy()
    gap, who = plates(h, w, 21, 5)
    if well:
        out *= np.array([1.02, 1.0, .92])
        tint(trail, out, (lum - 92) / 15 + 1, ["#3e2420", "#5a3828", "#7c5236", "#966846", "#b4845a", "#d0a478"])
    else:
        # Pasto pajizo y tierra roja sin vida, cuarteada.
        tint(~trail & ~blue, out, (lum - 55) / 26 + (n - .5) * .9, ["#4a3230", "#7a5a46", "#a08058", "#bc9c68", "#ccb07c", "#e0ca98"])
        t = 2.5 + (who % 5 - 2) * .24 + (n - .5) * 1.4 - (gap < 1.2) * 1.0 + ((gap >= 1.2) & (gap < 2.2)) * .35
        tint(trail, out, t, ["#43222a", "#6c3a38", "#8c5046", "#a46654", "#ba7e66", "#d09c80"])
    # Surcos: líneas rectas de arado. Enferma, es la misma raya hasta el horizonte.
    zone = (soft(FIELD, 5) > .72) & ~trail & (wet < -9) & (g.field(g.DIRT | g.LADDERS) < -12)
    grass = lum > (80 if well else 60)
    # El surco sube y baja, se corta y se llena de terrones: tierra movida, no renglones.
    fine = noise((h, w), 10, 23)
    wavy = yy + 2.6 * np.sin(xx * .043 + yy * .01) + 1.8 * np.sin(xx * .11 + 1) + (fine - .5) * 7
    ridge = np.cos(wavy / 24 * math.tau)
    grain = np.random.default_rng(4).random((h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w]
    if well:
        soil = zone & grass & (ridge + (n - .5) * 1.6 + (fine - .5) * 1.2 < -.82)
        tint(soil, out, 1.6 + (fine - .5) * 3 + (grain > .9), ["#3a2420", "#4c3428", "#5c3e2c", "#70503a", "#8c6a44"])
    else:
        t = 2.0 + ridge * .55 + (n - .5) * 1.8 + (fine - .5) * 1.6 + (grain > .955) * 1.1 - (grain < .05) * 1.1
        tint(zone & grass, out, t, ["#4a2a2a", "#643a34", "#7c4c40", "#90604c", "#a4745a", "#b88a6c"])
    if not well:
        # El cauce seco: placas de barro que se encogieron, más hondo en la mitad.
        gap, who = plates(h, w, 22, 14)
        t = 3.1 - np.clip(wet / 46, 0, 1) * 1.3 + (who % 7 - 3) * .16 - (gap < 2.2) * 2 + ((gap >= 2.2) & (gap < 3.6)) * .7
        tint(blue, out, t, ["#2c1c26", "#4e343a", "#6e4e4c", "#8a685c", "#a58470", "#bfa088"])
    low = yy >= g.curve(edge1)[None, :] + g.FACE1 * T
    out[low] *= np.array([.92, .95, .94]) if well else np.array([.90, .88, .94])
    out *= 1 - foot[..., None] * np.array([1, .95, .75])
    c = np.asarray(over).astype(float)
    solid = c[..., 3] > 0
    if not well:
        cl = c[..., :3] @ np.array([.3, .59, .11])
        c[..., :3] = (c[..., :3] * .7 + cl[..., None] * .3) * np.array([1.06, .98, .96])
        tint(solid & ~rock & (c[..., 0] > 60), c[..., :3], (cl - 55) / 24, ["#4a3230", "#7a5a46", "#a08058", "#bc9c68", "#ccb07c", "#e0ca98"])
    out[solid] = c[solid][:, :3]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def leaf(p, x, y, ang, n, wide, pal, seed, droop=.5):
    """Hoja de maíz: sube, se dobla y cae en punta."""
    u, v = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    pts = [(x + u * n * t, y + v * n * t + droop * n * t * t) for t in (0, .3, .6, .82, 1)]
    p.limb(pts, [wide * .7, wide, wide * .8, wide * .5, .3], pal, seed, False)
    p.dots([(pts[1][0] + (pts[3][0] - pts[1][0]) * t, pts[1][1] + (pts[3][1] - pts[1][1]) * t - .5) for t in np.linspace(0, 1, int(n * .5))], pal[5])


def cob(p, x, y, ang, n, r, pal=GOLD, husk=LEAF):
    a = reach(x, y, ang, n)
    p.limb([(x, y), a], [r, r * .55], pal, 0, False)
    for i in range(1, int(n), 2):
        q = reach(x, y, ang, i)
        p.dots([(q[0] + d, q[1] + (d % 2)) for d in range(-int(r * .6), int(r * .6) + 1, 2)], pal[1])
    for s in (-1, 1):
        q = reach(x, y, ang + 90 * s, r * .8)
        p.limb([q, reach(*q, ang + s * 14, n * .62)], [r * .55, .5], husk, s, False)


def stalk(p, x, top, pal, seed, leaves=5):
    p.limb([(x, 1), (x + 1, top * .5), (x, top)], [2, 1.7, 1], pal, seed, False)
    for i in range(leaves):
        y = top * (.18 + .68 * i / (leaves - 1))
        s = 1 if (i + seed) % 2 else -1
        leaf(p, x, y, -90 + s * (48 - i * 3), 23 - i * 1.6, 2.5, pal, i + seed, .62)


def hang(p, x, y, s, out, drop, wide, pal, seed):
    """Hoja ancha y marchita: sale de la caña, se quiebra y cuelga."""
    pts = [(x, y), (x + s * out * .55, y - 5), (x + s * out, y - 1), (x + s * (out + 2), y + drop * .55), (x + s * (out - 1), y + drop)]
    p.limb(pts, [wide * .6, wide, wide, wide * .8, .5], pal, seed, False)
    p.dots([(x + s * out * t, y - 5 * math.sin(t * 2.6)) for t in np.linspace(.15, .9, 8)], pal[1])


def withered(p, x, top, seed):
    """Maíz que se seca de abajo hacia arriba: hojas cafés que cuelgan al pie y ocre pajizo en la punta."""
    p.limb([(x, 1), (x + 1, top * .5), (x, top)], [2.2, 1.9, 1.1], SERE, seed, False)
    side = 1 if seed % 2 else -1
    hang(p, x, top * .26, side, 10, 14, 2.8, SERE, 1)
    hang(p, x, top * .38, -side, 11, 16, 3, SERE, 2)
    for i in range(4):
        y, q = top * (.48 + .15 * i), side if i % 2 else -side
        pal = (SERE, FADE, OLIVE, FADE)[i]
        a, n = -90 + q * (47 - i * 4), 25 - i * 1.5
        u, v = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts = [(x + u * n * t, y + v * n * t + .72 * n * t * t) for t in (0, .3, .6, .82, 1)]
        p.limb(pts, [1.8, 2.7, 2.2, 1.3, .3], pal, i, False)
        p.dots([(x + u * n * t, y + v * n * t + .72 * n * t * t - .5) for t in np.linspace(.1, .6, 9)], pal[5])
    for q in (-1, 0, 1):  # Espiga seca.
        p.limb([(x, top), (x + q * 5, top - 10 + abs(q) * 3)], [1.1, .7], SERE, q, False)
    cob(p, x + 3, top * .44, -62, 13, 4, GOLD, SERE)


def maize(kind, well):
    """Tres matas por pieza. Enferma siempre sale la misma. Sana cambia según la franja."""
    p = Page(80, 92, (40, 82))
    if not well:
        # La misma pieza en todo el mapa, a propósito: es la misma semilla copiada.
        for k, (x, top) in enumerate(((-17, -56), (17, -61), (0, -69))):
            withered(p, x, top, k)
        return p.image()
    if kind == 3:  # Girasol y fríjol.
        for i, (x, y) in enumerate(((-17, -56), (17, -50), (0, -66))):
            p.limb([(x, 1), (x + 2, y * .5), (x, y)], [1.9, 1.7, 1.4], LEAF, i, False)
            for j in range(4):
                leaf(p, x, y * (.2 + j * .18), -90 + (56 if (i + j) % 2 else -56), 15, 3.6, LEAF, j, .5)
            for k in range(12):
                p.limb([reach(x, y, k * 30, 5), reach(x, y, k * 30, 11.5)], [2.2, .8], GOLD, k, False)
            p.disc(x, y, 5, 5, ["#2c1814", "#4a2a1c", "#4a2a1c", "#7a4a28", "#a8703c"], False)
        return p.image()
    if kind == 2:  # Calabaza al pie, que tapa el suelo.
        for i, x in enumerate((-15, 16)):
            stalk(p, x, -58 - i * 5, LEAF, i)
            cob(p, x + 3, -28, -64, 11, 3.6)
        for i, (x, y, r) in enumerate(((-24, -8, 9), (0, -14, 9), (24, -7, 9), (10, -4, 7), (-9, -5, 7))):
            p.limb([(x - 2, y), (x + 2, y)], [r * .8, r * .8], LEAF, i, False)
            p.dots([reach(x, y, a, q) for a in (-150, -90, -30) for q in range(1, int(r * .7))], LEAF[1])
        for x, y, r in ((-15, -1, 7), (18, 0, 6)):
            p.limb([(x - 4, y), (x + 4, y)], [r, r], SQUASH, 0, False)
            for d in (-5, 0, 5):
                p.dots([(x + d + (d > 0) - (d < 0) * 0, y + j) for j in range(-int(r) + 2, int(r) - 1)], SQUASH[1])
            p.limb([(x, y - r), (x + 2, y - r - 3)], [1.4, 1], LEAF, 0, False)
        return p.image()
    for i, (x, t) in enumerate(((-17, -58), (17, -62), (0, -70))):
        stalk(p, x, t, LEAF, i + kind)
        for s in (-1, 0, 1):
            p.limb([(x, t), (x + s * 5, t - 10 + abs(s) * 3)], [1, .6], GOLD, s, False)
        cob(p, x + 3, t * .46, -62, 12, 3.8, GOLD if (i + kind) % 2 == 0 else PLUM)
        if kind == 1:  # El fríjol sube por la caña.
            p.dots([(x + round(2.6 * math.sin(y * .32)), y) for y in range(int(t) + 6, 0)], LEAF[5])
            for q in range(5):
                a = (x + 4 * math.sin(q * 2.1), t * (.16 + q * .16))
                p.limb([a, (a[0] + 1, a[1] - 1)], [2.8, 2.2], LEAF, q, False)
                if q % 2 == 0:
                    p.dots([(a[0] + d, a[1] + e) for d in (0, 1) for e in (0, 1)], "#f06a5a")
    return p.image()


def bed(kind):
    """Parcela de la rotación. Va aparte del suelo para que el juego la cambie."""
    p = Page(72, 60, (36, 50))
    m = (np.abs(p.x) <= 32) & (p.y <= 2) & (p.y >= -40)
    m &= np.abs(p.x) / 32 + np.abs(p.y + 19) / 21 < 1.86
    dry = kind == "dry"
    soil = ["#3c2024", "#6c3a38", "#8c5046", "#a46654", "#ba7e66"] if dry else ["#241418", "#3e2420", "#5a3828", "#744c34", "#8e6444"]
    p.edge(m, soil[0])
    r = (p.y + 40) % 10
    tone = np.choose(np.clip(r // 2, 0, 4).astype(int), [4, 3, 2, 1, 2])
    if dry:  # Tierra suelta, sin surcos: terrones y polvo.
        rnd = np.random.default_rng(3)
        q = rnd.random((p.h // 5 + 2, p.w // 7 + 2)).repeat(5, 0).repeat(7, 1)
        shift = (np.arange(p.h) // 5 % 2) * 3
        q = np.array([np.roll(row, k) for row, k in zip(q[:p.h], shift)])[:, :p.w]
        tone = np.clip(np.rint(1.4 + q * 1.5 + (rnd.random((p.h, p.w)) > .95)), 1, 4).astype(int)
    p.px[m] = np.array([(*rgb(c), 255) for c in soil], np.uint8)[tone[m]]
    for s in (-1, 1):
        p.limb([(s * 33, 3), (s * 33, -40)], [1.6, 1.6], BARK, s, False)
    p.limb([(-33, 3), (33, 3)], [1.8, 1.8], BARK, 0, False)
    p.limb([(-33, -40), (33, -40)], [1.6, 1.6], BARK, 0, False)
    for j, y in enumerate((-32, -20, -7)):
        for i, x in enumerate((-22, -7, 8, 23)):
            if dry:
                if (i + j) % 2 == 0:
                    p.limb([(x, y), (x, y - 7)], [1.2, 1], SERE, 0, False)
                    for e in (-1, 1):
                        p.limb([(x, y - 6 - (e > 0)), (x + e * 4, y - 8), (x + e * 6, y - 3 + e)], [1, 1.7, .5], (FADE, SERE)[e > 0], e, False)
            elif kind == "maize":
                p.limb([(x, y), (x, y - 14)], [1.3, .9], LEAF, 0, False)
                for s in (-1, 1):
                    leaf(p, x, y - 5 - (s > 0) * 4, -90 + s * 44, 10, 1.7, LEAF, s, .6)
                p.dots([(x, y - 16), (x + 1, y - 17), (x - 1, y - 17)], GOLD[4])
            elif kind == "bean":
                p.limb([(x, y + 1), (x, y - 13)], [.8, .7], BARK, 0, False)
                for q in range(4):
                    p.limb([(x + (2 if q % 2 else -2), y - 2 - q * 3.4), (x + (3 if q % 2 else -3), y - 3 - q * 3.4)], [2.4, 1.8], LEAF, q, False)
                p.dots([(x + 1, y - 6), (x + 2, y - 6), (x - 2, y - 11), (x - 1, y - 11)], "#f06a5a")
            elif (i + j) % 2 == 0:
                p.limb([(x - 3, y - 3), (x + 3, y - 3)], [4.6, 4.6], LEAF, i, False)
                p.limb([(x + 5, y), (x + 9, y)], [3.4, 3.4], SQUASH, 0, False)
                p.dots([(x + 7, y - 4), (x + 7, y - 5)], LEAF[1])
    return p.image()


def slats(p, x, y, r, turn, pal, tail):
    """Rueda del molino, vista de frente y ladeada."""
    d = np.hypot((p.x - x) / r, (p.y - y) / r)
    a = np.degrees(np.arctan2(p.y - y, p.x - x)) + turn
    blade = (d < 1) & (d > .26) & (a % 30 < 21)
    p.edge(blade, pal[0])
    tone = np.clip(np.rint(3.3 - (p.x - x + p.y - y) / r * 1.1 - ((a % 30) > 14) * 1.2), 1, 5).astype(int)
    p.px[blade] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[tone[blade]]
    p.ink(np.abs(d - .66) < .035, pal[0])
    p.disc(x, y, 4, 4, [pal[0], RUST[2], RUST[3], RUST[4], RUST[4]], False)
    p.limb([(x + 6, y), (x + tail, y - 2)], [1.4, 1.2], pal, 0, False)
    m = (p.x - x > tail) & (p.x - x < tail + 15) & (np.abs(p.y - y + 2) < 4 + (p.x - x - tail) * .34)
    p.edge(m, pal[0]); p.ink(m, "#c8483c" if pal is not STEEL else RUST[2]); p.ink(m & (p.y < y - 3), "#ec7458" if pal is not STEEL else RUST[3])


def make(kind, well):
    metal = STEEL if not well else ["#1c2a2c", "#5c7874", "#84a098", "#acc4b4", "#d4e4d0", "#f4faec"]
    if kind == "mill":
        p = Page(112, 168, (52, 156))
        for s in (-1, 1):
            p.limb([(s * 21, 0), (s * 3, -112)], [2, 1.5], metal, 0, False)
        for i in range(6):
            a, c = 21 - i * 3, 18 - i * 3
            y0, y1 = -i * 18.5, -(i + 1) * 18.5
            p.limb([(-a, y0), (c, y1)], [.9, .9], metal, 0, False); p.limb([(a, y0), (-c, y1)], [.9, .9], metal, 0, False)
            p.limb([(-c, y1), (c, y1)], [1, 1], metal, 0, False)
        p.limb([(0, 0), (0, -110)], [1, 1], metal, 0, False)
        slats(p, 0, -120, 27, 0 if well else 9, metal, 26)
        if not well:  # Le faltan aspas y está trabado.
            for a0, a1 in ((34, 72), (196, 228)):
                q = np.degrees(np.arctan2(p.y + 120, p.x)) % 360
                hole = (q > a0) & (q < a1) & (np.hypot(p.x, p.y + 120) > 9) & (np.hypot(p.x, p.y + 120) < 30)
                p.px[hole] = 0
            leaf(p, -20, -2, -150, 12, 2, HUSK, 0, .8)
        else:
            b.vines(p, [(-18, -5, 8), (17, -6, 8), (-13, -26, 6), (11, -34, 5), (-9, -52, 5)], 12)
        # Abrevadero.
        m = (np.abs(p.x - 34) < 17) & (p.y > -12) & (p.y <= 2)
        p.edge(m, BARK[0]); p.ink(m, BARK[3]); p.ink(m & (p.y < -8), "#3a9cb0" if well else "#4e343a"); p.ink(m & (p.y > -8) & (p.y < -5), BARK[5])
    elif kind == "silo":
        p = Page(136, 160, (68, 148))
        for x, wd, hh in ((26, 50, 84), (-22, 62, 104)):
            b.tank(p, x, 0, wd, hh, metal)
            for i in range(1, 9):
                p.ink((np.abs(p.x - x) < wd / 2) & (np.abs(p.y + i * hh / 9 - np.sqrt(np.clip(1 - ((p.x - x) / wd * 2) ** 2, 0, 1)) * wd * .13) < .6), metal[1])
            t = -hh - 24
            cone = (p.y > t) & (p.y < -hh + np.sqrt(np.clip(1 - ((p.x - x) / wd * 2) ** 2, 0, 1)) * wd * .12) & (np.abs(p.x - x) < (p.y - t) / 24 * wd * .52) & (np.abs(p.x - x) < wd * .52)
            p.edge(cone, metal[0])
            tone = np.clip(np.rint(3.4 - (p.x - x) / wd * 4), 1, 5).astype(int)
            p.px[cone] = np.array([(*rgb(c), 255) for c in metal], np.uint8)[tone[cone]]
            p.disc(x, t + 1, 4, 3, metal[:5], False)
        door = (np.abs(p.x + 22) < 9) & (p.y > -16) & (p.y < 8 - np.abs(p.x + 22) * .1)
        p.edge(door, INK); p.ink(door, "#241820" if not well else BARK[3])
        sign = (np.abs(p.x + 22) < 17) & (np.abs(p.y + 62) < 12)
        if well:  # El silo de la Compañía es ahora la casa de semillas del pueblo.
            for k, (dx, c) in enumerate(((-9, GOLD[3]), (0, "#f06a5a"), (9, SQUASH[3]))):
                p.disc(-22 + dx, -62, 4, 6, [metal[0], c, c, c, c], False)
            b.vines(p, [(-50, -6, 9), (-48, -26, 7), (46, -8, 9), (44, -30, 7), (4, -4, 7), (38, -96, 6)], 7)
        else:
            p.edge(sign, INK); p.ink(sign, "#eab020")
            for dx in (-9, 0, 9):  # Tres mazorcas iguales: el logo de la Compañía.
                p.limb([(-22 + dx, -56), (-22 + dx, -68)], [2.6, 1.6], [INK] * 6, 0, False)
            for x, y, n in ((-46, -90, 30), (-6, -76, 40), (40, -70, 30), (12, -60, 26)):
                p.ink((np.abs(p.x - x) < 1.4) & (p.y > y) & (p.y < y + n), RUST[1])
    elif kind == "harvester":
        p = Page(148, 104, (74, 92))
        body = ["#2a1014", "#7a2420", "#a8382c", "#cc5438", "#e87c50", "#ffb080"] if not well else TEAL
        for x, r in ((-30, 19), (26, 13)):
            p.disc(x, -r + 3, r, r, [INK, "#2c2430", "#3c3440", "#3c3440", "#544a58"], False)
            p.disc(x, -r + 3, r * .5, r * .5, [INK, GOLD[1], GOLD[2], GOLD[3], GOLD[3]], False)
        wall(p, -52, 28, -56, -20, body, 99)
        wall(p, 2, 28, -80, -50, body, 99)
        p.ink((p.x > 7) & (p.x < 27) & (p.y > -75) & (p.y < -57), "#2c4454" if not well else "#a4dce0")
        p.ink((p.x > 7) & (p.x < 13) & (p.y > -75) & (p.y < -57) & (p.x + p.y > -62), "#c8f0ec")
        p.limb([(-44, -56), (-58, -76)], [4, 4], body, 0, False)
        p.limb([(28, -30), (48, -16)], [3.4, 3.4], STEEL, 0, False)
        for i in range(7):  # Cabezal con dientes.
            p.limb([(40 + i * 4, -6), (46 + i * 4, 3)], [2.6, .6], IRON + [IRON[4]], i, False)
        p.limb([(38, -9), (68, -9)], [5, 5], body, 0, False)
        if well:
            b.vines(p, [(-46, -16, 9), (-20, -10, 8), (6, -14, 8), (-40, -58, 8), (-14, -58, 8), (44, -6, 8), (60, -8, 7), (14, -80, 6)], 6)
        else:
            for x, y, n in ((-40, -50, 18), (-10, -46, 22), (18, -50, 14)):
                p.ink((np.abs(p.x - x) < 1.6) & (p.y > y) & (p.y < y + n), RUST[1])
    elif kind == "home":  # La casa de los Rasgo, en la loma.
        p = Page(148, 124, (74, 112))
        clay = LIME if well else ["#2c2028", "#6a5650", "#8a7468", "#a89080", "#c0a894", "#d8c4ac"]
        wall(p, -56, 56, -56, 0, clay, 99)
        p.ink((np.abs(p.x) <= 56) & (p.y > -10) & (p.y <= 0), "#2f7a86" if well else "#5c3c3c")
        for x in (-34, 34):
            m = (np.abs(p.x - x) < 9) & (p.y > -40) & (p.y < -20)
            p.edge(m, BARK[0]); p.ink(m, "#1c1420" if not well else "#ffd878")
            p.ink(m & ((np.abs(p.x - x) < 1) | (np.abs(p.y + 30) < 1)), BARK[2])
        m = (np.abs(p.x) < 10) & (p.y > -42) & (p.y <= 0)
        p.edge(m, BARK[0]); p.ink(m, "#c85a34" if well else CHAR[2]); p.ink(m & (np.abs(p.x) % 5 < 1), BARK[1])
        if not well:
            for s in (-1, 1):
                p.limb([(-13, -21 - s * 13), (13, -21 + s * 9)], [2.2, 2.2], BARK, s, False)
            for x, y in ((-50, -40), (18, -48), (48, -30)):
                q = np.hypot(p.x - x, (p.y - y) * .8) < 7 + 2 * np.sin(np.arctan2(p.y - y, p.x - x) * 4)
                p.ink(q & (np.abs(p.x) < 56) & (p.y < -10), BRICK[2]); p.ink(q & (np.abs(p.x) < 56) & (p.y % 5 < 1) & (p.y < -10), BRICK[1])
        t = (p.y + 98) / 46
        roof = (t >= 0) & (t <= 1) & (np.abs(p.x) < 44 + t * 24)
        p.edge(roof, BRICK[0])
        tile = ((p.x + (np.floor(t * 7) % 2) * 4) % 8)
        tone = np.clip(np.rint(3.6 - (t * 7 % 1) * 1.8 - (tile > 6) - p.x / 90), 1, 5).astype(int)
        p.px[roof] = np.array([(*rgb(c), 255) for c in (BRICK if well else CHAR)], np.uint8)[tone[roof]]
        if well:
            b.vines(p, [(-58, -8, 9), (-60, -26, 7), (58, -6, 9), (56, -54, 7)], 2)
            for x in (-22, 22):
                p.disc(x, -3, 5, 4, SQUASH[:5], False); b.vines(p, [(x, -10, 6)], 4)
        else:
            q = np.hypot((p.x - 26) / 17, (p.y + 74) / 10) < 1 + .16 * np.sin(np.arctan2(p.y + 74, p.x - 26) * 6)
            p.ink(q & roof, "#160e16")
            for x in (16, 26, 36):
                p.limb([(x, -82), (x + 2, -64)], [1.4, 1.4], CHAR, x, False)
    elif kind == "well":  # El pozo.
        p = Page(72, 84, (36, 72))
        m = (np.abs(p.x) <= 22) & (p.y > -18) & (p.y < 5 * np.sqrt(np.clip(1 - (p.x / 22) ** 2, 0, 1)))
        stone = ["#2a2028", "#5c4e54", "#7c6c6c", "#9c8a84", "#bcaaa0", "#dccabc"]
        p.edge(m, stone[0])
        tone = np.clip(np.rint(3.4 - p.x / 14 - ((p.y + 18) % 7 < 1) * 2 - (((p.x + np.floor((p.y + 18) / 7) * 5) % 11) < 1) * 1.6), 1, 5).astype(int)
        p.px[m] = np.array([(*rgb(c), 255) for c in stone], np.uint8)[tone[m]]
        p.disc(0, -18, 22, 7, [stone[0], stone[3], stone[4], stone[4], stone[5]], False)
        p.ink(np.hypot(p.x / 17, (p.y + 18) / 4.6) < 1, "#3a9cb0" if well else "#160e16")
        if well:
            p.ink((np.hypot((p.x + 4) / 7, (p.y + 19) / 1.4) < 1), "#b0ecec")
        for s in (-1, 1):
            p.limb([(s * 20, -14), (s * 19, -56)], [2, 1.8], BARK, s, False)
        p.limb([(-24, -56), (24, -56)], [2.2, 2.2], BARK, 0, False)
        p.dots([(0, y) for y in range(-54, -34 if well else -44)], "#d8c090")
        if well:
            p.limb([(-3, -30), (3, -30)], [4, 4], IRON + [IRON[4]], 0, False); b.vines(p, [(-20, -4, 6), (19, -30, 5), (-18, -52, 5)], 3)
    elif kind == "scarecrow":
        p = Page(88, 100, (44, 88))
        p.limb([(0, 2), (0, -66)], [2.4, 2], BARK, 0, False)
        p.limb([(-30, -46), (30, -46)], [2, 2], BARK, 0, False)
        shirt = ["#1c2438", "#345078", "#4870a0", "#6c98c4", "#9cc4e0", "#d0ecf8"] if well else ["#241e28", "#4c4650", "#645c64", "#80767a", "#9c9290", "#b8aea8"]
        for s in (-1, 1):
            p.limb([(s * 6, -46), (s * 25, -45 + (0 if well else 5))], [5, 4], shirt, 0, False)
            for a in (-30, 0, 30):
                e = (s * 27, -45 + (0 if well else 5))
                p.limb([e, reach(*e, (0 if s > 0 else 180) + a, 8)], [1.4, .5], STRAW, a, False)
        p.limb([(0, -44), (0, -20)], [10, 11], shirt, 0, False)
        for i in range(-10, 11, 4):
            p.limb([(i, -14), (i * 1.2, -4)], [1.6, .5], STRAW, i, False)
        p.limb([(-3, -32), (3, -32)], [3, 3], SQUASH if well else RUST, 0, False)
        y = -62 if well else -58
        p.limb([(-2, y), (2, y)], [9, 9], STRAW, 0, False)
        for s in (-1, 1):
            p.dots([(s * 4 + i, y - 1 + j) for i in (-1, 0) for j in (-1, 0, 1)], INK)
        p.dots([(i, y + 5 + (-(abs(i) // 2) if well else abs(i) // 2)) for i in range(-4, 5)], INK)
        p.limb([(-15, y - 7), (15, y - 7)], [2.6, 2.6], GOLD if well else STRAW, 0, False)
        p.limb([(0, y - 9), (0, y - 15)], [8, 6], GOLD if well else STRAW, 0, False)
        p.dots([(i, y - 9 + j) for i in range(-8, 9) for j in (0, 1)], "#cf4038" if well else "#5a3a38")
        if well:  # El pájaro que se le paró en el hombro.
            p.limb([(18, -52), (24, -53)], [3.4, 2.4], ["#3a1022", "#a02a34", "#cf4038", "#ec6a4a", "#ffa070", "#ffd0b0"], 0, False)
            p.limb([(16, -56), (15, -56)], [2.6, 2], ["#3a1022", "#a02a34", "#cf4038", "#ec6a4a", "#ffa070", "#ffd0b0"], 0, False)
            p.dots([(12, -56), (11, -55)], GOLD[3]); p.dots([(15, -57)], INK)
    elif kind == "sacks":  # Abono de la Compañía, o composta con matas.
        p = Page(80, 60, (40, 50))
        for i, (x, y) in enumerate(((-17, -2), (16, -1), (0, -17))):
            if well:
                p.limb([(x - 9, y - 6), (x + 9, y - 6)], [8, 8], SQUASH[:1] + BARK[1:6], i, False)
                b.vines(p, [(x - 5, y - 14, 5), (x + 6, y - 14, 5)], i * 2)
            else:
                p.limb([(x - 9, y - 6), (x + 9, y - 6)], [8, 8], LIME, i, False)
                p.limb([(x + 17, y - 8), (x + 20, y - 11)], [2, 3], LIME, 0, False)
                q = (np.abs(p.x - x) < 7) & (np.abs(p.y - y + 6) < 4)
                p.ink(q, "#cf4038"); p.dots([(x + d, y - 6 + e) for d in (-3, 0, 3) for e in (-1, 0, 1)], LIME[5])
    elif kind == "sign":
        p = Page(56, 60, (28, 50))
        p.limb([(0, 2), (0, -34)], [2, 2], BARK, 0, False)
        wall(p, -20, 20, -42, -20, ["#3a2210", GOLD[1], GOLD[2], GOLD[3], GOLD[4], GOLD[4]] if not well else BARK, 99)
        if well:
            for dx, q in ((-11, GOLD), (0, SQUASH), (11, PLUM)):
                p.disc(dx, -31, 4, 5, q[:5], False)
        else:
            for dx in (-11, 0, 11):
                p.limb([(dx, -26), (dx, -36)], [2.4, 1.6], [INK] * 6, 0, False)
    else:  # Guásimo: el único árbol que dejaron, pelado, o con su copa llena.
        p = Page(136, 128, (68, 116))
        bark = BARK if well else CHAR
        for i, x in enumerate((-13, 12, 3)):
            p.limb([(0, -7), (x, 0), (x * 1.6, 4)], [7, 4, 1], bark, i)
        p.limb([(0, 0), (-3, -26), (2, -52)], [8.5, 7, 6], bark, 1)
        for i, (a, n) in enumerate(((-165, 46), (-140, 44), (-108, 44), (-78, 42), (-46, 46), (-18, 48))):
            q, e = reach(2, -50, a, n * .55), reach(2, -52, a, n)
            p.limb([(2, -48), q, e], [4.6, 2.8, 1], bark, i)
            if not well:
                for s in (-28, 24):
                    p.limb([q, reach(*q, a + s, n * .42)], [1.8, .6], bark, s)
        if well:
            for i, (x, y, r) in enumerate(((-40, -66, 16), (42, -66, 16), (-22, -84, 18), (24, -86, 18), (0, -98, 17), (0, -74, 18), (-52, -58, 10), (54, -58, 10))):
                p.leaves(x, y, r, r * .72, .1, i)
            for x, y in ((-34, -72), (-12, -92), (20, -78), (38, -68), (4, -70), (-48, -60), (28, -96)):
                p.dots([(x + d, y + e) for d in (0, 1, 2) for e in (0, 1)], "#ffd860")
    return p.image()


SOLID = {"mill": 22, "silo": 40, "harvester": 36, "well": 22, "scarecrow": 7, "sacks": 20, "sign": 5, "guasimo": 12}
YARD = [("well", 8.8, 3.0), ("mill", 28.2, 6.6), ("silo", 39.8, 5.4), ("harvester", 45.0, 9.9), ("sacks", 44.6, 6.4), ("sacks", 36.4, 9.4), ("sacks", 22.4, 8.4), ("scarecrow", 13.2, 21.4),
        ("sign", 5.4, 16.6), ("sign", 27.4, 16.4), ("sign", 35.2, 20.9), ("scarecrow", 30.2, 20.6), ("sacks", 21.0, 16.6), ("guasimo", 24.2, 5.6), ("guasimo", 2.0, 23.0), ("guasimo", 30.0, 30.8), ("guasimo", 37.0, 31.6), ("guasimo", 46.2, 33.6),
        ("guasimo", 13.0, 33.8) if edge1(13) < 33 else ("guasimo", 41.8, 35.4), ("sacks", 29.2, 34.4), ("sign", 35.7, 33.2), ("guasimo", 43.4, 31.4), ("guasimo", 40.4, 34.0), ("guasimo", 46.0, 36.9)]


def place(rnd):
    out, used, room = [], [], g.clearing()
    spots = [(x * T, y * T, 74 if k in ("home", "silo", "harvester", "guasimo") else 46) for k, x, y in YARD]
    for k, x, y in YARD:
        out.append({"k": k, "x": int(x * T), "y": int(y * T), "r": SOLID[k]})
    taken = g.WATER | set(g.FACES) | g.DIRT | g.LADDERS
    free = lambda x, y: 0 <= x < W and (x, y) not in taken
    water = g.field(g.WATER | g.FALL_CELLS)
    # El maíz va en filas exactas, a 48 por 32 píxeles, y llena la llanura hasta donde se camina.
    for j, y in enumerate(range(T * 4, H * T + 40, 32)):
        for i, x in enumerate(range(8, W * T + 24, 48)):
            cy = min(H - 1, (y - 2) // T)
            cells = [(int(min(W * T - 1, max(0, x + d)) // T), cy) for d in (-22, 0, 22)]
            if any(c not in FIELD or not free(*c) for c in cells):
                continue
            if any((a, c) in room for a in range((x - 27) // 16, (x + 27) // 16 + 1) for c in range((y - 74) // 16, (y + 4) // 16 + 1)):
                continue
            if y < H * T and water[min(H * T - 1, y), int(np.clip(x, 0, W * T - 1))] > -30:
                continue
            if any(abs(x - a) < q and -14 < c - y < 92 and abs(x - a) < 60 or math.hypot(x - a, y - c) < q * .7 for a, c, q in spots):
                continue
            strip = (y // 64 + (x // 288)) % 4
            out.append({"k": f"maize{strip}", "x": x, "y": y, "r": 20})
            used.append((x, y, 30))
    used += [(a, c, q * .8) for a, c, q in spots]

    def add(kind, x, y, r, gap):
        if all((x - a) ** 2 + (y - c) ** 2 >= max(gap, q) ** 2 for a, c, q in used):
            out.append({"k": kind, "x": int(x), "y": int(y), "r": r})
            used.append((x, y, gap))
    near_bed = lambda x, y: 3.4 * T < x < 11.4 * T and 18.6 * T < y < 26 * T
    for i in range(3200):
        x, y = rnd.uniform(8, W * T - 8), rnd.uniform(20, H * T - 4)
        c = (int(x // T), int(y // T))
        if not free(*c) or not free(c[0], int((y - 14) // T)) or near_bed(x, y):
            continue
        trail = any((c[0] + p, c[1] + q) in g.DIRT | g.LADDERS for p in (-1, 0, 1) for q in (-1, 0, 1))
        wet = any((c[0] + p, c[1] + q) in g.WATER for p in (-1, 0, 1) for q in (-1, 0, 1))
        roll = rnd.random()
        if roll < (.6 if wet else .34):
            add(f"grass{rnd.randrange(4)}", x, y, 0, 14 if wet else 26)
        elif roll < .42 and not trail:
            add(f"rock{rnd.randrange(1, 4)}", x, y, 11, 52)
        elif roll < .48 and not trail:
            add("stump", x, y, 9, 60)
        elif roll < .8:
            add(f"flower{rnd.randrange(4)}", x, y, 0, 24)
    return out


def save(job):
    name, f = job
    import gen_living_ways as ways
    ways.paint("plain", terrain(f, name == "well"), name == "well").save(g.OUT / f"plain_{name}_{f}.png")


def main():
    with ProcessPoolExecutor(4) as pool:
        list(pool.map(save, [(n, f) for n in ("well", "sick") for f in (0, 1)]))
    for name in ("well", "sick"):
        for k in range(4):
            maize(k, name == "well").save(g.OUT / f"maize{k}_{name}.png")
        for kind in SOLID:
            make(kind, name == "well").save(g.OUT / f"{kind}_{name}.png")
    for kind in ("dry", "maize", "bean", "squash"):
        bed(kind).save(g.OUT / f"bed_{kind}.png")
    import gen_living_ways as ways
    props = ways.settle("plain", place(random.Random(31)))
    b.W, b.H, b.TALL = W, H, ("maize0", "maize1", "maize2", "maize3", "guasimo", "mill", "silo", "home", "home2")
    solid = []
    for y in range(H):
        solid.append("".join("L" if (x, y) in g.LADDERS else "B" if g.BRIDGE[0] <= x < g.BRIDGE[0] + 5 and y in (17, 18) else "F" if (x, y) in g.FACES
                             else "W" if (x, y) in g.WATER else "2" if (x, y) in g.M2 else "1" if (x, y) in g.M1 else "0" for x in range(W)))
    data = {"w": W, "h": H, "tile": T, "cells": solid, "falls": [[11, 6, 3], [24, 26, 2]], "bridge": g.BRIDGE, "cave": g.CAVE,
            "beds": [[int(x * T), int(y * T)] for x, y in BEDS], "props": sorted(props, key=lambda p: p["y"])}
    data["canopy"] = b.canopies(data["props"])
    (g.ROOT / "data/world/living_plain.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(props), "adornos,", sum(p["k"].startswith("maize") for p in props), "de maíz")


if __name__ == "__main__":
    main()
