"""Las casas: cada región construye con lo que tiene. Troncos en el Bosque, lata en la Cuenca, tabla pintada en la Costa,
bahareque en la Llanura y piedra con paja en la Cumbre. Dos casas por región, enfermas y sanas.

draw(kind, well) devuelve la imagen. Solo, el archivo escribe assets/world/living/{cabin,cabin2,shack,shack2,hut,hut2,home,home2,refuge,refuge2}_*.png
"""
import math
import random
import numpy as np
from gen_living_monster import BARK, CHAR, LEAF, OUT, Page, rgb

INK = "#181018"
GOLD = ["#4a2a10", "#a06414", "#d49420", "#f0b830", "#ffdc60", "#fff4b0"]
STRAW = ["#2c1c18", "#6a4a30", "#947044", "#bc985c", "#dcbe80", "#f4e0ac"]
BRICK = ["#2a1218", "#6e2c28", "#94403a", "#b85c48", "#d8805c", "#f0ac80"]
LIME = ["#3a2e30", "#a08c84", "#c8b8a4", "#e4d8c0", "#f6eed8", "#ffffff"]
GREY = ["#201c26", "#48424c", "#645e66", "#827c82", "#a29c9e", "#c4bebc"]
SLATE = ["#1c2036", "#343c58", "#4c5878", "#6c7c9c", "#94a6c0", "#c4d2e0"]
SNOW = ["#4a5e94", "#7c9ac8", "#a8c4e2", "#d0e2f2", "#eef5fb", "#ffffff"]
TEAL = ["#143038", "#1f5a64", "#2f8890", "#48b0b0", "#80d4c8", "#c8f4e4"]
CORAL = ["#4a1a24", "#963848", "#c8505a", "#e87468", "#f8a088", "#ffd0b8"]
MOSS = ["#1c2c28", "#2c4c34", "#43683c", "#648a48", "#90b058", "#c4d884"]
TIN = ["#1c2028", "#4a5460", "#6c7884", "#90a0a8", "#b8c8cc", "#e4f0f0"]
RUST = ["#26141a", "#5a2c24", "#84442c", "#ac6038", "#cc8450", "#e8ac74"]
MUST = ["#38240c", "#7c5418", "#ac7c24", "#d4a434", "#f0c854", "#ffec98"]
ASHW = ["#1c181e", "#3a3236", "#544a4a", "#706260", "#8c7c76", "#aa9a90"]
FLOWERS = ("#f06a5a", "#ffd23c", "#f0b8cc", "#ffffff")
hashed = lambda *q: (math.sin(sum(v * k for v, k in zip(q, (12.9898, 78.233, 37.719)))) * 43758.5453) % 1


def put(p, m, tone, pal):
    p.px[m] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[np.clip(np.rint(tone), 0, len(pal) - 1).astype(int)[m]]


def rough(p, seed, k=1.0):
    """Grano fijo por píxel, para que ninguna superficie quede lisa."""
    v = np.sin(np.round(p.x) * 12.9898 + np.round(p.y) * 78.233 + seed) * 43758.5453
    return ((v - np.floor(v)) - .5) * k


def rect(p, x0, x1, y0, y1):
    return (p.x >= x0) & (p.x <= x1) & (p.y >= y0) & (p.y <= y1)


def by_board(p, n, seed):
    v = np.sin(n * 12.9898 + seed * 7.1) * 43758.5453
    return (v - np.floor(v)) - .5


def boards(p, x0, x1, y0, y1, pal, wide=7, upright=True, seed=0, light=0.0):
    m = rect(p, x0, x1, y0, y1)
    p.edge(m, pal[0])
    along, across = (p.y, p.x) if upright else (p.x, p.y)
    n = np.floor((across - (x0 if upright else y0)) / wide)
    f = (across - (x0 if upright else y0)) % wide
    grain = np.sin(along * .22 + n * 5 + np.sin(across * 2.2) * 1.2)
    t = 3 + light + by_board(p, n, seed) * 1.5 - (p.x - (x0 + x1) / 2) / max(20, x1 - x0) * .9 + (grain > .86) * .6 - (grain < -.9) * .7
    t = np.where(f < 1, 0.8, np.where(f < 2, t + .7, t))
    put(p, m, t, pal)
    for i in range(int((x1 - x0 if upright else y1 - y0) / wide) + 1):
        for e in (y0 + 3, y1 - 3) if upright else (x0 + 3, x1 - 3):
            q = (x0 + i * wide + 3, e) if upright else (e, y0 + i * wide + 3)
            if x0 < q[0] < x1 and y0 < q[1] < y1:
                p.dots([q], pal[0])
    return m


