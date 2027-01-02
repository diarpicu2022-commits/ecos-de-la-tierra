class_name SaveGame
extends RefCounted

## Guardado de la partida (guía, parte 9): un JSON versionado en `user://`.
##
## - Se escribe en un archivo aparte y se cambia de nombre al final: si el juego
##   se corta a medias, la partida anterior sigue entera.
## - `read()` nunca rompe el juego: si el archivo no se puede leer, devuelve
##   vacío, y `status()` dice que está dañado para que el título lo cuente.
## - No sale nada del equipo (`docs/legal/privacidad.md`).

const VERSION := 1

enum Status { NONE, OK, DAMAGED }

## Las pruebas cambian la ruta para no tocar la partida de verdad.
static var path := "user://partida.json"


static func to_dict(state: Node, zone: String, cell: Vector2i) -> Dictionary:
	var party := []
	for c: Character in state.party:
		party.append({"key": str(c.display_name).to_lower(), "level": c.level, "experience": c.experience,
			"max_hp": c.max_hp, "max_energy": c.max_energy, "attack": c.base_attack,
			"defense": c.base_defense, "speed": c.base_speed, "hp": c.hp, "energy": c.energy,
			"knowledge": c.eco_knowledge.duplicate()})
	var bag := {}
	for item in state.bag.get_all():
		bag[item.display_name] = state.bag.get_amount(item)
	return {"version": VERSION, "zone": zone, "cell": [cell.x, cell.y],
		"facing": [state.facing.x, state.facing.y], "flags": state.flags.duplicate(true),
		"party": party, "bag": bag, "sync": state.party_sync}


static func write(state: Node, zone: String, cell: Vector2i) -> bool:
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(state, zone, cell), "\t"))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),
		ProjectSettings.globalize_path(path)) == OK


static func status() -> Status:
	if not FileAccess.file_exists(path):
		return Status.NONE
	return Status.OK if not read().is_empty() else Status.DAMAGED


## La partida guardada, o `{}` si no hay o no se puede usar.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not (json.data is Dictionary):
		return {}
	var d: Dictionary = json.data
	return d if _valid(d) else {}


static func _valid(d: Dictionary) -> bool:
	if not _number(d.get("version")) or int(d["version"]) != VERSION:
		return false
	if not (d.get("zone") is String) or not Story.NAMES.has(d["zone"]):
		return false
	if not (d.get("flags") is Dictionary and d.get("bag") is Dictionary and d.get("party") is Array):
		return false
	for pair in [d.get("cell"), d.get("facing")]:
		if not (pair is Array) or pair.size() != 2 or not _number(pair[0]) or not _number(pair[1]):
			return false
	var lines := ZoneRules.load_zone(d["zone"])
	var cell := Vector2i(int(d["cell"][0]), int(d["cell"][1]))
	if cell.y < 0 or cell.y >= lines.size() or cell.x < 0 or cell.x >= lines[0].length() \
			or not ZoneRules.walkable(lines[cell.y][cell.x]):
		return false
	for amount in d["bag"].values():
		if not _number(amount):
			return false
	for p in d["party"]:
		if not (p is Dictionary) or not (p.get("knowledge") is Array):
			return false
		if not (p.get("key") in ["ilan", "bruma", "coral", "nix", "suri"]):
			return false
		for k in ["level", "experience", "max_hp", "max_energy", "attack", "defense", "speed", "hp", "energy"]:
			if not _number(p.get(k)):
				return false
	return not d["party"].is_empty()


static func _number(v: Variant) -> bool:
	return v is float or v is int


## Pone `GameState` como lo dejó la partida. `d` viene de `read()`.
static func apply(d: Dictionary, state: Node) -> void:
	state.reset()
	state.flags = d["flags"].duplicate(true)
	state.facing = Vector2i(int(d["facing"][0]), int(d["facing"][1]))
	state.party_sync = float(d.get("sync", DesignTokens.SYNC_START))
	for p: Dictionary in d["party"]:
		var c := Encounters._build_character(p["key"])
		c.level = int(p["level"])
		c.experience = int(p["experience"])
		c.max_hp = int(p["max_hp"])
		c.max_energy = int(p["max_energy"])
		c.base_attack = int(p["attack"])
		c.base_defense = int(p["defense"])
		c.base_speed = int(p["speed"])
		state.add_child(c)
		c.hp = clampi(int(p["hp"]), 1, c.max_hp)
		c.energy = clampi(int(p["energy"]), 0, c.max_energy)
		for eco in p["knowledge"]:
			c.gain_knowledge(int(eco))
		state.party.append(c)
	for item_name in d["bag"]:
		var item := ItemLibrary.by_name(item_name)
		if item != null:
			state.bag.add(item, int(d["bag"][item_name]))


static func set_aside_if_damaged() -> void:
	if status() == Status.DAMAGED:
		set_aside()


## Borra la partida de este equipo, a petición del jugador.
static func delete() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Aparta una partida dañada sin borrarla: se puede mirar después.
static func set_aside() -> void:
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path),
			ProjectSettings.globalize_path(path.get_basename() + " dañada.json"))
