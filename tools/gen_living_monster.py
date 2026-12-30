"""Articula la Llama por piezas y hornea sus animaciones cuadro a cuadro.

La pintura es la original. Aquí se separan los brazos, el hacha y las llamas y se mueven
desde el hombro. Las brasas son crías de la Llama a menor tamaño, con el mismo esqueleto.
"""
import json
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/sprites/world/cast/monster_ashen_forest_sick.png"
OUT = ROOT / "assets/world/living"
SIZE, FOOT = 168, (84, 156)
HOT = lambda q: q[0] > 190 and q[2] < 110


def pieces():
    src = Image.open(SRC).convert("RGBA")
    w, h = src.size
    part = {n: Image.new("RGBA", src.size) for n in ("left", "right", "axe", "body", "fire")}
    p = src.load()
    out = {n: i.load() for n, i in part.items()}
    for y in range(h):
        for x in range(w):
            q = p[x, y]
            if not q[3]:
                continue
            loose = (x < 28 and y < 32) or (x > 95 and y < 31) or (x < 16 and 32 <= y < 40)
            if loose:
                continue  # Chispas y humo pintados: ahora los pone el juego, moviéndose.
            if x >= 69 and y <= 31 and not (HOT(q) and x < 72):
                n = "axe"
            elif x <= 37 and 32 <= y <= 87 and not (y > 77 and x > 18) and not (HOT(q) and x > 28 and y < 42):
                n = "left"
            elif x >= 73 and 29 <= y <= 85 and not (x < 82 and y > 54):
                n = "right"
            elif y < 42 and HOT(q):
                n = "fire"
            else:
                n = "body"
            out[n][x, y] = q
    # El hombro sigue pintado debajo del brazo para que al moverlo no quede un hueco.
    for x0, x1 in ((34, 38), (72, 76)):
        for y in range(41, 52):
            for x in range(x0, x1):
                if p[x, y][3]:
                    out["body"][x, y] = p[x, y]
    return part


def turn(im, pivot, deg):
    return im.rotate(deg, Image.NEAREST, center=pivot) if deg else im


def pose(part, left=0, right=0, axe=0, lean=0.0, squash=1.0, up=0, fire=1.0, tick=0.0, mouth=0):
    pad = 30
    base = Image.new("RGBA", (109 + pad * 2, 116 + pad * 2))
    big = {n: Image.new("RGBA", base.size) for n in part}
    for n, im in part.items():
        big[n].alpha_composite(im, (pad, pad))
    at = lambda x, y: (x + pad, y + pad)
    base.alpha_composite(turn(big["axe"], at(69, 31), axe))
    # Las llamas suben: cada fila se corre distinto y la punta se mueve más.
    f, g = big["fire"].load(), Image.new("RGBA", base.size)
    gp = g.load()
    for y in range(base.size[1]):
        t = max(0.0, (at(0, 42)[1] - y) / 42.0)
        dx = int(round(math.sin(y * 0.42 + tick * math.tau) * 3.4 * t * fire))
        ny = int(round(y - t * t * 5.0 * (fire - 1.0) - math.sin(tick * math.tau + y * 0.2) * t * 1.2))
        for x in range(base.size[0]):
            q = f[x, y]
            if q[3] and 0 <= x + dx < base.size[0] and 0 <= ny < base.size[1]:
                gp[x + dx, ny] = q
                if ny + 1 < base.size[1] and not gp[x + dx, ny + 1][3]:
                    gp[x + dx, ny + 1] = q
    base.alpha_composite(big["body"])
    base.alpha_composite(g)
    base.alpha_composite(turn(big["right"], at(74, 46), right))
    base.alpha_composite(turn(big["left"], at(36, 47), left))
    out = Image.new("RGBA", (SIZE, SIZE))
    b, o = base.load(), out.load()
    foot = at(54, 112)
    for y in range(SIZE):
        sy = foot[1] + (y - FOOT[1] + up) / squash
        if not 0 <= sy < base.size[1]:
            continue
        t = max(0.0, (foot[1] - sy) / 100.0)
        wide = 1.0 + (1.0 - squash) * 0.55
        for x in range(SIZE):
            sx = foot[0] + (x - FOOT[0] - lean * t) / wide
            if 0 <= sx < base.size[0]:
                q = b[int(sx), int(sy)]
                if q[3]:
                    o[x, y] = q
    return out


