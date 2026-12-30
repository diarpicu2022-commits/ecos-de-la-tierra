extends Node

## Lo que hay fuera del camino: semillas, encargos, criaturas, mapa, viaje entre
## semilleros y lo que se siente en un golpe.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_explore.tscn
##
## Con ventana escribe docs/ux/capturas/2026-12-30-explorar *.png.

const OUT := "res://docs/ux/capturas/2026-12-30-explorar %s.png"
const DIRS := [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

var _pass := 0
var _fail := 0
var state: Node = null
var flow: GameFlow = null
var world: WorldRoot = null
var story: WorldStory = null


func _check(label: String, ok: bool) -> void:
	if ok:
		_pass += 1
		print("  OK    " + label)
	else:
		_fail += 1
		printerr("  FALLA " + label)


func _frame(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame


func _shot(tag: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT % tag))


func _tap(action: String) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame


## De pie junto a `cell` y mirándola.
func _beside(cell: Vector2i) -> void:
	for d in DIRS:
		if story.critters._free_at(Vector2(WorldRoot.feet_of(cell - d))):
			world.body.global_position = Vector2(WorldRoot.feet_of(cell - d))
			world.body.facing = d
			world.camera.snap_to_target()
			await _frame(2)
			return


func _go(zone: String, cell := Vector2i(2, 2)) -> void:
	world.enter_zone(zone, cell)
	world.label.visible = false
	world.body.input_enabled = true
	await _frame(3)


func _ready() -> void:
	SaveGame.path = "user://prueba explorar.json"
	GameOptions.path = "user://prueba opciones explorar.json"
	SaveGame.delete()
	seed(5)
	state = get_node("/root/GameState")
	state.reset()
	flow = load("res://scenes/game.tscn").instantiate()
	add_child(flow)
	await _frame(4)
	world = flow.world
	story = flow.world_story
	flow.title.active = false
	flow.title.visible = false
	flow.playing = true
	world.body.visible = true
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WorldStory.DATA))
	for id in ["yara_llamada", "yara_inicio"]:
		state.set_flag("heard_" + id)
	for group in ["arrive", "after"]:
		for list in data[group].values():
			for o in list:
				state.set_flag("heard_" + o["id"])
	await _seeds()
	await _errands()
	await _critters()
	await _map()
	await _impact()
	SaveGame.delete()
	print("\n%d de %d OK" % [_pass, _pass + _fail])
	get_tree().quit(1 if _fail else 0)


func _seeds() -> void:
	print("Semillas")
	for zone in Story.REGIONS:
		await _go(zone, ZoneRules.cell_of(ZoneRules.load_exits().filter(func(e): return e["to"] == zone)[0], "to_cell"))
		var ilan: Character = state.party[0]
		var before := ilan.max_hp
		var ok := true
		for item in story.finds.seeds(zone):
			await _beside(WorldFinds.cell_of(item))
			ok = ok and story.hud.verb == "Recoger"
			if item["id"] == zone + "_2":
				story.critters.set_active(false)
				story.critters.set_active(true)
				await _shot("claro " + zone)
			await _tap("confirm")
			ok = ok and story.finds.found(item)
		_check("%s: las tres se recogen con Enter y dan %d de vida" % [zone, WorldFinds.ROOTS_HP], ok
			and ilan.max_hp == before + WorldFinds.ROOTS_HP)
	var suri: Character = state.party[-1]
	_check("quien se unió al final tiene la vida de todas", suri.max_hp >= Encounters._build_character("suri").max_hp + WorldFinds.ROOTS_HP * 4)
	await _go("valdehoja", Vector2i(85, 24))
	var grown := world.entities.get_children().filter(func(n): return n.name.begins_with("story_brote_")).size()
	_check("los cinco brotes crecen en el jardín de Yara", grown == 5)
	await _frame(4)
	await _shot("jardin")


