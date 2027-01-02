class_name ActionCombat
extends Node

## Combate de acción en el mapa, contrato «Tajo»
## (docs/ux/anexos/2026-11-04-combate-accion.md).
##
## Se pelea en el mismo mundo: Ilan sigue moviéndose con su cuerpo y el
## monstruo de la región deja de patrullar y pelea donde está.
##
## - Z: tajo. Hace daño con resistencia; sin la causa, el monstruo se rehace.
## - C: habilidad eco del héroe activo. La del tipo correcto aturde durante
##   DUR_STUN_WINDOW, y una segunda dentro de la ventana lo purifica. Es la
##   traducción de COUNTER_SUSTAIN_ROUNDS = 2 a tiempo real.
## - X: esquiva de DODGE_DISTANCE en DUR_DODGE, sin recibir daño.
## - V: objeto elegido con 1 a 4, sobre el héroe activo.
## - Q y E: cambio de héroe al instante.
##
## El monstruo descansa, se acerca, avisa con una zona en el suelo durante
## DUR_TELEGRAPH y golpea esa zona. Todo se cuenta en cuadros de física para
## que la prueba lo mida.

signal finished(result: Enums.BattleResult)
signal toast(lines: PackedStringArray)
## Lo que hizo el jugador con la causa: `true` si acertó. Lo leen las pistas de
## Yara y la sintonía del grupo.
signal judged(good: bool)

enum Foe { REST, APPROACH, TELEGRAPH, STUNNED, PURIFIED }

## El compañero va unos pasos detrás: los cuadros de rastro que lleva de retraso.
const FOLLOW_FRAMES := 18
const FOLLOW_GAP := 18.0

var world: WorldRoot = null
var hud: ActionHud = null
var monster: Monster = null
var map: MapMonster = null
var party: Array = []
var bag: Inventory = null
var active := 0
var slot := 0
var foe := Foe.REST
## Centro de la zona de aviso, en coordenadas del mundo.
var strike_at := Vector2.ZERO
var dodging := false
var running := false
## Contramedidas correctas dentro de la ventana de aturdimiento.
var counters := 0
var result: int = -1

var _timer := 0
var _dodge_frames := 0
var _dodge_cooldown := 0
var _attack_cooldown := 0
var _dodge_dir := Vector2i.ZERO
var _sheets := {}
var _ground := ActionGround.new()
## El compañero que no se maneja: sigue al activo por su rastro, con la postura
## del grupo (en esta versión, seguir).
var follower := Sprite2D.new()
var _trail: Array[Vector2] = []
var _follow_travel := 0.0
var _warned_cause := false

## Reglas de la región (`FightRules`).
var rules := {}
## Todas las zonas del golpe que se avisa: `Vector3(x, y, radio)`.
var strikes: Array[Vector3] = []
## Charcos que quedan en el suelo: `{at: Vector3, frames}`.
var puddles: Array[Dictionary] = []
## Ecos del Espectro que siguen en pie.
var echoes: Array[Sprite2D] = []
## Con historia, la habilidad eco se aprende en el puzzle de la región.
var needs_knowledge := false
## Sintonía del grupo, 0 a 1 (IA-5). La pone `GameFlow` y vuelve a `GameState`.
var sync := DesignTokens.SYNC_START
var support := false
## La Sombra: el final de Rasgo cambia la ventana del combo o le añade un golpe.
var ally := false
var foe_partner := false
var _turn := 0
## Capas de daño que quedan y golpes que faltan para que se vuelva a abrir.
var layers := 1
var shut := 0
var _combo := 0
var _far := 0
var _energy_clock := 0
var _puddle_clock := 0
var _support_wait := 0
var _fallen := {}
## Golpes que se sienten: astillas, sacudida y un parón de pocos cuadros.
var fx := ImpactFx.new()
var _stop := 0
var _recoil := 0
var _recoil_dir := Vector2.ZERO
const STOP_HIT := 3
const STOP_HEAVY := 7


