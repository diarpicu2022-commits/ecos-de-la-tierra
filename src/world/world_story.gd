class_name WorldStory
extends Node

## La historia sobre el mundo: al entrar en una zona monta a sus personajes, su
## puzzle y al compañero que sigue a Ilan. También decide qué se dice en cada
## momento (`data/world/story.json`) y guarda la partida.
##
## Sin este nodo, `WorldRoot` funciona como siempre: es lo que usan las pruebas de
## movimiento, zonas y diálogo.

signal saved(ok: bool)

const DATA := "res://data/world/story.json"
const PUZZLES := "res://data/world/puzzles.json"
const FOLLOW_FRAMES := 18
const FOLLOW_GAP := 18.0
## Intentos fallidos de un puzzle antes de la pista en diálogo.
const FAILS_FOR_HINT := 3

var world: WorldRoot = null
var state: Node = null
var hud := StoryHud.new()
var puzzle: WorldPuzzle = null
var finds := WorldFinds.new()
var critters := WorldCritters.new()
var fx := ImpactFx.new()
var follower: Sprite2D = null
var data := {}
## Apagado en el título y en los créditos: pasear por el mundo no es jugar.
var autosave := false

var _puzzles := {}
var _trail: Array[Vector2] = []
var _travel := 0.0
var _last_cell := Vector2i(-1, -1)


func setup(p_world: WorldRoot, p_state: Node) -> void:
	world = p_world
	state = p_state
	hud.world = world
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	_puzzles = JSON.parse_string(FileAccess.get_file_as_string(PUZZLES))["puzzles"]
	var layer := CanvasLayer.new()
	layer.layer = 6
	layer.add_child(hud)
	add_child(layer)
	world.story = self
	fx.world = world
	world.add_child(fx)
	add_child(finds)
	finds.setup(world, state)
	world.add_child(critters)
	critters.setup(world, state, fx)
	hud.story = self
	critters.noticed.connect(_on_critter_noticed)
	critters.freed.connect(_on_critter_freed)
	world.zone_changed.connect(_on_zone_changed)
	process_physics_priority = 60


# --- Montaje de la zona ------------------------------------------------------------

func _on_zone_changed(zone: String) -> void:
	state.set_flag("visited_" + zone)
	_sync_party()
	_last_cell = Vector2i(-1, -1)
	_mount(zone)
	save()


func _mount(zone: String) -> void:
	if puzzle != null:
		puzzle.free()
		puzzle = null
	for e in data["entities"].get(zone, []):
		if Story.meets(e["if"], state):
			_add_person(e)
	if _puzzles.has(zone) and not state.flag("puzzle_" + zone) and not state.is_zone_purified(zone):
		puzzle = WorldPuzzle.new()
		add_child(puzzle)
		puzzle.setup(world, _puzzles[zone])
		puzzle.solved.connect(_on_puzzle_solved.bind(zone))
		puzzle.failed.connect(_on_puzzle_failed.bind(zone))
		puzzle.said.connect(func(t: String): hud.say(PackedStringArray([t])))
	finds.mount(zone)
	critters.mount(zone)
	_mount_follower()


## Quien se une recibe la vida de las semillas que el grupo ya juntó.
func _sync_party() -> void:
	var before: Array = state.party.duplicate()
	state.sync_story_party()
	for c in state.party:
		if not c in before:
			WorldFinds.strengthen(c, finds.sets_done())


func _on_critter_noticed() -> void:
	if not state.flag("met_critters"):
		state.set_flag("met_critters")
		hud.say(PackedStringArray(["Es el daño, hecho criatura. Se agacha antes de saltar.",
			"Apártate y dale con %s hasta soltarla." % GameOptions.key_label("attack")]))


func _on_critter_freed(name_: String) -> void:
	if not state.flag("freed_critter"):
		state.set_flag("freed_critter")
		hud.say(PackedStringArray(["%s vuelve a ser aire, agua y tierra." % name_,
			"Cada una que sueltas alivia a quien esté más herido."]))


func _add_person(e: Dictionary) -> void:
	var cell := Vector2i(int(e["cell"][0]), int(e["cell"][1]))
	var sprite := Sprite2D.new()
	sprite.texture = load(WorldPuzzle.DIR + e["sprite"] + ".png")
	sprite.centered = false
	sprite.name = "story_" + e["id"]
	sprite.set_meta("decor_id", e["id"])
	sprite.set_meta("pure", true)
	var tex := sprite.texture.get_size()
	sprite.position = Vector2(WorldRoot.feet_of(cell))
	sprite.offset = Vector2(-tex.x / 2, -tex.y).round()
	world.entities.add_child(sprite)
	var body := StaticBody2D.new()
	body.name = "solid_story_" + e["id"]
	var shape := RectangleShape2D.new()
	shape.size = Vector2.ONE * DesignTokens.TILE_SIZE
	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)
	body.position = sprite.position - Vector2(0, DesignTokens.TILE_SIZE / 2.0)
	world.solids.add_child(body)


