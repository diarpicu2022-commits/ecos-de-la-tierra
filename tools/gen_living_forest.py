"""Bosque vivo: hornea el terreno en alturas (enfermo y sano) y sus adornos.

Fuentes: assets/source/lpc (LPC Revised, OGA-BY 3.0) y assets/source/pixellab.
Escribe assets/world/living/ y data/world/living_forest.json.
"""
import json
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent
LPC = ROOT / "assets/source/lpc"
PL = ROOT / "assets/source/pixellab"
OUT = ROOT / "assets/world/living"
T, W, H = 32, 46, 34
FACE2, FACE1 = 3, 2


def edge2(x):
    return 5 if x < 11 else 3 if x < 20 else 4 if x < 27 else 5


def edge1(x):
    return 19 if x < 10 else 17 if x < 19 else 19 if x < 34 else 17


M2 = {(x, y) for x in range(W) for y in range(H) if y <= edge2(x)}
M1 = {(x, y) for x in range(W) for y in range(H) if y <= edge1(x)}
FALLS = [(28, 5, FACE2), (28, 19, FACE1)]
LADDERS = {(x, y) for x in (7, 8) for y in range(6, 9)} | {(x, y) for x in (13, 14) for y in range(18, 20)}
CAVE = (37, 6)
HOLLOW = (3, 6)  # Boca de La Raíz Hueca.
BRIDGE = (26, 13)
WATER = {(x, y) for x in range(28, 31) for y in range(0, 6)}
WATER |= {(x, y) for x in range(28, 31) for y in range(9, 20)} | {(x, y) for x in range(27, 32) for y in range(9, 11)}
WATER |= {(x, y) for x in range(28, 31) for y in range(22, 27)} | {(x, y) for x in range(24, 38) for y in range(26, 31)}
WATER |= {(x, y) for x in range(27, 35) for y in range(31, 34)} | {(x, y) for x in range(19, 23) for y in range(10, 12)}


# Esquinas comidas para que el agua y el claro no queden cuadrados.
WATER -= {(24, 26), (25, 26), (24, 27), (24, 30), (37, 26), (36, 26), (37, 27), (37, 30), (36, 30)}
WATER |= {(32, 25), (33, 25), (32, 26), (22, 28), (23, 28), (23, 29), (22, 29), (23, 27)} | {(x, 25) for x in (26, 27)}
FALL_CELLS = {(x + i, y + k) for x, y, f in ((28, 5, 3), (28, 19, 2)) for i in range(3) for k in range(1, f + 1)}


def _path():
    d = set()

    def box(x0, y0, x1, y1):
        d.update((x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1))
    box(8, 27, 9, 33); box(8, 26, 14, 28); box(13, 20, 14, 28)
    box(13, 13, 14, 17); box(7, 9, 8, 14); box(7, 13, 27, 14); box(31, 13, 36, 14)
    box(34, 10, 43, 15); box(35, 9, 42, 9); box(36, 16, 41, 16); box(7, 2, 8, 5); box(4, 2, 8, 3)
    d -= {(34, 10), (35, 9), (42, 9), (43, 10), (34, 15), (43, 15), (43, 14), (36, 16), (8, 26), (9, 26), (4, 3)}
    d |= {(44, 12), (44, 11), (10, 29), (10, 30), (18, 12), (19, 12), (23, 15), (24, 15)}
    return d - WATER


DIRT = _path()


def load(path):
    return Image.open(path).convert("RGBA")


def cut(sheet, x, y, w=1, h=1):
    return sheet.crop((x * T, y * T, (x + w) * T, (y + h) * T))


def ring(cell, cells):
    x, y = cell

    def has(a, b):
        p = (x + a, y + b)
        return p in cells or not (0 <= p[0] < W and 0 <= p[1] < H)
    cx = 0 if not has(-1, 0) else 2 if not has(1, 0) else 1
    cy = 0 if not has(0, -1) else 2 if not has(0, 1) else 1
    return cx, cy, has


def faces():
    out = {}
    for mask, depth, edge in ((M2, FACE2, edge2), (M1, FACE1, edge1)):
        for x in range(W):
            for k in range(1, depth + 1):
                out[(x, edge(x) + k)] = (k, depth, mask)
    return out


FACES = faces()


