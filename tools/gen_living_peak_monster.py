"""Enemigos de la Cumbre: el Coloso del Deshielo, roca caliente con el glaciar a cuestas, y dos animales atrapados.

Las piezas son bloques tallados, no ramas: cada cara es plana y recibe su propia luz.
Escribe assets/world/living/{colossus,glacier_guardian,ember_foe,bear_cub,frost_foe,rabbit,snowball}.png y data/world/living_colossus.json.
"""
import json
import math
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from gen_living_monster import FIRE, ROOT, Page, bind, reach, wave
from gen_living_peak import ICE, SILVER, SLATE, SNOW, cap, facet, spear, GOLD

INK = "#110e18"
ROCK = ["#141019", "#2c2630", "#423840", "#5a4c50", "#766462", "#968078"]
RIME = ["#1a2c48", "#3c6488", "#5c8cac", "#8cb8cc", "#c0dce4", "#f4fcfc"]
FUR = ["#160e12", "#2c1c1e", "#422a28", "#5c3c32", "#785240", "#987054"]
CREAM = ["#5a3c2c", "#b08c60", "#d0ac7c", "#e8cc9c", "#f6e4c0", "#ffffff"]
HARE = ["#2a1c1c", "#6a4c3c", "#8c6a50", "#ac8a68", "#ccac88", "#ecd4b4"]


def block(p, a, c, w0, w1, pal, tone=3.0, cracks=0, seed=0):
    """Bloque entre dos puntos: ancho w0 al salir y w1 al llegar, con las puntas talladas."""
    dx, dy = c[0] - a[0], c[1] - a[1]
    k = math.hypot(dx, dy) or 1
    ux, uy = dx / k, dy / k
    q = lambda t, s: (a[0] + dx * t - uy * s, a[1] + dy * t + ux * s)
    pts = [q(-.1, w0 * .55), q(.12, w0), q(.8, w1), q(1.08, w1 * .5), q(1.08, -w1 * .5), q(.8, -w1), q(.12, -w0), q(-.1, -w0 * .55)]
    return facet(p, pts, pal, tone, light=1.35, cracks=cracks, seed=seed)


def vein(p, pts, hot=1.0):
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        n = max(3, int(math.hypot(bx - ax, by - ay)))
        s = [(ax + (bx - ax) * i / n, ay + (by - ay) * i / n) for i in range(n + 1)]
        p.dots([(x + e, y + 1) for x, y in s for e in (-1, 1)], FIRE[0])
        p.dots([(x + e, y) for x, y in s for e in (0, 1)], FIRE[2 if hot < .6 else 3])
    if hot > .8:
        p.dots(pts[1:-1], FIRE[5])


def shard(p, x, y, ang, n, w, pal, seed=0):
    tip = reach(x, y, ang, n)
    l, r, m = reach(x, y, ang - 90, w), reach(x, y, ang + 90, w), reach(x, y, ang, n * .55)
    facet(p, [l, reach(*m, ang - 90, w * .8), tip, reach(*m, ang + 90, w * .7), r], pal, 3.3, reach(x, y, ang, n * .4), 1.7, seed=seed)


def tuft_on(p, x, y, r, seed):
    for i in range(7):
        spear(p, x, y, -90 + (i - 3) * 27, r, 3.4, SILVER, (i - 3) * 6, i + seed)
    for a in (-118, -66):
        q = reach(x, y, a, r + 3)
        p.limb([(x, y - 3), q], [1.1, .9], SILVER, 0, False)
        p.disc(*q, 3, 3, [GOLD[0], GOLD[3], GOLD[4], GOLD[4]], False); p.dots([q], GOLD[1])


