"""La Raíz Hueca: cueva del Bosque, con la piedra del mapa y raíces de la misma madera que la Llama.

Se añade debajo del Bosque en la misma rejilla (fila OFFSET). «X» es roca de cueva y no se salta.
Escribe assets/world/living/{cave,leaves,ash,furrow,chest,hoe,sprout,boulder,roots}.png y data/world/living_cave.json.
"""
import json
import random
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance
from gen_living_forest import LPC, OUT, ROOT, T, cut, load, trim
from gen_living_monster import BARK, CUT, IRON, LEAF, Page

W, H, OFFSET = 30, 19, 40
rooms = [(3, 12, 8, 15), (5, 16, 6, 16), (6, 9, 7, 11), (3, 5, 10, 8), (11, 6, 14, 7), (15, 4, 26, 12), (24, 13, 25, 15)]
FLOOR = {(x, y) for a, b, c, d in rooms for x in range(a, c + 1) for y in range(b, d + 1)}
FLOOR -= {(3, 5), (10, 5), (10, 8), (3, 15), (8, 12), (15, 4), (26, 4), (15, 12), (26, 12), (3, 12)}
SOURCE, SPROUT = (16, 5), (24, 8)
top = [(x, 5) for x in range(17, 25)] + [(24, 6), (24, 7)]
mid = [(16, y) for y in range(6, 12)] + [(x, 8) for x in range(17, 24)]
low = [(x, 11) for x in range(17, 25)] + [(24, 10), (24, 9)]
link = [(20, 6), (20, 7), (20, 9), (20, 10)]
LITTER = list(dict.fromkeys(top + mid + low + link))
PLUG = [(12, 6), (12, 7)]
HANG = ["#1a1018", "#34222a", "#4a3032", "#64423c", "#80584a", "#9c705a"]  # Lo que cuelga del techo: raíces, o hielo en la Cumbre.
SPIKES = False
BIG_ROOTS, LIGHTS, TINT = True, ((6, 17), (25, 16)), (.86, .84, 1.14)
ROCKS = [(18, 6, 1), (22, 7, 2), (18, 10, 3), (22, 10, 1), (26, 6, 2)]


