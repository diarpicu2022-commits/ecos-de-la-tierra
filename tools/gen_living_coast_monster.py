"""Enemigos de la Costa: animales atrapados en basura y el Gólem de Plástico, hecho de fardos prensados.

Mismo método que gen_living_monster.py: piezas articuladas, cuadro a cuadro y con el contorno de LPC.
Escribe assets/world/living/{golem,reef_guardian,crab_foe,crab,bag_foe,turtle,hook}.png y data/world/living_golem.json.
"""
import json
import math
import random
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from gen_living_monster import BARK, FIRE, IRON, LEAF, OUT, ROOT, Page, bind, reach, rgb, wave

INK = "#15101c"
WHITE = ["#2a2636", "#6e6a80", "#a4a2b4", "#cfced8", "#ecebf0", "#ffffff"]
RED = ["#3a1022", "#7a1e30", "#b03038", "#d84a40", "#f07a58", "#ffb08c"]
BLUE = ["#101c3c", "#1e3a74", "#2c5ca8", "#4484d0", "#74b0ec", "#b4dcff"]
YELLOW = ["#4a2a10", "#96601a", "#cc9020", "#ecb830", "#ffdc60", "#fff4b0"]
PINK = ["#3c1434", "#7c2c5c", "#b84a80", "#e078a0", "#f8a8c0", "#ffd8e0"]
BLACK = ["#0c0912", "#1c1824", "#2c2636", "#40384c", "#5c5268", "#8a8098"]
ROCK = ["#33262e", "#6a5054", "#947468", "#bc9880", "#dcc0a0", "#f4e4c8"]
CORAL = ["#4a1830", "#98324c", "#d0525c", "#f07c6c", "#ffa88c", "#ffd8b8"]
VIOLET = ["#2a1844", "#54327c", "#7c50ac", "#a478d0", "#c8a4ec", "#ecd8ff"]
SHELL = ["#4a2a20", "#8c5438", "#c08050", "#e4ac74", "#f8d4a0", "#fff4dc"]
JUNK = [RED, BLUE, WHITE, YELLOW, WHITE, BLUE, PINK, BLACK]


def bale(p, x, y, w, h, tilt=0.0, seed=0, well=False, straps=True):
    """Fardo prensado: retazos de envases apretados con zuncho. x, y es el centro."""
    c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    u, v = (p.x - x) * c + (p.y - y) * s, -(p.x - x) * s + (p.y - y) * c
    rnd = random.Random(seed)
    rough = 1.3 * np.sin(v * .8 + seed) + .9 * np.sin(u * .7 + seed * 2)
    m = (np.abs(u) <= w / 2 + rough * (np.abs(v) < h / 2 - 2)) & (np.abs(v) <= h / 2 + rough * (np.abs(u) < w / 2 - 2))
    m &= np.abs(u) + np.abs(v) < w / 2 + h / 2 - 4
    if not m.any():
        return m
    n = max(5, int(w * h / 46))
    spots = [(rnd.uniform(-w / 2, w / 2), rnd.uniform(-h / 2, h / 2), rnd.randrange(len(JUNK)), rnd.uniform(-1, 1), rnd.uniform(.55, 1.6)) for _ in range(n)]
    first, second, who = np.full(m.shape, 1e9), np.full(m.shape, 1e9), np.zeros(m.shape, int)
    for i, (a, b, _, lean, thin) in enumerate(spots):
        d = np.hypot((u - a + (v - b) * lean * .5) * thin, (v - b) / thin)
        near = d < first
        second = np.where(near, first, np.minimum(second, d))
        who = np.where(near, i, who)
        first = np.where(near, d, first)
    light = 2.9 - u / (w / 2) * 1.0 - v / (h / 2) * 1.15 + ((who * 7) % 5 - 2) * .28 - (first > 3.2) * .5
    tone = np.clip(np.rint(light), 1, 5).astype(int)
    p.edge(m, INK)
    pals = np.array([[rgb(k) for k in j] for j in ([ROCK] * 5 + [CORAL, ROCK, VIOLET] if well else JUNK)], np.uint8)
    kind = np.array([q[2] for q in spots])[who]
    p.px[m] = np.concatenate([pals[kind, tone], np.full((*m.shape, 1), 255, np.uint8)], -1)[m]
    crack = m & (second - first < .8)
    p.px[crack] = np.concatenate([pals[kind, np.clip(tone - 2, 0, 5)], np.full((*m.shape, 1), 255, np.uint8)], -1)[crack]
    if straps and not well:
        for q in (-w * .25, w * .25):
            p.ink(m & (np.abs(u - q) < 1.1), INK)
            p.ink(m & (np.abs(u - q + .6) < .6) & (v < h * .1), "#8a8098")
    return m


