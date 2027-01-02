class_name LivingHero
extends Node2D
## Ilan con peso: acelera, frena, encadena tres golpes, carga, esquiva y salta los bordes.

const SPEED := 118.0
const DASH_SPEED := 330.0
const DASH_TIME := 0.17
const REACH := 40.0
## Impulso, golpe y recogida de cada paso del combo, en segundos.
const COMBO := [[0.05, 0.09, 0.13, 1, 90.0], [0.04, 0.09, 0.14, 1, 100.0], [0.09, 0.11, 0.24, 2, 170.0]]
const CHARGE_TIME := 0.5

var world: LivingForest
var sprite := Sprite2D.new()
var staff := Sprite2D.new()
var face := Vector2.DOWN
var velocity := Vector2.ZERO
var state := "free"
var clock := 0.0
var step := 0
var queued := false
var hearts := 10  ## En medios corazones.
var max_hearts := 10
var safe := 0.0
var dash_wait := 0.0
var held := 0.0
var walk := 0.0
var hop_from := Vector2.ZERO
var hop_to := Vector2.ZERO
var lift := 0.0
var against := 0.0
var squash := Vector2.ONE
var struck := false
var footfall := 0


func _ready() -> void:
	sprite.texture = load("res://assets/world/living/ilan_moves.png")
	sprite.region_enabled = true
	sprite.centered = false
	sprite.offset = Vector2(-32, -53)
	staff.texture = load("res://assets/world/living/staff.png")
	staff.centered = false
	staff.offset = Vector2(-4, -2)
	staff.visible = false
	add_child(staff)
	add_child(sprite)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, maxf(5.0, 11.0 - lift * 0.12), Color(0.07, 0.05, 0.16, 0.42))


func row() -> int:
	if absf(face.x) > absf(face.y) * 0.9:
		return 3 if face.x > 0 else 2
	return 0 if face.y > 0 else 1


func body() -> Vector2:
	return position - Vector2(0, 18)


func tick(dt: float, input: Vector2, pressed: Dictionary) -> void:
	clock += dt
	safe = maxf(0.0, safe - dt)
	dash_wait = maxf(0.0, dash_wait - dt)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 14.0))
	var pose := 0
	match state:
		"free":
			pose = _free(dt, input, pressed)
		"attack":
			pose = _attack(dt, input, pressed)
		"spin":
			pose = 7
			velocity = velocity.lerp(input * SPEED * 0.5, dt * 10.0)
			face = Vector2.RIGHT.rotated(clock * 26.0)
			if not struck:
				struck = true
				world.hit(position, REACH + 18.0, Vector2.ZERO, TAU, 3, 220.0)
			if clock > 0.30:
				_go("free")
		"dash":
			pose = 9
			velocity = face * DASH_SPEED * (1.0 - clock / DASH_TIME * 0.45)
			if int(clock * 60) % 3 == 0:
				world.fx.ghost(sprite.texture, _region(9), position + sprite.offset)
			if clock > DASH_TIME:
				_go("free")
				velocity = face * SPEED
				world.fx.burst(position, [Color("#e8cf98"), Color("#c48a52")], 5, 50, 25)
		"hurt":
			pose = 10
			velocity = velocity.lerp(Vector2.ZERO, dt * 9.0)
			if clock > 0.26:
				_go("free")
		"hop":
			pose = 9 if clock < 0.18 else 6
			var k := minf(1.0, clock / 0.42)
			position = hop_from.lerp(hop_to, k)
			lift = sin(k * PI) * 26.0 + (1.0 - k) * 0.0
			if k >= 1.0:
				lift = 0.0
				squash = Vector2(1.3, 0.7)
				world.fx.burst(position, [Color("#e8cf98"), Color("#c48a52")], 10, 80, 30)
				world.sound("step1", 0.8)
				world.shake(1.5)
				_go("free")
		"talk":
			velocity = Vector2.ZERO
			pose = 1 if fmod(clock, 1.1) > 0.6 else 0
	if state != "hop":
		position = world.slide(position, velocity * dt)
	_show(pose)


func _go(next: String) -> void:
	state = next
	clock = 0.0
	struck = false