## Empieza la pelea. `party` son los `Character` de `GameState`.
func start(p_world: WorldRoot, p_hud: ActionHud, p_monster: Monster, p_party: Array,
		p_bag: Inventory, adv: MapMonster.Advantage) -> void:
	world = p_world
	hud = p_hud
	monster = p_monster
	map = world.monster
	party = p_party
	bag = p_bag
	rules = FightRules.of(world.zone_id)
	map.active = false
	running = true
	result = -1
	counters = 0
	active = _first_alive(0)
	_ground.combat = self
	fx.world = world
	world.add_child(fx)
	world.add_child(_ground)
	world.move_child(_ground, world.entities.get_index())
	for c in party:
		var key: String = str(c.display_name).to_lower()
		var path := "res://assets/sprites/world/cast/%s.png" % key
		if ResourceLoader.exists(path):
			_sheets[key] = load(path)
	follower.centered = false
	follower.region_enabled = true
	follower.offset = Vector2(-PlayerBody.SPRITE_SIZE.x / 2, -PlayerBody.SPRITE_SIZE.y)
	follower.position = (hero_feet() - Vector2(world.body.facing) * FOLLOW_GAP).round()
	world.entities.add_child(follower)
	_trail.clear()
	_apply_sheet()
	monster.regenerated.connect(_on_regenerated)
	layers = int(rules.get("layers", 1))
	for i in int(rules.get("echoes", 0)):
		_spawn_echo()
	hud.bind(self)
	# Quien tomó la ventaja golpea primero.
	if adv == MapMonster.Advantage.MONSTER:
		_begin_telegraph()
	else:
		_enter(Foe.REST)
		if adv == MapMonster.Advantage.PLAYER:
			_timer = -_frames(rules["rest"])


func hero() -> Character:
	return party[active] if active >= 0 and active < party.size() else null


func hero_feet() -> Vector2:
	return world.body.global_position


func monster_feet() -> Vector2:
	return map.position


func is_shadow() -> bool:
	return monster is AdaptiveBoss


## El Gólem va cerrado salvo al terminar su golpe o aturdido.
func is_guarded() -> bool:
	return shut > 0 or (rules.get("guard", false) and not (foe in [Foe.REST, Foe.STUNNED]))


## La habilidad eco del héroe activo, o null.
func eco_skill() -> EcoSkill:
	var h := hero()
	if h == null:
		return null
	for s in h.get_eco_skills():
		if s is EcoSkill and (s as EcoSkill).ally_healing == 0:
			return s
	return null


func items() -> Array[Item]:
	return bag.get_battle_items() if bag != null else []


func _frames(seconds: float) -> int:
	return maxi(1, roundi(seconds * Engine.physics_ticks_per_second))


# --- Teclado -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not running or not world.body.input_enabled or not event.is_pressed() or event.is_echo():
		return
	var handled := true
	if event.is_action("attack"):
		attack()
	elif event.is_action("eco"):
		use_eco()
	elif event.is_action("dodge"):
		dodge()
	elif event.is_action("use_item"):
		use_item()
	elif event.is_action("hero_prev"):
		swap(-1)
	elif event.is_action("hero_next"):
		swap(1)
	else:
		handled = false
		for i in 4:
			if event.is_action("slot_%d" % (i + 1)):
				select_slot(i)
				handled = true
	if handled:
		get_viewport().set_input_as_handled()


# --- Acciones del héroe --------------------------------------------------------

## Distancia de pie a pie y si el héroe mira hacia el monstruo.
func _in_reach(reach: float) -> bool:
	var d := monster_feet() - hero_feet()
	if d.length() > reach:
		return false
	var f := Vector2(world.body.facing)
	return d.length() < DesignTokens.MONSTER_BODY_RADIUS or f.dot(d.normalized()) > 0.3


func attack() -> bool:
	if _attack_cooldown > 0 or dodging or foe == Foe.PURIFIED:
		return false
	_attack_cooldown = _frames(DesignTokens.DUR_HERO_ATTACK)
	GameAudio.play("slash")
	_ground.slash()
	if not _in_reach(DesignTokens.MONSTER_BODY_RADIUS + DesignTokens.HERO_REACH):
		return false
	judged.emit(false)
	var dmg := SkillLibrary.basic_attack().calculate_damage(hero())
	_hit_monster(dmg, Enums.EcoType.NONE)
	if not _warned_cause:
		_warned_cause = true
		_say_cause()
	return true