def bottle(p, x, y, ang, n=16, pal=BLUE, r=4.0):
    """Botella: cuerpo con brillo, cuello y tapa de otro color."""
    a, b, c = reach(x, y, ang, n * .62), reach(x, y, ang, n * .84), reach(x, y, ang, n)
    p.limb([(x, y), a, b], [r, r, r * .42], pal, 0, False)
    p.limb([b, c], [r * .5, r * .5], RED if pal is not RED else WHITE, 0, False)
    sx, sy = reach(x, y, ang - 90, r * .4)
    p.dots([reach(sx, sy, ang, k) for k in range(1, int(n * .5))], pal[5])


def coral(p, x, y, ang, n, pal=CORAL, r=3.0, tick=0.0, depth=2):
    """Rama de coral que se bifurca y se mece un poco."""
    ang += 3 * wave(tick, x * .03)
    b = reach(x, y, ang, n)
    p.limb([(x, y), b], [r, r * .8], pal, 0, False)
    if depth:
        for s in (-30, 26):
            coral(p, *b, ang + s, n * .72, pal, r * .78, tick, depth - 1)
    else:
        p.dots([b], pal[5])


def golem(la=(70, 82), ra=(70, 82), lean=0.0, crouch=0.0, lift=(0, 0), open_=0.0, tick=0.0, well=False, tired=False, hurt=False, glow=1.0, shut=0.0, bob=0.0):
    """Ángulos en grados con 90 hacia abajo y 0 hacia afuera, iguales para los dos brazos. open_ separa el pecho y shut cierra los brazos encima."""
    p = Page(240, 226, (120, 188))
    d = np.hypot(p.x / 58, (p.y - 1) / 13)
    if well:
        p.ink(d <= 1, "#3aa8b4"); p.ink(d <= .92, "#6cd8d0")
        p.ink((np.abs(d - .74 + .05 * np.sin(p.x * .3 + tick * math.tau)) < .035), "#e0fff4")
    # Piernas: dos torres de fardos.
    for i, s in enumerate((-1, 1)):
        up = lift[i]
        bale(p, s * 27 + lean * .1, -10 - up, 34, 22, s * up * .5, 11 + i, well)
        bale(p, s * 25 + lean * .3, -30 + crouch * .5 - up * .5, 28, 19, s * 3, 21 + i, well)
        if well:
            for k in (-9, 0, 9):
                p.disc(s * 27 + k, -1 - up, 3, 2, CORAL[:5], False)
    hip, chest = (lean * .4, -46 + crouch * .8), (lean, -84 + crouch + bob)
    # Red de pesca que cuelga de la espalda.
    if not well:
        for i in range(-5, 6):
            x0 = chest[0] + i * 9
            n = 44 + 8 * math.sin(i * 2.1)
            p.dots([(x0 + math.sin(k * .16 + i + tick * math.tau) * 2 + (k % 8 < 4) * ((k % 4) - 1.5), chest[1] + 8 + k) for k in range(int(n))], "#4f7c84")
    bale(p, *hip, 50, 24, lean * .3, 31, well)
    gap = open_ * 13
    arms = []
    for s, (a, b) in ((-1, la), (1, ra)):
        sx, sy = chest[0] + s * (43 + gap * .4), chest[1] - 10
        a, b = a + shut * 45, b + shut * 60
        q = (a, b) if s > 0 else (180 - a, 180 - b)
        elbow = reach(sx, sy, q[0], 35)
        hand = reach(*elbow, q[1], 34)
        arms.append((s, (sx, sy), elbow, hand, q[1]))

    def arm(s, shoulder, elbow, hand, ang):
        if well:
            p.limb([shoulder, elbow, hand], [11, 9.5, 10], ROCK, s)
            coral(p, *elbow, -90 + s * 40, 9, VIOLET, 2.6, tick, 1)
        else:
            # Bolsas retorcidas como cuerda, con envases atrapados.
            p.limb([shoulder, elbow, hand], [10, 8.5, 9], WHITE if s < 0 else BLACK, s * 2)
            for t in (.3, .7):
                x, y = shoulder[0] + (elbow[0] - shoulder[0]) * t, shoulder[1] + (elbow[1] - shoulder[1]) * t
                bottle(p, x - 4 * s, y, ang + 70 * s, 15, (BLUE, RED)[t > .5], 3.6)
            x, y = (elbow[0] + hand[0]) / 2, (elbow[1] + hand[1]) / 2
            bottle(p, x, y - 3, ang + 150 * s, 16, YELLOW if s < 0 else PINK, 3.8)
        bale(p, *hand, 33, 29, ang - 90, 41 + s, well)
        if well:
            coral(p, hand[0], hand[1] - 10, -90, 7, CORAL, 2.4, tick, 1)
    for q in arms:
        if not shut:
            arm(*q)
    # Pecho: dos mitades que se abren como un candado y dejan ver el núcleo.
    cx, cy = chest
    if open_ > .05:
        core = (np.abs(p.x - cx) < gap + 7) & (np.abs(p.y - cy) < 20)
        p.ink(core, "#2a0e18")
        if not well:
            p.flame(cx, cy + 17, 5 + gap * .8, 34, tick, .3, 4)
    bale(p, cx - 21 - gap, cy, 43, 44, -open_ * 6 + lean * .2, 51, well)
    bale(p, cx + 21 + gap, cy, 43, 44, open_ * 6 + lean * .2, 52, well)
    if open_ <= .05 and not well:  # Tapa redonda de la prensa: el candado.
        p.disc(cx, cy + 2, 10, 10, IRON, False)
        p.ink(np.abs(np.hypot(p.x - cx, p.y - cy - 2) - 6.5) < 1, IRON[1])
        p.ink((np.abs(p.x - cx) < 1.6) & (np.abs(p.y - cy - 2) < 4.4), FIRE[3] if glow > .5 else FIRE[1])
    # Hombros: boyas en el enfermo, jardín de coral en el sano.
    for s in (-1, 1):
        sx, sy = cx + s * (40 + gap), cy - 21
        if well:
            coral(p, sx - 7 * s, sy + 2, -90 - 12 * s, 13, VIOLET, 3.4, tick)
            coral(p, sx + 6 * s, sy + 5, -90 + 30 * s, 12, CORAL, 3.6, tick)
            for k in range(5):
                p.limb([(sx, sy + 6), reach(sx, sy + 6, -150 + k * 30 + 5 * wave(tick, k * .2), 9)], [2, 1], ["#7a4a10", "#d89020", "#f0b830", "#ffd860", "#ffec98", "#ffffff"], k, False)
        else:
            p.disc(sx, sy + 1, 11, 10, [INK, "#a83c1c", "#a83c1c", "#e8642c", "#ff9450"], False)
            p.ink((np.abs(p.y - sy - 1) < 2) & (np.hypot((p.x - sx) / 11, (p.y - sy - 1) / 10) < .95), WHITE[4])
            bottle(p, sx - 9 * s, sy + 1, -90 - s * 22, 17, WHITE if s > 0 else BLUE, 4)
    # Cabeza: un bidón amarillo con asa y boquilla. Sana, una piedra redonda con cresta de coral.
    hx, hy = cx + lean * .35, cy - 38 + (9 if tired else 0) + shut * 13
    if well:
        p.limb([(hx - 6, hy), (hx + 6, hy)], [16, 16], ROCK, 3)
        for i, a in enumerate((-140, -115, -90, -65, -40)):
            coral(p, hx + (i - 2) * 6, hy - 13 + abs(i - 2) * 2, a, 10 + 3 * (i == 2), (CORAL, VIOLET, CORAL)[i % 3], 3, tick, 1)
        for s in (-1, 1):
            p.dots([(hx + s * 8 + i, hy + 2 - round(i * i / 6)) for i in range(-4, 5)] + [(hx + s * 8 + i, hy + 3 - round(i * i / 6)) for i in range(-4, 5)], ROCK[0])
        p.dots([(hx + i, hy + 9 + (abs(i) < 3)) for i in range(-4, 5)], ROCK[0])
        for k, (a, b) in enumerate(((-14, 7), (15, 5))):
            for q in range(5):
                p.limb([(hx + a, hy + b), reach(hx + a, hy + b, q * 72 - 90, 4)], [1.5, .8], CORAL, q, False)
    else:
        tilt = lean * .3 + (8 if tired else 0)
        c, s_ = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
        u, v = (p.x - hx) * c + (p.y - hy) * s_, -(p.x - hx) * s_ + (p.y - hy) * c
        body = (np.abs(u) <= 17 - np.clip(-v - 8, 0, 9) * .5) & (np.abs(v) <= 16) & (np.abs(u) + np.abs(v) < 29)
        p.edge(body, INK)
        tone = np.clip(np.rint(2.9 - u / 17 * 1.4 - v / 16 * .9), 1, 5).astype(int)
        p.px[body] = np.array([(*rgb(k), 255) for k in YELLOW], np.uint8)[tone[body]]
        rib = body & ((np.abs(v - 11) < 1) | (np.abs(np.abs(u) - 14) < .7))
        p.ink(rib, YELLOW[1])
        ax, ay = reach(hx, hy, tilt - 90, 17)
        p.limb([(ax - 11, ay + 1), (ax - 8, ay - 8), (ax + 5, ay - 8), (ax + 7, ay + 1)], [2.8, 2.8, 2.8, 2.8], YELLOW, 0, False)
        p.limb([(ax + 11, ay + 3), (ax + 14, ay - 5)], [3.6, 3.6], RED, 0, False)
        shine = FIRE if not tired else [FIRE[0]] * 2 + [FIRE[1]] * 4
        for s in (-1, 1):
            ex, ey = round(hx) + s * 8, round(hy - 1 + s * tilt * .1)
            if hurt:
                p.dots([(ex + k + e, ey + k * z) for k in range(-3, 4) for z in (-1, 1) for e in (0, 1)], INK)
                continue
            for i in range(-5, 6):  # Cortes de navaja en el plástico, inclinados al centro.
                t = ey - 2 + round(-s * i * .45)
                tall = (6 if not tired else 3) - (abs(i) > 3) * 2
                p.dots([(ex + i, t + j) for j in range(-1, tall + 1)], INK)
                if abs(i) < 4:
                    p.dots([(ex + i, t + j) for j in range(1, tall)], shine[3 if abs(i) > 1 else 5])
        for i in range(-9, 10):
            j = round(hy + 9 + (i % 4 < 2) * 1.6)
            p.dots([(hx + i, j + k) for k in range(0, 3 if not tired else 4)], INK)
            if i % 4 < 2 and glow > .5:
                p.dots([(hx + i, j + 1)], FIRE[2])
    for q in arms:
        if shut:
            arm(*q)
    return p.image()


