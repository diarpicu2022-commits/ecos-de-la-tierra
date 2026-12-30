extends Node

## La partida entera, jugada con teclas simuladas de principio a fin:
##
##   godot --headless --fixed-fps 60 --path . res://tools/verify_story.tscn -- aliado
##
## `aliado`, `retirada` o `enemigo` eligen el final. El jugador automático anda de
## verdad (camino más corto por lo transitable), habla, decide, resuelve los
## puzzles y pelea con las mismas acciones que una persona. No teletransporta.
## `desde=<región>` empieza en esa región con lo anterior hecho y se detiene al
## acabarla: sirve para probar las regiones a la vez. La partida entera es la que vale.
## La partida de prueba va en su propio archivo: no toca la de verdad.

const KEEP_ACTS := {"aliado": 5, "retirada": 2, "enemigo": 0}
const PUSHES := {
	"tar_basin": [[2, 3, 1, 0], [3, 3, 1, 0], [2, 1, 1, 0], [3, 1, 1, 0], [4, 1, 1, 0], [3, 4, 1, 0], [4, 4, 1, 0],
		[5, 4, 1, 0], [6, 4, 0, -1], [6, 3, 0, -1], [6, 2, -1, 0], [4, 3, 1, 0]],
	"broken_coast": [[2, 1, 0, 1], [2, 2, 0, 1], [2, 3, 0, 1], [2, 4, 1, 0], [3, 4, 1, 0], [4, 4, 0, 1], [4, 1, 0, 1],
		[4, 2, 0, 1], [4, 3, 0, 1], [4, 4, 1, 0], [5, 4, 1, 0], [6, 4, 0, 1], [6, 1, -1, 0], [5, 1, -1, 0], [4, 1, -1, 0],
		[3, 1, -1, 0], [2, 1, 0, 1], [2, 2, 0, 1], [2, 3, 0, 1], [2, 4, 0, 1]]}
const NEXT := {"valdehoja": "ashen_forest", "ashen_forest": "tar_basin", "tar_basin": "broken_coast",
	"broken_coast": "withered_plain", "withered_plain": "waning_peak", "waning_peak": "greed_crypt"}
const DIRS := {Vector2i.RIGHT: "move_right", Vector2i.LEFT: "move_left", Vector2i.DOWN: "move_down", Vector2i.UP: "move_up"}

var flow: GameFlow = null
var world: WorldRoot = null
var state: Node = null
var ending := "aliado"
var heard := {}
var frames := 0
var _pass := 0
var _fail := 0


func _check(label: String, ok: bool) -> void:
	if ok:
		_pass += 1
		print("  OK    " + label)
	else:
		_fail += 1
		printerr("  FALLA " + label)


func _physics_process(_delta: float) -> void:
	frames += 1


func _frame(n := 1) -> void:
	for i in n:
		await get_tree().physics_frame


func _tap(action: String) -> void:
	for pressed in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = pressed
		Input.parse_input_event(e)
		await _frame()


func _hold(dir: Vector2i, run := true) -> void:
	for d in DIRS:
		var on: bool = (d.x != 0 and d.x == dir.x) or (d.y != 0 and d.y == dir.y)
		if on:
			Input.action_press(DIRS[d])
		else:
			Input.action_release(DIRS[d])
	if run and dir != Vector2i.ZERO:
		Input.action_press("run")
	else:
		Input.action_release("run")


func _here() -> Vector2i:
	return MapMonster.cell_of(Vector2i(world.body.global_position))


# --- Andar -------------------------------------------------------------------------

func _blocked() -> Dictionary:
	var out := {}
	for n in world.solids.get_children():
		if n == world.body or not (n is CollisionObject2D) or n.is_queued_for_deletion():
			continue
		for shape in n.get_children():
			if not (shape is CollisionShape2D):
				continue
			var r := Rect2(shape.global_position - shape.shape.get_rect().size / 2, shape.shape.get_rect().size).grow(-1)
			for y in range(floori(r.position.y / 16), floori(r.end.y / 16) + 1):
				for x in range(floori(r.position.x / 16), floori(r.end.x / 16) + 1):
					out[Vector2i(x, y)] = true
	return out


