class_name WorldCritters
extends Node2D

## Las criaturas pequeñas que enferma cada región. No son jefes ni enemigos: son el
## daño hecho bola. Tres toques las sueltan, y de cada una sale una mariposa.
##
## - Andan cerca de su sitio. Si Ilan se acerca, se agachan (`WINDUP`), y saltan en
##   línea recta hacia donde estaba. Quien se aparta mientras se agachan, no lo tocan.
## - Quitan poca vida y nunca la última: caer es cosa de los jefes.
## - Al soltarse devuelven un poco de vida al más herido y dan experiencia.
## - Donde la región ya está sana no hay ninguna.

enum Mood { REST, WINDUP, HOP, HURT }

const HITS := 3
const DAMAGE := 5
const HEAL := 6
const EXPERIENCE := 6
const SIGHT := 76.0
const LEASH := 88.0
const TOUCH := 13.0
const REACH := 30.0
const REST_FRAMES := 46
const WINDUP_FRAMES := 26
const HOP_FRAMES := 16
const HOP_SPEED := 2.0
const SAFE_FRAMES := 60
const BUTTERFLY := "res://assets/sprites/world/tierra_viva/butterfly_%d_valdehoja_pure.png"
const COLORS := {
	"ashen_forest": [DesignTokens.TV_ASH_4, DesignTokens.TV_FIRE_3, DesignTokens.TV_ASH_2],
	"tar_basin": [DesignTokens.TV_OIL_3, DesignTokens.TV_SHEEN_1, DesignTokens.TV_SHEEN_0],
	"broken_coast": [DesignTokens.TV_PLASTIC_3, DesignTokens.TV_PLASTIC_4, DesignTokens.TV_PLASTIC_1],
	"withered_plain": [DesignTokens.TV_STRAW_3, DesignTokens.TV_STRAW_1, DesignTokens.TV_RUST_3],
	"waning_peak": [DesignTokens.TV_SCREE_3, DesignTokens.TV_ICE_4, DesignTokens.TV_SCREE_1],
}

signal freed(name_: String)
signal noticed

var world: WorldRoot = null
var state: Node = null
var fx: ImpactFx = null
## Mientras es false (combate, diálogo) nadie se mueve ni se golpea.
var active := true
var list: Array[Dictionary] = []
## Cuadros que faltan para que Ilan se pueda volver a tocar. El HUD enseña su vida
## mientras duran.
var safe := 0
var show_life := 0

var _data := {}
var _lines := PackedStringArray()
var _cooldown := 0
var _slash := Sprite2D.new()
var _slash_left := 0
var _seen := false


func setup(p_world: WorldRoot, p_state: Node, p_fx: ImpactFx) -> void:
	world = p_world
	state = p_state
	fx = p_fx
	_data = JSON.parse_string(FileAccess.get_file_as_string(WorldFinds.DATA))
	_slash.texture = ImageTexture.create_from_image(ActionGround._slash_image())
	_slash.visible = false
	_slash.z_index = 60
	add_child(_slash)


func mount(zone: String) -> void:
	list.clear()
	_lines = ZoneRules.load_zone(zone)
	if state.is_zone_purified(zone):
		return
	for c in _data["zones"].get(zone, {}).get("critters", []):
		var post := Vector2(WorldRoot.feet_of(Vector2i(int(c[0]), int(c[1]))))
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.name = "critter_%d_%d" % [int(c[0]), int(c[1])]
		sprite.position = post
		world.entities.add_child(sprite)
		var one := {"sprite": sprite, "home": post, "mood": Mood.REST, "timer": randi() % REST_FRAMES, "hits": HITS,
			"dir": Vector2.ZERO, "tex": [load("%scritter_%s_0.png" % [WorldPuzzle.DIR, zone]),
			load("%scritter_%s_1.png" % [WorldPuzzle.DIR, zone])]}
		list.append(one)
		_pose(one, 0, 0.0)


func set_active(on: bool) -> void:
	active = on
	for c in list:
		if is_instance_valid(c["sprite"]):
			c["sprite"].visible = on


## Con la región sana, las que quedaban se sueltan solas.
func release_all() -> void:
	for c in list.duplicate():
		if is_instance_valid(c["sprite"]):
			c["sprite"].visible = true
			_release(c, false)


func _can_play() -> bool:
	return active and world.body.visible and world.body.input_enabled and not world.dialogue.is_running() \
		and world.fade == WorldRoot.Fade.NONE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack") and not event.is_echo() and _can_play():
		attack()


## El tajo de Ilan en el mundo. Devuelve si tocó a alguna.
func attack() -> bool:
	if _cooldown > 0 or not Story.REGIONS.has(world.zone_id) or state.is_zone_purified(world.zone_id):
		return false
	_cooldown = roundi(DesignTokens.DUR_HERO_ATTACK * Engine.physics_ticks_per_second)
	GameAudio.play("slash")
	var feet := world.body.global_position
	var face := Vector2(world.body.facing).normalized()
	_slash.position = feet + face * 16.0 - Vector2(0, 10)
	_slash.rotation = face.angle()
	_slash.visible = true
	_slash_left = maxi(1, roundi(DesignTokens.DUR_SLASH * Engine.physics_ticks_per_second))
	var any := false
	for c in list.duplicate():
		var d: Vector2 = c["sprite"].position - feet
		if d.length() <= REACH and (d.length() < TOUCH or face.dot(d.normalized()) > 0.2):
			any = true
			_hit(c, face)
	return any


