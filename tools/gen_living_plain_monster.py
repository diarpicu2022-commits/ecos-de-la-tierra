"""Enemigos de la Llanura: el Espectro del Monocultivo, hecho de cañas secas de una sola semilla, y dos animales atrapados.

Mismo método que gen_living_monster.py: piezas articuladas, cuadro a cuadro y con el contorno de LPC.
Escribe assets/world/living/{specter,milpa_guardian,worm_foe,moth,sack_foe,armadillo}.png y data/world/living_specter.json.
"""
import json
import math
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from gen_living_monster import BARK, FIRE, LEAF, ROOT, Page, bind, reach, rgb, wave

INK = "#170e16"
DRY = ["#22141a", "#5a3e32", "#86643f", "#b08c54", "#d6b674", "#f6e2a8"]
CANE = ["#22141a", "#4a3230", "#6e4c3a", "#92694a", "#b48a5e", "#d8b484"]
PALE = ["#3a2620", "#a8844c", "#d4b468", "#f0d890", "#fcf0c0", "#ffffff"]
GOLD = ["#4a2a10", "#a06414", "#d49420", "#f0b830", "#ffdc60", "#fff4b0"]
SILK = ["#240c14", "#5a1c28", "#8a3034", "#b84c40", "#dc7858", "#f8b088"]
GREEN = ["#14302a", "#22603a", "#38883e", "#5cae48", "#94d05c", "#d0ee84"]
SQUASH = ["#4a1c10", "#a8441c", "#d8682a", "#f08c3c", "#ffb460", "#ffdca0"]
LIME = ["#3a2e30", "#a08c84", "#c8b8a4", "#e4d8c0", "#f6eed8", "#ffffff"]
GRUB = ["#1c2a1c", "#4a6434", "#6c8c40", "#94b050", "#c0d070", "#e8f0a8"]
SHELL = ["#2a1c1c", "#6c5044", "#947260", "#b8947c", "#d8b8a0", "#f4dcc8"]
KERNELS = [GOLD, SILK, ["#241030", "#4c2868", "#704094", "#9860bc", "#c08ce0", "#e8c4ff"], PALE]


def blade(p, x, y, ang, n, wide, pal, bend=0.0, seed=0):
    """Hoja larga: nace angosta, se ensancha y termina en punta. bend la dobla hacia un lado."""
    pts, a = [(x, y)], ang
    for i in range(4):
        pts.append(reach(*pts[-1], a, n / 4))
        a += bend / 3
    p.limb(pts, [wide * .55, wide, wide * .85, wide * .5, .4], pal, seed, False)
    rib = [(pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t) for i in range(3) for t in np.linspace(0, 1, max(2, int(n / 5)))]
    p.dots(rib, pal[1])


def cob(p, x, y, w, h, tilt, pals, seed=0, bald=0):
    """Mazorca con sus hileras de granos en relieve. bald quita algunos granos."""
    c, s = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
    u, v = (p.x - x) * c + (p.y - y) * s, -(p.x - x) * s + (p.y - y) * c
    half = w / 2 * np.sqrt(np.clip(1 - np.abs(v / (h / 2)) ** 2.6, 0, 1)) * (1 - .16 * np.clip(-v / h, 0, .5))
    m = (np.abs(v) <= h / 2) & (np.abs(u) <= half)
    p.edge(m, INK)
    q = np.arcsin(np.clip(u / np.maximum(half, 1), -1, 1)) / math.pi * 7
    col, row = np.rint(q).astype(int), np.floor((v + h / 2) / 4.2).astype(int)
    fu, fv = np.abs(q - col), np.abs((v + h / 2) / 4.2 - row - .5)
    tone = 3.2 - u / w * 3.0 - v / h * 1.2 - (fu > .36) * 1.4 - (fv > .36) * 1.2 + ((fu < .2) & (fv < .2)) * .6
    who = np.abs(np.floor(np.sin(col * 12.9898 + row * 78.233 + seed) * 43758.5453)).astype(int) % 11
    who = np.where(who < len(pals) - 1, who + 1, 0) if len(pals) > 1 else who * 0
    table = np.array([[rgb(k) for k in pal] for pal in pals], np.uint8)
    t = np.clip(np.rint(tone), 1, 5).astype(int)
    p.px[m] = np.concatenate([table[who, t], np.full((*m.shape, 1), 255, np.uint8)], -1)[m]
    if bald:
        gone = m & ((col * 7 + row * 5 + seed) % 11 < bald)
        p.ink(gone, "#4a2c22")
    return m