func _path(goals: Array, avoid := {}) -> Array:
	var lines := ZoneRules.load_zone(world.zone_id)
	var blocked := _blocked()
	blocked.merge(avoid)
	var start := _here()
	var from := {start: start}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		if c in goals:
			var out := [c]
			while c != start:
				c = from[c]
				out.push_front(c)
			return out
		for d in DIRS:
			var n: Vector2i = c + d
			if from.has(n) or blocked.has(n) or n.y < 0 or n.y >= lines.size() or n.x < 0 or n.x >= lines[0].length() \
					or not ZoneRules.walkable(lines[n.y][n.x]):
				continue
			from[n] = c
			queue.append(n)
	return []


## Anda hasta la primera de `goals`. Si por el camino se abre una conversación, la
## atiende y sigue. Devuelve si llegó.
func _walk(goals: Array, avoid := {}) -> bool:
	var tries := 0
	while tries < 12:
		tries += 1
		if world.dialogue.is_running():
			await _talk_through()
		var path := _path(goals, avoid)
		if path.is_empty():
			_hold(Vector2i.ZERO)
			return false
		var stuck := false
		for c in path:
			var target := Vector2(WorldRoot.feet_of(c))
			var budget := 60
			while world.body.global_position.distance_to(target) > 2.0 or _here() != c:
				if flow.action == null and world.story.critters.list.any(func(k): return k["sprite"].position.distance_to(world.body.global_position) < WorldCritters.REACH):
					await _tap("attack")
				if world.dialogue.is_running() or flow.action != null or budget <= 0 or not world.body.input_enabled:
					stuck = true
					break
				var d := target - world.body.global_position
				var dir := Vector2i(signi(roundi(d.x)), signi(roundi(d.y)))
				if dir.x != 0 and dir.y != 0:
					dir = Vector2i(dir.x, 0) if absf(d.x) < absf(d.y) else Vector2i(0, dir.y)
				_hold(dir, absf(d.x if dir.x != 0 else d.y) > 2.0)
				budget -= 1
				await _frame()
			if stuck:
				break
		_hold(Vector2i.ZERO)
		await _frame()
		if flow.action != null:
			return false
		if not stuck:
			return true
	print("        atascado en %s (%s) camino de %s: input %s, diálogo %s, solidos %s" % [_here(), world.body.global_position,
		goals, world.body.input_enabled, world.dialogue.is_running(), _path(goals, avoid).slice(0, 3)])
	return false


## Mira hacia `dir` sin salirse de su casilla: primero se retira unos píxeles.
func _face(dir: Vector2i) -> void:
	for i in 3 if dir == Vector2i.DOWN else 0:
		_hold(-dir, false)
		await _frame()
	_hold(dir, false)
	await _frame()
	_hold(Vector2i.ZERO)
	await _frame()


## Se pone al lado de `cell`, la mira y pulsa confirmar.
func _use(cell: Vector2i, avoid := {}) -> bool:
	var goals := []
	for d in DIRS:
		goals.append(cell + d)
	if not await _walk(goals, avoid):
		return false
	await _face(cell - _here())
	await _tap("confirm")
	await _frame(2)
	return true


# --- Hablar y decidir -----------------------------------------------------------------

func _talk_through() -> void:
	_hold(Vector2i.ZERO)
	var guard := 0
	while world.dialogue.is_running() and guard < 4000:
		guard += 1
		heard[world.dialogue.conversation] = true
		if world.dialogue.choice.visible:
			await _decide()
		else:
			await _tap("confirm")
	await _frame(2)


func _acts() -> int:
	return Story.REGIONS.filter(func(z): return state.flags.has("act_" + z)).size()


func _decide() -> void:
	var panel := world.dialogue.choice
	var help: bool = _acts() < KEEP_ACTS[ending]
	if (panel.focused == 0) != help:
		await _tap("move_down")
	if not panel.affordable(panel.focused):
		await _tap("move_down")
	_check("«%s»: elige «%s»" % [world.dialogue.conversation, panel.label(panel.focused)], panel.affordable(panel.focused))
	await _tap("confirm")


func _entity(id: String) -> Vector2i:
	for child in world.entities.get_children():
		if child is Sprite2D and child.has_meta("decor_id") and child.get_meta("decor_id") == id and child.visible:
			return MapMonster.cell_of(Vector2i(child.position))
	return Vector2i(-1, -1)


