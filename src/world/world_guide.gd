class_name WorldGuide
extends RefCounted

## Lo que sabe el mapa del cuaderno: por dónde se ha pasado, dónde toca ir ahora y
## entre qué semilleros se viaja.
##
## Lo andado se guarda por bloques de 4 × 4 casillas en la bandera `map_<zona>`, un
## carácter por bloque. Una región sana enseña su mapa entero, y Valdehoja también,
## porque Ilan creció allí.

const BLOCK := 4
## Lo que se descubre alrededor de Ilan, en casillas.
const SIGHT := Vector2i(11, 7)


static var _blocks := {}


static func blocks(zone: String) -> Vector2i:
	if _blocks.has(zone):
		return _blocks[zone]
	var lines := ZoneRules.load_zone(zone)
	_blocks[zone] = Vector2i(ceili(lines[0].length() / float(BLOCK)), ceili(lines.size() / float(BLOCK)))
	return _blocks[zone]


static func seen(state: Node, zone: String) -> String:
	var size := blocks(zone)
	var saved: Variant = state.flag("map_" + zone, "")
	return saved if saved is String and saved.length() == size.x * size.y else "0".repeat(size.x * size.y)


static func reveal(state: Node, zone: String, cell: Vector2i) -> void:
	var size := blocks(zone)
	var map := seen(state, zone)
	var before := map
	for y in range(maxi(0, (cell.y - SIGHT.y) / BLOCK), mini(size.y - 1, (cell.y + SIGHT.y) / BLOCK) + 1):
		for x in range(maxi(0, (cell.x - SIGHT.x) / BLOCK), mini(size.x - 1, (cell.x + SIGHT.x) / BLOCK) + 1):
			map[y * size.x + x] = "1"
	if map != before:
		state.set_flag("map_" + zone, map)


static func is_seen(state: Node, zone: String, cell: Vector2i) -> bool:
	if zone == Story.HOME or state.is_zone_purified(zone):
		return true
	return seen(state, zone)[(cell.y / BLOCK) * blocks(zone).x + cell.x / BLOCK] == "1"


## La casilla de una pieza del decorado, o (-1, -1).
static func piece(zone: String, id: String) -> Vector2i:
	var deco := ZoneRules.load_deco(zone)
	for p in WorldDecor.pieces(deco["rows"], deco["legend"]):
		if deco["legend"][p["ch"]]["id"] == id:
			return p["at"]
	return Vector2i(-1, -1)


## Adónde toca ir, dentro de `zone`: el puzzle, el monstruo, Yara o la salida que
## acerca a la región de ahora. (-1, -1) si ya no queda nada.
static func goal(state: Node, zone: String) -> Vector2i:
	if state.is_zone_purified(Story.CRYPT):
		return Vector2i(-1, -1)
	var to := Story.current_region(state)
	if not state.flag("heard_yara_inicio") and not state.flag("visited_ashen_forest"):
		to = Story.HOME
	if zone == to:
		if zone == Story.HOME:
			return piece(zone, "person")
		if zone != Story.CRYPT and not state.flag("puzzle_" + zone):
			var puzzles = JSON.parse_string(FileAccess.get_file_as_string(WorldStory.PUZZLES))["puzzles"]
			return Vector2i(int(puzzles[zone]["origin"][0]) + 3, int(puzzles[zone]["origin"][1]) + 2)
		return piece(zone, "monster")
	var exits := ZoneRules.load_exits().filter(func(e): return not (e["from"] == Story.HOME and e["to"] == Story.CRYPT))
	# Desde la meta hacia atrás, hasta dar con la zona en la que se está.
	var queue := [to]
	var known := {to: true}
	while not queue.is_empty():
		var z: String = queue.pop_front()
		for e in exits:
			if e["to"] == z and not known.has(e["from"]):
				if e["from"] == zone:
					return ZoneRules.cell_of(e, "cell")
				known[e["from"]] = true
				queue.append(e["from"])
	return Vector2i(-1, -1)


## Una casilla libre al lado del semillero de `zone`, o (-1, -1) si no tiene.
static func beside_seedbed(zone: String) -> Vector2i:
	var bed := piece(zone, "seedbed")
	if bed.x < 0:
		return bed
	var lines := ZoneRules.load_zone(zone)
	var deco := ZoneRules.load_deco(zone)
	var solid := {}
	for p in WorldDecor.pieces(deco["rows"], deco["legend"]):
		var entry: Dictionary = deco["legend"][p["ch"]]
		if entry["solid"]:
			for y in entry["size"].y:
				for x in entry["size"].x:
					solid[p["at"] + Vector2i(x, y)] = true
	for d in [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP]:
		var c: Vector2i = bed + d
		if ZoneRules.walkable(lines[c.y][c.x]) and not solid.has(c):
			return c
	return Vector2i(-1, -1)


static func can_travel(state: Node, from: String, to: String) -> bool:
	return to != from and state.flag("visited_" + to) and piece(to, "seedbed").x >= 0
