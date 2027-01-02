"""La cueva de hielo de la Cumbre y las piezas que necesita para jugarse.

Escribe assets/world/living/{ice_cave,ice_block,ice_cage,camp,mantle,steam_gate}.png y data/world/living_ice.json.
El salón de hielo se resbala: el plano salió de una búsqueda y siempre se puede volver a la entrada.
"""
import json
import random
import numpy as np
from PIL import Image, ImageDraw
import gen_living_cave as c
from gen_living_monster import OUT, ROOT, Page, wave
from gen_living_peak import CANVAS, DEAD, ICE, INK, SLATE, SNOW, STEEL, WOOL, cap, facet

T = 32
FIELD = (6, 8, 16, 15)
BLOCKS = {(FIELD[0] + x, FIELD[1] + y) for x, y in ((0, 5), (1, 3), (2, 6), (3, 5), (4, 6), (6, 7), (7, 5), (10, 2), (10, 5))}
ICE_CELLS = {(x, y) for x in range(FIELD[0], FIELD[2] + 1) for y in range(FIELD[1], FIELD[3] + 1)}
ENTRY, NORTH, EAST = (11, 16), (8, 7), (17, 11)
ROOMS = [FIELD, (11, 16, 11, 16), (8, 17, 14, 18), (11, 19, 11, 19), (8, 5, 8, 7), (5, 2, 14, 4), (17, 11, 17, 11), (18, 10, 21, 13)]


def solve():
    """Comprueba el plano: a qué se llega, en cuántos empujones, y que nadie se quede encerrado."""
    goals = {NORTH, EAST, ENTRY}

    def go(p, d):
        while True:
            n = (p[0] + d[0], p[1] + d[1])
            if n in goals:
                return n
            if n not in ICE_CELLS or n in BLOCKS:
                return p
            p = n

    sides = ((1, 0), (-1, 0), (0, 1), (0, -1))
    dist, todo = {ENTRY: 0}, [ENTRY]
    for p in todo:
        if p in (NORTH, EAST):
            continue
        for d in sides:
            n = go(p, d)
            if n not in dist:
                dist[n] = dist[p] + 1
                todo.append(n)
    for p in dist:
        seen, todo = {p}, [p]
        for a in todo:
            for d in sides:
                n = go(a, d)
                if n not in seen:
                    seen.add(n)
                    todo.append(n)
        assert ENTRY in seen, f"de {p} no se puede volver"
    return dist[NORTH], dist[EAST]


def floor(img):
    """Hielo pulido: azul hondo, grietas blancas que siguen de una casilla a otra y brillo en diagonal."""
    x0, y0, x1, y1 = FIELD
    w, h = (x1 - x0 + 1) * T, (y1 - y0 + 1) * T
    yy, xx = np.mgrid[0:h, 0:w]
    rnd = random.Random(12)
    deep = np.sin(xx * .021 + 1) + np.sin(yy * .034 + xx * .012) + .7 * np.sin((xx + yy) * .05)
    tone = np.clip(np.round(1.9 + deep * .5 + (((xx * 3 + yy * 5) % 8) < 3) * .35), 1, 3).astype(int)
    pal = np.array([Image.new("RGB", (1, 1), q).getpixel((0, 0)) for q in ("#1c3a64", "#2c6494", "#3f86b0", "#62a8c8", "#9cd6e4", "#e4f8fa")], np.uint8)
    shine = ((xx + yy * 1.0) % 176)
    tone = np.where(((shine < 9) | ((shine > 15) & (shine < 18))) & (np.sin(xx * .09) > -.2), tone + 1, tone)
    a = np.dstack([pal[np.clip(tone, 0, 5)], np.full((h, w), 255, np.uint8)])
    ice = Image.fromarray(a, "RGBA")
    d = ImageDraw.Draw(ice)
    for _ in range(26):
        x, y, ang = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(0, 6.28)
        for _ in range(rnd.randrange(3, 7)):
            nx, ny = x + np.cos(ang) * rnd.uniform(9, 24), y + np.sin(ang) * rnd.uniform(6, 15)
            d.line((x, y + 1, nx, ny + 1), fill="#235886")
            d.line((x, y, nx, ny), fill="#b4e2ea")
            x, y, ang = nx, ny, ang + rnd.uniform(-.8, .8)
    # Escarcha en la orilla, irregular, para que el hielo no acabe en regla.
    edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy))
    rim = edge < 5 + 3 * np.sin(xx * .13 + yy * .17) + 2 * np.sin(xx * .31 - yy * .23)
    b = np.asarray(ice).copy()
    b[rim] = (*Image.new("RGB", (1, 1), "#a8c4e2").getpixel((0, 0)), 255)
    b[rim & (edge < 3)] = (*Image.new("RGB", (1, 1), "#d0e2f2").getpixel((0, 0)), 255)
    img.alpha_composite(Image.fromarray(b, "RGBA"), (x0 * T, y0 * T))