func use_eco() -> bool:
	var skill := eco_skill()
	var h := hero()
	if skill == null or h == null or foe == Foe.PURIFIED:
		return false
	if needs_knowledge and not h.has_knowledge(skill.weakness_type):
		GameAudio.play("ui_denied")
		toast.emit(PackedStringArray(["%s todavía no domina %s." % [h.display_name, skill.display_name],
			"Primero hay que ensayarla en la región."]))
		return false
	if not h.has_energy(skill.energy_cost):
		GameAudio.play("ui_denied")
		toast.emit(PackedStringArray(["%s no tiene energía para %s." % [h.display_name, skill.display_name]]))
		return false
	if not echoes.is_empty() and skill.weakness_type == monster.required_counter_type:
		return _clear_echo(skill)
	if not _in_reach(DesignTokens.MONSTER_BODY_RADIUS + DesignTokens.ECO_REACH):
		GameAudio.play("ui_denied")
		toast.emit(PackedStringArray(["%s está demasiado lejos para %s." % [monster.display_name, skill.display_name]]))
		return false
	if skill.weakness_type == monster.required_counter_type and is_guarded():
		GameAudio.play("ui_denied")
		toast.emit(PackedStringArray(["%s se cierra y nada le entra." % monster.display_name,
			"Espera a que termine de golpear."]))
		return false
	h.spend_energy(skill.energy_cost)
	if is_shadow():
		return _teach_shadow(skill)
	if skill.weakness_type != monster.required_counter_type:
		judged.emit(false)
		_hit_monster(skill.calculate_damage(h), skill.weakness_type)
		toast.emit(PackedStringArray([
			"%s resiste: %s no corrige el daño que lo origina." % [monster.display_name, skill.display_name],
			_cause_hint()]))
		return false
	counters += 1
	judged.emit(true)
	if counters >= DesignTokens.COUNTER_SUSTAIN_ROUNDS and layers > 1:
		_peel(skill)
	elif counters >= DesignTokens.COUNTER_SUSTAIN_ROUNDS:
		_purify(skill)
	else:
		# Primero el aturdimiento: si este golpe lo deja sin vida, se rehace
		# pero sigue aturdido y la cuenta no se pierde.
		_enter(Foe.STUNNED)
		var dealt := monster.take_damage(skill.calculate_damage(h), skill.weakness_type)
		hud.number(monster_feet(), str(dealt), DesignTokens.TV_GOLD_4)
		GameAudio.play("stun")
		toast.emit(PackedStringArray([
			"%s frena a %s. ¡Está aturdido!" % [skill.display_name, monster.display_name],
			"Úsala otra vez antes de que se rehaga."]))
	return true


## Cae una capa: el monstruo retrocede y se cierra hasta volver a golpear.
func _peel(skill: EcoSkill) -> void:
	layers -= 1
	counters = 0
	shut = FightRules.SHUT_STRIKES
	_hit_monster(skill.calculate_damage(hero()), skill.weakness_type)
	GameAudio.play("purify")
	for i in int(rules.get("echoes", 0)):
		_spawn_echo()
	_enter(Foe.REST)
	toast.emit(PackedStringArray(["%s arranca una capa de daño. Queda%s %d." % [skill.display_name,
		"" if layers == 1 else "n", layers], "Se cierra: aguanta sus golpes y vuelve a la causa."]))


## Un eco del Espectro se deshace con una sola contramedida.
func _clear_echo(skill: EcoSkill) -> bool:
	var near: Sprite2D = null
	for e in echoes:
		if near == null or e.position.distance_to(hero_feet()) < near.position.distance_to(hero_feet()):
			near = e
	if near.position.distance_to(hero_feet()) > DesignTokens.MONSTER_BODY_RADIUS + DesignTokens.ECO_REACH:
		GameAudio.play("ui_denied")
		toast.emit(PackedStringArray(["Los ecos están demasiado lejos para %s." % skill.display_name]))
		return false
	hero().spend_energy(skill.energy_cost)
	judged.emit(true)
	echoes.erase(near)
	hud.number(near.position, "eco", DesignTokens.TV_GOLD_4)
	GameAudio.play("purify")
	var tween := near.create_tween()
	tween.tween_property(near, "modulate:a", 0.0, DesignTokens.DUR_MENU_IN * 2.0)
	tween.tween_callback(near.queue_free)
	toast.emit(PackedStringArray(["%s deshace un eco." % skill.display_name,
		"Queda %d." % echoes.size() if not echoes.is_empty() else "El Espectro se quedó solo. ¡Ahora él!"]))
	return true