## Vuelve a montar a los personajes sin recargar la zona: tras una decisión, quien
## ya no está se va con un fundido.
func refresh_people() -> void:
	var zone := world.zone_id
	for e in data["entities"].get(zone, []):
		var node := world.entities.get_node_or_null("story_" + e["id"])
		var wanted := Story.meets(e["if"], state)
		if node == null and wanted:
			_add_person(e)
		elif node != null and not wanted:
			node.name = "leaving_" + e["id"]
			node.remove_meta("decor_id")
			var solid := world.solids.get_node_or_null("solid_story_" + e["id"])
			if solid != null:
				solid.free()
			var tween := node.create_tween()
			tween.tween_property(node, "modulate:a", 0.0, DesignTokens.DUR_MENU_IN * 2.0)
			tween.tween_callback(node.queue_free)


# --- El compañero ---------------------------------------------------------------------

## Sigue a Ilan quien se unió más tarde: es quien conoce la región.
func _mount_follower() -> void:
	if is_instance_valid(follower):
		follower.queue_free()
	follower = null
	_trail.clear()
	if state.party.size() < 2:
		return
	var key := str(state.party[-1].display_name).to_lower()
	follower = Sprite2D.new()
	follower.texture = load(MapMonster.CAST + key + ".png")
	follower.centered = false
	follower.region_enabled = true
	follower.name = "companion"
	follower.offset = Vector2(-PlayerBody.SPRITE_SIZE.x / 2, -PlayerBody.SPRITE_SIZE.y)
	follower.position = world.body.global_position - Vector2(0, 1)
	world.entities.add_child(follower)
	_pose(Vector2.ZERO)


func _physics_process(_delta: float) -> void:
	if world == null:
		return
	_update_prompt()
	var here := MapMonster.cell_of(Vector2i(world.body.global_position))
	if here != _last_cell and world.body.visible:
		_last_cell = here
		WorldGuide.reveal(state, world.zone_id, here)
	if not is_instance_valid(follower):
		return
	follower.visible = world.body.visible
	var feet := world.body.global_position
	if _trail.is_empty() or _trail[-1] != feet:
		_trail.append(feet)
	elif _trail.size() > 1 and _trail[0].distance_to(feet) >= FOLLOW_GAP:
		# Ilan parado: el compañero termina de llegar.
		_trail.append(feet)
	if _trail.size() > FOLLOW_FRAMES:
		_trail.pop_front()
	var before := follower.position
	if _trail[0].distance_to(feet) >= FOLLOW_GAP:
		follower.position = _trail[0]
	_pose(follower.position - before)


func _pose(step: Vector2) -> void:
	var dir := step if step != Vector2.ZERO else Vector2(world.body.facing)
	var row := PlayerBody.ROW_DOWN
	if absf(dir.x) >= absf(dir.y) and dir.x != 0.0:
		row = PlayerBody.ROW_RIGHT if dir.x > 0 else PlayerBody.ROW_LEFT
	elif dir.y < 0.0:
		row = PlayerBody.ROW_UP
	var pose := 0
	if step != Vector2.ZERO:
		_travel += step.length()
		pose = 1 + int(_travel / PlayerBody.STRIDE) % PlayerBody.WALK_FRAMES
	var cell := Vector2(PlayerBody.SPRITE_SIZE)
	follower.region_rect = Rect2(Vector2(pose * cell.x, row * cell.y), cell)


## En combate el compañero lo pone `ActionCombat`: aquí se esconde.
func set_fighting(on: bool) -> void:
	hud.clear()
	critters.set_active(not on)
	if is_instance_valid(follower):
		follower.queue_free()
	follower = null
	if not on:
		_mount_follower()


# --- Lo que responde --------------------------------------------------------------------

func front_cell() -> Vector2i:
	return MapMonster.cell_of(Vector2i(world.body.global_position)) + world.body.facing


func _update_prompt() -> void:
	hud.verb = ""
	if not world.body.input_enabled or not world.body.visible or world.dialogue.is_running() \
			or world.fade != WorldRoot.Fade.NONE:
		return
	var cell := front_cell()
	var id := decor_at(cell)
	if puzzle != null and puzzle.prompt(cell) != "":
		hud.verb = puzzle.prompt(cell)
	elif id == "seedbed":
		hud.verb = "Descansar y guardar"
	elif id != "" and talk_id("%s:%s" % [world.zone_id, id]) != "":
		hud.verb = data["verbs"].get(id, "Hablar")
	elif not _find_near().is_empty():
		hud.verb = "Recoger"
		cell = WorldFinds.cell_of(_find_near())
	hud.target = cell


