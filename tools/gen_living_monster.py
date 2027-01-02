"""Enemigos del Bosque: madera viva articulada, con la paleta y la luz de los árboles del mapa.

Todo se dibuja aquí, cuadro a cuadro, a la misma densidad de píxel que los personajes.
La luz entra por arriba a la izquierda y cada pieza lleva el contorno oscuro de LPC.
Escribe assets/world/living/{flame_boss,guardian,stump_foe,cone_foe,fire}.png y data/world/living_flame.json.
"""
import json
import math
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/world/living"
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
BARK = ["#241216", "#3c1f20", "#552c2a", "#713c33", "#8f5040", "#b06c50"]
CHAR = ["#1a1018", "#2c1a22", "#43272b", "#5c3633", "#7a4a3e", "#9a6450"]
CUT = ["#3c1f20", "#8a5a34", "#b98548", "#d8aa62", "#efcf8c"]
FIRE = ["#7c1f26", "#c43c28", "#ec7029", "#f9ac3c", "#ffe588", "#fffbe0"]
LEAF = ["#16302c", "#1f5236", "#2f7a3c", "#52a043", "#8cc653", "#c6e67c"]
CONE = ["#20121a", "#432430", "#66372f", "#8e5236", "#b97844", "#dda762"]
IRON = ["#1d131e", "#4d4a5d", "#726b7e", "#a8a4b4", "#e4e2ea"]
wave = lambda t, o=0.0: math.sin((t + o) * math.tau)


class Page:
    def __init__(self, w, h, foot):
        self.w, self.h, self.foot = w, h, foot
        self.px = np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        self.x, self.y = xx - foot[0], yy - foot[1]

    def ink(self, mask, color):
        self.px[mask] = (*rgb(color), 255)

    def edge(self, mask, color):
        out = mask.copy()
        out[1:] |= mask[:-1]; out[:-1] |= mask[1:]; out[:, 1:] |= mask[:, :-1]; out[:, :-1] |= mask[:, 1:]
        self.ink(out & ~mask, color)

    def limb(self, pts, radii, pal=BARK, seed=0.0, grain=True, flat=None):
        """Rama: cadena de segmentos con grosor. La veta va pegada a la pieza y gira con ella."""
        best = np.full((self.h, self.w), 1e9)
        side, along, light = (np.zeros((self.h, self.w)) for _ in range(3))
        run = 0.0
        for (ax, ay), (bx, by), ra, rb in zip(pts, pts[1:], radii, radii[1:]):
            dx, dy = bx - ax, by - ay
            size = math.hypot(dx, dy) or 1.0
            t = np.clip(((self.x - ax) * dx + (self.y - ay) * dy) / size ** 2, 0, 1)
            ox, oy = self.x - ax - dx * t, self.y - ay - dy * t
            r = ra + (rb - ra) * t
            d = np.hypot(ox, oy) - r
            near = d < best
            best = np.where(near, d, best)
            side = np.where(near, (dx * oy - dy * ox) / size / r, side)
            along = np.where(near, run + t * size, along)
            light = np.where(near, (-.62 * ox - .78 * oy) / r, light)
            run += size
        mask = best <= 0
        if flat is not None:  # Corte de hacha: nada de madera por encima.
            mask &= self.y >= flat
        tone = 2.7 + 1.9 * light
        if grain:
            line = np.sin(side * 7.5 + np.sin(along * .23 + seed) * 1.2 + seed)
            tone = tone - (line < -.72) * 1.3 + (line > .86) * .6
        tone = np.clip(np.rint(tone), 1, 5).astype(int)
        self.edge(mask, pal[0])
        self.px[mask] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[tone[mask]]
        return mask

    def disc(self, x, y, rx, ry, pal=CUT, rings=True):
        d = np.hypot((self.x - x) / rx, (self.y - y) / ry)
        self.edge(d <= 1, pal[0])
        self.ink(d <= 1, pal[1])
        self.ink(d <= .86, pal[3])
        if rings:
            for a, b, c in ((.62, .74, 2), (.34, .46, 2), (0, .14, 2)):
                self.ink((d >= a) & (d <= b), pal[c])

    def flame(self, x, y, wide, tall, tick, seed=0.0, tongues=5):
        """Lenguas que suben y se cierran en bucle: el último cuadro empata con el primero."""
        heat = np.zeros((self.h, self.w))
        up = y - self.y
        for i in range(tongues):
            u = (i + .5) / tongues * 2 - 1
            high = tall * (1 - .5 * abs(u)) * (.82 + .2 * wave(tick, i * .37 + seed))
            t = up / max(high, 1)
            mid = x + u * wide * .72 * (1 - .35 * np.clip(t, 0, 1)) + np.sin(t * 5 - tick * math.tau + i * 1.9 + seed) * np.clip(t, 0, 1) * tall * .085
            half = wide * .46 * np.clip(1 - t, 0, 1) ** .75 * (.9 + .14 * np.sin(t * 9 - tick * 2 * math.tau + i))
            inside = (t >= -.12) & (t < 1) & (np.abs(self.x - mid) <= half)
            heat = np.where(inside, np.maximum(heat, (1 - np.abs(self.x - mid) / np.maximum(half, .6) * .75) * (1 - np.clip(t, 0, 1) * .8) + .04), heat)
        for cut, color in zip((0, .24, .4, .58, .76, .92), FIRE):
            self.ink(heat > cut, color)
        for i in range(3):
            k = (tick + i / 3 + seed) % 1
            bx, by = round(x + wave(i * .41 + seed) * wide * .7 + wave(k) * 2), round(y - tall * (.75 + .5 * k))
            self.ink((self.x == bx) & (np.abs(self.y - by) <= (k < .5)), FIRE[2 if k < .6 else 1])

    def leaves(self, x, y, wide, tall, tick, seed=0):
        spots = [(-.75, .1, .5), (.75, .12, .5), (-.42, -.42, .55), (.45, -.45, .55), (0, -.72, .5), (0, .02, .62)]
        for i, (u, v, r) in enumerate(spots):
            cx, cy = x + u * wide + wave(tick, i * .2) * 1.3, y + v * tall
            ox, oy = self.x - cx, self.y - cy
            rad = r * wide * (1 + .09 * np.sin(np.arctan2(oy, ox) * 7 + i))
            d = np.hypot(ox, oy * 1.12) / rad
            tone = 2.6 - (ox * .6 + oy * .8) / rad * 1.9 + ((np.round(ox + i) * 3 + np.round(oy) * 5) % 7 < 2) * .9
            self.edge(d <= 1, LEAF[0])
            m = d <= 1
            self.px[m] = np.array([(*rgb(c), 255) for c in LEAF], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]

    def dots(self, points, color):
        for x, y in points:
            i, j = int(round(y)) + self.foot[1], int(round(x)) + self.foot[0]
            if 0 <= i < self.h and 0 <= j < self.w:
                self.px[i, j] = (*rgb(color), 255)

    def image(self):
        return Image.fromarray(self.px, "RGBA")


