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
## Cuadros dibujados de cada golpe: toma de impulso, golpe y recogida.
const SWINGS := [["slash", [1, 2], [3, 4], [5, 4]], ["backslash", [0], [1, 2], [6, 9, 10]], ["halfslash", [0, 1], [2, 3], [4, 5]]]

const STAFF: Texture2D = preload("res://assets/world/living/staff.png")

var world: LivingForest
var sprite := LivingCast.new()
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
var grip := 0


func _ready() -> void:
	sprite.setup("ilan")
	staff.texture = STAFF
	staff.centered = false
	staff.offset = Vector2(-4, -2)
	staff.visible = false
	add_child(staff)
	add_child(sprite)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, maxf(5.0, 11.0 - lift * 0.12), Color(0.07, 0.05, 0.16, 0.42))


func body() -> Vector2:
	return position - Vector2(0, 18)


func tick(dt: float, input: Vector2, pressed: Dictionary) -> void:
	clock += dt
	safe = maxf(0.0, safe - dt)
	dash_wait = maxf(0.0, dash_wait - dt)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 14.0))
	sprite.face = face
	match state:
		"free":
			_free(dt, input, pressed)
		"attack":
			_attack(dt, input, pressed)
		"spin":
			velocity = velocity.lerp(input * SPEED * 0.5, dt * 10.0)
			face = Vector2.RIGHT.rotated(clock * 26.0)
			sprite.face = face
			sprite.pose("slash", 4)
			if not struck:
				struck = true
				world.hit(position, REACH + (34.0 if world.gifts.get("conch", false) else 18.0), Vector2.ZERO, TAU, 3, 220.0)
			if clock > 0.30:
				_go("free")
		"dig":
			velocity = velocity.lerp(Vector2.ZERO, dt * 14.0)
			grip = mini(5, int(clock / 0.07))
			sprite.pose("slash", grip)
			if not struck and clock > 0.2:
				struck = true
				squash = Vector2(1.1, 0.9)
				world.dig(position, face)
			if clock > 0.42:
				_go("free")
		"dash":
			sprite.pose("run", 3)
			velocity = face * DASH_SPEED * (1.0 - clock / DASH_TIME * 0.45)
			if int(clock * 60) % 3 == 0:
				world.fx.ghost(sprite.texture, sprite.region_rect, position + sprite.offset)
			if clock > DASH_TIME:
				_go("free")
				velocity = face * SPEED
				world.fx.burst(position, [Color("#e8cf98"), Color("#c48a52")], 5, 50, 25)
		"hurt":
			sprite.pose("hurt", mini(5, int(clock * 9.0)) if hearts == 0 else 1)
			velocity = velocity.lerp(Vector2.ZERO, dt * 9.0)
			if clock > 0.26 and hearts > 0:
				_go("free")
		"hop":
			var k := minf(1.0, clock / 0.42)
			sprite.pose("jump", 1 + int(k * 3.9))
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
			if hearts > 0:
				sprite.pose("idle", int(clock * 1.8) % 2)
	if state != "hop":
		position = world.slide(position, velocity * dt)
	_show()


func _go(next: String) -> void:
	state = next
	clock = 0.0
	struck = false


func _free(dt: float, input: Vector2, pressed: Dictionary) -> void:
	var speed := SPEED * world.drag(position) * (0.55 if world.on_ladder(position) else 1.0) * (0.5 if held > 0.2 else 1.0)
	velocity = velocity.move_toward(input * speed, (900.0 if input != Vector2.ZERO else 1300.0) * dt)
	if input != Vector2.ZERO:
		face = input.normalized()
	if pressed.get("attack", false):
		_swing(0)
		return
	if pressed.get("tool", false) and world.mark >= world.tool_mark:
		held = 0.0
		_go("dig")
		world.sound("swing2", 0.8, -13.0)
		return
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
		world.band.learn(LivingBand.Act.HEAVY)
		world.sound("swing3", 0.8)
		world.fx.slash(body(), 0.0, REACH + (30 if world.gifts.get("conch", false) else 14), TAU * 0.98, 1, 0.26)
		return
	else:
		held = 0.0
	if pressed.get("dodge", false) and dash_wait <= 0.0:
		dash_wait = 0.27 if world.gifts.get("goat", false) else 0.42
		safe = maxf(safe, DASH_TIME + 0.06)
		world.band.learn(LivingBand.Act.AWAY)
		_go("dash")
		squash = Vector2(1.25, 0.8)
		world.sound("dash", randf_range(0.95, 1.1))
		return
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
			return
	else:
		against = 0.0
	sprite.face = face
	if world.on_ladder(position):
		walk -= velocity.y * dt / 7.0
		sprite.pose("climb", posmod(int(floorf(walk)), 6))
		return
	if velocity.length() < 12.0:
		walk = 0.0
		sprite.pose("combat_idle" if world.near_foe(150.0) else "idle", int(clock * 2.2) % 2)
		return
	var running := velocity.length() > 78.0
	walk += velocity.length() * dt / (10.5 if running else 6.5)
	var f := int(walk) % 8
	sprite.pose("run" if running else "walk", f if running else f + 1)
	if f != footfall:
		footfall = f
		if f % 4 == 1:
			squash = Vector2(1.04, 0.96)
			world.sound("step%d" % (1 + randi() % 2), randf_range(0.9, 1.15), -16.0)
			world.fx.burst(position, [Color("#e8cf98", 0.7)], 3, 30, 18)


