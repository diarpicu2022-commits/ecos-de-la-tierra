class_name LivingBoss
extends Node2D
## La Llama de la Deforestación. Tres ataques anunciados y un hueco claro después de cada uno.

const LIFE := 46
var world: LivingForest
var sprite := Sprite2D.new()
var glow := PointLight2D.new()
var life := LIFE
var state := "sleep"
var clock := 0.0
var phase := 0.0
var lift := 0.0
var flash := 0.0
var squash := Vector2.ONE
var velocity := Vector2.ZERO
var mark := Vector2.ZERO
var turn := 0
var tired := false
var tone := 0.0


func _ready() -> void:
	sprite.texture = load("res://assets/sprites/world/cast/monster_ashen_forest_sick.png")
	sprite.centered = false
	sprite.offset = Vector2(-54, -110)
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = load("res://src/living/living_fire.gdshader")
	add_child(sprite)
	glow.texture = world.glow_texture
	glow.color = Color(1.0, 0.5, 0.2)
	glow.energy = 1.3
	glow.texture_scale = 2.2
	glow.position = Vector2(0, -50)
	add_child(glow)


func _draw() -> void:
	if state in ["raise", "jump"]:
		var k := minf(1.0, clock / 0.75)
		draw_set_transform(mark - position, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, 58.0, Color(DesignTokens.EMBER_500, 0.22))
		draw_circle(Vector2.ZERO, 58.0 * k, Color(DesignTokens.EMBER_400, 0.30))
		draw_arc(Vector2.ZERO, 58.0, 0, TAU, 48, DesignTokens.EMBER_300, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, maxf(18.0, 42.0 - lift * 0.25), Color(0.07, 0.05, 0.16, 0.45))


func _go(next: String) -> void:
	state = next
	clock = 0.0


func angry() -> bool:
	return life <= LIFE / 2


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 9.0))
	var hero := world.hero
	var to := hero.position - position
	match state:
		"stalk":
			velocity = to.normalized() * (46.0 if angry() else 32.0) * (0.0 if to.length() < 46.0 else 1.0)
			lift = absf(sin(phase * 4.0)) * 4.0
			if to.length() < 34.0:
				hero.damage(1, position)
			if clock > (0.9 if angry() else 1.4):
				turn += 1
				match turn % 3:
					1:
						mark = hero.position
						_go("raise")
						world.sound("roar", 0.9)
					2: _go("inhale")
					_:
						mark = hero.position
						_go("brace")
		"raise":
			velocity = Vector2.ZERO
			squash = squash.lerp(Vector2(1.18, 0.82), 0.2)
			if clock > 0.75:
				_go("jump")
				squash = Vector2(0.8, 1.25)
				velocity = (mark - Vector2(0, 14) - position) / 0.34
				world.sound("swing3", 0.6)
		"jump":
			lift = sin(minf(1.0, clock / 0.34) * PI) * 54.0
			if clock > 0.34:
				lift = 0.0
				velocity = Vector2.ZERO
				squash = Vector2(1.35, 0.66)
				world.shake(8.0)
				world.freeze(4)
				world.sound("slam")
				world.fx.ring(mark, 66, DesignTokens.EMBER_300, 0.4)
				world.fx.burst(mark, [Color("#7d4b35"), Color("#a06741"), DesignTokens.EMBER_400], 34, 190, 110, 3)
				if (hero.position - mark).length() < 60.0:
					hero.damage(2, mark)
				if angry():
					for i in 8:
						world.spit(position - Vector2(0, 8), Vector2.RIGHT.rotated(i * TAU / 8.0))
				_go("stuck")
		"inhale":
			velocity = Vector2.ZERO
			squash = squash.lerp(Vector2(0.88, 1.12), 0.2)
			if int(clock * 60) % 4 == 0:
				var a := randf() * TAU
				world.fx.drift(position + Vector2(cos(a), sin(a)) * 60 - Vector2(0, 50), DesignTokens.EMBER_300, -Vector2(cos(a), sin(a)) * 90, 0.6, 2, 0.0)
			if clock > 0.7:
				var shots := 7 if angry() else 5
				for i in shots:
					world.spit(position - Vector2(0, 40), to.normalized().rotated((i - (shots - 1) / 2.0) * 0.27))
				world.sound("fire")
				world.shake(3.0)
				squash = Vector2(1.25, 0.8)
				_go("stuck")
		"brace":
			velocity = -to.normalized() * 24.0
			flash = 0.4 if int(clock * 12) % 2 == 0 else 0.0
			if clock > 0.6:
				velocity = to.normalized() * 330.0
				world.sound("fire", 1.2)
				_go("rush")
		"rush":
			if int(clock * 60) % 3 == 0:
				world.fx.burst(position, [DesignTokens.EMBER_400, DesignTokens.EMBER_300], 3, 60, 60)
			if to.length() < 40.0:
				hero.damage(1, position)
			if clock > 0.48:
				velocity = Vector2.ZERO
				world.shake(4.0)
				_go("stuck")
		"stuck":
			# El hueco: queda sin aliento y recibe el doble.
			velocity = Vector2.ZERO
			tired = true
			lift = 0.0
			if clock > (1.1 if angry() else 1.6):
				tired = false
				_go("stalk")
		"kneel":
			velocity = Vector2.ZERO
			tone = minf(1.0, tone + dt * 0.8)
	position = world.slide(position, velocity * dt, true)
	sprite.flip_h = to.x > 0.0 and state != "kneel"
	sprite.scale = squash * Vector2(1.0, 1.0 + sin(phase * 2.6) * 0.015)
	sprite.position = Vector2(0, -lift).round()
	sprite.modulate = Color.WHITE.lerp(Color(0.62, 0.55, 0.72), tone if state == "kneel" else (0.55 if tired else 0.0))
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	sprite.material.set_shader_parameter("flicker", 0.3 if tired or state == "kneel" else 1.4)
	glow.energy = (0.4 if state == "kneel" else 1.2) + sin(phase * 10.0) * 0.14
	if randf() < (0.1 if tired else 0.45):
		world.fx.drift(position + Vector2(randf_range(-38, 38), -60 - lift), [DesignTokens.EMBER_300, DesignTokens.EMBER_400, DesignTokens.EMBER_500].pick_random(), Vector2(0, randf_range(-60, -30)), 1.0, randi_range(1, 2), 4.0)
	queue_redraw()


func strike(power: int, _push: Vector2) -> void:
	if state in ["sleep", "kneel"]:
		return
	life = maxi(0, life - power * (2 if tired else 1))
	flash = 1.0
	world.fx.burst(position - Vector2(0, 34), [Color.WHITE, DesignTokens.EMBER_300, Color("#6b3f2e")], 16 if tired else 7, 150)
	if tired:
		world.sound("crit", randf_range(0.95, 1.1))
	if life == 0:
		tired = false
		_go("kneel")
		world.boss_down()