def clips(part):
    s = lambda k, n, o=0.0: math.sin((k / n + o) * math.tau)
    out = {}
    out["idle"] = [pose(part, 5 * s(k, 8), 5 * s(k, 8, .2), 2 * s(k, 8), 1.5 * s(k, 8), 1 + .018 * s(k, 8, .1), tick=k / 8) for k in range(8)]
    out["walk"] = [pose(part, 16 * s(k, 8), -14 * s(k, 8), 5 * s(k, 8, .1), 6 * s(k, 8), 1 + .05 * s(k, 4, .25), abs(int(5 * s(k, 8))), tick=k / 8) for k in range(8)]
    out["raise"] = [pose(part, -a, a * .35, a * .1, l, q, tick=k / 6, fire=1 + k * .1) for k, (a, l, q) in enumerate([(12, -2, .96), (40, -5, .92), (74, -8, .95), (98, -10, 1.02), (106, -11, 1.04), (102, -10, 1.03)])]
    out["slam"] = [pose(part, a, r, 0, l, q, tick=k / 5, fire=f) for k, (a, r, l, q, f) in enumerate([(-60, 20, 2, 1.12, 1.6), (22, -20, 9, .74, .7), (28, -24, 10, .70, .5), (22, -20, 8, .82, .7), (14, -12, 5, .92, .8)])]
    out["inhale"] = [pose(part, -10 - k * 7, 10 + k * 7, k * 3, -2 - k, 1 + k * .022, tick=k / 5, fire=1 + k * .25) for k in range(5)]
    out["blow"] = [pose(part, 24 - k * 4, -24 + k * 4, 0, 8 - k * 2, .86 + k * .035, tick=k / 4, fire=1.7 - k * .2) for k in range(4)]
    out["rush"] = [pose(part, 46 + 5 * s(k, 4), 40 + 5 * s(k, 4), 14, -26, .94 + .04 * s(k, 4), abs(int(4 * s(k, 4))), tick=k / 4, fire=1.4) for k in range(4)]
    out["tired"] = [pose(part, 22 + 3 * s(k, 6), -20 - 3 * s(k, 6), -8, 7 + s(k, 6), .84 + .03 * s(k, 6), tick=k / 6, fire=.35) for k in range(6)]
    out["hurt"] = [pose(part, -26, 26, 8, -9, 1.06, tick=.2), pose(part, -12, 12, 3, -4, .98, tick=.6)]
    return out


def main():
    part = pieces()
    all_clips = clips(part)
    cols = max(len(c) for c in all_clips.values())
    atlas = Image.new("RGBA", (cols * SIZE, len(all_clips) * SIZE))
    small = Image.new("RGBA", (cols * 64, len(all_clips) * 64))
    info = {}
    for r, (name, frames) in enumerate(all_clips.items()):
        info[name] = [r, len(frames)]
        for c, f in enumerate(frames):
            atlas.alpha_composite(f, (c * SIZE, r * SIZE))
            m = f.crop((20, 32, 148, 160)).resize((64, 64), Image.BOX)
            px = m.load()
            for y in range(64):
                for x in range(64):
                    q = px[x, y]
                    px[x, y] = (*(min(255, int(v / 14 + .5) * 14) for v in q[:3]), 255) if q[3] > 110 else (0, 0, 0, 0)
            small.alpha_composite(m, (c * 64, r * 64))
    atlas.save(OUT / "flame_boss.png")
    small.save(OUT / "flame_cub.png")
    (ROOT / "data/world/living_flame.json").write_text(json.dumps(info), encoding="utf8")
    print({k: v[1] for k, v in info.items()})


if __name__ == "__main__":
    main()