def colossus(la=(58, 80), ra=(58, 80), lean=0.0, crouch=0.0, open_=0.0, tick=0.0, well=False, tired=False, hurt=False, shut=0.0, step=0.0, heat=1.0):
    p = Page(240, 226, (120, 188))
    stone, ice = (SLATE, ICE) if well else (ROCK, RIME)
    d = np.hypot(p.x / 58, (p.y - 1) / 13)
    if well:
        p.ink(d <= 1, "#7c9ac8"); p.ink(d <= .88, "#a8c4e2")
    else:
        p.ink((d <= 1) & ((p.x + p.y) % 2 == 0), "#221c28"); p.ink(d <= .84, "#221c28")
        if tired or open_ > .3:
            p.ink((d <= .96) & (np.abs(np.sin(p.x * .09 + p.y * .4 + tick * 6.28)) > .8), "#74848a")
    hip = (lean * .3, -46 + crouch * .8)
    chest = (lean, -92 + crouch)
    # Piernas: dos pilares cortos.
    for s in (-1, 1):
        up = max(0, s * step) * 9
        knee, foot = (hip[0] + s * 25, hip[1] + 20 - up * .7), (hip[0] * .4 + s * 28, -8 - up)
        block(p, (hip[0] + s * 17, hip[1] + 2), knee, 13, 14, stone, 2.7, 1, s + 2)
        block(p, knee, foot, 13, 16, stone, 2.9, 1, s + 5)
        x, y = foot
        facet(p, [(x - 19, y + 9), (x - 15, y - 3), (x + 12, y - 4), (x + 20, y + 9)], stone, 3.1)
        shard(p, knee[0] - 2, knee[1] + 3, -90 + s * 14, 17, 7, ice, s)
        if well:
            cap(p, x, y - 1, 13, 3, s)
        else:
            vein(p, [(x - 6, y - 14), (x - 2, y - 7), (x - 5, y + 2), (x, y + 7)], heat)
    facet(p, [(hip[0] - 27, hip[1] - 6), (hip[0] - 18, hip[1] + 13), (hip[0] + 18, hip[1] + 13), (hip[0] + 28, hip[1] - 6), (hip[0], hip[1] - 16)], stone, 2.6, cracks=2, seed=8)
    arms = []
    for s, (a, c) in ((-1, la), (1, ra)):
        a, c = a + (118 - a) * shut * .0, c
        sx, sy = chest[0] + s * 41, chest[1] - 16
        q = (a, c) if s > 0 else (180 - a, 180 - c)
        elbow = reach(sx, sy, q[0], 36)
        arms.append((s, (sx, sy), elbow, reach(*elbow, q[1], 36), q))

    def arm(s, shoulder, elbow, hand, q):
        block(p, shoulder, elbow, 12, 11, stone, 2.7, 1, s + 11)
        block(p, elbow, hand, 12, 17, stone, 3.0, 2, s + 14)
        mid = (elbow[0] * .45 + hand[0] * .55, elbow[1] * .45 + hand[1] * .55)
        block(p, (elbow[0] * .8 + hand[0] * .2 - 2, elbow[1] * .8 + hand[1] * .2 - 3), (mid[0] - 2, mid[1] - 3), 8, 11, ice, 3.4, 1, s)
        # Puño: un peñasco con nudillos.
        x, y = hand
        facet(p, [(x - 19, y + 2), (x - 14, y - 13), (x + 3, y - 18), (x + 17, y - 10), (x + 19, y + 6), (x + 7, y + 17), (x - 10, y + 15)], stone, 3.1, (x - 3, y - 4), 1.5, 2, s + 20)
        for e in (-10, -1, 8):
            facet(p, [(x + e - 5, y + 9), (x + e - 4, y + 3), (x + e + 4, y + 3), (x + e + 5, y + 10), (x + e, y + 14)], stone, 3.3)
        if well:
            cap(p, x - 1, y - 13, 12, 4, s + 3)
        else:
            vein(p, [(x - 12, y - 8), (x - 5, y - 3), (x + 4, y - 8), (x + 12, y - 2)], heat)
            vein(p, [(elbow[0] - 6, elbow[1] - 4), elbow, (elbow[0] + 6, elbow[1] - 3)], heat)
    back = [q for q in arms if q[3][1] < chest[1] - 30]
    for q in back:
        arm(*q)
    # Tronco: un peñasco ancho arriba, con placas del glaciar encima.
    cx, cy = chest
    facet(p, [(cx - 47, cy - 12), (cx - 34, cy - 34), (cx, cy - 40), (cx + 34, cy - 34), (cx + 48, cy - 12), (cx + 33, cy + 26), (cx, cy + 38), (cx - 32, cy + 26)], stone, 2.8, (cx - 3, cy - 4), 1.3, 3, 3)
    g = open_ * 9
    for s in (-1, 1):
        facet(p, [(cx + s * (4 + g), cy - 31), (cx + s * (35 + g * .6), cy - 30), (cx + s * (42 + g * .5), cy - 8), (cx + s * (24 + g), cy + 8), (cx + s * (8 + g * 1.5), cy - 6)], ice, 3.3, (cx + s * (22 + g), cy - 17), 1.5, 2, s + 6)
        facet(p, [(cx + s * (9 + g), cy + 9), (cx + s * (26 + g), cy + 11), (cx + s * (22 + g), cy + 26), (cx + s * (6 + g), cy + 29)], ice, 2.8, light=1.4, seed=s)
    if not well:
        r = 5 + open_ * 8
        core = np.abs(p.x - cx) / r + np.abs(p.y - cy - 2) / (r * 1.7) < 1
        p.edge(core, INK); p.ink(core, FIRE[1])
        for k, c in ((.8, 2), (.58, 3), (.34, 4), (.16, 5)):
            p.ink(np.abs(p.x - cx) / r + np.abs(p.y - cy - 2) / (r * 1.7) < k * (1 + .08 * wave(tick)), FIRE[c])
        for pts in ([(cx, cy - 14 - open_ * 8), (cx - 3, cy - 24), (cx + 2, cy - 33)], [(cx + 2, cy + 16 + open_ * 7), (cx - 2, cy + 24), (cx + 3, cy + 32)], [(cx - 6 - r, cy + 4), (cx - 17, cy + 9), (cx - 28, cy + 5)], [(cx + 6 + r, cy + 4), (cx + 18, cy + 9), (cx + 30, cy + 4)]):
            vein(p, pts, heat)
    else:
        core = np.abs(p.x - cx) / 8 + np.abs(p.y - cy - 2) / 13 < 1
        p.edge(core, ICE[0]); p.ink(core, ICE[4]); p.ink(core & (p.x < cx) & (p.y < cy + 2), "#ffffff"); p.ink(core & (p.x > cx + 1) & (p.y > cy + 2), ICE[3])
    # Hombros: agujas de hielo. Sano, nieve y frailejones.
    for s in (-1, 1):
        sx, sy = cx + s * 41, cy - 20
        if well:
            for a, n, w in ((-20, 26, 8), (-48, 30, 9)):
                shard(p, sx - s * 2, sy + 6, a if s > 0 else 180 - a, n, w, ice, s)
            cap(p, sx - s * 3, sy - 5, 19, 8, s)
            tuft_on(p, sx - s * 4, sy - 10, 17, s + 1)
        else:
            for a, n, w in ((4, 19, 7), (-24, 26, 8), (-78, 22, 8), (-52, 33, 9)):
                shard(p, sx - s * 4, sy + 5, a if s > 0 else 180 - a, n, w, ice, s)
    # Cabeza: chica, hundida entre los hombros, con corona de hielo.
    hx, hy = cx + lean * .4, cy - 45 + (11 if tired else 0) + shut * 6 + (1 if well else wave(tick) * .8)
    for a, n, w in (((-150, 18, 6), (-30, 18, 6), (-124, 27, 7), (-56, 27, 7), (-90, 32, 8)) if not tired else ((-140, 14, 6), (-52, 16, 6), (-96, 17, 7))):
        shard(p, hx + math.cos(math.radians(a)) * 9, hy - 5, a, n, w, ice, a)
    facet(p, [(hx - 20, hy - 6), (hx - 13, hy - 15), (hx + 13, hy - 15), (hx + 20, hy - 6), (hx + 17, hy + 10), (hx + 8, hy + 18), (hx - 8, hy + 18), (hx - 17, hy + 10)], stone, 3.1, (hx - 1, hy - 1), 1.1, 0, 2)
    facet(p, [(hx - 22, hy - 7), (hx - 14, hy - 16), (hx + 14, hy - 16), (hx + 22, hy - 7), (hx + 9, hy - 2), (hx, hy - 5), (hx - 9, hy - 2)], ice, 3.4, (hx, hy - 10), 1.3)
    ex0, ey0 = round(hx), round(hy)
    for s in (-1, 1):
        ex, ey = ex0 + s * 8, ey0 + 2
        if well:
            for j in (0, 1):
                p.dots([(ex + i, ey + 2 + j - round(i * i / 7)) for i in range(-4, 5)], ICE[5] if j == 0 else ICE[3])
        elif hurt:
            p.dots([(ex + k + e, ey + k * z + 1) for k in range(-3, 4) for z in (-1, 1) for e in (0, 1)], FIRE[3])
        else:
            for i in range(-5, 6):
                t = ey - 1 + round(-s * i * .45)
                tall = 5 if not tired else 2
                p.dots([(ex + i, t + j) for j in range(-1, tall + 1)], INK)
                if abs(i) < 5:
                    p.dots([(ex + i, t + j) for j in range(0, tall)], FIRE[1 if tired else 2 if abs(i) > 3 else 4])
    if well:
        p.dots([(ex0 + i, ey0 + 11 + (abs(i) < 4)) for i in range(-5, 6)], ICE[4])
    else:
        for i in range(-8, 9):
            j = ey0 + 10 + (abs(i) > 5)
            p.dots([(ex0 + i, j + k) for k in range(5 + int(open_ * 3))], INK)
            if i % 4 == 0:
                p.dots([(ex0 + i, j + k) for k in range(3)], RIME[5]); p.dots([(ex0 + i + 1, j)], RIME[4])
    for i, n in ((-12, 8), (-7, 13), (-1, 18), (5, 14), (10, 9)):  # Barba de carámbanos.
        p.limb([(hx + i, hy + 17), (hx + i * .9, hy + 17 + n * (1 if well else .7))], [2.6, .4], ice, i, False)
    if well:
        cap(p, hx, hy - 17, 13, 5, 4)
    for q in arms:
        if q not in back:
            arm(*q)
    if shut:  # Se encierra en hielo: láminas que brotan del suelo.
        for i, (x, n, w) in enumerate(((-54, 84, 15), (52, 88, 15), (-30, 112, 17), (31, 108, 17), (0, 126, 19))):
            shard(p, x, 6, -90 + x * .10, n * shut, w, RIME, i)
    if not well:
        for i, x in enumerate((-46, -20, 14, 38, 52)):  # Gotea todo el tiempo.
            k = (tick + i * .37) % 1
            y = -70 + k * 66
            p.dots([(x + lean, y + j) for j in range(3)], "#c0dce4"); p.dots([(x + lean, y + 3), (x + lean + 1, y + 2)], "#8cb8cc")
    return p.image()