def bean_vine(p, pts, seed, tick):
    """El fríjol abraza la caña en espiral, con flores rojas."""
    for i, (x, y) in enumerate(pts):
        p.limb([(x, y), (x + 1.5 * wave(tick, i * .2), y - 1)], [3.4, 2.6], GREEN, i + seed, False)
        if i % 2 == 0:
            p.dots([(x + a, y - 2 + c) for a in (0, 1) for c in (0, 1)], "#f4685c")


def specter(la=(60, 78), ra=(60, 78), lean=0.0, crouch=0.0, open_=0.0, tick=0.0, well=False, tired=False, hurt=False, shut=0.0, float_=0.0, spread=0.0):
    """Brazos con 90 hacia abajo y 0 hacia afuera. open_ abre las brácteas del pecho y shut las cierra como capullo."""
    p = Page(240, 226, (120, 188))
    stem, husk = (CANE, DRY) if not well else (GREEN, GREEN)
    d = np.hypot(p.x / 46, (p.y - 1) / 11)
    if well:
        p.ink(d <= 1, "#3e2420"); p.ink(d <= .9, "#5a3828")
    else:
        p.ink((d <= 1) & ((p.x + p.y) % 2 == 0), "#2a1820"); p.ink(d <= .8, "#2a1820")
    hip = (lean * .35, -52 + crouch * .8 - float_)
    chest = (lean, -96 + crouch - float_)
    # Falda de hojas secas que rozan el suelo: no tiene pies.
    n = 13
    for layer in (0, 1):
        for i in range(n):
            t = i / (n - 1) * 2 - 1
            if (i + layer) % 2:
                continue
            x = hip[0] + t * 15
            sway = 5 * wave(tick, i * .13) + spread * t * 14
            blade(p, x, hip[1] - 4, 90 - t * 26 + sway, 56 - abs(t) * 6 + float_ + (0 if layer else 5) - crouch * .8, 6.4, husk if layer or well else CANE, -t * 12 + sway, i)
    # Tallo: cañas amarradas, siempre del mismo grueso.
    for i in (-2, 2, -1, 1, 0):
        p.limb([(hip[0] + i * 6, hip[1] + 4), (chest[0] + i * 8.4, chest[1] + 10), (chest[0] + i * 9.6, chest[1] - 12)], [4.2, 4.6, 4], stem, i, False)
        for k in (.25, .6, .95):
            x = hip[0] + i * 6 + (chest[0] + i * 9 - hip[0] - i * 6) * k
            y = hip[1] + 4 + (chest[1] - 8 - hip[1]) * k
            p.dots([(x + e, y) for e in range(-3, 4)], stem[1])
    rope = ["#1c1420", "#3c3444", "#5c5264", "#80748a", "#a89cb0", "#d0c8d8"] if not well else SILK
    for y, w in ((hip[1] + 1, 17), (hip[1] - 16, 18)):
        p.limb([(hip[0] - w, y - 1), (hip[0], y + 2), (hip[0] + w, y - 1)], [2, 2, 2], rope, 0, False)
    if not well:  # La etiqueta de la semilla patentada.
        tx, ty = hip[0] + 17, hip[1] + 12 + wave(tick)
        m = (np.abs(p.x - tx) < 8) & (np.abs(p.y - ty) < 9)
        p.edge(m, INK); p.ink(m, "#eab020")
        for e in (-5, -3, -2, 1, 3, 5):
            p.dots([(tx + e, ty + j) for j in range(-5, 4)], INK)
    # Pecho: si se abre, adentro queda la única semilla de la que salieron todas.
    gap = open_ * 15
    if open_ > .05:
        core = np.hypot((p.x - chest[0]) / (gap + 7), (p.y - chest[1] - 2) / 23) < 1
        p.edge(core, INK); p.ink(core, "#2c121c")
        if not well:
            p.flame(chest[0], chest[1] + 16, 5 + gap * .5, 30, tick, .2, 4)
            p.limb([(chest[0], chest[1] + 9), (chest[0], chest[1] - 1)], [5.4, 2.2], PALE, 0, False)
    if not (open_ > .05):
        for s in (-1, 1):
            blade(p, chest[0] + s * 4, chest[1] + 26, -90 - s * 4, 48, 10, husk, s * 16, s)
        blade(p, chest[0], chest[1] + 28, -90, 42, 8, husk, 0, 3)
    else:
        for s in (-1, 1):
            blade(p, chest[0] + s * (5 + gap * .3), chest[1] + 26, -90 + s * (10 + open_ * 26), 46, 9.5, husk, s * 34, s)
    arms = []
    for s, (a, c) in ((-1, la), (1, ra)):
        sx, sy = chest[0] + s * 25, chest[1] - 9
        a, c = a + shut * 50, c + shut * 75
        q = (a, c) if s > 0 else (180 - a, 180 - c)
        elbow = reach(sx, sy, q[0], 37)
        arms.append((s, (sx, sy), elbow, reach(*elbow, q[1], 36), q))

    def arm(s, shoulder, elbow, hand, q):
        for off in (-2.6, 2.6):
            f = lambda pt, a: reach(*pt, a + 90, off)
            p.limb([f(shoulder, q[0]), f(elbow, (q[0] + q[1]) / 2), f(hand, q[1])], [4.6, 3.8, 3], stem, off, False)
        for a, b_ in ((shoulder, elbow), (elbow, hand)):
            for k in (.35, .8):
                x, y = a[0] + (b_[0] - a[0]) * k, a[1] + (b_[1] - a[1]) * k
                blade(p, x, y, (q[0] if a is shoulder else q[1]) + s * 38, 20, 3.4, husk, s * 60, k)
        p.disc(*elbow, 5, 5, [stem[0], stem[2], stem[3], stem[3], stem[4]], False)
        if well:
            bean_vine(p, [(shoulder[0] + (elbow[0] - shoulder[0]) * k + 3 * math.sin(k * 14), shoulder[1] + (elbow[1] - shoulder[1]) * k) for k in (.2, .5, .8)] +
                      [(elbow[0] + (hand[0] - elbow[0]) * k, elbow[1] + (hand[1] - elbow[1]) * k + 2 * math.sin(k * 12)) for k in (.3, .65)], s, tick)
            for a in (-24, 0, 24):
                blade(p, *hand, q[1] + a, 15, 3.6, GREEN, a * .4, a)
        else:  # Garras de hoja, curvas como hoz.
            for a, m in ((-34, 23), (-8, 29), (20, 24)):
                blade(p, *hand, q[1] + a * s, m, 4.2, DRY, -s * 46, a)
    if not shut:
        for q in arms:
            arm(*q)
    # Hombros: hojas en abanico. Sano lleva calabazas en flor.
    for s in (-1, 1):
        sx, sy = chest[0] + s * 23, chest[1] - 11
        for i, a in enumerate((-64, -34, -4, 24)):
            blade(p, sx, sy, (a if s > 0 else 180 - a) + 2 * wave(tick, i * .2), 30 - i * 2, 5.6, husk, s * 34, i)
        if well:
            for dx, r in ((-6, 6), (5, 8)):
                p.limb([(sx + dx - 3, sy - 3), (sx + dx + 3, sy - 3)], [r, r], SQUASH, 0, False)
                for e in (-4, 0, 4):
                    p.dots([(sx + dx + e, sy - 3 + j) for j in range(-r + 2, r - 1)], SQUASH[1])
                p.limb([(sx + dx, sy - 3 - r), (sx + dx + 1, sy - 6 - r)], [1.4, 1], GREEN, 0, False)
    # Cabeza: una mazorca grande entre brácteas abiertas, con barba de elote.
    hx, hy = chest[0] + lean * .35, chest[1] - 39 + (10 if tired else 0) + shut * 16
    tilt = lean * .5 + (9 if tired else 0) + (0 if well else 3 * wave(tick))
    for i, (a, m) in enumerate(((-150, 38), (-30, 38), (-122, 46), (-58, 46))):
        blade(p, hx, hy + 18, a + tilt + (24 if tired else 0) * (1 if a > -90 else -1) * .5 + 2 * wave(tick, i * .25), m, 7.5, husk, (30 if a > -90 else -30) * (1 - shut), i)
    for i in range(-3, 4):
        x, y = reach(hx, hy, tilt - 90, 21)
        p.limb([(x + i, y + 2), (x + i * 3.4 + 2 * wave(tick, i * .1), y - 9 + abs(i)), (x + i * 5.4 + 4 * wave(tick, i * .1 + .1), y - 14 + abs(i) * 3.4)], [1.6, 1.2, .5], SILK if not well else GOLD, i, False)
    cob(p, hx, hy, 33, 46, tilt, [PALE] if not well else KERNELS, 2, 0 if well else 1)
    ex0, ey0 = round(hx), round(hy - 3)
    if well:
        for s in (-1, 1):
            for j in (-2, -1, 2, 3):  # Un respiro claro alrededor para que la cara se lea entre granos.
                p.dots([(ex0 + s * 7 + i, ey0 + 3 + j - round(i * i / 7)) for i in range(-5, 6)], GOLD[4])
            for j in (0, 1):
                p.dots([(ex0 + s * 7 + i, ey0 + 3 + j - round(i * i / 7)) for i in range(-4, 5)], INK)
        for j in (-1, 2, 3):
            p.dots([(ex0 + i, ey0 + 12 + (abs(i) < 4) + j) for i in range(-6, 7)], GOLD[4])
        p.dots([(ex0 + i, ey0 + 12 + (abs(i) < 4) + j) for i in range(-5, 6) for j in (0, 1)], INK)
    else:
        for s in (-1, 1):
            ex, ey = ex0 + s * 7, round(ey0 + s * tilt * .1)
            if hurt:
                p.dots([(ex + k + e, ey + k * z + 1) for k in range(-3, 4) for z in (-1, 1) for e in (0, 1)], INK)
                continue
            for i in range(-5, 6):  # Huecos sin granos, inclinados al centro.
                t = ey - 2 + round(-s * i * .5)
                tall = (7 if not tired else 3) - (abs(i) > 3) * 3
                p.dots([(ex + i, t + j) for j in range(-1, tall + 1)], INK)
                if abs(i) < 4:
                    p.dots([(ex + i, t + j) for j in range(1, tall)], (FIRE[1] if tired else FIRE[2] if abs(i) > 2 else FIRE[4]))
        for i in range(-9, 10):  # Boca: una hilera de granos rotos.
            j = round(hy + 10 - (abs(i) > 6) * 2)
            p.dots([(hx + i, j + k) for k in range(0, 6 if not tired else 7)], INK)
            if i % 4 in (0, 1) and abs(i) < 9:
                p.dots([(hx + i, j + k) for k in (0, 1)], PALE[4]); p.dots([(hx + i + 2, j + k) for k in (4, 5)], PALE[3])
    if shut:
        for s in (-1, 1):
            blade(p, chest[0] + s * 24, hip[1] + 6, -90 - s * 4, 98 * min(1, .5 + shut * .5), 15, husk, -s * 22 * shut, s)
        blade(p, chest[0], hip[1] + 10, -90, 88 * min(1, .4 + shut * .6), 15, husk, 0, 5)
        for q in arms:
            if shut < .5:
                arm(*q)
    return p.image()