func _errands() -> void:
	print("\nEncargos")
	var who := {"npc_tito": ["tito", "cometa", "ashen_forest"], "npc_aurelio": ["aurelio", "cencerro", "tar_basin"],
		"npc_pescadora": ["pescadora", "caracola", "broken_coast"], "npc_rosa": ["rosa", "mazorca", "withered_plain"],
		"npc_julian": ["julian", "flauta", "waning_peak"]}
	for npc in who:
		var w: Array = who[npc]
		var key: String = "valdehoja:" + npc
		var steps := [story.talk_id(key)]
		state.set_flag("heard_" + steps[0])
		steps.append(story.talk_id(key))
		state.set_flag("heard_" + steps[1])
		var asked: bool = steps[1] == w[0] + "_pide" and flow.notebook != null
		flow.notebook._state = state
		var noted: bool = flow.notebook._errand(w[2]).begins_with("Encargo: ")
		await _go(w[2])
		var item: Dictionary = story.finds.items(w[2]).filter(func(i): return i["id"] == w[1])[0]
		await _beside(WorldFinds.cell_of(item))
		await _tap("confirm")
		await _go("valdehoja", Vector2i(40, 31))
		var thanks: String = story.talk_id(key)
		var bag: int = state.bag.get_all().map(func(i): return state.bag.get_amount(i)).reduce(func(a, b): return a + b, 0)
		state.set_flag("heard_" + thanks)
		story.after_dialogue(thanks)
		var bag_after: int = state.bag.get_all().map(func(i): return state.bag.get_amount(i)).reduce(func(a, b): return a + b, 0)
		_check("%s lo pide, se anota, se halla y lo agradece" % w[0], asked and noted and thanks == "%s_%s" % [w[0], w[1]]
			and bag_after > bag and story.talk_id(key) != thanks and flow.notebook._errand(w[2]) == "")


func _critters() -> void:
	print("\nCriaturas")
	await _go("ashen_forest", Vector2i(24, 16))
	var k := story.critters
	_check("hay cinco en la región enferma", k.list.size() == 5)
	var ilan: Character = state.party[0]
	ilan.hp = ilan.max_hp
	var one: Dictionary = k.list[2]
	world.body.global_position = one["sprite"].position + Vector2(36, 0)
	world.body.facing = Vector2i.LEFT
	world.camera.snap_to_target()
	var low := 0
	var shot := false
	for i in 400:
		await _frame()
		low += int(one["mood"] == WorldCritters.Mood.WINDUP)
		if one["mood"] == WorldCritters.Mood.WINDUP and not shot and i > 30:
			shot = true
			await _shot("criatura")
		if ilan.hp < ilan.max_hp:
			break
	_check("avisa agachándose %d cuadros antes de tocar" % low, low >= WorldCritters.WINDUP_FRAMES - 1 and ilan.hp == ilan.max_hp - WorldCritters.DAMAGE)
	await _frame(6)
	await _shot("criatura toca")
	ilan.hp = 3
	k.safe = 0
	k._touch()
	k.safe = 0
	k._touch()
	_check("nunca quita la última vida", ilan.hp == 1)
	var hits := 0
	var guard := 0
	while one in k.list and guard < 400:
		guard += 1
		world.body.global_position = one["sprite"].position + Vector2(20, 0)
		hits += int(k.attack())
		await _frame()
	await _frame(12)
	await _shot("criatura libre")
	_check("se suelta con %d golpes y alivia" % hits, hits == WorldCritters.HITS and ilan.hp > 1)
	world.dialogue.start("tito_pide")
	_check("mientras se habla no se golpea", not k._can_play())
	while world.dialogue.is_running():
		world.dialogue.box.confirm()
		await get_tree().process_frame
	world.body.input_enabled = true
	k.release_all()
	_check("al sanar la región se sueltan todas", k.list.is_empty())
	state.set_zone_purified("ashen_forest")
	await _go("ashen_forest", Vector2i(24, 16))
	_check("y en la región sana no vuelve ninguna", k.list.is_empty())


