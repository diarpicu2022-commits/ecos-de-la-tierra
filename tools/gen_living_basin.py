"""La Cuenca de Alquitrán: mismo terreno por alturas del Bosque, con el río vuelto alquitrán y la refinería.

Reutiliza gen_living_forest.py con otro trazado. Cada adorno tiene su versión sana: la chatarra se vuelve jardín.
Escribe assets/world/living/{basin_*,...}.png y data/world/living_basin.json.
"""
import json
import math
import random
import numpy as np
from PIL import Image
import gen_living_forest as g
from gen_living_basin_monster import GLOSS, RUST, TAR, drip, drum, lotus
from gen_living_monster import BARK, CHAR, FIRE, IRON, LEAF, Page, reach, rgb, wave

W, H, T = 46, 36, 32
STEEL = ["#17141f", "#34323f", "#53505f", "#777283", "#a09aa8", "#d0cad2"]


def edge2(x):
    return 4 if x < 9 else 3 if x < 21 else 4 if x < 29 else 5


def edge1(x):
    return 19 if x < 9 else 20 if x < 18 else 18 if x < 29 else 20


def box(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


g.W, g.H, g.edge2, g.edge1 = W, H, edge2, edge1
g.M2 = {(x, y) for x in range(W) for y in range(H) if y <= edge2(x)}
g.M1 = {(x, y) for x in range(W) for y in range(H) if y <= edge1(x)}
g.LADDERS = box(12, 21, 13, 22) | box(37, 21, 38, 22) | box(33, 6, 34, 8)
g.FALL_CELLS = {(x, y) for x in range(22, 25) for y in (5, 6, 7, 19, 20)}
g.BRIDGE = (21, 22)
g.CAVE = (3, 5)
g.HOLLOW = (3, 5)
river = box(22, 0, 24, 4) | box(21, 8, 26, 10) | box(22, 11, 24, 18) | box(22, 21, 24, 26)
lake = box(16, 27, 31, 33) | box(18, 26, 28, 34) | box(20, 26, 27, 35)
lake -= {(16, 27), (16, 33), (31, 27), (31, 33), (17, 27), (30, 33)}
ponds = box(4, 11, 7, 12) | box(39, 9, 41, 10) | {(40, 11)}
g.WATER = river | lake | ponds
path = box(0, 14, 13, 15) | box(12, 14, 13, 20) | box(12, 23, 13, 24) | box(5, 24, 13, 28) | box(11, 22, 35, 23) | box(33, 24, 43, 31) | box(34, 23, 42, 32)
path |= box(37, 14, 38, 20) | box(29, 13, 41, 16) | box(33, 9, 34, 13) | box(31, 2, 40, 3) | box(33, 3, 34, 5) | box(14, 14, 20, 14)
path -= {(5, 24), (5, 28), (13, 28), (33, 24), (43, 24), (33, 31), (43, 31), (29, 13), (29, 16), (41, 16)}
path |= {(8, 13), (9, 13), (10, 16), (4, 26), (36, 33), (37, 33)}
g.DIRT = path - g.WATER
g.FACES = g.faces()
g.CLEAR = [(38, 27.6, 6.4), (9, 26, 4.8), (7, 14.8, 3.2), (13, 17, 2.2), (16.5, 14.6, 2.6), (35, 14.6, 5.2), (35.5, 2.8, 4.2), (29, 23, 2.4),
           (17, 23, 2.2), (4.5, 7.8, 1.9), (38, 18, 2)]


def tar_ground(im, frame):
    """Seca el suelo y vuelve alquitrán el agua, con películas de color que se mueven."""
    a = np.asarray(im.convert("RGB")).astype(float)
    r, gg, b = a[..., 0], a[..., 1], a[..., 2]
    blue = (b > r + 14) & (b > 70)
    wet = np.zeros_like(blue)
    for x, y in g.WATER:
        wet[max(0, y * T - 16):y * T + T + 16, max(0, x * T - 16):x * T + T + 16] = True
    lum = (r * .3 + gg * .59 + b * .11)
    dry = a * .52 + lum[..., None] * .48
    dry *= np.array([.80, .74, .74])
    out = dry
    m = blue & wet
    ramp = np.array([rgb(c) for c in TAR[1:5]], float)
    k = np.clip((lum - 60) / 45, 0, 2.99)
    lo = k.astype(int)
    out[m] = (ramp[lo] + (ramp[lo + 1] - ramp[lo]) * (k - lo)[..., None])[m] * .92
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    flow = np.sin(xx * .035 + np.sin(yy * .05) * 2 + frame * .5) + np.sin(yy * .06 + xx * .018 - frame * .4)
    for i, c in enumerate(GLOSS):
        ring = m & (np.abs(flow - 1.02 - i * .045) < .02) & (yy % 2 == 0)
        out[ring] = out[ring] * .35 + np.array(rgb(c)) * .65
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def vines(p, spots, seed=1):
    rnd = random.Random(seed)
    for i, (x, y, r) in enumerate(spots):
        for k in range(5):
            ax, ay = x + rnd.uniform(-r, r), y + rnd.uniform(-r * .7, r * .7)
            p.limb([(ax, ay), (ax + 1, ay - 1)], [r * .42, r * .36], LEAF, i + k, False)
        if i % 2 == 0:
            for a in range(5):
                q = reach(x, y - 1, a * 72, 2)
                p.dots([(q[0] + d, q[1]) for d in (0, 1)], "#f0b8cc")
            p.dots([(x, y - 1), (x + 1, y - 1)], "#ffd23c")


def tank(p, x, y, w, h, pal):
    """Cilindro grande con tapa, luz por la izquierda y anillos."""
    u = (p.x - x) / (w / 2)
    curve = np.sqrt(np.clip(1 - u ** 2, 0, 1)) * w * .13
    v = p.y - y
    body = (np.abs(u) <= 1) & (v <= curve) & (v >= -h)
    lid = u ** 2 + ((v + h) / (w * .13)) ** 2 <= 1
    p.edge(body | lid, pal[0])
    tone = np.clip(np.rint(3.1 - u * 1.7 - (np.abs(u) > .9)), 1, 5).astype(int)
    p.px[body] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[tone[body]]
    for k in (.05, .5, .95):
        rib = body & (np.abs(v + h * k - curve) < 1.2)
        p.ink(rib, pal[1]); p.ink(np.roll(rib, -2, 0) & body & (u < .3), pal[5])
    p.ink(lid, pal[1]); p.ink(u ** 2 * 1.08 + ((v + h) / (w * .115)) ** 2 <= 1, pal[4])
    return body


def make(kind, well):
    if kind == "tank":
        p = Page(104, 116, (52, 104))
        pal = STEEL if not well else ["#1c2a2c", "#40605c", "#5c8478", "#82a894", "#acccb0", "#d8ecd0"]
        body = tank(p, 0, 0, 84, 78, pal)
        for i in range(7):  # Escalera de mano.
            p.dots([(24 + d, -8 - i * 10) for d in range(-3, 4)], pal[0])
        p.dots([(s, -y) for s in (20, 28) for y in range(2, 76)], pal[0])
        if well:  # Los vecinos pintaron el tanque: ahora guarda agua lluvia.
            wavy = body & (np.abs(p.y + 38 - 4 * np.sin(p.x * .2)) < 4) & (p.x < 16)
            p.ink(wavy, "#3f8cb0"); p.ink(np.roll(wavy, -6, 0) & ~wavy & body, "#6cbcd0")
            vines(p, [(-34, -6, 9), (-22, -1, 8), (34, -10, 9), (36, -28, 7), (33, -48, 6), (-10, 5, 7)], 3)
            for x in (-20, -4, 12):
                p.limb([(x, -78), (x - 2, -90)], [1.6, 1], LEAF, x, False); p.limb([(x - 2, -90), (x + 3, -94)], [3.4, 2], LEAF, x, False)
        else:
            for x, y, n in ((-30, -60, 26), (-12, -70, 40), (6, -66, 22), (34, -58, 34)):
                p.ink(body & (np.abs(p.x - x) < 2 + (p.y % 7 < 3)) & (p.y > y) & (p.y < y + n), RUST[1])
                p.ink(body & (np.abs(p.x - x) < 1) & (p.y > y) & (p.y < y + n), RUST[2])
            p.ink(body & (np.hypot(p.x + 12, (p.y + 36)) < 12), "#eab020"); p.ink(body & (np.hypot(p.x + 12, p.y + 36) < 9), TAR[1])
            p.ink(body & (np.abs(p.x + 12) < 4 - np.abs(p.y + 34) * .3) & (np.abs(p.y + 36) < 7), "#eab020")
            for k, x in enumerate((-26, -2, 30)):
                drip(p, x, -78, 12, .3, k)
    elif kind == "pump":
        p = Page(128, 104, (64, 94))
        iron = STEEL if not well else ["#1c2a2c", "#40605c", "#5c8478", "#82a894", "#acccb0", "#d8ecd0"]
        for a, b in ((-20, -2), (14, -2)):
            p.limb([(a, 0), (b, -58)], [3, 2.4], iron, 0, False)
        p.limb([(-13, -22), (9, -22)], [1.8, 1.8], iron, 0, False)
        p.limb([(-8, -40), (4, -40)], [1.6, 1.6], iron, 0, False)
        p.limb([(28, 0), (28, -26)], [2.2, 2.2], iron, 0, False)
        p.limb([(28, -24), (40, -56)], [1.6, 1.6], iron, 0, False)
        p.disc(28, -22, 13, 13, [RUST[0], RUST[2], RUST[3], RUST[3], RUST[4]], True)
        p.limb([(-38, -72), (0, -60), (42, -56)], [4.4, 4.6, 3.4], iron, 0, False)
        p.limb([(-40, -84), (-46, -72), (-42, -56)], [4.4, 7, 4], RUST if not well else iron, 0, False)
        p.limb([(-46, -58), (-46, -4)], [.9, .9], STEEL, 0, False)
        drum(p, -46, 2, 14, 12, 0, STEEL)
        p.limb([(-24, 3), (44, 3)], [3, 3], iron, 0, False)
        if well:
            vines(p, [(-18, -6, 7), (-12, -26, 6), (-6, -46, 6), (0, -62, 7), (18, -62, 6), (34, -58, 6), (38, -4, 7), (-42, -78, 6), (12, -14, 6), (28, -22, 5)], 5)
        else:
            for k, x in enumerate((-46, -30, 10)):
                drip(p, x, -64 if x > -40 else -52, 10, .2, k)
    elif kind == "flare":
        p = Page(72, 176, (36, 164))
        for s in (-1, 1):
            p.limb([(s * 16, 0), (s * 5, -104)], [2, 1.6], STEEL, 0, False)
        for i in range(6):
            y0, y1 = -i * 17, -i * 17 - 17
            w0, w1 = 16 - i * 1.8, 14 - i * 1.8
            p.limb([(-w0, y0), (w1, y1)], [1, 1], STEEL, 0, False); p.limb([(w0, y0), (-w1, y1)], [1, 1], STEEL, 0, False)
        tank(p, 0, -4, 15, 120, STEEL if not well else ["#1c2a2c", "#40605c", "#5c8478", "#82a894", "#acccb0", "#d8ecd0"])
        if well:
            vines(p, [(-14, -4, 8), (13, -8, 8), (-6, -30, 6), (6, -52, 6), (-6, -76, 6), (4, -100, 6), (0, -122, 8)], 8)
            p.limb([(0, -126), (8, -142)], [1.4, 1], LEAF, 0, False); lotus(p, 8, -143, .7)
        else:
            p.flame(0, -126, 12, 34, .3, .1, 5)
    elif kind == "pipe":
        p = Page(104, 44, (52, 34))
        pal = RUST if not well else ["#1c2a2c", "#40605c", "#5c8478", "#82a894", "#acccb0", "#d8ecd0"]
        for x in (-34, 30):
            p.limb([(x, 1), (x, -12)], [3, 2.6], STEEL, 0, False)
        p.limb([(-46, -14), (44, -14)], [7, 7], pal, 0, False)
        for x in (-46, -16, 14, 44):
            p.limb([(x, -21), (x, -7)], [2.6, 2.6], pal, 0, False)
        p.limb([(0, -20), (0, -27)], [1.6, 1.6], STEEL, 0, False)
        p.disc(0, -28, 8, 3, [TAR[0], "#a02a34", "#cf4038", "#cf4038", "#ec6a4a"], False)
        if well:
            vines(p, [(-38, -10, 7), (-24, -18, 6), (26, -18, 7), (40, -8, 7), (8, -10, 5)], 4)
        else:
            drip(p, -28, -8, 12, .4, 0); drip(p, 22, -8, 9, .1, 1)
    elif kind == "drums":
        p = Page(76, 72, (38, 60))
        pal = RUST if not well else ["#5a4030", "#7c5c40", "#a87c50", "#c89c68", "#e4c08c", "#f8e0b4"]
        for x, y in ((-14, -9), (13, -8), (0, 2)):
            drum(p, x, y, 23, 26, 0, pal)
            if well:
                for a in (-125, -100, -80, -55):
                    p.limb([(x, y - 26), reach(x, y - 26, a, 15)], [1.8, .8], LEAF, a + x, False)
                p.dots([(x + i, y - 38 + j) for i in (-1, 0, 1) for j in (-1, 0, 1)], "#f0b8cc" if x else "#ffd23c")
            else:
                p.ink((np.abs(p.x - x + 3) < 2) & (p.y > y - 26) & (p.y < y - 12), TAR[1])
    else:  # Sauce: pelado y chorreando, o con la cabellera completa.
        p = Page(128, 132, (64, 122))
        bark = BARK if well else CHAR
        for i, x in enumerate((-12, 11, 2)):
            p.limb([(0, -8), (x, 0), (x * 1.6, 4)], [7, 4, 1], bark, i)
        p.limb([(0, 0), (3, -30), (-2, -62)], [9, 7.5, 6], bark, 1)
        tips = []
        for i, (a, n) in enumerate(((-160, 38), (-135, 42), (-100, 38), (-70, 40), (-42, 42), (-18, 36))):
            b = reach(-2, -58, a, n)
            p.limb([(-2, -58), reach(-2, -60, a, n * .55), b], [4.6, 3, 1.2], bark, i)
            tips.append(b)
        if well:
            for i, (x, y, r) in enumerate(((-26, -84, 15), (24, -86, 15), (0, -98, 17), (-40, -72, 12), (38, -74, 12), (0, -78, 15))):
                p.limb([(x, y), (x + 2, y - 2)], [r, r * .9], LEAF, i, False)
            rnd = random.Random(2)
            for i in range(26):
                x = -52 + i * 4.2
                y0 = -84 + abs(x) * .42 + rnd.uniform(-4, 4)
                n = rnd.uniform(26, 48)
                pts = [(x, y0), (x + x * .07, y0 + n * .5), (x + x * .05 + rnd.uniform(-2, 2), y0 + n)]
                p.limb(pts, [3, 2.6, .9], LEAF[:1] + LEAF[1:5] + [LEAF[4 + (i % 3 == 0)]], i, False)
        else:
            for i, (x, y) in enumerate(tips):
                p.limb([(x, y), (x + x * .12, y + 12), (x + x * .1, y + 26)], [1.6, 1.2, .6], bark, i, False)
                drip(p, x + x * .1, y + 22, 9, .3, i)
    return p.image()


SOLID = {"tank": 34, "pump": 26, "flare": 15, "pipe": 0, "drums": 20}
YARD = [("tank", 31.6, 11.8), ("tank", 43.2, 13.2), ("flare", 42.2, 4.2), ("pump", 38.6, 2.4), ("drums", 30.7, 17.4), ("drums", 40.8, 17.8), ("pump", 16.6, 11.2), ("drums", 10.8, 12.4),
        ("pipe", 27.8, 13.4), ("pipe", 27.8, 16.0), ("drums", 33.6, 32.6), ("drums", 2.6, 28.8), ("pump", 3.2, 24.0), ("tank", 30.6, 3.2), ("pipe", 17.6, 25.4), ("pump", 43.4, 34.6), ("drums", 27.4, 24.8)]


def main():
    import gen_living_ways as ways
    ways.plants()
    ground = {}
    for name, season in (("well", "Summer"), ("sick", "Autumn")):
        for f in (0, 1):
            im = g.ground(season, f).convert("RGB")
            if name == "sick":
                im = tar_ground(im, f)
            ways.paint("basin", im, name == "well").save(g.OUT / f"basin_{name}_{f}.png")
    for kind in [*SOLID, "willow"]:
        for name in ("sick", "well"):
            make(kind, name == "well").save(g.OUT / f"{kind}_{name}.png")
    for f in range(4):
        a = np.asarray(Image.open(g.OUT / f"fall_{f}.png").convert("RGBA")).astype(float)
        lum = np.clip((a[..., :3].mean(-1) - 70) / 170, 0, 1)
        pal = np.array([rgb(c) for c in TAR[1:]], float)
        k = np.clip(lum * 3.4, 0, 3.99)
        lo = k.astype(int)
        a[..., :3] = pal[lo] + (pal[lo + 1] - pal[lo]) * (k - lo)[..., None]
        Image.fromarray(a.astype(np.uint8), "RGBA").save(g.OUT / f"tar_fall_{f}.png")
    # Sauces y guadua, ningún roble: es tierra de río.
    trees = ["willow", "guadua", "willow", "guadua", "oak3"][:4]
    src = random.Random(8)
    props = place(src, trees)
    for p in props:  # En la orilla crece junco, no el pasto alto del Bosque.
        if p["k"].startswith("grass"):
            p["k"] = f"grassreed{int(p['k'][-1]) % 3}"
    props = ways.settle("basin", props)
    solid = []
    for y in range(H):
        solid.append("".join("L" if (x, y) in g.LADDERS else "B" if g.BRIDGE[0] <= x < g.BRIDGE[0] + 5 and y in (22, 23) else "F" if (x, y) in g.FACES
                             else "W" if (x, y) in g.WATER else "2" if (x, y) in g.M2 else "1" if (x, y) in g.M1 else "0" for x in range(W)))
    data = {"w": W, "h": H, "tile": T, "cells": solid, "falls": [[22, 4, 3], [22, 18, 2]], "bridge": g.BRIDGE, "cave": g.CAVE, "props": sorted(props, key=lambda p: p["y"])}
    data["canopy"] = canopies(data["props"])
    (g.ROOT / "data/world/living_basin.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(props), "adornos")


TALL = ("oak3", "pine", "guadua", "shack", "shack2", "willow", "tank", "pump", "flare")


def canopies(props):
    grid = np.zeros((H * 4, W * 4), int)
    art = {}
    for p in props:
        if p["k"] not in TALL:
            continue
        if p["k"] not in art:
            art[p["k"]] = np.maximum(*[np.asarray(Image.open(g.OUT / f"{p['k']}_{s}.png").convert("RGBA"))[..., 3] for s in ("sick", "well")]) > 60
        m = art[p["k"]]
        h, w = m.shape
        for x in np.nonzero(m.any(0))[0]:
            y = m[:, x].argmax()
            gx = (p["x"] - w // 2 + x) // 8
            if 0 <= gx < W * 4:
                grid[max(0, (p["y"] - h + y + 5) // 8):max(0, (p["y"] + 7) // 8), gx] = 1
    return ["".join(map(str, r)) for r in grid]


def place(rnd, trees):
    """La refinería primero, después el bosque alrededor de lo que se camina."""
    out, used = [], []
    room = g.clearing()
    free = lambda x, y: 0 <= y < H + 2 and (x, y) not in g.WATER and (x, y) not in g.FACES and (x, y) not in g.DIRT
    for k, x, y in YARD:
        out.append({"k": k, "x": int(x * T), "y": int(y * T), "r": SOLID[k]})
        used.append((x * T, y * T, 74 if k in ("tank", "pump") else 52))
    size = {}
    for k in set(trees):
        im = Image.open(g.OUT / f"{k}_well.png").convert("RGBA")
        size[k] = im.getchannel("A").getbbox() + im.size

    def add(kind, x, y, r, gap):
        if any((x - a) ** 2 + (y - b) ** 2 < max(gap, c if gap > 30 else c * .6) ** 2 for a, b, c in used):
            return
        out.append({"k": kind, "x": int(x), "y": int(y), "r": r})
        used.append((x, y, gap))

    def shades(kind, x, y):
        x0, y0, x1, _, w, h = size[kind]
        return any((a, b) in room for a in range(int((x - w / 2 + x0 - 11) // 16), int((x - w / 2 + x1 + 11) // 16) + 1) for b in range(int((y - h + y0) // 16), int((y + 4) // 16) + 1))
    for i in range(7000):
        x, y, kind = rnd.uniform(0, W * T), rnd.uniform(40, H * T + 40), rnd.choice(trees)
        if all(free(int(x // T) + a, int(y // T)) for a in (-1, 0, 1)) and not shades(kind, x, y):
            add(kind, x, y, 11, 44 if i > 2500 else 56)
    for i in range(1500):
        x, y = rnd.uniform(8, W * T - 8), rnd.uniform(20, H * T - 4)
        cx, cy = int(x // T), int(y // T)
        if not (free(cx, cy) and free(cx, int((y - 14) // T))):
            continue
        trail = any((cx + i, cy + j) in g.DIRT | g.LADDERS for i in (-1, 0, 1) for j in (-1, 0, 1))
        wet = any((cx + a, cy + b) in g.WATER for a in (-1, 0, 1) for b in (-1, 0, 1))
        roll = rnd.random()
        if wet and roll < .6:
            add(f"grass{rnd.randrange(4)}", x, y, 0, 13)
        elif wet and roll < .8:
            add("fern", x, y, 0, 30)
        elif roll < .06 and not trail:
            add(f"bush{rnd.randrange(3)}", x, y, 9, 34)
        elif roll < .13 and not trail:
            add(f"rock{rnd.randrange(1, 4)}", x, y, 11, 46)
        elif roll < .18 and not trail:
            add("stump", x, y, 9, 40)
        elif roll < .42:
            add(f"flower{rnd.randrange(4)}", x, y, 0, 18)
    for px, py, n in ((9, 25.4, 16), (15.5, 24.6, 10), (17, 16, 12), (3, 17, 10), (30, 25.6, 10)):
        for _ in range(n):
            x, y = (px + rnd.gauss(0, 1.5)) * T, (py + rnd.gauss(0, .8)) * T
            if free(int(x // T), int(y // T)) and free(int(x // T), int((y - 10) // T)):
                add(f"grass{rnd.randrange(4)}", x, y, 0, 13)
    for x, y in ((18.4, 29), (20, 31.6), (26.4, 28.6), (28.6, 31), (22.5, 33.6), (5.6, 12.4)):
        out.append({"k": "lily", "x": int(x * T), "y": int(y * T), "r": 0})
    return out


if __name__ == "__main__":
    main()
