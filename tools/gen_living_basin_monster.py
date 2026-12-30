"""Enemigos de la Cuenca: animales y barriles cubiertos de alquitrán, y el Devorador de Petróleo.

Mismo método que gen_living_monster.py: piezas articuladas, cuadro a cuadro y con el contorno de LPC.
Escribe assets/world/living/{devourer,river_serpent,tar_frog,frog,drum_foe,wrench}.png y data/world/living_devourer.json.
"""
import json
import math
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
from gen_living_monster import CUT, FIRE, IRON, LEAF, OUT, ROOT, Page, bind, reach, rgb, wave

TAR = ["#0c0912", "#1c1726", "#2c2538", "#413750", "#61557a", "#9c92b8"]
GLOSS = ["#d2508c", "#e08a3c", "#e6d25a", "#4fc0a8", "#4a86d8", "#8a5ad0"]
RIVER = ["#122638", "#1d4260", "#2b6488", "#3f8cb0", "#6cbcd0", "#b8ecec"]
BELLY = ["#2a5a78", "#8cc8d8", "#c8f0ec"]
RUST = ["#2a1016", "#5c2420", "#8c3a28", "#b85a34", "#d8844c", "#f0b47c"]


def spline(pts, n=7):
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(0, i - 1)], pts[i], pts[i + 1], pts[min(len(pts) - 1, i + 2)]
        for k in range(n):
            t = k / n
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out + [pts[-1]]


