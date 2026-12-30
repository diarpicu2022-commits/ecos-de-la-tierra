class_name GameFlow
extends Node

## El paso mundo ↔ combate (contrato «Persiana», docs/ux/anexos/
## 2026-10-28-encuentros.md, §3 a §5).
##
## Al tocar al monstruo: la persiana se cierra desde su fila y desde el lado
## de quien empieza, el mundo se para y se oculta, entra «Ceniza y Brasa» con
## el grupo de `GameState` y el monstruo de la región, y la persiana se abre.
## Al terminar y confirmar: la persiana se cierra, vuelve el mundo y se abre.
##
## - Victoria: el monstruo ya no está, la persiana se abre sobre la zona aún
##   enferma y la ola de purificación sale de la casilla del combate.
## - Huida: el monstruo sigue ahí, se rinde, e Ilan tiene DUR_FLEE_GRACE sin
##   contacto posible.
## - Derrota: vuelta a la casilla de llegada a la zona con el grupo a 1 PV,
##   salvo en la historia, donde vuelve a la mitad.

signal battle_over(result: Enums.BattleResult)

## Tiempo en que el desenlace no se puede cerrar: quien viene pulsando Enter
## para pasar el registro no se lo salta sin verlo.
const RESULT_HOLD := 1.0
## Cada cuántos cuadros se mira si Ilan pisa lo sano o lo enfermo, para el ambiente.
const AMBIENT_CHECK_FRAMES := 30

## Combate de `Encounters` por zona.
const ZONE_ENCOUNTER := {"ashen_forest": 0, "tar_basin": 1, "broken_coast": 2,
	"withered_plain": 3, "waning_peak": 4, "greed_crypt": 5}

@export var start_zone := "valdehoja"
@export var start_cell := Vector2i(40, 31)
## La partida de verdad abre con la llamada de Yara. Las pruebas no la quieren.
@export var play_opening := false
## Demo hasta el primer jefe. Las pruebas no la quieren.
@export var demo := false
## La historia completa: compañeros que se unen, puzzles, decisiones, guardado y
## final (`WorldStory`). Las pruebas de una sola parte no la encienden.
@export var story := false
## Conversación tras purificar cada zona, si la tiene.
const AFTER_PURIFY := {"ashen_forest": "bosque_purificado"}
const STORY_AFTER_PURIFY := {"ashen_forest": "bosque_purificado", "tar_basin": "cuenca_purificada",
	"broken_coast": "costa_purificada", "withered_plain": "llanura_purificada",
	"waning_peak": "cumbre_purificada", "greed_crypt": "cripta_purificada"}
## Lo que mueve la sintonía del grupo cada acierto y cada fallo ante la causa.
const TUNE_GOOD := 0.06
const TUNE_BAD := -0.01
## Segundos tras un fallo antes de que el ave hable: no pisa el aviso del combate.
const HINT_DELAY := 1.2

## Combate de acción en el mapa, contrato «Tajo» (docs/ux/anexos/
## 2026-11-04-combate-accion.md). Apagado, se pelea por turnos como antes.
@export var action_combat := false
## La partida empieza en la pantalla de título, sobre Valdehoja real.
## Las pruebas arrancan directo en el mapa.
@export var show_title := false
## Casilla sobre la que se queda la cámara del título: la plaza.
const TITLE_CELL := Vector2i(42, 22)

var world := WorldRoot.new()
var blinds := BattleBlinds.new()
var screen: BattleScreen = null
var result: int = -1
## Ventaja del último contacto y lado del que se cerró la persiana.
var advantage := MapMonster.Advantage.NONE
var awaiting_confirm := false
## Casilla del monstruo al tocarlo: de ahí sale la ola si se gana.
var battle_cell := Vector2i.ZERO