def logs(p, x0, x1, y0, y1, pal, seed=0):
    """Troncos redondos apilados, con sus cabezas cortadas en las esquinas."""
    h = 9
    m = rect(p, x0, x1, y0, y1)
    p.edge(m, pal[0])
    n, f = np.floor((y1 - p.y) / h), (y1 - p.y) % h
    grain = np.sin(p.x * .17 + n * 9 + np.sin(p.y * 1.4) * 1.5)
    t = 1.4 + np.sin(f / h * math.pi) * 2.2 + (f > h * .55) * .8 + by_board(p, n, seed) * .8 + (grain > .88) * .7 - (grain < -.9) * .9
    put(p, m, np.where(f < 1, 0, t), pal)
    for i in range(int((y1 - y0) / h)):
        for x in (x0 - 2, x1 + 2):
            p.disc(x, y1 - i * h - h / 2, 4.6, 4.2, [pal[0], "#8a5a34" if pal is not CHAR else pal[2], pal[2], "#c89458" if pal is not CHAR else pal[3], "#e4b878"])


def stones(p, x0, x1, y0, y1, pal, seed=0, size=11):
    m = rect(p, x0, x1, y0, y1)
    p.edge(m, pal[0])
    r = np.floor((p.y - y0) / 8)
    off = (r % 2) * size * .5 + by_board(p, r, seed) * 4
    c = np.floor((p.x - x0 + off) / size)
    fx, fy = (p.x - x0 + off) % size, (p.y - y0) % 8
    v = np.sin(c * 12.9898 + r * 78.233 + seed) * 43758.5453
    v = v - np.floor(v)
    t = 2.4 + v * 1.5 - (p.x - (x0 + x1) / 2) / max(24, x1 - x0) * .9 + ((fx < 3) | (fy < 3)) * .7 - ((fx > size - 3) | (fy > 6)) * .7
    put(p, m, np.where((fx < 1) | (fy < 1), 0.6, t), pal)


def plaster(p, x0, x1, y0, y1, pal, seed=0, broken=()):
    m = rect(p, x0, x1, y0, y1)
    p.edge(m, pal[0])
    soft = np.sin(p.x * .11 + seed) + np.sin(p.y * .17 + p.x * .05)
    put(p, m, 3.7 - (p.x - (x0 + x1) / 2) / (x1 - x0) * 1.3 + (soft > 1.3) * .6 - (soft < -1.4) * .7 + rough(p, seed, .5), pal)
    for x, y, r in broken:  # Se cayó el pañete y se ve la caña con barro.
        q = m & (np.hypot(p.x - x, (p.y - y) * 1.2) < r + 2 * np.sin(np.arctan2(p.y - y, p.x - x) * 5 + seed))
        p.edge(q, pal[1]); put(p, q, 2 + (p.y % 5 < 1) * -1.5 + rough(p, seed, 1) + ((p.x + p.y * .3) % 9 < 1.2) * 1.6, ["#3a2220", "#5a382c", "#7a5038", "#9a6c48", "#b88a5c", "#d0a878"])


def roof(p, x0, x1, y0, y1, tilt, pal, kind, seed=0, holes=(), sag=0.0):
    """Techo de frente: angosto arriba, ancho abajo. tilt es cuánto se abre a cada lado."""
    t = np.clip((p.y - y0) / (y1 - y0), 0, 1)
    dip = sag * (1 - ((p.x - (x0 + x1) / 2) / (x1 - x0) * 2) ** 2)
    v = p.y - dip
    fringe = {"straw": 2.4 * np.sin(p.x * .8 + seed) + 1.6 * np.sin(p.x * 1.9), "palm": 3 * np.sin(p.x * .55 + seed) + 2 * np.sin(p.x * 1.4), "tile": 1.6 * np.cos(p.x / 6 * math.tau), "wood": (np.floor(p.x / 7) % 3), "tin": 1.0 * np.cos(p.x / 5 * math.tau)}[kind]
    m = (v >= y0) & (v <= y1 + fringe) & (p.x >= x0 - tilt * t) & (p.x <= x1 + tilt * t)
    mid = (x0 + x1) / 2
    u = (p.x - mid) / ((x1 - x0) / 2 + tilt * t)
    base = 3.4 - u * .9
    if kind == "tile":  # Teja de barro: canales verticales y filas montadas.
        row = np.floor((v - y0) / 8)
        f = (v - y0) % 8
        lane = (u * ((x1 - x0) / 2 + tilt * .5) / 6) % 1
        k = np.sin(lane * u.dtype.type(6.283))
        c = np.floor(u * ((x1 - x0) / 2 + tilt * .5) / 6)
        q = np.sin(c * 12.9 + row * 78.2 + seed) * 43758.5
        tone = base + k * 1.3 + ((q - np.floor(q)) - .5) * 1.3 - (f < 1.4) * 1.6 + (f > 6) * .5
    elif kind == "wood":  # Tejuela de madera, cada una de un largo.
        row = np.floor((v - y0) / 9)
        w = (p.x + (row % 2) * 4 + 400) % 8
        q = np.sin(np.floor((p.x + (row % 2) * 4 + 400) / 8) * 12.9 + row * 78.2 + seed) * 43758.5
        q = q - np.floor(q)
        f = (v - y0 + q * 4) % 9
        tone = base - .2 + (q - .5) * 1.6 - (w < 1) * 1.8 - (f < 1.3) * 1.8 + (f > 7) * .7
    elif kind == "tin":  # Lata ondulada en láminas parchadas.
        sheet = np.floor((p.x + 400) / 21)
        q = np.sin(sheet * 12.9 + np.floor((v - y0) / 19) * 78.2 + seed) * 43758.5
        q = q - np.floor(q)
        tone = base + np.sin(p.x / 5 * math.tau) * .9 + (q - .5) * 1.4 - (((p.x + 400) % 21) < 1) * 1.5 - (((v - y0) % 19) < 1.2) * 1.6
    else:  # Paja o palma: capas con fleco.
        deep = 11 if kind == "palm" else 9
        wavy = v - y0 + 1.8 * np.sin(p.x * .5 + seed)
        row, f = np.floor(wavy / deep), wavy % deep
        fine = np.sin(p.x * 2.4 + row * 3 + u * 9)
        tone = base + (fine > .5) * .8 - (fine < -.6) * .9 - (f > deep - 3) * 1.0 + (f < 3) * .5
    p.edge(m, pal[0])
    put(p, m, np.where(m & (v > y1 + fringe - 1.6), 1, tone), pal)
    p.ink(m & (v < y0 + 3), pal[4]); p.ink(m & (v >= y0 + 3) & (v < y0 + 4), pal[1])
    for x, y, r in holes:
        q = m & (np.hypot((p.x - x) / r, (p.y - y) / (r * .7)) < 1 + .22 * np.sin(np.arctan2(p.y - y, p.x - x) * 6 + seed))
        p.edge(q & m, pal[1]); p.ink(q, "#120c14")
        for i in range(3):
            p.limb([(x - r * .8 + i * r * .7, y - r * .5), (x - r * .6 + i * r * .7, y + r * .6)], [1.2, 1.2], CHAR, i, False)
    return m