func _hit(c: Dictionary, push: Vector2) -> void:
	c["hits"] -= 1
	fx.burst(c["sprite"].position - Vector2(0, 8), COLORS[world.zone_id], 7)
	if c["hits"] <= 0:
		_release(c, true)
		return
	GameAudio.play("hit")
	c["mood"] = Mood.HURT
	c["timer"] = 0
	c["dir"] = push


func _release(c: Dictionary, rewarded: bool) -> void:
	list.erase(c)
	var sprite: Sprite2D = c["sprite"]
	var at := sprite.position
	sprite.queue_free()
	fx.burst(at - Vector2(0, 8), [DesignTokens.TV_ECO_3, DesignTokens.TV_ECO_4, DesignTokens.TV_ECO_5], 12, 1.9)
	_butterfly(at)
	if not rewarded:
		return
	GameAudio.play("heal")
	var hurt: Character = null
	for who in state.party:
		who.add_experience(EXPERIENCE)
		if who.hp > 0 and who.hp < who.max_hp and (hurt == null or float(who.hp) / who.max_hp < float(hurt.hp) / hurt.max_hp):
			hurt = who
	if hurt != null:
		hurt.hp = mini(hurt.max_hp, hurt.hp + HEAL)
		show_life = SAFE_FRAMES
	freed.emit(_data["critter_names"][world.zone_id])


## Lo que queda de la criatura: una mariposa que sube y se funde.
func _butterfly(at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(BUTTERFLY % 0)
	s.position = at - Vector2(0, 10)
	s.z_index = 65
	add_child(s)
	var tween := s.create_tween().set_parallel()
	if not DesignTokens.reduced_motion:
		for i in 6:
			tween.tween_property(s, "position", at + Vector2(10.0 * (1 if i % 2 == 0 else -1), -18.0 - 12.0 * i), 0.22).set_delay(0.22 * i)
			tween.tween_callback(s.set_texture.bind(load(BUTTERFLY % (i % 2)))).set_delay(0.22 * i)
	tween.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.9)
	tween.chain().tween_callback(s.queue_free)


func _free_at(feet: Vector2) -> bool:
	var c := MapMonster.cell_of(Vector2i(feet.round()))
	return c.y >= 0 and c.y < _lines.size() and c.x >= 0 and c.x < _lines[0].length() \
		and ZoneRules.walkable(_lines[c.y][c.x]) and not world.blocked_cells.has(c)


func _physics_process(_delta: float) -> void:
	if world == null:
		return
	_cooldown = maxi(0, _cooldown - 1)
	safe = maxi(0, safe - 1)
	show_life = maxi(0, show_life - 1)
	if _slash_left > 0:
		_slash_left -= 1
		_slash.visible = _slash_left > 0
	if not _can_play():
		return
	for c in list.duplicate():
		_tick(c)


func _tick(c: Dictionary) -> void:
	var sprite: Sprite2D = c["sprite"]
	var to := world.body.global_position - sprite.position
	var near: bool = to.length() < SIGHT and world.body.global_position.distance_to(c["home"]) < LEASH + SIGHT
	c["timer"] += 1
	match c["mood"]:
		Mood.REST:
			_pose(c, 0, 0.0)
			if near and not _seen:
				_seen = true
				noticed.emit()
			if c["timer"] >= REST_FRAMES:
				c["timer"] = 0
				c["mood"] = Mood.WINDUP
				var back: Vector2 = c["home"] - sprite.position
				if near and back.length() < LEASH:
					c["dir"] = to.normalized()
				elif back.length() > 24.0:
					c["dir"] = back.normalized()
				else:
					c["dir"] = Vector2.from_angle(randf() * TAU) * 0.6
		Mood.WINDUP:
			_pose(c, 1, 0.0)
			if c["timer"] >= WINDUP_FRAMES:
				c["timer"] = 0
				c["mood"] = Mood.HOP
		Mood.HOP:
			_step(c, c["dir"] * HOP_SPEED)
			_pose(c, 0, 10.0 * sin(PI * float(c["timer"]) / HOP_FRAMES))
			if to.length() < TOUCH:
				_touch()
			if c["timer"] >= HOP_FRAMES:
				c["timer"] = 0
				c["mood"] = Mood.REST
		Mood.HURT:
			if c["timer"] <= 8:
				_step(c, c["dir"] * 2.5)
			_pose(c, 1, 0.0)
			if c["timer"] >= 18:
				c["timer"] = REST_FRAMES / 2
				c["mood"] = Mood.REST


func _step(c: Dictionary, move: Vector2) -> void:
	var sprite: Sprite2D = c["sprite"]
	for axis in [Vector2(move.x, 0), Vector2(0, move.y)]:
		if _free_at(sprite.position + axis):
			sprite.position += axis


func _pose(c: Dictionary, low: int, lift: float) -> void:
	var sprite: Sprite2D = c["sprite"]
	sprite.texture = c["tex"][low]
	sprite.offset = Vector2(-sprite.texture.get_width() / 2, -sprite.texture.get_height() - roundf(lift))


func _touch() -> void:
	if safe > 0 or state.party.is_empty():
		return
	safe = SAFE_FRAMES
	show_life = SAFE_FRAMES * 2
	var ilan: Character = state.party[0]
	ilan.hp = maxi(1, ilan.hp - DAMAGE)
	GameAudio.play("hit")
	fx.burst(world.body.global_position - Vector2(0, 14), [DesignTokens.TV_RUST_4, DesignTokens.TV_FIRE_4], 6)
	fx.shake(2, 8)