def draw(k):
    return specter(**k)


def specter_clips():
    s = lambda **k: k
    path = lambda pts, **more: [s(la=a, ra=c, lean=l, crouch=k, open_=o, tick=i / len(pts), **more) for i, (a, c, l, k, o) in enumerate(pts)]
    out = {"idle": [s(la=(52 + 4 * wave(k / 8), 82 + 6 * wave(k / 8, .1)), ra=(52 + 4 * wave(k / 8, .5), 82 + 6 * wave(k / 8, .6)), float_=2 + 2 * wave(k / 8), tick=k / 8) for k in range(8)]}
    out["walk"] = [s(la=(60 + 8 * wave(k / 8), 100), ra=(60 - 8 * wave(k / 8), 100), lean=6 + 2 * wave(k / 8), float_=5 + 2 * wave(k / 4), spread=.5, tick=k / 8) for k in range(8)]
    out["raise"] = path([((30, 40), (30, 40), 0, 4, 0), ((0, -14), (0, -14), 0, 5, 0), ((-14, -36), (-14, -36), 0, 1, 0), ((-22, -56), (-22, -56), 0, -2, 0), ((-25, -62), (-25, -62), 0, -3, 0), ((-24, -60), (-24, -60), 1, -2, 0)])
    out["slam"] = path([((0, 30), (0, 30), 2, 6, 0), ((50, 116), (50, 116), 0, 16, 0), ((56, 128), (56, 128), 0, 18, .2), ((58, 112), (58, 112), 0, 12, .6), ((60, 96), (60, 96), 0, 8, 1)])
    out["split"] = path([((70, 120), (70, 120), 0, 8, 0), ((40, 60), (40, 60), 0, 4, 0), ((8, 6), (8, 6), 0, 0, 0), ((-4, -10), (-4, -10), 0, -3, 0), ((-6, -14), (-6, -14), 0, -3, 0)], spread=1)
    out["throw"] = path([((-14, -56), (60, 90), -8, 0, 0), ((-24, -76), (60, 90), -12, 2, 0), ((10, 20), (56, 84), 8, 6, 0), ((40, 60), (56, 84), 10, 8, 0), ((52, 78), (54, 82), 4, 4, 0)])
    out["shut"] = [s(crouch=2 + 3 * k, tick=k / 5, shut=max(.01, k / 4)) for k in range(5)]
    out["tired"] = [s(la=(76, 94 + 4 * wave(k / 6)), ra=(76, 94 - 4 * wave(k / 6)), lean=2 * wave(k / 6), crouch=16 + 1.6 * wave(k / 6), open_=1, tick=k / 6, tired=True) for k in range(6)]
    out["hurt"] = [s(la=(20, 0), ra=(20, 0), lean=-9, crouch=5, open_=.9, tick=.2, hurt=True), s(la=(44, 56), ra=(44, 56), lean=-4, crouch=7, open_=.8, tick=.6, hurt=True)]
    with ProcessPoolExecutor(6) as pool:
        return {c: list(pool.map(draw, v)) for c, v in out.items()}


