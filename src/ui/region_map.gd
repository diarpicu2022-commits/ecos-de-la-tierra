class_name RegionMap
extends RefCounted

## El mapa de una zona, dibujado en el papel del cuaderno desde su matriz: 2 o 3 px
## por casilla, solo lo andado, y las señales de Ilan, la meta y el semillero.
##
## Lo enfermo va en pardos y lo sano en verde, que es lo único que significa verde.

const SICK := {"tree": DesignTokens.TV_DEAD_LEAF_3, "edge": DesignTokens.TV_DEAD_LEAF_2, "soil": DesignTokens.TV_SICK_SOIL_5,
	"path": DesignTokens.TV_PAPER_4, "water": DesignTokens.TV_TURBID_2}
const PURE := {"tree": DesignTokens.TV_LEAF_3, "edge": DesignTokens.TV_LEAF_2, "soil": DesignTokens.TV_GRASS_5,
	"path": DesignTokens.TV_DIRT_6, "water": DesignTokens.TV_WATER_3}
const ROOF := DesignTokens.TV_ROOF_RED_2


static func scale_for(zone: String, room: Vector2) -> int:
	var lines := ZoneRules.load_zone(zone)
	return clampi(mini(int(room.x) / lines[0].length(), int(room.y) / lines.size()), 1, 3)


static func build(state: Node, zone: String, scale: int) -> ImageTexture:
	var lines := ZoneRules.load_zone(zone)
	var pure_at := WorldDecor.purified_lookup(zone, state)
	var houses := _houses(zone)
	var img := Image.create(lines[0].length() * scale, lines.size() * scale, false, Image.FORMAT_RGBA8)
	img.fill(DesignTokens.TV_PAPER_3)
	for y in lines.size():
		for x in lines[0].length():
			var cell := Vector2i(x, y)
			var box := Rect2i(cell * scale, Vector2i(scale, scale))
			if not WorldGuide.is_seen(state, zone, cell):
				if (x + y) % 4 == 0:
					img.set_pixelv(box.position, DesignTokens.TV_PAPER_2)
				continue
			var tone: Dictionary = PURE if pure_at.call(cell) else SICK
			var ch := lines[y][x]
			var color: Color = tone["soil"]
			if houses.has(cell):
				color = ROOF
			elif ch == "~":
				color = DesignTokens.TV_OIL_2 if zone == "tar_basin" and tone == SICK else tone["water"]
			elif ch == "=":
				color = tone["path"]
			elif not ZoneRules.walkable(ch):
				var open_below: bool = y + 1 < lines.size() and ZoneRules.walkable(lines[y + 1][x])
				color = tone["edge"] if open_below or (x * 7 + y * 3) % 11 == 0 else tone["tree"]
			img.fill_rect(box, color)
	return ImageTexture.create_from_image(img)


static func _houses(zone: String) -> Dictionary:
	var out := {}
	if zone != Story.HOME:
		return out
	var deco := ZoneRules.load_deco(zone)
	for p in WorldDecor.pieces(deco["rows"], deco["legend"]):
		var entry: Dictionary = deco["legend"][p["ch"]]
		if str(entry["id"]).begins_with("house_"):
			for y in range(1, entry["size"].y):
				for x in entry["size"].x:
					out[p["at"] + Vector2i(x, y)] = true
	return out


## Señales: rombo (Ilan), estrella (meta), cuadro (semillero) y punto (semilla).
## Cada una tiene su forma, para que no dependan del color.
static func mark(ci: CanvasItem, kind: String, at: Vector2) -> void:
	at = at.round()
	var ink := DesignTokens.TV_INK_0
	match kind:
		"ilan":
			for k in range(-4, 5):
				ci.draw_rect(Rect2(at + Vector2(-(4 - absi(k)), k), Vector2(2 * (4 - absi(k)) + 1, 1)), ink)
			for k in range(-2, 3):
				ci.draw_rect(Rect2(at + Vector2(-(2 - absi(k)), k), Vector2(2 * (2 - absi(k)) + 1, 1)), DesignTokens.TV_ICE_5)
		"goal":
			ci.draw_rect(Rect2(at - Vector2(2, 5), Vector2(5, 11)), ink)
			ci.draw_rect(Rect2(at - Vector2(5, 2), Vector2(11, 5)), ink)
			ci.draw_rect(Rect2(at - Vector2(1, 4), Vector2(3, 9)), DesignTokens.TV_FIRE_4)
			ci.draw_rect(Rect2(at - Vector2(4, 1), Vector2(9, 3)), DesignTokens.TV_FIRE_4)
		"bed":
			ci.draw_rect(Rect2(at - Vector2(3, 3), Vector2(7, 7)), ink)
			ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), DesignTokens.TV_PAPER_4)
			ci.draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), ink)
		"seed":
			ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(5, 5)), ink)
			ci.draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), DesignTokens.TV_GOLD_4)
