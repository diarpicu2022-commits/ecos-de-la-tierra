extends Node

## Lo que rodea a la partida: guardado, opciones, cuaderno, condiciones de la
## historia, pistas de Yara y que la fuerza bruta no gane en ninguna región.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_extras.tscn -- menus
##
## Cuatro partes, que se pueden correr a la vez: `menus`, `fuerza`, `peleas` (con
## capturas de cada combate) y `final`. Sin argumento, todas.
##
## Con ventana escribe docs/ux/capturas/2026-12-30-*.png. Usa sus propios archivos.

const OUT := "res://docs/ux/capturas/2026-12-30-%s.png"

var _pass := 0
var _fail := 0
var state: Node = null
var flow: GameFlow = null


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


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _seed(until: String, acts := 5) -> void:
	state.reset()
	var n := 0
	for z in Story.REGIONS:
		if z == until:
			break
		for f in ["visited_", "puzzle_", "purified_"]:
			state.set_flag(f + z)
		state.set_flag("act_" + z, n < acts)
		n += 1
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WorldStory.DATA))
	for id in ["yara_llamada", "yara_inicio"]:
		state.set_flag("heard_" + id)
	for group in ["arrive", "after"]:
		for list in data[group].values():
			for o in list:
				state.set_flag("heard_" + o["id"])
	state.sync_story_party()
	state.add_item("Hierba de Valdehoja", 3)
	state.add_item("Agua Purificada", 2)
	state.add_item("Ración de Campo", 2)


func _ready() -> void:
	var only := " ".join(OS.get_cmdline_user_args())
	SaveGame.path = "user://prueba extras %s.json" % only
	GameOptions.path = "user://prueba opciones extras %s.json" % only
	SaveGame.delete()
	state = get_node("/root/GameState")
	if only in ["", "menus"]:
		await _menus()
	if only in ["", "fuerza"]:
		await _brute_force(14.0)
	if only in ["", "peleas"]:
		await _brute_force(6.0)
	if only in ["", "final"]:
		await _ending()
	SaveGame.delete()
	if FileAccess.file_exists(GameOptions.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameOptions.path))
	print("\n%d de %d OK" % [_pass, _pass + _fail])
	get_tree().quit(1 if _fail else 0)


func _menus() -> void:
	_story_rules()
	_save_round_trip()
	_save_damaged()
	_hints()
	await _options()
	await _notebook_and_title()


func _story_rules() -> void:
	print("Los tres finales de Rasgo")
	var count := {0: 0, 1: 0, 2: 0}
	var wrong := 0
	for mask in 32:
		state.reset()
		var favor := 0
		for i in 5:
			var on := bool(mask >> i & 1)
			favor += int(on)
			state.set_flag("act_" + Story.REGIONS[i], on)
		var got := Story.rasgo_ending(state)
		var want := Story.Ending.ALLY if favor >= 4 else (Story.Ending.RETREAT if favor >= 2 else Story.Ending.ENEMY)
		wrong += int(got != want)
		count[int(got)] += 1
	_check("las 32 combinaciones dan el final que toca (%s)" % [count], wrong == 0 and count.values().min() > 0)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WorldStory.DATA))
	var ids := []
	for group in ["talk", "arrive", "after"]:
		for list in data[group].values():
			for o in list:
				ids.append(o["id"])
	for id in GameFlow.STORY_AFTER_PURIFY.values():
		ids.append(id)
	for z in Story.REGIONS:
		ids.append_array(["aprende_" + z, "atasco_" + z])
	var missing := ids.filter(func(i): return not FileAccess.file_exists("res://data/dialogue/%s.json" % i))
	_check("las %d conversaciones citadas existen" % ids.size(), missing.is_empty())