def worm(arch=0.0, rear=0.0, tick=0.0, dizzy=False, limp=0.0, bite=0.0):
    """Gusano cogollero metido en una mazorca. Avanza recogiendo el cuerpo."""
    p = Page(64, 72, (32, 62))
    d = np.hypot(p.x / 19, (p.y - 1) / 4)
    p.ink(d <= 1, "#2a1820")
    # Cola que sale de la tusa.
    pts = [(20 - arch * 4, -4), (12 - arch * 2, -6 - arch * 9), (3, -8 - arch * 5 - rear * 5), (-5 - rear * 2, -13 - rear * 12 + limp * 5)]
    p.limb(pts, [3.4, 6, 8, 8.4], GRUB, 0, False)
    for k in np.linspace(.08, .92, 7):
        i = min(2, int(k * 3)); f = k * 3 - i
        x, y = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * f, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * f
        p.dots([(x + e * .3, y + e) for e in range(-4, 5)], GRUB[1]); p.dots([(x + 1, y - 4), (x + 2, y - 4)], "#f0e0a0")
        p.limb([(x, y + 5), (x - 1, y + 8)], [1.5, 1], GRUB, k, False)
    # Mazorca y brácteas por armadura.
    cx, cy = 13, -17 - arch * 7 - rear * 2 + limp * 4
    for a in (-34, 26):
        blade(p, cx - 6, cy + 1, a, 23, 4.4, DRY, 14, a)
    cob(p, cx, cy, 16, 25, 74 - arch * 10 + rear * 12, [GOLD], 1, 1)
    blade(p, cx - 10, cy + 6, -6, 20, 3.6, DRY, -14, 2)
    # Cabeza redonda con mandíbulas y casco oscuro.
    hx, hy = pts[3][0] - 6, pts[3][1] - 2 - wave(tick) * .6
    head = ["#1a1216", "#46302c", "#6c4c3c", "#92704e", "#b89468", "#e0c090"]
    for s in (-1, 1):
        p.limb([(hx - 4, hy + 5 + s * 2), (hx - 9, hy + 7 + s * (3 + bite * 4)), (hx - 11, hy + 6 + s * (1 + bite * 2))], [1.8, 1.4, .6], head, s, False)
    p.limb([(hx - 1, hy), (hx + 1, hy + 1)], [7.6, 7.4], head, 0, False)
    p.dots([(hx - 1 + e, hy - 6 + abs(e)) for e in range(-2, 3)], PALE[3])
    for s in (-1, 1):
        ex, ey = hx - 2 + s * 4, hy + 1
        if dizzy:
            p.dots([(ex + k, ey + k * e) for k in (-2, -1, 0, 1, 2) for e in (-1, 1)], PALE[4])
        else:
            for i in (-2, -1, 0, 1, 2):
                t = round(ey) - 1 + round(-s * i * .6)
                p.dots([(round(ex) + i, t + j) for j in range(0, 4)], INK)
                if abs(i) < 2:
                    p.dots([(round(ex) + i, t + j) for j in (1, 2)], FIRE[4 if limp < .3 else 1])
    return p.image()


