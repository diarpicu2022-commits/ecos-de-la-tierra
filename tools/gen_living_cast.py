"""Reparto animado: compone a cada personaje por capas, con cuadros dibujados a mano.

Fuente: assets/source/ulpc (Universal LPC Spritesheet, créditos en CREDITS.csv).
La ruana, el abrigo y la ropa de Tito se dibujan aquí sobre cada cuadro y siguen al cuerpo.
Escribe assets/world/living/cast_<nombre>.png y data/world/living_cast.json.
"""
import json
import math
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/source/ulpc"
OUT = ROOT / "assets/world/living"
CLIPS = ["idle", "walk", "run", "combat_idle", "slash", "backslash", "halfslash", "jump", "hurt", "climb", "emote", "sit"]
FIGHT = ("slash", "backslash", "halfslash")
COLS = 13
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
LIGHT = ["#271920", "#99423c", "#cc8665", "#e4a47c", "#f9d5ba", "#faece7"]
SKINS = {"light": LIGHT, "bronze": ["#1a1213", "#442725", "#644133", "#7f4c31", "#ae6b3f", "#d38b59"],
         "olive": ["#271920", "#442725", "#7f4c31", "#ae6b3f", "#d38b59", "#e4a47c"]}
HAIR = ["#260d14", "#6a1108", "#a42600", "#bf4000", "#e55600", "#ff8a00"]
WHITE = ["#281820", "#4d4a5d", "#958080", "#c4b59f", "#e5e6c7", "#ffffff"]
BROWN = ["#1d131e", "#411e05", "#4b2b13", "#62351c", "#744b30", "#996b4a"]
INK = ["#3a313a", "#4b444c", "#302732", "#5e5252"]
RED = ["#3a1022", "#6e1a2c", "#a02a34", "#cf4038", "#ec6a4a", "#ffa070"]
PURPLE = ["#24102c", "#54205c", "#782c80", "#9a3ea0", "#bc60bc", "#e090d4"]
TEAL = ["#12303a", "#1c5560", "#2b8a86", "#4fc0a8"]
WOOL = ["#2c2830", "#6c6468", "#98908c", "#bcb4a8", "#dcd4c4", "#f8f4e8"]
FIELD = ["#1c2a2c", "#34504c", "#4c7060", "#6c9474", "#94b888", "#c4dcac"]
RUANA = ["#3a1426", "#8c2c3a", "#c4482e", "#e06a2c", "#f29a3c", "#ffc65a"]
COAT = ["#12101e", "#1d1d36", "#292b4c", "#363c66", "#475082", "#d8a040"]
BLACK = ["#0e0b12", "#1d1620", "#2f2430", "#443540", "#5d4a50", "#80686a"]


CURLS = ["#140a10", "#2c1814", "#48281c", "#643a26", "#845034", "#a87048"]
GREY = ["#1e1a22", "#3c3640", "#5e5860", "#827c80", "#a8a2a0", "#cec8c0"]
SLICK = ["#3a2010", "#8a5210", "#c88414", "#eab020", "#ffd23c", "#fff0a0"]


def ramp(a, b):
    return {rgb(x): rgb(y) for x, y in zip(a, b)}


def skin(n):
    m = ramp(LIGHT, SKINS[n])
    m.update({rgb("#57cee4"): rgb("#7e4e20"), rgb("#2a3c49"): rgb("#232017")})
    return m


