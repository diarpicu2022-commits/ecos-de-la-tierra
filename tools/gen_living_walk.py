"""Por dónde se camina de verdad: saca de los dibujos una rejilla de 4 px con la roca, el agua, las barandas y la base de los objetos duros.

Las casillas de 32 px son cuadradas y el dibujo es curvo. Sin esto alguien termina parado en una baranda o sobre la orilla.
Escribe data/world/living_walk.json y assets/world/living/bridge_rail.png. Se corre después de los generadores de mapas.
"""
import importlib
import json
import sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
import gen_living_forest as g

REGIONS = {"forest": (None, "ground"), "basin": ("gen_living_basin", "basin"), "coast": ("gen_living_coast", "coast"), "plain": ("gen_living_plain", "plain"), "peak": ("gen_living_peak", "peak"), "village": ("gen_living_village", "village")}
HARD = ("casa", "casa2", "casa3", "casa4", "capilla", "stall", "oven", "pipe", "pump", "drums", "tank", "press", "heap", "bale", "boat", "hut", "home", "silo", "sacks", "mill", "harvester", "well", "cabin", "shack", "shack2", "hut2", "home2", "refuge", "refuge2", "boiler", "tent", "crates", "serac0", "serac1", "serac2", "crag", "canvas", "rock1")
T, Q = 32, 4


def rail():
    """Baranda de adelante: la misma de atrás, bajada en cada columna hasta el borde de las tablas."""
    a = np.asarray(Image.open(g.OUT / "bridge.png").convert("RGBA"))
    out, deck = np.zeros_like(a), []
    for x in range(a.shape[1]):
        col = a[:, x]
        solid = np.nonzero(col[:, 3] > 200)[0]
        top = int(solid[0])
        wood = col[..., 0].astype(int) > col[..., 2].astype(int) + 14
        floor = next((y for y in range(top + 8, 64) if wood[y:y + 6].all() and col[y, 0] > 100), top + 20)
        far = min(63, max(y for y in range(64) if wood[y]))
        deck.append((floor, far))
    for x, (floor, far) in enumerate(deck):
        top = int(np.nonzero(a[:, x, 3] > 200)[0][0])
        n = min(20, floor - top)
        y0 = max(0, far - n)
        out[y0:far, x] = a[top:top + far - y0, x]
    Image.fromarray(out, "RGBA").save(g.OUT / "bridge_rail.png")
    return deck


def region(name):
    module, art = REGIONS[name]
    if module:
        importlib.import_module(module)
    d = json.loads((g.ROOT / f"data/world/living_{name}.json").read_text(encoding="utf8"))
    h, w = d["h"] * T if "h" in d else len(d["cells"]) * T, len(d["cells"][0]) * T
    _, rock, _ = g.cliffs("Summer")
    cells = np.kron(np.array([[ord(c) for c in r] for r in d["cells"]]), np.ones((T, T), int))
    step = cells == ord("L")
    step[:-T] |= step[T:]  # También la casilla donde la escalera sale al borde.
    stop = rock & ~step
    im = np.asarray(Image.open(g.OUT / f"{art}_well_0.png").convert("RGB")).astype(int)
    if name == "coast":
        sea = np.zeros((h, w), bool)
        blue = im[..., 2] > im[..., 0] + 14
        k = blue.reshape(h // Q, Q, w // Q, Q).mean((1, 3)) > .5
        near = k.copy()
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            near &= np.roll(k, (a, b), (0, 1))
        sea = np.kron(near, np.ones((Q, Q))) > 0
        stop |= sea & (cells != ord("B"))
        # El muelle son tablas sobre el mar.
        stop &= ~((cells != ord("W")) & (cells != ord("F")) & sea & (np.kron(np.array([[29 <= y < 37 and 37 <= x < 39 for x in range(w // T)] for y in range(h // T)]), np.ones((T, T))) > 0))
    else:
        stop |= (g.field(g.WATER | g.FALL_CELLS) > 1) & (cells != ord("B"))
    bx, by = d["bridge"][0] * T, d["bridge"][1] * T
    for x, (top, far) in enumerate(rail()):
        stop[by:by + 64, bx + x] = True
        stop[by + top + 5:by + far - 3, bx + x] = False
    art_of = {}
    for p in d["props"]:
        if p["k"] not in HARD:
            continue
        if p["k"] not in art_of:
            art_of[p["k"]] = np.maximum(*[np.asarray(Image.open(g.OUT / f"{p['k']}_{s}.png").convert("RGBA"))[..., 3] for s in ("sick", "well")]) > 200
        m = art_of[p["k"]]
        foot = int(np.nonzero(m.any(1))[0][-1])
        for x in np.nonzero(m[foot - 11:foot + 1].any(0))[0]:
            a, y = p["x"] - m.shape[1] // 2 + int(x), p["y"] - m.shape[0] + foot
            if 0 <= a < w:
                stop[max(0, y - 13):max(0, y - 1), a] = True
    grid = stop.reshape(h // Q, Q, w // Q, Q).mean((1, 3)) > .5
    rows = []
    for r in grid:
        bits = "".join("1" if v else "0" for v in r).ljust((len(r) + 3) // 4 * 4, "0")
        rows.append("".join("%x" % int(bits[i:i + 4], 2) for i in range(0, len(bits), 4)))
    return name, rows, float(grid.mean())


def main():
    names = [n for n in sys.argv[1:] if n in REGIONS] or list(REGIONS)
    book = g.ROOT / "data/world/living_walk.json"
    data = json.loads(book.read_text(encoding="utf8")) if book.exists() else {}
    with ProcessPoolExecutor(3, max_tasks_per_child=1) as pool:
        for name, rows, part in pool.map(region, names):
            data[name] = rows
            print(name, f"{part:.0%} cerrado por dibujo")
    book.write_text(json.dumps(data, separators=(",", ":")), encoding="utf8")


if __name__ == "__main__":
    main()