def under(p, x0, x1, y, n=5):
    """Sombra del alero sobre la pared."""
    m = rect(p, x0, x1, y, y + n) & (p.px[..., 3] > 0)
    p.px[m, :3] = (p.px[m, :3] * np.array([.52, .46, .58])).astype(np.uint8)


def flowers(p, x0, x1, y, seed=0, tall=3):
    rnd = random.Random(seed)
    for i in range(int((x1 - x0) / 3) + 1):
        x = x0 + i * 3
        p.limb([(x, y), (x + rnd.uniform(-1, 1), y - rnd.uniform(1, tall))], [2, 1.6], LEAF, i, False)
    for i in range(int((x1 - x0) / 3)):
        x, k = x0 + 1 + i * 3, rnd.randrange(3)
        p.dots([(x + a, y - tall + rnd.randrange(3) + b) for a in (0, 1) for b in (0, 1)], FLOWERS[(k + seed) % 4])


def window(p, x, y, w, h, wood, lit, shut=None, bloom=None, broken=False):
    m = rect(p, x - w, x + w, y - h, y + h)
    if shut:
        for s in (-1, 1):
            a = x + s * (w + 5)
            boards(p, a - 3, a + 3, y - h, y + h, shut, 4, False, s)
    p.edge(m, wood[0]); p.ink(m, wood[3])
    q = rect(p, x - w + 2, x + w - 2, y - h + 2, y + h - 2)
    if lit:
        p.ink(q, "#ffcf6a"); p.ink(q & (p.y < y - h * .2), "#ffe9a0"); p.ink(q & (p.x + p.y > x + y + w * .8), "#f0a848")
        p.ink(q & (np.abs(p.x - x) > w - 5) & (p.y < y + h * .1), "#f4f0e4")  # Cortinas.
    else:
        p.ink(q, "#1a141e")
        if not broken:
            p.ink(q & (np.abs(p.x - x + (p.y - y)) < 1.5), "#544a5c")
    p.ink(q & ((np.abs(p.x - x) < .6) | (np.abs(p.y - y) < .6)), wood[2])
    p.ink(rect(p, x - w - 2, x + w + 2, y + h + 1, y + h + 2), wood[4]); p.ink(rect(p, x - w - 2, x + w + 2, y + h + 3, y + h + 3), wood[0])
    if broken:
        for s in (-1, 1):
            p.limb([(x - w - 2, y - s * h * .6), (x + w + 2, y + s * h * .5)], [1.8, 1.8], BARK, s, False)
    if bloom is not None:
        boards(p, x - w - 1, x + w + 1, y + h + 3, y + h + 7, BARK, 3, True, 1)
        flowers(p, x - w, x + w, y + h + 3, bloom)


def door(p, x, y, w, h, pal, wood, lit=False, arch=False):
    top = y - h - (3 if arch else 0)
    m = rect(p, x - w - 2, x + w + 2, top - 2, y)
    p.edge(m, wood[0]); p.ink(m, wood[3]); p.ink(m & (p.x < x - w), wood[4])
    q = rect(p, x - w, x + w, top, y)
    n = np.floor((p.x - x + w) / 4)
    put(p, q, np.where((p.x - x + w) % 4 < 1, 1, 3 + by_board(p, n, x) * 1.2 - (p.y - top) / h * .6), pal)
    for e in (top + 5, y - 6):
        p.ink(q & (np.abs(p.y - e) < 1.2), pal[1])
    if lit:
        r = rect(p, x - 3, x + 3, top + 5, top + 12)
        p.edge(r, wood[0]); p.ink(r, "#ffcf6a")
    p.dots([(x + w - 3, y - h * .45), (x + w - 2, y - h * .45), (x + w - 3, y - h * .45 + 1)], GOLD[4])