func _spawn_echo() -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/sprites/world/story/specter_echo.png")
	sprite.centered = false
	sprite.offset = Vector2(-sprite.texture.get_width() / 2, -sprite.texture.get_height())
	sprite.position = _echo_spot()
	world.entities.add_child(sprite)
	echoes.append(sprite)


## Un sitio para el eco al que el héroe pueda llegar andando, a unos pasos del
## Espectro y lejos del otro eco: nunca dentro de una pared.
func _echo_spot() -> Vector2:
	var lines := ZoneRules.load_zone(world.zone_id)
	var blocked := {}
	for body in world.solids.get_children():
		if body is StaticBody2D and not body.is_queued_for_deletion():
			blocked[MapMonster.cell_of(Vector2i(body.position) + Vector2i(0, DesignTokens.TILE_SIZE / 2))] = true
	var start := MapMonster.cell_of(Vector2i(hero_feet()))
	var steps := {start: 0}
	var queue: Array[Vector2i] = [start]
	var best := monster_feet()
	var best_score := -INF
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var at := Vector2(WorldRoot.feet_of(c))
		var away := at.distance_to(monster_feet())
		if away >= 48.0 and away <= 90.0:
			var score := -absf(away - 72.0)
			for e in echoes:
				score += minf(at.distance_to(e.position), 140.0)
			if score > best_score:
				best_score = score
				best = at
		if steps[c] >= 14:
			continue
		for d in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var n: Vector2i = c + d
			if steps.has(n) or blocked.has(n) or n.y < 0 or n.y >= lines.size() or n.x < 0 \
					or n.x >= lines[0].length() or not ZoneRules.walkable(lines[n.y][n.x]):
				continue
			steps[n] = steps[c] + 1
			queue.append(n)
	return best


## Cada habilidad distinta enciende una marca. Repetir no suma y la endurece.
func _teach_shadow(skill: EcoSkill) -> bool:
	var boss := monster as AdaptiveBoss
	var is_new := not boss.used_eco_types.has(skill.weakness_type)
	judged.emit(is_new)
	boss.receive_eco_skill(skill)
	if boss.is_purified:
		_purify(skill)
		return true
	_hit_monster(skill.calculate_damage(hero()), skill.weakness_type)
	if not is_new:
		toast.emit(PackedStringArray(["La Sombra ya conocía %s y se endurece." % skill.display_name,
			"Cambia de héroe: cada uno trae algo distinto."]))
		return false
	_combo = combo_frames()
	GameAudio.play("stun")
	shut = FightRules.SHUT_STRIKES
	_enter(Foe.APPROACH)
	toast.emit(PackedStringArray(["%s: %d de 5. La Sombra retrocede." % [skill.display_name, boss.used_eco_types.size()],
		"Otra distinta, antes de que se rehaga."]))
	return true


func combo_frames() -> int:
	return _frames(FightRules.COMBO_WINDOW + (FightRules.COMBO_ALLY_BONUS if ally else 0.0))


## Cuánto queda de la ventana de la Sombra, 0 a 1.
func combo_ratio() -> float:
	return clampf(float(_combo) / combo_frames(), 0.0, 1.0)


func dodge() -> bool:
	if dodging or _dodge_cooldown > 0:
		return false
	dodging = true
	_dodge_dir = world.body.facing
	_dodge_frames = _frames(DesignTokens.DUR_DODGE)
	_dodge_cooldown = _frames(DesignTokens.DUR_DODGE_COOLDOWN)
	world.body.input_enabled = false
	GameAudio.play("dodge")
	return true


