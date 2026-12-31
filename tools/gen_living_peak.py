"""La Cumbre Menguante: roca oscura y hielo sucio que, al sanar, vuelve a ser páramo con nieve.

Reutiliza el terreno de gen_living_forest.py con otro trazado: el páramo abajo, la morrena en medio y el glaciar arriba.
Escribe assets/world/living/{peak_*,frail*,serac*,...}.png y data/world/living_peak.json.
"""
import json
import math
import random
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
import gen_living_forest as g
import gen_living_basin as b
import gen_living_plain as f
from gen_living_coast import noise, wall
from gen_living_monster import BARK, FIRE, IRON, Page, reach, rgb

W, H, T = 50, 38, 32
INK = "#141220"
SNOW = ["#4a5e94", "#7c9ac8", "#a8c4e2", "#d0e2f2", "#eef5fb", "#ffffff"]
ICE = ["#1c3a64", "#2f6c9c", "#4c9cc4", "#84cce0", "#c0ecf0", "#ffffff"]
MURK = ["#23222e", "#414a58", "#5e6c78", "#84949a", "#acbab8", "#d4dcd4"]
ASH = ["#1c1a24", "#2e2a34", "#403a44", "#565058", "#706a6e", "#928c8a"]
SLATE = ["#1c2036", "#343c58", "#4c5878", "#6c7c9c", "#94a6c0", "#c4d2e0"]
SILVER = ["#1c3030", "#3c6450", "#64906c", "#94b888", "#c4dcac", "#f0f8dc"]
DEAD = ["#221a1e", "#42342e", "#64503e", "#867052", "#a89070", "#c8b494"]
SKIRT = ["#22161a", "#4a3028", "#6e4a34", "#906644", "#b0845a", "#ccA67a"]
GOLD = f.GOLD
WOOL = ["#3a1a24", "#8a2c34", "#c0443c", "#e06c44", "#f49c5c", "#ffd08c"]
CANVAS = ["#3a3444", "#8c8890", "#b8b4b4", "#dcd8d0", "#f4f0e4", "#ffffff"]
STEEL = ["#1a1822", "#403e4c", "#605e6c", "#84828e", "#acaab0", "#d8d6d4"]
box, disc = f.box, f.disc

edge2 = f.stairs([(8, 7), (15, 6), (20, 6), (22, 8), (24, 10), (26, 12), (99, 13)])
edge1 = f.stairs([(8, 27), (15, 26), (25, 25), (34, 24), (42, 25), (99, 26)])
g.W, g.H, g.edge2, g.edge1 = W, H, edge2, edge1
g.M2 = {(x, y) for x in range(W) for y in range(H) if y <= edge2(x)}
g.M1 = {(x, y) for x in range(W) for y in range(H) if y <= edge1(x)}
g.LADDERS = box(9, 27, 10, 28) | box(32, 14, 33, 16)
g.FALL_CELLS = box(16, 7, 18, 9) | box(16, 26, 18, 27)
g.BRIDGE = (15, 17)
g.CAVE, g.HOLLOW = (43, 14), (1, 8)
g.WATER = {c for c in box(15, 0, 18, 1) | box(16, 0, 18, 6) | box(16, 10, 18, 25) | box(16, 28, 18, 30) | disc(20, 32, 6.6, 2.7) if 0 <= c[1] < H}
arena = disc(38, 7.6, 6.8, 5.0)
path = box(0, 31, 11, 32) | box(9, 29, 10, 32) | box(9, 18, 10, 26) | box(4, 17, 33, 18) | box(32, 17, 45, 18) | arena | box(32, 8, 33, 13) | box(1, 12, 3, 17) | disc(6, 14.2, 3.6, 2.2) | box(4, 14, 5, 18)
path |= box(10, 32, 11, 36) | box(10, 36, 35, 36) | disc(38, 32.6, 3.6, 2.6) | box(35, 34, 36, 36) | box(3, 33, 9, 36)
g.DIRT = path - g.WATER
g.FACES = g.faces()
SLABS = [(37.2 + i * 1.75, 20.1 + j * 1.5) for j in range(3) for i in range(5)]  # En rejilla: cada manto enfría a sus vecinas.
g.CLEAR = [(38, 7.6, 7.0), (6, 14.2, 4.0), (40.6, 21.4, 4.4), (37.4, 21.6, 3.2), (43.8, 21.6, 3.0), (6, 35.4, 3.6), (38, 32.6, 3.9), (24.6, 20.4, 3.4), (13.6, 17.8, 2), (20.8, 17.8, 2.2), (44.4, 18, 2.2), (2.6, 12.4, 1.9), (9.9, 31.6, 2.4)]


def snowy(h, w):
    """Relieve de la nieve: ventisqueros con luz de arriba a la izquierda."""
    z = noise((h, w), 96, 41) * 60 + noise((h, w), 38, 42) * 20
    gy, gx = np.gradient(z)
    return 3.25 + np.clip((gx * .8 + gy * 1.2) * 1.7, -1.5, 1.3)