def tube(p, pts, radii, well=False, belly=0, shift=0.0, wet=0.0):
    """Cuerpo redondo. Enfermo lleva un reflejo tornasolado y sano lleva escamas y vientre claro."""
    line = spline(pts)
    size = [radii[min(len(radii) - 2, int(i / (len(line) - 1) * (len(radii) - 1)))] for i in range(len(line))]
    for i in range(len(line)):
        f = i / (len(line) - 1) * (len(radii) - 1)
        k = min(len(radii) - 2, int(f))
        size[i] = radii[k] + (radii[k + 1] - radii[k]) * (f - k)
    best = np.full((p.h, p.w), 1e9)
    side, along, light = (np.zeros((p.h, p.w)) for _ in range(3))
    run = 0.0
    for (ax, ay), (bx, by), ra, rb in zip(line, line[1:], size, size[1:]):
        dx, dy = bx - ax, by - ay
        n = math.hypot(dx, dy) or 1.0
        t = np.clip(((p.x - ax) * dx + (p.y - ay) * dy) / n ** 2, 0, 1)
        ox, oy = p.x - ax - dx * t, p.y - ay - dy * t
        r = ra + (rb - ra) * t
        d = np.hypot(ox, oy) - r
        near = d < best
        best = np.where(near, d, best)
        side = np.where(near, (dx * oy - dy * ox) / n / r, side)
        along = np.where(near, run + t * n, along)
        light = np.where(near, (-.55 * ox - .83 * oy) / r, light)
        run += n
    m = best <= 0
    pal = RIVER if well else TAR
    tone = 2.5 + 2.1 * light
    if well:
        scale = ((along // 4) + np.floor((side + 1) * 4)) % 2
        tone = tone + np.where(scale > 0, .5, -.35)
    p.edge(m, pal[0])
    p.px[m] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[np.clip(np.rint(tone), 1, 5).astype(int)[m]]
    if well and belly:
        b = m & (side * belly > .42)
        p.ink(b, BELLY[1]); p.ink(b & (along % 6 < 1.2), BELLY[0]); p.ink(b & (light > .1) & (along % 6 >= 1.2), BELLY[2])
    if not well:
        # Película de aceite: una cinta fina de color que resbala con el cuerpo.
        film = m & (np.abs(light - .30 - .12 * np.sin(along * .11 + shift * math.tau)) < .085)
        band = ((along * .09 + shift * 6) % 6).astype(int)
        for i, c in enumerate(GLOSS):
            p.ink(film & (band == i), c)
        p.ink(m & (light > .80), "#e8e4f4")
    return m


def arc(rx, ry, y, a, b, n=7):
    return [(rx * math.cos(math.radians(a + (b - a) * i / (n - 1))), y + ry * math.sin(math.radians(a + (b - a) * i / (n - 1)))) for i in range(n)]


def pool(p, rx, ry, tick, well, y=2):
    ang = np.arctan2((p.y - y) / ry, p.x / rx)
    rim = 1 + .05 * np.sin(ang * 5 + tick * math.tau) + .04 * np.sin(ang * 9 - tick * math.tau)
    d = np.hypot(p.x / rx, (p.y - y) / ry) / rim
    p.ink(d <= 1, "#2b6488" if well else "#0c0912")
    p.ink(d <= .93, "#3f8cb0" if well else "#1c1726")
    wavy = np.sin(p.x * .16 + p.y * .5 + tick * math.tau)
    ring = (d <= .86) & (np.abs(d - .74 - wavy * .04) < .028)
    if well:
        p.ink(ring, "#b8ecec")
    else:
        for i, c in enumerate(GLOSS):
            p.ink(ring & (((ang + math.pi) * 3.2 + tick * 6).astype(int) % 6 == i), c)


def drip(p, x, y, n, tick, k):
    long = 2 + ((tick * 2 + k * .37) % 1) * n
    p.ink((np.abs(p.x - round(x)) <= 1) & (p.y >= y) & (p.y < y + long), TAR[1])
    p.ink((np.abs(p.x - round(x)) <= 1.5) & (np.abs(p.y - y - long) < 2), TAR[2])
    p.dots([(round(x) - 1, y + long - 1)], TAR[5])


def lotus(p, x, y, r=1.0):
    for i, (dx, dy) in enumerate(((-11, -2), (11, -2), (-7, -7), (7, -7), (0, -10))):
        p.limb([(x, y), (x + dx * r, y + dy * r)], [3.4 * r, 1.6 * r], ["#7a4a6a", "#d890b0", "#f0b8cc", "#fbdce4", "#fff4f4", "#ffffff"], i, False)
    p.disc(x, y - 1, 3 * r, 2 * r, ["#8a5210", "#eab020", "#eab020", "#ffd23c", "#fff0a0"], False)


def serpent(head=(-30, -92), bend=0.0, mouth=.15, spin=0.0, tick=0.0, sink=0.0, well=False, tired=False, hurt=False, swell=0.0, calm=False):
    """La cabeza se da en coordenadas del pie. sink de 0 a 1 la hunde en su charco."""
    p = Page(240, 196, (120, 156))
    pool(p, 78 + 8 * sink, 25 + 3 * sink, tick, well)
    down = sink * 62
    lift = [2.2 * wave(tick, i * .25) for i in range(4)]
    big = Page(240, 196, (120, 156))
    # Cola
    tube(big, [(40, -4 + down), (62, -4 + down), (78, -14 + lift[0] + down), (82, -30 + lift[1] + down), (74, -40 + lift[2] + down)], [12, 10, 7, 4, 1.4], well, shift=spin)
    if well:
        tx, ty = 75, -39 + lift[2] + down
        for a in (-150, -100, -55):
            big.limb([(tx, ty), reach(tx, ty, a, 15)], [4, 1], ["#1d4260", "#3f8cb0", "#6cbcd0", "#8cdce0", "#c8f8f0", "#ffffff"], a, False)
    tube(big, arc(47, 17, -7 + down, 180, 360), [15, 15], well, shift=spin)
    tube(big, arc(33, 12, -25 + down, 180, 360), [12.5, 12.5], well, shift=spin + .3)
    hx, hy = head[0], head[1] + down * 1.5
    neck = [(20, -26 + down), (26 + bend * .4, -48 + down), (14 + bend, (hy - 40) * .55 - 14 + down * .4), (hx + 22, hy - 4), (hx + 6, hy + 1)]
    tube(big, neck, [12, 12 + swell * 5, 11.5 + swell * 6, 10.5 + swell * 2, 11], well, -1, spin)
    if not well:  # Un tubo roto de la refinería le atraviesa el cuello.
        nx, ny = 17 + bend * .8, (hy - 40) * .55 - 10 + down * .4
        big.limb([(nx - 3, ny + 2), (nx + 21, ny - 9)], [3.2, 3.2], IRON + [IRON[4]], 0, False)
        big.limb([(nx + 20, ny - 11), (nx + 23, ny - 5)], [3.6, 3.6], RUST, 0, False)
        drip(big, nx + 24, ny - 4, 13, tick, 1)
    tube(big, arc(33, 12, -25 + down, 180, 0), [12.5, 12.5], well, 1, spin + .3)
    tube(big, arc(47, 17, -7 + down, 180, 0), [15, 15], well, 1, spin)
    if not well:  # Barril de la Compañía apretado entre los anillos.
        drum(big, 25, -2 + down, 19, 24, .16)
        tube(big, arc(47, 17, -7 + down, 40, 8, 4), [13, 13], well, 1, spin)
    # Cabeza de víbora: mandíbula, cráneo ancho y hocico.
    gape = mouth * 17
    jaw = ["#1c1726", "#2c2538", "#413750", "#61557a", "#61557a", "#9c92b8"] if not well else RIVER
    big.limb([(hx + 7, hy + 5), (hx - 8, hy + 9 + gape * .8), (hx - 21, hy + 8 + gape)], [8, 6.4, 3.6], jaw, 0, False)
    if mouth > .2:
        q = np.clip((hx + 6 - big.x) / 27, 0, 1)
        inside = (big.x < hx + 6) & (big.x > hx - 21) & (big.y > hy + 3) & (big.y < hy + 5 + gape * q)
        big.ink(inside, FIRE[0] if not tired else "#3a1a2a")
        big.ink(inside & (big.y > hy + 3 + gape * q * .45) & (big.x > hx - 12), FIRE[2] if not tired else "#5c2420")
        if swell > .3 or mouth > .7:
            big.ink(inside & (big.y > hy + 3 + gape * q * .7) & (big.x > hx - 7), FIRE[4])
    tube(big, [(hx + 11, hy - 1), (hx, hy - 4), (hx - 13, hy - 1), (hx - 25, hy + 1)], [12, 14.5, 9.5, 5.5], well, 0, spin)
    if mouth > .2:
        for x, n in ((hx - 23, 7), (hx - 16, 5), (hx - 9, 4)):
            for j in range(n):
                big.dots([(x + i, hy + 5 + j) for i in range(-1 + (j > n * .5), 1 + (j < n * .4))], "#f4ecd8")
    else:
        big.dots([(hx - 27 + i, hy + 5 + round(math.sin(i * .35) * 1.2)) for i in range(30)], (RIVER if well else TAR)[0])
    ex, ey = round(hx - 5), round(hy - 6)
    if calm:
        for i in range(-5, 6):
            j = ey + 2 - round(i * i / 9)
            big.dots([(ex + i, j - 1), (ex + i, j + 1)], RIVER[0]); big.dots([(ex + i, j)], "#ffe588")
    elif hurt:
        big.dots([(ex + d + e, ey + d * s) for d in range(-3, 4) for s in (-1, 1) for e in (0, 1)], FIRE[4])
    else:
        for i in range(-6, 7):  # Ojo rasgado con ceja pesada hacia el hocico.
            t = ey - 1 + round(-i * .34)
            tall = (5 if not tired else 3) - (abs(i) > 4) * 2
            big.dots([(ex + i, t + j) for j in range(-2, tall + 1)], TAR[0])
            big.dots([(ex + i, t + j) for j in range(0, tall)], FIRE[2] if not tired else FIRE[1])
            if abs(i) < 4:
                big.dots([(ex + i, t + j) for j in range(1, tall)], FIRE[4] if not tired else FIRE[2])
        if not tired:
            big.dots([(ex - 1, ey + j) for j in range(-1, 5)] + [(ex, ey + j) for j in range(-1, 5)], TAR[0])
        big.limb([(ex + 9, ey - 7), (ex - 8, ey - 1)], [2.6, 1.6], TAR, 0, False)
    big.dots([(hx - 27, hy), (hx - 26, hy)], (RIVER if well else TAR)[0])
    if well:
        for s, a in ((hx + 14, -28), (hx + 17, 8), (hx + 14, 40)):
            big.limb([(hx + 10, hy), reach(hx + 10, hy, a, 19)], [4, 1], ["#1d4260", "#3f8cb0", "#6cbcd0", "#8cdce0", "#c8f8f0", "#ffffff"], a, False)
        for a in (-165, -140, -115, -65, -40, -18):
            big.limb([(hx + 2, hy - 15), reach(hx + 2, hy - 15, a + 3 * wave(tick, a * .01), 21)], [2.4, .7], LEAF, a, False)
        lotus(big, hx + 2, hy - 17, 1.1)
    else:
        # Cresta de alquitrán que chorrea hacia atrás.
        for i, (a, n) in enumerate(((-62, 17), (-36, 21), (-12, 19), (12, 15))):
            big.limb([(hx + 6 + i * 2, hy - 10 + i * 4), reach(hx + 6 + i * 2, hy - 10 + i * 4, a + 4 * wave(tick, i * .2), n)], [4.6, .9], TAR, i, False)
        for k, (x, y) in enumerate(((hx - 14, hy + 9 + gape), (hx - 2, hy + 12 + gape * .7), (-34, 4 + down), (4, 13 + down), (22, -50 + down))):
            drip(big, x, y, 9, tick, k)
    # Lo que pasa por debajo del charco no se ve.
    cut = np.hypot(p.x / 74, (p.y - 3) / 23) <= 1
    show = big.px[..., 3] > 0
    if sink > 0:
        show &= (p.y < 3) | cut
        show &= p.y < 3 + 21 * np.sqrt(np.clip(1 - (p.x / 74) ** 2, 0, 1)) * (1 - sink)
    p.px[show] = big.px[show]
    if sink > .05:
        lip = np.abs(np.hypot(p.x / (56 + sink * 10), (p.y - 3) / (17 + sink * 3)) - 1) < .06
        p.ink(lip & (p.y > 0), "#b8ecec" if well else TAR[4])
    return p.image()


def drum(p, x, y, w, h, tilt=0.0, pal=RUST):
    """Barril visto un poco desde arriba. x, y es el centro de la base."""
    u = p.x - x + (p.y - y) * -tilt
    v = p.y - y
    curve = (1 - np.clip(u / (w / 2), -1, 1) ** 2) ** .5 * 3
    body = (np.abs(u) <= w / 2) & (v <= curve) & (v >= -h)
    lid = (u / (w / 2)) ** 2 + ((v + h) / 3.6) ** 2 <= 1
    p.edge(body | lid, pal[0])
    tone = np.clip(np.rint(2.9 - u / (w / 2) * 1.9), 1, 5).astype(int)
    p.px[body] = np.array([(*rgb(c), 255) for c in pal], np.uint8)[tone[body]]
    for k in (.33, .68):
        rib = body & (np.abs(v + h * k - curve) < 1)
        p.ink(rib, pal[1]); p.ink(np.roll(rib, -1, 0) & body & (u < 0), pal[5])
    p.ink(lid, pal[1]); p.ink((u / (w / 2 - 1.6)) ** 2 + ((v + h) / 2.4) ** 2 <= 1, pal[3])
    return body


def draw(k):
    return serpent(**k)


def serpent_clips():
    mix = lambda a, b, k: a + (b - a) * k
    s = lambda **k: k  # Se pide aquí y se dibuja en paralelo.
    path = lambda pts: [s(head=(h[0], h[1]), bend=h[2], mouth=h[3], tick=i / len(pts), spin=i * .06, swell=h[4]) for i, h in enumerate(pts)]
    out = {"idle": [s(head=(-30 + 3 * wave(k / 8), -92 + 3 * wave(k / 8, .2)), bend=4 * wave(k / 8, .1), tick=k / 8, spin=0) for k in range(8)]}
    out["slide"] = [s(head=(-36 + 6 * wave(k / 8), -78 + 3 * wave(k / 4)), bend=8 * wave(k / 8, .15), tick=k / 8, spin=k / 8) for k in range(8)]
    out["raise"] = path([(-24, -94, 6, .1, 0), (-8, -104, 14, .2, 0), (4, -112, 22, .5, 0), (8, -114, 25, .8, 0), (10, -115, 27, 1, 0), (9, -114, 26, 1, 0)])
    out["bite"] = path([(-46, -70, -2, 1, 0), (-68, -28, -14, 1, 0), (-70, -22, -14, .5, 0), (-62, -30, -10, .2, 0), (-48, -58, -4, .15, 0)])
    out["inhale"] = path([(mix(-26, -6, k / 4), mix(-94, -104, k / 4), mix(4, 14, k / 4), .1, k / 4) for k in range(5)])
    out["spit"] = path([(-48, -84, 0, 1, .7), (-50, -80, -2, 1, .3), (-44, -84, 0, .7, .1), (-36, -90, 2, .3, 0)])
    out["dive"] = [s(head=(mix(-30, -34, k / 6), mix(-92, -50, k / 6)), mouth=.1, tick=k / 7, sink=k / 6) for k in range(7)]
    out["tired"] = [s(head=(-58, -24 + 2 * wave(k / 6)), bend=-10, mouth=.32 + .12 * wave(k / 6), tick=k / 6, tired=True) for k in range(6)]
    out["hurt"] = [s(head=(-14, -98), bend=16, mouth=.8, tick=.2, hurt=True), s(head=(-24, -94), bend=8, mouth=.4, tick=.6, hurt=True)]
    with ProcessPoolExecutor(6) as pool_:
        return {c: list(pool_.map(draw, v)) for c, v in out.items()}


def frog(sq=0.0, jump=0.0, mouth=0.0, tick=0.0, arm=0.0, dizzy=False, clean=False, breath=0.0):
    """Rana del río. Con alquitrán es enemiga y limpia vuelve a ser rana."""
    p = Page(64, 72, (32, 62)) if not clean else Page(32, 32, (16, 26))
    if clean:
        g = ["#16302c", "#2f7a3c", "#52a043", "#8cc653", "#c6e67c", "#f0fcc0"]
        up = -jump * 5
        for s in (-1, 1):
            p.limb([(s * 5, -3 + up), (s * 9, -1 + up * .5), (s * 7, 1 + jump * 3)], [2.6, 2, 1.2], g, s, False)
        p.limb([(0, -4 + up), (0, -7 + up)], [6.4, 5.4], g, 0, False)
        for s in (-1, 1):
            p.disc(s * 4, -13 + up, 2.6, 2.6, [g[0], g[3], g[3], g[4], g[4]], False)
            p.dots([(s * 4, -13 + up), (s * 4, -12 + up)], g[0])
        p.dots([(i, -7 + up + (abs(i) < 3)) for i in range(-4, 5)], g[0])
        return p.image()
    pool(p, 17 + sq * .4 - jump * 5, 5.4, tick, False, 1)
    top = -20 + sq - jump * 3
    for s in (-1, 1):
        a = 55 + arm * 60
        kx, ky = s * (15 + sq * .5), -7 + sq * .3
        p.limb([(s * 8, -7), (kx, ky - jump * 4), (s * (12 - jump * 5), 1 + jump * 8)], [5, 4, 2], TAR, s, False)
        hx, hy = reach(s * 7, -8 + sq * .4, a if s > 0 else 180 - a, 9)
        p.limb([(s * 6, -10 + sq * .4), (hx, hy)], [3, 2], TAR, s, False)
    tube(p, [(0, -9), (0, -10 + sq * .4), (0, top + 7)], [11 + sq * .3 + breath, 12 + sq * .4 + breath * 1.6, 10 + sq * .3], False, 0, tick)
    for s in (-1, 1):
        ex, ey = s * 7, round(top)
        p.disc(ex, ey, 5, 5, [TAR[0], TAR[2], TAR[2], TAR[3], TAR[4]], False)
        if dizzy:
            p.dots([(ex + d, ey + d * e) for d in (-2, -1, 0, 1, 2) for e in (-1, 1)], FIRE[4])
            continue
        p.disc(ex, ey + 1, 3.2, 2.6, [TAR[0], FIRE[2], FIRE[2], FIRE[3], FIRE[4]], False)
        p.dots([(ex, ey), (ex, ey + 1), (ex, ey + 2)], TAR[0])
        p.dots([(ex - s * i, ey - 2 + (i < 1)) for i in range(-3, 4)], TAR[0])
    wide = 8
    for i in range(-wide, wide + 1):
        y = top + 9 - round((i / wide) ** 2 * 2)
        p.dots([(i, y + j) for j in range(int(1 + mouth * 6 * (1 - (i / wide) ** 2)) + 1)], TAR[0])
        if mouth > .3 and abs(i) < wide - 2:
            p.dots([(i, y + j) for j in range(1, int(mouth * 6 * (1 - (i / wide) ** 2)) + 1)], FIRE[1] if abs(i) > 3 else FIRE[3])
    for k, x in enumerate((-10, 4, 11)):
        drip(p, x, -8 + sq * .4, 4, tick, k)
    return p.image()


def keg(turn=0.0, lift=(0, 0), sq=0.0, open_=0.0, tick=0.0, roll=None, dizzy=False, lean=0.0):
    """Barril con patas de tubería. Avisa, se acuesta y rueda en línea recta."""
    p = Page(64, 72, (32, 62))
    if roll is not None:
        # Acostado: el sello de la tapa gira con el recorrido.
        m = (np.abs(p.x - 4) <= 15) & (np.abs(p.y + 13) <= 12)
        lid = ((p.x + 11) / 5) ** 2 + ((p.y + 13) / 12) ** 2 <= 1
        end = ((p.x - 19) / 5) ** 2 + ((p.y + 13) / 12) ** 2 <= 1
        p.edge(m | lid | end, RUST[0])
        band = (((p.y + 13) / 12 + 1) * 3 + roll * 6) % 6
        for i, c in enumerate((2, 3, 4, 4, 3, 2)):
            p.ink((m | end) & (p.y + 13 <= 24) & (np.clip(np.rint((p.y + 25) / 5), 0, 5) == i), RUST[(4, 5, 4, 3, 2, 1)[i]])
        p.ink((m | end) & (band < 1), RUST[1])
        for x in (0, 11):
            p.ink(m & (np.abs(p.x - x) < 1), RUST[1])
        p.ink(lid, RUST[1]); p.ink(((p.x + 11) / 3.8) ** 2 + ((p.y + 13) / 10) ** 2 <= 1, RUST[3])
        for s in (0, .5):
            a = (roll + s) * math.tau
            p.dots([(-11 + math.cos(a) * 2 + i * .4, -13 + math.sin(a) * 6 + j) for i in (-1, 0, 1) for j in (-1, 0, 1)], FIRE[3])
        for k in range(4):
            p.dots([(22 + k * 3, -2 - (k * 5 + int(roll * 8)) % 9)], TAR[2])
        return p.image()
    pool(p, 14, 4.2, tick, False, 1)
    for i, s in enumerate((-1, 1)):
        p.limb([(s * 6, -8 + sq * .4), (s * 11, -6 - lift[i] * .5), (s * 11, 0 - lift[i])], [2.4, 2.4, 2.8], IRON + [IRON[4]], s, False)
    h = 26 - sq
    drum(p, lean, -5 + sq * .1, 24 + sq * .6, h, lean * .03)
    y = round(-5 - h)
    if open_ > .1:  # La tapa salta y deja ver el alquitrán ardiendo.
        p.flame(lean, y + 1, 7, 8 + 12 * open_, tick, .2, 3)
        p.disc(lean + 2, y - 3 - open_ * 5, 12, 3.4, [RUST[0], RUST[2], RUST[2], RUST[4], RUST[5]], False)
    for k, x in enumerate((-9, 3, 8)):
        p.ink((np.abs(p.x - lean - x) <= 2 - (k == 1)) & (p.y > y - 1) & (p.y < y + 5 + k * 2 + 3 * wave(tick, k * .3)), TAR[1])
    cy = round(-5 - h * .52)
    # Un solo hueco abollado hace de cara.
    slot = ((p.x - lean) / 9) ** 2 + ((p.y - cy) / 4.6) ** 2 <= 1
    p.edge(slot, RUST[5]); p.ink(slot, TAR[0])
    for s in (-1, 1):
        if dizzy:
            p.dots([(lean + s * 4 + d, cy + d * e) for d in (-1, 0, 1) for e in (-1, 1)], FIRE[4])
        else:
            p.dots([(lean + s * 4 + i, cy + j - (i * s > 0)) for i in (-1, 0, 1) for j in (0, 1, 2)], FIRE[3])
            p.dots([(lean + s * 4, cy + 1)], FIRE[5])
    return p.image()


def main():
    info = {}
    bind(serpent_clips(), "devourer", info)
    bind({"idle": [serpent(head=(-30 + 2 * wave(k / 8), -94 + 2.4 * wave(k / 8, .2)), bend=3 * wave(k / 8), mouth=0, tick=k / 8, well=True, calm=True) for k in range(8)]}, "river_serpent", info)
    bind({
        "walk": [frog(sq=2 * wave(k / 8), jump=max(0, wave(k / 8)) * .7, tick=k / 8, arm=-max(0, wave(k / 8)) * .5) for k in range(8)],
        "warn": [frog(sq=2 + k * 1.2, breath=k / 4, mouth=k / 6, tick=k / 5) for k in range(5)],
        "leap": [frog(sq=-3, jump=1, mouth=1, arm=-1, tick=k / 2) for k in range(2)],
        "rest": [frog(sq=s, mouth=m, tick=k / 4) for k, (s, m) in enumerate(((7, .8), (5, .5), (2, .2), (0, 0)))],
        "tired": [frog(sq=2 + 1.4 * wave(k / 6), breath=.3 * wave(k / 6), tick=k / 6) for k in range(6)],
        "hit": [frog(sq=-2, arm=-1, mouth=.6, tick=.3, dizzy=True), frog(sq=2, tick=.7, dizzy=True)]}, "tar_frog", info)
    bind({"hop": [frog(clean=True, jump=j) for j in (0, .5, 1, .4)]}, "frog", info)
    bind({
        "walk": [keg(lift=(max(0, wave(k / 8)) * 5, max(0, -wave(k / 8)) * 5), sq=1.2 * wave(k / 4), lean=2 * wave(k / 8), tick=k / 8) for k in range(8)],
        "warn": [keg(sq=k * 1.4, open_=k / 4, tick=k / 5, lean=(-1) ** k * 1.5) for k in range(5)],
        "leap": [keg(roll=k / 2) for k in range(2)],
        "rest": [keg(sq=6 - k * 2, tick=k / 4, lean=3 - k, dizzy=k < 2) for k in range(4)],
        "tired": [keg(sq=1 + wave(k / 6), tick=k / 6) for k in range(6)],
        "hit": [keg(sq=-2, lean=5, tick=.3, dizzy=True), keg(sq=2, lean=2, tick=.7, dizzy=True)]}, "drum_foe", info)
    tool = Page(34, 16, (4, 8))
    tool.limb([(0, 0), (22, 0)], [2, 1.8], IRON + [IRON[4]], 0, False)
    for s in (-1, 1):
        tool.limb([(21, 0), (24, s * 4), (28, s * 3)], [2, 2, 1.4], IRON + [IRON[4]], 0, False)
    tool.image().save(OUT / "wrench.png")
    (ROOT / "data/world/living_devourer.json").write_text(json.dumps(info), encoding="utf8")


if __name__ == "__main__":
    main()