func use_item() -> bool:
	var list := items()
	var h := hero()
	if list.is_empty() or h == null:
		GameAudio.play("ui_denied")
		toast.emit(PackedStringArray(["La bolsa está vacía."]))
		return false
	var item: Item = list[clampi(slot, 0, list.size() - 1)]
	var before := h.hp
	bag.use(item, h, h)
	GameAudio.play("heal")
	hud.number(hero_feet(), "+%d" % (h.hp - before), DesignTokens.TV_UI_6)
	return true


func select_slot(i: int) -> void:
	slot = i
	GameAudio.play("ui_move")


func swap(direction: int) -> bool:
	var next := _first_alive(wrapi(active + direction, 0, party.size()), direction)
	if next < 0 or next == active:
		return false
	active = next
	_apply_sheet()
	GameAudio.play("swap")
	return true


func _first_alive(from: int, direction := 1) -> int:
	for k in party.size():
		var i := wrapi(from + k * direction, 0, party.size())
		if party[i].is_alive():
			return i
	return -1


func _apply_sheet() -> void:
	var h := hero()
	if h == null:
		return
	var key := str(h.display_name).to_lower()
	if _sheets.has(key):
		world.body.set_sheet(_sheets[key])
	# Al cambiar, los dos se cambian el sitio: el que sale pasa a seguir.
	var c := companion()
	follower.visible = c != null
	if c != null:
		follower.texture = _sheets.get(str(c.display_name).to_lower())
		_update_follower(Vector2.ZERO)


## El compañero en pie que no se maneja, o null.
func companion() -> Character:
	for i in party.size():
		if i != active and party[i].is_alive():
			return party[i]
	return null


func _move_follower() -> void:
	_trail.append(hero_feet())
	if _trail.size() > FOLLOW_FRAMES:
		_trail.pop_front()
	var goal: Vector2 = _trail[0]
	# No se mete encima del héroe: se queda a FOLLOW_GAP.
	if goal.distance_to(hero_feet()) < FOLLOW_GAP:
		_update_follower(Vector2.ZERO)
		return
	var before := follower.position
	follower.position = goal.round()
	_update_follower(follower.position - before)


func _update_follower(step: Vector2) -> void:
	if follower.texture == null:
		return
	var row := PlayerBody.ROW_DOWN
	var dir := step if step != Vector2.ZERO else hero_feet() - follower.position
	if absf(dir.x) >= absf(dir.y) and dir.x != 0.0:
		row = PlayerBody.ROW_RIGHT if dir.x > 0 else PlayerBody.ROW_LEFT
	elif dir.y != 0.0:
		row = PlayerBody.ROW_DOWN if dir.y > 0 else PlayerBody.ROW_UP
	var pose := 0
	if step != Vector2.ZERO:
		_follow_travel += step.length()
		pose = 1 + int(_follow_travel / PlayerBody.STRIDE) % PlayerBody.WALK_FRAMES
	var cell := Vector2(PlayerBody.SPRITE_SIZE)
	follower.region_rect = Rect2(Vector2(pose * cell.x, row * cell.y), cell)


func _in_strike(feet: Vector2) -> bool:
	return strikes.any(func(s): return feet.distance_to(Vector2(s.x, s.y)) <= s.z)


## El golpe del monstruo alcanza al compañero si está en la zona de aviso.
func _strike_companion() -> void:
	var c := companion()
	if c == null or not _in_strike(follower.position):
		return
	var dealt := c.take_damage(skill_damage())
	hud.number(follower.position, str(dealt), DesignTokens.TV_RUST_4)
	if not c.is_alive():
		_fallen[c] = 0
		_apply_sheet()


func skill_damage() -> int:
	if int(rules["damage"]) > 0:
		return int(rules["damage"])
	var skill: Skill = monster.skills.pick_random() if not monster.skills.is_empty() \
		else SkillLibrary.basic_attack()
	return skill.calculate_damage(monster)


# --- Daño y reglas ---------------------------------------------------------------

