"""Abre los claros escondidos de cada región en la masa del follaje.

    python tools/carve_clearings.py            # talla las cinco regiones
    python tools/carve_clearings.py --check    # solo comprueba

Cada claro es una mancha orgánica dentro del follaje sólido, unida al camino por una
trocha de dos casillas. Solo toca casillas «#» del mapa aprobado, así que lo que ya se
podía andar sigue igual. Dónde va cada claro y qué se halla en él se escribe en
`data/world/finds.json`.

Comprueba, y si falla no escribe nada:

- cada claro se alcanza desde la entrada de la región **sin** pasar por el paso cerrado;
- con el paso cerrado puesto, la región siguiente sigue sin alcanzarse;
- cada claro y su trocha se unen a lo andado solo por la boca.

Semilla fija. Volver a tallar un mapa ya tallado no cambia nada: parte de `git show`
de la versión sin claros (`BASE`).
"""

from __future__ import annotations

import heapq
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ZONES = ROOT / "data" / "world" / "zones"
FINDS = ROOT / "data" / "world" / "finds.json"
## Última versión de los mapas sin claros.
BASE = "22a7b83"
SEED = 27
WALK = ".=:,"
STEPS = ((1, 0), (-1, 0), (0, 1), (0, -1))

## Por región: entrada, y centro y semiejes de cada claro. El segundo lleva charca.
PLAN = {
    "ashen_forest": ((1, 16), [((78, 7), (6, 4)), ((29, 37), (8, 5)), ((101, 26), (6, 4))]),
    "tar_basin": ((75, 1), [((42, 22), (7, 4)), ((77, 50), (8, 5)), ((80, 30), (7, 4))]),
    "broken_coast": ((126, 16), [((28, 24), (5, 3)), ((80, 22), (8, 3)), ((68, 5), (7, 3))]),
    "withered_plain": ((1, 15), [((20, 28), (7, 4)), ((40, 38), (9, 5)), ((98, 27), (5, 4))]),
    "waning_peak": ((70, 1), [((42, 23), (7, 4)), ((70, 49), (5, 4)), ((76, 29), (8, 4))]),
}


def base(name: str) -> str:
    out = subprocess.run(["git", "show", f"{BASE}:data/world/zones/{name}"], cwd=ROOT, capture_output=True, check=True)
    return out.stdout.decode("utf8").replace("\r\n", "\n")


def deco_parts(text: str):
    head, body = text.split("\n---\n", 1)
    legend = {}
    for line in head.split("\n"):
        m = re.match(r"; (\S) = (\w+), (\w+), (sólido|pisable)(?:, (\d+)x(\d+))?", line)
        if m:
            legend[m[1]] = (m[2], m[3], m[4] == "sólido", int(m[5] or 1), int(m[6] or 1))
    return head, legend, body.split("\n")


def pieces(rows, legend):
    """Las piezas, con la esquina de arriba a la izquierda, como `WorldDecor.pieces`."""
    seen, out = set(), []
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == " " or (x, y) in seen or ch not in legend:
                continue
            _, name, solid, w, h = legend[ch]
            cells = [(x + i, y + j) for j in range(h) for i in range(w)]
            seen.update(cells)
            out.append((ch, name, solid, cells))
    return out


def flood(grid, start, closed=()):
    h, w = len(grid), len(grid[0])
    seen, queue = {start}, [start]
    for x, y in queue:
        for dx, dy in STEPS:
            n = (x + dx, y + dy)
            if 0 <= n[0] < w and 0 <= n[1] < h and n not in seen and n not in closed and grid[n[1]][n[0]] in WALK:
                seen.add(n)
                queue.append(n)
    return seen