def draw(k):
    return golem(**k)


def golem_clips():
    s = lambda **k: k
    mix = lambda a, b, k: a + (b - a) * k
    path = lambda pts, **more: [s(la=a, ra=b, lean=c, crouch=e, open_=o, tick=i / len(pts), **more) for i, (a, b, c, e, o) in enumerate(pts)]
    out = {"idle": [s(la=(66 + 4 * wave(k / 8), 84 + 5 * wave(k / 8, .1)), ra=(66 + 4 * wave(k / 8, .5), 84 + 5 * wave(k / 8, .6)), crouch=1.5 * wave(k / 8), tick=k / 8) for k in range(8)]}
    out["walk"] = [s(la=(66 + 16 * wave(k / 8), 86 + 18 * wave(k / 8)), ra=(66 - 16 * wave(k / 8), 86 - 18 * wave(k / 8)), lean=7 * wave(k / 8), lift=(max(0, wave(k / 8)) * 12, max(0, -wave(k / 8)) * 12), bob=2 * wave(k / 4), tick=k / 8) for k in range(8)]
    out["raise"] = path([((40, 40), (40, 40), 0, 4, 0), ((0, -20), (0, -20), 0, 6, 0), ((-40, -70), (-40, -70), 0, 2, 0), ((-62, -104), (-62, -104), 0, -4, 0), ((-66, -112), (-66, -112), 0, -5, 0), ((-65, -110), (-65, -110), 1, -4, 0)])
    out["slam"] = path([((10, 60), (10, 60), 0, 8, 0), ((62, 96), (62, 96), 0, 20, 0), ((64, 98), (64, 98), 0, 18, .3), ((64, 94), (64, 94), 0, 14, .7), ((66, 90), (66, 90), 0, 10, 1)])
    out["gather"] = path([((66, 100), (66, 84), 4, 6, 0), ((74, 124), (66, 84), 8, 12, 0), ((40, 60), (60, 80), 4, 6, 0), ((-10, -50), (60, 80), -4, 2, 0), ((-30, -90), (56, 78), -8, 0, 0)])
    out["throw"] = path([((0, -10), (60, 84), 6, 4, 0), ((40, 30), (64, 90), 12, 8, 0), ((66, 70), (70, 94), 8, 8, .4), ((68, 84), (68, 88), 2, 4, .8)])
    out["shut"] = [s(la=(66, 84), ra=(66, 84), crouch=mix(2, 16, k / 4), tick=k / 5, shut=max(.01, k / 4), glow=1 - k / 4) for k in range(5)]
    out["tired"] = [s(la=(78, 92 + 3 * wave(k / 6)), ra=(78, 92 - 3 * wave(k / 6)), lean=2 * wave(k / 6), crouch=13 + 1.6 * wave(k / 6), open_=1, tick=k / 6, tired=True, glow=0) for k in range(6)]
    out["hurt"] = [s(la=(30, 10), ra=(30, 10), lean=-8, crouch=4, open_=.9, tick=.2, hurt=True), s(la=(50, 60), ra=(50, 60), lean=-3, crouch=6, open_=.8, tick=.6, hurt=True)]
    with ProcessPoolExecutor(6) as pool:
        return {c: list(pool.map(draw, v)) for c, v in out.items()}