def reach(x, y, ang, length):
    return x + math.cos(math.radians(ang)) * length, y + math.sin(math.radians(ang)) * length


def eye(page, x, y, side, hot, shut=False, big=True, half=0):
    """Hueco tallado en la madera con brasa dentro. Inclinado hacia el centro: gesto de enojo."""
    n = half or (5 if big else 2)
    x, y = round(x), round(y)
    if shut:
        for i in range(-n, n + 1):  # Ojos en calma: un arco de savia.
            j = y + 3 - round(i * i / 9)
            page.dots([(x + i, j - 1), (x + i, j + 2)], BARK[0])
            page.dots([(x + i, j), (x + i, j + 1)], LEAF[5])
        return
    for i in range(-n, n + 1):
        top = y - (1 if big else 0) + round(-side * i * (.42 if big else .5))
        tall = (5 if big else 3 if half else 2) - (abs(i) == n)
        page.dots([(x + i, top + j) for j in range(-1, tall + 1)], BARK[0])
        page.dots([(x + i, top + j) for j in range(0, tall)], hot[2])
        if abs(i) < n - 1:
            page.dots([(x + i, top + j) for j in range(1, tall)], hot[4])


def giant(la=(62, 78), ra=(118, 102), lean=0.0, crouch=0.0, steps=(0, 0, 0, 0, 0), fire=1.0, tick=0.0, mouth=.3, well=False, tired=False, wide_claw=0.0):
    """Ángulos en grados, 90 hacia abajo. la = brazo del lado izquierdo de la pantalla, medido en espejo."""
    p = Page(200, 184, (100, 146))
    pal = BARK if well else CHAR
    top, hip = -64 + crouch, -16 + crouch * .5
    chest = lean * .62
    roots = ((-34, -9, 6), (34, -9, 6), (-25, 1, 7), (26, 1, 7), (1, 5, 6))

    def root(i):
        x, y, r = roots[i]
        up = steps[i]
        p.limb([(x * .3, hip + (3 if i == 4 else -3)), (x * .72, hip + 9 - up * .5), (x, y - up), (x * 1.3, y + 4 - up)], [7 if i == 4 else 9, r, r * .62, 1.2], pal, i)
    root(0)
    root(1)
    arms = []
    for s, (a, b) in ((-1, la), (1, ra)):
        a, b = (180 - a, 180 - b) if s < 0 else (a, b)
        sx, sy = s * 19 + chest, top + 25
        ex, ey = reach(sx, sy, a, 25)
        hx, hy = reach(ex, ey, b, 23)
        arms.append((s, sx, sy, ex, ey, hx, hy, b))

    def arm(q):
        s, sx, sy, ex, ey, hx, hy, b = q
        p.limb([(sx, sy), (ex, ey), (hx, hy)], [8, 6, 7.5], pal, s + 2)
        tx, ty = reach(ex, ey, b - 80, 8)
        p.limb([(ex, ey), (tx, ty)], [3, .8], pal, 1, False)
        for k in (-38, 0, 38):
            fx, fy = reach(hx, hy, b + k * (1 + wide_claw), 10)
            gx, gy = reach(fx, fy, b + k * .4, 6)
            p.limb([(hx, hy), (fx, fy), (gx, gy)], [4.2, 3, .9], pal, k, False)
        p.limb([(hx, hy), reach(hx, hy, b, 3)], [8.2, 7], pal, s)
        if not well and fire > .6:
            p.flame(hx, hy - 5, 7, 15 * fire, tick, s * .3, 3)
    for q in arms:  # Siempre por detrás del tronco: la cara nunca queda tapada.
        arm(q)
    if not well:
        p.flame(lean, top + 4, 19, 44 * fire, tick, 0, 6)
    p.limb([(0, hip), (chest * .5, (top + hip) / 2), (lean, top + 8)], [24, 18.5, 17], pal, 1.3, flat=top)
    for i in (2, 3, 4):
        root(i)
    sway = 1.2 * wave(tick)
    for s in (-1, 1):  # Ramas quemadas como cuernos: es lo que se reconoce de lejos.
        tip = (lean * 1.25 + s * (27 if s < 0 else 30) + sway, top - (25 if s < 0 else 19))
        elbow = (lean * 1.1 + s * 25, top - 9)
        p.limb([(lean + s * 13, top + 8), elbow, tip], [5, 3.2, .8], pal, s)
        p.limb([elbow, (elbow[0] + s * 13, elbow[1] - 3 + sway)], [2.4, .7], pal, s, False)
        p.limb([((elbow[0] + tip[0]) / 2, (elbow[1] + tip[1]) / 2), (tip[0] - s * 8, tip[1] + 2)], [1.8, .6], pal, s, False)
        if not well:
            p.dots([tip, (elbow[0] + s * 13, elbow[1] - 3 + sway)], FIRE[3])
    for s in (-1, 1):  # Astillas del corte.
        p.limb([(lean + s * 14, top + 7), (lean + s * 18, top - 9 - s * 2)], [4.5, .8], pal, s, False)
    p.disc(lean, top - 1, 17, 6.5)
    if well:
        p.leaves(lean, top - 14, 25, 21, tick)
        p.dots([(lean - 14, top - 20), (lean + 12, top - 27), (lean + 20, top - 8), (lean - 3, top - 12)], "#ffd6e0")
    else:
        p.flame(lean, top + 1, 13, 25 * fire, tick, .5, 4)
    cx, cy = lean * .8, top + 19
    hot = ["", "", "#4fae5a", "", "#d8f7a0"] if well else FIRE if not tired else ["", "", "#a04030", "", "#d06038"]
    p.limb([(cx - 15, cy - (4 if well else 8)), (cx - 3, cy - (8 if well else 3))], [2.6, 1.8], pal, 0, False)
    p.limb([(cx + 15, cy - (4 if well else 8)), (cx + 3, cy - (8 if well else 3))], [2.6, 1.8], pal, 0, False)
    eye(p, cx - 8, cy + 1, -1, hot, well, half=6)
    eye(p, cx + 8, cy + 1, 1, hot, well, half=6)
    gap = 0 if well else 2 + mouth * 9
    for i in range(-12, 13):
        saw = (abs(i) % 4 < 2) * (1.5 + mouth * 2)
        y0, y1 = cy + 11 - abs(i) * .22 + saw * .7, cy + 13 + gap - abs(i) * .42 - saw * .4
        if well:
            p.dots([(cx + i * .7, cy + 11 - abs(i) * .25)], BARK[0])
            continue
        p.dots([(cx + i, y) for y in np.arange(y0 - 1.5, y1 + 2)], pal[0])
        p.dots([(cx + i, y) for y in np.arange(y0, y1)], FIRE[1 if tired else 3 if mouth > .5 and abs(i) < 7 else 2])
    if not well:
        for s, path in ((-1, ((-15, 38), (-11, 42), (-14, 46), (-10, 50))), (1, ((12, 38), (15, 42), (11, 46), (14, 50)))):
            for (ax, ay), (bx, by) in zip(path, path[1:]):
                line = [(chest * .6 + ax + (bx - ax) * k / 8, top + ay + (by - ay) * k / 8) for k in range(9)]
                p.dots([(x + 1, y) for x, y in line], pal[0])
                p.dots(line, FIRE[1 if tired else 3])
        # El hacha de la Compañía sigue clavada en el costado.
        hx, hy = lean + 15, top + 1
        p.limb([(hx - 2, hy + 1), (hx + 17, hy - 13)], [1.4, 1.4], CUT + [CUT[4]], 0, False)
        p.limb([(hx - 5, hy - 2), (hx + 1, hy + 6)], [3.2, 4.2], IRON + [IRON[4]], 0, False)
    else:
        p.dots([(chest - 15, top + 36), (chest - 14, top + 35), (chest + 13, top + 41), (chest + 14, top + 40), (chest + 13, top + 39)], LEAF[4])
    return p.image()


