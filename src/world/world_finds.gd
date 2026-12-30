class_name WorldFinds
extends Node

## Lo que se halla fuera del camino: tres semillas nativas por región y los
## recuerdos que piden los vecinos (`data/world/finds.json`).
##
## Juntar las tres semillas de una región le da al grupo `ROOTS_HP` de vida máxima y
## hace crecer un brote en el jardín de Yara. Cada cosa hallada es la bandera
## `found_<id>`, así que se guarda con la partida.

const DATA := "res://data/world/finds.json"
const ROOTS_HP := 8

var world: WorldRoot = null
var state: Node = null
var data := {}

var _sprites := {}


func setup(p_world: WorldRoot, p_state: Node) -> void:
	world = p_world
	state = p_state
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))


func items(zone: String) -> Array:
	return data["zones"].get(zone, {}).get("items", [])


func seeds(zone: String) -> Array:
	return items(zone).filter(func(i): return i["kind"] == "seed")


func found(item: Dictionary) -> bool:
	return state.flag("found_" + item["id"])


func seeds_found(zone: String) -> int:
	return seeds(zone).filter(found).size()


static func cell_of(item: Dictionary) -> Vector2i:
	return Vector2i(int(item["cell"][0]), int(item["cell"][1]))


func mount(zone: String) -> void:
	_sprites.clear()
	for item in items(zone):
		if found(item):
			continue
		var sprite := Sprite2D.new()
		sprite.texture = load(WorldPuzzle.DIR + item.get("sprite", "seed_bag") + ".png")
		sprite.centered = false
		sprite.name = "find_" + item["id"]
		sprite.position = Vector2(WorldRoot.feet_of(cell_of(item)))
		sprite.offset = Vector2(-sprite.texture.get_width() / 2, -sprite.texture.get_height())
		world.entities.add_child(sprite)
		_sprites[item["id"]] = sprite


## Lo que hay sin recoger en `cell`, o `{}`.
func at(cell: Vector2i) -> Dictionary:
	for item in items(world.zone_id):
		if cell_of(item) == cell and not found(item):
			return item
	return {}


## Recoge `item` y devuelve lo que se dice.
func take(item: Dictionary) -> PackedStringArray:
	state.set_flag("found_" + item["id"])
	var sprite: Sprite2D = _sprites.get(item["id"])
	if is_instance_valid(sprite):
		var tween := sprite.create_tween().set_parallel()
		if not DesignTokens.reduced_motion:
			tween.tween_property(sprite, "position:y", sprite.position.y - 14.0, DesignTokens.DUR_MENU_IN * 2.0)
		tween.tween_property(sprite, "modulate:a", 0.0, DesignTokens.DUR_MENU_IN * 2.0)
		tween.chain().tween_callback(sprite.queue_free)
	if item["kind"] != "seed":
		GameAudio.play("save")
		return PackedStringArray(["%s. Alguien en Valdehoja la va a reconocer." % item["name"]
			if item["name"].split(" ")[0].ends_with("a") else "%s. Alguien en Valdehoja lo va a reconocer." % item["name"]])
	var zone := world.zone_id
	var n := seeds_found(zone)
	var total := seeds(zone).size()
	var out := PackedStringArray(["Semilla de %s, %d de %d." % [item["name"].to_lower(), n, total], item["note"]])
	if n == total:
		state.set_flag("seeds_" + zone)
		for c in state.party:
			strengthen(c, 1)
		GameAudio.play("heal")
		out.append("El grupo echa raíces: %d de vida máxima más para cada uno." % ROOTS_HP)
	else:
		GameAudio.play("save")
	return out


func sets_done() -> int:
	return Story.REGIONS.filter(func(z): return state.flag("seeds_" + z)).size()


## Vida que dan `sets` regiones completas. Quien se une más tarde la recibe toda.
static func strengthen(c: Character, sets: int) -> void:
	c.max_hp += ROOTS_HP * sets
	c.hp += ROOTS_HP * sets