def post(p, x, y0, y1, pal, r=2.0, brace=0):
    p.limb([(x, y1), (x, y0)], [r, r], pal, x, True)
    if brace:
        for s in (-1, 1):
            p.limb([(x, y0 + 9), (x + s * 8, y0 + 1)], [1.2, 1.2], pal, s, False)


def railing(p, x0, x1, y, pal, h=11):
    for x in np.arange(x0, x1 + 1, 6):
        p.limb([(x, y), (x, y - h)], [.9, .9], pal, 0, False)
    p.limb([(x0 - 1, y - h), (x1 + 1, y - h)], [1.5, 1.5], pal, 0, False)


def lantern(p, x, y, lit):
    p.dots([(x, y - k) for k in range(5, 9)], INK)
    m = rect(p, x - 2, x + 2, y - 4, y + 2)
    p.edge(m, INK); p.ink(m, "#ffd870" if lit else "#3a3440")
    if lit:
        p.ink(rect(p, x - 1, x, y - 3, y), "#fff8d8")


def creeper(p, spots, seed=0, bloom=True):
    rnd = random.Random(seed)
    for i, (x, y, r) in enumerate(spots):
        for _ in range(6):
            a, b = x + rnd.uniform(-r, r), y + rnd.uniform(-r * .8, r * .8)
            p.limb([(a, b), (a + 1, b - 1)], [r * .36, r * .32], LEAF, i, False)
        if bloom and i % 2 == 0:
            for _ in range(3):
                a, b = x + rnd.uniform(-r, r) * .7, y + rnd.uniform(-r, r) * .6
                p.dots([(a + c, b + d) for c in (0, 1) for d in (0, 1)], FLOWERS[(i + seed) % 4])


def smoke(p, x, y):
    for i, (dx, dy, r) in enumerate(((0, -4, 3), (3, -10, 4), (1, -18, 5))):
        m = np.hypot(p.x - x - dx, p.y - y - dy) < r
        p.ink(m, ("#c4c0c8", "#d8d4d8", "#e8e4e8")[i]); p.ink(m & (p.x < x + dx - 1) & (p.y < y + dy - 1), "#f8f6f4")


def ground(p, w, well, c="#2c4a34"):
    m = np.hypot(p.x / w, (p.y - 1) / 6) < 1
    p.ink(m, c if well else "#241c24")


