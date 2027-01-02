"""Bosque vivo: hornea el terreno en alturas (enfermo y sano) y sus adornos.

Fuentes: assets/source/lpc (LPC Revised, OGA-BY 3.0) y assets/source/pixellab.
Escribe assets/world/living/ y data/world/living_forest.json.
"""
import json
import random
from pathlib import Path
import numpy as np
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


def curve(edge):
    """Alto del borde en cada columna de píxeles. Los escalones se vuelven una curva y la roca ondula un poco."""
    n = W * T
    out = np.array([(edge(x // T) + 1) * T for x in range(n)], float)
    calm = np.ones(n)
    for x in range(1, W):
        a, b = edge(x - 1), edge(x)
        if a != b:
            r = 17 if abs(a - b) == 1 else 25
            k = (np.arange(-r, r) + .5 + r) / (2 * r)
            out[x * T - r:x * T + r] = ((a + 1) + (b - a) * k * k * (3 - 2 * k)) * T
    flat = {x for x, y in LADDERS | FALL_CELLS if edge(x) < y <= edge(x) + 3}
    flat |= {c + i for c, y in (CAVE, HOLLOW) for i in range(3) if edge(c) < y <= edge(c) + 3}
    for x in range(W):
        if x in flat:
            calm[max(0, x * T - 8):x * T + T + 8] = 0
    calm = np.convolve(np.pad(calm, 12, mode="edge"), np.ones(25) / 25, "valid")
    px = np.arange(n)
    return np.rint(out + calm * (1.6 * np.sin(px * .071) + 1.2 * np.sin(px * .173 + 2))).astype(int)


def cliffs(season, foot=(True, True)):
    """Peñascos enteros sobre fondo transparente. Devuelve la imagen, qué es roca y la sombra que arrojan.

    La pared es el borde bajado en vertical, así nunca hay un mosaico cortado en una esquina."""
    sh = lambda n: load(LPC / "Terrain" / f"{n} ({season}).png")
    mt, ft, vines = sh("Mountain"), sh("Mountain, Features"), sh("Mountain, Vines")
    leafy = np.asarray(cut(load(LPC / "Terrain/Mountain (Summer).png"), 1, 7)).astype(int)
    leafy2 = np.asarray(cut(load(LPC / "Terrain/Mountain (Summer).png"), 1, 8)).astype(int)
    summer_ft = load(LPC / "Terrain/Mountain, Features (Summer).png")
    h, w = H * T, W * T
    img, rock, shade = np.zeros((h, w, 4), np.uint8), np.zeros((h, w), bool), np.zeros((h, w))
    yy, xx = np.mgrid[0:h, 0:w]
    green = lambda a: a[..., 1] > a[..., 0] + 6
    lip, wall, base = (np.asarray(cut(mt, 1, r)) for r in (7, 3, 9))
    tuft = np.asarray(cut(mt, 1, 8))
    cracks = [np.asarray(cut(ft, 1, r)) for r in (4, 5)]
    plain = np.asarray(cut(mt, 1, 6))[16, 16, :3]
    fringe = green(leafy) & (np.arange(T)[:, None] >= 15) & (np.abs(lip[..., :3].astype(int) - plain).sum(-1) > 6)
    under = ~green(leafy) & (np.arange(T)[:, None] >= 15)
    flowing = {x for x, y in FALL_CELLS}
    for edge, depth, grass in ((edge1, FACE1, foot[1]), (edge2, FACE2, foot[0])):
        e = curve(edge)
        v = yy - e[None, :]
        slope = np.gradient(np.convolve(np.pad(e.astype(float), 4, mode="edge"), np.ones(9) / 9, "valid"))
        k, r = v // T, v % T
        u = xx % T
        body = (v >= 0) & (v < depth * T)
        last = k == depth - 1
        solid = body & (~last | (base[r, u, 3] > 0))
        px = np.where((last & (base[r, u, 3] > 0))[..., None], base[r, u], wall[r, u])
        crack = body & ~last & (((xx // T) * 7 + (k + 1) * 3) % 5 < 2)
        for q in (0, 1):
            m = crack & ((xx // T + k) % 2 == q) & (cracks[q][r, u, 3] > 0)
            px = np.where(m[..., None], cracks[q][r, u], px)
        # La cara que mira a la izquierda recibe luz y la otra queda en sombra.
        light = np.clip(1 + slope * .17, .74, 1.2)[None, :, None]
        dim = 1 - .30 * np.clip(1 - (v - 3) / 11, 0, 1) * (v >= 3)
        img[solid] = np.dstack([np.clip(px[..., :3] * light * dim[..., None], 0, 255), np.full((h, w), 255)]).astype(np.uint8)[solid]
        rock |= solid
        poured = np.isin(xx // T, [x for x in flowing if (x, edge(x) + 1) in FALL_CELLS])
        steps = np.isin(xx // T, [x for x, y in LADDERS if edge(x) < y <= edge(x) + depth])
        t = v + T
        near = (t >= 15) & (t < T) & ~poured
        ti = np.clip(t, 0, T - 1)
        m = near & under[ti, u]
        img[m] = (lip[ti, u] * np.append(np.ones(3), 1)).astype(np.uint8)[m]
        rock |= m
        m = near & fringe[ti, u] & ~steps
        img[m] = lip[ti, u][m]
        rock &= ~m
        if grass:  # Matas al pie, solo donde abajo hay pasto.
            m = last & body & green(leafy2)[r, u] & (r > 24) & ~steps
            img[m] = tuft[r, u][m]
            rock &= ~m
        # Junto a la escalera la sombra afloja poco a poco, sin escalón.
        ease = np.convolve(np.pad(np.where(steps[0], .5, 1.0), 14, mode="edge"), np.ones(29) / 29, "valid")[None, :]
        d = yy - (e[None, :] + depth * T)
        shade = np.maximum(shade, np.where((d >= -3) & (d < 15), .40 * (1 - (d + 3) / 18.0) * ease, 0))
    out = Image.fromarray(img, "RGBA")
    keep = set(LADDERS) | FALL_CELLS | {(c + i, y + j) for c, y in (CAVE, HOLLOW) for i in range(3) for j in range(3)}
    for edge, depth, spots in ((edge2, FACE2, (0, 22, 42)), (edge1, FACE1, (3, 24))):
        for x in spots:
            y = edge(x) + 1
            if all(edge(max(0, min(W - 1, x + k))) == edge(x) for k in (-1, 3)) and all(edge(x + i) == edge(x) and not any((x + i, y + j) in keep for j in range(depth)) for i in range(3)):
                out.alpha_composite(cut(vines, 0, 0, 3, depth), (x * T, y * T))
    for (x, y) in LADDERS:
        foot_ = y == max(b for a, b in LADDERS if a == x and abs(b - y) < 4)
        left = (x - 1, y) not in LADDERS
        # De la escalera solo se usan los peldaños: la roca de atrás ya está.
        q = (2 if left else 3, 6 if foot_ else 4 + y % 2)
        a = np.asarray(cut(ft, *q)).copy()
        s = np.asarray(cut(summer_ft, *q)).astype(int)
        rung = np.zeros((T, T), bool)
        for r in range(T):
            rung[r] = (s[r, :, 0] > 165) & (s[r, :, 1] > 110) & ~green(s)[r]
        rung |= np.roll(rung, 1, 0)
        if foot_:
            rung[24:] = False
        a[~rung] = 0
        out.alpha_composite(Image.fromarray(a, "RGBA"), (x * T, y * T))
    for cx, cy in (CAVE, HOLLOW):
        mouth = np.asarray(cut(ft, 1, 0, 3, 3)).copy()
        mouth[50:64, 5:91] = mouth[46:48, 5:91].repeat(7, 0)  # La ficha trae un escalón a media altura que partía la boca en dos.
        out.alpha_composite(Image.fromarray(mouth, "RGBA"), (cx * T, cy * T))
    return out, rock, shade


FIELDS = {}


def field(cells, sigma=14.0):
    """Distancia al borde en píxeles, positiva adentro. Sale de suavizar las celdas, así toda esquina queda curva."""
    key = (frozenset(cells), sigma)
    if key in FIELDS:
        return FIELDS[key]
    a = np.zeros((H, W))
    for x, y in cells:
        if 0 <= x < W and 0 <= y < H:
            a[y, x] = 1
    a = np.pad(np.kron(a, np.ones((T, T))), 40, mode="edge")
    g = np.exp(-.5 * (np.arange(-39, 40) / sigma) ** 2)
    g /= g.sum()
    for _ in range(2):
        a = np.array([np.convolve(row, g, "same") for row in a]).T
    z = np.clip(2 * a[40:-40, 40:-40] - 1, -.9995, .9995)
    ln = np.log(1 - z * z)
    p = 2 / (np.pi * .147) + ln / 2
    yy, xx = np.mgrid[0:H * T, 0:W * T]
    wave = 1.5 * np.sin(xx * .061 + yy * .023) + 1.3 * np.sin(yy * .083 - xx * .031 + 2)  # Orilla de tierra, no de regla.
    FIELDS[key] = np.sign(z) * np.sqrt(np.sqrt(p * p - ln / .147) - p) * sigma * 2 ** .5 + wave
    return FIELDS[key]


def brush(sheet, col, q, d):
    """Toma el dibujo del borde de los cuatro mosaicos rectos y lo lleva a lo largo de la curva.

    q es qué tan adentro del mosaico está cada píxel y d la distancia que marca hacia dónde mira el borde."""
    yy, xx = np.mgrid[0:H * T, 0:W * T]
    gy, gx = np.gradient(d)
    q = np.clip(np.floor(q), 0, T - 1).astype(int)
    out = np.zeros((H * T, W * T, 4), np.uint8)
    flat = np.abs(gy) >= np.abs(gx)
    for m, (c, r), row, u in ((flat & (gy >= 0), (1, 0), q, xx % T), (flat & (gy < 0), (1, 2), T - 1 - q, xx % T),
                              (~flat & (gx >= 0), (0, 1), yy % T, q), (~flat & (gx < 0), (2, 1), yy % T, T - 1 - q)):
        out[m] = np.asarray(cut(sheet, col + c, r))[row, u][m]
    return out


def floor(season, frame):
    """Pasto, caminos y agua, también debajo de los peñascos."""
    sh = lambda n: load(LPC / "Terrain" / f"{n} ({season}).png")
    gd, gs = sh("Grass-Dirt"), sh("Grass-Shallows")
    dirt = load(LPC / "Terrain/Dirt (Non-Winter).png")
    img, soil = Image.new("RGBA", (W * T, H * T)), Image.new("RGBA", (W * T, H * T))
    rnd = random.Random(11)
    # El camino sigue por debajo de la escalera y llega hasta la orilla.
    trail = DIRT | LADDERS
    trail |= {(x, y) for x, y in WATER if (x - 1, y) in trail or (x + 1, y) in trail}
    for y in range(H):
        for x in range(W):
            roll, pick = rnd.random(), rnd.randrange(3)
            soil.alpha_composite(cut(dirt, pick, 1), (x * T, y * T))
            near = any((x + i, y + k) in trail | WATER for i in (-1, 0, 1) for k in (-1, 0, 1))
            img.alpha_composite(cut(gd, pick, 5) if roll < .34 and not near else cut(gd, 1, 1), (x * T, y * T))
    a, earth = np.asarray(img).copy(), np.asarray(soil)
    d = -field(trail)  # Positivo dentro del pasto.
    q = d + 3
    a[q < T - 6] = earth[q < T - 6]
    edge = brush(gd, 0, q, d)
    m = (q >= 0) & (q < T - 6) & (edge[..., 3] > 0)
    a[m] = edge[m]
    d = field(WATER | FALL_CELLS)
    q = d + 8
    edge = brush(gs, 3 * frame, q, d)
    # Sobre la tierra solo caen las matas y el barranco, no el pasto liso del mosaico.
    plain = (np.abs(edge[..., :3].astype(int) - np.asarray(cut(gd, 1, 1))[16, 16, :3]).sum(-1) < 6) & (np.abs(a[..., :3].astype(int) - earth[..., :3]).sum(-1) == 0)
    m = (q >= 9) & ~plain
    a[m] = edge[m]
    m = q >= T - 3
    a[m] = np.tile(np.asarray(cut(gs, 1 + 3 * frame, 1)), (H, W, 1))[m]
    return Image.fromarray(a, "RGBA")


def ground(season, frame):
    img = floor(season, frame)
    over, _, shade = cliffs(season)
    a = np.asarray(img).astype(float).copy()
    yy = np.mgrid[0:H * T, 0:W * T][0]
    # Volumen: cada altura recibe algo más de luz.
    low = (yy >= curve(edge1)[None, :] + FACE1 * T)[..., None] * .10
    high = (yy < curve(edge2)[None, :])[..., None] * .10
    a[..., :3] = a[..., :3] * (1 - low) + np.array([20, 22, 60]) * low
    a[..., :3] = a[..., :3] * (1 - high) + np.array([255, 236, 170]) * high
    a[..., :3] = a[..., :3] * (1 - shade[..., None]) + np.array([24, 14, 44]) * shade[..., None]
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
    img.alpha_composite(over)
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
        if not (p["k"].startswith(("oak", "cabin")) or p["k"] == "pine"):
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
    import gen_living_forest as shared  # El mismo módulo que usa ways, no la copia de __main__.
    import gen_living_ways as ways
    assert shared.DIRT == DIRT
    for name, season in (("well", "Summer"), ("sick", "Autumn")):
        for f in (0, 1):
            ways.paint("forest", ground(season, f), name == "well").save(OUT / f"ground_{name}_{f}.png")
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
    data["props"] = sorted(ways.settle("forest", data["props"]), key=lambda p: p["y"])
    data["canopy"] = canopies(data["props"])
    (ROOT / "data/world/living_forest.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(data["props"]), "adornos")


if __name__ == "__main__":
    main()