def draw(k):
    return colossus(**k)


def colossus_clips():
    s = lambda **k: k
    path = lambda pts, **more: [s(la=a, ra=c, lean=l, crouch=k, open_=o, tick=i / len(pts), **more) for i, (a, c, l, k, o) in enumerate(pts)]
    out = {"idle": [s(la=(62 + 3 * wave(k / 8), 86 + 4 * wave(k / 8, .1)), ra=(62 + 3 * wave(k / 8, .5), 86 + 4 * wave(k / 8, .6)), crouch=1.6 * wave(k / 8), tick=k / 8) for k in range(8)]}
    out["walk"] = [s(la=(66 + 12 * wave(k / 8), 92), ra=(66 - 12 * wave(k / 8), 92), lean=4 * wave(k / 8), crouch=2 * abs(wave(k / 8)), step=wave(k / 8), tick=k / 8) for k in range(8)]
    out["raise"] = path([((40, 30), (40, 30), 0, 5, 0), ((8, -40), (8, -40), 0, 6, 0), ((-24, -78), (-24, -78), 0, 1, 0), ((-40, -96), (-40, -96), 0, -2, 0), ((-44, -100), (-44, -100), 0, -3, 0), ((-42, -98), (-42, -98), 1, -2, 0)])
    out["slam"] = path([((-10, 20), (-10, 20), 0, 3, 0), ((60, 110), (60, 110), 0, 16, 0), ((64, 118), (64, 118), 0, 19, .2), ((64, 108), (64, 108), 0, 13, .5), ((64, 96), (64, 96), 0, 8, .9)])
    out["roar"] = path([((70, 130), (70, 130), 0, 9, 0), ((40, 70), (40, 70), 0, 5, .1), ((4, -30), (4, -30), 0, 0, .3), ((-16, -62), (-16, -62), 0, -3, .4), ((-18, -66), (-18, -66), 0, -3, .4), ((-16, -62), (-16, -62), 0, -2, .4)])
    out["throw"] = path([((-30, -84), (62, 90), -7, 0, 0), ((-46, -104), (62, 90), -11, 2, 0), ((-4, 4), (58, 84), 8, 6, 0), ((38, 58), (58, 84), 10, 8, 0), ((52, 78), (56, 82), 4, 4, 0)])
    out["shut"] = [s(crouch=2 + 2 * k, tick=k / 5, shut=max(.05, k / 4)) for k in range(5)]
    out["tired"] = [s(la=(74, 98 + 4 * wave(k / 6)), ra=(74, 98 - 4 * wave(k / 6)), lean=2 * wave(k / 6), crouch=15 + 1.6 * wave(k / 6), open_=1, tick=k / 6, tired=True, heat=.5) for k in range(6)]
    out["hurt"] = [s(la=(34, -34), ra=(40, -20), lean=-7, crouch=5, open_=.9, tick=.2, hurt=True), s(la=(46, 56), ra=(46, 56), lean=-4, crouch=7, open_=.8, tick=.6, hurt=True)]
    with ProcessPoolExecutor(6) as pool:
        return {c: list(pool.map(draw, v)) for c, v in out.items()}