def dim(im, light, color):
    im = ImageEnhance.Color(im).enhance(.55)
    a = np.asarray(im).astype(float)
    a[..., :3] = np.clip(a[..., :3] * light * np.array(color), 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def soft(mask, sigma):
    """Suaviza una máscara de píxeles: toda esquina de celda queda curva."""
    g = np.exp(-.5 * (np.arange(-3 * sigma, 3 * sigma + 1) / sigma) ** 2)
    g /= g.sum()
    a = np.pad(mask.astype(float), 3 * sigma, mode="edge")
    for _ in range(2):
        a = np.array([np.convolve(row, g, "valid") for row in a]).T
    return a


def cave():
    """Todo sale de la misma curva: el piso, la pared que la sigue y el filo de roca. Nada se pega por celdas."""
    global OUTSIDE
    rnd = random.Random(4)
    mt = dim(load(LPC / "Terrain/Mountain (Autumn).png"), .95, TINT)
    dirt = dim(load(LPC / "Terrain/Dirt (Non-Winter).png"), .98, tuple(k * (t / b) ** .8 for k, t, b in zip((.88, .86, 1.12), TINT, (.86, .84, 1.14))))  # El piso toma algo del color de cada cueva.
    h, w = H * T, W * T
    yy, xx = np.mgrid[0:h, 0:w]
    cells = np.zeros((H, W), bool)
    for x, y in FLOOR:
        cells[y, x] = True
    wave = .055 * np.sin(xx * .11 + yy * .05) + .045 * np.sin(yy * .13 - xx * .04 + 2) + .03 * np.sin(xx * .31 + 1) * np.sin(yy * .27)
    ground = soft(np.kron(cells, np.ones((T, T))), 9) + wave > .5
    ground[-1] |= ground[-3]
    # La pared sube desde el piso: cada columna mide cuánto hay hasta él, así la piedra acompaña la curva.
    drop = np.full((h, w), 999)
    run = np.full(w, 999)
    for y in range(h - 1, -1, -1):
        run = np.where(ground[y], 0, run + 1)
        drop[y] = run
    wall = (drop > 0) & (drop <= 58 + 3 * np.sin(xx * .09) + 2 * np.sin(xx * .23 + 1))
    room = soft(ground | wall, 5) + wave * .8 > .5
    ground &= room
    wall = room & ~ground & (drop < 80)
    room = ground | wall
    out = np.zeros((h, w, 4), np.uint8)
    out[..., 3] = 255
    tiles = np.stack([np.asarray(cut(dirt, i, 1).convert("RGB")) for i in range(3)])
    pick = np.kron(np.array([[rnd.randrange(3) for _ in range(W)] for _ in range(H)]), np.ones((T, T), int))
    floor = tiles[pick, yy % T, xx % T]
    face = Image.new("RGBA", (T, 2 * T))
    for y, row in ((0, 3), (T, 8)):
        face.alpha_composite(cut(mt, 1, 1), (0, y))
        face.alpha_composite(cut(mt, 1, row), (0, y))
    face = np.asarray(face.convert("RGB"))
    rock = face[np.clip(2 * T - drop, 0, 2 * T - 1), xx % T]
    out[..., :3] = np.where(wall[..., None], rock, floor)
    # Sombra al pie de la pared, en tres escalones, y otra más corta contra los costados.
    fall = np.full((h, w), 99)
    run = np.full(w, 99)
    for y in range(h):
        run = np.where(wall[y], 0, run + 1)
        fall[y] = run
    lit = np.ones((h, w))
    for deep, k in ((18, .84), (11, .68), (5, .5)):
        lit = np.where(ground & (fall <= deep + 1.5 * np.sin(xx * .2)), k, lit)
    near = soft(room, 4)
    for level, k in ((.86, .86), (.72, .68), (.6, .5)):
        lit = np.where(near < level, np.minimum(lit, k), lit)
    # Bloques grandes de luz en la piedra: que no se lea la baldosa repetida.
    lump = np.sin(xx * .045 + 1) + np.sin(xx * .017 + yy * .03) + .6 * np.sin(yy * .09 + xx * .07)
    lit *= np.where(wall & (lump > .9), 1.12, np.where(wall & (lump < -.9), .84, 1.0))
    out[..., :3] = np.clip(out[..., :3] * lit[..., None], 0, 255)
    # Alrededor, el corte de la roca: un filo claro, un grueso y la oscuridad.
    rough = wave * .9 + .05 * np.sin(xx * .5) * np.sin(yy * .43)
    wide = soft(room, 8) + rough
    rim = np.zeros((h, w, 4), np.uint8)
    dark = ~room
    rim[dark] = (18, 12, 26, 255)
    rim[dark & (wide > .10)] = (27, 19, 38, 255)
    rim[dark & (wide > .24)] = (38, 28, 51, 255)
    shut = np.zeros_like(room)
    shut[1:-1, 1:-1] = dark[1:-1, 1:-1] & (room[:-2, 1:-1] | room[2:, 1:-1] | room[1:-1, :-2] | room[1:-1, 2:])
    rim[shut] = (74, 58, 90, 255)
    OUTSIDE = Image.fromarray(rim, "RGBA")
    img = Image.fromarray(out, "RGBA")
    img.alpha_composite(OUTSIDE)
    p = Page(W * T, H * T, (0, 0))
    pal = HANG
    for x, y in sorted(FLOOR):
        if (x, y - 1) not in FLOOR and rnd.random() < .42:
            a = x * T + rnd.randrange(6, 26)
            z = y * T - 8
            while z > 0 and wall[z - 1, a]:
                z -= 1
            if y * T - z < 40:
                continue  # Sin pared de dónde colgar.
            z -= 3
            drop = rnd.randrange(44, 70)
            bend = rnd.randrange(-14, 15)
            if SPIKES:  # Carámbanos: caen rectos y en racimo.
                for e, k, r in ((-11, .55, 4), (10, .7, 4.6), (0, 1, 6)):
                    p.limb([(a + e, z), (a + e, z + drop * k * .5), (a + e, z + drop * k)], [r, r * .62, .5], pal, a + e, False)
                    p.dots([(a + e - r * .3, z + j) for j in range(6, int(drop * k * .6))], pal[5])
                continue
            p.limb([(a, z), (a + bend, z + drop * .55), (a + bend * .3, z + drop)], [6, 4, 1], pal, a)
            p.limb([(a + bend * .7, z + drop * .4), (a + bend + 12, z + drop * .75)], [2.6, .8], pal, a, False)
    # Dos raíces grandes que cruzan el piso junto al brote.
    if BIG_ROOTS:
        p.limb([(27 * T, 5 * T), (26 * T, 7 * T), (25.2 * T, 8.6 * T)], [9, 6, 2], pal, 2)
        p.limb([(27 * T, 11 * T), (26.2 * T, 9.6 * T), (25.2 * T, 8.8 * T)], [8, 5, 2], pal, 5)
    img.alpha_composite(p.image())
    # La salida deja entrar el día.
    for cx, cy in LIGHTS:
        for r in range(56, 0, -4):
            g = Image.new("RGBA", img.size)
            ImageDraw.Draw(g).ellipse((cx * T - r, cy * T - 14 - r // 2, cx * T + r, cy * T - 14 + r // 2), fill=(255, 206, 130, 9))
            img.alpha_composite(g)
    return img


def small(rnd):
    pal = ["#7a2f2a", "#a8482e", "#d07838", "#e8a850", "#c04a34", "#f4cf74"]
    sheet = Image.new("RGBA", (128, 32))
    for v in range(4):
        d = ImageDraw.Draw(sheet)
        for _ in range(46):
            x, y = v * 32 + int(np.clip(rnd.gauss(16, 7), 2, 27)), int(np.clip(rnd.gauss(17, 7), 3, 27))
            c = rnd.choice(pal)
            d.polygon([(x, y + 1), (x + 2, y - 1), (x + 4, y + 1), (x + 2, y + 3)], fill=c, outline="#3c1a20")
            d.point((x + 2, y), fill="#ffdf94")
    sheet.save(OUT / "leaves.png")
    ash = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(ash)
    for _ in range(60):
        x, y = int(np.clip(rnd.gauss(16, 7), 1, 29)), int(np.clip(rnd.gauss(17, 7), 1, 29))
        d.rectangle((x, y, x + rnd.randrange(3), y + 1), fill=rnd.choice(["#2a1f2c", "#3b2e3a", "#54454e", "#19121c"]))
    ash.save(OUT / "ash.png")
    fur = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(fur)
    d.rounded_rectangle((3, 4, 28, 28), 5, fill="#3a2226")
    for y in (6, 12, 18, 24):
        d.line((5, y, 26, y), fill="#7c5040")
        d.line((5, y + 1, 26, y + 1), fill="#5a3630")
        for x in range(6, 26, 5):
            d.point((x + y % 3, y - 1), fill="#a07058")
    fur.save(OUT / "furrow.png")
    chest = Image.new("RGBA", (72, 34))
    for k in (0, 1):
        p = Page(36, 34, (18, 28))
        if k:
            p.ink((np.abs(p.x) < 13) & (p.y > -23) & (p.y < -13), CUT[0])
            p.ink((np.abs(p.x) < 11) & (p.y > -21) & (p.y < -14), CUT[1])
            p.ink((np.abs(p.x) < 11) & (p.y > -15) & (p.y < -10), "#1a1018")
        body = (np.abs(p.x) < 13) & (p.y > -13) & (p.y <= 0)
        p.edge(body, BARK[0]); p.ink(body, BARK[3]); p.ink(body & (p.y % 5 == 0), BARK[1])
        if not k:
            lid = (np.abs(p.x) < 13) & (p.y > -20) & (p.y <= -12)
            p.edge(lid, BARK[0]); p.ink(lid, BARK[4]); p.ink(lid & (p.y < -17), BARK[5])
        for x in (-9, 8):
            p.ink((np.abs(p.x - x) < 2) & (p.y > (-13 if k else -20)) & (p.y <= 0), IRON[2])
        p.ink((np.abs(p.x) < 3) & (np.abs(p.y + 10) < 3), CUT[3])
        chest.paste(p.image(), (k * 36, 0))
    chest.save(OUT / "chest.png")
    p = Page(38, 18, (4, 6))
    p.limb([(0, 0), (28, 0)], [1.3, 1.3], CUT + [CUT[4]], 0, False)
    p.limb([(27, -1), (28, 4), (25, 9)], [2.2, 2.6, 1.6], IRON + [IRON[4]], 0, False)
    p.image().save(OUT / "hoe.png")
    spr = Image.new("RGBA", (128, 56))
    for k in (0, 1):
        p = Page(64, 56, (32, 48))
        tall = 30 if k else 13
        p.limb([(0, 0), (1, -tall * .6), (0, -tall)], [2.6 if k else 1.8, 1.8, 1], ["#16302c", "#2f7a3c", "#2f7a3c", "#52a043", "#52a043", "#8cc653"], 0, False)
        for i, (x, y, r) in enumerate(((-7, -tall + 3, 4), (7, -tall, 4), (0, -tall - 4, 4)) + (((-13, -20, 6), (12, -22, 6), (0, -36, 8), (-6, -30, 6), (8, -31, 6)) if k else ())):
            p.limb([(x * .3, y + 3), (x, y)], [1.4, r], LEAF, i, False)
        for i in range(3):
            p.limb([(0, 0), ((i - 1) * 9, 3)], [2, .8], BARK, i, False)
        spr.paste(p.image(), (k * 64, 0))
    spr.save(OUT / "sprout.png")
    p = Page(76, 60, (38, 48))
    stone = ["#1d1624", "#3a3044", "#544860", "#70637c", "#8e8199", "#b0a4b8"]
    for i, (x, y, r) in enumerate(((-18, -8, 14), (17, -9, 15), (0, -20, 16), (-4, -4, 11))):
        p.limb([(x, y), (x + 3, y - 3)], [r, r * .8], stone, i, False)
    p.image().save(OUT / "boulder.png")
    p = Page(92, 72, (46, 60))
    for i, x in enumerate((-32, -20, -8, 5, 17, 30)):
        p.limb([(x, 4), (x + (-1) ** i * 7, -18), (x - (-1) ** i * 3, -46)], [5.5, 4.5, 3], BARK, i)
    p.limb([(-38, -14), (0, -22), (38, -12)], [3.4, 4, 3], BARK, 9)
    p.image().save(OUT / "roots.png")


def main():
    cave().save(OUT / "cave.png")
    small(random.Random(9))
    rows = ["".join("0" if (x, y) in FLOOR else "X" for x in range(W)) for y in range(H)]
    (ROOT / "data/world/living_cave.json").write_text(json.dumps({"w": W, "h": H, "offset": OFFSET, "cells": rows, "source": SOURCE, "sprout": SPROUT,
        "litter": LITTER, "plug": PLUG, "rocks": ROCKS}), encoding="utf8")
    print(len(FLOOR), "celdas,", len(LITTER), "de hojarasca")


if __name__ == "__main__":
    main()