def terrain(frame, well):
    season = "Summer" if well else "Autumn"
    a = np.asarray(g.floor(season, frame).convert("RGB")).astype(float)
    over, rock, foot = g.cliffs(season)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    lum = a @ np.array([.3, .59, .11])
    n, fine = noise((h, w), 64, 21) * .6 + noise((h, w), 20, 22) * .4, noise((h, w), 10, 23)
    grain = np.random.default_rng(4).random((h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w]
    wet = g.field(g.WATER | g.FALL_CELLS) + 8
    blue = (a[..., 2] > a[..., 0] + 14) & (a[..., 2] > 70) & (wet > 4)
    trail = (np.abs(a[..., 0] - a[..., 1]) > 22) & (a[..., 0] > a[..., 1]) & (wet < 6) & (g.field(g.DIRT | g.LADDERS) > -9)
    trail &= (a[..., 0] > a[..., 1] + 22) if well else (a[..., 2] > 48)
    e2, e1 = g.curve(edge2)[None, :], g.curve(edge1)[None, :]
    high, low = yy < e2, yy >= e1 + g.FACE1 * T
    out = a.copy()
    if well:
        # Abajo el páramo verde con manchas de nieve. De la morrena para arriba, nieve entera.
        cover = np.where(low, n + (fine - .5) * .16 - .62, 1.0)
        meadow = ~trail & ~blue & (cover <= 0)
        f.tint(meadow, out, (lum - 62) / 22 + (n - .5) * 1.4, ["#22403c", "#38604a", "#54804e", "#7c9c56", "#a8b868", "#d4d48c"])
        s = snowy(h, w) + (grain > .985) * 1.2 - (np.abs(cover) < .012) * 1.6
        f.tint(~trail & ~blue & (cover > 0), out, s, SNOW)
        f.tint(trail & low, out, (lum - 92) / 15 + 1, ["#3a2c34", "#56443e", "#745c4c", "#92785e", "#b09676", "#d0ba98"])
        gap, who = f.plates(h, w, 15, 9)
        t = 2.25 + (who % 5 - 2) * .16 + (n - .5) * 1.0 - (gap < 1.0) * .8 + (grain > .97)
        f.tint(trail & ~low, out, t, SNOW)
        f.tint(blue, out, (lum - 60) / 24 + 1 + (wet < 12) * 1.4, ["#1c4c78", "#2a78a4", "#3c9cc0", "#64c0d4", "#a4e4e8", "#ecfcfa"])
    else:
        f.tint(~trail & ~blue, out, (lum - 62) / 30 + (n - .5) * 1.6 + (grain > .95) - (grain < .05), ASH)
        # Pajonal seco abajo.
        f.tint(~trail & ~blue & low, out, (lum - 58) / 26 + (n - .5) * 1.6, ["#2a2226", "#44382f", "#5e4e3c", "#7a684c", "#988460", "#b8a47c"])
        # Lo que queda del glaciar: parches de hielo sucio, partidos.
        gap, who = f.plates(h, w, 24, 6)
        deep = n * .8 + fine * .2 + np.clip((e2 - yy) / (T * 13), 0, 1) * .16 - np.clip((yy - e2) / (T * 12), 0, .3)
        left = ~trail & ~blue & ~low & (deep > .60)
        t = 2.6 + (who % 5 - 2) * .3 + (fine - .5) * 1.2 - (gap < 1.6) * 1.7 + ((gap >= 1.6) & (gap < 2.8)) * .8
        f.tint(left, out, t, MURK)
        f.tint(left & (deep < .614), out, np.full((h, w), 0.), [MURK[0]] * 6)
        gap, who = f.plates(h, w, 21, 5)
        t = 2.7 + (who % 5 - 2) * .26 + (n - .5) * 1.4 - (gap < 1.2) * 1.2 + ((gap >= 1.2) & (gap < 2.2)) * .35 + (grain > .97) * .8
        f.tint(trail, out, t, ["#241e28", "#3e343c", "#564a4e", "#6c5e5e", "#867674", "#a49490"])
        # En el claro del Coloso y en la morrena el calor se asoma por las grietas.
        warm = f.soft(disc(38, 7.6, 5.4, 3.8) | box(36, 19, 45, 23), 26) + (n - .5) * .9
        f.tint((warm > .74) & (gap < 1.5) & ~blue & ~rock, out, 1 + (warm - .74) * 9, ["#5a2024", "#8c2c28", "#c44a28", "#ec7a30", "#f9ac3c", "#ffd880"])
        f.tint(blue, out, (lum - 60) / 24 + 1 + (wet < 12) * .8, ["#3a4450", "#566470", "#74848a", "#94a4a4", "#b8c4be", "#dce2d8"])
    out[low] *= np.array([.95, .97, 1.0]) if well else np.array([.92, .9, .95])
    out *= 1 - foot[..., None] * (np.array([.9, .72, .42]) if well else np.array([1, .95, .75]))
    c = np.asarray(over).astype(float)
    solid = c[..., 3] > 0
    cl = c[..., :3] @ np.array([.3, .59, .11])
    vine = (c[..., 1] > c[..., 0] + 6) & rock
    wood = solid & (c[..., 0] > 165) & (c[..., 1] > 110) & (c[..., 0] > c[..., 2] + 40)
    steps = np.kron(np.array([[(x, y) in g.LADDERS for x in range(W)] for y in range(H)]), np.ones((T, T))) > 0
    f.tint(solid & rock & ~(wood & steps) & ~steps, c[..., :3], (cl - 34) / 21 + (vine * .5), SLATE if well else ["#1c1a24", "#322e38", "#48424c", "#605860", "#7a7074", "#9a908e"])
    lip = solid & ~rock & ~steps
    f.tint(lip, c[..., :3], (cl - 55) / 24 + (1.4 if well else 0), SNOW if well else ["#2a2226", "#44382f", "#5e4e3c", "#7a684c", "#988460", "#b8a47c"])
    out[solid] = c[solid][:, :3]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def facet(p, pts, pal, tone=3.0, mid=None, light=1.5, cracks=0, seed=0):
    """Bloque tallado: un polígono partido en caras planas alrededor de un punto. Cada cara recibe la luz según hacia dónde mira."""
    pts = [(float(x), float(y)) for x, y in pts]
    if sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(pts, pts[1:] + pts[:1])) < 0:
        pts = pts[::-1]
    cx, cy = mid or (sum(q[0] for q in pts) / len(pts) - 1.5, sum(q[1] for q in pts) / len(pts) - 2)
    whole, faces = np.zeros((p.h, p.w), bool), []
    for (ax, ay), (bx, by) in zip(pts, pts[1:] + pts[:1]):
        side = lambda x0, y0, x1, y1: (x1 - x0) * (p.y - y0) - (y1 - y0) * (p.x - x0)
        m = (side(ax, ay, bx, by) >= -.5) & (side(bx, by, cx, cy) >= -.5) & (side(cx, cy, ax, ay) >= -.5)
        nx, ny = (by - ay), -(bx - ax)
        k = math.hypot(nx, ny) or 1
        faces.append((m, tone + (-.55 * nx - .83 * ny) / k * light))
        whole |= m
    p.edge(whole, pal[0])
    for m, t in faces:
        p.ink(m, pal[int(np.clip(round(t), 1, 5))])
    for (ax, ay), (_, t) in zip(pts, faces):  # Arista viva entre caras.
        if t >= tone:
            k = max(2, int(math.hypot(ax - cx, ay - cy)))
            p.dots([(ax + (cx - ax) * i / k, ay + (cy - ay) * i / k) for i in range(2, k)], pal[min(5, int(round(t)) + 1)])
    rnd = random.Random(seed)
    for _ in range(cracks):
        a = rnd.uniform(0, 360); x, y = cx + rnd.uniform(-4, 4), cy + rnd.uniform(-4, 4)
        for i in range(rnd.randrange(4, 9)):
            p.dots([(x, y)], pal[1]); x += math.cos(math.radians(a)) * 1.4; y += math.sin(math.radians(a)) * 1.4; a += rnd.uniform(-35, 35)
    return whole