def giant_clips():
    mix = lambda a, b, k: a + (b - a) * k
    out = {}
    out["idle"] = [giant((44 + 4 * wave(k / 8), 82 + 5 * wave(k / 8, -.1)), (44 + 4 * wave(k / 8, .1), 82 + 5 * wave(k / 8)), 0, 1.6 * wave(k / 8), tick=k / 8) for k in range(8)]
    walk = lambda k, i: max(0, wave(k / 8, (0, .5, .5, 0, .25)[i])) * 7
    out["walk"] = [giant((44 + 16 * wave(k / 8), 80 + 22 * wave(k / 8, -.08)), (44 - 16 * wave(k / 8), 80 - 22 * wave(k / 8, -.08)), 4 * wave(k / 8, .1), 2.4 * wave(k / 4, .2), [walk(k, i) for i in range(5)], tick=k / 8) for k in range(8)]
    out["raise"] = [giant((a, b), (a, b), 0, c, tick=k / 6, fire=1 + k * .09, mouth=.3 + k * .13, wide_claw=k * .1) for k, (a, b, c) in enumerate([(34, 60, 5), (10, 40, 7), (-35, -20, 3), (-42, -70, -3), (-50, -92, -5), (-46, -86, -4)])]
    out["slam"] = [giant((a, b), (a, b), 0, c, tick=k / 5, fire=f, mouth=m, wide_claw=.5) for k, (a, b, c, f, m) in enumerate([(-30, -20, -6, 1.5, 1), (30, 84, 22, .7, 1), (32, 86, 25, .5, .7), (36, 84, 19, .6, .4), (42, 82, 10, .75, .3)])]
    out["inhale"] = [giant((mix(42, 6, k / 4), mix(80, 88, k / 4)), (mix(42, 6, k / 4), mix(80, 88, k / 4)), 0, -k * 1.6, tick=k / 5, fire=1 + k * .14, mouth=.1) for k in range(5)]
    out["blow"] = [giant((mix(28, 60, k / 3), mix(10, 70, k / 3)), (mix(28, 60, k / 3), mix(10, 70, k / 3)), 0, 8 - k * 2, tick=k / 4, fire=1.4 - k * .15, mouth=1.2 - k * .2) for k in range(4)]
    out["rush"] = [giant((20 + 8 * wave(k / 4), 4), (24, -30 + 8 * wave(k / 4)), -17, 9 + 2 * wave(k / 4), [walk(k * 2, i) for i in range(5)], tick=k / 4, fire=1.25, mouth=.9) for k in range(4)]
    out["tired"] = [giant((50, 88 + 2 * wave(k / 6)), (50, 88 + 2 * wave(k / 6, .2)), 3, 17 + 2.4 * wave(k / 6), tick=k / 6, fire=.36, mouth=.35 + .25 * wave(k / 6), tired=True) for k in range(6)]
    out["hurt"] = [giant((14, -10), (22, 0), 10, 1, tick=.2, mouth=1, wide_claw=.6), giant((44, 40), (48, 50), 5, 3, tick=.6, mouth=.6)]
    return out


