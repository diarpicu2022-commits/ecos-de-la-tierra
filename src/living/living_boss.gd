class_name LivingBoss
extends Node2D
## La Llama de la Deforestación. Tres ataques anunciados y un hueco claro después de cada uno.

var full := 46  ## Crece con la cantidad de compañeros de la región.
var title := "Llama de la Deforestación"
var girth := 30.0
var feed_say := "¡Está comiendo! Corta las hojas con %s"
var starve_say := "Se quedó sin comida. ¡Ahora!"
var cover_say := "El fuego la cubre mientras come. Corta las hojas con %s"
var world: LivingForest
var sprite := Sprite2D.new()
var glow := PointLight2D.new()
var life := full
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
var from_jump := false
var meals := 0  ## Veces que ya llamó a las hojas.
var lit := false
var rest := 0.0  ## Cansancio extra cuando se queda sin comida.
var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_flame.json")).flame_boss


func _ready() -> void:
	sprite.texture = load("res://assets/world/living/flame_boss.png")
	sprite.region_enabled = true
	sprite.centered = false
	sprite.offset = Vector2(-100, -146)
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = load("res://src/living/living_beast.gdshader")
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
	return life <= full / 2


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
			if meals < 2 and life <= full * (2 - meals) / 3:
				meals += 1
				_go("home")
			elif clock > (0.9 if angry() else 1.4):
				turn += 1
				match turn % 3:
					1:
						mark = world.prey(position, 190.0)
						_go("raise")
						world.sound("roar", 0.9)
					2: _go("inhale")
					_:
						mark = hero.position
						_go("brace")
		"home":
			_go_home()
		"feed":
			_feed()
		"raise":
			velocity = Vector2.ZERO
			squash = squash.lerp(Vector2(1.06, 0.95), 0.2)
			if clock > 0.75:
				_go("jump")
				squash = Vector2(0.8, 1.25)
				velocity = (mark - Vector2(0, 14) - position) / 0.34
				world.sound("swing3", 0.6)
				from_jump = true
		"jump":
			lift = sin(minf(1.0, clock / 0.34) * PI) * 54.0
			if clock > 0.34:
				lift = 0.0
				velocity = Vector2.ZERO
				squash = Vector2(1.16, 0.86)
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
			squash = squash.lerp(Vector2(0.97, 1.04), 0.2)
			if int(clock * 60) % 4 == 0:
				var a := randf() * TAU
				world.fx.drift(position + Vector2(cos(a), sin(a)) * 60 - Vector2(0, 50), DesignTokens.EMBER_300, -Vector2(cos(a), sin(a)) * 90, 0.6, 2, 0.0)
			if clock > 0.7:
				var shots := 7 if angry() else 5
				for i in shots:
					world.spit(position - Vector2(0, 40), to.normalized().rotated((i - (shots - 1) / 2.0) * 0.27))
				world.sound("fire")
				world.shake(3.0)
				squash = Vector2(1.1, 0.92)
				from_jump = false
				_go("stuck")
		"brace":
			velocity = -to.normalized() * 24.0
			flash = 0.4 if int(clock * 12) % 2 == 0 else 0.0
			if clock > 0.6:
				velocity = to.normalized() * 330.0
				world.sound("fire", 1.2)
				from_jump = false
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
			if clock > (1.1 if angry() else 1.6) + rest + (0.5 if GameOptions.calm_combat else 0.0):
				tired = false
				rest = 0.0
				_go("stalk")
		"kneel":
			velocity = Vector2.ZERO
			tone = minf(1.0, tone + dt * 0.8)
	position = world.slide(position, velocity * dt, true)
	sprite.flip_h = to.x > 0.0 and state != "kneel"
	sprite.scale = squash
	_pose()
	sprite.position = Vector2(0, -lift).round()
	sprite.modulate = Color.WHITE.lerp(Color(0.62, 0.55, 0.72), tone if state == "kneel" else (0.55 if tired else 0.0))
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	sprite.material.set_shader_parameter("flicker", 0.3 if tired or state == "kneel" else 1.4)
	glow.energy = (0.4 if state == "kneel" else 1.2) + sin(phase * 10.0) * 0.14
	if randf() < (0.1 if tired else 0.45):
		world.fx.drift(position + Vector2(randf_range(-38, 38), -60 - lift), [DesignTokens.EMBER_300, DesignTokens.EMBER_400, DesignTokens.EMBER_500].pick_random(), Vector2(0, randf_range(-60, -30)), 1.0, randi_range(1, 2), 4.0)
	queue_redraw()