def cabin(p, well, two):
    """Bosque: cabaña de troncos con techo a dos aguas de frente, tejuela y musgo."""
    log = ["#2a1814", "#54301f", "#7a482a", "#a0663a", "#c08a50", "#dcb070"] if well else CHAR
    shingle = ["#1c1a20", "#3e3a34", "#5a5444", "#787056", "#988e68", "#b8ac80"] if well else ASHW
    ground(p, 74, well)
    if not two:  # Ala lateral.
        logs(p, 26, 62, -30, 0, log, 4)
        window(p, 45, -15, 7, 7, BARK, well, bloom=5 if well else None, broken=not well)
        roof(p, 24, 58, -56, -28, 10, shingle, "wood", 5, () if well else ((48, -42, 7),))
        under(p, 24, 64, -26, 4)
    x0, x1 = (-46, 24) if not two else (-34, 34)
    mid = (x0 + x1) / 2
    logs(p, x0, x1, -40, 0, log, 1)
    # Frontón de tablas bajo el pico del techo.
    peak = -96
    half = (x1 - x0) / 2 + 12
    tri = (p.y < -38) & (p.y > peak + 8) & (np.abs(p.x - mid) < (p.y - peak) / (-34 - peak) * half - 8)
    p.edge(tri, log[0])
    n = np.floor((p.x + 400) / 6)
    put(p, tri, np.where((p.x + 400) % 6 < 1, 1, 3 + by_board(p, n, 3) * 1.6 - (p.x - mid) / 60), log)
    window(p, mid, -57, 6, 7, BARK, well, broken=not well)
    for s in (-1, 1):  # Las dos aguas, en franja gruesa de tejuela.
        a = (p.x - mid) * s
        d = (p.y - peak) - a * (-30 - peak) / half
        m = (a >= -.5) & (a <= half + 3) & (d >= -4) & (d <= 15)
        p.edge(m, shingle[0])
        k = a + p.y * .4
        q = np.sin(np.floor(k / 7) * 12.9 + np.floor(d / 6) * 78.2) * 43758.5
        q = q - np.floor(q)
        put(p, m, 3.3 - s * .7 + (q - .5) * 1.7 - (k % 7 < 1) * 1.6 - (d % 6 < 1) * 1.3 + (d < -2) * 1.2 - (d > 12) * 1.6, shingle)
    if well:
        rnd = random.Random(3)
        for _ in range(16):  # Musgo posado en el techo.
            s = rnd.choice((-1, 1)); a = rnd.uniform(4, half)
            y = peak + a * (-30 - peak) / half + rnd.uniform(-2, 7)
            p.limb([(mid + s * a - 3, y), (mid + s * a + 3, y + s * 1)], [2.4, 1.8], MOSS, _, False)
        for s, a in ((-1, 34), (1, 25)):
            y = peak + a * (-30 - peak) / half - 3
            p.limb([(mid + s * a, y), (mid + s * a, y - 5)], [1.4, 1.2], LIME, 0, False); p.limb([(mid + s * a - 3, y - 6), (mid + s * a + 3, y - 6)], [2.6, 2.6], CORAL, 0, False); p.dots([(mid + s * a - 2, y - 7), (mid + s * a + 2, y - 6)], "#ffffff")
    else:
        q = np.hypot((p.x - mid - 22) / 10, (p.y + 66) / 9) < 1 + .25 * np.sin(np.arctan2(p.y + 66, p.x - mid - 22) * 6)
        p.ink(q, "#120c14"); p.limb([(mid + 16, -76), (mid + 28, -56)], [1.4, 1.4], CHAR, 0, False)
    # Chimenea de piedra por fuera.
    cx = x0 - 8 if not two else x1 + 8
    stones(p, cx - 8, cx + 7, -84, 0, GREY, 2, 8); stones(p, cx - 10, cx + 9, -90, -84, GREY, 5, 9)
    if well:
        smoke(p, cx, -92); creeper(p, [(cx - 5, -8, 8), (cx + 4, -26, 7), (cx - 4, -44, 6), (cx + 3, -60, 5)], 2)
    # Porche.
    boards(p, x0 - 1, x1 + 1, -1, 7, BARK if well else CHAR, 8, True, 6)
    door(p, mid, -1, 9, 27, ["#1c2c24", "#2c5038", "#3e7048", "#58905a", "#84b470", "#bcd898"] if well else CHAR, BARK, well)
    window(p, mid + (23 if not two else 22), -20, 6, 7, BARK, well, bloom=2 if well else None, broken=not well)
    if two:
        window(p, mid - 22, -20, 6, 7, BARK, well, bloom=4 if well else None, broken=not well)
    under(p, x0, x1, -39, 3)
    railing(p, x0 + 1, mid - 13, 6, BARK if well else CHAR); railing(p, mid + 13, x1 - 1, 6, BARK if well else CHAR)
    lantern(p, mid - 14, -22, well)
    for i in range(6):  # Leña bajo el alero.
        p.disc((52 if not two else -50) + (i % 3) * 7 + (i > 2) * 3 - (7 if i > 2 else 0) * 0, 2 - (i > 2) * 7, 3.8, 3.6)
    if well:
        flowers(p, x0 - 4, x0 + 12, 11, 7, 5)


def shack(p, well, two):
    """Cuenca: casa de obreros hecha con láminas, sobre pilotes, con su tanque."""
    walls = (TEAL, MUST, TIN) if well else (GREY, RUST, ASHW)
    tin = TIN if well else RUST
    beam = BARK if well else CHAR
    ground(p, 72, well, "#264a48")
    for x in (-52, -28, 0, 26, 50):
        post(p, x, -16, 4, beam, 2.6)
    for a, c in ((-52, -28), (26, 50)):
        p.limb([(a, 2), (c, -12)], [1.2, 1.2], beam, 0, False)
    boards(p, -58, 58, -20, -13, beam, 8, True, 3)
    cuts = ((-50, -14, 0), (-14, 18, 1), (18, 48, 2)) if not two else ((-46, -4, 2), (-4, 40, 0))
    for x0, x1, k in cuts:  # Cada pared es de una lámina distinta.
        m = rect(p, x0, x1, -60, -21)
        p.edge(m, walls[k][0])
        rust = np.sin(p.x * .3 + p.y * .11 + k * 4) + np.sin(p.y * .21 + k)
        put(p, m, 3 + np.sin(p.x / 4 * math.tau) * .8 - ((p.y + 60) % 20 < 1) * 1.6 - (p.x - x0) / 70 + rough(p, k, .4), walls[k])
        put(p, m & (rust > (1.72 if well else 1.1)), 2.6 + np.sin(p.x / 4 * math.tau) * .7, RUST)
        for y in (-57, -24):
            p.dots([(x, y) for x in range(int(x0) + 3, int(x1), 7)], INK)
    window(p, -32 if not two else -26, -42, 8, 7, tin, well, CORAL if well else None, 3 if well else None, not well)
    window(p, 33 if not two else 22, -42, 7, 7, tin, well, None, 1 if well else None, not well)
    door(p, 2 if not two else -2, -20, 8, 28, CORAL if well else ASHW, beam, well)
    roof(p, -46, 44, -88, -60, 16, tin, "tin", 2, () if well else ((22, -73, 8),), 2)
    under(p, -52, 50, -57, 4)
    # Terraza, escalera y tanque de lluvia.
    railing(p, -56, -14, -15, beam); railing(p, 14, 56, -15, beam)
    for i in range(5):
        p.limb([(-6, -12 + i * 4.4), (10, -12 + i * 4.4)], [1.4, 1.4], beam, i, False)
    for x in (-7, 11):
        p.limb([(x, -15), (x, 8)], [1.3, 1.3], beam, 0, False)
    tx = 30 if not two else -28
    for x in (tx - 9, tx + 9):
        post(p, x, -94, -78, beam, 1.4)
    m = rect(p, tx - 13, tx + 13, -116, -92)
    pal = ["#143050", "#2460a0", "#3a84c4", "#64acdc", "#a0d4f0", "#e0f6ff"] if well else ASHW
    p.edge(m, pal[0]); put(p, m, 3.6 - (p.x - tx) / 9 - ((p.y + 116) % 8 < 1) * 1.5, pal); p.limb([(tx - 11, -117), (tx + 11, -117)], [2, 2], pal, 0, False)
    p.limb([(tx + 13, -96), (tx + 19, -88), (tx + 19, -62)], [1.4, 1.4, 1.4], tin, 0, False)
    ax = -34 if not two else 30  # Antena y ropa tendida.
    p.limb([(ax, -86), (ax, -112)], [.9, .8], tin, 0, False)
    for i in range(3):
        p.limb([(ax - 8 + i * 2, -111 + i * 5), (ax + 8 - i * 2, -111 + i * 5)], [.7, .7], tin, 0, False)
    if well:
        for i, pal in enumerate((CORAL, LIME, MUST)):
            x = 20 + i * 12
            p.limb([(x, -26), (x, -17 + i % 2 * 2)], [3.6, 3.8], pal, i, False)
        p.dots([(x, -29 + round(1.5 * math.sin((x - 14) / 36 * math.pi))) for x in range(14, 52)], INK)
        creeper(p, [(-54, -10, 7), (-55, -26, 7), (-52, -42, 6), (-50, -58, 7), (-40, -64, 6), (54, -12, 6)], 4)
        for x in (-46, -38, -30):
            flowers(p, x, x + 6, -88, x, 6)
    else:
        for x, y, n in ((-44, -84, 20), (6, -86, 24), (36, -80, 16)):
            p.ink((np.abs(p.x - x) < 1.2) & (p.y > y) & (p.y < y + n) & (p.px[..., 3] > 0), RUST[1])