def bear_face(p, hx, hy, r=7.0, dizzy=False, sad=0.0):
    """Osito de anteojos: los aros claros alrededor de los ojos son su firma."""
    for s in (-1, 1):
        p.limb([(hx + s * r * .8, hy - r * .8), (hx + s * r * .85, hy - r * .9)], [r * .42, r * .4], FUR, s, False)
    p.limb([(hx - 1, hy), (hx + 1, hy)], [r, r], FUR, 0, False)
    for s in (-1, 1):
        x = hx - 1 + s * r * .45
        p.ink((np.hypot(p.x - x, p.y - hy + r * .1) < r * .44) & (np.hypot(p.x - x, p.y - hy + r * .1) > r * .2), CREAM[3])
        if dizzy:
            p.dots([(x + k, hy + k * e) for k in (-1, 0, 1) for e in (-1, 1)], INK)
        else:
            p.dots([(x + a, hy - 1 + c) for a in (0, 1) for c in (0, 1)], INK)
    p.limb([(hx - 2, hy + r * .55), (hx, hy + r * .55)], [r * .36, r * .36], CREAM, 0, False)
    p.dots([(hx - 2 + a, hy + r * .4) for a in (0, 1)], INK)


def ember(sq=0.0, legs=0.0, tick=0.0, roll=None, dizzy=False, peek=1.0, lean=0.0, heat=1.0):
    """Osito de anteojos metido en una costra de roca caliente. Se encoge y rueda."""
    p = Page(64, 72, (32, 62))
    p.ink(np.hypot(p.x / 20, (p.y - 1) / 4) <= 1, "#221c28")
    if roll is not None:
        cy, t = -18 - 4 * abs(wave(roll * .5)), roll * 360
        pts = [reach(0, cy, t + a, r) for a, r in ((0, 19), (48, 17), (98, 19), (150, 18), (205, 19), (252, 17), (306, 19))]
        facet(p, pts, ROCK, 3, (-2, cy - 2), 1.6)
        for a in (20, 140, 260):
            vein(p, [(0, cy), reach(0, cy, t + a, 9), reach(0, cy, t + a + 18, 16)], heat)
        return p.image()
    for i, x in enumerate((-10, 8, -4, 13)):
        up = max(0, wave(legs, (i % 2) * .5 + (i > 1) * .25)) * 4
        p.limb([(x, -10), (x - 1 + up * .5, -2 - up)], [4.4, 3.8], FUR, i, False)
    y = -20 + sq
    facet(p, [(-14 + lean, y + 8), (-16 + lean, y - 7), (-5, y - 17), (9, y - 18), (21, y - 8), (22, y + 7), (12, y + 14 - sq), (-8, y + 14 - sq)], ROCK, 3, (3, y - 4), 1.7, 2, 4)
    facet(p, [(2, y - 16), (6, y - 25), (13, y - 23), (14, y - 13)], ROCK, 3.2); facet(p, [(13, y - 11), (20, y - 18), (24, y - 12), (20, y - 4)], ROCK, 3)
    vein(p, [(-4, y - 12), (2, y - 5), (-1, y + 3), (6, y + 10)], heat); vein(p, [(2, y - 5), (11, y - 8), (17, y)], heat)
    bear_face(p, -9 - peek * 8 + lean, -15 + sq * .7 + (3 if dizzy else 0), 7.4, dizzy)
    if heat > .7:
        for i in range(3):
            k = (tick + i / 3) % 1
            p.dots([(6 + i * 5 + wave(k) * 2, y - 24 - k * 13)], FIRE[3 if k < .5 else 2])
    return p.image()


