"""Busca cortes rectos en los suelos: un borde que cambia de color en línea perfecta delata un mosaico pegado.

    python tools/verify_seams.py [carpeta]
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

LONG, STEP = 14, 26
BASE = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "assets/world/living"


def cuts(a):
    """Tramos verticales donde la columna x difiere de la x-1 en todos los píxeles y a cada lado el color es parejo."""
    d = np.abs(np.diff(a, axis=1)).sum(-1) > STEP * 3
    found = []
    for x in range(1, d.shape[1] - 1):
        col = d[:, x] & ~d[:, x - 1] & ~d[:, x + 1]
        edge = np.flatnonzero(np.diff(np.concatenate([[0], col.astype(int), [0]])))
        found += [(x + 1, int(s), int(e - s)) for s, e in zip(edge[::2], edge[1::2]) if e - s >= LONG]
    return found


total = 0
for name in ("ground", "basin", "coast", "plain"):
    for kind in ("sick", "well"):
        f = BASE / f"{name}_{kind}_0.png"
        if not f.exists():
            continue
        a = np.asarray(Image.open(f).convert("RGB")).astype(int)
        v, h = cuts(a), [(y, x, n) for x, y, n in cuts(a.transpose(1, 0, 2))]
        total += len(v) + len(h)
        print(f"{name}_{kind}: {len(v)} verticales, {len(h)} horizontales", "V", v[:7], "H", h[:7])
print("total", total)