func _map() -> void:
	print("\nMapa y viaje")
	state.flags.erase("map_tar_basin")
	await _go("tar_basin", Vector2i(75, 1))
	await _frame(4)
	var a := WorldGuide.seen(state, "tar_basin").count("1")
	_check("al llegar solo se ve lo cercano (%d bloques)" % a, a > 4 and a < 60 and not WorldGuide.is_seen(state, "tar_basin", Vector2i(17, 16)))
	_check("la región sana se ve entera", WorldGuide.is_seen(state, "ashen_forest", Vector2i(130, 2)))
	for zone in Story.REGIONS + [Story.HOME]:
		var bed := WorldGuide.beside_seedbed(zone)
		_check("%s: semillero con sitio al lado y meta en el mapa" % zone, bed.x >= 0 and (WorldGuide.goal(state, zone).x >= 0))
	await _tap("notebook")
	await _frame(12)
	_check("M abre por el mapa de aquí", flow.notebook.tab == 0 and flow.notebook._zones()[flow.notebook.focused] == "tar_basin")
	await _shot("mapa cuenca")
	await _tap("move_up")
	await _shot("mapa bosque")
	await _tap("confirm")
	_check("lejos de un semillero no se viaja", flow.notebook.is_open and flow.notebook.notice != "")
	await _tap("notebook")
	await _frame(12)
	world.body.global_position = Vector2(WorldRoot.feet_of(WorldGuide.beside_seedbed("tar_basin")))
	await _frame(2)
	await _tap("notebook")
	await _tap("move_up")
	await _frame(12)
	await _shot("mapa viaje")
	await _tap("confirm")
	var dark := 0.0
	var steps := 0
	for i in 90:
		await _frame()
		dark = maxf(dark, world.curtain.modulate.a)
		steps += int(world.curtain.modulate.a > 0.05 and world.curtain.modulate.a < 0.95)
	_check("junto a uno sí, con fundido (%d cuadros intermedios)" % steps, world.zone_id == "ashen_forest" and dark == 1.0 and steps > 6)
	_check("y se llega junto al semillero, con el control puesto", story.near_seedbed() and world.body.input_enabled)
	world.label.visible = false
	flow.notebook.open(state, 0)
	flow.notebook.focused = flow.notebook._zones().find("valdehoja")
	flow.notebook._load_map()
	flow.notebook.queue_redraw()
	await _frame(12)
	await _shot("mapa valdehoja")
	flow.notebook._show_tab(4)
	await _frame(4)
	await _shot("ecos")
	flow.notebook.close()
	await _frame(12)


func _impact() -> void:
	print("\nLo que se siente")
	for calm in [false, true]:
		DesignTokens.reduced_motion = calm
		await _go("tar_basin", Vector2i(75, 1))
		var m := world.monster
		world.body.global_position = m.position + Vector2(-34, 0)
		world.body.facing = Vector2i.RIGHT
		world.camera.snap_to_target()
		flow._on_encounter(MapMonster.Advantage.PLAYER)
		await _frame(8)
		var act := flow.action
		var hp := act.monster.hp
		act.attack()
		var moved := 0.0
		var stop := act._stop
		for i in 14:
			await _frame()
			moved = maxf(moved, absf(world.camera.offset.x))
			if i == 3 and not calm:
				await _shot("golpe")
		if calm:
			_check("con movimiento reducido no hay sacudida ni parón", moved == 0.0 and stop == 0)
		else:
			_check("el tajo para %d cuadros y sacude %d px" % [stop, int(moved)], stop == ActionCombat.STOP_HIT and moved == 2.0)
		await _frame(20)
		_check("y todo vuelve a su sitio", world.camera.offset == Vector2.ZERO and world.body.is_physics_processing()
			and act.monster.hp <= hp)
		act.abort()
		await _frame(100)
	DesignTokens.reduced_motion = false