var _battle_layer := CanvasLayer.new()
var action: ActionCombat = null
var action_hud := ActionHud.new()
var title := TitleScreen.new()
var world_story: WorldStory = null
var notebook := FieldNotebook.new()
var ending: StoryEnding = null
var playing := false
var _hint_pending := false
var _enemy: Monster = null
var _purified_at: Callable
var _ambient_frame := 0
## Durante la ola, el ambiente ya va abierto aunque la zona aún no conste purificada.
var _waving := false


func _ready() -> void:
	world.start_zone = start_zone
	world.start_cell = start_cell
	world.demo = demo
	if story:
		GameOptions.load_all()
		_load_saved()
	add_child(world)
	_battle_layer.layer = 15
	add_child(_battle_layer)
	action_hud.visible = false
	_battle_layer.add_child(action_hud)
	var blinds_layer := CanvasLayer.new()
	blinds_layer.layer = 20
	blinds_layer.add_child(blinds)
	add_child(blinds_layer)
	if story:
		world_story = WorldStory.new()
		add_child(world_story)
		world_story.setup(world, get_node("/root/GameState"))
		var paper := CanvasLayer.new()
		paper.layer = 16
		paper.process_mode = Node.PROCESS_MODE_ALWAYS
		paper.add_child(notebook)
		add_child(paper)
		notebook.title_requested.connect(back_to_title)
		notebook.travel_requested.connect(_on_travel)
		notebook.story = world_story
		world.dialogue.finished.connect(_on_talk_finished)
	world.encounter.connect(_on_encounter)
	world.zone_changed.connect(_on_zone_changed)
	_on_zone_changed(world.zone_id)
	GameAudio.start_ambient(_cell_is_alive())
	GameAudio.play_music("music_world")
	if show_title:
		_open_title()
		return
	playing = true
	if world_story != null:
		world_story._on_zone_changed(world.zone_id)
	if play_opening:
		await get_tree().process_frame
		world.try_opening_talk()


func _open_title() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 18
	layer.add_child(title)
	add_child(layer)
	title.has_story = story
	title.started.connect(_begin_game)
	title.continued.connect(_continue_game)
	title.quit_requested.connect(func(): get_tree().quit())
	_show_title()


## Valdehoja detrás y el menú delante. La partida guardada ya está puesta en
## `GameState`: el título enseña lo que se ha devuelto.
func _show_title() -> void:
	playing = false
	world.body.input_enabled = false
	world.body.visible = false
	world.label.visible = false
	world.body.global_position = Vector2(WorldRoot.feet_of(TITLE_CELL))
	world.camera.snap_to_target()
	title.open()


## «Nueva partida»: Ilan aparece en su sitio y empieza la llamada de Yara.
func _begin_game() -> void:
	if world_story != null:
		SaveGame.set_aside_if_damaged()
		get_node("/root/GameState").reset()
		world_story.autosave = true
	world.body.facing = Vector2i.DOWN
	world.enter_zone(start_zone, start_cell)
	_enter_play()
	if play_opening:
		await get_tree().process_frame
		world.try_opening_talk()


## «Continuar»: donde se guardó, y con lo que quedara por oír.
func _continue_game() -> void:
	var d := SaveGame.read()
	if d.is_empty():
		_show_title()
		return
	var state := get_node("/root/GameState")
	SaveGame.apply(d, state)
	world.body.facing = state.facing
	world_story.autosave = true
	world.enter_zone(d["zone"], Vector2i(int(d["cell"][0]), int(d["cell"][1])))
	_enter_play()
	await get_tree().process_frame
	if world.try_opening_talk() == "":
		world.try_arrival_talk()


func _enter_play() -> void:
	playing = true
	world.body.visible = true
	world.label.visible = true
	world.body.input_enabled = true


func _load_saved() -> void:
	var d := SaveGame.read()
	if not d.is_empty():
		SaveGame.apply(d, get_node("/root/GameState"))


