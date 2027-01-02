"""Escribe data/legal/creditos bosque.txt con los nombres que piden las licencias del arte."""
import csv
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
names = {}
for row in csv.DictReader((ROOT / "assets/source/ulpc/CREDITS.csv").open(encoding="utf8")):
    for n in row["authors"].split(","):
        names.setdefault(n.strip().lower(), n.strip())
land = {}
for f in (ROOT / "assets/source/lpc").glob("*/Credits.txt"):
    for line in f.read_text(encoding="utf8", errors="replace").splitlines():
        m = re.match(r"\s*ARTIST\(S\):\s*(.+)", line)
        for n in (m.group(1).split(",") if m else []):
            land.setdefault(n.strip().lower(), n.strip())
join = lambda d: ", ".join(sorted((v for v in d.values() if v), key=str.lower))
out = f"""Dirección, diseño y desarrollo: Diego Armando Pinta Cuasquen
Desarrollo e integración: Juan José Rueda
Proyecto de Diseño de Interfaces de Software

Monstruos, cueva, luz y efectos visuales: hechos en código por el equipo
Música, ambiente y efectos de sonido: OpenGameArt, licencia CC0
Motor: Godot 4.7.2, licencia MIT

Terreno, árboles y puente
Colección LPC Revised, licencia OGA-BY 3.0, con cambios de color y composición. Arte de {join(land)}.

Personajes
Universal LPC Spritesheet Character Generator, licencias OGA-BY 3.0 y CC-BY-SA 3.0, con ropa, color y herramientas añadidas. Arte de {join(names)}.
Las hojas de personajes de este juego se comparten con licencia CC-BY-SA 3.0.

Licencias
creativecommons.org/licenses/by-sa/3.0
static.opengameart.org/OGA-BY-3.0.txt

La lista por archivo, con enlaces, está en «Créditos de los personajes.csv», junto al juego."""
(ROOT / "data/legal/creditos bosque.txt").write_text(out + "\n", encoding="utf8", newline="\n")
print(len(names), "autores de personajes,", len(land), "de terreno")