func _talk_to(id: String) -> bool:
	var cell := _entity(id)
	if cell.x < 0 or not await _use(cell):
		print("        no llega a «%s» en %s desde %s" % [id, cell, _here()])
		return false
	var ok := world.dialogue.is_running()
	if not ok:
		print("        «%s» en %s no responde desde %s mirando %s" % [id, cell, _here(), world.body.facing])
	await _talk_through()
	return ok


# --- Los puzzles -------------------------------------------------------------------------

func _solve_puzzle(zone: String) -> void:
	var p := world.story.puzzle
	if p == null:
		_check("%s: el puzzle está montado" % zone, false)
		return
	var plan := []
	match p.type:
		"firebreak": plan = _firebreak_plan(p)
		"cover": plan = _cover_plan(p)
		"push", "sort":
			for s in PUSHES[zone]:
				await _push(p, Vector2i(s[0], s[1]), Vector2i(s[2], s[3]))
		"crops":
			for c in p.pieces:
				if p.pieces[c]["kind"] == "plot":
					plan.append(c)
					if (c.x + c.y) % 2 == 0:
						plan.append(c)
	for c in plan:
		if not await _use(p.origin + c):
			_check("%s: se llega a la casilla %s" % [zone, c], false)
	var guard := 0
	while not state.flag("puzzle_" + zone) and guard < 600:
		guard += 1
		await _frame()
	_check("%s: el puzzle se resuelve jugando (%s, %d intentos fallidos)" % [zone, p.type if is_instance_valid(p) else "?", p.fails],
		state.flag("puzzle_" + zone))
	await _frame(4)
	await _talk_through()
	_check("%s: quien acompaña explica lo aprendido y el grupo lo sabe" % zone,
		heard.has("aprende_" + zone) and state.party[0].has_knowledge(Story.ECO[zone]))


func _push(p: WorldPuzzle, c: Vector2i, d: Vector2i) -> void:
	if not is_instance_valid(p) or p.is_solved:
		return
	if not await _walk([p.origin + c - d]):
		print("        no llega detrás de %s para empujar a %s; está en %s" % [c, d, _here() - p.origin])
		return
	var guard := 0
	while p.pieces.get(c, {}).get("kind", "") == "box" and guard < 60:
		guard += 1
		_hold(d, false)
		await _frame()
	_hold(Vector2i.ZERO)
	if guard >= 60:
		print("        no se mueve %s hacia %s; está en %s" % [c, d, _here() - p.origin])
	await _frame(2)


func _firebreak_plan(p: WorldPuzzle) -> Array:
	var brush := p.pieces.keys().filter(func(c): return p.pieces[c]["kind"] == "brush")
	for a in brush.size():
		for b in range(a + 1, brush.size()):
			for c in range(b + 1, brush.size()):
				var cut := [brush[a], brush[b], brush[c]]
				if not _burns(p, cut):
					return cut
	return []


func _burns(p: WorldPuzzle, cut: Array) -> bool:
	var queue := p.pieces.keys().filter(func(c): return p.pieces[c]["kind"] == "source")
	var seen := {}
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		for d in DIRS:
			var n: Vector2i = c + d
			var kind: String = p.pieces.get(n, {}).get("kind", "")
			if kind == "nest":
				return true
			if kind == "brush" and not n in cut and not seen.has(n):
				seen[n] = true
				queue.append(n)
	return false


func _cover_plan(p: WorldPuzzle) -> Array:
	var covers := p.pieces.keys().filter(func(c): return p.pieces[c]["kind"] == "cover")
	var hot := p.pieces.keys().filter(func(c): return p.pieces[c]["kind"] == "hot")
	for a in covers.size():
		for b in range(a + 1, covers.size()):
			for c in range(b + 1, covers.size()):
				var on := [covers[a], covers[b], covers[c]]
				if hot.all(func(h): return DIRS.keys().any(func(d): return (h + d) in on)):
					return on
	return []


# --- La pelea -----------------------------------------------------------------------------