## Guarda y vuelve al título, con fundido.
func back_to_title(with_save := true) -> void:
	if world_story == null:
		return
	if with_save:
		world_story.save(true)
	world_story.autosave = false
	notebook.close()
	world.body.input_enabled = false
	playing = false
	var tween := create_tween()
	tween.tween_property(world.curtain, "modulate:a", 1.0, DesignTokens.DUR_ZONE_FADE * 2.0)
	await tween.finished
	GameAudio.play_music("music_world")
	world.enter_zone(start_zone, TITLE_CELL)
	world_story.hud.clear()
	_show_title()
	world.curtain.modulate.a = 0.0


## La conversación tras la Sombra abre el final.
func _on_talk_finished(id: String) -> void:
	if id != "cripta_purificada" or ending != null:
		return
	playing = false
	ending = StoryEnding.new()
	add_child(ending)
	ending.finished.connect(_on_ending_finished)
	ending.start.call_deferred(world, get_node("/root/GameState"), world_story)


func _on_ending_finished() -> void:
	ending.queue_free()
	ending = null
	back_to_title(false)


## De un semillero a otro, con el fundido de siempre.
func _on_travel(zone: String) -> void:
	notebook.close()
	GameAudio.play("save")
	world_story.save()
	world.travel(zone, WorldGuide.beside_seedbed(zone))


func can_open_notebook() -> bool:
	return world_story != null and playing and action == null and ending == null and not notebook.is_open \
		and world.body.input_enabled and not world.dialogue.is_running() and world.fade == WorldRoot.Fade.NONE


func _on_zone_changed(zone_id: String) -> void:
	if action != null and action.running:
		action.abort()
	_purified_at = WorldDecor.purified_lookup(zone_id, get_node("/root/GameState"))


func _cell_is_alive() -> bool:
	return _purified_at.call(MapMonster.cell_of(Vector2i(world.body.global_position)))


## En Valdehoja, cada parte tiene su estado: el ambiente sigue a la casilla de Ilan.
func _physics_process(_delta: float) -> void:
	_ambient_frame += 1
	if _ambient_frame % AMBIENT_CHECK_FRAMES == 0 and screen == null and not _waving:
		GameAudio.set_alive(_cell_is_alive())


func _on_encounter(adv: MapMonster.Advantage) -> void:
	advantage = adv
	if action_combat:
		_start_action(adv)
		return
	GameAudio.play("blinds")
	GameAudio.play_music("music_battle")
	GameAudio.set_in_battle(true)
	battle_cell = world.monster.cell
	var xf := world.get_viewport().get_canvas_transform()
	var mon_at := xf * world.monster.position
	var ilan_x := (xf * world.body.global_position).x
	var ilan_side: int = BattleBlinds.Side.LEFT if ilan_x < mon_at.x else BattleBlinds.Side.RIGHT
	var mon_side: int = BattleBlinds.Side.RIGHT if ilan_side == BattleBlinds.Side.LEFT else BattleBlinds.Side.LEFT
	var from: int = BattleBlinds.Side.BOTH
	if adv == MapMonster.Advantage.PLAYER:
		from = ilan_side
	elif adv == MapMonster.Advantage.MONSTER:
		from = mon_side
	blinds.close(int(mon_at.y) - DesignTokens.TILE_SIZE / 2, from)
	await blinds.finished
	world.visible = false
	world.process_mode = Node.PROCESS_MODE_DISABLED
	_start_battle()
	blinds.open()
	await blinds.finished


func _start_battle() -> void:
	var index: int = ZONE_ENCOUNTER[world.zone_id]
	var state := get_node("/root/GameState")
	state.ensure_party(index)
	result = -1
	screen = BattleScreen.new()
	screen.region = world.zone_id
	screen.companions_auto = true
	screen.continue_hint = "Enter para continuar"
	screen.minds = state.party_minds
	screen.sync = state.party_sync
	_battle_layer.add_child(screen)
	screen.battle_finished.connect(_on_finished)
	_enemy = Encounters.build_monster(index)
	add_child(_enemy)
	var players: Array[Combatant] = []
	for c in state.party:
		players.append(c)
	var enemies: Array[Combatant] = [_enemy]
	var opening := -1
	if advantage == MapMonster.Advantage.PLAYER:
		opening = Enums.Team.PLAYER
	elif advantage == MapMonster.Advantage.MONSTER:
		opening = Enums.Team.ENEMY
	screen.start_battle(players, enemies, state.bag, opening)