def sack(sq=0.0, legs=0.0, tick=0.0, roll=None, dizzy=False, peek=1.0, lean=0.0):
    """Armadillo enredado en un bulto de abono. Se hace bola y rueda."""
    p = Page(64, 72, (32, 62))
    d = np.hypot(p.x / 19, (p.y - 1) / 4)
    p.ink(d <= 1, "#2a1820")
    if roll is not None:
        cy = -17 - 4 * abs(wave(roll * .5))
        r = np.hypot(p.x, p.y - cy)
        m = r <= 17 + .8 * np.sin(np.arctan2(p.y - cy, p.x) * 5 + roll * math.tau)
        p.edge(m, INK)
        a = np.arctan2(p.y - cy, p.x) - roll * math.tau
        tone = np.clip(np.rint(3.4 - p.x / 17 - (p.y - cy) / 12), 1, 5).astype(int)
        p.px[m] = np.array([(*rgb(c), 255) for c in LIME], np.uint8)[tone[m]]
        band = m & (np.abs(np.sin(a)) < .3) & (r > 4)
        p.px[band] = np.array([(*rgb(c), 255) for c in SHELL], np.uint8)[tone[band]]
        p.ink(m & (np.abs(np.abs(np.sin(a)) - .3) < .05) & (r > 4), SHELL[0])
        p.ink(m & (np.abs(r - 11) < 2) & (np.cos(a) > .72), "#cf4038")
        return p.image()
    for i, x in enumerate((-9, 9, -4, 13)):
        up = max(0, wave(legs, (i % 2) * .5 + (i > 1) * .25)) * 4
        p.limb([(x, -9), (x - 1 + up * .5, -1 - up)], [3.4, 2.6], SHELL, i, False)
        p.dots([(x - 3 + e, 1 - up) for e in (0, 2)], PALE[4])
    p.limb([(16, -10), (24, -7), (29, -3 - wave(tick) * 2)], [3, 2, .8], SHELL, 0, False)
    # Hocico y orejas por la boca del bulto.
    hx, hy = -9 - peek * 9 + lean, -13 + sq * .6
    for s in (0, 1):
        p.limb([(hx + 5 + s * 5, hy - 5), (hx + 7 + s * 5, hy - 13 + (3 if dizzy else 0))], [2.8, 1.6], SHELL, s, False)
    p.limb([(hx + 6, hy), (hx - 1, hy + 3), (hx - 7, hy + 5)], [6.4, 4.8, 2.2], SHELL, 0, False)
    p.dots([(hx - 9 + e, hy + 5 + j) for e in (0, 1) for j in (-1, 0)], INK)
    if dizzy:
        p.dots([(hx + 2 + k, hy + k * e) for k in (-2, -1, 0, 1, 2) for e in (-1, 1)], INK)
    else:
        p.dots([(hx + i, hy - 2 + j + (i > 1)) for i in range(0, 5) for j in (0, 1, 2)], INK); p.dots([(hx + 1 + i, hy - 1 + j) for i in (0, 1) for j in (0, 1)], FIRE[4])
    # Bulto roto: costuras, nudo y el rótulo rojo con tres mazorcas iguales.
    u, v = p.x - 6 - lean * .5, p.y + 17 - sq
    m = (np.abs(u / (15.5 + sq * .6)) ** 2.6 + np.abs(v / (14 - sq * .5)) ** 2.6) <= 1 + .05 * np.sin(u * .9)
    p.edge(m, INK)
    fold = np.sin(u * .5 + v * .28)
    tone = np.clip(np.rint(3.7 - u / 13 - v / 11 - (fold > .86) * 1.1), 1, 5).astype(int)
    p.px[m] = np.array([(*rgb(c), 255) for c in LIME], np.uint8)[tone[m]]
    label = m & (np.abs(u - 1) < 8.5) & (np.abs(v - 1) < 6)
    p.ink(label, "#cf4038"); p.ink(label & (v < -3), "#ec6a4a")
    for e in (-1.5, 3.5, 8.5):
        p.limb([(3 + e, -14 + sq), (3 + e, -19 + sq)], [1.1, .7], [LIME[5]] * 6, 0, False)
    tear = m & (np.hypot((u - 13) / 5, (v + 4) / 7) < 1 + .25 * np.sin(np.arctan2(v + 4, u - 13) * 5))
    p.ink(tear, SHELL[2]); p.ink(tear & (p.x % 4 < 1), SHELL[1])
    p.dots([(-7 + e % 2, -23 + sq + e * 3) for e in range(4)], LIME[1])
    for i in range(3):  # Granos blancos que se riegan.
        k = (tick + i / 3) % 1
        p.dots([(18 + i * 2 + k * 3, -18 + k * 18)], LIME[5])
    return p.image()