func _go_home() -> void:
	var back := world.boss_home - Vector2(0, 12) - position
	velocity = back.limit_length(1.0) * minf(110.0, back.length() * 6.0)
	if back.length() < 6.0 or clock > 2.5:
		lit = false
		world.lay_feed(1 + meals)
		world.sound("roar", 0.8)
		world.hud.say(feed_say % GameOptions.key_label("eco"), 6.0)
		_go("feed")


func _feed() -> void:
	velocity = Vector2.ZERO
	if not lit and clock > 2.3:
		lit = true
		for c: Vector2i in world.feed_from:
			world.litter.light(c)
	elif lit and not world.litter.burning():
		from_jump = false
		if world.litter.eaten > 0:
			life = mini(full, life + 4 * world.litter.eaten)
			world.fx.ring(position, 90, DesignTokens.EMBER_300, 0.5)
			world.sound("fire", 0.8)
			world.shake(5.0)
		else:
			rest = 2.2
			world.sound("crit", 0.7)
			world.fx.burst(position - Vector2(0, 40), [DesignTokens.ASH_200, Color("#5c5268")], 40, 120, 150, 3)
			world.hud.say(starve_say, 3.0)
		world.litter.cells.clear()
		_go("stuck")


## Cada estado tiene sus cuadros: el hacha sube antes de caer y los brazos cuelgan al cansarse.
func _pose() -> void:
	var clip := "idle"
	var f := int(phase * 8.0)
	match state:
		"stalk":
			clip = "walk"
			f = int(phase * 10.0) % 8
		"raise":
			clip = "raise"
			f = mini(5, int(clock / 0.11))
		"jump":
			clip = "slam"
			f = 0
		"inhale":
			clip = "inhale"
			f = mini(4, int(clock / 0.14))
		"home":
			clip = "walk"
			f = int(phase * 12.0) % 8
		"feed":
			clip = "inhale"
			f = 2 + int(clock * 7.0) % 3
		"brace":
			clip = "inhale"
			f = 2 + int(clock * 12.0) % 3
		"rush":
			clip = "rush"
			f = int(phase * 14.0) % 4
		"stuck":
			clip = "slam" if from_jump else "blow"
			f = (1 if from_jump else 0) + int(clock / 0.09)
			if f >= int(clips[clip][1]):
				clip = "tired"
				f = int(phase * 6.0) % 6
		"kneel":
			clip = "tired"
			f = int(phase * 3.0) % 6
	if flash > 0.55 and state in ["stalk", "stuck"]:
		clip = "hurt"
		f = 0
	sprite.region_rect = Rect2((f % int(clips[clip][1])) * 200, int(clips[clip][0]) * 184, 200, 184)


## No le entra ningún golpe.
func shut_in() -> bool:
	return state in ["home", "feed", "sleep", "kneel"]


## 0 nada, 1 se ve venir, 2 está pegando ahí.
func threat(p: Vector2) -> int:
	if state == "stuck" and from_jump and clock < 0.05 and p.distance_to(mark) < 58.0:
		return 2
	if state in ["raise", "jump"] and p.distance_to(mark) < 66.0:
		return 1
	if state == "rush":
		return 2 if p.distance_to(position) < 36.0 else 0
	return int(state == "brace" and _in_line(p, world.hero.position, 170.0, 40.0))


func _in_line(p: Vector2, to: Vector2, long: float, wide: float) -> bool:
	var way := (to - position).normalized()
	var d := p - position
	return d.dot(way) > 0.0 and d.dot(way) < long and absf(d.dot(way.orthogonal())) < wide


func strike(power: int, _push: Vector2) -> void:
	if state in ["sleep", "kneel"]:
		return
	if state in ["home", "feed"]:
		world.fx.burst(position - Vector2(0, 34), [DesignTokens.EMBER_300], 5, 90)
		if not world.friend:
			world.hud.say(cover_say % GameOptions.key_label("eco"), 3.0)
		return
	# Mientras le falte llamar comida no cae: la pelea siempre muestra sus dos momentos.
	life = maxi(0 if meals >= 2 else full / 6, life - power * (2 if tired and not world.friend else 1))
	flash = 1.0
	world.fx.burst(position - Vector2(0, 34), [Color.WHITE, DesignTokens.EMBER_300, Color("#6b3f2e")], 16 if tired else 7, 150)
	if tired:
		world.sound("crit", randf_range(0.95, 1.1))
	if life == 0:
		tired = false
		_go("kneel")
		world.boss_down()