def frost(sq=0.0, lift=0.0, tick=0.0, dizzy=False, ears=0.0, lean=0.0, puff=0.0):
    """Conejo de páramo con un témpano pegado al lomo. Salta con todo el peso."""
    p = Page(64, 72, (32, 62))
    p.ink(np.hypot(p.x / (18 - lift * .3), (p.y - 1) / (4 - lift * .06)) <= 1, "#221c28")
    y = -11 - lift + sq
    p.limb([(9, y + 2), (13, y + 6), (4, -2 - lift * (.7 if lift else 1))], [7.4, 4.6, 2.6], HARE, 1, False)
    p.limb([(-8, y + 3), (-11, -2 - lift * .8)], [3, 2.2], HARE, 2, False)
    p.limb([(-7 + lean, y), (8, y)], [7.6 - sq * .3, 8.8], HARE, 0, False)
    p.limb([(17, y), (19, y - 1)], [3.2, 3], CREAM, 0, False)
    for i, (x, a, n, w) in enumerate(((13, -52, 20, 6), (-3, -112, 19, 6), (8, -76, 29, 8), (1, -96, 31, 8))):
        shard(p, x, y - 4, a + lean + puff * (a + 88) * .25, n + puff * 6, w, RIME, i)
    hx, hy = -15 + lean, y - 5 + (3 if dizzy else 0)
    for s in (0, 1):
        q = reach(hx + 2 + s * 4, hy - 5, -98 + s * 22 + ears * 50, 15)
        p.limb([(hx + 2 + s * 4, hy - 4), reach(hx + 2 + s * 4, hy - 5, -98 + s * 22 + ears * 36, 8), q], [2.2, 2.9, 1.3], HARE, s, False)
    p.limb([(hx + 1, hy), (hx - 3, hy + 2)], [6.6, 4.8], HARE, 0, False)
    p.dots([(hx - 8, hy + 1), (hx - 7, hy + 1)], "#d87878")
    if dizzy:
        p.dots([(hx - 1 + k, hy - 1 + k * e) for k in (-2, -1, 0, 1, 2) for e in (-1, 1)], INK)
    else:
        p.dots([(hx - 3 + a, hy - 3 + c + (a < 1)) for a in range(4) for c in range(4)], INK)
        p.dots([(hx - 2 + a, hy - 1 + c) for a in (0, 1) for c in (0, 1)], RIME[4])
    k = tick % 1
    p.dots([(10, y - 2 + k * 11), (10, y - 1 + k * 11)], "#c0dce4")
    return p.image()