def ground(season, frame):
    sh = lambda n: load(LPC / "Terrain" / f"{n} ({season}).png")
    gd, gs, mt, ft = sh("Grass-Dirt"), sh("Grass-Shallows"), sh("Mountain"), sh("Mountain, Features")
    vines = sh("Mountain, Vines")
    dirt = load(LPC / "Terrain/Dirt (Non-Winter).png")
    img = Image.new("RGBA", (W * T, H * T))
    rnd = random.Random(11)
    grass = {(x, y) for x in range(W) for y in range(H)} - DIRT

    def put(im, x, y):
        img.alpha_composite(im, (x * T, y * T))
    for y in range(H):
        for x in range(W):
            c = (x, y)
            roll, pick = rnd.random(), rnd.randrange(3)
            if c in DIRT:
                put(cut(dirt, pick, 1), x, y)
                continue
            cx, cy, has = ring(c, grass)
            put(cut(gd, 1, 1), x, y) if (cx, cy) == (1, 1) else put(cut(dirt, 1, 1), x, y)
            tile = cut(gd, cx, cy)
            if (cx, cy) == (1, 1):
                if roll < 0.34:
                    tile = cut(gd, pick, 5)
                for d, q in {(1, 1): (0, 3), (-1, 1): (1, 3), (1, -1): (0, 4), (-1, -1): (1, 4)}.items():
                    if not has(*d):
                        put(cut(dirt, 1, 1), x, y)
                        tile = cut(gd, *q)
            put(tile, x, y)
    # Paredes. El corte en diagonal solo va donde la pared termina de verdad.
    for (x, y), (k, depth, mask) in FACES.items():
        def solid(nx):
            return not 0 <= nx < W or (nx, y) in mask or (nx, y) in FACES
        col = 0 if not solid(x - 1) else 2 if not solid(x + 1) else 1
        put(cut(mt, col, 8 if k == depth else 3), x, y)
        if col == 1 and (x * 7 + y * 3) % 5 < 2:
            put(cut(ft, 1, 6 if k == depth else 4 + (x + y) % 2), x, y)
    for mask in (M1, M2):
        for (x, y) in mask:
            if mask is M1 and ((x, y) in M2 or (x, y) in FACES):
                continue
            cx, cy, has = ring((x, y), mask)
            if (cx, cy) == (1, 1):
                if not has(1, 1):
                    put(cut(mt, 5, 0), x, y)
                elif not has(-1, 1):
                    put(cut(mt, 6, 0), x, y)
                continue
            put(cut(mt, cx, 5 + cy), x, y)
    for x, y in ((0, 6), (22, 5), (42, 6), (3, 20), (24, 20)):
        put(cut(vines, 0, 0, 3, 3 if y < 10 else 2), x, y)
    for x0, y0 in WATER:
        cx, cy, has = ring((x0, y0), WATER | FALL_CELLS)
        q = (cx, cy)
        if q == (1, 1):
            for d, r in {(1, 1): (0, 6), (-1, 1): (1, 6), (1, -1): (0, 7), (-1, -1): (1, 7)}.items():
                if not has(*d):
                    q = r
        put(cut(gs, q[0] + 3 * frame, q[1]), x0, y0)
    for (x, y) in LADDERS:
        base = y == max(b for a, b in LADDERS if a == x and abs(b - y) < 4)
        put(cut(ft, 2 if x in (7, 13) else 3, 6 if base else 4 + y % 2), x, y)
    for cx, cy in (CAVE, HOLLOW):
        put(cut(ft, 1, 0, 3, 3), cx, cy)
    # Volumen: la pared arroja sombra al pie, y cada altura recibe algo más de luz.
    shade = Image.new("RGBA", img.size)
    d = ImageDraw.Draw(shade)
    for x in range(W):
        for edge, depth in ((edge2, FACE2), (edge1, FACE1)):
            y = (edge(x) + depth + 1) * T
            if (x, edge(x) + depth) in LADDERS:
                continue
            for k in range(16):
                a = int(96 * (1 - k / 16))
                d.line((x * T, y + k - 3, x * T + T - 1, y + k - 3), fill=(24, 14, 44, a))
            top = (edge(x) + 1) * T
            for k in range(10):
                d.line((x * T, top + k + 6, x * T + T - 1, top + k + 6), fill=(24, 14, 44, int(70 * (1 - k / 10))))
    for x in range(W):
        for y in range(H):
            if y > edge1(x) + FACE1:
                d.rectangle((x * T, y * T, x * T + 31, y * T + 31), fill=(20, 22, 60, 26)) if shade.getpixel((x * T + 4, y * T + 20))[3] == 0 else None
            elif y <= edge2(x):
                d.rectangle((x * T, y * T, x * T + 31, y * T + 31), fill=(255, 236, 170, 26))
    img.alpha_composite(shade)
    return img