def hut(p, well, two):
    """Costa: palafito de tablas pintadas, techo de palma en dos alturas y hamaca."""
    paint = (TEAL, CORAL)[two] if well else ["#241e28", "#4e4850", "#6c646a", "#8a8284", "#a8a09e", "#c8c0ba"]
    trim = LIME if well else ASHW
    wood = ["#2c1c1e", "#5a4038", "#80604e", "#a48468", "#c8a888", "#e8d0b0"]
    palm = STRAW if well else ["#241a1c", "#4a3c36", "#685648", "#88745e", "#a69078", "#c4b094"]
    ground(p, 74, well, "#a88a5c")
    for x in (-56, -34, -10, 14, 36, 56):
        post(p, x, -14, 5, wood, 2.8)
        p.ink((np.abs(p.x - x) < 3) & (p.y > 0) & (p.y < 5) & (p.px[..., 3] > 0), "#3c5a50" if well else "#3a3440")
    boards(p, -62, 62, -20, -12, wood, 9, True, 2)
    boards(p, -44, 34, -56, -21, paint, 7, False, 5)
    p.ink(rect(p, -44, 34, -25, -22), trim[3]); p.ink(rect(p, -44, 34, -22, -22), trim[1])
    for x in (-44, 34):
        p.ink(rect(p, x - 2, x + 2, -56, -21), trim[4]); p.ink(rect(p, x + 2, x + 2, -56, -21), trim[1])
    door(p, -6, -20, 9, 28, MUST if well else ASHW, trim, well)
    window(p, -28, -39, 7, 7, trim, well, (CORAL, TEAL)[two] if well else None, 2 if well else None, not well)
    window(p, 18, -39, 7, 7, trim, well, (CORAL, TEAL)[two] if well else None, 6 if well else None, not well)
    # Techo bajo ancho y otro encima.
    roof(p, -44, 40, -82, -52, 20, palm, "palm", 1, () if well else ((20, -66, 9),))
    under(p, -46, 36, -49, 5)
    roof(p, -20, 18, -110, -84, 14, palm, "palm", 4, () if well else ((-8, -96, 6),))
    p.limb([(-22, -111), (20, -111)], [3, 3], palm, 0, False)
    for x in (-18, 0, 17):
        p.limb([(x - 3, -108), (x, -114), (x + 3, -108)], [1.1, 1.3, 1.1], wood, 0, False)
    # Corredor con hamaca.
    for x in (42, 60):
        post(p, x, -58, -18, wood, 1.8)
    m = (p.x > 42) & (p.x < 60) & (np.abs(p.y - (-40 + 10 * np.sin((p.x - 42) / 18 * math.pi))) < 1 + 4 * np.sin(np.clip((p.x - 42) / 18, 0, 1) * math.pi))
    p.edge(m, INK); n = np.floor((p.x + p.y) / 3) % 3
    put(p, m, 3 + n * .6, CORAL if well else ASHW)
    railing(p, -60, -20, -15, trim if well else wood)
    for i in range(4):
        p.limb([(-15, -11 + i * 5), (4, -11 + i * 5)], [1.6, 1.6], wood, i, False)
    if two:  # Boyas y tabla de remar.
        p.limb([(-56, 6), (-52, -46)], [3.4, 2.4], MUST if well else ASHW, 0, False); p.limb([(-55, -10), (-54, -30)], [1, 1], CORAL if well else GREY, 0, False)
    for i, pal in enumerate((CORAL, LIME, TEAL)):
        x, y = 26 + i * 6, -14 + (i % 2) * 4
        p.limb([(x, y), (x, y + 3)], [2.8, 2.6], pal if well else ASHW, i, False)
    lantern(p, 8, -40, well)
    if well:
        flowers(p, -60, -46, 8, 3, 5)
        for i in range(9):  # Guirnalda de conchas.
            p.dots([(-40 + i * 9, -47 + (i % 2)), (-39 + i * 9, -47 + (i % 2)), (-40 + i * 9, -46 + (i % 2))], ("#ffffff", "#ffc0b0")[i % 2])


