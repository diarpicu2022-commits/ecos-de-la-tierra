"""La Cripta de la Avaricia: la bóveda donde la Compañía guardó lo que les quitó a las cinco tierras.

Escribe assets/world/living/crypt_{sick,well}_{0,1}.png, sus muebles y data/world/living_crypt.json.
Cada cámara conserva el suelo de su tierra. Las paredes son cajones de caudales y, al sanar, cajones de semillero.
"""
import json
import math
import random
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image, ImageDraw
from gen_living_monster import FIRE, LEAF, OUT, ROOT, Page, rgb, reach
from gen_living_peak import facet

T, W, H = 32, 48, 42
GOLD = ["#2a1420", "#6e3c28", "#a8662c", "#d89a3c", "#f6cc62", "#fff2b4"]
NIGHT = ["#0e0a18", "#1c1630", "#2a2244", "#3a305a", "#4e4274", "#6a5c92"]
STONE = ["#141020", "#2c2640", "#423a58", "#5a5072", "#766c8e", "#9a92ae"]
PALE = ["#3c3428", "#7c7058", "#a49876", "#c8be98", "#e6deba", "#fbf6dc"]
ROOMS = {"arena": (13, 5, 33, 14), "door": (22, 15, 24, 18), "hub": (14, 19, 32, 27), "wood": (2, 17, 11, 23), "hw": (12, 21, 13, 22),
         "sea": (35, 17, 45, 23), "he": (33, 21, 34, 22), "ice": (2, 6, 10, 12), "hn": (5, 13, 6, 16), "desk": (36, 6, 44, 12), "hd": (40, 13, 41, 16),
         "hs": (22, 28, 24, 30), "hall": (15, 31, 31, 36), "oil": (2, 29, 11, 35), "ho": (12, 32, 14, 33), "seed": (35, 29, 45, 35), "hg": (32, 32, 34, 33), "gate": (22, 37, 24, 39)}
FLOOR = {(x, y) for a, b, c, d in ROOMS.values() for x in range(a, c + 1) for y in range(b, d + 1)}
for a, b, c, d in (ROOMS[k] for k in ("arena", "hub", "wood", "sea", "ice", "desk", "hall", "oil", "seed")):  # Esquinas matadas: ninguna sala es una caja.
    FLOOR -= {(a, b), (c, b), (a, d), (c, d)}
FLOOR |= {(13, 5), (33, 5)}
FLOOR -= {(13, 5), (33, 5), (14, 5), (32, 5), (13, 6), (33, 6), (13, 13), (33, 13), (14, 14), (32, 14)}
LAND = {"wood": ["#24141c", "#4c2c28", "#6e4230", "#8e5a3a", "#ae764a", "#cf9a62"], "oil": ["#0e0c16", "#22202e", "#34323f", "#484654", "#605e6c", "#86838e"],
        "sea": ["#1a2036", "#5c5a68", "#84786e", "#a8957c", "#c8b490", "#e6d6b0"], "seed": ["#22121a", "#442824", "#603a2c", "#7c5038", "#9a6a48", "#ba8a5e"],
        "ice": ["#16264a", "#2a4c7c", "#3e6c9c", "#5c92b8", "#8cbcd4", "#cbe8f0"]}


def paint(out, mask, tone, pal):
    out[mask] = np.array([rgb(q) for q in pal], float)[np.clip(np.rint(tone), 0, 5).astype(int)[mask]]


def box(k, grow=0):
    a, b, c, d = ROOMS[k]
    yy, xx = np.mgrid[0:H * T, 0:W * T]
    return (xx >= a * T - grow) & (xx < (c + 1) * T + grow) & (yy >= b * T - grow) & (yy < (d + 1) * T + grow)