def bear_cub(k):
    p = Page(32, 32, (16, 26))
    t = k / 4
    for x, o in ((-5, 0), (5, .5), (-2, .5), (2, 0)):
        p.limb([(x, -5), (x + 2.4 * wave(t, o), -1)], [2.3, 1.9], FUR, o, False)
    p.limb([(-4, -8), (4, -8)], [5, 4.6], FUR, 0, False)
    bear_face(p, 8, -12 + (k % 2), 5)
    return p.image()


def rabbit(k):
    p = Page(32, 32, (16, 26))
    y = -(0, 5, 7, 3)[k]
    p.limb([(-5, y - 5), (-8, y - 2), (-3 - (k in (1, 2)) * 4, y)], [3.8, 2.4, 1.3], HARE, 0, False)
    p.limb([(4, y - 4), (6 + (k in (1, 2)) * 2, y)], [1.8, 1.2], HARE, 0, False)
    p.limb([(-4, y - 6), (4, y - 7)], [4.6, 4], HARE, 0, False)
    p.limb([(-9, y - 7), (-10, y - 7)], [2, 1.8], CREAM, 0, False)
    for s in (0, 1):
        p.limb([(6 - s * 2, y - 11), (4 - s * 3, y - 17)], [1.4, 1], HARE, s, False)
    p.limb([(7, y - 9), (9, y - 8)], [3.4, 2.4], HARE, 0, False)
    p.dots([(8, y - 10), (8, y - 9)], INK); p.dots([(12, y - 8)], "#d87878")
    return p.image()