func _save_round_trip() -> void:
	print("\nGuardar y continuar")
	_seed("waning_peak", 3)
	state.party[1].hp = 7
	state.party_sync = 0.8
	var before := JSON.stringify(SaveGame.to_dict(state, "withered_plain", Vector2i(10, 15)))
	_check("se escribe", SaveGame.write(state, "withered_plain", Vector2i(10, 15)) and SaveGame.status() == SaveGame.Status.OK)
	var d := SaveGame.read()
	SaveGame.apply(d, state)
	var after := JSON.stringify(SaveGame.to_dict(state, d["zone"], Vector2i(int(d["cell"][0]), int(d["cell"][1]))))
	_check("al leerla, todo queda igual: grupo, bolsa, banderas y sintonía", before == after)


func _save_damaged() -> void:
	print("\nPartida dañada")
	var good := FileAccess.get_file_as_string(SaveGame.path)
	var cases := {"cortada a la mitad": good.left(good.length() / 2), "vacía": "", "de otra versión": good.replace("\"version\": 1", "\"version\": 99"),
		"en una zona que no existe": good.replace("\"zone\": \"withered_plain\"", "\"zone\": \"luna\""), "que no es un objeto": "[1, 2]"}
	for name_ in cases:
		var f := FileAccess.open(SaveGame.path, FileAccess.WRITE)
		f.store_string(cases[name_])
		f.close()
		_check("%s: se detecta y no se usa" % name_, SaveGame.status() == SaveGame.Status.DAMAGED and SaveGame.read().is_empty())
	SaveGame.set_aside_if_damaged()
	var aside := SaveGame.path.get_basename() + " dañada.json"
	_check("se aparta sin borrarla", SaveGame.status() == SaveGame.Status.NONE and FileAccess.file_exists(aside))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(aside))


func _hints() -> void:
	print("\nPistas de Yara")
	state.reset()
	var given := []
	for i in 80:
		HintModel.record(state, "tar_basin", HintModel.BAD)
		var h := HintModel.next(state, "tar_basin")
		if h != "":
			given.append(h)
	_check("a quien se atasca, tres distintas y ninguna más (%d)" % given.size(), given.size() == 3
		and given[0] != given[1] and given[1] != given[2])
	state.reset()
	var none := true
	for i in 20:
		HintModel.record(state, "tar_basin", HintModel.GOOD)
		none = none and HintModel.next(state, "tar_basin") == ""
	_check("a quien acierta, ninguna", none)