CRAB = ["#3a1420", "#8a2c2c", "#c84a30", "#ec7440", "#ffa060", "#ffd4a0"]


def crab(sq=0.0, claw=0.0, legs=0.0, tick=0.0, hide=0.0, dizzy=False, hop=0.0, clean=False):
    """Cangrejo ermitaño. Con un balde por casa es enemigo y con su concha vuelve a caminar tranquilo."""
    if clean:
        p = Page(32, 32, (16, 26))
        for s in (-1, 1):
            for i in range(3):
                p.limb([(s * 3, -4), (s * (7 + i * 2), -6 + i * 2), (s * (8 + i * 2), 0 - max(0, wave(legs, i * .33)) * 2)], [1.3, 1.1, .7], CRAB, i, False)
        p.limb([(-5, -5), (5, -5)], [3.4, 3.4], CRAB, 0, False)
        p.limb([(2, -8), (7, -13), (11, -17), (14, -20)], [7.4, 5, 2.8, .9], SHELL, 0, False)
        for t in (0, 4, 7.5, 10.5):  # Vueltas de la espiral.
            k = 6.4 - t * .52
            p.dots([(3 + t + j * .55, -9 - t * .95 + j * .9 + (1 if abs(j) > k * .5 else 0)) for j in np.arange(-k * .8, k * .8, .6)], SHELL[1])
        for s in (-1, 1):
            p.limb([(-6 + s * 2, -7), (-7 + s * 2, -11)], [1, 1], CRAB, 0, False); p.dots([(-7 + s * 2, -12)], INK)
        p.limb([(-7, -3), (-11, -5)], [1.4, 2.4], CRAB, 0, False)
        return p.image()
    p = Page(64, 72, (32, 62))
    y0 = -9 + sq * .4 - hop * 7
    for s in (-1, 1):
        for i in range(3):
            up = max(0, wave(legs, i * .33 + (s > 0) * .5)) * 4
            p.limb([(s * 7, y0 + 2), (s * (15 + i * 2), y0 - 5 + i * 3), (s * (17 + i * 2.6), 1 + i * .6 - up - hop * 3)], [2.6, 2.2, 1.1], CRAB, i, False)
    # Balde boca abajo, rajado y con asa.
    top, low = y0 - 27 + sq + hide * 6, y0 - 1 + hide * 6
    tilt = 2.5 * wave(tick) * (1 - hide)
    t = np.clip((p.y - top) / (low - top), 0, 1)
    u = (p.x - tilt * (1 - t)) / (11 + 5 * t + sq * .3)
    m = (np.abs(u) <= 1) & (p.y >= top) & (p.y <= low + 3 * np.sqrt(np.clip(1 - u ** 2, 0, 1)))
    lid = u ** 2 + ((p.y - top) / 3.4) ** 2 <= 1
    p.edge(m | lid, BLUE[0])
    p.px[m] = np.array([(*rgb(c), 255) for c in BLUE], np.uint8)[np.clip(np.rint(3 - u * 1.8), 1, 5).astype(int)[m]]
    p.ink(m & (np.abs(p.y - low + 3) < 1.4), BLUE[1]); p.ink(m & (np.abs(p.y - top - 6) < .8), BLUE[1])
    p.ink(lid, BLUE[1]); p.ink(u ** 2 * 1.3 + ((p.y - top) / 2.4) ** 2 <= 1, BLUE[4])
    p.dots([(6 + i % 2 + (i // 4), top + 4 + i) for i in range(10)], BLUE[0])
    if hide < .7:
        # Ojos en tallo que asoman bajo el borde.
        for s in (-1, 1):
            ex, ey = s * 5, y0 - 1 - claw * 2
            p.disc(ex, ey, 3.8, 3.8, [INK, "#ffe9b0", "#ffe9b0", "#fff6dc", "#ffffff"], False)
            if dizzy:
                p.dots([(ex + d, ey + d * e) for d in (-2, -1, 0, 1, 2) for e in (-1, 1)], INK)
            else:
                p.dots([(ex - s * .4 + i, ey + j) for i in (-1, 0) for j in (-1, 0, 1)], FIRE[1])
                p.dots([(ex - s * i, ey - 4 + (i < 1)) for i in range(-3, 4)], INK)
        p.limb([(-5, y0 + 5), (5, y0 + 5)], [4, 4], CRAB, 0, False)
    for s, big in ((-1, 1.25), (1, 1)):
        a = -30 - claw * 55
        q = a if s > 0 else 180 - a
        w = reach(s * 10, y0 + 2, q, 11)
        p.limb([(s * 8, y0 + 3), w], [2.8, 3], CRAB, s, False)
        for e in (-1, 1):
            tip = reach(*w, q + e * (16 + 22 * claw), 11 * big)
            p.limb([w, reach(*w, q + e * 34, 5.5 * big), tip], [3.6 * big, 3.3 * big, 1], CRAB, e, False)
    return p.image()


BAG = ["#4a5270", "#8890ac", "#b4bccc", "#d6dce4", "#eef2f4", "#ffffff"]


def bag(puff=0.0, rise=0.0, tick=0.0, mouth=0.0, dizzy=False, lean=0.0, limp=0.0):
    """Bolsa que el viento infla. Las asas son orejas y las tiras, tentáculos. Adentro hay una tortuga atrapada."""
    p = Page(64, 72, (32, 62))
    d = np.hypot(p.x / 11, p.y / 3.6)
    p.ink(d <= 1, "#2a2438")
    cy = -30 - rise + limp * 14
    rx, ry = 14 + puff * 5 + limp * 3, 14 + puff * 3 - limp * 6
    for i in range(7):
        x = (i - 3) * 4.2
        n = 12 + (i * 5 % 7) - limp * 8
        p.limb([(x + lean, cy + ry - 4), (x * 1.15 + lean * .4 + 3.5 * wave(tick, i * .23), cy + ry + n * .45), (x + 4 * wave(tick, i * .2 + .2), min(0, cy + ry + n))], [1.5, 1.2, .5], BAG, i, False)
    for s in (-1, 1):
        # Asa hueca: se ve lo que hay detrás.
        ox, top = s * 8 + lean + wave(tick) * .8, cy - ry - 7 + limp * 7
        p.limb([(ox - 5, cy - ry + 7), (ox - 5, top + 3), (ox - 2, top), (ox + 2, top), (ox + 5, top + 3), (ox + 5, cy - ry + 8)], [1.6] * 6, BAG, s, False)
    ang = np.arctan2(p.y - cy, p.x - lean)
    r = 1 + .05 * np.sin(ang * 7 + tick * math.tau) + .03 * np.sin(ang * 11)
    q = np.hypot((p.x - lean) / rx, (p.y - cy) / ry) / r
    m = q <= 1
    p.edge(m, BAG[0])
    fold = np.sin(ang * 9 + q * 3 + tick * 2)
    tone = 3.3 - (p.x - lean) / rx * 1.0 - (p.y - cy) / ry * 1.3 - (fold > .8) * 1.0 + (fold < -.85) * .6
    p.px[m] = np.array([(*rgb(c), 255) for c in BAG], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]
    # La sombra de la tortuga se adivina adentro.
    inner = ((p.x - lean) / 7) ** 2 + ((p.y - cy - ry * .52) / 4) ** 2 <= 1
    p.ink(inner & m & ((p.x + p.y) % 2 == 0), "#7898a0")
    # Cara: el logo rojo de una tienda hace de ojos y sonrisa.
    for s in (-1, 1):
        ex, ey = s * 6 + round(lean), round(cy) - 4
        if dizzy:
            p.dots([(ex + k, ey + k * e) for k in (-2, -1, 0, 1, 2) for e in (-1, 1)], RED[2])
        else:
            for i in range(-3, 4):
                t = ey - 1 + round(-s * i * .4)
                p.dots([(ex + i, t + j) for j in range(0, 5 - (abs(i) > 2) * 2)], RED[2])
            p.dots([(ex, ey + 1), (ex, ey + 2)], FIRE[4])
    for i in range(-6, 7):
        y = cy + 5 - round(i * i / 14)
        p.dots([(i + lean, y + j) for j in range(int(2 + mouth * 6 * (1 - (i / 7) ** 2)))], RED[2] if mouth < .3 else RED[0])
    return p.image()


def turtle(k):
    """Tortuga recién soltada, camino al mar. Mira a la derecha."""
    g = ["#1c3428", "#33604a", "#4c8a5c", "#78b070", "#a8d488", "#e0f4b0"]
    p = Page(32, 32, (16, 26))
    t = k / 4
    for x, o in ((-6, 0), (6, .5)):
        p.limb([(x, -4), (x + 4 * wave(t, o), 0)], [2.4, 1.6], g, o, False)
    p.limb([(8, -6), (13, -8)], [2.6, 2.8], g, 0, False)
    p.dots([(14, -9)], INK)
    p.limb([(-6, -7), (5, -7)], [5, 5.4], ["#2a2a1c", "#5a5428", "#847c34", "#aca44c", "#d4cc74", "#f4f0b0"], 2)
    p.dots([(x, y) for x in (-6, 0, 5) for y in range(-11, -4)], "#4a4420")
    p.limb([(-8, -3), (8, -3)], [1.4, 1.4], g, 0, False)
    return p.image()


def main():
    info = {}
    bind(golem_clips(), "golem", info)
    bind({"idle": [golem((74 + 2 * wave(k / 8), 96 + 3 * wave(k / 8)), (74 + 2 * wave(k / 8, .5), 96 + 3 * wave(k / 8, .5)), crouch=6 + 1.2 * wave(k / 8), tick=k / 8, well=True) for k in range(8)]}, "reef_guardian", info)
    bind({
        "walk": [crab(legs=k / 8, sq=wave(k / 4), tick=k / 8, claw=.1 * wave(k / 8)) for k in range(8)],
        "warn": [crab(sq=k * 1.1, claw=k / 4, tick=k / 5) for k in range(5)],
        "leap": [crab(sq=-3, claw=1, hop=1, legs=k / 2, tick=k / 2) for k in range(2)],
        "rest": [crab(sq=5 - k * 1.5, claw=max(0, .5 - k * .2), tick=k / 4, hide=max(0, .8 - k * .3)) for k in range(4)],
        "tired": [crab(sq=2 + wave(k / 6), claw=-.2, tick=k / 6) for k in range(6)],
        "hit": [crab(sq=-2, claw=.8, tick=.3, dizzy=True), crab(sq=2, claw=.3, tick=.7, dizzy=True)]}, "crab_foe", info)
    bind({
        "walk": [bag(tick=k / 8, rise=3 * wave(k / 8), lean=2 * wave(k / 8, .2)) for k in range(8)],
        "warn": [bag(puff=k / 4, rise=k * 1.2, tick=k / 5, mouth=k / 8) for k in range(5)],
        "leap": [bag(puff=.4 - k * .3, rise=4, tick=k / 2, mouth=1) for k in range(2)],
        "rest": [bag(limp=.8 - k * .25, tick=k / 4) for k in range(4)],
        "tired": [bag(limp=.35 + .1 * wave(k / 6), tick=k / 6) for k in range(6)],
        "hit": [bag(puff=-.4, lean=6, tick=.3, dizzy=True), bag(lean=3, tick=.7, dizzy=True)]}, "bag_foe", info)
    bind({"hop": [crab(clean=True, legs=k / 4) for k in range(4)]}, "crab", info)
    bind({"hop": [turtle(k) for k in range(4)]}, "turtle", info)
    tool = Page(40, 16, (4, 8))
    tool.limb([(0, 0), (28, 0)], [1.6, 1.5], BARK, 0, False)
    tool.limb([(27, 0), (33, 0), (34, 4), (30, 5)], [1.4, 1.4, 1.2, .7], IRON + [IRON[4]], 0, False)
    tool.image().save(OUT / "hook.png")
    (ROOT / "data/world/living_golem.json").write_text(json.dumps(info), encoding="utf8")


if __name__ == "__main__":
    main()