def boulder(k):
    """Bola de nieve sucia con roca adentro, para la avalancha."""
    p = Page(40, 44, (20, 34))
    pts = [reach(0, -14, k * 22 + a, r) for a, r in ((0, 13), (55, 14), (110, 12), (170, 14), (225, 13), (290, 14))]
    facet(p, pts, RIME, 3.2, (-2, -16), 1.6)
    q = [reach(0, -14, k * 22 + a, r) for a, r in ((10, 9), (60, 11), (100, 6))]
    facet(p, q, ROCK, 3); vein(p, [q[0], (0, -13), q[2]], 1)
    return p.image()


def main():
    info = {}
    bind(colossus_clips(), "colossus", info)
    bind({"idle": [colossus((64 + 2 * wave(k / 8), 88 + 2 * wave(k / 8)), (64 + 2 * wave(k / 8, .5), 88 + 2 * wave(k / 8, .5)), crouch=3 + 1.4 * wave(k / 8), tick=k / 8, well=True) for k in range(8)]}, "glacier_guardian", info)
    bind({
        "walk": [ember(legs=k / 8, sq=wave(k / 4), tick=k / 8) for k in range(8)],
        "warn": [ember(sq=k * .9, tick=k / 5, peek=1 - k / 3.4, lean=k * .8) for k in range(5)],
        "leap": [ember(roll=k / 4) for k in range(4)],
        "rest": [ember(sq=4 - k, tick=k / 4, peek=k / 3, heat=.7) for k in range(4)],
        "tired": [ember(sq=3 + wave(k / 6), tick=k / 6, peek=1.1, heat=.4) for k in range(6)],
        "hit": [ember(sq=-2, tick=.3, dizzy=True, lean=4), ember(sq=2, tick=.7, dizzy=True, lean=2)]}, "ember_foe", info)
    bind({
        "walk": [frost(lift=max(0, wave(k / 8)) * 9, sq=max(0, -wave(k / 8)) * 2, ears=max(0, wave(k / 8)) * .5, tick=k / 8) for k in range(8)],
        "warn": [frost(sq=k * 1.1, tick=k / 5, ears=k / 5, lean=k * .8, puff=k / 4) for k in range(5)],
        "leap": [frost(lift=13 + k, ears=1, lean=-3, puff=1, tick=k / 2) for k in range(2)],
        "rest": [frost(sq=4 - k, tick=k / 4, ears=.8 - k * .2) for k in range(4)],
        "tired": [frost(sq=3 + wave(k / 6), tick=k / 6, ears=1.3) for k in range(6)],
        "hit": [frost(sq=-1, lift=3, tick=.3, dizzy=True, lean=4, ears=.6), frost(sq=2, tick=.7, dizzy=True, lean=2, ears=.9)]}, "frost_foe", info)
    bind({"hop": [bear_cub(k) for k in range(4)]}, "bear_cub", info)
    bind({"hop": [rabbit(k) for k in range(4)]}, "rabbit", info)
    bind({"roll": [boulder(k) for k in range(8)]}, "snowball", info)
    (ROOT / "data/world/living_colossus.json").write_text(json.dumps(info), encoding="utf8")


if __name__ == "__main__":
    main()