func _hit_monster(amount: int, eco: Enums.EcoType) -> void:
	var dealt := monster.take_damage(amount, eco)
	var resisted := monster.get_resistance_for(eco) > 0.0
	GameAudio.play("hit_resisted" if resisted else "hit")
	hud.number(monster_feet(), ("~%d" if resisted else "%d") % dealt,
		DesignTokens.TV_UI_4 if resisted else DesignTokens.TV_GOLD_4)
	var heavy := eco != Enums.EcoType.NONE and not resisted
	# Donde se tocan: el borde del monstruo que mira al héroe.
	var side := (hero_feet() - monster_feet()).normalized() * (DesignTokens.MONSTER_BODY_RADIUS - 6)
	_impact(monster_feet() + side - Vector2(0, 20), [DesignTokens.TV_STONE_5, DesignTokens.TV_STONE_3] if resisted
		else [DesignTokens.TV_GOLD_4, DesignTokens.TV_FIRE_4, DesignTokens.TV_UI_6], heavy)
	if not DesignTokens.reduced_motion and not resisted:
		_recoil = 8
		_recoil_dir = (monster_feet() - hero_feet()).normalized()


func _on_regenerated(_hp: int) -> void:
	GameAudio.play("regen")
	if foe == Foe.STUNNED or is_shadow():
		return
	judged.emit(false)
	counters = 0
	_say_cause("se rehace")


## «La llama se rehace. Su causa es FUEGO» y a quién cambiar.
func _say_cause(verb := "no cede") -> void:
	if is_shadow():
		toast.emit(PackedStringArray(["La Sombra %s. No tiene una causa, tiene cinco." % verb,
			"Usa la habilidad eco de cada uno, sin repetir."]))
		return
	var cause := Enums.eco_type_name(monster.required_counter_type).to_upper()
	toast.emit(PackedStringArray(["%s %s. Su causa es %s." % [monster.display_name, verb, cause],
		_cause_hint()]))


func _cause_hint() -> String:
	for i in party.size():
		var c: Character = party[i]
		for s in c.get_eco_skills():
			if s is EcoSkill and (s as EcoSkill).weakness_type == monster.required_counter_type:
				if needs_knowledge and not c.has_knowledge(monster.required_counter_type):
					return "%s necesita ensayar %s en la región." % [c.display_name, s.display_name]
				if i == active:
					return "Usa %s [%s]." % [s.display_name, GameOptions.key_label("eco")]
				var ahead := wrapi(i - active, 0, party.size())
				var back := ahead > party.size() / 2
				var presses := party.size() - ahead if back else ahead
				var key := GameOptions.key_label("hero_prev" if back else "hero_next")
				if presses > 1:
					key += " x %d" % presses
				return "Cambia a %s [%s] y usa %s." % [c.display_name, key, s.display_name]
	return "Nadie del grupo conoce todavía su contramedida."


func _purify(skill: EcoSkill) -> void:
	_enter(Foe.PURIFIED)
	monster.is_purified = true
	monster.purified.emit()
	map.show_pure()
	GameAudio.play("purify")
	toast.emit(PackedStringArray(["¡Purificado! %s ataja la causa del daño." % skill.display_name,
		rules["healed"]]))
	_end(Enums.BattleResult.VICTORY)


func _end(r: Enums.BattleResult) -> void:
	if not running:
		return
	running = false
	_stop = 0
	world.body.set_physics_process(true)
	if is_instance_valid(map):
		map.nudge(Vector2.ZERO)
	result = r
	world.body.input_enabled = true
	finished.emit(r)


## Se sale de la zona en plena pelea: el monstruo se rinde.
func abort() -> void:
	_end(Enums.BattleResult.FLED)


func cleanup() -> void:
	if is_instance_valid(_ground):
		_ground.queue_free()
	if is_instance_valid(fx):
		fx.queue_free()
	if is_instance_valid(follower):
		follower.queue_free()
	for e in echoes:
		if is_instance_valid(e):
			e.queue_free()
	echoes.clear()
	# Fuera de la pelea se anda con Ilan, como siempre.
	world.body.set_sheet(load(PlayerBody.SPRITE_PATH))
	if monster != null and monster.regenerated.is_connected(_on_regenerated):
		monster.regenerated.disconnect(_on_regenerated)


# --- Cada cuadro -------------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if not running:
		return
	_tick_recoil()
	if _stop > 0:
		_stop -= 1
		if _stop == 0:
			world.body.set_physics_process(true)
		return
	tick()