## Pelea como alguien que lee los avisos: sale de la zona o esquiva, y ataca la
## causa cuando puede. Devuelve el resultado.
func _fight(zone: String) -> int:
	var result := [-1]
	var falls := [0]
	flow.battle_over.connect(func(r): result[0] = r, CONNECT_ONE_SHOT)
	var began := frames
	var dodge_wait := 0
	while result[0] < 0 and frames - began < 60 * 60:
		var a := flow.action
		if a == null or not a.running:
			_hold(Vector2i.ZERO)
			await _frame()
			continue
		dodge_wait -= 1
		var danger: bool = (a.foe == ActionCombat.Foe.TELEGRAPH and a._in_strike(a.hero_feet())) \
			or a.puddles.any(func(p): return a.hero_feet().distance_to(Vector2(p["at"].x, p["at"].y)) <= p["at"].z)
		if danger:
			_hold(_way_out(a), true)
			if a.foe == ActionCombat.Foe.TELEGRAPH and a._timer >= a.telegraph_frames() - 8 and dodge_wait <= 0:
				dodge_wait = 30
				await _tap("dodge")
			await _frame()
			continue
		var want := _wanted(a)
		if want >= 0 and want != a.active:
			await _tap("hero_next")
			continue
		var goal := a.monster_feet()
		if not a.echoes.is_empty():
			goal = a.echoes[0].position
		var d := goal - a.hero_feet()
		if d.length() > 30.0:
			_hold(_approach(MapMonster.cell_of(Vector2i(goal)), a), true)
		else:
			_hold(Vector2i.ZERO)
		if want >= 0 and d.length() < 46.0 and not a.is_guarded() and a._timer > 12 and a.hero().has_energy(a.eco_skill().energy_cost):
			await _tap("eco")
			await _frame(6)
		await _frame()
	_hold(Vector2i.ZERO)
	if result[0] < 0 and flow.action != null:
		var a := flow.action
		print("        parada: foe %d shut %d usados %s quiere %d activo %d dist %.0f energía %d" % [a.foe, a.shut,
			(a.monster as AdaptiveBoss).used_eco_types if a.is_shadow() else [], _wanted(a), a.active,
			a.hero_feet().distance_to(a.monster_feet()), a.hero().energy])
		print("        en %s %s, monstruo en %s, rumbo %s, input %s, esquivando %s, charcos %d" % [_here(), a.hero_feet(),
			a.monster_feet(), _approach(MapMonster.cell_of(Vector2i(a.monster_feet())), a), world.body.input_enabled,
			a.dodging, a.puddles.size()])
	print("        %s: %.0f s de pelea, PV %s" % [zone, (frames - began) / 60.0,
		" ".join(state.party.map(func(c): return "%d/%d" % [c.hp, c.max_hp]))])
	return result[0]


## Rodea lo que haya en medio, como haría cualquiera.
func _approach(cell: Vector2i, a: ActionCombat) -> Vector2i:
	var goals := []
	for x in [-2, -1, 0, 1, 2]:
		for y in [-2, -1, 0, 1, 2]:
			goals.append(cell + Vector2i(x, y))
	var path := _path(goals)
	if path.size() < 2:
		return Vector2i(signi(cell.x - _here().x), signi(cell.y - _here().y))
	var d := Vector2(WorldRoot.feet_of(path[1])) - a.hero_feet()
	if d.x != 0.0 and d.y != 0.0:
		return Vector2i(signi(int(d.x)), 0) if absf(d.x) < absf(d.y) else Vector2i(0, signi(int(d.y)))
	return Vector2i(signi(int(d.x)), signi(int(d.y)))


func _wanted(a: ActionCombat) -> int:
	var n := a.party.size()
	for i in n:
		var k := wrapi(a.active + i, 0, n)
		var c: Character = a.party[k]
		if not c.is_alive():
			continue
		for s in c.get_eco_skills():
			if a.is_shadow():
				if not (a.monster as AdaptiveBoss).used_eco_types.has(s.weakness_type) and c.has_energy(s.energy_cost):
					return k
			elif s.weakness_type == a.monster.required_counter_type:
				return k
	return -1