def cap(p, x, y, r, tall=4, seed=0):
    """Nieve posada: arriba redonda, abajo con goterones."""
    u = (p.x - x) / r
    top = -tall * np.sqrt(np.clip(1 - u ** 2, 0, 1))
    base = 1.6 + 1.4 * np.sin(p.x * .55 + seed) + .8 * np.sin(p.x * 1.3 + seed * 2)
    m = (np.abs(u) <= 1) & (p.y - y >= top) & (p.y - y <= base)
    p.edge(m, SNOW[0]); p.ink(m, SNOW[4]); p.ink(m & (p.y - y > base - 2), SNOW[2]); p.ink(m & (p.y - y < top + 1.5) & (u < .3), SNOW[5])


def spear(p, x, y, ang, n, wide, pal, bend=0.0, seed=0):
    pts, a = [(x, y)], ang
    for _ in range(3):
        pts.append(reach(*pts[-1], a, n / 3)); a += bend / 2
    p.limb(pts, [wide * .6, wide, wide * .75, .4], pal, seed, False)
    p.dots([(pts[0][0] + (pts[2][0] - pts[0][0]) * t, pts[0][1] + (pts[2][1] - pts[0][1]) * t) for t in np.linspace(.2, 1, max(3, int(n * .5)))], pal[min(5, 4 + (seed % 2))])