def moth(k):
    """Mariposa del cogollero, ya libre."""
    p = Page(32, 32, (16, 26))
    f = (1, .6, .25, .6)[k]
    y = -14 - (0, 2, 3, 1)[k]
    for s in (-1, 1):
        p.limb([(s * 1, y - 1), (s * (3 + 7 * f), y - 6)], [2, 4.6 * (.5 + f * .5)], GOLD, s, False)
        p.limb([(s * 1, y + 1), (s * (2 + 5 * f), y + 5)], [1.6, 3.6 * (.5 + f * .5)], SQUASH, s, False)
        p.dots([(s * (3 + 7 * f), y - 6), (s * (3 + 7 * f) + 1, y - 6)], INK)
        p.dots([(s, y - 6), (s * 2, y - 8)], INK)
    p.limb([(0, y - 3), (0, y + 5)], [1.2, .9], BARK, 0, False)
    return p.image()


def armadillo(k):
    """Armadillo suelto. Mira a la derecha, igual que la tortuga."""
    t = k / 4
    p = Page(32, 32, (16, 26))
    for x, o in ((-5, 0), (5, .5)):
        p.limb([(x, -4), (x + 2.6 * wave(t, o), 0)], [1.8, 1.3], SHELL, o, False)
    p.limb([(-8, -5), (-14, -2)], [1.8, .6], SHELL, 0, False)
    p.limb([(8, -6), (12, -4), (14, -3)], [3, 2, .9], SHELL, 0, False)
    p.limb([(7, -9), (6, -12)], [1.3, .8], SHELL, 0, False)
    p.limb([(-4, -7), (4, -7)], [5.4, 5.4], SHELL, 0, False)
    for x in (-5, -2, 1, 4):
        p.dots([(x + (abs(y + 7) > 3), y) for y in range(-11, -2)], SHELL[1])
    p.dots([(10, -6)], INK)
    return p.image()