## La pelea empieza donde se tocaron: sin persiana y sin pantalla aparte.
func _start_action(adv: MapMonster.Advantage) -> void:
	var index: int = ZONE_ENCOUNTER[world.zone_id]
	var state := get_node("/root/GameState")
	if world_story == null:
		state.ensure_party(index)
	else:
		state.sync_story_party()
		world_story.set_fighting(true)
	GameAudio.play_music("music_shadow" if world.zone_id == Story.CRYPT and story else "music_battle")
	GameAudio.set_in_battle(true)
	world.label.visible = false
	# El contacto para a Ilan (WorldRoot._on_contact), como necesita la
	# persiana. Aquí se pelea en el mapa: Ilan tiene que seguir moviéndose.
	world.body.input_enabled = true
	_enemy = Encounters.build_monster(index)
	add_child(_enemy)
	action = ActionCombat.new()
	add_child(action)
	if world_story != null:
		action.needs_knowledge = true
		action.support = true
		action.sync = state.party_sync
		action.ally = Story.rasgo_ending(state) == Story.Ending.ALLY
		action.foe_partner = Story.rasgo_ending(state) == Story.Ending.ENEMY
		action.judged.connect(_on_judged)
	action.finished.connect(_on_action_finished)
	action.start(world, action_hud, _enemy, state.party, state.bag, adv)


## Cada acierto y cada fallo ante la causa afinan al grupo y a las pistas.
func _on_judged(good: bool) -> void:
	var state := get_node("/root/GameState")
	state.party_sync = clampf(state.party_sync + (TUNE_GOOD if good else TUNE_BAD), 0.0, 1.0)
	action.sync = state.party_sync
	HintModel.record(state, world.zone_id, HintModel.GOOD if good else HintModel.BAD)
	if good or _hint_pending:
		return
	var hint := HintModel.next(state, world.zone_id)
	if hint == "":
		return
	_hint_pending = true
	await get_tree().create_timer(HINT_DELAY).timeout
	_hint_pending = false
	if action != null and action.running:
		var lines := PackedStringArray(["El ave de Yara:"])
		lines.append_array(notebook.fold(hint, 420.0))
		action.toast.emit(lines)