WHO = {
    "ilan": {"skin": "bronze", "staff": True, "cloak": "ruana", "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "band"], "layers": {
        "body": ("body/bodies/male", skin("bronze")), "head": ("head/heads/human/male", skin("bronze")),
        "hair": ("hair/messy2/adult", ramp(HAIR, BLACK)),
        "band": ("hat/headband/tied/adult", ramp(WHITE, ["#12222c", "#12303a", "#1c5560", "#2b8a86", "#4fc0a8", "#9be8cc"])),
        "legs": ("legs/pants/male", ramp(WHITE, ["#141c28", "#1b2a38", "#26404e", "#33586a", "#467484", "#6b98a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#1d0f0e", "#3e2613", "#62351c", "#744b30", "#996b4a", "#c49a6c"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, ["#281820", "#6b5a66", "#958080", "#c4b59f", "#e5e6c7", "#ffffff"]))}},
    "bruma": {"skin": "light", "under": ["tail", "body", "legs", "feet", "shirt"], "over": ["head", "hair", "scarf", "hat"], "shift": {"scarf": 3, "hat": -2}, "layers": {
        "body": ("body/bodies/female", skin("light")), "head": ("head/heads/human/female", skin("light")),
        "tail": ("hair/braid/adult/bg", ramp(HAIR, ["#1d0f14", "#3a1a20", "#5a2a28", "#743a30", "#94503a", "#b87450"])),
        "hair": ("hair/parted/adult", ramp(HAIR, ["#1d0f14", "#3a1a20", "#5a2a28", "#743a30", "#94503a", "#b87450"])),
        "hat": ("hat/pirate/cavalier/adult", ramp(BROWN, ["#1a1c14", "#2c3018", "#3d4420", "#56602a", "#707c38", "#98a050"])),
        "scarf": ("neck/scarf", ramp(WHITE, RED)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/basic/thin", ramp(WHITE, ["#200e0e", "#4a1c18", "#6e2c20", "#8c402a", "#ac5a38", "#cc805a"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, ["#1a1c14", "#343a20", "#4c5528", "#66723a", "#84904c", "#a8b06a"]))}},
    "rasgo": {"skin": "olive", "cloak": "coat", "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "beard", "hat"], "shift": {"hat": -4}, "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male", skin("olive")),
        "hair": ("hair/plain/adult", ramp(HAIR, BLACK)), "beard": ("beards/beard/trimmed", ramp(HAIR, BLACK)),
        "hat": ("hat/formal/bowler/adult", ramp(INK, ["#2a2c4e", "#3c4270", "#1d1d36", "#d8a040"])),
        "legs": ("legs/pants/male", ramp(WHITE, COAT[:5] + ["#5a64a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, COAT[:5] + ["#5a64a0"]))}},
    "talador": {"skin": "light", "grip": True, "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "beard", "hat"], "shift": {"hat": -3}, "layers": {
        "body": ("body/bodies/male", skin("light")), "head": ("head/heads/human/male", skin("light")),
        "hair": ("hair/plain/adult", ramp(HAIR, ["#260f10", "#4a201a", "#6e3222", "#8c4628", "#a85c34", "#c87c48"])),
        "beard": ("beards/beard/trimmed", ramp(HAIR, ["#260f10", "#4a201a", "#6e3222", "#8c4628", "#a85c34", "#c87c48"])),
        "hat": ("hat/helmet/kettle/adult", ramp(["#411e05", "#4b2b13", "#62351c", "#744b30"], ["#1d1d36", "#292b4c", "#363c66", "#475082"])),
        "legs": ("legs/pants/male", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, COAT[:5] + ["#5a64a0"]))}},
    "soldado": {"skin": "olive", "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "band"], "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male", skin("olive")),
        "hair": ("hair/messy2/adult", ramp(HAIR, ["#260f10", "#4a201a", "#6e3222", "#8c4628", "#a85c34", "#c87c48"])),
        "band": ("hat/headband/tied/adult", ramp(WHITE, ["#3a2e36", "#8a7a78", "#b8aaa0", "#d8ccb8", "#eee6d0", "#ffffff"])),
        "legs": ("legs/pants/male", ramp(WHITE, COAT[:5] + ["#5a64a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, COAT[:5] + ["#5a64a0"]))}},
    "coral": {"skin": "bronze", "cloak": "slicker", "under": ["puffs", "body", "legs", "feet", "shirt"], "over": ["head", "hair", "cap"], "shift": {"cap": 0}, "layers": {
        "puffs": ("hair/bunches/adult/bg", ramp(HAIR, CURLS)),
        "body": ("body/bodies/female", skin("bronze")), "head": ("head/heads/human/female", skin("bronze")),
        "hair": ("hair/bunches/adult/fg", ramp(HAIR, CURLS)),
        "cap": ("hat/cloth/leather_cap/adult", ramp(["#1d131e", "#380510", "#411e05", "#4b2b13", "#62351c", "#744b30", "#996b4a", "#691503", "#b14e45"],
                                                       ["#14202e", "#1c3450", "#284870", "#a8b8c0", "#d0dcdc", "#eef4f0", "#ffffff", "#2f7a3c", "#8cc653"])),
        "legs": ("legs/shorts/shorts/thin", ramp(WHITE, ["#101828", "#1c3050", "#284870", "#35608e", "#4a7cab", "#70a0c8"])),
        "feet": ("feet/boots/rimmed/thin", ramp(WHITE, ["#1c1012", "#5a1c1c", "#8c2c28", "#c04434", "#e06a48", "#ffa070"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, SLICK))}},
    "capataz": {"skin": "olive", "under": ["body", "legs", "feet", "shirt", "overalls"], "over": ["head", "hair", "beard", "hat"], "shift": {"hat": -4}, "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male_elderly", skin("olive")),
        "hair": ("hair/plain/adult", ramp(HAIR, GREY)), "beard": ("beards/beard/trimmed", ramp(HAIR, GREY)),
        "hat": ("hat/formal/bowler/adult", ramp(INK, ["#5a4030", "#7c5c40", "#2e2018", "#a87c50"])),
        "legs": ("legs/pants/male", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, ["#2a1418", "#5a2824", "#84402e", "#a85a3c", "#c87850", "#e09a70"])),
        "overalls": ("torso/aprons/overalls/male", ramp(WHITE, ["#1c1a1c", "#332c2c", "#4a403a", "#645648", "#80705a", "#a08e70"]))}},
    "operario": {"skin": "bronze", "grip": True, "under": ["body", "legs", "feet", "shirt", "overalls"], "over": ["head", "hat"], "shift": {"hat": -3}, "layers": {
        "body": ("body/bodies/male", skin("bronze")), "head": ("head/heads/human/male", skin("bronze")),
        "hat": ("hat/helmet/kettle/adult", ramp(["#411e05", "#4b2b13", "#62351c", "#744b30"], ["#8a5210", "#c88414", "#eab020", "#ffdc60"])),
        "legs": ("legs/pants/male", ramp(WHITE, COAT[:5] + ["#5a64a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, ["#2a1a24", "#5c4c58", "#84707a", "#a8949a", "#ccbcb8", "#ece0d4"])),
        "overalls": ("torso/aprons/overalls/male", ramp(WHITE, COAT[:5] + ["#5a64a0"]))}},
    "nix": {"skin": "light", "gloves": True, "pack": True, "under": ["body", "legs", "feet", "shirt", "overalls"], "over": ["head", "hair", "cap", "goggles"], "shift": {"goggles": -7}, "layers": {
        "body": ("body/bodies/teen", skin("light")), "head": ("head/heads/human/female", skin("light")),
        "hair": ("hair/pixie/adult", ramp(HAIR, ["#2a2630", "#6c6878", "#a4a0ac", "#d0ccd0", "#eeeae6", "#ffffff"])),
        "cap": ("hat/cloth/bandana/adult", ramp(WHITE, ["#14101c", "#2a2434", "#3e3648", "#564c60", "#74687c", "#9a8ea0"])),
        "goggles": ("facial/glasses/round/adult", ramp(["#ffffff", "#dbdbdb", "#c39753", "#744b30", "#2b1c1d"], ["#c8f8f0", "#4aa8d0", "#ffb050", "#c86424", "#4a1a10"])),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#101828", "#24364c", "#38546c", "#4c7088", "#6890a4", "#90b4c0"])),
        "feet": ("feet/boots/basic/thin", ramp(WHITE, ["#200e0e", "#4a1c18", "#6e3420", "#8c4c2a", "#ac6a38", "#cc8c5a"])),
        "shirt": ("torso/clothes/shortsleeve/tshirt/teen", ramp(WHITE, WHITE)),
        "overalls": ("torso/aprons/overalls/teen", ramp(WHITE, ["#101828", "#24364c", "#38546c", "#4c7088", "#6890a4", "#90b4c0"]))}},
    "gemela": {"skin": "bronze", "under": ["tail", "body", "legs", "feet", "shirt"], "over": ["head", "hair"], "layers": {
        "tail": ("hair/long_tied/adult/bg", ramp(HAIR, BLACK)),
        "body": ("body/bodies/female", skin("bronze")), "head": ("head/heads/human/female", skin("bronze")),
        "hair": ("hair/long_tied/adult/fg", ramp(HAIR, BLACK)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/rimmed/thin", ramp(WHITE, SLICK)),
        "shirt": ("torso/clothes/shortsleeve/tshirt/female", ramp(WHITE, ["#2a1030", "#5a1f4c", "#8c2f5c", "#c04a6c", "#e47888", "#ffb0ac"]))}},
    "vigilante": {"skin": "olive", "grip": True, "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "cap"], "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male", skin("olive")),
        "hair": ("hair/plain/adult", ramp(HAIR, BLACK)),
        "cap": ("hat/cloth/bandana/adult", ramp(WHITE, ["#4a1a10", "#8c3a18", "#c45a20", "#ec7a2c", "#ffa04c", "#ffd08c"])),
        "legs": ("legs/pants/male", ramp(WHITE, COAT[:5] + ["#5a64a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, ["#1c2030", "#3c4460", "#5c6684", "#7c88a4", "#a0acc0", "#ccd4dc"]))}},
    "suri": {"skin": "bronze", "cloak": "suri", "straw": (["#4a2410", "#8a5418", "#c08428", "#e4b048", "#f8d474", "#fff0ac"], "#cf4038"), "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "tail"], "layers": {
        "body": ("body/bodies/female", skin("bronze")), "head": ("head/heads/human/female", skin("bronze")),
        "tail": ("hair/braid/adult/fg", ramp(HAIR, BLACK)), "hair": ("hair/parted/adult", ramp(HAIR, BLACK)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#0e2228", "#163840", "#1c5560", "#2b7078", "#3f8c90", "#64b0ac"])),
        "feet": ("feet/boots/basic/thin", ramp(WHITE, ["#200e0e", "#4a1c18", "#6e3420", "#8c4c2a", "#ac6a38", "#cc8c5a"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, ["#2a1a24", "#6c5c60", "#988884", "#c8b8a8", "#ece0cc", "#ffffff"]))}},
    "campesina": {"skin": "olive", "straw": (["#3a2418", "#745030", "#a07c4c", "#c8a468", "#e4c88c", "#fcecbc"], "#2b8a86"), "under": ["body", "legs", "feet", "shirt", "overalls"], "over": ["head", "hair"], "layers": {
        "body": ("body/bodies/female", skin("olive")), "head": ("head/heads/human/female_elderly", skin("olive")),
        "hair": ("hair/bob/adult", ramp(HAIR, GREY)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/rimmed/thin", ramp(WHITE, ["#141c28", "#1b2a38", "#26404e", "#33586a", "#467484", "#6b98a0"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, ["#3a1a14", "#8a3a24", "#b85a34", "#dc7c48", "#f4a468", "#ffcc98"])),
        "overalls": ("torso/aprons/overalls/female", ramp(WHITE, ["#1c1a1c", "#3a4438", "#54624a", "#70805c", "#909e74", "#b8c498"]))}},
    "fumigador": {"skin": "olive", "grip": True, "spray": True, "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hood", "goggles"], "shift": {"goggles": 0}, "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male", skin("olive")),
        "goggles": ("facial/glasses/round/adult", ramp(["#ffffff", "#dbdbdb", "#c39753", "#744b30", "#2b1c1d"], ["#fff0c0", "#ec7029", "#4d4a5d", "#34323f", "#1d131e"])),
        "hood": ("hat/cloth/hood/adult", ramp(WHITE, SLICK)),
        "legs": ("legs/pants/male", ramp(WHITE, SLICK)),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, SLICK))}},
    "abuela_paramo": {"skin": "bronze", "cloak": "wool", "straw": (["#1c1620", "#342a34", "#4c3e48", "#645460", "#80707a", "#a4949c"], "#c0443c"), "under": ["tail", "body", "legs", "feet", "shirt"], "over": ["head", "hair"], "layers": {
        "body": ("body/bodies/female", skin("bronze")), "head": ("head/heads/human/female_elderly", skin("bronze")),
        "tail": ("hair/braid/adult/bg", ramp(HAIR, GREY)), "hair": ("hair/parted/adult", ramp(HAIR, GREY)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/basic/thin", ramp(WHITE, ["#200e0e", "#4a1c18", "#6e2c20", "#8c402a", "#ac5a38", "#cc805a"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, ["#3a1024", "#6e1a34", "#9a2c48", "#c04460", "#e0687c", "#f8a4a8"]))}},
    "calderero": {"skin": "olive", "grip": True, "under": ["body", "legs", "feet", "shirt", "overalls"], "over": ["head", "hair", "hood", "goggles"], "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male", skin("olive")),
        "goggles": ("facial/glasses/round/adult", ramp(["#ffffff", "#dbdbdb", "#c39753", "#744b30", "#2b1c1d"], ["#fff0c0", "#ec7029", "#4d4a5d", "#34323f", "#1d131e"])),
        "hair": ("hair/plain/adult", ramp(HAIR, BLACK)),
        "hood": ("hat/cloth/bandana/adult", ramp(WHITE, ["#1c2030", "#2c3c5c", "#40587c", "#5c7c9c", "#84a4bc", "#b8d0dc"])),
        "legs": ("legs/pants/male", ramp(WHITE, COAT[:5] + ["#5a64a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "overalls": ("torso/aprons/overalls/male", ramp(WHITE, ["#2a1410", "#5a2c1c", "#804428", "#a05c34", "#c07c4c", "#e0a474"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, ["#1c2030", "#3c4460", "#5c6684", "#7c88a4", "#a0acc0", "#ccd4dc"]))}},
    "nina_llanura": {"skin": "bronze", "child": True, "clothes": (["#3a1018", "#7c2430", "#b03c40", "#d85c50", "#f08468", "#ffb494"], ["#141c28", "#1b2a38", "#26404e", "#33586a", "#467484", "#6b98a0"]), "under": ["body"], "over": ["head", "hair"], "layers": {
        "body": ("body/bodies/child", skin("bronze")), "head": ("head/heads/human/child", skin("bronze")),
        "hair": ("hair/pigtails/adult", ramp(HAIR, BLACK))}},
    "nino_costa": {"skin": "bronze", "child": True, "clothes": (["#12303a", "#1c5560", "#2b8a86", "#4fc0a8", "#7cdcc4", "#b8f4e0"], ["#3a1022", "#6e1a2c", "#a02a34", "#cf4038", "#ec6a4a", "#ffa070"]), "under": ["body"], "over": ["head", "hair"], "layers": {
        "body": ("body/bodies/child", skin("bronze")), "head": ("head/heads/human/child", skin("bronze")),
        "hair": ("hair/curly_short/adult", ramp(HAIR, CURLS))}},
    "yara": {"skin": "bronze", "cloak": "field", "under": ["tail", "body", "legs", "feet", "shirt"], "over": ["head", "hair", "band"], "layers": {
        "body": ("body/bodies/female", skin("bronze")), "head": ("head/heads/human/female_elderly", skin("bronze")),
        "tail": ("hair/braid/adult/bg", ramp(HAIR, ["#4a4454", "#8c8494", "#b8b0b8", "#d8d2d4", "#f0ecea", "#ffffff"])), "hair": ("hair/parted/adult", ramp(HAIR, ["#4a4454", "#8c8494", "#b8b0b8", "#d8d2d4", "#f0ecea", "#ffffff"])),
        "band": ("hat/headband/tied/adult", ramp(WHITE, RED)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#2a1430", "#4a2450", "#683470", "#88488c", "#a868a8", "#c890c4"])),
        "feet": ("feet/boots/basic/thin", ramp(WHITE, ["#200e0e", "#4a1c18", "#6e2c20", "#8c402a", "#ac5a38", "#cc805a"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, WHITE))}},
    "aurelio": {"skin": "olive", "straw": (["#4a3a20", "#8c7444", "#c0a468", "#e4cc90", "#f8e8bc", "#ffffff"], "#1d1620"), "cloak": "wool", "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair", "beard"], "layers": {
        "body": ("body/bodies/male", skin("olive")), "head": ("head/heads/human/male_elderly", skin("olive")),
        "hair": ("hair/plain/adult", ramp(HAIR, GREY)), "beard": ("beards/beard/trimmed", ramp(HAIR, GREY)),
        "legs": ("legs/pants/male", ramp(WHITE, ["#1c1418", "#33262a", "#4a3834", "#614a40", "#7c6050", "#9a7c64"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#1d0f0e", "#3e2613", "#62351c", "#744b30", "#996b4a", "#c49a6c"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, ["#14304c", "#205c88", "#3480b0", "#54a4cc", "#8cccdf", "#d0f0f4"]))}},
    "rosa": {"skin": "olive", "under": ["body", "legs", "feet", "shirt", "overalls"], "over": ["head", "hair", "cap"], "layers": {
        "body": ("body/bodies/female", skin("olive")), "head": ("head/heads/human/female", skin("olive")),
        "hair": ("hair/bob/adult", ramp(HAIR, CURLS)), "cap": ("hat/cloth/bandana/adult", ramp(WHITE, WHITE)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#2a1430", "#4a2450", "#683470", "#88488c", "#a868a8", "#c890c4"])),
        "feet": ("feet/boots/basic/thin", ramp(WHITE, ["#200e0e", "#4a1c18", "#6e3420", "#8c4c2a", "#ac6a38", "#cc8c5a"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/female", ramp(WHITE, ["#4a1424", "#8c2c48", "#c04868", "#e07088", "#f8a0ac", "#ffd0d4"])),
        "overalls": ("torso/aprons/overalls/female", ramp(WHITE, WHITE))}},
    "julian": {"skin": "bronze", "cloak": "ruana", "under": ["body", "legs", "feet", "shirt"], "over": ["head", "hair"], "layers": {
        "body": ("body/bodies/male", skin("bronze")), "head": ("head/heads/human/male_elderly", skin("bronze")),
        "hair": ("hair/plain/adult", ramp(HAIR, ["#4a4454", "#8c8494", "#b8b0b8", "#d8d2d4", "#f0ecea", "#ffffff"])),
        "legs": ("legs/pants/male", ramp(WHITE, COAT[:5] + ["#5a64a0"])),
        "feet": ("feet/boots/basic/male", ramp(WHITE, ["#0e0b12", "#1d1620", "#2a2028", "#3a2e36", "#50424a", "#786870"])),
        "shirt": ("torso/clothes/longsleeve/longsleeve/male", ramp(WHITE, WHITE))}},
    "pescadora": {"skin": "bronze", "under": ["tail", "body", "legs", "feet", "shirt"], "over": ["head", "hair"], "layers": {
        "tail": ("hair/long_tied/adult/bg", ramp(HAIR, BLACK)),
        "body": ("body/bodies/female", skin("bronze")), "head": ("head/heads/human/female", skin("bronze")),
        "hair": ("hair/long_tied/adult/fg", ramp(HAIR, BLACK)),
        "legs": ("legs/pants/thin", ramp(WHITE, ["#101828", "#24364c", "#38546c", "#4c7088", "#6890a4", "#90b4c0"])),
        "feet": ("feet/boots/rimmed/thin", ramp(WHITE, SLICK)),
        "shirt": ("torso/clothes/shortsleeve/tshirt/female", ramp(WHITE, ["#12303a", "#1c5560", "#2b8a86", "#4fc0a8", "#7cdcc4", "#b8f4e0"]))}},
    "tito": {"skin": "olive", "child": True, "under": ["body"], "over": ["head", "hair"], "layers": {
        "body": ("body/bodies/child", skin("olive")), "head": ("head/heads/human/child", skin("olive")),
        "hair": ("hair/plain/adult", ramp(HAIR, BLACK))}},
}


def layer(path, clip, colors):
    f = SRC / "spritesheets" / path / f"{clip}.png"
    if not f.exists():
        return None
    im = Image.open(f).convert("RGBA")
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            q = px[x, y]
            if q[3] and q[:3] in colors:
                px[x, y] = (*colors[q[:3]], q[3])
    return im


def cloak(frame, kind, cx, top, face, lag, sway, back, tall):
    """Tela sobre los hombros: se abre abajo, se retrasa al andar y ondea."""
    d = ImageDraw.Draw(frame)
    pal, side, ahead = {"ruana": RUANA, "coat": COAT, "slicker": SLICK, "suri": PURPLE, "wool": WOOL, "field": FIELD}[kind], face in (1, 3), -1 if face == 1 else 1
    rows = []
    for i in range(tall):
        t = i / (tall - 1)
        wide = (3.4 + 5.2 * t ** .75) if side else (4 + 8.2 * t ** .62)
        off = lag * t * 1.2 + sway * 1.4 * t * t - (ahead * back * t * t if side else 0)
        rows.append((round(cx - wide + off), round(cx + wide + off), top - 1 + i))
    for x0, x1, y in rows:
        d.line((x0 - 1, y, x1 + 1, y), fill=rgb(pal[0]))
    for i, (x0, x1, y) in enumerate(rows[1:], 1):
        w = max(1, x1 - x0)
        for x in range(x0, x1 + 1):
            u = (x - x0) / w
            shade = 4 if u < .16 else 3 if u < .55 else 1 if u > .86 else 2
            color, v = pal[shade], int(u * 8 + .5)
            if kind == "ruana":
                if v in (2, 6):
                    color = pal[5] if shade >= 3 else pal[4]
                if v == 4 and not side:
                    color = TEAL[2] if shade >= 3 else TEAL[1]
                if i == tall - 4:
                    color = TEAL[2] if u < .6 else TEAL[1]
                if i == tall - 1:
                    color = pal[1] if x % 2 else pal[0]
            elif kind == "wool":
                # Lana cruda con una franja ancha oscura.
                if tall - 8 <= i <= tall - 5:
                    color = "#7c2c3c" if shade > 1 else "#54202c"
                if i in (tall - 9, tall - 4):
                    color = "#3c3440"
                if i == tall - 1:
                    color = pal[4] if x % 2 else pal[1]
                if v == 4 and face == 2 and i < tall - 9:
                    color = pal[1]
            elif kind == "suri":
                # Franjas tejidas de lado a lado, con rombos.
                if i in (4, 5):
                    color = "#f29a3c" if (v + i) % 2 else "#4fc0a8"
                if i in (9, 11):
                    color = "#f29a3c" if shade > 1 else "#c4602e"
                if i == 10:
                    color = "#fff0c0" if x % 3 == 0 else "#4fc0a8"
                if i == tall - 1:
                    color = "#f29a3c" if x % 2 else pal[0]
            elif kind == "slicker":
                # Abierto por delante: se ve la camiseta de rayas.
                if face == 2 and .34 < u < .66:
                    color = "#f4f4ec" if (y // 2) % 2 else "#3f75be"
                elif i == tall - 1 or face == 2 and (.28 < u <= .34 or .66 <= u < .72):
                    color = pal[1]
                elif face == 0 and i == tall // 2:
                    color = "#f4f4ec"
            else:
                if i <= 2 and (u < .28 or u > .72):
                    color = pal[5]
                if face == 2 and v == 4:
                    color = pal[5] if i % 4 == 2 else pal[0]
                if i == tall - 1:
                    color = pal[1]
            d.point((x, y), fill=rgb(color))
    if face:
        d.line((round(cx) - 2, top, round(cx) + 2, top), fill=rgb(pal[0]))


def back_staff(frame, x0, y0, ang, a, b):
    d = ImageDraw.Draw(frame)
    pts = [(round(x0 + math.cos(ang) * t / 2), round(y0 + math.sin(ang) * t / 2), t / 2) for t in range(a * 2, b * 2 + 1)]
    for x, y, _ in pts:
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill="#2b1c1d")
    for x, y, t in pts:
        d.point((x, y), fill="#ffe08a" if t > b - 4 else "#8f5030" if int(t) % 6 == 0 else "#d7bd76")


def straw_hat(frame, box, face, pal, band):
    """Sombrero de paja de ala ancha, puesto sobre la cabeza de cada cuadro."""
    d = ImageDraw.Draw(frame)
    cx, y = round((box[0] + box[2] - 1) / 2), box[1] + 8
    side = {1: -1, 3: 1}.get(face, 0)
    wide = 14 if side else 15
    for r, c in ((0, 0), (1, 1)):
        d.ellipse((cx - wide + r, y - 5 + r, cx + wide - r, y + 4 - r), fill=pal[c])
    d.ellipse((cx - wide + 1, y - 4, cx + wide - 1, y + 1), fill=pal[3])
    d.arc((cx - wide + 1, y - 4, cx + wide - 1, y + 1), 150, 290, fill=pal[5])
    d.arc((cx - wide + 4, y - 3, cx + wide - 4, y), 0, 150, fill=pal[2])
    x0, x1 = cx - 8 - side, cx + 8 - side
    d.rounded_rectangle((x0, y - 12, x1, y - 1), 4, fill=pal[3], outline=pal[0])
    d.rectangle((x0 + 2, y - 10, x0 + 5, y - 4), fill=pal[4])
    d.line((x0 + 3, y - 11, x0 + 7, y - 11), fill=pal[5])
    d.rectangle((x1 - 3, y - 10, x1 - 1, y - 4), fill=pal[2])
    d.line((cx - 2, y - 12, cx + 2, y - 12), fill=pal[1])
    d.rectangle((x0 + 1, y - 4, x1 - 1, y - 2), fill=band)
    d.line((x1 - 3, y - 4, x1 - 1, y - 4), fill=pal[0])


def respirator(frame, box, face):
    d = ImageDraw.Draw(frame)
    x, y = round((box[0] + box[2] - 1) / 2) + {1: -5, 3: 5}.get(face, 0), box[3] - 6
    d.rounded_rectangle((x - 4, y - 2, x + 4, y + 3), 2, fill="#726b7e", outline="#1d131e")
    for s in (-1, 1) if face == 2 else (0,):
        d.rectangle((x + s * 3 - 1, y, x + s * 3 + 1, y + 2), fill="#cf4038")


def tank_pack(frame, cx, top, half):
    """Fumigadora de espalda: tanque blanco con tapa y manguera."""
    d, x, y = ImageDraw.Draw(frame), round(cx), top + 1
    d.rounded_rectangle((x - half, y - 3, x + half, y + 14), 2, fill="#c8c4c0", outline="#1d131e")
    d.rectangle((x - half + 1, y - 1, x - half + 2, y + 12), fill="#f6f0e4")
    d.rectangle((x - half + 1, y + 5, x + half - 1, y + 8), fill="#cf4038")
    d.rectangle((x - 2, y - 5, x + 2, y - 3), fill="#4d4a5d", outline="#1d131e")


def backpack(frame, cx, top, half):
    """Morral rojo de herramientas con un tubo que asoma."""
    d, x, y = ImageDraw.Draw(frame), round(cx), top + 2
    d.rectangle((x + 1, y - 6, x + 3, y), fill="#a8a4b4", outline="#1d131e")
    d.rounded_rectangle((x - half, y - 1, x + half, y + 13), 3, fill=RED[2], outline=RED[0])
    d.rectangle((x - half + 1, y + 1, x + half - 2, y + 4), fill=RED[3])
    d.line((x - half + 1, y + 5, x + half - 1, y + 5), fill=RED[0])
    d.rectangle((x - 1, y + 6, x + 1, y + 7), fill="#ffc65a")


def child_clothes(body, cx, face, skin_name="olive", colors=None):
    """Camiseta amarilla y pantalón azul sobre el cuerpo del niño, conservando su sombreado."""
    px, box = body.load(), body.getbbox()
    tone = {rgb(c): i for i, c in enumerate(SKINS[skin_name])}
    y0, y1 = box[1], box[3]
    shirt = ["#3a1a14", "#8a4a18", "#b87020", "#dc9428", "#f0b83c", "#ffd868"]
    pants = ["#101828", "#1c3050", "#284870", "#35608e", "#4a7cab", "#70a0c8"]
    shirt, pants = colors or (shirt, pants)
    shoes = ["#280e14", "#6a1c24", "#983034", "#c44a40", "#e07058", "#f0a080"]
    for y in range(y0, y1):
        t = (y - y0) / (y1 - y0)
        for x in range(64):
            q = px[x, y]
            if not q[3] or q[:3] not in tone:
                continue
            arm = abs(x - cx) > (4 if face in (0, 2) else 5) and .28 < t < .62
            pal = None if arm else shirt if t < .52 else pants if t < .8 else shoes if t > .86 else None
            if pal:
                px[x, y] = (*rgb(pal[tone[q[:3]]]), 255)


def compose(name, clip):
    who = WHO[name]
    sheets = {n: layer(p, clip, m) for n, (p, m) in who["layers"].items()}
    sheets = {n: i for n, i in sheets.items() if i}
    if "body" not in sheets:
        return None, None
    base = sheets["body"]
    cols, rows = base.width // 64, base.height // 64
    out, hands_at = Image.new("RGBA", base.size), []
    tones = {rgb(c) for c in SKINS[who["skin"]]}
    outline = rgb(SKINS[who["skin"]][0])
    for r in range(rows):
        before, lag, line = None, 0.0, []
        for k in range(cols):
            at = (k * 64, r * 64)
            cut = {n: i.crop((*at, at[0] + 64, at[1] + 64)) for n, i in sheets.items()}
            if not cut["body"].getbbox():
                continue
            face = r if rows > 1 else 0 if clip == "climb" else 2
            torso = cut.get("shirt", cut["body"])
            tp, top = torso.load(), torso.getbbox()[1]
            xs = [x for y in range(top, min(64, top + 4)) for x in range(64) if tp[x, y][3]]
            cx = sum(xs) / len(xs)
            frame = Image.new("RGBA", (64, 64))
            if who.get("child"):
                child_clothes(cut["body"], cx, face, who["skin"], who.get("clothes"))
            bp = cut["body"].load()
            hidden = [cut[n].load() for n in ("shirt", "legs", "feet", "head") if n in cut]
            hands = []
            if not who.get("child"):
                hands = [(x, y) for y in range(max(0, top - 8), min(62, top + 19)) for x in range(64)
                         if bp[x, y][3] and bp[x, y][:3] in tones and abs(x - cx) > 3 and not any(h[x, y][3] for h in hidden)]
            grip = max(hands, key=lambda q: q[0] * {1: -1, 3: 1}.get(face, 0) + (abs(q[0] - cx) + abs(q[1] - top - 7) if face in (0, 2) else 0)) if hands else (int(cx), top + 9)
            line.append(list(grip))
            resting = who.get("staff") and clip not in FIGHT and rows > 1
            if resting and face:
                back_staff(frame, cx + {1: 5, 3: -5, 2: 7}[face], top + 13, -math.pi / 2 + {1: .5, 3: -.5, 2: .55}[face], -9, 21)
            if who.get("pack") and face in (1, 3):
                backpack(frame, cx + (6 if face == 1 else -6), top, 4)
            if who.get("spray") and face in (1, 3):
                tank_pack(frame, cx + (6 if face == 1 else -6), top, 4)
            for n in who["under"]:
                if n in cut:
                    frame.alpha_composite(cut[n])
            if who.get("spray") and face == 0:
                tank_pack(frame, cx, top, 7)
            if who.get("pack") and face == 0:
                backpack(frame, cx, top, 7)
            if who.get("cloak"):
                if before is not None:
                    lag = 0 if clip == "climb" else lag * .4 + (before - cx) * .9
                before = cx
                sway = math.sin(k * math.tau / max(4, cols) * (2 if clip in ("walk", "run") else 1))
                tall = {"coat": 24, "ruana": 18, "slicker": 17, "suri": 19, "wool": 21, "field": 15}[who["cloak"]] - (2 if clip == "run" else 0)
                mid, neck = cx, top
                if clip == "climb":  # Con un brazo arriba, la tela cuelga del cuello y no de la manga.
                    box = cut["head"].getbbox()
                    mid, neck = (box[0] + box[2] - 1) / 2, box[3] - 2
                cloak(frame, who["cloak"], mid, neck, face, lag, sway, {"run": 4, "walk": 2}.get(clip, 0), tall)
            fp, seen = frame.load(), set(hands)
            glove = dict(zip(map(rgb, SKINS[who["skin"]]), map(rgb, ["#4a1a10", "#a04014", "#d8641c", "#f08a30", "#ffb050", "#ffd890"]))) if who.get("gloves") else {}
            for x, y in hands:
                fp[x, y] = (*glove.get(bp[x, y][:3], bp[x, y][:3]), 255)
                for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    z = (x + a, y + b)
                    if 0 <= z[0] < 64 and 0 <= z[1] < 64 and z not in seen and bp[z][3] and bp[z][:3] == outline:
                        fp[z] = bp[z]
            if resting and not face:
                back_staff(frame, cx, top + 11, -math.pi / 2 - .55, -12, 17)
            for n in who["over"]:
                if n in cut:
                    dy = who.get("shift", {}).get(n, 0)
                    frame.alpha_composite(cut[n].transform((64, 64), Image.AFFINE, (1, 0, 0, 0, 1, -dy)))
            if who.get("spray") and face and cut.get("head") and cut["head"].getbbox() and clip != "hurt":
                respirator(frame, cut["head"].getbbox(), face)
            if who.get("straw") and cut.get("head") and cut["head"].getbbox() and clip != "hurt":
                straw_hat(frame, cut["head"].getbbox(), face, *who["straw"])
            out.paste(frame, at)
        hands_at.append(line)
    return out, hands_at


def main():
    # Con nombres como argumento solo rehace esos personajes.
    only = [n for n in sys.argv[1:] if n in WHO]
    book = ROOT / "data/world/living_cast.json"
    info = json.loads(book.read_text(encoding="utf8")) if only else {}
    for name in only or WHO:
        info[name], rows, y = {}, [], 0
        for clip in CLIPS:
            sheet, hands = compose(name, clip)
            if not sheet:
                continue
            info[name][clip] = {"row": y, "count": len(hands[0]), "dirs": len(hands)}
            if clip in FIGHT or WHO[name].get("grip"):
                info[name][clip]["hands"] = hands
            rows.append((sheet, y))
            y += len(hands)
        atlas = Image.new("RGBA", (COLS * 64, y * 64))
        for sheet, at in rows:
            atlas.paste(sheet, (0, at * 64))
        atlas.save(OUT / f"cast_{name}.png")
        print(name, sum(c["count"] * c["dirs"] for c in info[name].values()), "cuadros,", len(info[name]), "acciones")
    book.write_text(json.dumps(info, separators=(",", ":")), encoding="utf8")


if __name__ == "__main__":
    main()