def critter(kind, sq=0.0, lift=(0, 0), arm=60, open_=0.0, fire=1.0, tick=0.0, lean=0.0, dizzy=False):
    p = Page(64, 72, (32, 62))
    pal = CHAR if kind == "stump" else CONE
    if kind == "stump":
        top = -27 + sq

        def leg(i, x):
            up = lift[i % 2]
            p.limb([(x * .4, -8 + sq * .3), (x * .95, -4 - up), (x * 1.35, 0 - up)], [4.5, 3.4, 1], pal, i, False)
        leg(0, -11)
        leg(1, 11)
        for s in (-1, 1):
            a = arm if s > 0 else 180 - arm
            ex, ey = reach(s * 8 + lean * .5, -13 + sq * .6, a, 7)
            hx, hy = reach(ex, ey, a - s * 25, 6)
            p.limb([(s * 7 + lean * .5, -13 + sq * .6), (ex, ey), (hx, hy)], [2.4, 1.8, 1], pal, s, False)
            p.dots([reach(hx, hy, a + 40, 3), reach(hx, hy, a - 50, 3)], pal[3])
        p.flame(lean, top + 2, 8, 21 * fire, tick, .1, 4)
        p.limb([(0, -8 + sq * .3), (lean, top + 5)], [9.6 + sq * .3, 9 + sq * .2], pal, .7, flat=top)
        leg(2, -5)
        leg(3, 6)
        for s in (-1, 1):
            p.limb([(lean + s * 6, top + 4), (lean + s * 9, top - 4 - s)], [2.6, .8], pal, s, False)
        p.disc(lean, top - 1, 8, 3.4, CUT, False)
        p.flame(lean, top, 5, 11 * fire, tick, .6, 3)
        cx, cy = lean * .7, top + 9
    else:
        mid = round(-14 + sq * .5)
        for i, x in enumerate((-5, 5)):
            p.limb([(x, -5), (x * 1.3, 0 - lift[i])], [2.2, 2.4], pal, i, False)
        p.flame(lean, mid - 11, 7, 22 * fire, tick, .4, 4)
        body = p.limb([(0, mid + 4), (lean * .6, mid - 4), (lean, mid - 12)], [11.5 + sq * .3, 9.5 + sq * .2, 3.5], pal, 0, False)
        # Escamas en hileras alternas. Al tomar aire se abren y por la rendija se ve la brasa.
        v = p.y - mid + 40
        row = v // 5
        u = (p.x - np.rint(lean * np.clip((mid - p.y) / 12, 0, 1)) + 60 + (row % 2) * 4) % 8
        rim = body & (v % 5 == np.where(np.abs(u - 4) <= 1, 4, np.where(np.abs(u - 4) <= 2, 3, np.where(np.abs(u - 4) <= 3, 1, 0))))
        p.ink(rim, FIRE[3] if open_ > .45 else FIRE[1] if open_ > .15 else pal[1])
        if open_ > .45:
            p.ink(np.roll(rim, 1, 0) & body, FIRE[1])
        p.limb([(lean, mid - 14), (lean + 1, mid - 18)], [1.6, 1.2], pal, 0, False)
        cx, cy = lean * .5, mid + 1
        p.ink(((p.x - cx) / 8.5) ** 2 + ((p.y - cy) / 3.6) ** 2 <= 1, pal[0])
    if dizzy:
        for s in (-1, 1):
            p.dots([(cx + s * 4 + d, cy + d * e) for d in (-1, 0, 1) for e in (-1, 1)], FIRE[4])
        return p.image()
    for s in (-1, 1):
        eye(p, round(cx) + s * (5 if kind == "stump" else 4), round(cy) - 1, s, FIRE, False, False, 3 if kind == "stump" else 0)
    if kind == "stump":
        for i in range(-4, 5):
            p.dots([(cx + i, cy + 5 + (abs(i) % 2) + j) for j in range(int(1 + open_ * 2))], FIRE[2] if open_ else pal[0])
    elif open_ > .5:
        p.dots([(cx + i, cy + 4 + j) for i in (-1, 0, 1) for j in (0, 1, 2)], FIRE[4])
    return p.image()


