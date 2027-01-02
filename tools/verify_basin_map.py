"""Recorre el mapa de la Cuenca, de la Costa con «coast» o de la Llanura con «plain», con las reglas de paso del juego. Sale con error si un lugar queda aislado o tapado."""
import json
import sys
from pathlib import Path

REGION = next((r for r in ("coast", "plain", "peak") if r in sys.argv), "basin")
COAST, PLAIN = REGION == "coast", REGION == "plain"
WORLD = Path(__file__).resolve().parents[1] / "data/world"
d = json.loads((WORLD / f"living_{REGION}.json").read_text(encoding="utf8"))
walk = json.loads((WORLD / "living_walk.json").read_text(encoding="utf8"))[REGION]
cells, canopy = d["cells"], d["canopy"]
solids = [(p["x"], p["y"] - 4, p["r"]) for p in d["props"] if p["r"]]


def cell(x, y):
    a, b = int(x // 32), int(y // 32)
    return cells[b][a] if 0 <= b < len(cells) and 0 <= a < len(cells[0]) else "F"


def drawn(x, y):
    a, b = int(x) >> 2, int(y) >> 2
    return 0 <= b < len(walk) and 0 <= a < len(walk[0]) * 4 and int(walk[b][a >> 2], 16) & (8 >> (a & 3))


def is_open(x, y):
    if drawn(x - 5, y) or drawn(x + 5, y):
        return False
    if any(cell(x + a, y + b) in "FW" for a, b in ((-7, -5), (7, -5), (-7, 2), (7, 2))):
        return False
    for a in (-10, -3, 3, 10):
        gx, gy = int(x + a) // 8, int(y) // 8
        if 0 <= gy < len(canopy) and 0 <= gx < len(canopy[0]) and canopy[gy][gx] == "1":
            return False
    return all((x - a) ** 2 + ((y - b) * 1.5) ** 2 >= (r + 5) ** 2 for a, b, r in solids)


start = (160, 4) if COAST else (3, 72) if PLAIN else (3, 126) if REGION == "peak" else (3, 60)
seen, line = {start}, [start]
for x, y in line:
    for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if n not in seen and is_open(n[0] * 8 + 4, n[1] * 8 + 4):
            seen.add(n)
            line.append(n)
bad = 0
FIELDS = (("casa de los Rasgo", 5, 5.6), ("pozo", 8.4, 4.2), ("bodega de semillas", 2.5, 12.6), ("parcelas", 7.4, 26.2), ("puente", 17.5, 18), ("molino", 26, 8), ("silo", 40, 7), ("claro del Espectro", 38, 17), ("laguna", 31, 33), ("salida al sur", 34, 36.4))
PEAK = (("refugio", 7.8, 35.4), ("placa de 1985", 9.4, 31), ("campamento", 6.4, 14.6), ("cripta", 2.5, 12.4), ("puente", 17.5, 18.3), ("caldera", 24.6, 21), ("cueva de hielo", 44.5, 18), ("morrena", 40.6, 24), ("claro del Coloso", 38, 9), ("mirador", 38, 33))
PLACES = PEAK if REGION == "peak" else FIELDS if PLAIN else (("Nix", 38, 13), ("cueva", 31.5, 9.6), ("playa del oriente", 33.6, 26), ("muelle", 38, 33), ("casa", 40.6, 27.4), ("puente", 23.5, 13), ("prensa", 11.5, 11.8), ("playa del Gólem", 15, 23), ("bote del occidente", 7, 20.4)) if COAST else (("Coral", 9, 15), ("prado de ranas", 9, 26), ("puente", 23.5, 23), ("claro del Devorador", 36, 28.5), ("patio de barriles", 35, 15), ("capataz", 36, 3.4), ("cueva del occidente", 4.5, 8.8))
for name, x, y in PLACES:
    good = any(abs(a * 8 + 4 - x * 32) < 18 and abs(b * 8 + 4 - y * 32) < 18 for a, b in seen)
    bad += not good
    print("  OK   " if good else "  FALLA", "se llega a", name)
print(len(seen), "puntos alcanzables, ninguno detrás de una copa por regla de paso")
sys.exit(bad > 0)
