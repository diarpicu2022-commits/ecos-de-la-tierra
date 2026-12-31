"""Lo que hace distinta a cada región bajo los pies: el material del camino, el tono del suelo y de la roca, y dónde van las casas.

paint() se llama al guardar cada mapa y settle() al ubicar los adornos. El trazado no cambia.
"""
import math
import numpy as np
from PIL import Image
import gen_living_forest as g
from gen_living_monster import LEAF, Page, rgb, reach

T = 32
HOUSES = {"forest": [("cabin", 18.6, 30.7)], "basin": [("shack", 11.6, 12.6), ("shack2", 5.6, 24.7)], "coast": [("hut", 42.9, 26.5), ("hut2", 37.0, 25.5)],
          "plain": [("home", 4.6, 5.0), ("home2", 22.2, 16.5)], "peak": [("refuge", 4.8, 36.6), ("refuge2", 39.2, 31.5)]}


def table(m, out, tone, ramp):
    pal = np.array([rgb(c) for c in ramp], float)
    out[m] = pal[np.clip(np.rint(tone), 0, len(ramp) - 1).astype(int)[m]]


def noise(h, w, step, seed):
    r = np.random.default_rng(seed).random((h // step + 3, w // step + 3))
    im = Image.fromarray((r * 255).astype(np.uint8)).resize((r.shape[1] * step, r.shape[0] * step), Image.BICUBIC)
    return np.asarray(im)[:h, :w] / 255.0


def cells_of(h, w, size, seed):
    """Celdas irregulares: distancia al centro, distancia a la grieta y número de cada una."""
    rnd = np.random.default_rng(seed)
    gh, gw = h // size + 3, w // size + 3
    jx, jy, tag = rnd.random((gh, gw)) * .7 + .15, rnd.random((gh, gw)) * .7 + .15, rnd.random((gh, gw))
    yy, xx = np.mgrid[0:h, 0:w]
    cy, cx = yy // size, xx // size
    one, two, who = np.full((h, w), 1e9), np.full((h, w), 1e9), np.zeros((h, w))
    ox, oy = np.zeros((h, w)), np.zeros((h, w))
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            a, c = cy + i + 1, cx + j + 1
            dx, dy = xx - (cx + j + jx[a, c]) * size, (yy - (cy + i + jy[a, c]) * size) * 1.3
            d = np.hypot(dx, dy)
            near = d < one
            two = np.where(near, one, np.minimum(two, d)); who = np.where(near, tag[a, c], who)
            ox, oy = np.where(near, dx, ox), np.where(near, dy, oy)
            one = np.where(near, d, one)
    return one, two - one, who, ox, oy


def lanes(h, w):
    """Tramos angostos del camino, y si van de lado a lado o de arriba abajo."""
    W, H = w // T, h // T
    way = g.DIRT | g.LADDERS | {(g.BRIDGE[0] + i, g.BRIDGE[1] + j) for i in range(5) for j in range(2)}
    thin, side = np.zeros((H, W), bool), np.zeros((H, W), bool)
    for x, y in way:
        if not (0 <= x < W and 0 <= y < H):
            continue
        run = []
        for dx, dy in ((1, 0), (0, 1)):
            n = 1
            for s in (-1, 1):
                k = 1
                while (x + dx * k * s, y + dy * k * s) in way:
                    n += 1; k += 1
            run.append(n)
        side[y, x] = run[0] > run[1]
        # Es plaza lo que cabe en un cuadro de 4x4. Lo demás es sendero.
        thin[y, x] = not any(all((x - i + a, y - j + b) in way for a in range(4) for b in range(4)) for i in range(4) for j in range(4))
    # Una punta corta pegada a la plaza es plaza: sin esto quedan cuñas de tabla sueltas en sus costados.
    wide = [(x, y) for x, y in way if 0 <= x < W and 0 <= y < H and not thin[y, x]]
    left = {(x, y) for x, y in way if 0 <= x < W and 0 <= y < H and thin[y, x]}
    while left:
        part, line = set(), [left.pop()]
        while line:
            x, y = line.pop()
            part.add((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in left:
                    left.discard(q); line.append(q)
        if wide and max(min(max(abs(x - a), abs(y - b)) for a, b in wide) for x, y in part) < 3:
            for x, y in part:
                thin[y, x] = False
    # Los ensanches siguen la dirección del tramo que los rodea.
    for _ in range(2):
        old = side.copy()
        for y, x in zip(*np.nonzero(thin)):
            near = thin[max(0, y - 1):y + 2, max(0, x - 1):x + 2]
            part = old[max(0, y - 1):y + 2, max(0, x - 1):x + 2][near].mean()
            if part != .5:
                side[y, x] = part > .5
    big = lambda a: np.kron(a, np.ones((T, T))) > 0
    return big(thin), big(side)


def litter(out, m, n, colors, seed, size=((2, 1), (3, 1), (2, 2))):
    """Hojas, astillas o conchitas regadas dentro de una zona."""
    rnd = np.random.default_rng(seed)
    ys, xs = np.nonzero(m)
    if not len(ys):
        return
    for i in rnd.choice(len(ys), min(n, len(ys)), replace=False):
        a, b = size[rnd.integers(len(size))]
        c = rgb(colors[rnd.integers(len(colors))])
        y, x = ys[i], xs[i]
        q = m[y:y + b, x:x + a]
        out[y:y + b, x:x + a][q] = c
        if m[min(y + b, m.shape[0] - 1), x]:
            out[min(y + b, m.shape[0] - 1), x] *= .72


def paint(region, im, well):
    a = np.asarray(im.convert("RGB")).astype(float)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    over, rock, _ = g.cliffs("Summer")
    alpha = np.asarray(over)[..., 3] > 0
    d = g.field(g.DIRT | g.LADDERS)
    water = g.field(g.WATER | g.FALL_CELLS)
    out = a.copy()
    n, fine = noise(h, w, 46, 61), noise(h, w, 9, 62)
    speck = np.random.default_rng(63).random((h // 2 + 1, w // 2 + 1)).repeat(2, 0).repeat(2, 1)[:h, :w]
    lum = a @ np.array([.3, .59, .11])
    way = (d > 0) & ~alpha & (water < -5)
    rim = way & (d < 4)
    thin, side = lanes(h, w)
    base = 2.8 + (n - .5) * 1.8 + (fine - .5) * 1.3 + (speck > .965) * 1.1 - (speck < .03) * 1.2 - np.clip((8 - d) / 8, 0, 1) * 1.1
    grass = ~way & ~alpha & (water < -9)
    if region == "forest":
        if well:
            out[grass] *= np.array([.86, .97, .92])
            table(way, out, base, ["#2a1a1c", "#432c26", "#5c3e30", "#74523c", "#8e6a4c", "#a88460"])
            one, gap, who, ox, oy = cells_of(h, w, 27, 5)
            r = 8 + who * 9
            st = way & (who > np.where(thin, .62, .93)) & (one < r) & (gap > 5) & (d > 9)
            table(way & (who > np.where(thin, .62, .93)) & (one < r + 2) & (gap > 3) & (d > 9), out, np.zeros((h, w)), ["#231a22"] * 6)
            table(st, out, 3.2 - (ox + oy) / r * 1.4 + (fine - .5) * 1.2, ["#3a3a44", "#54545c", "#70706f", "#8c8c84", "#a8a898", "#c8c8b4"])
            table(st & (oy > r * .1) & (fine > .48), out, 2 + (fine - .5) * 5, ["#1f5236", "#2f7a3c", "#43883c", "#66a044", "#8cc653", "#a8d468"])
            litter(out, way & ~st, 1900, ["#c8782c", "#e0a03c", "#a04c28", "#7c8a38", "#d8b850", "#6c3a24"], 3)
        else:
            table(way, out, base - .3, ["#1e181e", "#322a2e", "#463c3c", "#5c4e4a", "#74645a", "#8e7c6e"])
            litter(out, way, 1500, ["#a49488", "#c8b8a8", "#2a2022", "#7c2c20", "#c4502c"], 3)
        # Raíces que cruzan el sendero.
        rnd = np.random.default_rng(12)
        ys, xs = np.nonzero(way & (d > 1) & (d < 6) & thin)
        for i in rnd.choice(len(ys), 26, replace=False):
            y, x, ang = float(ys[i]), float(xs[i]), 0.0
            gy, gx = d[min(h - 1, int(y) + 3), int(x)] - d[max(0, int(y) - 3), int(x)], d[int(y), min(w - 1, int(x) + 3)] - d[int(y), max(0, int(x) - 3)]
            ang = math.atan2(gy, gx) + rnd.uniform(-.5, .5)
            for k in range(int(rnd.integers(16, 34))):
                wd = max(1, 3 - k // 11)
                j, q = int(y), int(x)
                if 0 <= j < h - 4 and 0 <= q < w - 1 and way[j, q]:
                    out[j:j + wd, q] = rgb("#7a4a30" if well else "#3c2c2c"); out[j, q] = rgb("#a4704a" if well else "#5c4640"); out[j + wd, q] = rgb("#24161a")
                ang += rnd.uniform(-.28, .28); x += math.cos(ang) * 1.2; y += math.sin(ang) * 1.2
    elif region == "basin":
        if well:  # Tierra de humedal: verde azulado, con charquitos.
            t = out[grass]; out[grass] = t * np.array([.72, .95, 1.06]) + np.array([0, 4, 14])
            pud = grass & (n > .80) & (water < -30)
            table(pud, out, 1 + (n - .80) * 20 + (fine - .5), ["#1f5a58", "#246a6c", "#2c7c80", "#388c90", "#4a9ca0", "#6cb4b0"])
            wood, gravel = ["#2c2224", "#6a4c3a", "#8a664a", "#a8825e", "#c4a07a", "#dcc09c"], ["#33403e", "#50605a", "#6c7c72", "#88988a", "#a8b4a2", "#ccd4c0"]
        else:
            wood, gravel = ["#17141f", "#3a3436", "#544a48", "#6c5e58", "#84746a", "#9c8c80"], ["#1c1a22", "#322e36", "#48424a", "#5e565c", "#766c70", "#928888"]
        one, gap, who, ox, oy = cells_of(h, w, 9, 7)
        table(way, out, 2.6 + (who - .5) * 2.6 - (ox + oy) / 9 * .9 - (gap < 1.4) * 1.6 + (n - .5), gravel)
        k = np.where(side, xx, yy)
        c = np.where(side, yy, xx)
        plank = np.floor(k / 9)
        v = np.sin(plank * 12.9898) * 43758.5453
        v = v - np.floor(v)
        deck = way & thin & (d > 2)
        t = 3 + (v - .5) * 1.7 + np.sin(c * .3 + plank * 5) * .35 - (k % 9 < 1) * 3 + ((k % 9 >= 1) & (k % 9 < 2)) * .9
        t = np.where(((d > 5) & (d < 7)) & (k % 9 > 3) & (k % 9 < 6), .6, t)
        table(deck, out, np.where(d < 4, .8, t), wood)
        gone = deck & (v > (.93 if well else .82)) & (k % 9 >= 1)  # Tablas que faltan.
        table(gone, out, np.where(k % 9 < 3, 0, 1 + fine), ["#38281f", "#46382c", "#54483a"] if well else ["#120e16", "#1c1822", "#2a2630"])
    elif region == "coast":
        beach = yy >= g.curve(g.edge1)[None, :] + 8
        up = way & ~beach
        one, gap, who, ox, oy = cells_of(h, w, 13, 9)
        ring = ~beach & ~alpha & (water < -8) & (one < 5.4) & (np.abs(d - 3) < 7) & (gap > 2)
        # Solo piedras enteras: se decide por el centro de cada una.
        table(~beach & ~alpha & (one < 6.6) & (np.abs(d + (ox * 0) - 3) < 8) & (gap > 1) & (water < -8), out, np.zeros((h, w)), ["#5a4640" if well else "#2c2830"] * 6)
        table(ring, out, 3.4 - (ox + oy) / 6 * 1.5 + (who - .5) * 1.6, ["#8c6c64", "#b08c80", "#d0aca0", "#ecd0c0", "#fbe8dc", "#ffffff"] if well else ["#3c363e", "#544c54", "#6c6268", "#847a7c", "#9c9290", "#b4aaa4"])
        rip = np.sin(yy * .55 + np.sin(xx * .05) * 2 + n * 6)
        m = up & ~ring & (d > 9) & (rip > .9)
        out[m] = out[m] * (1.07 if well else 1.1)
        litter(out, up & (d > 10), 260, ["#ffffff", "#f8b8a8", "#e87468", "#80d4c8"] if well else ["#c0b8b0", "#6c80a0", "#8c4840"], 4)
    elif region == "plain":
        red = ["#54281f", "#7a3c2a", "#9a5236", "#b86a44", "#d08858", "#e8a878"] if well else None
        if well:
            table(way, out, base + .2, red)
            rut = way & thin & (d > 11) & (d < 17)
            table(rut, out, base - 1.2 - (d > 15) * .8 + np.sin(np.where(side, xx, yy) * .8) * .4, red)
            table(way & thin & (d >= 17) & (d < 19), out, base + 1.2, red)
            mane = way & thin & (d > 25) & (fine + n * .6 > .80)
            table(mane, out, 2 + fine * 3, ["#2f5a2c", "#43742f", "#5c8c38", "#7ea44a", "#a4bc5c", "#ccd87c"])
            one, gap, who, ox, oy = cells_of(h, w, 12, 9)
            ring = ~alpha & (water < -8) & (one < 4.8) & (np.abs(d - 1) < 5) & (gap > 2) & (who > .35)
            table(~alpha & (water < -8) & (one < 6) & (np.abs(d - 1) < 6) & (gap > 1) & (who > .35), out, np.zeros((h, w)), ["#3a201c"] * 6)
            table(ring, out, 3.3 - (ox + oy) / 6 * 1.5, ["#6a5248", "#8a6e5e", "#a88a76", "#c4a890", "#dcc4ac", "#f4e4cc"])
        else:
            rut = way & thin & (d > 11) & (d < 17)
            out[rut] *= .74
    elif region == "village":  # Empedrado de piedra de río, con orilla de laja y un rosetón en la plaza.
        pal = ["#4a3c3a", "#7c6a60", "#a08c7c", "#c0ac98", "#dccab4", "#f6ead6"] if well else ["#201c24", "#3a343a", "#524a4e", "#6a6062", "#827676", "#9a8e8a"]
        one, gap, who, ox, oy = cells_of(h, w, 13, 11)
        table(way, out, 2.9 + (who - .5) * 2.0 - (ox + oy) / 13 * 1.1 - (gap < 1.7) * 2.2 + (n - .5) * .8, pal)
        if well:
            table(way & (gap < 1.5) & (n > .56), out, 1 + fine * 3, ["#2f5a2c", "#43742f", "#5c8c38", "#7ea44a", "#a4bc5c", "#ccd87c"])
        q = np.hypot(xx - 20.5 * T, (yy - 20.6 * T) * 1.5)
        for r0, r1, tint in ((58, 68, 0), (150, 158, 1), (212, 220, 0)):
            m = way & (q > r0) & (q < r1)
            a = np.floor(np.arctan2((yy - 20.6 * T) * 1.5, xx - 20.5 * T) * r0 / 9)
            ramp = (["#5a2a24", "#94483a", "#b8604a", "#d47c5c", "#eca07c", "#ffc8a4"], ["#2c4048", "#48686c", "#64888a", "#84a8a4", "#a8c8bc", "#d0e8d8"])[tint] if well else pal
            table(m, out, 2.6 + (np.sin(a * 78.2) * 43758.5 % 1 - .5) * 1.8 - (np.minimum(q - r0, r1 - q) < 1.2) * 2, ramp)
        table(way & (d < 7) & (d > 1), out, 3.4 + (who - .5) * 1.8 - (gap < 1.5) * 2.6, pal)
        if not well:
            litter(out, way, 700, ["#a08058", "#7c5a3c", "#c0a070", "#2a2022"], 3)
    # La roca también es de cada parte.
    stone = {"forest": (["#1e1a1c", "#3a2c28", "#584038", "#74584a", "#907460", "#ac947c"], None), "basin": (["#16201f", "#28393a", "#3c5352", "#54706a", "#749086", "#a0b8a8"], ["#15131c", "#262330", "#3a3542", "#504957", "#69606c", "#887e88"]),
             "plain": (["#3a1c18", "#6a3626", "#925034", "#b87048", "#d89664", "#f0bc88"], ["#2c1a1e", "#4c302e", "#6c483e", "#8c6450", "#a88268", "#c4a288"])}.get(region)
    if stone and stone[0 if well else 1]:
        steps = np.kron(np.array([[(x, y) in g.LADDERS for x in range(w // T)] for y in range(h // T)]), np.ones((T, T))) > 0
        m = rock & ~steps
        lo, hi = np.percentile(lum[m], (4, 97))
        table(m, out, (lum - lo) / (hi - lo) * 5 + .1, stone[0 if well else 1])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def settle(region, props):
    """Pone las casas y despeja lo que les quedaría encima."""
    for k, x, y in HOUSES[region]:
        px, py = int(x * T), int(y * T)
        props = [p for p in props if not (abs(p["x"] - px) < 104 and py - 62 < p["y"] < py + 12) and not (p["r"] and abs(p["x"] - px) < 118 and py - 40 < p["y"] < py + 70 and p["k"].startswith(("oak", "pine", "willow", "guadua", "palm", "almond")))]
        props.append({"k": k, "x": px, "y": py, "r": 40})
    return props


def guadua(well):
    """Guadual de orilla: cañas gruesas con sus anillos claros."""
    p = Page(104, 136, (52, 126))
    cane = ["#16302a", "#2c6a3c", "#48904a", "#74b454", "#a8d468", "#dcf0a0"] if well else ["#1c1820", "#3e383c", "#585052", "#746a66", "#90847c", "#aca094"]
    leaf = LEAF if well else ["#1c1820", "#4a3e38", "#665648", "#84705a", "#a08c70", "#bca88c"]
    for i, (x, tall, lean) in enumerate(((-17, 84, -10), (16, 90, 11), (-8, 104, -5), (8, 110, 6), (0, 96, 1), (-24, 60, -13), (24, 64, 13))):
        pts = [(x * .55, 2 - abs(x) * .06), (x * .8 + lean * .3, -tall * .5), (x + lean, -tall)]
        p.limb(pts, [3, 2.8, 1.8], cane, i, False)
        for k in np.arange(.08, 1, .13):
            s = min(1, int(k * 2)); f = k * 2 - s
            q = (pts[s][0] + (pts[s + 1][0] - pts[s][0]) * f, pts[s][1] + (pts[s + 1][1] - pts[s][1]) * f)
            p.dots([(q[0] + e, q[1]) for e in range(-2, 3)], cane[5]); p.dots([(q[0] + e, q[1] + 1) for e in range(-2, 3)], cane[1])
        for k in range(7):
            q = (pts[1][0] + (pts[2][0] - pts[1][0]) * (k / 6), pts[1][1] + (pts[2][1] - pts[1][1]) * (k / 6))
            s = -1 if (k + i) % 2 else 1
            for da in (-14, 10, 34):
                a = (-24 + da) if s > 0 else 180 + 24 - da
                e = reach(*q, a, 13)
                p.limb([q, reach(*q, a, 7), (e[0], e[1] + (3 if well else 7))], [.8, 2.1, .4], leaf, k + i, False)
    return p.image()


def reed(k, well):
    """Juncos con su espiga café."""
    p = Page(32, 48, (16, 44))
    pal = ["#143c38", "#1f6450", "#2f8a5c", "#54ac68", "#90cc80", "#ccecac"] if well else ["#1c1820", "#3a3436", "#544a46", "#70645a", "#8c7e70", "#a89a88"]
    for i in range(6):
        t = i / 5 * 2 - 1
        n = 26 + (i * 7 + k * 5) % 11
        p.limb([(t * 4, 0), (t * 6, -n * .6), (t * (10 + k), -n)], [1.4, 1.2, .4], pal, i + k, False)
    for i, x in enumerate((-4, 3, 7)[:2 + k % 2]):
        y = -29 - (i * 5 + k * 3) % 8
        p.limb([(x * .5, 0), (x, y)], [.8, .7], pal, 0, False)
        p.limb([(x, y + 3), (x, y - 5)], [2, 1.8], ["#2a1614", "#5a3020", "#7c482c", "#9c643c", "#bc8450", "#dca870"] if well else pal, 0, False)
    return p.image()


def plants():
    for name in ("sick", "well"):
        guadua(name == "well").save(g.OUT / f"guadua_{name}.png")
        for k in range(3):
            reed(k, name == "well").save(g.OUT / f"grassreed{k}_{name}.png")