def critter_clips(kind):
    c = lambda **k: critter(kind, **k)
    return {
        "walk": [c(sq=1.6 * wave(k / 8, .25), lift=(max(0, wave(k / 8)) * 5, max(0, -wave(k / 8)) * 5), arm=55 + 25 * wave(k / 8), lean=1.6 * wave(k / 8), tick=k / 8) for k in range(8)],
        "warn": [c(sq=1 + k * 1.5, arm=60 - k * 34, open_=k / 4, fire=1 + k * .12, tick=k / 5) for k in range(5)],
        "leap": [c(sq=-3, lift=(3, 3), arm=-45, open_=1, fire=1.35, tick=k / 2) for k in range(2)],
        "rest": [c(sq=s, arm=a, open_=o, fire=f, tick=k / 4) for k, (s, a, o, f) in enumerate([(6, 20, .8, .6), (4, 45, .4, .6), (1, 65, .2, .7), (0, 60, 0, .85)])],
        "tired": [c(sq=2 + wave(k / 6), arm=80, fire=.45, tick=k / 6) for k in range(6)],
        "hit": [c(sq=-2, arm=-30, lift=(3, 1), lean=6, fire=.7, tick=.3, dizzy=True), c(sq=1, arm=20, lean=3, fire=.8, tick=.7, dizzy=True)],
    }