## El parón y el retroceso son de la imagen: ni el daño ni las reglas cambian.
func _impact(at: Vector2, colors: Array, heavy: bool) -> void:
	fx.burst(at, colors, 18 if heavy else 11, 2.8 if heavy else 2.2)
	fx.shake(4 if heavy else 2, 14 if heavy else 7)
	if not DesignTokens.reduced_motion:
		_stop = STOP_HEAVY if heavy else STOP_HIT
		world.body.set_physics_process(false)


## El monstruo cede unos píxeles y vuelve. Solo se mueve su dibujo.
func _tick_recoil() -> void:
	if _recoil <= 0 or not is_instance_valid(map):
		return
	_recoil -= 1
	map.nudge((_recoil_dir * float(_recoil) * 0.7).round())


## Un cuadro de la pelea. Lo llama `_physics_process`; la prueba, a mano.
func tick() -> void:
	if _attack_cooldown > 0:
		_attack_cooldown -= 1
	if _dodge_cooldown > 0:
		_dodge_cooldown -= 1
	if dodging:
		# Paso a paso de 1 px para que choque como al andar.
		var per_frame := ceili(float(DesignTokens.DODGE_DISTANCE) / _frames(DesignTokens.DUR_DODGE))
		for _i in per_frame:
			world.body.step(_dodge_dir, false)
		_dodge_frames -= 1
		if _dodge_frames <= 0:
			dodging = false
			world.body.input_enabled = true
	_move_follower()
	_tick_party()
	_tick_puddles()
	if not running:
		return
	_timer += 1
	match foe:
		Foe.REST:
			map.fight_face(Vector2i(hero_feet()))
			if _timer >= _frames(rules["rest"]):
				_enter(Foe.APPROACH)
		Foe.APPROACH:
			var far := (hero_feet() - monster_feet()).length() > DesignTokens.MONSTER_KEEP_DISTANCE
			if not far or map.fight_step(Vector2i(hero_feet())) or _timer > _frames(2.0):
				map.fight_face(Vector2i(hero_feet()))
				if (hero_feet() - monster_feet()).length() > FightRules.STRIKE_RANGE:
					_enter(Foe.APPROACH)
				else:
					_begin_telegraph()
		Foe.TELEGRAPH:
			if _timer >= telegraph_frames():
				_strike()
				shut = maxi(0, shut - 1)
				if running:
					_enter(Foe.REST)
		Foe.STUNNED:
			if _timer >= _frames(DesignTokens.DUR_STUN_WINDOW):
				counters = 0
				judged.emit(false)
				_say_cause("se rehace")
				if rules.has("echoes") and echoes.is_empty():
					_spawn_echo()
				_enter(Foe.REST)
	if is_shadow() and _combo > 0 and foe != Foe.PURIFIED:
		_combo -= 1
		if _combo == 0:
			monster.begin_round()
			GameAudio.play("regen")
			toast.emit(PackedStringArray(["La Sombra se rehace y olvida lo que vio.",
				"Hay que encadenar las cinco sin parar."]))
	hud.queue_redraw()
	_ground.queue_redraw()


func _enter(f: Foe) -> void:
	foe = f
	_timer = 0


func telegraph_frames() -> int:
	return _frames(DesignTokens.DUR_TELEGRAPH * (1.5 if GameOptions.calm_combat else 1.0))


func _begin_telegraph() -> void:
	strike_at = hero_feet()
	var patterns: Array = rules["patterns"]
	strikes = FightRules.strikes(patterns[_turn % patterns.size()], strike_at, Vector2(world.body.facing),
		monster_feet(), rules["radius"], echoes.size(), _turn)
	# Rasgo de enemigo: un golpe más hasta que la Sombra pierde el pie.
	if foe_partner and is_shadow() and (monster as AdaptiveBoss).used_eco_types.size() < 2:
		strikes.append(Vector3(strike_at.x + 58.0, strike_at.y, 24.0))
	_turn += 1
	_enter(Foe.TELEGRAPH)