## Lo que se puede recoger: delante de Ilan o debajo de sus pies.
func _find_near() -> Dictionary:
	var ahead := finds.at(front_cell())
	return ahead if not ahead.is_empty() else finds.at(MapMonster.cell_of(Vector2i(world.body.global_position)))


## ¿Hay un semillero a dos casillas o menos? Desde ahí se viaja.
func near_seedbed() -> bool:
	var bed := WorldGuide.piece(world.zone_id, "seedbed")
	var here := MapMonster.cell_of(Vector2i(world.body.global_position))
	return bed.x >= 0 and maxi(absi(bed.x - here.x), absi(bed.y - here.y)) <= 2


## Id de la pieza cuyos pies están en `cell`, o "".
func decor_at(cell: Vector2i) -> String:
	for child in world.entities.get_children():
		if child is Sprite2D and child.has_meta("decor_id") and child.visible \
				and MapMonster.cell_of(Vector2i(child.position)) == cell:
			var id: String = child.get_meta("decor_id")
			if id == "seedbed" or talk_id("%s:%s" % [world.zone_id, id]) != "":
				return id
	return ""


## `confirm` sobre lo que no es una persona. Devuelve si había algo.
func try_use() -> bool:
	if world.dialogue.is_running() or world.fade != WorldRoot.Fade.NONE or not world.body.input_enabled:
		return false
	var cell := front_cell()
	if puzzle != null and puzzle.use(cell):
		return true
	if decor_at(cell) == "seedbed":
		rest()
		return true
	var item := _find_near()
	if not item.is_empty():
		hud.say(finds.take(item))
		save()
		return true
	return false


## El semillero: el grupo se recupera y la partida se guarda.
func rest() -> void:
	for c in state.party:
		c.hp = c.max_hp
		c.energy = c.max_energy
		c.clear_statuses()
	var ok := save(true)
	GameAudio.play("save" if ok else "ui_denied")
	hud.say(PackedStringArray(["El grupo descansa junto al semillero.",
		"Partida guardada." if ok else "No se pudo guardar la partida.",
		"Desde aquí, el mapa del cuaderno [%s] lleva a otro semillero." % GameOptions.key_label("notebook")]))


func save(force := false) -> bool:
	if not autosave and not force:
		return true
	var ok := SaveGame.write(state, world.zone_id, MapMonster.cell_of(Vector2i(world.body.global_position)))
	saved.emit(ok)
	if not ok and not force:
		hud.say(PackedStringArray(["No se pudo guardar la partida en este equipo."]))
	return ok


# --- Qué se dice ----------------------------------------------------------------------------

## La conversación de `key` («<zona>:<id>»): la última de su lista que cumpla.
func talk_id(key: String) -> String:
	var found := ""
	for option in data["talk"].get(key, []):
		if Story.meets(option["if"], state):
			found = option["id"]
	return found


## Lo que se oye al llegar a la zona, si queda algo sin oír.
func arrival_id() -> String:
	return _first_unheard(data["arrive"].get(world.zone_id, []))


func _first_unheard(options: Array) -> String:
	for option in options:
		if Story.meets(option["if"], state) and not state.flag("heard_" + option["id"]):
			return option["id"]
	return ""


## La salida que la historia tiene cerrada, con lo que dice Ilan, o "".
func closed_exit(exit: Dictionary) -> String:
	var rule: Dictionary = data["closed"].get("%s>%s" % [exit["from"], exit["to"]], {})
	return rule["id"] if not rule.is_empty() and Story.meets(rule["if"], state) else ""


func after_dialogue(id: String) -> void:
	var got := PackedStringArray()
	if data["sets"].has(id):
		state.set_flag(data["sets"][id])
	refresh_people()
	for gift in data["gifts"].get(id, []):
		if not state.flag("gift_" + id):
			state.add_item(gift[0], int(gift[1]))
			got.append("Recibes %s x %d." % [gift[0], int(gift[1])])
	if not got.is_empty():
		if id == "yara_llamada":
			got.append("%s abre el cuaderno de campo." % GameOptions.key_label("notebook"))
		hud.say(got)
	if data["gifts"].has(id):
		state.set_flag("gift_" + id)
	for option in data["after"].get(id, []):
		if Story.meets(option["if"], state) and world.talk_once(option["id"]):
			return
	save()


func _on_puzzle_solved(zone: String) -> void:
	state.set_flag("puzzle_" + zone)
	_sync_party()
	world.talk_once("aprende_" + zone)
	save()


func _on_puzzle_failed(count: int, zone: String) -> void:
	if count % FAILS_FOR_HINT == 0:
		world.talk.call_deferred("atasco_" + zone)