def frailejon(p, x, y, tall, r, well, seed, snow=False):
    """Frailejón: tronco grueso vestido con sus hojas viejas y roseta apretada de hojas anchas y peludas."""
    rnd = random.Random(seed)
    top, skirt = y - tall, SKIRT if well else DEAD
    wide = 8 if tall > 20 else 6
    p.limb([(x, y - 2), (x, top)], [wide - 1, wide + 1], skirt, seed, False)
    for j in range(int(tall // 5) + 1):  # Las hojas secas no se caen: abrigan el tronco.
        yy = y - 6 - (int(tall // 5) - j) * 5
        for s in (-2, 0, 2, -1, 1):
            spear(p, x + s * wide * .42, yy - 3, 90 - s * 7 + rnd.uniform(-4, 4), 9, 2.6, skirt, 0, 2 * (j + s))
    pal = SILVER if well else DEAD
    # Sana mira al cielo. Seca se abre y se descuelga.
    for ring, (n, k, open_, dy) in enumerate(((9, 1.0, 104, 1), (8, .9, 74, 0), (7, .78, 46, -2), (4, .58, 20, -3))):
        for i in sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2)):
            t = i / (n - 1) * 2 - 1
            a = -90 + t * open_ + rnd.uniform(-3, 3)
            tone = pal if ring < 2 or not well else pal[:1] + pal[2:] + pal[-1:]
            spear(p, x + t * 4, top + dy, a, r * k * (1 if well else .86), 4.4 if well else 3.0, tone if well else pal, t * (10 if well else 74), 2 * i + ring)
    if well:
        for i, a in enumerate((-128, -106, -74, -52)):
            if (i + seed) % 4 == 3:
                continue
            q = reach(x, top - 6, a, r * .98)
            p.limb([(x, top - 8), q], [1.3, 1.1], SILVER, i, False)
            p.disc(*q, 3.4, 3, [GOLD[0], GOLD[3], GOLD[4], GOLD[4], GOLD[5]], False)
            p.dots([q, (q[0] + 1, q[1]), (q[0], q[1] + 1), (q[0] + 1, q[1] + 1)], GOLD[1])
        if snow:
            for a in (-150, -30):
                q = reach(x, top - 2, a, r * .66); cap(p, *q, 6, 3, seed)


def tuft(p, x, y, r, pal, seed):
    for i in range(9):
        t = i / 8 * 2 - 1
        p.limb([(x + t * 3, y), (x + t * r * .5, y - r * .75), (x + t * r, y - r * (1.1 - .5 * abs(t)))], [1.2, .9, .4], pal, i + seed, False)


def make(kind, well):
    if kind.startswith("frail"):
        k = int(kind[-1])
        p = Page(88, 108, (44, 98))
        for x, y, tall, r in (((0, 0, 40, 27),), ((-15, -3, 24, 21), (14, 0, 44, 23)), ((0, 0, 24, 25),), ((0, 0, 7, 21),))[k]:
            frailejon(p, x, y, tall, r, well, k * 3 + int(x) % 5, k == 0 or k == 2)
        return p.image()
    if kind == "crag":
        p = Page(96, 84, (48, 72))
        pal = SLATE if well else ASH
        facet(p, [(-36, 4), (-32, -20), (-16, -34), (-2, -26), (2, 5)], pal, 2.7, cracks=2, seed=3)
        facet(p, [(-10, 6), (-8, -30), (6, -50), (22, -38), (28, 4)], pal, 3.0, (4, -26), cracks=3, seed=1)
        facet(p, [(18, 7), (20, -12), (32, -20), (40, -6), (38, 6)], pal, 2.7, seed=2)
        if well:
            cap(p, 7, -46, 13, 6, 1); cap(p, -20, -29, 13, 5, 2); cap(p, 31, -16, 9, 4, 3)
        else:
            for q in ([(4, -44), (1, -36), (4, -28), (0, -18), (2, -8)], [(4, -28), (12, -22), (14, -12)], [(-20, -26), (-23, -16), (-19, -8)]):
                for (ax, ay), (bx, by) in zip(q, q[1:]):
                    s = [(ax + (bx - ax) * t, ay + (by - ay) * t) for t in np.linspace(0, 1, 12)]
                    p.dots([(x + 1, y) for x, y in s], FIRE[1]); p.dots(s, FIRE[3])
        return p.image()
    if kind.startswith("serac"):  # Lo que queda del glaciar, o su pared entera.
        k = int(kind[-1])
        p = Page(136, 128, (68, 116))
        pal = ICE if well else MURK
        s = 1 if well else (.42, .34, .5)[k]
        q = lambda pts: [(x * (1 if well else .92), y * s if y < 0 else y) for x, y in pts]
        towers = (([(-58, 3), (-56, -58), (-40, -80), (-20, -62), (-16, 4)], [(8, 4), (14, -62), (34, -86), (56, -56), (60, 3)], [(-30, 7), (-26, -72), (-4, -106), (18, -78), (24, 7)]),
                  ([(-60, 3), (-50, -44), (-34, -56), (-16, -40), (-12, 4)], [(-24, 6), (-20, -80), (2, -98), (24, -70), (26, 6)], [(16, 5), (24, -40), (42, -62), (58, -36), (60, 4)]),
                  ([(-58, 4), (-54, -72), (-36, -92), (-18, -66), (-16, 5)], [(-26, 6), (-18, -52), (2, -70), (22, -50), (24, 6)], [(14, 5), (18, -78), (38, -100), (56, -68), (60, 4)]))[k]
        for i, t in enumerate(towers):
            facet(p, q(t), pal, 3.1 if i == 2 else 2.7, light=1.6, cracks=3 if well else 5, seed=i + k * 5)
            x, y = min(q(t), key=lambda c: c[1])
            if well:
                cap(p, x, y + 5, 14, 7, i + k)
                p.dots([(x - 9 + d // 5, y + 26 + d) for d in range(0, 22)], ICE[5])
            else:
                p.ink((np.abs(p.x - x) < 12) & (np.abs(p.y - y * .4) < 2.2) & (p.px[..., 3] > 0) & ((p.x * 3 + p.y * 5) % 7 > 2), ASH[2])
                p.dots([(x + 6, y * .3 + d) for d in range(0, 9)], "#dce8e8")
        if not well:  # Charco de lo que se derritió.
            m = np.hypot(p.x / 50, (p.y - 7) / 3.6) < 1
            p.ink(m & (p.px[..., 3] == 0), "#74848a"); p.ink(m & (np.abs(p.y - 7) < 1) & (p.x % 13 < 6), "#b8c4be")
        return p.image()
    if kind == "refuge":  # Casa de piedra con techo de paja.
        p = Page(140, 128, (70, 116))
        stone = SLATE if well else ["#221e28", "#4a444c", "#68606a", "#888084", "#aaa2a0", "#ccc4bc"]
        m = (np.abs(p.x) < 48) & (p.y > -44) & (p.y <= 0)
        p.edge(m, stone[0])
        r = np.floor((p.y + 44) / 9)
        cell = np.floor((p.x + r * 7) / 13)
        t = 3 - p.x / 48 + ((cell * 7 + r * 3) % 5 - 2) * .35 - ((p.y + 44) % 9 < 1) * 2.4 - ((p.x + r * 7) % 13 < 1) * 2.4
        p.px[m] = np.array([(*rgb(c), 255) for c in stone], np.uint8)[np.clip(np.rint(t), 0, 5).astype(int)[m]]
        door = (np.abs(p.x) < 9) & (p.y > -32) & (p.y <= 0)
        p.edge(door, BARK[0]); p.ink(door, "#c0443c" if well else BARK[2]); p.ink(door & (np.abs(p.x) % 6 < 1), BARK[1])
        for x in (-30, 30):
            q = (np.abs(p.x - x) < 7) & (p.y > -32) & (p.y < -17)
            p.edge(q, BARK[0]); p.ink(q, "#ffd878" if well else "#f0a848"); p.ink(q & ((np.abs(p.x - x) < 1) | (np.abs(p.y + 24) < 1)), BARK[2])
        t = (p.y + 92) / 54
        roof = (t >= 0) & (t <= 1) & (np.abs(p.x) < 30 + t * 32) & (p.y < -38 + 2 * np.sin(p.x * .7))
        straw = f.STRAW if well else DEAD
        p.edge(roof, straw[0])
        k = 3.5 - (t * 5 % 1) * 1.5 - p.x / 70 + np.sin(p.x * 1.9 + np.floor(t * 5) * 2) * .6
        p.px[roof] = np.array([(*rgb(c), 255) for c in straw], np.uint8)[np.clip(np.rint(k), 1, 5).astype(int)[roof]]
        wall(p, 22, 34, -102, -78, stone, 99)
        if well:
            u = p.x / (34 + t * 24)
            m = roof & (t < .5 + .1 * np.sin(p.x * .4) + .05 * np.sin(p.x * 1.1))
            p.ink(m, SNOW[4]); p.ink(m & (u > .35), SNOW[3]); p.ink(m & (t > .42 + .1 * np.sin(p.x * .4) + .05 * np.sin(p.x * 1.1)), SNOW[2])
            cap(p, 28, -101, 8, 4, 2)
        p.limb([(-60, 0), (-60, -15)], [1.6, 1.6], BARK, 0, False)
        for i in range(3):  # Leña.
            p.disc(-58 + i * 6 - (i == 2) * 9, -4 - (i == 2) * 7, 4, 4)
        return p.image()
    if kind == "tent":  # Carpa de la Expedición Siete.
        p = Page(112, 88, (56, 76))
        can = [WOOL[0]] + (["#a83c30", "#d0583c", "#ec8048", "#fcac68", "#ffd8a0"] if well else ["#5a3438", "#7c4844", "#985c50", "#b47864", "#d0a088"])
        facet(p, [(-44, 4), (-4, -50), (10, 4)], can, 3.4, (-16, -14), 1.0)
        facet(p, [(10, 4), (-4, -50), (26, -44), (44, 2)], can, 2.3, (18, -18), .9)
        m = (p.x > -28 + (p.y + 34) * -.6) & (p.x < -6 + (p.y + 34) * .16) & (p.y > -34) & (p.y < 4)
        p.edge(m, WOOL[0]); p.ink(m, "#1c1622" if not well else "#4a2830")
        for x0, y0, x1, y1 in ((-44, 4, -52, 7), (44, 2, 52, 6)):
            p.limb([(x0, y0), (x1, y1)], [.8, .8], BARK, 0, False)
        if well:
            p.limb([(-4, -50), (-4, -64)], [1.2, 1], BARK, 0, False)
            q = (p.x > -3) & (p.x < 15) & (np.abs(p.y + 60 - 1.5 * np.sin(p.x * .5)) < 4)
            p.edge(q, INK); p.ink(q, GOLD[3]); cap(p, 10, -44, 13, 4, 3)
        else:  # Rota por el viento.
            q = np.hypot((p.x - 22) / 9, (p.y + 22) / 11) < 1 + .3 * np.sin(np.arctan2(p.y + 22, p.x - 22) * 5)
            p.ink(q, "#1c1622")
            for i in range(3):
                p.limb([(14 + i * 7, -33), (17 + i * 8, -14 + i * 3)], [1.4, .5], can, i, False)
        return p.image()
    if kind == "boiler":  # Caldera de la Compañía: derrite hielo para venderlo en botella.
        p = Page(128, 148, (64, 136))
        metal = STEEL if not well else ["#1c2a34", "#547484", "#7c9cac", "#a4c4cc", "#d0e8e8", "#ffffff"]
        for x in (-28, 24):
            p.limb([(x, 0), (x, -14)], [3, 3], metal, 0, False)
        b.tank(p, -2, -10, 66, 58, metal)
        b.tank(p, 40, 0, 26, 40, metal)
        p.limb([(-14, -66), (-14, -110), (-14, -118)], [7, 6, 8], metal, 0, False)
        p.limb([(20, -58), (38, -62), (41, -46)], [3, 3, 3], metal, 0, False)
        m = np.hypot((p.x + 6) / 15, (p.y + 26) / 12) < 1
        p.edge(m, INK)
        if well:
            p.ink(m, "#20405c"); p.leaves(-6, -24, 11, 8, .2, 3)
            cap(p, -2, -70, 24, 6, 1); cap(p, 40, -41, 13, 5, 2); cap(p, -14, -118, 9, 4, 4)
            for x, r in ((-32, 16), (52, 14)):
                tuft(p, x, 3, r, SILVER, 2)
        else:
            p.ink(m, "#3a1218"); p.flame(-6, -16, 11, 20, .3, .2, 4)
            for x in (-14, -6, 2):
                p.limb([(x, -38), (x, -15)], [.8, .8], metal, 0, False)
            q = (np.abs(p.x - 8) < 13) & (np.abs(p.y + 54) < 6)
            p.edge(q, INK); p.ink(q, "#eab020"); p.dots([(8 + d, -54 + e) for d in (-7, -6, -1, 0, 5, 6) for e in range(-2, 4)], INK)
            for x, y, n_ in ((-30, -60, 26), (22, -40, 18), (46, -34, 14)):
                p.ink((np.abs(p.x - x) < 1.4) & (p.y > y) & (p.y < y + n_) & (p.px[..., 3] > 0), f.RUST[1])
        return p.image()
    if kind == "crates":  # Hielo embotellado, o semillero de frailejones.
        p = Page(80, 64, (40, 54))
        for i, (x, y) in enumerate(((-17, 0), (17, 1), (-2, -21))):
            wall(p, x - 15, x + 15, y - 19, y, ["#241820", "#54403c", "#745a4c", "#947860", "#b4987c", "#d4bc9c"], 6)
            for k in range(4):
                if well:
                    if i != 2 or k % 2:
                        frail = (x - 10 + k * 7, y - 18)
                        for a in (-150, -120, -90, -60, -30):
                            spear(p, *frail, a, 8, 1.7, SILVER, 0, k)
                else:
                    p.limb([(x - 10 + k * 7, y - 20), (x - 10 + k * 7, y - 25)], [2.4, 1.6], ICE, k, False)
                    p.dots([(x - 10 + k * 7 + d, y - 28) for d in (0, 1)], "#cf4038")
        return p.image()
    if kind == "cairn":
        p = Page(56, 68, (28, 58))
        for i, (y, r, h_) in enumerate(((0, 17, 7), (-12, 14, 6), (-22, 10, 5), (-31, 7, 5), (-39, 4, 4))):
            x = (-1, 1, -1, 1, 0)[i]
            facet(p, [(x - r, y - 2), (x - r * .6, y - h_ * 1.7), (x + r * .5, y - h_ * 1.8), (x + r, y - 3), (x + r * .6, y + 3), (x - r * .7, y + 3)], SLATE if well else ASH[:1] + ["#4a444c", "#625a62", "#7c7478", "#9a9290", "#bcb4ac"], 3, light=1.2)
        for x0, s, pal in ((-10, -1, WOOL), (11, 1, f.TEAL if well else DEAD)):  # Cintas de quien pasó por aquí.
            p.limb([(x0 * .5, -27), (x0, -20), (x0 + s * 5, -10)], [1.6, 1.8, 1], pal, 0, False)
        if well:
            cap(p, 0, -44, 5, 3, 1)
        return p.image()
    if kind.startswith("year"):  # Placa: hasta aquí llegaba el hielo en ese año.
        p = Page(48, 52, (24, 44))
        facet(p, [(-17, 3), (-18, -20), (-9, -31), (11, -30), (18, -17), (16, 3)], SLATE if well else ["#221e28", "#565058", "#6e686e", "#88807f", "#a89f9a", "#c8c0b8"], 3, light=.8)
        m = (np.abs(p.x) < 13) & (np.abs(p.y + 13) < 6)
        p.edge(m, INK); p.ink(m, "#2c4464" if well else "#3c2c34")
        font = {"1": ("010", "110", "010", "010", "111"), "9": ("111", "101", "111", "001", "111"), "8": ("111", "101", "111", "101", "111"), "0": ("111", "101", "101", "101", "111"), "2": ("111", "001", "111", "100", "111"), "5": ("111", "100", "111", "001", "111"), "7": ("111", "001", "010", "010", "010")}
        for i, c in enumerate(kind[4:]):
            p.dots([(-10 + i * 5 + dx, -15 + dy) for dy, row in enumerate(font[c]) for dx, v in enumerate(row) if v == "1"], "#fff4d8")
        if well:
            cap(p, 1, -29, 11, 4, 5)
        return p.image()
    if kind == "canvas":  # Mantos claros, doblados.
        p = Page(64, 48, (32, 38))
        for i in range(4):
            y = -i * 6
            p.limb([(-15 + i, y - 2), (15 - i, y - 2)], [3.8, 3.8], CANVAS, i, False)
            p.dots([(d, y - 1) for d in range(-14 + i, 15 - i)], CANVAS[2])
        for x in (-7, 8):
            p.ink((np.abs(p.x - x) < 1.5) & (p.px[..., 3] > 0), WOOL[2])
        if well:
            cap(p, 0, -25, 12, 3, 2)
        return p.image()
    if kind == "mast":  # Estación del tiempo de la expedición.
        p = Page(64, 116, (32, 106))
        for x in (-11, 11):
            p.limb([(x, 0), (0, -34)], [1.4, 1.2], STEEL, 0, False)
        p.limb([(0, 2), (0, -84)], [1.7, 1.3], STEEL, 0, False)
        p.limb([(-15, -74), (15, -74)], [1, 1], STEEL, 0, False)
        for x in (-15, 15):
            p.disc(x, -77, 4, 3, [INK, "#c0443c", "#e06c44", "#e06c44", "#f49c5c"], False)
        wall(p, -8, 8, -52, -34, CANVAS, 99)
        p.dots([(d, -47 + e * 4) for d in range(-5, 6) for e in range(3)], CANVAS[1])
        for i in range(5):  # Manga de viento a rayas.
            s = 1 if well else .4
            p.limb([(2 + i * 5, -88 + i * 3 * (1 - s) * 3), (6 + i * 5, -87 + (i + 1) * 3 * (1 - s) * 3)], [4.6 - i * .5, 4.2 - i * .5], WOOL if i % 2 == 0 else CANVAS, i, False)
        if well:
            cap(p, 0, -53, 9, 3, 1)
        return p.image()
    raise ValueError(kind)


def slab(state):
    """Losa de la morrena: oscura y caliente, o tapada con un manto claro."""
    p = Page(60, 52, (30, 34))
    pts = [(-23, 1), (-20, -12), (-5, -18), (15, -16), (24, -5), (18, 9), (-4, 13)]
    facet(p, [(x, y + 3) for x, y in pts], ASH, 1.6, (0, 0), .5)
    if state == "covered":
        q = [(x * 1.04, y - 2) for x, y in pts]
        m = facet(p, q, CANVAS, 3.6, (-2, -6), .9)
        for k in (-9, 4):
            p.ink(m & (np.abs(p.x - k - (p.y + 4) * .3) < .7), CANVAS[2])
        for x, y in ((-20, 0), (16, 6), (21, -6), (-16, -13)):
            facet(p, [(x - 4, y + 1), (x - 2, y - 4), (x + 3, y - 4), (x + 4, y + 1)], SLATE, 3)
    elif state == "cool":
        m = facet(p, pts, SLATE, 3.0, (-2, -4), 1.0, 2, 4)
        p.ink(m & (np.hypot((p.x + 4) / 15, (p.y + 7) / 6) < 1 + .15 * np.sin(p.x)), SNOW[3])
        p.ink(m & (np.hypot((p.x + 6) / 11, (p.y + 9) / 4) < 1), SNOW[4])
    else:
        m = facet(p, pts, ASH, 2.4, (-2, -4), 1.0)
        for q in ([(-18, -4), (-9, -7), (-2, -3), (7, -7), (20, -5)], [(-2, -3), (-5, 4), (0, 10)], [(7, -7), (10, 2), (17, 5)]):
            for (ax, ay), (bx, by) in zip(q, q[1:]):
                s = [(ax + (bx - ax) * t, ay + (by - ay) * t) for t in np.linspace(0, 1, 14)]
                p.dots([(x, y + 1) for x, y in s], FIRE[1]); p.dots(s, FIRE[3])
        p.dots([(-2, -3), (-1, -3), (7, -7), (8, -7)], FIRE[4])
    return p.image()


SOLID = {"crag": 32, "serac0": 52, "serac1": 52, "serac2": 52, "tent": 36, "boiler": 40, "crates": 24, "cairn": 14, "year1985": 13, "year2000": 13, "year2019": 13, "canvas": 14, "mast": 8, "frail0": 9, "frail1": 18, "frail2": 9, "frail3": 7}
YARD = [("canvas", 34.4, 20.3), ("tent", 4.2, 12.9), ("mast", 8.4, 12.6), ("crates", 8.6, 15.9), ("boiler", 24.6, 20.0), ("crates", 27.8, 20.8), ("crates", 22.4, 16.2),
        ("cairn", 12.2, 30.2), ("cairn", 30.6, 16.6), ("cairn", 35.2, 31.0), ("year1985", 8.0, 30.2), ("year2000", 11.8, 19.6), ("year2019", 34.6, 12.4),
        ("serac0", 29.6, 2.6), ("serac1", 33.6, 1.9), ("serac2", 37.6, 1.7), ("serac0", 41.8, 1.9), ("serac1", 45.8, 2.5), ("serac2", 49.0, 3.8), ("serac1", 25.4, 3.2), ("serac2", 22.2, 2.2), ("serac0", 11.6, 2.4), ("serac1", 7.4, 2.0), ("serac2", 3.0, 2.6),
        ("crag", 47.6, 9.6), ("crag", 47.4, 12.6), ("crag", 28.6, 7.6), ("crag", 28.2, 11.4), ("crag", 13.0, 13.2), ("crag", 22.6, 13.6), ("crag", 27.6, 23.4), ("crag", 48.2, 21.0), ("crag", 48.0, 24.4), ("crag", 32.4, 22.0), ("crag", 2.4, 22.4), ("crag", 6.6, 24.4), ("crag", 13.4, 22.6), ("crag", 21.4, 23.6), ("crag", 28.6, 32.4), ("crag", 45.4, 30.6)]


def place(rnd):
    out, used = [], []
    noise_at = noise((H, W), 5, 77)  # El pajonal crece en manchas, no regado parejo.
    room = g.clearing()
    for k, x, y in YARD:
        out.append({"k": k, "x": int(x * T), "y": int(y * T), "r": SOLID[k]})
        used.append((x * T, y * T, {"serac": 70, "crag": 54, "refug": 70, "boile": 60, "tent": 52}.get(k[:5], 34)))
    taken = g.WATER | set(g.FACES) | g.DIRT | g.LADDERS
    free = lambda x, y: 0 <= x < W and (x, min(y, H - 1)) not in taken
    clear = lambda x, y, a, tall: not any((i, j) in room for i in range(int(x - a) // 16, int(x + a) // 16 + 1) for j in range(int(y - tall) // 16, int(y + 4) // 16 + 1))

    def add(kind, x, y, r, gap):
        if all((x - a) ** 2 + ((y - c) * 1.25) ** 2 >= (gap + q) ** 2 / 4 * 1.0 for a, c, q in used):
            out.append({"k": kind, "x": int(x), "y": int(y), "r": r}); used.append((x, y, gap)); return True
    # Los frailejones crecen en corrillos y se van acabando hacia arriba.
    for _ in range(9000):
        x, y = rnd.uniform(6, W * T - 6), rnd.uniform(16, H * T + 34)
        c = (int(x // T), int(y // T))
        level = 0 if y / T > edge1(c[0]) + 2 else 1 if y / T > edge2(c[0]) + 3 else 2
        if rnd.random() > (1, .22, .02)[level] or not all(free(int((x + d) // T), int(min(H * T - 1, y + e) // T)) for d in (-14, 0, 14) for e in (-10, 2)):
            continue
        k = rnd.choices((0, 1, 2, 3), (4, 3, 3, 1))[0]
        if clear(x, y, 26, (76, 76, 56, 34)[k]):
            add(f"frail{k}", x, y, SOLID[f"frail{k}"], (52, 62, 48, 38)[k])
    for _ in range(3000):
        x, y = rnd.uniform(8, W * T - 8), rnd.uniform(20, H * T - 4)
        c = (int(x // T), int(y // T))
        if not free(*c) or not free(c[0], int((y - 14) // T)):
            continue
        near = any((c[0] + p, c[1] + q) in g.DIRT | g.LADDERS | g.WATER for p in (-1, 0, 1) for q in (-1, 0, 1))
        hot = any(abs(x / T - a) < 1.4 and abs(y / T - e) < 1.3 for a, e in SLABS)
        roll = rnd.random()
        if hot:
            continue
        if roll < .5 and (y / T > edge1(c[0]) + 2 or noise_at[c[1]][c[0]] > .56):
            add(f"tuft{rnd.randrange(3)}", x, y, 0, 26)
        elif roll < .68 and not near:
            add(f"stone{rnd.randrange(2)}", x, y, 10, 50)
    return out


def small(kind, well):
    k = int(kind[-1])
    if kind.startswith("tuft"):
        p = Page(32, 32, (16, 28))
        tuft(p, 0, 0, (11, 8, 13)[k], (["#3a3424", "#7a6a34", "#a08c44", "#c4ac5c", "#e0cc80", "#f8ecb4"] if well else DEAD), k)
        if well and k == 1:
            for x, y in ((-5, -10), (4, -12), (0, -7)):
                p.dots([(x + a, y + c) for a in (0, 1) for c in (0, 1)], "#c878d8")
        return p.image()
    p = Page(40, 36, (20, 30))
    pal = SLATE if well else ASH
    facet(p, [(-13, 3), (-12, -8), (-3, -15 - k * 3), (8, -12), (13, 2)], pal, 3, seed=k, cracks=1)
    if k:
        facet(p, [(4, 5), (6, -4), (13, -6), (17, 4)], pal, 2.7)
    if well:
        cap(p, -2, -11 - k * 3, 8, 3, k)
    return p.image()


def save(job):
    name, frame = job
    terrain(frame, name == "well").save(g.OUT / f"peak_{name}_{frame}.png")


def main():
    with ProcessPoolExecutor(4) as pool:
        list(pool.map(save, [(n, k) for n in ("well", "sick") for k in (0, 1)]))
    for name in ("well", "sick"):
        for kind in SOLID:
            make(kind, name == "well").save(g.OUT / f"{kind}_{name}.png")
        for kind in ("tuft0", "tuft1", "tuft2", "stone0", "stone1"):
            small(kind, name == "well").save(g.OUT / f"{kind}_{name}.png")
    for state in ("hot", "covered", "cool"):
        slab(state).save(g.OUT / f"slab_{state}.png")
    import gen_living_ways as ways
    props = ways.settle("peak", place(random.Random(12)))
    b.W, b.H, b.TALL = W, H, ("frail0", "frail1", "frail2", "serac0", "serac1", "serac2", "refuge", "refuge2", "boiler", "tent")
    rows = ["".join("L" if (x, y) in g.LADDERS else "B" if 15 <= x < 20 and y in (17, 18) else "F" if (x, y) in g.FACES
                    else "W" if (x, y) in g.WATER else "2" if (x, y) in g.M2 else "1" if (x, y) in g.M1 else "0" for x in range(W)) for y in range(H)]
    data = {"w": W, "h": H, "tile": T, "cells": rows, "falls": [[16, 6, 3], [16, 25, 2]], "bridge": g.BRIDGE, "cave": g.CAVE, "crypt": g.HOLLOW,
            "slabs": [[int(x * T), int(y * T)] for x, y in SLABS], "props": sorted(props, key=lambda p: p["y"])}
    data["canopy"] = b.canopies(data["props"])
    (g.ROOT / "data/world/living_peak.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(props), "adornos,", sum(p["k"].startswith("frail") for p in props), "frailejones")


if __name__ == "__main__":
    main()
