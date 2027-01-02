"""Valdehoja: un pueblo andino con plaza de piedra, una ceiba en el medio, casas de balcón y terrazas de cultivo al norte.

Reutiliza el terreno de gen_living_forest.py con otro trazado. El pueblo sana en círculo desde la ceiba.
Escribe assets/world/living/{village_*,casa*,capilla,ceiba,...}.png y data/world/living_village.json.
"""
import json
import math
import random
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
import gen_living_forest as g
import gen_living_basin as b
from gen_living_home import (ASHW, BRICK, GOLD, GREY, INK, LIME, SLATE, boards, by_board, creeper, door, flowers, ground, lantern, plaster, post, railing, rect, roof, smoke, stones, under, window)
from gen_living_monster import BARK, CHAR, LEAF, Page, reach, rgb, wave

W, H, T = 54, 36, 32


def box(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def disc(cx, cy, rx, ry):
    return {(x, y) for x in range(W) for y in range(H) if ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2 < 1}


edge2 = lambda x: -6
edge1 = lambda x: next(y for a, y in ((8, -6), (9, -2), (10, 2), (12, 6), (38, 8), (42, 7), (99, 5)) if x < a)
g.W, g.H, g.edge2, g.edge1 = W, H, edge2, edge1
g.M2, g.M1 = set(), {(x, y) for x in range(W) for y in range(H) if y <= edge1(x)}
g.LADDERS = box(16, 9, 17, 10)
g.FALL_CELLS = {(x, y) for x in range(34, 37) for y in (9, 10)}
g.BRIDGE = (33, 20)
g.CAVE = g.HOLLOW = (-9, -9)
river = box(34, 0, 36, 8) | box(34, 11, 36, 24) | box(33, 24, 35, 28) | box(32, 28, 34, 35)
g.WATER = river
PLAZA, YARD = disc(20.5, 20.5, 8.6, 5.4), disc(45, 20.6, 6.2, 4.8)
path = box(4, 0, 5, 19) | box(4, 19, 13, 21) | PLAZA | YARD | box(28, 20, 40, 21) | box(16, 11, 17, 16) | box(14, 5, 32, 7) | box(20, 25, 21, 32) | box(8, 31, 32, 32) | box(44, 9, 45, 16) | box(41, 8, 47, 11)
g.DIRT = path - g.WATER
g.FACES = g.faces()
BEDS = [(15.6 + i * 2.4, 3.6) for i in range(4)]
g.CLEAR = [(20.5, 20.5, 8.8), (45, 20.6, 6.4), (23, 4.4, 6.4), (16.5, 4, 3.2), (30, 4.6, 3.4), (17, 13, 2.4), (11, 17, 3), (30, 17, 3), (44.5, 9.6, 4), (10, 30, 3), (30, 30, 3), (5, 9, 2)]
CAL = {"": (["#4a1418", "#8c2c2c", "#b8443a", "#d8644c", "#f08c68", "#ffbc94"], ["#1c3028", "#2c5c48", "#3e8060", "#5ca47c", "#8cc89c", "#c8ecc4"]),
       "2": (["#14304c", "#205c88", "#3480b0", "#54a4cc", "#8cccdf", "#d0f0f4"], ["#141c38", "#24407c", "#3560a4", "#5084c4", "#84b0dc", "#c4dcf0"]),
       "3": (["#4a2a10", "#a06414", "#d49420", "#f0b830", "#ffdc60", "#fff4b0"], ["#3a1420", "#742838", "#a03c48", "#c45c5c", "#e08c80", "#f8c0b0"]),
       "4": (["#24204c", "#4a3c80", "#6c58a8", "#907cc8", "#b8a8e0", "#e0d8f8"], ["#143038", "#1f5a64", "#2f8890", "#48b0b0", "#80d4c8", "#c8f4e4"])}
LIMED = ["#2c2028", "#6a5650", "#8a7468", "#a89080", "#c0a894", "#d8c4ac"]
OLD = ["#201820", "#443638", "#5e4c4a", "#7c645e", "#9a8074", "#b89c8c"]


def casa(p, well, kind):
    """Dos pisos encalados, balcón corrido de madera pintada y teja de barro."""
    band, wood = CAL[kind] if well else (ASHW, CHAR)
    lime, tile = (LIME, BRICK) if well else (LIMED, OLD)
    k = len(kind) and int(kind)
    ground(p, 74, well, "#5a4038")
    x0, x1 = -58, 58
    plaster(p, x0, x1, -78, 0, lime, k + 1, () if well else ((-34, -20, 11), (30, -58, 9), (8, -66, 7)))
    p.ink(rect(p, x0, x1, -13, 0), band[2]); p.ink(rect(p, x0, x1, -14, -14), band[4]); p.ink(rect(p, x0, x1, -5, -5), band[1])
    for s in (-1, 1):
        stones(p, s * 57 - 3, s * 57 + 3, -78, 0, GREY if not well else ["#4a3a38", "#8c7468", "#ac9484", "#ccb4a0", "#e4d0bc", "#f8ecdc"], k, 7)
    door(p, 0, 0, 11, 33, wood, lime, well, True)
    for i, x in enumerate((-33, 33)):
        window(p, x, -24, 8, 9, wood, well, wood if well else None, k + i if well else None, not well)
    # Balcón: tres puertas al corredor, baranda y canecillos.
    for i, x in enumerate((-34, 0, 34)):
        door(p, x, -45, 8, 24, wood, lime, well)
    boards(p, x0 - 5, x1 + 5, -46, -42, ["#3a2220", "#74483a", "#94604a", "#b47e60", "#d09c7a", "#e8c09c"] if well else ASHW, 12, True, 2)
    for x in range(x0, x1 + 1, 14):
        p.limb([(x, -41), (x, -37)], [2, 1.2], wood, 0, False)
    under(p, x0, x1, -41, 5)
    for x in (-60, -30, 30, 60):
        post(p, x, -82, -45, wood, 2, 1)
    railing(p, -60, 60, -45, wood, 11)
    if not well:  # A la baranda le faltan barrotes.
        p.px[rect(p, 12, 26, -55, -47)] = 0
        plaster(p, 12, 26, -55, -47, lime, 3)
    roof(p, x0 + 6, x1 - 6, -122, -80, 18, tile, "tile", k + 2, () if well else ((22, -100, 11), (-32, -92, 6)), 3)
    p.limb([(x0 + 5, -121), (x1 - 5, -121)], [2.8, 2.8], tile, 0, False)
    under(p, x0, x1, -77, 6)
    if well:
        for i, x in enumerate(range(-52, 60, 26)):
            boards(p, x - 8, x + 8, -47, -43, BARK, 4, True, i); flowers(p, x - 8, x + 8, -47, i + k, 5)
        creeper(p, [(-55, -30, 7), (-57, -44, 6), (-56, -60, 5)] if k % 2 else [(55, -30, 7), (57, -44, 6), (56, -60, 5)], k)
        flowers(p, -54, -20, 3, k, 6); flowers(p, 20, 54, 3, k + 1, 6)
    lantern(p, 17, -28, well); lantern(p, -17, -28, well)


def capilla(p, well):
    """Capilla doctrinera: espadaña con cuatro campanas y portón de arco."""
    lime, tile, wood = (LIME, BRICK, ["#2a1610", "#5a3020", "#7c4428", "#a05e38", "#c4804c", "#e4a870"]) if well else (LIMED, OLD, CHAR)
    ground(p, 76, well, "#5a4038")
    plaster(p, -58, 58, -64, 0, lime, 5, () if well else ((40, -40, 10),))
    roof(p, -50, 50, -96, -60, 16, tile, "tile", 3, () if well else ((-36, -78, 9),), 2)
    under(p, -58, 58, -57, 6)
    q = (p.y <= 0) & (p.y >= -150 + np.abs(p.x) * .9) & (np.abs(p.x) < 34 - 3 * np.sin(np.clip((p.y + 150) / 30, 0, 3)))
    plaster(p, -31, 31, -112, 0, lime, 2, () if well else ((-18, -40, 8),))
    top = (np.hypot(p.x / 31, (p.y + 112) / 34) < 1) & (p.y < -110)
    p.edge(top, lime[0]); p.ink(top, lime[3]); p.ink(top & (p.x < 0), lime[4])
    trim = ["#7c5a30", "#b08440", "#d8ac58", "#f0d080", "#fff0b8", "#ffffff"] if well else ASHW
    for y in (-68, -108):
        p.limb([(-33, y), (33, y)], [2.2, 2.2], trim, 0, False)
    for x in (-31, 31):
        p.limb([(x, -112), (x, 0)], [2.4, 2.4], trim, 0, False)
    for i, (x, y) in enumerate(((-15, -76), (15, -76), (0, -116))):
        a = (np.abs(p.x - x) < 9) & (p.y <= y) & (np.hypot(p.x - x, np.minimum(0, p.y - y + 14)) < 9) & (p.y > y - 24)
        p.edge(a, trim[1]); p.ink(a, "#243a54" if well else "#120e18")
        bell(p, x, y - 4, 6.5, GOLD if well else ["#1c1a1a", "#3a3830", "#54503e", "#706a4e", "#908860", "#b0a878"])
    c = GOLD if well else GREY
    p.limb([(0, -146), (0, -160)], [1.6, 1.6], c, 0, False); p.limb([(-5, -155), (5, -155)], [1.6, 1.6], c, 0, False)
    door(p, 0, 0, 14, 40, wood, trim, False, True)
    for r in range(3):
        p.dots([(int(8 * math.cos(a) * (1 + r)), int(-52 + 3 * math.sin(a))) for a in np.arange(0, 6.3, .2 / (1 + r))][:0], INK)
    for s in (-1, 1):
        window(p, s * 45, -30, 6, 10, trim, well, None, 2 + s if well else None, not well)
    stones(p, -20, 20, 0, 5, GREY, 1, 10)
    if well:
        flowers(p, -54, -22, 4, 1, 6); flowers(p, 22, 54, 4, 2, 6)
        creeper(p, [(-54, -20, 7), (-56, -38, 6)], 3)


def bell(p, x, y, r, pal):
    m = (np.abs(p.x - x) < r * (.52 + .5 * np.clip((p.y - y) / (r * 1.6) + .9, 0, 1) ** 2.2)) & (p.y > y - r * 1.4) & (p.y < y + r * .4)
    p.edge(m, INK)
    t = 3.4 - (p.x - x) / r * 1.6
    p.px[m] = np.array([[*rgb(c), 255] for c in pal], np.uint8)[np.clip(np.rint(t), 1, 5).astype(int)[m]]
    p.ink(m & (np.abs(p.y - y + r * .1) < .8), pal[1])
    p.ink(np.hypot(p.x - x, p.y - y - r * .6) < 1.7, pal[1])


def ceiba(p, well):
    """La ceiba de la plaza: tronco con aletas y copa ancha en pisos."""
    pal = ["#2a2220", "#5c5044", "#807060", "#a09080", "#c0b09c", "#dcd0bc"] if well else ["#1c181e", "#3c363a", "#544c4e", "#6e6464", "#8a7e7c", "#a49894"]
    p.ink(np.hypot(p.x / 58, (p.y - 1) / 11) < 1, "#3a3424" if well else "#1e1a22")
    for i, a in enumerate((172, 140, 90, 40, 8)):
        q = reach(0, -14, a, 42)
        p.limb([(0, -40), (q[0] * .55, -14), (q[0], min(9, q[1] + 8))], [12, 8, 2.5], pal, i)
    p.limb([(0, -4), (2, -50), (-2, -96), (0, -126)], [17, 14, 11, 7], pal, 1)
    for i, (x, y) in enumerate(((-54, -128), (52, -132), (-30, -152), (30, -156), (-66, -112), (68, -112))):
        p.limb([(0, -92), (x * .5, -112), (x, y)], [6, 4.5, 2], pal, i)
    if not well:
        for i, (x, y) in enumerate(((-72, -136), (74, -138), (-44, -170), (12, -172), (46, -170), (-86, -114), (88, -108))):
            p.limb([(x * .7, -128), (x, y)], [2.2, .8], pal, i, False)
        rnd = random.Random(4)
        for i in range(34):
            x, y = rnd.uniform(-84, 84), rnd.uniform(-166, -112)
            p.limb([(x, y), (x + 3, y + 2)], [2.4, 1.2], ["#2a1c18", "#5a4030", "#7c5a3c", "#a07848", "#c49c60", "#dcbc80"], i, False)
        return
    rnd = np.random.default_rng(3)
    for (x, y, r) in ((-66, -122, 27), (66, -124, 27), (0, -122, 30), (-38, -146, 30), (38, -148, 30), (0, -164, 32)):
        ox, oy = p.x - x, p.y - y
        m, tone = np.zeros(ox.shape, bool), np.zeros(ox.shape)
        lobes = [(.8 * r * math.cos(a), .5 * r * math.sin(a), .48 * r) for a in np.arange(8) * math.tau / 8 + rnd.random()] + [(0, 0, .72 * r), (-.2 * r, -.3 * r, .4 * r)]
        for lx, ly, lr in sorted(lobes, key=lambda q: -q[1]):
            qx, qy = ox - lx, oy - ly
            inside = np.hypot(qx, qy * 1.12) <= lr
            tone = np.where(inside, 2.9 - (qx * .6 + qy * .9) / lr * 1.1 - (lx * .4 + ly * .8) / r * 1.3, tone)
            m |= inside
        tone = tone + ((np.round(ox + x) * 3 + np.round(oy) * 5) % 11 < 2) * .8 - ((np.round(ox) * 7 + np.round(oy + y) * 3) % 13 < 2) * .7
        p.edge(m, LEAF[0])
        p.px[m] = np.array([[*rgb(c), 255] for c in LEAF], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]
    for i in range(26):
        x, y = int(rnd.uniform(-80, 80)), int(rnd.uniform(-178, -108))
        p.dots([(x + c, y + d) for c in (0, 1) for d in (0, 1)], ("#ffffff", "#ffb8c8", "#ffe588")[i % 3])


def stall(p, well):
    """Toldo del mercado, con canastos de lo que da la tierra."""
    ground(p, 42, well, "#5a4038")
    wood = BARK if well else CHAR
    for x in (-32, 32):
        p.limb([(x, 0), (x, -50)], [2, 2], wood, 0, False)
    boards(p, -34, 34, -18, 0, wood, 9, True, 4)
    boards(p, -37, 37, -21, -18, wood, 14, False, 2)
    for i in range(9):
        x = -36 + i * 8
        m = rect(p, x, x + 7, -58, -40) | ((np.hypot(p.x - x - 3.5, p.y + 40) < 4) & (p.y > -41))
        c = (("#cf4038", "#f6eed8") if well else ("#4a3c40", "#6e6260"))[i % 2]
        p.edge(m, INK); p.ink(m, c); p.ink(m & (p.y < -55), "#ffffff" if well and i % 2 else "#ec6a4a" if well else "#7c706c")
    if well:
        for i, (x, pal) in enumerate(((-24, GOLD), (-8, ["#4a1418", "#8c2c2c", "#cf4038", "#ec6a4a", "#ffa070", "#ffd0b8"]), (8, LEAF), (24, ["#30141c", "#6c2850", "#a04078", "#c868a0", "#e89cc4", "#ffd0e4"]))):
            for k in range(6):
                p.limb([(x - 5 + k % 3 * 5, -24 - k // 3 * 3), (x - 4 + k % 3 * 5, -24 - k // 3 * 3)], [2.6, 2.6], pal, k, False)
            boards(p, x - 8, x + 8, -23, -18, ["#4a2a10", "#8a5a28", "#b07c3c", "#d0a058", "#e8c480", "#fce4ac"], 3, True, i)


def oven(p, well):
    """Horno de barro de Rosa."""
    ground(p, 32, well, "#5a4038")
    clay = ["#3a1c14", "#7c4028", "#a45c38", "#c87c4c", "#e4a06c", "#f8c898"] if well else ASHW
    stones(p, -26, 26, -12, 0, GREY, 2, 9)
    m = (np.hypot(p.x / 25, (p.y + 12) / 27) < 1) & (p.y < -11)
    p.edge(m, INK)
    p.px[m] = np.array([[*rgb(c), 255] for c in clay], np.uint8)[np.clip(np.rint(3.3 - (p.x * .06 + (p.y + 26) * .07)), 1, 5).astype(int)[m]]
    q = (np.hypot(p.x / 9, (p.y + 12) / 13) < 1) & (p.y < -11)
    p.edge(q, clay[1]); p.ink(q, "#120c10")
    if well:
        p.ink(q & (np.hypot(p.x / 7, (p.y + 11) / 8) < 1), "#ec7a2c"); p.ink(q & (np.hypot(p.x / 4, (p.y + 11) / 5) < 1), "#ffdc60")
        smoke(p, 6, -40)


def board(p, well):
    """Tablón de encargos, con techito y papeles clavados."""
    wood = BARK if well else CHAR
    for x in (-17, 17):
        p.limb([(x, 0), (x, -40)], [2, 2], wood, 0, False)
    boards(p, -21, 21, -35, -11, wood, 8, False, 3)
    roof(p, -20, 20, -47, -38, 5, BRICK if well else OLD, "tile", 1)
    for i, (x, y, w, h) in enumerate(((-15, -31, 9, 12), (-3, -29, 10, 13), (9, -32, 9, 10))):
        m = rect(p, x, x + w, y, y + h)
        p.edge(m, "#5a3c28"); p.ink(m, "#fbf1dc" if well else "#b0a090")
        for k in range(3):
            p.ink(rect(p, x + 2, x + w - 2 - k, y + 3 + k * 3, y + 3 + k * 3), "#8a6a54")
        p.dots([(x + w // 2, y), (x + w // 2 + 1, y)], "#cf4038")


def lamp(p, well):
    iron = ["#14121a", "#2c2a34", "#444250", "#605e6c", "#84828e", "#acaab4"]
    p.limb([(0, 0), (0, -44)], [1.8, 1.4], iron, 0); p.limb([(-4, 0), (4, 0)], [2, 2], iron, 0, False)
    m = rect(p, -4, 4, -56, -45)
    p.edge(m, iron[0]); p.ink(m, "#ffd870" if well else "#3a3440")
    p.ink(m & (np.abs(p.x) < 2) & (p.y > -54), "#fff8d8" if well else "#4a4450")
    p.limb([(-5, -57), (5, -57)], [1.6, 1.6], iron, 0, False); p.limb([(0, -59), (0, -61)], [1.5, 1], iron, 0, False)


def fence(p, well):
    wood = BARK if well else CHAR
    for y in (-14, -7):
        p.limb([(-15, y), (15, y - 1)], [1.6, 1.6], wood, y, False)
    for x in (-12, 0, 12):
        p.limb([(x, 0), (x, -19)], [2.2, 1.8], wood, x, True)


ART = {"casa": (150, 146, (75, 132)), "capilla": (150, 176, (75, 162)), "ceiba": (208, 214, (104, 196)), "stall": (90, 72, (45, 64)), "oven": (72, 82, (36, 70)), "board": (56, 58, (28, 54)), "lamp": (20, 70, (10, 66)), "fence": (36, 28, (18, 24))}


def bells(k):
    """El bastidor de las cuatro campanas de la terraza. k es la que suena."""
    p = Page(120, 74, (60, 66))
    p.ink(np.hypot(p.x / 54, (p.y - 1) / 6) < 1, "#4a3830")
    for x in (-50, 50):
        p.limb([(x, 0), (x, -56)], [3, 3], BARK, x, True)
    p.limb([(-54, -54), (54, -54)], [3.4, 3.4], BARK, 1, True)
    for i in range(4):
        x = -34 + i * 23
        s = 3 * (k == i + 1)
        r = 11 - i * 1.7
        p.limb([(x, -51), (x + s, -44)], [1.2, 1.2], BARK, 0, False)
        bell(p, x + s, -44 + r * 1.35, r, GOLD if k == i + 1 else ["#38240c", "#7c5418", "#ac7c24", "#d4a434", "#f0c854", "#ffec98"])
    return p.image()


def finds():
    """Lo que piden los vecinos, a 28 por 28, y la semilla antigua."""
    red = ["#4a1418", "#8c2c2c", "#cf4038", "#ec6a4a", "#ffa070", "#ffd0b8"]
    p = Page(28, 28, (14, 14))
    p.limb([(4, 4), (-4, 7), (0, 11), (-7, 13)], [1, 1, 1, 1], GOLD, 0, False)
    m = np.abs(p.x - 2) * 1.15 + np.abs(p.y + 3) < 9.5
    p.edge(m, INK); p.ink(m, red[2]); p.ink(m & (p.x < 2), red[3]); p.ink(m & ((np.abs(p.x - 2) < .6) | (np.abs(p.y + 3) < .6)), "#fff0c0")
    out = {"kite": p}
    p = Page(28, 28, (14, 14)); bell(p, 0, 5, 9, GOLD); p.limb([(-3, -9), (3, -9)], [1.6, 1.6], BARK, 0, False); out["cowbell"] = p
    p = Page(28, 28, (14, 14))
    p.limb([(-4, 9), (-7, 1)], [4, 1], LEAF, 0); p.limb([(4, 9), (8, 0)], [4, 1], LEAF, 1); p.limb([(0, 8), (0, -10)], [5, 3], GOLD, 0)
    for i in range(6):
        for j in (-1, 0, 1):
            p.dots([(j * 3 + a, -8 + i * 3 + c) for a in (0, 1) for c in (0, 1)], ("#7a3078", "#cf4038", "#ffdc60", "#e88030")[(i * 2 + j) % 4])
    out["cob"] = p
    p = Page(28, 28, (14, 14))
    for i, (x, y, r) in enumerate(((2, 2, 9), (-3, -1, 6.5), (-7, -3, 4), (-10, -5, 2.4))):
        p.limb([(x, y), (x + .5, y)], [r, r], ["#5a2430", "#a85060", "#e08878", "#f8b89c", "#ffe0c8", "#ffffff"], i)
    m = np.hypot((p.x - 5) / 4, (p.y - 4) / 6) < 1
    p.edge(m, "#a85060"); p.ink(m, "#7c2c44"); out["conch"] = p
    p = Page(28, 28, (14, 14)); p.limb([(-10, 9), (10, -9)], [2.8, 2.4], ["#3a2410", "#7c5424", "#b0843c", "#d4ac5c", "#f0d088", "#fff0c0"], 0)
    for i in range(5):
        p.dots([(-4 + i * 3, 3 - i * 3), (-3 + i * 3, 3 - i * 3)], INK)
    p.limb([(-7, 6), (-5, 4)], [3, 3], red, 0, False); out["flute"] = p
    p = Page(28, 28, (14, 14)); p.limb([(0, 6), (0, 0), (0, -5)], [6, 7, 2], ["#4a2a10", "#8a5a28", "#b8843c", "#dcac5c", "#f4d48c", "#fff4c8"], 0)
    p.limb([(-3, -5), (3, -5)], [1.6, 1.6], red, 0, False); p.limb([(0, -7), (4, -11)], [2, 1], LEAF, 0, False); p.limb([(0, -7), (-4, -10)], [2, 1], LEAF, 1, False); out["pouch"] = p
    return out


def canal(bend, wet):
    """Pieza de acequia de 40 por 40: recta de arriba abajo, o codo de arriba a la derecha."""
    p = Page(40, 40, (20, 20))
    m = rect(p, -19, 18, -19, 18)
    p.edge(m, INK)
    stones(p, -19, 18, -19, 18, ["#3a3034", "#6e605c", "#8c7c74", "#a89a8c", "#c4b8a6", "#e0d6c4"], 3 + bend, 10)
    q = (np.abs(p.x + .5) < 7) & (p.y < 19) if not bend else (np.abs(np.hypot(p.x - 19, p.y + 19) - 19.5) < 7)
    q &= m
    p.edge(q, "#2c2428")
    if wet:
        p.ink(q, "#2f8ca4"); p.ink(q & ((p.x * .5 + p.y * .9) % 9 < 1.6), "#8cdce0"); p.ink(q & (np.abs(p.x + .5) < 2 if not bend else np.abs(np.hypot(p.x - 19, p.y + 19) - 19.5) < 2), "#48b4c0")
    else:
        p.ink(q, "#5c4438"); p.ink(q & ((p.x * 3 + p.y * 7) % 17 < 2), "#7c6050")
    return p.image()


def terrain(frame, well):
    season = "Summer" if well else "Autumn"
    im = g.ground(season, frame) if well else g.tint(g.ground(season, frame), .55, (.98, .90, .88))
    import gen_living_ways as ways
    im = ways.paint("village", im, well)
    a = np.asarray(im.convert("RGB")).astype(float)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    # Surcos en contorno: las terrazas de arriba y las huertas de los lados.
    d, water = g.field(g.DIRT | g.LADDERS), g.field(g.WATER | g.FALL_CELLS)
    for x0, y0, x1, y1 in ((10.6, 26, 18.4, 29.6), (23, 26, 30.5, 29.6), (39, 27, 52, 34), (39, 1, 52, 4.4)):
        m = (xx > x0 * T) & (xx < x1 * T) & (yy > y0 * T) & (yy < y1 * T) & (d < -10) & (water < -14)
        e = np.minimum(np.minimum(xx - x0 * T, x1 * T - xx), np.minimum(yy - y0 * T, y1 * T - yy))
        m &= e > 3 * np.sin(xx * .13) + 3 * np.sin(yy * .17) + 5
        r = (yy + 3 * np.sin(xx * .05)) % 18
        pal = ["#3a2420", "#583a2c", "#74503a", "#90684a", "#aa8260", "#c4a07c"] if well else ["#2a2024", "#463638", "#5e4c48", "#766260", "#8e7a74", "#a8948a"]
        ways.table(m, a, 1.2 + np.sin(r / 18 * math.tau) * 1.6 + ways.noise(h, w, 9, 5) * 2, pal)
        if well:
            leaf = m & (np.abs(r - 5 + 2 * np.sin(xx * .7)) < 4) & ((xx + 5 * np.floor((yy + 3 * np.sin(xx * .05)) / 18)) % 13 < 9)
            ways.table(leaf, a, 1.6 + ways.noise(h, w, 5, 6) * 3.4, LEAF)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


SOLID = {"casa": 50, "casa2": 50, "casa3": 50, "casa4": 50, "capilla": 50, "ceiba": 26, "stall": 26, "oven": 22, "board": 12, "lamp": 5, "fence": 0}
SET = [("casa", 11.2, 16.4), ("capilla", 22.4, 14.4), ("casa2", 29.9, 16.6), ("casa3", 13.6, 30.4), ("casa4", 27.8, 30.6), ("ceiba", 20.5, 20.8), ("stall", 14.6, 23.4), ("stall", 26.6, 23.6), ("oven", 25.4, 17.6), ("board", 14.6, 18.4),
       ("lamp", 12.4, 22.4), ("lamp", 28.8, 19.4), ("lamp", 18.4, 16.8), ("lamp", 22.6, 25.8), ("lamp", 38.8, 19.4), ("lamp", 18.6, 7.9), ("lamp", 6.6, 18.6)] + [("fence", 39.6 + i, 26.4) for i in range(12)] + [("fence", 40 + i, 15.4) for i in (0, 1, 2, 3, 6, 7, 8, 9)]


def place(rnd):
    out, used, room = [], [], g.clearing()
    for k, x, y in SET:
        out.append({"k": k, "x": int(x * T), "y": int(y * T), "r": SOLID[k]})
        used.append((x * T, y * T - (30 if k.startswith(("casa", "cap")) else 0), 92 if k.startswith(("casa", "cap")) else 40))
    free = lambda x, y: 0 <= x < W and (x, y) not in g.WATER and (x, y) not in g.FACES and (x, y) not in g.DIRT and (x, y) not in g.LADDERS
    crops = lambda x, y: any(a * T < x < c * T and b0 * T < y < d * T for a, b0, c, d in ((10.4, 25.8, 18.6, 29.8), (22.8, 25.8, 30.7, 29.8), (38.8, 26.8, 52.2, 34.2), (38.8, .8, 52.2, 4.6), (14.4, .2, 33.6, 8.4), (28.4, 17.2, 33, 23), (3, 0, 7, 20)))

    def add(kind, x, y, r, gap):
        if all((x - a) ** 2 + (y - c) ** 2 >= max(gap, q) ** 2 for a, c, q in used):
            out.append({"k": kind, "x": int(x), "y": int(y), "r": r}); used.append((x, y, gap))
    for i in range(2600):
        x, y = rnd.uniform(0, W * T), rnd.uniform(40, H * T + 40)
        c = (int(min(W * T - 1, x) // T), int(min(H * T - 1, y) // T))
        if not all(free(max(0, min(W - 1, c[0] + a)), c[1]) for a in (-1, 0, 1)) or crops(x, y):
            continue
        if any((a, q) in room for a in range(int((x - 46) // 16), int((x + 46) // 16) + 1) for q in range(int((y - 128) // 16), int((y + 4) // 16) + 1)):
            continue
        add(("guasimo", "oak2", "guadua", "guasimo", "oak")[rnd.randrange(5)], x, y, 11, 56)
    for i in range(1900):
        x, y = rnd.uniform(8, W * T - 8), rnd.uniform(20, H * T - 4)
        c = (int(x // T), int(y // T))
        if not free(*c) or not free(c[0], int((y - 14) // T)) or crops(x, y):
            continue
        trail = any((c[0] + p, c[1] + q) in g.DIRT | g.LADDERS for p in (-1, 0, 1) for q in (-1, 0, 1))
        roll = rnd.random()
        if roll < .1 and not trail:
            add(f"bush{rnd.randrange(3)}", x, y, 9, 40)
        elif roll < .14 and not trail:
            add(f"rock{rnd.randrange(1, 4)}", x, y, 11, 56)
        elif roll < .45:
            add(f"flower{rnd.randrange(4)}", x, y, 0, 20)
        elif roll < .6:
            add(f"tuft{rnd.randrange(3)}", x, y, 0, 26)
    for x, y in ((35.3, 5.2), (34.8, 15.2), (35.8, 17.3), (33.8, 26.4), (33.2, 31.6)):
        out.append({"k": "lily", "x": int(x * T), "y": int(y * T), "r": 0})
    return out


def save(job):
    kind, name, f = job
    if kind == "map":
        return terrain(f, name == "well").save(g.OUT / f"village_{name}_{f}.png")
    base = kind.rstrip("234")
    w, h, foot = ART[base]
    p = Page(w, h, foot)
    fn = globals()[base]
    fn(p, name == "well", kind[len(base):]) if base == "casa" else fn(p, name == "well")
    p.image().save(g.OUT / f"{kind}_{name}.png")


def main():
    jobs = [("map", n, f) for n in ("well", "sick") for f in (0, 1)] + [(k, n, 0) for k in SOLID for n in ("well", "sick")]
    with ProcessPoolExecutor(5) as pool:
        list(pool.map(save, jobs))
    sheet = Image.new("RGBA", (120 * 5, 74))
    for k in range(5):
        sheet.paste(bells(k), (k * 120, 0))
    sheet.save(g.OUT / "bells.png")
    for n, p in finds().items():
        p.image().save(g.OUT / f"find_{n}.png")
    tiles = Image.new("RGBA", (80, 80))
    for i in (0, 1):
        for j in (0, 1):
            tiles.paste(canal(i, j), (i * 40, j * 40))
    tiles.save(g.OUT / "canal.png")
    props = place(random.Random(17))
    b.W, b.H, b.TALL = W, H, ("guasimo", "oak", "oak2", "guadua", "casa", "casa2", "casa3", "casa4", "capilla", "ceiba")
    cells = ["".join("L" if (x, y) in g.LADDERS else "B" if g.BRIDGE[0] <= x < g.BRIDGE[0] + 5 and y in (20, 21) else "F" if (x, y) in g.FACES
                     else "W" if (x, y) in g.WATER else "1" if (x, y) in g.M1 else "0" for x in range(W)) for y in range(H)]
    data = {"w": W, "h": H, "tile": T, "cells": cells, "falls": [[34, 8, 2]], "bridge": g.BRIDGE, "cave": g.CAVE, "props": sorted(props, key=lambda p: p["y"])}
    data["canopy"] = b.canopies(data["props"])
    (g.ROOT / "data/world/living_village.json").write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")
    print(len(props), "adornos")


if __name__ == "__main__":
    main()