def home(p, well, two):
    """Llanura: bahareque encalado, zócalo de color, corredor con pilares y techo de teja."""
    lime = LIME if well else ["#2c2028", "#6a5650", "#8a7468", "#a89080", "#c0a894", "#d8c4ac"]
    band = (["#4a1418", "#8c2c2c", "#b8443a", "#d8644c", "#f08c68", "#ffbc94"], ["#14304c", "#205c88", "#3480b0", "#54a4cc", "#8cccdf", "#d0f0f4"])[two] if well else ASHW
    tile = BRICK if well else ["#201820", "#443638", "#5e4c4a", "#7c645e", "#9a8074", "#b89c8c"]
    wood = ["#1c3028", "#2c5c48", "#3e8060", "#5ca47c", "#8cc89c", "#c8ecc4"] if well and not two else BARK if well else CHAR
    ground(p, 80, well, "#54382c")
    # Cocina a un lado, más baja.
    s = 1 if not two else -1
    k0, k1 = sorted((s * 40, s * 72))
    plaster(p, k0, k1, -34, 0, lime, 3, () if well else ((s * 60, -18, 8),))
    p.ink(rect(p, k0, k1, -8, 0), band[2]); p.ink(rect(p, k0, k1, -9, -9), band[4])
    window(p, s * 57, -21, 6, 5, wood, well, broken=not well)
    roof(p, k0 - 2, k1 + 2, -54, -32, 5, tile, "tile", 4)
    under(p, k0, k1, -30, 4)
    stones(p, s * 62 - 6, s * 62 + 6, -76, -50, BRICK if well else GREY, 3, 7)
    if well:
        smoke(p, s * 62, -78)
    x0, x1 = (-66, 42) if not two else (-42, 66)
    mid = (x0 + x1) / 2
    plaster(p, x0, x1, -50, 0, lime, 1, () if well else ((mid - 36, -26, 9), (mid + 30, -38, 10)))
    p.ink(rect(p, x0, x1, -11, 0), band[2]); p.ink(rect(p, x0, x1, -12, -12), band[4]); p.ink(rect(p, x0, x1, -4, -4), band[1])
    door(p, mid, 0, 10, 31, wood, lime, well)
    for i, x in enumerate((mid - 30, mid + 30)):
        window(p, x, -27, 8, 9, wood, well, wood if well else None, 3 + i if well else None, not well)
    roof(p, x0 + 14, x1 - 14, -94, -46, 20, tile, "tile", 1, () if well else ((mid + 26, -70, 10), (mid - 34, -60, 6)), 3)
    under(p, x0, x1, -42, 7)
    p.limb([(x0 + 13, -93), (x1 - 13, -93)], [2.6, 2.6], tile, 0, False)
    # Corredor: piso, pilares, chambrana y materas colgadas.
    boards(p, x0 - 4, x1 + 4, 0, 7, ["#3a2220", "#74483a", "#94604a", "#b47e60", "#d09c7a", "#e8c09c"] if well else ASHW, 12, True, 2)
    posts = [x0 + 2, mid - 17, mid + 17, x1 - 2]
    for x in posts:
        post(p, x, -44, 3, wood, 2.1, 1)
        p.ink(rect(p, x - 3, x + 3, 1, 4), GREY[3])
    railing(p, posts[0] + 3, posts[1] - 3, 4, wood, 10); railing(p, posts[2] + 3, posts[3] - 3, 4, wood, 10)
    if well:
        for i, x in enumerate((mid - 33, mid + 33, x0 + 11, x1 - 11)):
            p.dots([(x, y) for y in range(-43, -37)], INK)
            p.limb([(x - 2, -35), (x + 2, -35)], [2.4, 2.4], BRICK, 0, False); flowers(p, x - 5, x + 5, -36, i, 5)
        flowers(p, x0 - 6, x0 + 14, 11, 4, 6); flowers(p, x1 - 12, x1 + 4, 11, 1, 6)
        for i in range(4):  # Ristra de mazorcas.
            p.limb([(mid + 14, -38 + i * 5), (mid + 14, -35 + i * 5)], [2, 1.2], GOLD, i, False)
    lantern(p, mid - 14, -24, well)