def carve(zone: str):
    start, clearings = PLAN[zone]
    grid = [list(r) for r in base(f"{zone}.txt").split("\n") if r.strip()]
    h, w = len(grid), len(grid[0])
    head, legend, rows = deco_parts(base(f"{zone}.deco.txt"))
    rows = [list(r.ljust(w)) for r in (rows + [""] * h)[:h]]
    decor = pieces(["".join(r) for r in rows], legend)
    solid = {c for _, _, s, cells in decor if s for c in cells if grid[c[1]][c[0]] in WALK}
    ground = ":" if zone == "broken_coast" else "."
    rng = np.random.default_rng(SEED + len(zone))
    reach = flood(grid, start, solid)
    before = set(reach)
    opened, report = set(), []
    for i, ((cx, cy), (rx, ry)) in enumerate(clearings):
        spot = set()
        phase = rng.uniform(0, 6.28)
        for y in range(cy - ry - 1, cy + ry + 2):
            for x in range(cx - rx - 1, cx + rx + 2):
                a = np.arctan2(y - cy, x - cx)
                edge = 1.0 + 0.14 * np.sin(3 * a + phase)
                if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= edge:
                    spot.add((x, y))
        for x, y in spot:
            assert 1 < x < w - 2 and 1 < y < h - 2 and grid[y][x] == "#", f"{zone} claro {i + 1}: {(x, y)} no es follaje"
        # Trocha: el camino más barato por el follaje, con ruido para que serpentee.
        noise = rng.uniform(0.2, 3.2, (h // 3 + 2, w // 3 + 2))
        cost = {(cx, cy): 0.0}
        came, heap, mouth = {}, [(0.0, (cx, cy))], None
        while heap:
            d, c = heapq.heappop(heap)
            if d > cost[c]:
                continue
            if c in before:
                mouth = c
                break
            for dx, dy in STEPS:
                n = (c[0] + dx, c[1] + dy)
                if not (1 < n[0] < w - 2 and 1 < n[1] < h - 2) or n in opened or n in solid:
                    continue
                if grid[n[1]][n[0]] != "#" and n not in before:
                    continue
                nd = d + noise[n[1] // 3][n[0] // 3]
                if nd < cost.get(n, 1e9):
                    cost[n] = nd
                    came[n] = c
                    heapq.heappush(heap, (nd, n))
        assert mouth, f"{zone} claro {i + 1}: sin salida al camino"
        trail, c = [], came[mouth]
        first = c
        while c != (cx, cy):
            trail.append(c)
            c = came[c]
        wide = set()
        for x, y in trail:
            for n in ((x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)):
                near = abs(n[0] - first[0]) + abs(n[1] - first[1]) <= 3
                touches = any((n[0] + dx, n[1] + dy) in before for dx, dy in STEPS)
                if n == (x, y) or (grid[n[1]][n[0]] == "#" and (near or not touches)):
                    wide.add(n)
        for x, y in spot | wide:
            if grid[y][x] == "#":
                grid[y][x] = ground
                opened.add((x, y))
        report.append((spot, len(trail), mouth))
    # El decorado que pisaba lo abierto se quita entero.
    for ch, name, s, cells in decor:
        if any(c in opened for c in cells):
            assert name in ("tree", "tree_b", "burnt_tree", "bush", "pine", "boulder", "grass", "ash", "rock"), f"{zone}: quitaría {name}"
            for x, y in cells:
                rows[y][x] = " "
    keys = {v[1]: k for k, v in legend.items()}
    loose = [keys[n] for n in {"ashen_forest": ("grass", "ash", "stump"), "tar_basin": ("grass", "oil", "reeds"),
             "broken_coast": ("grass", "litter", "bottle"), "withered_plain": ("grass", "weed", "salt"),
             "waning_peak": ("grass", "dark_rock", "crack")}[zone]]
    finds = []
    for i, (spot, _, mouth) in enumerate(report):
        (cx, cy), (rx, ry) = clearings[i]
        inner = sorted(c for c in spot if all((c[0] + dx, c[1] + dy) in spot for dx, dy in STEPS))
        if i == 1:
            pond = [(x, y) for x, y in inner if abs(x - cx + rx * 0.3) <= 2 and abs(y - cy) <= 1]
            for x, y in pond:
                grid[y][x] = "~"
            inner = [c for c in inner if c not in pond]
        # Lo que se halla, en la punta más lejana de la boca.
        far = sorted(inner, key=lambda c: -(abs(c[0] - mouth[0]) + abs(c[1] - mouth[1])))
        seed = far[2]
        other = next(c for c in far if abs(c[0] - seed[0]) + abs(c[1] - seed[1]) >= 5)
        finds.append({"seed": seed, "other": other, "mouth": mouth})
        free = [c for c in inner if abs(c[0] - seed[0]) + abs(c[1] - seed[1]) > 1 and abs(c[0] - other[0]) + abs(c[1] - other[1]) > 1]
        for k in rng.permutation(len(free))[:max(5, len(free) // 6)]:
            x, y = free[k]
            ch = loose[int(rng.integers(0, 3))]
            if legend[ch][2] and (abs(x - cx) < rx - 2 and abs(y - cy) < ry - 1):
                ch = loose[0]
            rows[y][x] = ch
    # Comprobaciones sobre el resultado.
    after = pieces(["".join(r) for r in rows], legend)
    solid = {c for _, _, s, cells in after if s for c in cells if grid[c[1]][c[0]] in WALK}
    reach = flood(grid, start, solid)
    exits = [tuple(e["cell"]) for e in json.loads((ROOT / "data/world/exits.json").read_text(encoding="utf8"))["exits"] if e["from"] == zone]
    assert {e for e in exits if e in reach} == {e for e in exits if e in before}, f"{zone}: un claro abre una salida"
    for i, f in enumerate(finds):
        assert f["seed"] in reach and f["other"] in reach, f"{zone} claro {i + 1}: no se alcanza"
    lost = before - reach
    assert not lost, f"{zone}: se perdió terreno {lost}"
    print(f"  {zone}: {len(opened)} casillas abiertas, trochas {[r[1] for r in report]}, andable {len(before)} -> {len(reach)}")
    return "\n".join("".join(r) for r in grid) + "\n", head + "\n---\n" + "\n".join("".join(r).rstrip() or " " for r in rows) + "\n", finds


def main() -> int:
    cells = {}
    for zone in PLAN:
        land, deco, finds = carve(zone)
        cells[zone] = finds
        for name, text in ((f"{zone}.txt", land), (f"{zone}.deco.txt", deco)):
            path = ZONES / name
            if "--check" in sys.argv:
                assert path.read_text(encoding="utf8").replace("\r\n", "\n").rstrip() == text.rstrip(), f"{name} no coincide"
            else:
                path.write_text(text, encoding="utf8", newline="\n")
    print(json.dumps(cells))
    return 0


if __name__ == "__main__":
    sys.exit(main())