def bind(clips, name, info):
    first = next(iter(clips.values()))[0]
    cols = max(map(len, clips.values()))
    atlas = Image.new("RGBA", (first.width * cols, first.height * len(clips)))
    info[name] = {"w": first.width, "h": first.height}
    for r, (clip, frames) in enumerate(clips.items()):
        info[name][clip] = [r, len(frames)]
        for c, f in enumerate(frames):
            atlas.paste(f, (c * f.width, r * f.height))
    atlas.save(OUT / f"{name}.png")
    print(name, sum(map(len, clips.values())), "cuadros")


def main():
    info = {}
    bind(giant_clips(), "flame_boss", info)
    bind({"idle": [giant((52 + 3 * wave(k / 8), 84 + 3 * wave(k / 8, -.1)), (52 + 3 * wave(k / 8, .1), 84 + 3 * wave(k / 8)), 0, 1.2 * wave(k / 8), tick=k / 8, well=True) for k in range(8)]}, "guardian", info)
    bind(critter_clips("stump"), "stump_foe", info)
    bind(critter_clips("cone"), "cone_foe", info)
    fires = []
    for k in range(8):
        p = Page(48, 48, (24, 42))
        for i, (a, b) in enumerate((((-13, 1), (9, -5)), ((13, 1), (-9, -5)))):
            p.limb([a, b], [3.2, 2.6], CHAR, i)
        p.flame(0, 0, 14, 34, k / 8, .2, 5)
        p.limb([(-8, 3), (9, 3)], [2.8, 2.8], CHAR, 3)
        fires.append(p.image())
    bind({"burn": fires}, "fire", info)
    tool = Page(34, 16, (4, 6))
    tool.limb([(0, 0), (25, 0)], [1.3, 1.3], CUT + [CUT[4]], 0, False)
    tool.limb([(23, 0), (24, 6)], [3, 4], IRON + [IRON[4]], 0, False)
    tool.image().save(OUT / "axe.png")
    (ROOT / "data/world/living_flame.json").write_text(json.dumps(info), encoding="utf8")


if __name__ == "__main__":
    main()