func _options() -> void:
	print("\nOpciones")
	flow = load("res://scenes/game.tscn").instantiate()
	add_child(flow)
	await _frame(4)
	var t := flow.title
	await _shot("titulo nueva")
	t.focused = t.entries.find("Opciones")
	await _tap("confirm")
	await _frame(4)
	await _shot("opciones titulo")
	var o := t.options
	_check("se abren desde el título", t.showing == "Opciones" and o.visible)
	await _tap("move_left")
	_check("la música baja un paso y suena más bajo", GameOptions.volumes["Música"] == 7
		and is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Música")), GameAudio.LEVELS["Música"] - 3.0))
	o.focused = o.rows.find("Teclas")
	await _tap("confirm")
	await _tap("confirm")
	await _key(KEY_K)
	_check("atacar pasa a la K", GameOptions.key_label("attack") == "K")
	await _shot("opciones teclas")
	await _tap("confirm")
	await _key(KEY_C)
	_check("si la tecla ya era de otra, se intercambian", GameOptions.key_label("attack") == "C" and GameOptions.key_label("eco") == "K")
	await _tap("confirm")
	await _key(KEY_ENTER)
	_check("Enter no se puede asignar", GameOptions.key_label("attack") == "C" and o.notice != "")
	GameOptions.load_all()
	_check("se conservan al volver a abrir el juego", GameOptions.key_label("attack") == "C" and GameOptions.volumes["Música"] == 7)
	GameOptions.reset_keys()
	_check("y se restauran", GameOptions.key_label("attack") == "Z" and GameOptions.key_label("eco") == "C")
	GameOptions.volumes["Música"] = 8
	GameOptions.apply(false)
	await _tap("cancel")
	await _tap("cancel")
	_check("Esc vuelve al menú", t.showing == "" and t.active)


func _notebook_and_title() -> void:
	print("\nCuaderno")
	_seed("withered_plain", 2)
	state.set_flag("visited_withered_plain")
	SaveGame.write(state, "broken_coast", Vector2i(60, 29))
	flow.title.open()
	_check("con partida, «Continuar» va primero", flow.title.entries[0] == "Continuar")
	await _frame(4)
	await _shot("titulo continuar")
	flow.title.focused = 1
	await _tap("confirm")
	_check("«Nueva partida» pregunta antes de reemplazarla", flow.title.showing == TitleScreen.ASK and flow.title.active)
	await _shot("titulo reemplazar")
	await _tap("cancel")
	flow.title.focused = 0
	await _tap("confirm")
	await _frame(40)
	_check("se continúa donde se dejó", flow.world.zone_id == "broken_coast"
		and MapMonster.cell_of(Vector2i(flow.world.body.global_position)) == Vector2i(60, 29))
	_check("con la compañía detrás", is_instance_valid(flow.world_story.follower))
	await _tap("notebook")
	await _frame(12)
	var n := flow.notebook
	_check("M abre el cuaderno y el mundo se para", n.is_open and get_tree().paused)
	await _shot("cuaderno mapa")
	await _tap("move_right")
	await _shot("cuaderno grupo")
	var font: Font = load(DesignTokens.FONT_PATH)
	var missing := ""
	var literals: Array[String] = []
	var quoted := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"")
	for dir in ["res://src/ui/", "res://src/world/", "res://src/core/"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd") and file != "zone_rules.gd":
				for line in FileAccess.get_file_as_string(dir + file).split("\n"):
					if not line.strip_edges().begins_with("#"):
						for m in quoted.search_all(line):
							literals.append(m.get_string(1).c_unescape())
	for text in literals + Story.RETURNED.values() + Story.NAMES.values() + OptionsPanel.HELP.values() + [Story.objective(state)]:
		for ch in text:
			if ch.unicode_at(0) >= 32 and not font.has_char(ch.unicode_at(0)) and not ch in missing:
				missing += ch
	_check("la fuente tiene todos los caracteres (faltan: «%s»)" % missing, missing == "")
	state.party[0].hp = 20
	await _tap("move_right")
	_check("derecha pasa a Bolsa", n.tab == 2)
	await _tap("confirm")
	await _shot("cuaderno bolsa")
	var herbs: int = state.bag.get_amount(state.bag.get_all()[0])
	await _tap("confirm")
	_check("usar una hierba cura y la gasta", state.party[0].hp > 20 and state.bag.get_amount(state.bag.get_all()[0]) == herbs - 1)
	await _tap("cancel")
	await _tap("hero_next")
	await _frame(2)
	await _shot("cuaderno habilidades")
	await _tap("hero_next")
	await _frame(2)
	await _shot("cuaderno ecos")
	await _tap("hero_next")
	await _frame(2)
	_check("las opciones son las mismas", n.options.visible)
	await _shot("cuaderno opciones")
	await _tap("notebook")
	_check("M lo cierra y el mundo sigue", not n.is_open and not get_tree().paused)
	await _frame(10)
	for z in ["broken_coast", "tar_basin", "ashen_forest", "waning_peak", "withered_plain"]:
		state.flags.erase("puzzle_" + z)
		state.flags.erase("purified_" + z)
		var o: Array = flow.world_story._puzzles[z]["origin"]
		var rows: Array = flow.world_story._puzzles[z]["rows"]
		flow.world.enter_zone(z, Vector2i(int(o[0]) - 1, int(o[1]) + rows.size() - 1))
		flow.world.label.visible = false
		await _frame(30)
		await _shot("puzzle " + z)
	flow.world.enter_zone("valdehoja", Vector2i(40, 31))
	await _tap("notebook")
	await _key(KEY_T)
	await _frame(50)
	_check("T guarda y vuelve al título", flow.title.active and SaveGame.read().get("zone", "") == "valdehoja")


## Una decisión, el final y los créditos, con el menor movimiento posible en el
## segundo pase.
func _ending() -> void:
	print("\nDecisión y final")
	if flow == null:
		flow = load("res://scenes/game.tscn").instantiate()
		add_child(flow)
		await _frame(4)
	flow.title.visible = false
	flow.title.active = false
	_seed("waning_peak", 3)
	state.set_flag("visited_waning_peak")
	state.sync_story_party()
	state.take_item("Agua Purificada", 2)
	flow.world.enter_zone("waning_peak", Vector2i(64, 60))
	flow.world.body.visible = true
	flow.world.body.input_enabled = true
	flow.world.body.facing = Vector2i.DOWN
	flow.world.label.visible = false
	await _frame(3)
	var runner := flow.world.dialogue
	_check("se habla con Rasgo en el hielo", flow.world.try_talk() == "acto_waning_peak")
	while not runner.choice.visible:
		runner.box.confirm()
		await get_tree().process_frame
	await _frame(14)
	await _shot("decision")
	runner.choice.focused = 0
	await _tap("confirm")
	_check("lo que cuesta un objeto que no se tiene no se puede elegir", runner.choice.visible
		and not state.flags.has("act_waning_peak"))
	await _tap("move_down")
	await _tap("confirm")
	_check("la otra sí, y queda escrita", state.flags.get("act_waning_peak") == false)
	while runner.is_running():
		runner.box.confirm()
		await get_tree().process_frame
	for calm in [false, true]:
		DesignTokens.reduced_motion = calm
		_seed("")
		state.set_flag("visited_greed_crypt")
		state.set_zone_purified("greed_crypt")
		flow.playing = true
		flow._on_talk_finished("cripta_purificada")
		var seen := []
		var travelled := 0.0
		var last := Vector2.ZERO
		var guard := 0
		while flow.ending != null and guard < 60 * 120:
			guard += 1
			if runner.is_running():
				runner.box.confirm()
			var step := flow.ending.step
			if step >= 0 and not step in seen:
				seen.append(step)
				last = Vector2.ZERO
				await _frame(130)
				if not calm:
					await _shot("creditos %d" % (step + 1))
			if step >= 0 and flow.world.zone_id == StoryEnding.TOUR[step]["zone"]:
				var at := flow.world.body.global_position
				if last != Vector2.ZERO:
					travelled += last.distance_to(at)
				last = at
			await _frame()
		_check("los seis lugares de los créditos%s" % (" sin movimiento de cámara" if calm else ", con paseo"),
			seen.size() == 6 and (travelled == 0.0 if calm else travelled > 400.0))
		await _frame(40)
		_check("y se vuelve al título con todo sano", flow.title.active and state.is_zone_purified("valdehoja"))
		flow.title.active = false
		flow.title.visible = false
	DesignTokens.reduced_motion = false


## Solo tajo, sin parar, en cada región: el monstruo se rehace y nunca se purifica.
func _brute_force(seconds: float) -> void:
	print("\nLa fuerza bruta no gana")
	if flow == null:
		flow = load("res://scenes/game.tscn").instantiate()
		add_child(flow)
		await _frame(4)
	for zone in GameFlow.ZONE_ENCOUNTER:
		_seed(Story.CRYPT)
		state.flags.erase("purified_" + zone)
		flow.title.visible = false
		flow.title.active = false
		flow.world.enter_zone(zone, Vector2i(2, 2))
		flow.world.body.visible = true
		var m := flow.world.monster
		if m == null:
			_check("%s tiene monstruo" % zone, false)
			continue
		flow.world.body.global_position = m.position + Vector2(0, 24)
		flow._on_encounter(MapMonster.Advantage.NONE)
		flow.world.dialogue.box.visible = false
		var a := flow.action
		var hits := 0
		for i in roundi(60 * seconds):
			if a.attack():
				hits += 1
			for c in state.party:
				c.hp = c.max_hp
			if i == 60 * 5 and seconds < 10.0:
				a._begin_telegraph()
				await _frame(20)
				await _shot("pelea " + zone)
			await _frame()
		_check("%s: %d tajos y sigue en pie" % [zone, hits], hits > 10 and a.running and not state.is_zone_purified(zone))
		a.abort()
		await _frame(90)
