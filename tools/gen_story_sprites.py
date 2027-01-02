"""Sprites de la historia completa: puzzles, actos, Rasgo y los ecos del Espectro.

    python tools/gen_story_sprites.py

Escribe en `assets/sprites/world/story/` y los retratos que faltaban en
`assets/sprites/portraits/tierra_viva/`. Todo píxel sale de un token `TV_*` de
`src/ui/design_tokens.gd`. Lo que responde al jugador lleva contorno claro, como
pide el catálogo (`data/world/interactables.json`).

Rasgo y sus soldados son **provisionales**: el cuerpo de un vecino de PixelLab con
el uniforme de la Compañía y la gorra hechos aquí.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "sprites" / "world" / "story"
FACES = ROOT / "assets" / "sprites" / "portraits" / "tierra_viva"
CAST = ROOT / "assets" / "sprites" / "world" / "cast"
NPC = ROOT / "assets" / "source" / "pixellab"

_TEXT = (ROOT / "src" / "ui" / "design_tokens.gd").read_text(encoding="utf8")
TOKENS = {n: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)
          for n, h in re.findall(r'const TV_(\w+) := Color\("#(\w{6})"\)', _TEXT)}
PALETTE = np.array(sorted(set(TOKENS.values())), dtype=np.int32)[:, :3]


class Pad:
    def __init__(self, w: int, h: int) -> None:
        self.a = np.zeros((h, w, 4), np.uint8)

    def rect(self, x: int, y: int, w: int, h: int, c: str) -> "Pad":
        self.a[y:y + h, x:x + w] = TOKENS[c]
        return self

    def dots(self, pts, c: str) -> "Pad":
        for x, y in pts:
            if 0 <= y < self.a.shape[0] and 0 <= x < self.a.shape[1]:
                self.a[y, x] = TOKENS[c]
        return self

    def disc(self, cx: float, cy: float, rx: float, ry: float, c: str) -> "Pad":
        h, w = self.a.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w]
        self.a[((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0] = TOKENS[c]
        return self

    def outline(self, c: str) -> "Pad":
        m = self.a[..., 3] > 0
        g = np.zeros_like(m)
        g[1:] |= m[:-1]; g[:-1] |= m[1:]; g[:, 1:] |= m[:, :-1]; g[:, :-1] |= m[:, 1:]
        self.a[g & ~m] = TOKENS[c]
        return self


LIGHT = "STONE_6"


def brush(fire: bool = False) -> Pad:
    p = Pad(16, 16)
    rng = np.random.default_rng(4)
    for i in range(12):
        x = 2 + i
        top = int(rng.integers(3, 7))
        for y in range(top, 14):
            p.dots([(x + (1 if y < top + 3 and i % 3 == 0 else 0), y)],
                   ("DRY_GRASS_5", "DRY_GRASS_3", "DRY_GRASS_4")[i % 3])
    p.rect(2, 10, 12, 1, "WOOD_1").rect(3, 13, 10, 1, "DRY_GRASS_1")
    if fire:
        for x, h in ((3, 6), (5, 9), (7, 12), (9, 10), (11, 7), (12, 5)):
            p.rect(x, 14 - h, 2, h, "FIRE_2").rect(x, 15 - h, 1, max(1, h - 3), "FIRE_4")
        p.rect(6, 9, 4, 4, "FIRE_5")
        return p.outline("FIRE_0")
    return p.outline(LIGHT)


def cleared() -> Pad:
    p = Pad(16, 16)
    p.disc(7.5, 8.5, 7, 5, "SICK_SOIL_4").disc(7.5, 8.5, 5, 3.4, "SICK_SOIL_5")
    return p.dots([(4, 7), (10, 6), (8, 10), (12, 9), (6, 11)], "SICK_SOIL_2")


def ember() -> Pad:
    p = Pad(16, 16).rect(1, 9, 14, 5, "INK_2").rect(1, 9, 14, 1, "ASH_3")
    for x, h in ((3, 6), (6, 9), (9, 7), (11, 5)):
        p.rect(x, 10 - h, 2, h, "FIRE_3").rect(x, 12 - h, 1, max(1, h - 3), "FIRE_5")
    return p.dots([(3, 12), (7, 11), (11, 12), (13, 11)], "FIRE_4").outline("INK_0")


def nest() -> Pad:
    p = Pad(16, 16).disc(7.5, 10, 6.5, 4, "WOOD_2").disc(7.5, 9, 5, 2.4, "WOOD_0")
    for x in (4, 7, 10):
        p.rect(x, 7, 2, 3, "PAPER_4").dots([(x, 9)], "PAPER_2")
    return p.dots([(1, 10), (3, 12), (8, 13), (12, 12), (14, 10)], "WOOD_4").outline("INK_0")


def rock() -> Pad:
    p = Pad(16, 16).disc(7.5, 9.5, 6, 4.5, "STONE_3").disc(6.5, 8, 4, 2.4, "STONE_4")
    return p.rect(4, 13, 8, 1, "STONE_1").outline("INK_0")


def boom(placed: bool) -> Pad:
    p = Pad(16, 16)
    if placed:
        p.rect(0, 0, 16, 16, "OIL_2")
    p.rect(1, 5, 14, 7, "GOLD_3").rect(1, 5, 14, 2, "GOLD_4").rect(1, 11, 14, 1, "GOLD_1")
    for x in (4, 10):
        p.rect(x, 5, 2, 7, "PAPER_4")
    return p if placed else p.outline(LIGHT)


def boom_slot() -> Pad:
    p = Pad(16, 16).rect(0, 0, 16, 16, "OIL_1")
    p.dots([(x, 4 + (x // 3) % 2) for x in range(2, 13)], "SHEEN_1")
    p.dots([(x, 10 + (x // 4) % 2) for x in range(4, 15)], "SHEEN_0")
    for i in range(0, 16, 4):
        p.rect(i, 0, 2, 1, "GOLD_4").rect(i, 15, 2, 1, "GOLD_4")
        p.rect(0, i, 1, 2, "GOLD_4").rect(15, i, 1, 2, "GOLD_4")
    return p


## Cada residuo se reconoce por color y por dibujo: botella, lata y hoja.
def glyph(p: Pad, kind: str, x: int, y: int) -> None:
    if kind == "plastic":
        p.rect(x + 2, y, 2, 2, "PLASTIC_3").rect(x + 1, y + 2, 4, 5, "PLASTIC_3")
    elif kind == "metal":
        p.rect(x, y + 1, 6, 5, "STONE_6").rect(x, y + 3, 6, 1, "STONE_2")
    else:
        p.rect(x + 1, y, 4, 7, "PAPER_4").rect(x + 2, y + 2, 2, 1, "PAPER_1").rect(x + 2, y + 4, 2, 1, "PAPER_1")


KIND = {"plastic": ("PLASTIC_1", "PLASTIC_0"), "metal": ("RUST_3", "RUST_1"), "paper": ("GOLD_2", "GOLD_0")}


def bale(kind: str) -> Pad:
    body, dark = KIND[kind]
    p = Pad(16, 16).rect(2, 3, 12, 11, body).rect(2, 12, 12, 2, dark)
    p.rect(2, 6, 1, 6, dark).rect(13, 6, 1, 6, dark)
    glyph(p, kind, 5, 5)
    return p.outline(LIGHT)


def bin_(kind: str) -> Pad:
    body, dark = KIND[kind]
    p = Pad(18, 26).rect(1, 8, 16, 17, body).rect(1, 22, 16, 3, dark)
    p.rect(1, 3, 16, 5, dark).rect(3, 4, 12, 3, "INK_0")
    p.rect(3, 10, 12, 10, dark)
    glyph(p, kind, 6, 11)
    return p.outline(LIGHT)


def plot(crop: str) -> Pad:
    p = Pad(16, 16).rect(0, 0, 16, 16, "DIRT_1")
    for y in (4, 9, 14):
        p.rect(1, y, 14, 1, "DIRT_0")
    if crop == "maize":
        for x in (3, 8, 13):
            p.rect(x, 2, 1, 12, "STRAW_2").dots([(x - 1, 5), (x + 1, 7), (x - 1, 9)], "STRAW_3")
            p.rect(x, 2, 1, 3, "GOLD_4")
    elif crop == "bean":
        for x in (3, 8, 12):
            for y in (4, 9, 13):
                p.rect(x - 1, y - 1, 3, 2, "SLUDGE_GRASS_6").dots([(x, y)], "CURSE_FIRE_3")
    else:
        for x, y in ((4, 5), (11, 7), (6, 12)):
            p.disc(x, y, 2.6, 2.0, "RUST_4").dots([(x, y - 2)], "SLUDGE_GRASS_6")
    p.rect(0, 0, 16, 1, "WOOD_4").rect(0, 15, 16, 1, "WOOD_4").rect(0, 0, 1, 16, "WOOD_4")
    return p.rect(15, 0, 1, 16, "WOOD_4")


def hot(cool: bool) -> Pad:
    p = Pad(16, 16)
    if cool:
        p.rect(0, 1, 16, 14, "ICE_4").rect(1, 2, 14, 11, "ICE_5")
        return p.dots([(3, 5), (7, 4), (11, 8), (5, 10), (13, 5)], "ICE_3")
    p.disc(7.5, 8, 7.4, 6.4, "INK_2").disc(7, 7, 5, 4, "STONE_1")
    return p.dots([(4, 7), (6, 9), (9, 6), (11, 8), (8, 11), (7, 5)], "FIRE_3")


def cover(on: bool) -> Pad:
    p = Pad(16, 16)
    if on:
        p.rect(0, 0, 16, 16, "PAPER_4").rect(0, 0, 16, 2, "ICE_5").rect(0, 14, 16, 2, "PAPER_2")
        p.dots([(1, 1), (14, 1), (1, 14), (14, 14)], "GOLD_3").rect(7, 2, 1, 12, "PAPER_3")
        return p
    p.rect(3, 6, 10, 7, "PAPER_4").rect(3, 11, 10, 2, "PAPER_2").rect(3, 8, 10, 1, "PAPER_3")
    return p.rect(7, 6, 2, 7, "ROOF_BLUE_3").outline(LIGHT)


def post() -> Pad:
    p = Pad(16, 22).rect(7, 9, 2, 12, "WOOD_3").rect(2, 3, 12, 8, "WOOD_4").rect(2, 10, 12, 1, "WOOD_2")
    # Flecha que da la vuelta: volver a empezar.
    p.rect(5, 5, 5, 1, "PAPER_4").rect(10, 5, 1, 3, "PAPER_4").rect(6, 8, 5, 1, "PAPER_4")
    return p.dots([(5, 8), (6, 7), (6, 9)], "PAPER_4").outline(LIGHT)


def machine(fixed: bool) -> Pad:
    p = Pad(34, 38).rect(2, 14, 30, 22, "SCREE_1").rect(2, 14, 30, 3, "SCREE_3").rect(2, 33, 30, 3, "SCREE_0")
    p.rect(6, 3, 8, 12, "RUST_2").rect(6, 3, 8, 2, "RUST_4").rect(20, 7, 9, 8, "SCREE_2")
    p.rect(6, 20, 12, 10, "INK_0").rect(8, 22, 8, 6, "PLASTIC_1")
    p.rect(21, 20, 8, 4, "GOLD_3" if fixed else "FIRE_2").rect(21, 27, 8, 2, "SCREE_4")
    return p.outline(LIGHT)


def bundle() -> Pad:
    p = Pad(12, 12).rect(2, 3, 8, 7, "ROOF_RED_3").rect(2, 8, 8, 2, "ROOF_RED_1")
    return p.rect(5, 3, 2, 7, "PAPER_4").rect(4, 2, 4, 1, "PAPER_4").outline(LIGHT)


# --- lo que se halla y las criaturas ----------------------------------------------

def seed_bag() -> Pad:
    p = Pad(16, 16).disc(7.5, 10.5, 5, 4.2, "WOOD_4").disc(6.5, 9.5, 2.6, 2, "WOOD_5")
    p.rect(5, 6, 6, 2, "WOOD_2").rect(7, 2, 1, 4, "DIRT_2")
    return p.rect(8, 1, 3, 2, "GOLD_4").rect(4, 2, 3, 2, "GOLD_3").outline(LIGHT)


def keepsake(kind: str) -> Pad:
    p = Pad(16, 16)
    if kind == "kite":
        for k in range(5):
            p.rect(7 - k, 2 + k, 2 * k + 2, 1, "ROOF_RED_3").rect(3 + k, 7 + k, 10 - 2 * k, 1, "ROOF_RED_4")
        p.rect(7, 2, 1, 10, "PAPER_4").dots([(8, 13), (9, 14), (11, 14), (12, 13)], "GOLD_4")
    elif kind == "bell":
        p.rect(6, 2, 4, 2, "WOOD_3").rect(4, 4, 8, 7, "GOLD_3").rect(3, 10, 10, 2, "GOLD_2").rect(5, 5, 2, 5, "GOLD_5")
        p.rect(7, 12, 2, 2, "RUST_2")
    elif kind == "shell":
        p.disc(7, 8, 5.4, 4.6, "FLOWER_2").disc(6, 7, 3.2, 2.6, "PAPER_4").disc(6.5, 7.5, 1.2, 1, "FLOWER_1")
        p.rect(11, 9, 3, 3, "FLOWER_1")
    elif kind == "cob":
        p.rect(6, 2, 4, 11, "GOLD_3")
        for y in range(2, 13):
            for x in range(6, 10):
                p.dots([(x, y)], ("GOLD_4", "ROOF_RED_3", "FLOWER_5", "GOLD_3")[(x * 3 + y * 2) % 4])
        p.rect(4, 8, 2, 6, "STRAW_3").rect(10, 8, 2, 6, "STRAW_2").rect(6, 13, 4, 1, "STRAW_1")
    else:
        for k in range(11):
            p.rect(2 + k, 12 - k, 3, 2, "STRAW_3").dots([(2 + k, 13 - k)], "STRAW_1")
        p.dots([(6, 9), (8, 7), (10, 5)], "INK_0")
    return p.outline(LIGHT)


## Un brote por región, en su maceta: ya está sano, así que lleva verde.
def sprout(zone: str) -> Pad:
    p = Pad(18, 26).rect(4, 17, 10, 7, "RUST_3").rect(3, 16, 12, 2, "RUST_4").rect(5, 22, 8, 2, "RUST_2")
    if zone == "ashen_forest":
        p.rect(8, 9, 2, 7, "WOOD_3").disc(8.5, 6, 6, 4.6, "LEAF_3").disc(7, 4.6, 3.4, 2.4, "LEAF_5")
    elif zone == "tar_basin":
        for x, y in ((4, 5), (7, 2), (10, 4), (13, 6)):
            p.rect(x, y, 1, 16 - y, "LEAF_4").rect(x, y, 1, 3, "WOOD_4")
    elif zone == "broken_coast":
        p.disc(8.5, 5, 6, 3.6, "LEAF_4").disc(7, 4, 3, 1.8, "LEAF_6")
        for x, y in ((5, 9), (8, 8), (11, 9)):
            p.rect(x, y, 1, 7, "ROOF_RED_3")
    elif zone == "withered_plain":
        p.rect(8, 9, 2, 7, "WOOD_3").disc(8.5, 6, 6, 4.6, "FLOWER_3").disc(7, 4.6, 3, 2, "FLOWER_4")
        p.dots([(12, 8), (4, 8), (10, 4)], "LEAF_4")
    else:
        p.rect(7, 9, 4, 7, "PUYA_0")
        for dx, dy in ((-6, 0), (-4, -4), (0, -6), (4, -4), (6, 0)):
            for k in range(1, 7):
                p.rect(round(8 + dx * k / 6), round(9 + dy * k / 6), 2, 1, "FRAILEJON_2" if k < 5 else "FRAILEJON_4")
        p.disc(8.5, 8.5, 1.8, 1.4, "FLOWER_3")
    return p.outline("INK_0")


## Criatura enferma: el daño de la región hecho bola, con ojos. Dos posturas.
CRITTER = {"ashen_forest": ("ASH_3", "ASH_5", "FIRE_4"), "tar_basin": ("OIL_2", "SHEEN_0", "SHEEN_1"),
           "broken_coast": ("PLASTIC_WATER_4", "PLASTIC_WATER_6", "PLASTIC_4"),
           "withered_plain": ("STRAW_1", "STRAW_3", "RUST_3"), "waning_peak": ("SCREE_0", "SCREE_2", "FIRE_3")}


def critter(zone: str, low: bool) -> Pad:
    body, top, spark = CRITTER[zone]
    p = Pad(20, 18)
    cy, ry, rx = (12.5, 3.6, 8.0) if low else (10.0, 6.0, 6.6)
    p.disc(9.5, cy, rx, ry, body).disc(8.5, cy - ry * 0.4, rx * 0.6, ry * 0.45, top)
    y = int(cy) - (0 if low else 1)
    p.rect(6, y, 2, 2, "PAPER_4").rect(11, y, 2, 2, "PAPER_4").dots([(7, y + 1), (12, y + 1)], "INK_0")
    p.dots([(3, 15), (15, 14), (9, int(cy - ry) + 1), (13, int(cy - ry) + 2)], spark)
    return p.outline(LIGHT)


def cursor() -> Pad:
    p = Pad(20, 20)
    for x, y, dx, dy in ((0, 0, 1, 1), (19, 0, -1, 1), (0, 19, 1, -1), (19, 19, -1, -1)):
        for k in range(5):
            p.dots([(x + dx * k, y), (x, y + dy * k)], "UI_6")
            p.dots([(x + dx * k, y + dy), (x + dx, y + dy * k)], "INK_0") if k > 0 else None
    return p


def ice_trap(a: np.ndarray) -> np.ndarray:
    """Alguien con el hielo del glaciar hasta la cintura."""
    h, w = a.shape[:2]
    out = np.zeros((h, w + 12, 4), np.uint8)
    out[:, 6:6 + w] = a
    p = Pad(1, 1)
    p.a = out
    for x, top, c in ((0, 14, "ICE_3"), (6, 18, "ICE_4"), (13, 12, "ICE_3"), (21, 17, "ICE_4"), (28, 13, "ICE_3"), (34, 16, "ICE_4")):
        if x + 7 <= out.shape[1]:
            p.rect(x, h - top, 7, top, c).rect(x, h - top, 2, top, "ICE_5").rect(x + 6, h - top, 1, top, "ICE_2")
    return p.a


# --- personas ------------------------------------------------------------------

def near(rgb: np.ndarray) -> np.ndarray:
    d = ((rgb[:, None, :].astype(np.int32) - PALETTE[None]) ** 2).sum(-1)
    return PALETTE[d.argmin(1)].astype(np.uint8)


def person(source: str) -> np.ndarray:
    a = np.array(Image.open(NPC / source / "south.png").convert("RGBA"))
    ys, xs = np.where(a[..., 3] > 127)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
    m = a[..., 3] > 127
    a[~m] = 0
    a[m, :3] = near(a[m][:, :3])
    a[m, 3] = 255
    return a


def uniform(ramp: list[str], band: str) -> np.ndarray:
    """El hábito de Julián pasa a uniforme: se cambia su rampa parda por `ramp`
    según la luz de cada píxel, y se le pone la gorra de la Compañía."""
    a = person("npc/julian")
    h, w = a.shape[:2]
    lum = a[..., :3].astype(float) @ np.array([0.3, 0.59, 0.11])
    face = np.zeros((h, w), bool)
    face[: int(h * 0.42)] = True
    for y in range(h):
        for x in range(w):
            if a[y, x, 3] == 0 or face[y, x]:
                continue
            r, g, b = (int(v) for v in a[y, x, :3])
            if r > 170 and r > b + 40:      # manos
                continue
            k = min(len(ramp) - 1, int(lum[y, x] / 150 * len(ramp)))
            a[y, x] = TOKENS[ramp[k]]
    p = Pad(1, 1)
    p.a = a
    cx = w // 2
    p.rect(cx - 8, 1, 16, 5, ramp[1]).rect(cx - 7, 0, 14, 2, ramp[2]).rect(cx - 8, 5, 16, 2, band)
    p.rect(cx - 9, 7, 18, 1, "INK_0").rect(cx - 1, 2, 2, 2, "GOLD_4")
    # Charreteras y cinto.
    y = int(h * 0.44)
    p.rect(cx - 9, y, 4, 2, "GOLD_3").rect(cx + 5, y, 4, 2, "GOLD_3")
    return np.where(a[..., 3:] > 0, a, 0).astype(np.uint8)


def portrait(a: np.ndarray) -> np.ndarray:
    out = np.zeros((44, 40, 4), np.uint8)
    w = min(40, a.shape[1])
    x0 = (a.shape[1] - w) // 2
    piece = a[:44, x0:x0 + w]
    out[:piece.shape[0], (40 - w) // 2:(40 - w) // 2 + w] = piece
    return out


def half(path: Path) -> np.ndarray:
    """El eco del Espectro: la mitad de tamaño, un píxel de cada bloque de 2 × 2
    elegido por mayoría, y llevado a su token."""
    a = np.array(Image.open(path).convert("RGBA"))
    h, w = a.shape[0] // 2 * 2, a.shape[1] // 2 * 2
    out = np.zeros((h // 2, w // 2, 4), np.uint8)
    for y in range(0, h, 2):
        for x in range(0, w, 2):
            block = a[y:y + 2, x:x + 2].reshape(4, 4)
            solid = block[block[:, 3] > 127]
            if len(solid) < 2:
                continue
            c, n = np.unique(solid[:, :3], axis=0, return_counts=True)
            out[y // 2, x // 2, :3] = c[n.argmax()]
            out[y // 2, x // 2, 3] = 255
    m = out[..., 3] > 0
    out[m, :3] = near(out[m][:, :3])
    return out


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    art: dict[str, np.ndarray] = {k: v.a for k, v in {
        "brush": brush(), "brush_fire": brush(True), "cleared": cleared(), "ember": ember(), "nest": nest(),
        "rock": rock(), "boom": boom(False), "boom_set": boom(True), "boom_slot": boom_slot(),
        "plot_maize": plot("maize"), "plot_bean": plot("bean"), "plot_squash": plot("squash"),
        "hot": hot(False), "cool": hot(True), "cover_off": cover(False), "cover_on": cover(True),
        "post": post(), "machine": machine(False), "machine_fixed": machine(True), "bundle": bundle(),
        "cursor": cursor(),
        "seed_bag": seed_bag(), **{k: keepsake(k) for k in ("kite", "bell", "shell", "cob", "flute")},
        **{f"sprout_{z}": sprout(z) for z in CRITTER},
        **{f"critter_{z}_{i}": critter(z, bool(i)) for z in CRITTER for i in (0, 1)},
        **{f"bale_{k}": bale(k) for k in KIND}, **{f"bin_{k}": bin_(k) for k in KIND}}.items()}
    rasgo = uniform(["INK_0", "UI_1", "UI_2", "STONE_3"], "FIRE_2")
    soldier = uniform(["INK_0", "RUST_0", "RUST_1", "RUST_2"], "GOLD_2")
    art["rasgo"] = rasgo
    art["soldier"] = soldier
    art["rasgo_ice"] = ice_trap(rasgo)
    art["rasgo_civil"] = person("npc/julian")
    art["specter_echo"] = half(CAST / "monster_withered_plain_sick.png")
    for name, a in art.items():
        Image.fromarray(a, "RGBA").save(OUT / f"{name}.png")
    faces = {"rasgo": rasgo, "soldado": soldier, "rosa": person("npc/rosa"), "aurelio": person("npc/aurelio"),
             "tito": person("npc/tito"), "julian": person("npc/julian"), "pescadora": person("npc_var/pescadora"),
             "gemela": person("npc_var/pescadora"),
             "petrolero": person("npc_var/petrolero"), "nino_costa": person("npc_var/nino_costa"),
             "campesina": person("npc_var/campesina"), "nina_llanura": person("npc_var/nina_llanura"),
             "abuela_paramo": person("npc_var/abuela_paramo")}
    for name, a in faces.items():
        Image.fromarray(portrait(a), "RGBA").save(FACES / f"{name}.png")
    colors = {tuple(c) for a in list(art.values()) + list(faces.values()) for c in a[a[..., 3] > 0][:, :3].tolist()}
    stray = colors - {tuple(c) for c in PALETTE.tolist()}
    print(f"  {len(art)} sprites y {len(faces)} retratos; {len(stray)} colores fuera de los tokens")
    return 1 if stray else 0


if __name__ == "__main__":
    sys.exit(main())