## La energía vuelve sola, los caídos se levantan y el compañero ayuda.
func _tick_party() -> void:
	_energy_clock += 1
	if _energy_clock >= _frames(FightRules.ENERGY_SECONDS):
		_energy_clock = 0
		for c in party:
			if c.is_alive():
				c.restore_energy(1)
	for c in _fallen.keys():
		_fallen[c] += 1
		if _fallen[c] >= _frames(FightRules.REVIVE_SECONDS):
			_fallen.erase(c)
			c.heal(maxi(1, int(c.max_hp * FightRules.REVIVE_RATIO)))
			toast.emit(PackedStringArray(["%s vuelve a ponerse en pie." % c.display_name]))
			_apply_sheet()
	var far := hero_feet().distance_to(monster_feet()) > FightRules.FLEE_DISTANCE
	_far = _far + 1 if far and foe != Foe.PURIFIED else 0
	if _far >= _frames(FightRules.FLEE_SECONDS):
		toast.emit(PackedStringArray(["Te alejas y %s te pierde de vista." % monster.display_name]))
		abort()
		return
	if support:
		_tick_support()


## Bruma y Coral curan al que va delante. Con la sintonía alta están atentos; con
## la baja dudan, y se dice: el jugador tiene que saber que es por cómo lidera.
func _tick_support() -> void:
	if _support_wait > 0:
		_support_wait -= 1
		return
	var h := hero()
	if h == null or h.get_hp_ratio() >= FightRules.SUPPORT_BELOW:
		return
	for c in party:
		if c == h or not c.is_alive():
			continue
		for s in c.get_eco_skills():
			if s.ally_healing <= 0 or not c.has_energy(s.energy_cost):
				continue
			var tune: float = maxf(sync, 0.8) if GameOptions.calm_combat else sync
			_support_wait = _frames(lerpf(FightRules.SUPPORT_SLOW, FightRules.SUPPORT_FAST, tune))
			if tune < 0.3 and _turn % 2 == 0:
				toast.emit(PackedStringArray(["%s duda: el grupo va sin rumbo." % c.display_name,
					"Ataja la causa y se animarán."]))
				return
			c.spend_energy(s.energy_cost)
			var healed: int = h.heal(s.ally_healing)
			GameAudio.play("heal")
			hud.number(hero_feet(), "+%d" % healed, DesignTokens.TV_UI_6)
			toast.emit(PackedStringArray(["%s usa %s con %s." % [c.display_name, s.display_name, h.display_name]]))
			return


## Los charcos queman poco y seguido mientras se pisan.
func _tick_puddles() -> void:
	for p in puddles.duplicate():
		p["frames"] -= 1
		if p["frames"] <= 0:
			puddles.erase(p)
	_puddle_clock += 1
	if _puddle_clock < _frames(FightRules.PUDDLE_SECONDS):
		return
	_puddle_clock = 0
	if dodging or foe == Foe.PURIFIED:
		return
	for p in puddles:
		if hero_feet().distance_to(Vector2(p["at"].x, p["at"].y)) <= p["at"].z:
			_hurt_hero(FightRules.PUDDLE_DAMAGE)
			return


func _strike() -> void:
	var h := hero()
	if h == null:
		return
	_strike_companion()
	if rules.has("linger") and strikes.size() == 3:
		for s in strikes:
			puddles.append({"at": s, "frames": _frames(rules["linger"])})
	if dodging or not _in_strike(hero_feet()):
		return
	_hurt_hero(skill_damage())


func _hurt_hero(amount: int) -> void:
	var h := hero()
	var dealt := h.take_damage(amount)
	GameAudio.play("hit")
	hud.number(hero_feet(), str(dealt), DesignTokens.TV_RUST_4)
	_impact(hero_feet() - Vector2(0, 16), [DesignTokens.TV_RUST_4, DesignTokens.TV_FIRE_4], true)
	if h.is_alive():
		return
	_fallen[h] = 0
	var next := _first_alive(active)
	if next < 0:
		toast.emit(PackedStringArray(["El grupo cae y vuelve a %s." % rules["entry"]]))
		_end(Enums.BattleResult.DEFEAT)
		return
	var fallen := h.display_name
	active = next
	_apply_sheet()
	toast.emit(PackedStringArray(["%s queda fuera de combate. Sigue %s." % [fallen, hero().display_name]]))