def tint(im, sat, mul):
    r, g, b, a = im.split()
    rgb = ImageEnhance.Color(Image.merge("RGB", (r, g, b))).enhance(sat)
    r, g, b = rgb.split()
    ch = [c.point(lambda v, m=m: min(255, int(v * m))) for c, m in zip((r, g, b), mul)]
    return Image.merge("RGBA", (*ch, a))


def autumn(im, hue):
    """Pasa las hojas a otro tono y deja la madera como está."""
    out = im.copy()
    px = out.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a and g > r and g > b:
                lum = (r + g * 2 + b) / 4 / 255
                px[x, y] = tuple(min(255, int(h * (0.35 + lum * 1.25))) for h in hue) + (a,)
    return out


def trim(im):
    return im.crop(im.getbbox())


def props():
    o = lambda n: load(LPC / "Terrain Objects" / f"{n}.png")
    oak = trim(load(PL / "obj2/tree_clean.png"))
    burnt = trim(load(PL / "obj/burnt_clean.png"))
    fresh = tint(oak, 1.35, (0.86, 1.08, 0.8))
    well, sick = {}, {}
    well["oak"], sick["oak"] = fresh, autumn(oak, (214, 96, 44))
    well["oak2"], sick["oak2"] = tint(oak.transpose(0), 1.5, (1.05, 1.12, 0.62)), autumn(oak.transpose(0), (190, 58, 46))
    well["oak3"], sick["oak3"] = tint(oak, 1.2, (0.66, 0.98, 0.86)), burnt
    pine = trim(cut(o("Trees, Pine"), 0, 0, 3, 3))
    well["pine"], sick["pine"] = pine, tint(pine, 0.35, (1.15, 0.9, 1.0))
    a, b = o("Bush - Seasonal A"), o("Bush - Seasonal B")
    for i in range(3):
        well[f"bush{i}"], sick[f"bush{i}"] = trim(cut(a, i, 1)), trim(cut(a, i, 2))
    well["berry"], sick["berry"] = trim(cut(b, 0, 1)), trim(cut(b, 1, 2))
    t = o("Bush - Tropical A")
    well["fern"], sick["fern"] = trim(cut(t, 2, 0, 3, 2)), tint(trim(cut(t, 2, 0, 3, 2)), 0.6, (1.2, 0.9, 0.8))
    g = o("Grasses, Tall")
    for i in range(4):
        well[f"grass{i}"], sick[f"grass{i}"] = trim(cut(g, i, 2, 1, 2)), trim(cut(g, i, 4, 1, 2))
    fw, fs = o("Flowers - Wildflowers (Summer)"), o("Flowers - Wildflowers (Autumn)")
    for i in range(4):
        well[f"flower{i}"], sick[f"flower{i}"] = trim(cut(fw, i, 0)), trim(cut(fs, i, 0))
    rk = o("Rocks, Grasslands")
    for n, q in {"rock0": (0, 0, 2, 3), "rock1": (2, 2, 2, 1), "rock2": (4, 2, 1, 1), "rock3": (2, 0, 2, 2)}.items():
        well[n], sick[n] = trim(cut(rk, *q)), tint(trim(cut(rk, *q)), 0.7, (0.95, 0.88, 1.0))
    m = o("Mushrooms")
    for i in range(3):
        well[f"mush{i}"], sick[f"mush{i}"] = trim(cut(m, 3 + i, 1)), trim(cut(m, i, 3))
    k = trim(cut(o("Trees, Trunks"), 4, 0))
    well["stump"], sick["stump"] = k, tint(k, 0.5, (0.8, 0.7, 0.85))
    q = o("Aquatic Plants (Animated)")
    well["lily"], sick["lily"] = trim(cut(q, 0, 0)), tint(trim(cut(q, 0, 0)), 0.3, (0.8, 0.7, 0.7))
    for k in well:  # Mismo lienzo en los dos estados: el tránsito no puede dar un salto.
        w, h = max(well[k].width, sick[k].width), max(well[k].height, sick[k].height)
        for group in (well, sick):
            c = Image.new("RGBA", (w + 12, h))
            c.alpha_composite(group[k], ((w + 12 - group[k].width) // 2, h - group[k].height))
            group[k] = c
    return well, sick


def small_art():
    staff = Image.new("RGBA", (30, 5))
    d = ImageDraw.Draw(staff)
    d.rectangle((0, 1, 29, 3), fill="#4a2a26")
    d.rectangle((1, 1, 28, 1), fill="#d1a068")
    d.rectangle((1, 2, 28, 2), fill="#b27a4c")
    for x in (7, 14, 21):
        d.line((x, 0, x, 4), fill="#6b3f2e")
    d.rectangle((24, 0, 29, 4), fill="#14101c")
    d.rectangle((25, 1, 28, 3), fill="#ffc14d")
    d.point((26, 1), fill="#ffffff")
    staff.save(OUT / "staff.png")
    rows = ("011000110", "122101221", "1W2222221", "122222221", "012222210", "001222100", "000121000", "000010000")
    for n, col in (("full", "#dc4a4c"), ("empty", "#372b42")):
        h = Image.new("RGBA", (9, 8))
        for y, r in enumerate(rows):
            for x, c in enumerate(r):
                if c != "0":
                    h.putpixel((x, y), Image.new("RGBA", (1, 1), {"1": "#14101c", "2": col, "W": "#ffffff" if n == "full" else col}[c]).getpixel((0, 0)))
        h.save(OUT / f"heart_{n}.png")


CLEAR = [(38.5, 12.6, 5.6), (18.5, 24, 4.6), (8.5, 29.5, 2.4), (22.3, 15.6, 3.2), (5.4, 3.4, 2.4), (13.6, 16, 2.2),
         (13.6, 22.5, 2.0), (16.3, 17, 1.6), (16.3, 21, 1.6), (13.2, 26, 2.2), (32, 14, 1.8), (4.8, 10.4, 1.9)]


def clearing():
    """Celdas de 16 px que se caminan: senderos con margen, claros, escaleras y puente."""
    out = set()
    for y in range(H * 2):
        for x in range(W * 2):
            a, b = (x + .5) / 2, (y + .5) / 2
            near = any((int(a + i), int(b + j)) in DIRT | LADDERS for i in (-.5, 0, .5) for j in (-.5, 0, .5))
            bridge = BRIDGE[0] - 1 <= a < BRIDGE[0] + 6 and BRIDGE[1] <= b < BRIDGE[1] + 2
            if near or bridge or any((a - p) ** 2 + (b - q) ** 2 < r * r for p, q, r in CLEAR):
                out.add((x, y))
    return out


def canopies(props):
    """Rejilla de 8 px con lo que tapa cada árbol, de la punta de la copa al pie del tronco."""
    grid = [[0] * (W * 4) for _ in range(H * 4)]
    art = {}
    for p in props:
        if not (p["k"].startswith("oak") or p["k"] == "pine"):
            continue
        if p["k"] not in art:
            art[p["k"]] = [Image.open(OUT / f"{p['k']}_{s}.png").convert("RGBA").getchannel("A") for s in ("sick", "well")]
        a, b = art[p["k"]]
        w, h = a.size
        for x in range(w):
            for y in range(h):
                if a.getpixel((x, y)) > 60 or b.getpixel((x, y)) > 60:
                    gx = (p["x"] - w // 2 + x) // 8
                    for gy in range((p["y"] - h + y + 5) // 8, (p["y"] + 7) // 8):
                        if 0 <= gx < W * 4 and 0 <= gy < H * 4:
                            grid[gy][gx] = 1
                    break
    return ["".join(map(str, r)) for r in grid]


def place(rnd):
    """Los árboles enmarcan. El centro de cada sala queda libre para moverse y pelear."""
    out, used = [], []
    free = lambda x, y: (x, y) not in WATER and (x, y) not in FACES and (x, y) not in DIRT

    def add(kind, x, y, r=0, gap=0):
        if gap and any((x - a) ** 2 + (y - b) ** 2 < gap * gap for a, b in used):
            return False
        out.append({"k": kind, "x": int(x), "y": int(y), "r": r})
        if gap:
            used.append((x, y))
        return True
    oaks = ["oak", "oak2", "oak3", "oak", "pine"]
    room = clearing()
    size = {k: Image.open(OUT / f"{k}_sick.png").convert("RGBA").getchannel("A").getbbox() + Image.open(OUT / f"{k}_sick.png").size for k in set(oaks)}

    def shades(kind, x, y):
        """Nada de lo que se camina puede quedar detrás de una copa."""
        x0, y0, x1, _, w, h = size[kind]
        left, right, top = x - w / 2 + x0 - 11, x - w / 2 + x1 + 11, y - h + y0
        return any((a, b) in room for a in range(int(left // 16), int(right // 16) + 1) for b in range(int(top // 16), int((y + 4) // 16) + 1))
    for i in range(9000):
        x, y = rnd.uniform(0, W * T), rnd.uniform(40, H * T + 40)
        cx, cy = int(x // T), int(y // T)
        kind = oaks[rnd.randrange(5)]
        if not all(free(cx + a, cy) for a in (-1, 0, 1)) or shades(kind, x, y):
            continue
        add(kind, x, y, 11, 40 if i > 3000 else 50)
    for i in range(900):
        x, y = rnd.uniform(8, W * T - 8), rnd.uniform(20, H * T - 4)
        cx, cy = int(x // T), int(y // T)
        if not (free(cx, cy) and free(cx, int((y - 14) // T))):
            continue
        trail = any((cx + i, cy + j) in DIRT | LADDERS for i in (-1, 0, 1) for j in (-1, 0, 1))
        roll = rnd.random()
        wet = any((cx + a, cy + b) in WATER for a in (-1, 0, 1) for b in (-1, 0, 1))
        if wet and roll < 0.25:
            add("fern", x, y, 0, 40)
        elif roll < 0.10 and not trail:
            add(f"bush{rnd.randrange(3)}", x, y, 9, 34)
        elif roll < 0.14 and not trail:
            add("berry", x, y, 9, 34)
        elif roll < 0.20 and not trail:
            add(f"rock{rnd.randrange(1, 4)}", x, y, 11, 46)
        elif roll < 0.24 and not trail:
            add("stump", x, y, 9, 40)
        elif roll < 0.30:
            add(f"mush{rnd.randrange(3)}", x, y, 0, 22)
        elif roll < 0.55:
            add(f"flower{rnd.randrange(4)}", x, y, 0, 18)
    # Manchones de pasto alto: se cortan, así que van juntos y donde se pelea.
    for px, py, n in ((18, 23, 20), (21, 25.5, 14), (5, 23.5, 12), (20, 16.4, 16), (3.5, 16, 12), (24.5, 17.4, 12), (33, 21.5, 12), (15, 2, 10), (40, 22, 14)):
        for _ in range(n):
            x, y = (px + rnd.gauss(0, 1.5)) * T, (py + rnd.gauss(0, 0.8)) * T
            if free(int(x // T), int(y // T)) and free(int(x // T), int((y - 10) // T)) and 0 < x < W * T:
                add(f"grass{rnd.randrange(4)}", x, y, 0, 13)
    for x, y in ((25.2, 27.6), (26.4, 29.2), (33.5, 28.3), (35.6, 29.5), (30.8, 32), (20.2, 11.3)):
        add("lily", x * T, y * T)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, season in (("well", "Summer"), ("sick", "Autumn")):
        for f in (0, 1):
            ground(season, f).convert("RGB").save(OUT / f"ground_{name}_{f}.png")
    well, sick = props()
    for name, group in (("well", well), ("sick", sick)):
        for k, im in group.items():
            im.save(OUT / f"{k}_{name}.png")
    small_art()
    wf = load(LPC / "Terrain/Waterfall.png")
    for f in range(4):
        s = wf.crop((f * 96, 0, f * 96 + 96, 160))
        s.save(OUT / f"fall_{f}.png")
    br = load(LPC / "Structures/Bridge.png")
    deck = Image.new("RGBA", (5 * T, 2 * T))
    left = cut(br, 3, 2, 2, 2)
    deck.alpha_composite(left, (0, 0))
    deck.alpha_composite(left.transpose(0), (3 * T, 0))
    for x in (2 * T - 4, 2 * T + 4):
        deck.alpha_composite(cut(br, 4, 2, 1, 2), (x, 0))
    deck.save(OUT / "bridge.png")
    solid = []
    bx, by = BRIDGE
    for y in range(H):
        row = ""
        for x in range(W):
            c = (x, y)
            if c in LADDERS:
                row += "L"
            elif bx <= x < bx + 5 and y in (by, by + 1):
                row += "B"
            elif c in FACES:
                row += "F"
            elif c in WATER:
                row += "W"
            else:
                row += "2" if c in M2 else "1" if c in M1 else "0"
        solid.append(row)
    data = {"w": W, "h": H, "tile": T, "cells": solid, "falls": FALLS, "bridge": BRIDGE, "cave": CAVE, "hollow": HOLLOW,
            "props": sorted(place(random.Random(5)), key=lambda p: p["y"])}
    data["canopy"] = canopies(data["props"])
    (ROOT / "data/world/living_forest.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(data["props"]), "adornos")


if __name__ == "__main__":
    main()