## De ocho rumbos, el que antes deja todas las zonas.
func _way_out(a: ActionCombat) -> Vector2i:
	var best := Vector2i.RIGHT
	var least := INF
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			if x == 0 and y == 0:
				continue
			var step := Vector2(x, y).normalized()
			for reach in range(8, 120, 8):
				var at := a.hero_feet() + step * reach
				if not a._in_strike(at) and not a.puddles.any(func(p): return at.distance_to(Vector2(p["at"].x, p["at"].y)) <= p["at"].z):
					var cost := reach + at.distance_to(a.monster_feet()) * 0.4
					if cost < least and _free_line(a.hero_feet(), at):
						least = cost
						best = Vector2i(x, y)
					break
	return best


func _free_line(from: Vector2, to: Vector2) -> bool:
	var lines := ZoneRules.load_zone(world.zone_id)
	for i in 5:
		var c := MapMonster.cell_of(Vector2i(from.lerp(to, i / 4.0)))
		if c.y < 0 or c.y >= lines.size() or c.x < 0 or c.x >= lines[0].length() or not ZoneRules.walkable(lines[c.y][c.x]):
			return false
	return true


func _beat(zone: String) -> void:
	var losses := 0
	while not state.is_zone_purified(zone) and losses < 3:
		var guard := 0
		while flow.action == null and guard < 40:
			guard += 1
			if world.monster == null:
				break
			var goals := []
			for d in DIRS:
				goals.append(world.monster.cell + d)
			await _walk(goals)
			if flow.action == null and world.monster != null:
				await _face(world.monster.cell - _here())
				_hold(world.monster.cell - _here(), true)
				await _frame(20)
				_hold(Vector2i.ZERO)
		var r := await _fight(zone)
		if r != Enums.BattleResult.VICTORY:
			losses += 1
			print("        %s: resultado %d" % [zone, r])
			await _frame(4)
			await _talk_through()
	_check("%s: se purifica peleando (%d derrotas)" % [zone, losses], state.is_zone_purified(zone))
	await _frame(4)


# --- La partida ---------------------------------------------------------------------------------

func _cross(to: String) -> void:
	var from := world.zone_id
	for e in world._zone_exits:
		if e["to"] != to:
			continue
		var cell := ZoneRules.cell_of(e, "cell")
		if not await _walk([cell]):
			continue
		var out := Vector2i(-1 if cell.x == 0 else int(cell.x == world.zone_size.x - 1),
			-1 if cell.y == 0 else int(cell.y == world.zone_size.y - 1))
		var guard := 0
		while world.zone_id == from and guard < 90:
			guard += 1
			_hold(out)
			await _frame()
		_hold(Vector2i.ZERO)
		await _frame(30)
		break
	_check("se pasa andando de %s a %s" % [Story.NAMES[from], Story.NAMES[to]], world.zone_id == to)


func _region(zone: String, size: int) -> void:
	await _talk_through()
	if Story.JOINS.has(zone):
		_check("se une %s (%d en el grupo)" % [Story.JOINS[zone], size], state.party.size() == size)
	_check("la siguiente región sigue cerrada", _path(_exit_cells(NEXT[zone])).is_empty())
	if zone == "tar_basin":
		_check("el capataz pide una respuesta", await _talk_to("npc_petrolero"))
	await _solve_puzzle(zone)
	if zone == "waning_peak":
		_check("se encuentra a Rasgo en el hielo", await _talk_to("rasgo"))
	await _beat(zone)
	await _talk_through()
	if zone == "ashen_forest":
		_check("se habla con el soldado herido", await _talk_to("soldier"))
	if zone == "broken_coast":
		_check("se decide sobre la máquina", await _talk_to("machine"))
	_check("la decisión sobre la gente de Rasgo queda tomada", state.flags.has("act_" + zone))
	if world.zone_id == zone and _entity("seedbed").x >= 0:
		await _use(_entity("seedbed"))
		_check("el semillero cura y guarda", state.party.all(func(c): return c.hp == c.max_hp)
			and SaveGame.status() == SaveGame.Status.OK)