func _swing(index: int) -> void:
	step = index
	queued = false
	held = 0.0
	_go("attack")
	world.band.learn(LivingBand.Act.QUICK)


func _attack(dt: float, input: Vector2, pressed: Dictionary) -> void:
	var t: Array = COMBO[step]
	if pressed.get("attack", false):
		queued = true
	if pressed.get("dodge", false) and dash_wait <= 0.0 and clock > t[0]:
		if input != Vector2.ZERO:
			face = input.normalized()
		dash_wait = 0.27 if world.gifts.get("goat", false) else 0.42
		safe = maxf(safe, DASH_TIME + 0.06)
		world.sound("dash")
		world.band.learn(LivingBand.Act.AWAY)
		_go("dash")
		return
	if clock < t[0]:
		velocity = velocity.lerp(Vector2.ZERO, dt * 16.0)
		_swing_pose(1, clock / t[0])
		return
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
		world.hit(position, REACH + (8 if step == 2 else 0), face, 2.3, t[3] + int(step == 2 and world.gifts.get("edge", false)), 150.0 if step < 2 else 260.0)
	velocity = velocity.lerp(Vector2.ZERO, dt * 11.0)
	if clock < t[0] + t[1]:
		_swing_pose(2, (clock - t[0]) / t[1])
		return
	if queued and step < 2 and clock > t[0] + t[1] + 0.03:
		_swing(step + 1)
		return
	if clock > t[0] + t[1] + t[2]:
		_go("free")
		return
	_swing_pose(3, (clock - t[0] - t[1]) / t[2])


func _swing_pose(part: int, k: float) -> void:
	var frames: Array = SWINGS[step][part]
	grip = frames[clampi(int(k * frames.size()), 0, frames.size() - 1)]
	sprite.face = face
	sprite.pose(SWINGS[step][0], grip)


func damage(amount: int, from: Vector2) -> void:
	if safe > 0.0 or state in ["hop", "talk"]:
		return
	hearts = maxi(0, hearts - amount)
	world.band.judge(-4.0)
	safe = (1.8 if GameOptions.calm_combat else 1.1) + (0.4 if world.gifts.get("bark", false) else 0.0)
	held = 0.0
	_go("hurt")
	velocity = (position - from).normalized() * 230.0
	world.freeze(6)
	world.shake(5.0)
	world.sound("hurt")
	world.fx.burst(body(), [DesignTokens.EMBER_500, Color.WHITE], 10, 120)
	if hearts == 0 and world.bread:  # El pan de Rosa lo levanta una vez por región.
		world.bread = false
		hearts = max_hearts / 2
		safe = 2.0
		world.sound("heal", 1.3, -6.0)
		world.fx.ring(body(), 40, DesignTokens.EMBER_300)
		world.hud.say("El pan de Rosa te levantó", 3.0)
	if hearts == 0:
		world.fallen()


func _show() -> void:
	sprite.scale = squash
	sprite.position = Vector2(0, -lift).round()
	sprite.modulate.a = 0.35 if safe > 0.0 and state != "dash" and int(safe * 20) % 2 == 0 else 1.0
	staff.visible = state in ["attack", "spin", "dig"] or held > 0.15
	staff.texture = world.tool_texture if state == "dig" else STAFF
	staff.offset = Vector2(-4, -6) if state == "dig" else Vector2(-4, -2)
	staff.show_behind_parent = false
	staff.z_index = -1 if sprite.side() == 0 else 1
	var a := face.angle()
	if state == "attack":
		var t: Array = COMBO[step]
		var side := -1.0 if step == 1 else 1.0
		var k := clampf((clock - t[0]) / t[1], 0.0, 1.0)
		a += side * lerpf(-1.5, 1.4, k)
	elif state == "dig":
		a += (-1.0 if sprite.side() == 1 else 1.0) * lerpf(-1.9, 0.5, clampf((clock - 0.08) / 0.14, 0.0, 1.0))
	elif held > 0.15:
		a += 2.4
		staff.modulate = Color.WHITE.lerp(Color(2, 1.8, 1.2), minf(1.0, held / CHARGE_TIME))
	if state != "free":
		staff.modulate = Color.WHITE
	staff.rotation = snappedf(a, PI / 16.0)
	var hold := Vector2(cos(a) * 8.0, sin(a) * 6.4 - 17.0)
	if state == "attack":
		hold = sprite.hand(SWINGS[step][0], grip)
	elif state == "dig":
		hold = sprite.hand("slash", grip)
	staff.position = hold.round()
	queue_redraw()
