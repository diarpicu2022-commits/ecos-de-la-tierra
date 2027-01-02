"""Lo que empuñan los compañeros: la lanza de Bruma y el remo de Coral. Nix pelea con su llave (wrench.png)."""
from gen_living_monster import IRON, OUT, Page
WOOD = ["#2e1a12", "#4e2e1c", "#74462a", "#9c6838", "#c48a52", "#e8bc7c"]


def main():
    p = Page(40, 16, (4, 8))
    p.limb([(0, 0), (24, 0)], [1.6, 1.6], WOOD, 0, False)
    p.limb([(23, 0), (27, 0), (33, 0)], [2.4, 3.2, .8], IRON + [IRON[4]], 0, False)
    p.image().save(OUT / "spear.png")
    p = Page(40, 16, (4, 8))
    p.limb([(0, 0), (22, 0)], [1.6, 1.6], WOOD, 0, False)
    p.limb([(21, 0), (26, 0), (32, 0)], [2, 4.4, 4], WOOD, 0, False)
    p.image().save(OUT / "oar.png")


if __name__ == "__main__":
    main()