## El desenlace se deja leer y después vuelve el mundo, como al dejar el combate
## por turnos: victoria con la ola, derrota a la entrada y huida con gracia.
func _on_action_finished(r: Enums.BattleResult) -> void:
	result = r
	battle_cell = world.monster.cell if world.monster != null else battle_cell
	world.body.input_enabled = false
	await get_tree().create_timer(RESULT_HOLD).timeout
	var state := get_node("/root/GameState")
	var talk_after := ""
	var defeat_hint := ""
	GameAudio.play_music("music_world")
	GameAudio.set_in_battle(false)
	match r:
		Enums.BattleResult.VICTORY:
			if world.monster != null:
				var body_node := world.solids.get_node_or_null("solid_" + world.monster.name)
				if body_node != null:
					body_node.queue_free()
				world.monster.queue_free()
				world.monster = null
			GameAudio.play("wave")
			_waving = true
			if world_story != null:
				world_story.critters.release_all()
			GameAudio.set_alive(true)
			await world.purify_wave(battle_cell)
			_waving = false
			if world_story != null:
				for c in state.party:
					c.add_experience(Character.EXPERIENCE_PER_LEVEL)
				world_story.save()
			var after: Dictionary = STORY_AFTER_PURIFY if story else AFTER_PURIFY
			if after.has(world.zone_id):
				talk_after = after[world.zone_id]
		Enums.BattleResult.DEFEAT:
			for c in state.party:
				c.hp = maxi(1, c.max_hp / 2) if story else 1
				if story:
					c.energy = c.max_energy
			world.enter_zone(world.zone_id, world.arrival_cell)
			if story:
				HintModel.record(state, world.zone_id, HintModel.DEFEATED)
				defeat_hint = HintModel.next(state, world.zone_id)
		Enums.BattleResult.FLED:
			if world.monster != null:
				world.monster.force(MapMonster.State.GIVE_UP)
				world.monster.grace_frames = roundi(DesignTokens.DUR_FLEE_GRACE
					* Engine.physics_ticks_per_second)
				world.monster.active = true
	action.cleanup()
	action.queue_free()
	action = null
	action_hud.visible = false
	if _enemy != null:
		_enemy.queue_free()
		_enemy = null
	world.body.input_enabled = true
	if world_story != null:
		world_story.set_fighting(false)
	if talk_after != "":
		world.talk_once(talk_after)
	elif defeat_hint != "":
		world.talk_lines("pista_yara", [{"who": "yara_ave", "mood": "neutral", "text": defeat_hint}])
	battle_over.emit(r)


func _on_finished(r: Enums.BattleResult) -> void:
	result = r
	await get_tree().create_timer(RESULT_HOLD).timeout
	if screen != null:
		awaiting_confirm = true


func _unhandled_input(event: InputEvent) -> void:
	if awaiting_confirm and event.is_action_pressed("confirm"):
		get_viewport().set_input_as_handled()
		leave_battle()
	elif (event.is_action_pressed("notebook") or event.is_action_pressed("cancel")) and can_open_notebook():
		get_viewport().set_input_as_handled()
		notebook.open(get_node("/root/GameState"))


## Vuelve al mundo con el desenlace. Lo llama `confirm`; la prueba, a mano.
func leave_battle() -> void:
	awaiting_confirm = false
	GameAudio.play("blinds")
	GameAudio.play_music("music_world")
	GameAudio.set_in_battle(false)
	if screen != null and screen._manager != null:
		get_node("/root/GameState").party_sync = screen._manager.sync
	blinds.close(int(blinds.size.y / 2), blinds.side)
	await blinds.finished
	if screen != null:
		screen.queue_free()
		screen = null
	if _enemy != null:
		_enemy.queue_free()
		_enemy = null
	world.visible = true
	world.process_mode = Node.PROCESS_MODE_INHERIT
	var state := get_node("/root/GameState")
	var zone := world.zone_id
	match result:
		Enums.BattleResult.VICTORY:
			# El monstruo se va con el combate; la zona sigue enferma hasta la ola.
			if world.monster != null:
				var body_node := world.solids.get_node_or_null("solid_" + world.monster.name)
				if body_node != null:
					body_node.queue_free()
				world.monster.queue_free()
				world.monster = null
		Enums.BattleResult.FLED:
			if world.monster != null:
				world.monster.force(MapMonster.State.GIVE_UP)
		Enums.BattleResult.DEFEAT:
			for c in state.party:
				c.hp = 1
			world.enter_zone(zone, world.arrival_cell)
	blinds.open()
	await blinds.finished
	if result == Enums.BattleResult.VICTORY:
		GameAudio.play("wave")
		_waving = true
		GameAudio.set_alive(true)
		await world.purify_wave(battle_cell)
		_waving = false
	# Solo con el mundo entero a la vista: la gracia no se gasta tras la persiana.
	world.body.input_enabled = true
	if result == Enums.BattleResult.FLED and world.monster != null:
		world.monster.grace_frames = roundi(DesignTokens.DUR_FLEE_GRACE
			* Engine.physics_ticks_per_second)
		world.monster.active = true
	battle_over.emit(result)