func _only(zone: String) -> void:
	var size := 1
	var before := "valdehoja"
	for z in Story.REGIONS + [Story.CRYPT]:
		if z == zone:
			break
		size += int(Story.JOINS.has(z))
		for f in ["visited_", "puzzle_", "purified_"]:
			state.set_flag(f + z)
		state.set_flag("act_" + z, _acts() < KEEP_ACTS[ending])
		state.sync_story_party()
		for c in state.party:
			c.add_experience(Character.EXPERIENCE_PER_LEVEL)
		before = z
	for e in ZoneRules.exits_from(before, world._exits):
		if e["to"] == zone:
			world.enter_zone(zone, ZoneRules.cell_of(e, "to_cell"))
	world.try_arrival_talk()
	print("\nSolo " + Story.NAMES[zone])
	if zone == Story.CRYPT:
		await _talk_through()
		await _beat(zone)
	else:
		await _region(zone, size + int(Story.JOINS.has(zone)))
	print("\n%d de %d OK" % [_pass, _pass + _fail])
	SaveGame.delete()
	get_tree().quit(1 if _fail else 0)


func _ready() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("desde="):
			only = arg.trim_prefix("desde=")
		if KEEP_ACTS.has(arg):
			ending = arg
	SaveGame.path = "user://prueba historia %s%s.json" % [ending, only]
	GameOptions.path = "user://prueba opciones %s%s.json" % [ending, only]
	SaveGame.delete()
	state = get_node("/root/GameState")
	state.reset()
	flow = load("res://scenes/game.tscn").instantiate()
	add_child(flow)
	world = flow.world
	await _frame(4)
	print("Partida nueva, final «%s»" % ending)
	_check("sin partida guardada no hay «Continuar»", not TitleScreen.CONTINUE in flow.title.entries)
	await _tap("confirm")
	await _frame(6)
	_check("empieza la llamada de Yara", world.dialogue.conversation == "yara_llamada")
	await _talk_through()
	if only != "":
		await _only(only)
		return
	_check("Yara cuenta qué pasa", await _talk_to("person"))
	_check("y da la bolsa del viaje", state.item_count("Hierba de Valdehoja") == 3 and state.item_count("Agua Purificada") == 2)
	var size := 1
	for zone in Story.REGIONS:
		print("\n" + Story.NAMES[zone])
		await _cross(zone)
		size += int(Story.JOINS.has(zone))
		if world.zone_id != zone:
			break
		await _region(zone, size)
	print("\n" + Story.NAMES[Story.CRYPT])
	await _cross(Story.CRYPT)
	await _talk_through()
	_check("Rasgo está donde lo dejaron las decisiones (%d actos)" % Story.rasgo_memory(state),
		Story.ending_key(state) == ending and heard.has("cripta_" + ending) and heard.has("sombra_aviso"))
	if world.zone_id == Story.CRYPT:
		await _beat(Story.CRYPT)
		await _talk_through()
	print("\nEl final")
	var seen := {}
	var guard := 0
	while guard < 60 * 180 and not (flow.title.active):
		guard += 1
		if world.dialogue.is_running():
			await _talk_through()
		if flow.ending != null and flow.ending.step >= 0:
			seen[world.zone_id] = world.terrain_pure != null and world.terrain_pure.visible
		await _frame()
	_check("se oye el epílogo de este final y el de Yara", heard.has("final_" + ending) and heard.has("final_yara"))
	_check("los créditos pasean por %d lugares, todos sanos" % seen.size(), seen.size() == StoryEnding.TOUR.size()
		and seen.values().all(func(v): return v))
	_check("Solmira entera queda sana", Story.all_regions_healed(state) and state.is_zone_purified(Story.HOME))
	_check("vuelve al título, ya con «Continuar»", flow.title.active and flow.title.entries[0] == TitleScreen.CONTINUE)
	print("\nContinuar")
	await _frame(30)
	await _tap("confirm")
	await _frame(40)
	_check("se retoma en Valdehoja con los cinco", world.zone_id == "valdehoja" and state.party.size() == 5
		and world.body.visible and world.body.input_enabled)
	print("\n%d de %d OK · %.1f minutos de juego" % [_pass, _pass + _fail, frames / 3600.0])
	SaveGame.delete()
	get_tree().quit(1 if _fail else 0)


func _exit_cells(to: String) -> Array:
	return world._zone_exits.filter(func(e): return e["to"] == to).map(func(e): return ZoneRules.cell_of(e, "cell"))