def refuge(p, well, two):
    """Cumbre: piedra gruesa, techo de paja hasta media pared y nieve encima."""
    from gen_living_peak import CANVAS, WOOL, cap
    stone = SLATE if well else GREY
    straw = STRAW if well else ["#221a1c", "#46382e", "#64523e", "#847054", "#a48e6e", "#c4ae8a"]
    beam = BARK
    ground(p, 76, well, "#56443e")
    s = 1 if not two else -1
    a, c = sorted((s * 36, s * 68))
    stones(p, a, c, -26, 0, stone, 7, 12)  # Corral cubierto.
    q = rect(p, a + 7, c - 7, -20, 0)
    p.edge(q, beam[0]); p.ink(q, "#1a141e")
    for i in range(3):
        p.limb([(a + 7, -4 - i * 6), (c - 7, -4 - i * 6)], [1.3, 1.3], beam, i, False)
    roof(p, a - 2, c + 2, -48, -24, 5, straw, "straw", 3)
    x0, x1 = (-56, 38) if not two else (-38, 56)
    mid = (x0 + x1) / 2
    stones(p, x0, x1, -44, 0, stone, 1, 13)
    for x in (x0, x1):  # Contrafuertes.
        stones(p, x - 6, x + 6, -30, 3, stone, 4, 9)
    door(p, mid, 2, 9, 29, (WOOL, TEAL)[two] if well else beam, beam, True, True)
    for x in (mid - 27, mid + 27):
        window(p, x, -22, 6, 6, beam, True, None, None)
        p.ink(rect(p, x - 9, x + 9, -32, -30), stone[4])
    roof(p, x0 + 20, x1 - 20, -96, -38, 32, straw, "straw", 1, () if well else ((mid + 24, -62, 8),), 2)
    under(p, x0, x1, -34, 6)
    for i in range(7):  # Cumbrera amarrada con horcones cruzados.
        x = x0 + 24 + i * (x1 - x0 - 48) / 6
        p.limb([(x - 4, -88), (x + 4, -100)], [1.3, 1], beam, i, False); p.limb([(x + 4, -88), (x - 4, -100)], [1.3, 1], beam, i, False)
    cx = mid + 24 * s
    stones(p, cx - 8, cx + 8, -112, -84, stone, 6, 8); stones(p, cx - 10, cx + 10, -116, -111, stone, 2, 10)
    smoke(p, cx, -118)
    bx = x0 - 9 if not two else x1 + 9
    for i in range(9):  # Leña y ruana secándose.
        p.disc(bx - 7 + (i % 3) * 7, 3 - (i // 3) * 7, 3.8, 3.6)
    p.dots([(x, -36 + round(2 * math.sin((x - a) / (c - a) * math.pi))) for x in range(int(a), int(c))], INK)
    lantern(p, mid + 14, -18, True)
    if well:
        u = np.abs(p.x - mid) / ((x1 - x0) / 2)
        edge = -72 + 5 * np.sin(p.x * .22) + 3 * np.sin(p.x * .61) + u * 10
        m = (p.y > -97) & (p.y < edge) & (np.abs(p.x - mid) < (x1 - x0) / 2 - 20 + (p.y + 96) / 58 * 32) & (np.abs(p.x - cx) > 10)
        p.edge(m & (p.px[..., 3] > 0), SNOW[1]); p.ink(m, SNOW[4]); p.ink(m & (p.y > edge - 3), SNOW[2]); p.ink(m & (p.x > mid + 20) & (p.y < edge - 3), SNOW[3]); p.ink(m & (p.y < -93), SNOW[5])
        cap(p, (a + c) / 2, -46, 17, 5, 1); cap(p, cx, -115, 9, 4, 2); cap(p, bx, -13, 11, 4, 3)
        for i in range(8):
            x = x0 + 4 + i * 12
            p.limb([(x, -35), (x, -29 + i % 3 * 2)], [1.5, .4], ["#1c3a64", "#4c9cc4", "#84cce0", "#c0ecf0", "#ffffff", "#ffffff"], i, False)
    x = (a + c) / 2
    p.limb([(x - 6, -30), (x - 6, -20)], [4, 4.4], WOOL if well else ASHW, 0, False); p.limb([(x + 6, -30), (x + 6, -21)], [4, 4.4], CANVAS if well else GREY, 0, False)


KINDS = {"cabin": cabin, "shack": shack, "hut": hut, "home": home, "refuge": refuge}


def draw(kind, well):
    p = Page(184, 156, (92, 142))
    KINDS[kind.rstrip("2")](p, well, kind.endswith("2"))
    return p.image()


def main():
    for kind in KINDS:
        for k in (kind, kind + "2"):
            for name in ("sick", "well"):
                draw(k, name == "well").save(OUT / f"{k}_{name}.png")


if __name__ == "__main__":
    main()