def terrain(frame, well):
    yy, xx = np.mgrid[0:H * T, 0:W * T]
    rnd = np.random.default_rng(5)
    grain = rnd.random((H * T // 2, W * T // 2)).repeat(2, 0).repeat(2, 1)
    big = np.sin(xx * .013 + 1) + np.sin(yy * .017 + xx * .006) + np.sin((xx - yy) * .009 + 2)
    out = np.zeros((H * T, W * T, 3))
    out[:] = rgb("#0a0712")
    floor = np.kron(np.array([[(x, y) in FLOOR for x in range(W)] for y in range(H)]), np.ones((T, T))) > 0
    # Losa grande y pulida, con filete de oro en la junta. Se gastó por donde más se pasó.
    u, v = xx % 64, (yy + (xx // 64 % 2) * 0) % 64
    seam = (u < 2) | (v < 2)
    lit = (u >= 2) & (u < 5) | (v >= 2) & (v < 4)
    dark = (u > 60) | (v > 61)
    slab = (np.sin((xx // 64) * 12.9 + (yy // 64) * 78.2) * 43758.5) % 1
    base = 2.0 + big * .22 + (slab - .5) * .9 + lit * .9 - dark * .9 + (grain > .975) * .9 - (grain < .02) * .9 + ((xx + yy) % 128 < 7) * .5
    paint(out, floor, base + (.9 if well else 0), PALE if well else NIGHT)
    paint(out, floor & seam, 2.2 + big * .4 + (grain > .7) * .8 + (.8 if well else 0), GOLD)
    # Cada cámara trajo su suelo.
    e = lambda k: box(k, -6) & floor
    m = e("wood")
    row = (yy // 12) % 97
    joint = (xx + row * 53) % 86 < 2
    paint(out, m, 2.7 + np.sin(xx * .05 + row * 2.1 + np.sin(xx * .11 + row)) * .7 - ((yy % 12) < 1) * 2.2 - joint * 1.8 + ((yy % 12) == 1) * .8 + (.7 if well else 0), LAND["wood"])
    m = e("oil")
    a, b = xx % 48, yy % 48
    rivet = ((a - 5) ** 2 + (b - 5) ** 2 < 5) | ((a - 43) ** 2 + (b - 43) ** 2 < 5)
    paint(out, m, 2.4 + big * .3 - ((a < 2) | (b < 2)) * 1.6 + ((a == 2) | (b == 2)) * 1.2 + rivet * 1.8 + (((xx - yy) % 16) < 2) * .3 + (.6 if well else 0), LAND["oil"])
    if not well:
        for k, (cx, cy) in enumerate(((4.4, 31), (9.2, 33.4), (7.2, 30.2))):
            r = np.hypot((xx - cx * T) / 40, (yy - cy * T) / 19) + .13 * np.sin(np.arctan2(yy - cy * T, xx - cx * T) * 5 + k)
            out[m & (r < 1)] = rgb("#0c0912")
            for q, col in ((.82, "#8a5ad0"), (.68, "#d2508c"), (.54, "#e6d25a"), (.40, "#4fc0a8")):
                out[m & (np.abs(r - q) < .025) & (np.sin(xx * .2 + yy * .1) > -.2)] = rgb(col)
    m = e("sea")
    wave = np.sin(xx * .07 + np.sin(yy * .05) * 2) + np.sin(yy * .22 + np.sin(xx * .03) * 3)
    paint(out, m, 3.1 + wave * .55 + (grain > .96) - (grain < .03) + (.7 if well else 0), LAND["sea"])
    m = e("seed")
    fur = np.sin(yy * (2 * np.pi / 16) + np.sin(xx * .04) * .8)
    paint(out, m, 2.5 + fur * 1.1 + (grain - .5) * 1.6 + (.6 if well else 0), LAND["seed"])
    m = e("ice")
    d2 = (xx + yy) % 150
    paint(out, m, 2.5 + big * .4 + ((d2 < 9) | ((d2 > 15) & (d2 < 18))) * 1.2 + (((xx * 3 + yy * 5) % 8) < 3) * .3 + (.8 if well else 0), LAND["ice"])
    for k in ("wood", "oil", "sea", "seed", "ice"):  # Marco de bronce, para que el cambio de suelo se vea hecho a propósito.
        a = box(k, -6) & floor
        ring = a & ~(box(k, -10))
        paint(out, ring, 2.6 + ((xx + yy) % 24 < 3) * 1.4, GOLD)
    # Mosaico de la rotonda: cinco gajos, uno por tierra, que miran al centro.
    cx, cy = 23.5 * T, 23.5 * T
    r = np.hypot(xx - cx, (yy - cy) / .72)
    ang = np.arctan2((yy - cy) / .72, xx - cx)
    for k, name in enumerate(("ice", "sea", "seed", "oil", "wood")):
        c0 = -math.pi / 2 + k * math.tau / 5 - math.pi / 5
        a = (ang - c0) % math.tau
        w = (a < math.tau / 5) & (r > 50) & (r < 142)
        edge = (a * r < 3) | ((math.tau / 5 - a) * r < 3)
        paint(out, w & floor, 2.4 + (((r / 15).astype(int) + (a * 7).astype(int)) % 2) * .8 + (grain - .5) * .8 + (.8 if well else 0), LAND[name])
        paint(out, w & floor & edge, 3 + (grain > .6), GOLD)
    for q, t in ((50, 5), (142, 6), (150, 2), (34, 2)):
        paint(out, (np.abs(r - q) < t / 2) & floor, 3 + np.sin(ang * 40) * .8, GOLD)
    paint(out, (r < 33) & floor, 1.5 + (r < 24) * .6 + (((ang * 5 / math.tau * 2).astype(int)) % 2) * .7 + (1.6 if well else 0), PALE if well else NIGHT)
    # Salón del trono: rayos de oro que tiran hacia el centro.
    cx, cy = 23.5 * T, 9.8 * T
    r = np.hypot(xx - cx, (yy - cy) / .6)
    ang = np.arctan2((yy - cy) / .6, xx - cx)
    ray = np.abs(((ang * 20 / math.tau) % 1) - .5) * r
    a = box("arena") & floor
    paint(out, a & (ray < 3.2) & (r > 70) & (r < 300), 2.2 + (grain > .5) * .9 + (.6 if well else 0), GOLD)
    paint(out, a & (np.abs(r - 70) < 3), np.full(r.shape, 3.2), GOLD)
    paint(out, a & (np.abs(r - 200) < 2), np.full(r.shape, 2.6), GOLD)
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")
    walls(img, well)
    # Sombra bajo cada muro y alrededor de la sala.
    a = np.asarray(img).astype(float)
    depth = np.full((H * T, W * T), 99.0)
    for x, y in FLOOR:
        if (x, y - 1) not in FLOOR:
            depth[y * T:y * T + 30, x * T:(x + 1) * T] = np.minimum(depth[y * T:y * T + 30, x * T:(x + 1) * T], np.arange(30)[:, None])
        for dx, sl in ((-1, slice(0, 12)), (1, slice(20, 32))):
            if (x + dx, y) not in FLOOR:
                q = np.arange(12) if dx < 0 else np.arange(12)[::-1]
                depth[y * T:(y + 1) * T, x * T + sl.start:x * T + sl.stop] = np.minimum(depth[y * T:(y + 1) * T, x * T + sl.start:x * T + sl.stop], q[None, :] * 2 + 8)
    k = np.clip(1 - depth / 30, 0, 1)[..., None] * (.35 if well else .6)
    a[..., :3] = a[..., :3] * (1 - k) + np.array([18, 10, 40]) * k
    img = Image.fromarray(a.astype(np.uint8), "RGBA")
    if well:
        grow(img, frame)
    return img.convert("RGB")


def walls(img, well):
    """Dos filas de cajones de caudales con tirador y rótulo. Unos quedaron forzados."""
    rnd = random.Random(8)
    d = ImageDraw.Draw(img)
    body, edge, face = ("#3a2c3a", "#1a1220", ["#5c4438", "#6e5240", "#4e3a34"]) if not well else ("#6a4e40", "#2c1a20", ["#a27a52", "#b98e60", "#8e6846"])
    for x, y in sorted(FLOOR):
        if (x, y - 1) in FLOOR:
            continue
        x0, y0 = x * T, (y - 2) * T
        d.rectangle((x0, y0, x0 + 31, y0 + 63), fill=body)
        for j in range(3):
            for i in range(2):
                a, b = x0 + i * 16, y0 + 8 + j * 16
                q = rnd.choice(face)
                d.rectangle((a, b, a + 15, b + 15), fill=edge)
                d.rectangle((a + 1, b + 1, a + 14, b + 13), fill=q)
                d.line((a + 1, b + 1, a + 14, b + 1), fill="#d8a868" if well else "#8a6850")
                d.line((a + 1, b + 13, a + 14, b + 13), fill="#3a2428")
                k = rnd.random()
                if k < .16:  # Cajón abierto.
                    d.rectangle((a + 2, b + 3, a + 13, b + 11), fill="#0e0914")
                    if well:
                        for _ in range(7):
                            p, r = a + rnd.randrange(2, 13), b + rnd.randrange(0, 9)
                            d.rectangle((p, r, p + 2, r + 2), fill=rnd.choice(LEAF[2:]))
                        d.point((a + 7, b), fill="#ffb8c8")
                    else:
                        for _ in range(5):
                            p = a + rnd.randrange(3, 12)
                            d.rectangle((p, b + 9, p + 1, b + 11), fill=rnd.choice(GOLD[2:5]))
                    d.rectangle((a + 1, b + 11, a + 14, b + 14), fill=q)
                    d.line((a + 1, b + 11, a + 14, b + 11), fill="#d8a868")
                else:
                    d.rectangle((a + 4, b + 3, a + 11, b + 6), fill="#e6deba" if well else "#b8a47c")
                    d.line((a + 5, b + 5, a + 5 + rnd.randrange(2, 6), b + 5), fill="#4a3428")
                    d.rectangle((a + 6, b + 9, a + 9, b + 10), fill=GOLD[4])
                    d.line((a + 6, b + 11, a + 9, b + 11), fill=GOLD[1])
        d.rectangle((x0, y0, x0 + 31, y0 + 7), fill=GOLD[2])
        d.line((x0, y0, x0 + 31, y0), fill=GOLD[4])
        d.line((x0, y0 + 6, x0 + 31, y0 + 6), fill=GOLD[0])
        for i in range(0, 32, 8):
            d.rectangle((x0 + i + 2, y0 + 2, x0 + i + 4, y0 + 4), fill=GOLD[4])
        d.rectangle((x0, y0 + 56, x0 + 31, y0 + 63), fill="#241a2c" if not well else "#4e3634")
        d.line((x0, y0 + 56, x0 + 31, y0 + 56), fill=GOLD[3])
        if (x - 1, y) not in FLOOR:
            d.rectangle((x0, y0, x0 + 2, y0 + 63), fill=GOLD[1])
        if (x + 1, y) not in FLOOR:
            d.rectangle((x0 + 29, y0, x0 + 31, y0 + 63), fill=GOLD[1])
    for x, y in FLOOR:  # Zócalo de bronce en los bordes que no tienen muro a la vista.
        if (x, y + 1) not in FLOOR:
            d.rectangle((x * T, y * T + 28, x * T + 31, y * T + 31), fill=GOLD[1])
            d.line((x * T, y * T + 28, x * T + 31, y * T + 28), fill=GOLD[3])
        for dx, a in ((-1, 0), (1, 29)):
            if (x + dx, y) not in FLOOR:
                d.rectangle((x * T + a, y * T, x * T + a + 2, y * T + 31), fill=GOLD[1])
                d.line((x * T + (a + 2 if dx < 0 else a), y * T, x * T + (a + 2 if dx < 0 else a), y * T + 31), fill=GOLD[3])


ROOT_PAL = ["#24161c", "#4a3228", "#6e4c36", "#927048", "#b8965e", "#dcc084"]


def grow(img, frame):
    """Cinco raíces entran desde las cámaras y se juntan en la rotonda. Por las juntas sale hierba."""
    def near(x, y, r, draw):  # Lienzo pequeño alrededor de cada tramo: pintar en el mapa entero cuesta dos minutos.
        x, y = int(x), int(y)
        q = Page(r * 2, r * 2, (r - x, r - y))
        draw(q)
        img.alpha_composite(q.image(), (x - r, y - r))
    ways = [[(6, 9), (5.6, 14), (6, 19), (10, 21.6), (14, 22), (20, 23.2)], [(41, 9), (40.6, 14), (40, 19), (36, 21.6), (32, 22), (27, 23.2)],
            [(5, 32), (10, 32.8), (15, 32.6), (21, 32), (23, 29), (23.2, 25.4)], [(42, 32), (37, 32.8), (32, 32.6), (26, 32), (24.2, 29), (23.8, 25.4)], [(23.5, 9.4), (23.2, 13), (23.8, 17), (23.5, 21.4)]]
    for i, w in enumerate(ways):
        pts = []
        for (ax, ay), (bx, by) in zip(w, w[1:]):
            for k in range(6):
                t = k / 6
                pts.append(((ax + (bx - ax) * t) * T + 7 * math.sin(len(pts) * .8 + i), (ay + (by - ay) * t) * T + 5 * math.sin(len(pts) * 1.1 + i * 2)))
        for a, b in zip(pts[::2], pts[2::2]):
            near((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 60, lambda p: p.limb([a, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), b], [6, 5, 6], ROOT_PAL, i))
        rnd = random.Random(i)
        for x, y in pts[3::4]:
            a = rnd.uniform(0, 360)
            leaves = [(reach(x, y, rnd.uniform(0, 360), rnd.uniform(6, 16)), LEAF[rnd.choice((3, 4, 5))]) for _ in range(5)]

            def twig(p):
                p.limb([(x, y), reach(x, y, a, 12), reach(x, y, a + 30, 24)], [3, 2, .6], ROOT_PAL, i, False)
                for q, tone in leaves:
                    p.disc(*q, 3.4, 2.6, [LEAF[0], LEAF[2], LEAF[3], tone], False)
            near(x, y, 40, twig)
    d = ImageDraw.Draw(img)
    rnd = random.Random(3)
    for _ in range(420):
        x, y = rnd.choice(sorted(FLOOR))
        a, b = x * T + rnd.randrange(4, 28), y * T + rnd.randrange(8, 28)
        for i in range(-2, 3):
            d.line((a + i, b, a + i * 2 + (frame if i % 2 else 0), b - 5 - rnd.randrange(3) + abs(i)), fill=rnd.choice(LEAF[2:5]))
        if rnd.random() < .3:
            d.rectangle((a - 1, b - 8, a + 1, b - 6), fill=rnd.choice(["#ffb8c8", "#ffe588", "#ffffff"]))


# --- Muebles -------------------------------------------------------------------

def coin(p, x, y, pal=GOLD):
    p.dots([(x + i, y + j) for i in (-2, -1, 0, 1, 2) for j in (-1, 0, 1) if abs(i) + abs(j) < 3], pal[3])
    p.dots([(x - 1, y - 1), (x, y - 1)], pal[5])
    p.dots([(x + i, y + 2) for i in (-1, 0, 1)] + [(x + 2, y + 1), (x - 2, y + 1)], pal[1])


def hoard(w, tall, seed, well):
    p = Page(w, tall + 26, (w // 2, tall + 18))
    rnd = random.Random(seed)
    r = w / 2 - 4
    top = -tall * np.clip(1 - (p.x / r) ** 2, 0, 1) ** .8 + 2 * np.sin(p.x * .5 + seed)
    m = (np.abs(p.x) < r) & (p.y > top) & (p.y < 3 + 2 * np.sqrt(np.clip(1 - (p.x / r) ** 2, 0, 1)))
    p.edge(m, GOLD[0]); p.ink(m, GOLD[2]); p.ink(m & (p.x + p.y * .5 > r * .3), GOLD[1])
    for _ in range(int(w * tall / 20)):
        x = rnd.uniform(-r + 4, r - 4)
        y = rnd.uniform(-tall * (1 - (x / r) ** 2) ** .8 + 3, 2)
        coin(p, round(x), round(y))
    if well:  # Lo que era montón ahora sirve de matera.
        for i in range(int(w / 7)):
            x = rnd.uniform(-r + 6, r - 6)
            y = -tall * (1 - (x / r) ** 2) ** .8 + rnd.uniform(0, 10)
            for a in (-130, -100, -70, -45):
                p.limb([(x, y), reach(x, y, a + rnd.uniform(-9, 9), 11)], [1.6, .5], LEAF, 0, False)
            p.disc(x, y - 8, 3, 3, ["#5a1c2c", "#c8485c", "#f08a8c", rnd.choice(["#ffb8c8", "#ffe588", "#ffffff"])], False)
    else:
        p.limb([(-r * .4, -tall * .8), (-r * .4, -tall * .8 - 7)], [2, 5], GOLD, 0, False)  # Copa.
        p.limb([(r * .35, -tall * .7), (r * .35 + 8, -tall * .7 - 5)], [2.4, 2.4], ["#141020", "#4a2440", "#80305a", "#b84874", "#e07a98", "#ffc4d0"], 0, False)
    return p.image()


def column(well):
    p = Page(52, 124, (26, 112))
    p.ink(np.hypot(p.x / 23, (p.y - 1) / 7) <= 1, "#0c0816" if not well else "#4a4038")
    pal = STONE if not well else PALE
    p.limb([(0, -8), (0, -96)], [14, 13], pal, 0, False)
    p.ink((np.abs(p.x) < 14) & (p.y < -8) & (p.y > -96) & ((p.x + 40) % 7 < 1), pal[1])
    for y, r in ((-4, 19), (-12, 17), (-98, 17), (-106, 20)):
        facet(p, [(-r, y + 4), (-r, y - 4), (r, y - 4), (r, y + 4)], GOLD if y in (-12, -98) else pal, 3)
    if well:
        for i in range(26):
            y = -8 - i * 4
            x = 11 * math.sin(i * .5)
            p.dots([(x, y), (x, y + 1), (x + 1, y)], LEAF[2])
            if i % 2:
                p.disc(x + 3 * (-1) ** i, y, 3.4, 2.6, [LEAF[0], LEAF[2], LEAF[3], LEAF[4]], False)
    return p.image()


def lamp(well):
    p = Page(28, 72, (14, 64))
    p.ink(np.hypot(p.x / 10, (p.y - 1) / 4) <= 1, "#0c0816")
    p.limb([(0, 0), (0, -38)], [2, 1.6], GOLD, 0, False)
    p.limb([(-6, 0), (6, 0)], [2, 2], GOLD, 0, False)
    p.limb([(-7, -40), (7, -40)], [2.4, 2.4], GOLD, 0, False)
    p.flame(0, -42, 11, 17, .3, 1, 4)
    return p.image()


def baron(p, x, y, pal, k=1.0):
    """Busto del Barón Cendral: chistera, monóculo y una boca que solo sabe pedir."""
    q = lambda a, b: (x + a * k, y + b * k)
    facet(p, [q(-19, 0), q(-22, -12), q(-9, -21), q(9, -21), q(22, -12), q(19, 0)], pal, 2.6, q(-3, -10))
    p.limb([q(0, -19), q(0, -25)], [6 * k, 7 * k], pal, 0, False)
    facet(p, [q(-10, -24), q(-12, -36), q(-9, -43), q(9, -43), q(12, -36), q(10, -24), q(0, -19)], pal, 3.2, q(-2, -33))
    facet(p, [q(-10, -43), q(-10, -62), q(10, -62), q(10, -43)], pal, 2.4, q(-2, -52))
    facet(p, [q(-17, -41), q(-16, -45), q(16, -45), q(17, -41)], pal, 3.6)
    p.ink((np.abs(p.x - x) < 10 * k) & (np.abs(p.y - y + 48 * k) < 1.6 * k), GOLD[3])
    ex, ey = q(5, -36)
    p.dots([(ex + math.cos(a) * 4 * k, ey + math.sin(a) * 4 * k) for a in np.linspace(0, 6.28, 30)], GOLD[4])
    p.dots([(ex + i, ey + j) for i in (0, 1) for j in (0, 1)] + [(q(-6, -36)[0] + i, ey + j) for i in (0, 1) for j in (0, 1)], pal[0])
    p.dots([(ex, ey + 4 + i) for i in range(int(8 * k))], GOLD[3])


def statue(well):
    p = Page(60, 112, (30, 100))
    pal = STONE if not well else PALE
    p.ink(np.hypot(p.x / 26, (p.y - 1) / 7) <= 1, "#0c0816" if not well else "#4a4038")
    facet(p, [(-20, 2), (-20, -24), (20, -24), (20, 2)], pal, 2.4)
    facet(p, [(-23, -22), (-23, -28), (23, -28), (23, -22)], GOLD, 3)
    baron(p, 0, -29, pal)
    p.ink(np.hypot(p.x / 5, (p.y + 54) / 3) <= 1, FIRE[2] if not well else pal[0])
    if well:
        for a in (-150, -120, -90, -60, -30):
            q = reach(0, -90, a, 11)
            p.limb([(0, -88), q], [1.8, .5], LEAF, 0, False)
        p.disc(0, -94, 4, 4, ["#5a1c2c", "#c8485c", "#f08a8c", "#ffb8c8"], False)
    return p.image()


def desk(well):
    """El escritorio del Barón: sillón vacío, libro mayor abierto y un sello que siguió firmando solo."""
    p = Page(150, 116, (75, 100))
    p.ink(np.hypot(p.x / 66, (p.y - 2) / 11) <= 1, "#0c0816")
    red = ["#1c0c18", "#4c1830", "#782440", "#a43850", "#cc5c68", "#f09a94"]
    wood = LAND["wood"]
    facet(p, [(-24, -20), (-27, -76), (-17, -90), (17, -90), (27, -76), (24, -20)], red, 2.6, (-3, -56))
    for x, y in ((-12, -74), (0, -78), (12, -74), (-6, -62), (6, -62)):
        coin(p, x, y)
    facet(p, [(-62, 2), (-62, -26), (62, -26), (62, 2)], wood, 2.4, (-10, -10))
    facet(p, [(-68, -24), (-62, -38), (62, -38), (68, -24)], wood, 3.6, (-8, -32))
    for s in (-1, 1):
        facet(p, [(s * 24 - 16, -3), (s * 24 - 16, -20), (s * 24 + 16, -20), (s * 24 + 16, -3)], wood, 1.8)
        p.limb([(s * 24 - 3, -12), (s * 24 + 3, -12)], [1.4, 1.4], GOLD, 0, False)
    facet(p, [(-24, -30), (-21, -42), (0, -39), (21, -42), (24, -30), (0, -27)], PALE, 4, (0, -34))
    for i in range(5):
        p.dots([(x, -38 + i * 2 + abs(x) // 9) for x in range(-18, 19) if abs(x) > 2 and (x + i) % 9], "#6e5a48")
    p.limb([(38, -34), (38, -42)], [4.4, 2.4], GOLD, 0, False)
    p.disc(38, -46, 4, 4, GOLD[:1] + GOLD[2:5], False)
    p.limb([(-46, -34), (-46, -50)], [1.6, 1.4], GOLD, 0, False)
    if well:
        for a in (-140, -110, -80, -50):
            p.limb([(-46, -48), reach(-46, -48, a, 13)], [2, .6], LEAF, 0, False)
        for i in range(12):
            q = (-60 + i * 11, -26 + (i % 3) * 3)
            p.disc(*q, 4, 3, [LEAF[0], LEAF[2], LEAF[3], LEAF[4]], False)
    else:
        p.flame(-46, -50, 7, 11, .4, 2, 3)
    return p.image()


def strongbox():
    p = Page(36, 44, (18, 36))
    p.ink(np.hypot(p.x / 16, (p.y - 1) / 4) <= 1, "#141020")
    facet(p, [(-15, 1), (-15, -21), (15, -21), (15, 1)], LAND["wood"], 2.8, (-3, -10))
    facet(p, [(-16, -19), (-13, -29), (13, -29), (16, -19)], LAND["wood"], 3.8)
    for x in (-10, 10):
        p.ink((np.abs(p.x - x) < 2) & (p.y > -29) & (p.y < 1), GOLD[2]); p.ink((p.x == x - 1) & (p.y > -29) & (p.y < 1), GOLD[4])
    p.disc(0, -12, 5, 5, GOLD[:1] + GOLD[2:5], False)
    p.dots([(0, -12), (0, -11), (0, -10)], GOLD[0])
    return p.image()


def door():
    """La compuerta: dos hojas con cinco cavidades. El juego enciende la que se vaya ganando."""
    p = Page(104, 84, (52, 78))
    facet(p, [(-50, 4), (-50, -58), (-34, -76), (34, -76), (50, -58), (50, 4)], STONE, 2.6, (-6, -34), 1.2)
    for s in (-1, 1):
        facet(p, [(s * 4, 2), (s * 4, -62), (s * 30, -62), (s * 42, -50), (s * 42, 2)], NIGHT, 3, (s * 20, -30))
        for y in (-54, -30, -6):
            p.limb([(s * 7, y), (s * 38, y + (4 if y < -50 else 0))], [1.8, 1.8], GOLD, 0, False)
    p.ink((np.abs(p.x) < 1.2) & (p.y < 3) & (p.y > -62), "#0a0712")
    for k in range(5):
        x, y = socket(k)
        p.disc(x, y, 7, 7, [GOLD[0], GOLD[3], GOLD[1], "#0e0a18"], False)
    return p.image()


def socket(k):
    a = -math.pi / 2 + k * math.tau / 5
    return 20 * math.cos(a), -32 + 19 * math.sin(a)


KINDS = {"column": column, "vault_lamp": lamp, "statue": statue, "desk": desk, "hoard0": lambda w: hoard(84, 40, 3, w), "hoard1": lambda w: hoard(56, 26, 7, w), "hoard2": lambda w: hoard(40, 17, 9, w)}
SOLID = {"column": 17, "vault_lamp": 7, "statue": 23, "desk": 58, "hoard0": 34, "hoard1": 22, "hoard2": 14}
PLACES = [("column", 16.5, 20.6), ("column", 30.5, 20.6), ("column", 16.5, 26.6), ("column", 30.5, 26.6), ("column", 17.5, 32.4), ("column", 29.5, 32.4),
          ("vault_lamp", 20.6, 19.7), ("vault_lamp", 26.4, 19.7), ("vault_lamp", 20.9, 31.6), ("vault_lamp", 26.1, 31.6), ("vault_lamp", 4.0, 17.7), ("vault_lamp", 9.6, 17.7),
          ("vault_lamp", 37.4, 17.7), ("vault_lamp", 43.6, 17.7), ("vault_lamp", 4.0, 29.7), ("vault_lamp", 9.6, 29.7), ("vault_lamp", 37.4, 29.7), ("vault_lamp", 43.6, 29.7),
          ("statue", 3.9, 7.4), ("statue", 6.5, 7.2), ("statue", 9.1, 7.4), ("desk", 40.5, 8.6), ("hoard0", 37.8, 11.6), ("hoard1", 43.4, 11.4), ("hoard2", 43.9, 8.0),
          ("hoard0", 16.4, 35.8), ("hoard1", 18.8, 36.4), ("hoard1", 30.0, 35.9), ("hoard2", 28.0, 36.5), ("hoard1", 15.6, 23.2), ("hoard2", 15.6, 24.4), ("hoard1", 31.4, 24.8), ("hoard2", 31.6, 20.0),
          ("vault_lamp", 16.4, 5.9), ("vault_lamp", 30.6, 5.9), ("hoard0", 21.6, 5.9), ("hoard0", 25.4, 5.9), ("hoard1", 23.5, 5.6), ("hoard1", 18.8, 5.8), ("hoard1", 28.2, 5.8)]


def main():
    with ProcessPoolExecutor(3) as pool:
        a, b, c = pool.map(terrain, (0, 0, 1), (False, True, True))
    for im, n in ((a, "sick_0"), (a, "sick_1"), (b, "well_0"), (c, "well_1")):
        im.save(OUT / f"crypt_{n}.png")
    for well in (False, True):
        for k, make in KINDS.items():
            make(well).save(OUT / f"{k}_{'well' if well else 'sick'}.png")
    strongbox().save(OUT / "strongbox.png")
    door().save(OUT / "crypt_door.png")
    rows = ["".join("0" if (x, y) in FLOOR else "X" for x in range(W)) for y in range(H)]
    props = [{"k": k, "x": int(x * T), "y": int(y * T), "r": SOLID[k]} for k, x, y in PLACES]
    data = {"w": W, "h": H, "tile": T, "cells": rows, "falls": [], "bridge": [-40, -40], "canopy": [], "rooms": ROOMS, "sockets": [socket(k) for k in range(5)], "props": sorted(props, key=lambda p: p["y"])}
    (ROOT / "data/world/living_crypt.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(FLOOR), "casillas,", len(props), "muebles")


if __name__ == "__main__":
    main()