func _free(dt: float, input: Vector2, pressed: Dictionary) -> int:
	var speed := SPEED * (0.55 if world.on_ladder(position) else 1.0) * (0.5 if held > 0.2 else 1.0)
	velocity = velocity.move_toward(input * speed, (900.0 if input != Vector2.ZERO else 1300.0) * dt)
	if input != Vector2.ZERO:
		face = input.normalized()
	if pressed.get("attack", false):
		_swing(0)
		return 6
	if pressed.get("attack_held", false):
		held += dt
		if held > CHARGE_TIME and int(clock * 60) % 6 == 0:
			world.fx.burst(position, [DesignTokens.EMBER_300, Color.WHITE], 1, 40, 70)
		if held - dt <= CHARGE_TIME and held > CHARGE_TIME:
			world.sound("charge")
			world.fx.ring(body(), 22, DesignTokens.EMBER_300)
	elif held > CHARGE_TIME:
		held = 0.0
		_go("spin")
		world.sound("swing3", 0.8)
		world.fx.slash(body(), 0.0, REACH + 14, TAU * 0.98, 1, 0.26)
		return 7
	else:
		held = 0.0
	if pressed.get("dodge", false) and dash_wait <= 0.0:
		dash_wait = 0.42
		safe = maxf(safe, DASH_TIME + 0.06)
		_go("dash")
		squash = Vector2(1.25, 0.8)
		world.sound("dash", randf_range(0.95, 1.1))
		return 9
	if input.y > 0.6 and world.ledge(position):
		against += dt
		if against > 0.14:
			against = 0.0
			hop_from = position
			hop_to = world.landing(position)
			face = Vector2.DOWN
			squash = Vector2(0.8, 1.25)
			world.sound("dash", 1.3)
			_go("hop")
			return 9
	else:
		against = 0.0
	if velocity.length() < 12.0:
		walk = 0.0
		return 1 if fmod(clock, 1.1) > 0.6 else 0
	walk += velocity.length() * dt / 11.0
	var f := int(walk) % 4
	if f != footfall:
		footfall = f
		if f % 2 == 1:
			world.sound("step%d" % (1 + randi() % 2), randf_range(0.9, 1.15), -16.0)
			world.fx.burst(position, [Color("#e8cf98", 0.7)], 2, 26, 18)
	return 2 + f


func _swing(index: int) -> void:
	step = index
	queued = false
	held = 0.0
	_go("attack")


func _attack(dt: float, input: Vector2, pressed: Dictionary) -> int:
	var t: Array = COMBO[step]
	if pressed.get("attack", false):
		queued = true
	if pressed.get("dodge", false) and dash_wait <= 0.0 and clock > t[0]:
		if input != Vector2.ZERO:
			face = input.normalized()
		dash_wait = 0.42
		safe = maxf(safe, DASH_TIME + 0.06)
		world.sound("dash")
		_go("dash")
		return 9
	if clock < t[0]:
		velocity = velocity.lerp(Vector2.ZERO, dt * 16.0)
		return 6
	if not struck:
		struck = true
		if input != Vector2.ZERO:
			face = input.normalized()
		face = world.assist(position, face)
		velocity = face * t[4]
		squash = Vector2(1.16, 0.88)
		var side := -1 if step == 1 else 1
		world.sound("swing%d" % (step + 1), randf_range(0.94, 1.06))
		world.fx.slash(body() + face * 4.0, face.angle(), REACH + (8 if step == 2 else 0), 2.5 if step < 2 else 3.4, side, 0.15)
		world.hit(position, REACH + (8 if step == 2 else 0), face, 2.3, t[3], 150.0 if step < 2 else 260.0)
	velocity = velocity.lerp(Vector2.ZERO, dt * 11.0)
	if clock < t[0] + t[1]:
		return 7
	if queued and step < 2 and clock > t[0] + t[1] + 0.03:
		_swing(step + 1)
		return 6
	if clock > t[0] + t[1] + t[2]:
		_go("free")
	return 8


func damage(amount: int, from: Vector2) -> void:
	if safe > 0.0 or state in ["hop", "talk"]:
		return
	hearts = maxi(0, hearts - amount)
	safe = 1.1
	held = 0.0
	_go("hurt")
	velocity = (position - from).normalized() * 230.0
	world.freeze(6)
	world.shake(5.0)
	world.sound("hurt")
	world.fx.burst(body(), [DesignTokens.EMBER_500, Color.WHITE], 10, 120)
	if hearts == 0:
		world.fallen()


func _region(pose: int) -> Rect2:
	return Rect2(pose * 64, row() * 56, 64, 56)


func _show(pose: int) -> void:
	sprite.region_rect = _region(pose)
	sprite.scale = squash
	sprite.position = Vector2(0, -lift).round()
	sprite.modulate.a = 0.35 if safe > 0.0 and state != "dash" and int(safe * 20) % 2 == 0 else 1.0
	staff.visible = state in ["attack", "spin"] or held > 0.15
	staff.show_behind_parent = false
	staff.z_index = -1 if row() == 1 else 1
	var a := face.angle()
	if state == "attack":
		var t: Array = COMBO[step]
		var side := -1.0 if step == 1 else 1.0
		var k := clampf((clock - t[0]) / t[1], 0.0, 1.0)
		a += side * lerpf(-1.5, 1.4, k)
	elif held > 0.15:
		a += 2.4
		staff.modulate = Color.WHITE.lerp(Color(2, 1.8, 1.2), minf(1.0, held / CHARGE_TIME))
	if state != "free":
		staff.modulate = Color.WHITE
	staff.rotation = snappedf(a, PI / 16.0)
	staff.position = (Vector2(cos(a), sin(a) * 0.8) * 8.0 + Vector2(0, -17)).round()
	queue_redraw()