def main():
    info = {}
    bind(specter_clips(), "specter", info)
    bind({"idle": [specter((62 + 3 * wave(k / 8), 86 + 3 * wave(k / 8)), (62 + 3 * wave(k / 8, .5), 86 + 3 * wave(k / 8, .5)), crouch=5 + 1.4 * wave(k / 8), tick=k / 8, well=True) for k in range(8)]}, "milpa_guardian", info)
    bind({
        "walk": [worm(arch=max(0, wave(k / 8)), tick=k / 8) for k in range(8)],
        "warn": [worm(rear=k / 4, tick=k / 5, bite=k / 4) for k in range(5)],
        "leap": [worm(rear=.2, arch=-.3, bite=1, tick=k / 2) for k in range(2)],
        "rest": [worm(limp=.8 - k * .25, tick=k / 4) for k in range(4)],
        "tired": [worm(limp=.5 + .1 * wave(k / 6), tick=k / 6) for k in range(6)],
        "hit": [worm(rear=.6, tick=.3, dizzy=True), worm(rear=.2, tick=.7, dizzy=True)]}, "worm_foe", info)
    bind({
        "walk": [sack(legs=k / 8, sq=wave(k / 4), tick=k / 8) for k in range(8)],
        "warn": [sack(sq=k * .9, tick=k / 5, peek=1 - k / 3.4, lean=k * .8) for k in range(5)],
        "leap": [sack(roll=k / 4) for k in range(4)],
        "rest": [sack(sq=4 - k, tick=k / 4, peek=k / 3) for k in range(4)],
        "tired": [sack(sq=3 + wave(k / 6), tick=k / 6, peek=1.1) for k in range(6)],
        "hit": [sack(sq=-2, tick=.3, dizzy=True, lean=4), sack(sq=2, tick=.7, dizzy=True, lean=2)]}, "sack_foe", info)
    bind({"hop": [moth(k) for k in range(4)]}, "moth", info)
    bind({"hop": [armadillo(k) for k in range(4)]}, "armadillo", info)
    (ROOT / "data/world/living_specter.json").write_text(json.dumps(info), encoding="utf8")


if __name__ == "__main__":
    main()