def shade(img, base):
    """Vuelve a poner sobre el hielo la sombra del muro del norte."""
    d = Image.new("RGBA", img.size)
    s = ImageDraw.Draw(d)
    for x in range(FIELD[0], FIELD[2] + 1):
        if (x, FIELD[1] - 1) != NORTH:
            for i in range(18):
                s.line((x * T, FIELD[1] * T + i, x * T + 31, FIELD[1] * T + i), fill=(10, 14, 44, int(130 * (1 - i / 18))))
    img.alpha_composite(d)


def block(k):
    p = Page(44, 52, (22, 44))
    p.ink(np.hypot(p.x / 18, (p.y - 1) / 5) <= 1, "#1c3a64")
    lean = (-3, 2, 0)[k]
    facet(p, [(-16, 1), (-17, -13), (-9 + lean, -27), (6 + lean, -31), (15, -18), (17, -2), (8, 4), (-8, 4)], ICE, 2.6, (-2, -11), 1.5, 2, k)
    cap(p, lean - 1, -25, 11, 5, k)
    return p.image()


def cage():
    """El hielo que agarró a Rasgo. Se ve a través, porque es hielo."""
    p = Page(60, 72, (30, 62))
    facet(p, [(-22, 2), (-24, -16), (-14, -34), (-4, -26), (8, -38), (20, -24), (24, -6), (18, 5), (-12, 6)], ICE, 3.0, (0, -12), 1.7, 4, 3)
    a = p.px.copy()
    solid = (a[..., 3] > 0)
    a[solid, 3] = 168
    out = Page(60, 72, (30, 62))
    out.ink(np.hypot(p.x / 26, (p.y - 2) / 7) <= 1, "#1c3a64")
    whole = Image.fromarray(a, "RGBA")
    base = out.image()
    base.putalpha(base.getchannel("A").point(lambda v: v // 2))
    base.alpha_composite(whole)
    return base


def camp():
    """Lo que quedó de la Expedición Siete: la carpa rota, una caja marcada y la lámpara fría."""
    p = Page(96, 72, (48, 62))
    p.ink(np.hypot(p.x / 44, (p.y - 1) / 8) <= 1, "#16182c")
    facet(p, [(-42, 1), (-20, -40), (2, -36), (14, 0), (-10, 5)], CANVAS, 2.6, (-14, -14), 1.5, 3, 5)
    p.ink((p.x > -24) & (p.x < -10) & (p.y > -20 + np.abs(p.x + 17) * 1.6) & (p.y < 3), INK)
    p.limb([(-21, -42), (-20, -12)], [1.2, 1.2], DEAD, 0, False)
    cap(p, -10, -36, 12, 4, 2)
    facet(p, [(16, 3), (16, -15), (38, -17), (41, -1), (36, 5)], DEAD, 3.4, (28, -7), 1.0)
    p.dots([(20 + i, -10) for i in range(8)] + [(27 - i // 2, -9 + i) for i in range(8)], CANVAS[4])  # El siete, pintado a mano.
    p.dots([(20 + i, -9) for i in range(8)] + [(28 - i // 2, -9 + i) for i in range(8)], CANVAS[4])
    cap(p, 27, -16, 12, 3, 7)
    p.limb([(10, 2), (10, -4)], [3.4, 3.4], STEEL, 0, False)
    p.dots([(9, -2), (10, -2), (10, -1), (9, -1)], ICE[3])
    p.limb([(7, -8), (10, -11), (13, -8)], [.8, .8, .8], STEEL, 0, False)
    return p.image()


def mantle():
    """Los tres mantos doblados, en la mano de Ilan."""
    p = Page(40, 18, (0, 0))
    for i, y in enumerate((12, 9, 6)):
        p.limb([(9, y), (27, y)], [2.6, 2.6], CANVAS, i, False)
    p.limb([(18, 4), (18, 14)], [1.4, 1.4], WOOL, 0, False)
    return p.image()


def steam(k):
    """Vapor de la caldera que sale por entre las tablas: columnas gruesas que suben y se abren."""
    p = Page(48, 48, (24, 42))
    t = k / 8
    p.ink(np.hypot(p.x / 18, (p.y - 1) / 4) <= 1, "#3a3440")
    pal = ["#5e6c84", "#93a2b4", "#b7c4d0", "#d5dfe6", "#eef4f6", "#ffffff"]
    puffs = []
    for i in range(9):
        u = (t + i / 9) % 1
        puffs.append((u, (-11, 0, 11)[i % 3] + wave(u + i * .3) * 3, 2 - u * 34, 5.5 + 5 * np.sin(u * np.pi)))
    for u, x, y, r in sorted(puffs):
        p.limb([(x - 1, y), (x + 1, y)], [r, r], pal, i, False)
    for x in (-11, 0, 11):
        p.dots([(x + e, 2 + j) for e in (-2, -1, 0, 1, 2) for j in (0, 1)], "#ec7029")
    return p.image()


def main():
    moves = solve()
    c.W, c.H = 24, 21
    c.FLOOR = {(x, y) for a, b, d, e in ROOMS for x in range(a, d + 1) for y in range(b, e + 1)} - {(5, 2), (5, 4), (14, 4), (21, 13)}
    c.BIG_ROOTS, c.LIGHTS, c.TINT = False, ((11, 20),), (.62, .9, 1.42)
    c.HANG, c.SPIKES = ICE, True
    img = c.cave()
    floor(img)
    shade(img, None)
    img.alpha_composite(c.OUTSIDE)  # El filo de la roca muerde el borde de la laguna.
    # La grieta del oriente deja entrar el día.
    for r in range(60, 0, -4):
        g = Image.new("RGBA", img.size)
        ImageDraw.Draw(g).ellipse((13.6 * T - r, 2.4 * T - r // 2, 13.6 * T + r, 2.4 * T + r // 2), fill=(206, 236, 255, 12))
        img.alpha_composite(g)
    img.save(OUT / "ice_cave.png")
    rows = ["".join("X" if (x, y) in BLOCKS or (x, y) not in c.FLOOR else "I" if (x, y) in ICE_CELLS else "0" for x in range(c.W)) for y in range(c.H)]
    (ROOT / "data/world/living_ice.json").write_text(json.dumps({"w": c.W, "h": c.H, "offset": 44, "cells": rows, "blocks": sorted(BLOCKS), "moves": moves}), encoding="utf8")
    for k in range(3):
        block(k).save(OUT / f"ice_block{k}.png")
    cage().save(OUT / "ice_cage.png")
    camp().save(OUT / "camp.png")
    mantle().save(OUT / "mantle.png")
    gate = Image.new("RGBA", (48 * 8, 48))
    for k in range(8):
        gate.paste(steam(k), (k * 48, 0))
    gate.save(OUT / "steam_gate.png")
    print("norte en", moves[0], "empujones, oriente en", moves[1])


if __name__ == "__main__":
    main()
