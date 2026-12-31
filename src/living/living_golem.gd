class_name LivingGolem
extends LivingBoss
## Gólem de Plástico. Cerrado no le entra nada. Después de cada golpe se le abre el pecho un momento.

var wave_at := -1.0
var hit_wave := false
var blows := 0


func _init() -> void:
	title = "Gólem de Plástico"
	full = 60
	life = full
	girth = 46.0
	feed_say = "¡Llama más fardos! Sácalos del camino con %s"
	starve_say = "Se quedó sin con qué armarse. ¡Ahora!"
	cover_say = "Está cerrado mientras se arma. Saca los fardos con %s"
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_golem.json")).golem


func _ready() -> void:
	super()
	sprite.texture = load("res://assets/world/living/golem.png")
	sprite.offset = Vector2(-120, -188)
	glow.color = Color(1.0, 0.7, 0.4)
	glow.energy = 0.4


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 50.0, Color(0.07, 0.05, 0.16, 0.42))
	draw_set_transform(Vector2.ZERO)
	if state == "raise":
		var k := minf(1.0, clock / 0.75)
		draw_set_transform(mark - position, 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, 56.0, Color(DesignTokens.EMBER_500, 0.2))
		draw_circle(Vector2.ZERO, 56.0 * k, Color(DesignTokens.EMBER_400, 0.26))
		draw_arc(Vector2.ZERO, 56.0, 0, TAU, 40, DesignTokens.EMBER_300, 2.0)
		draw_set_transform(Vector2.ZERO)
	elif state == "shut":
		var way := (mark - position).normalized()
		var side := way.orthogonal() * 34.0
		var far := way * 250.0
		draw_colored_polygon(PackedVector2Array([side, side + far, far - side, -side]), Color(DesignTokens.EMBER_500, 0.18))
		var k := minf(1.0, clock / 0.7)
		draw_colored_polygon(PackedVector2Array([side, side + far * k, far * k - side, -side]), Color(DesignTokens.EMBER_400, 0.2))
	if wave_at >= 0.0:
		draw_set_transform(mark - position, 0.0, Vector2(1.0, 0.7))
		draw_arc(Vector2.ZERO, wave_at, 0, TAU, 48, Color("#fff0c8"), 4.0)
		draw_arc(Vector2.ZERO, maxf(1.0, wave_at - 6.0), 0, TAU, 48, Color(DesignTokens.EMBER_300, 0.5), 3.0)
		draw_set_transform(Vector2.ZERO)


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 9.0))
	var hero := world.hero
	var to := hero.position - position
	var coast := world as LivingCoast
	match state:
		"stalk":
			velocity = to.normalized() * (44.0 if angry() else 32.0) * (0.0 if to.length() < 66.0 else 1.0)
			if int(phase * 60) % 30 == 0:
				world.sound("step2", 0.45, -12.0)
			if meals < 2 and life <= full * (2 - meals) / 3:
				meals += 1
				_go("home")
			elif clock > (0.8 if angry() else 1.3):
				turn += 1
				match turn % 3:
					1:
						mark = position + (world.prey(position, 170.0) - position).limit_length(118.0)
						world.sound("roar", 0.7)
						_go("raise")
					0: _go("gather")
					_:
						mark = world.prey(position, 220.0)
						world.sound("door", 0.5)
						_go("shut")
		"home":
			_go_home()
		"feed":
			_feed()
		"raise":
			velocity = Vector2.ZERO
			if clock > 0.75:
				world.shake(9.0)
				world.freeze(4)
				world.sound("slam", 0.7)
				world.fx.burst(mark, [Color("#93807a"), Color("#c0b0a0"), Color("#4484d0"), Color("#d84a40")], 36, 190, 120, 3)
				if _flat(hero.position - mark) < 56.0:
					hero.damage(2, mark)
				if angry():
					wave_at = 56.0
					hit_wave = false
				from_jump = true
				_go("stuck")
		"gather":
			velocity = Vector2.ZERO
			if clock > 0.62:
				_go("throw")
				world.sound("swing3", 0.7)
				var many := 5 if angry() else 3
				for i in many:
					var spread := Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(randf() * TAU) * randf_range(48, 96)
					coast.throw_tar(position + Vector2(-58, -96), hero.position + spread, 0.8 + i * 0.1)
		"throw":
			velocity = Vector2.ZERO
			if clock > 0.42:
				from_jump = false
				_go("stuck")
		"shut":
			velocity = Vector2.ZERO
			if clock > 0.7:
				velocity = (mark - position).normalized() * 360.0
				world.sound("swing3", 0.5)
				_go("roll")
		"roll":
			if int(clock * 60) % 3 == 0:
				world.fx.burst(position, [Color("#93807a"), Color("#c0b0a0"), Color("#4484d0")], 3, 70, 50)
			if to.length() < 48.0:
				hero.damage(2, position)
			if clock > 0.62:
				velocity = Vector2.ZERO
				world.shake(6.0)
				world.sound("slam", 1.0)
				from_jump = false
				_go("stuck")
		"stuck":
			velocity = Vector2.ZERO
			tired = true
			if clock > (1.5 if angry() else 1.9) + rest + (0.5 if GameOptions.calm_combat else 0.0):
				tired = false
				rest = 0.0
				world.sound("door", 0.6)
				_go("stalk")
		"kneel":
			velocity = Vector2.ZERO
			tone = minf(1.0, tone + dt * 0.8)
	if wave_at >= 0.0:
		wave_at += 210.0 * dt
		if not hit_wave and absf(_flat(hero.position - mark) - wave_at) < 9.0:
			hit_wave = true
			hero.damage(1, mark)
		if wave_at > 170.0:
			wave_at = -1.0
	position = world.slide(position, velocity * dt, true)
	if state not in ["roll", "sleep"] and not world.cinema:
		var off := hero.position - position
		var flat := Vector2(off.x, off.y * 1.7)
		if flat.length() < 46.0:
			var out := flat.normalized() * 46.0 if flat.length() > 1.0 else Vector2(0, 46)
			hero.position = world.slide(hero.position, Vector2(out.x, out.y / 1.7) - off)
	sprite.flip_h = to.x > 0.0 and state in ["gather", "throw"]
	sprite.scale = squash
	_pose()
	sprite.modulate = Color.WHITE.lerp(Color(0.72, 0.66, 0.8), tone if state == "kneel" else 0.0)
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	sprite.material.set_shader_parameter("flicker", 0.0)
	glow.energy = 1.1 if tired else 0.35
	queue_redraw()


func _flat(d: Vector2) -> float:
	return Vector2(d.x, d.y / 0.7).length()


func _pose() -> void:
	var clip := "idle"
	var f := int(phase * 7.0)
	match state:
		"stalk", "home":
			clip = "walk"
			f = int(phase * 8.0)
		"feed":
			clip = "gather"
			f = int(clock * 5.0) % 5
		"raise":
			clip = "raise"
			f = mini(5, int(clock / 0.12))
		"gather":
			clip = "gather"
			f = mini(4, int(clock / 0.12))
		"throw":
			clip = "throw"
			f = mini(3, int(clock / 0.1))
		"shut":
			clip = "shut"
			f = mini(4, int(clock / 0.1))
		"roll":
			clip = "shut"
			f = 4
		"stuck":
			clip = "slam" if from_jump else "tired"
			f = int(clock / 0.07) if from_jump else int(phase * 6.0)
			if from_jump and f >= int(clips.slam[1]):
				clip = "tired"
				f = int(phase * 6.0)
		"sleep", "kneel":
			clip = "tired"
			f = int(phase * 3.0)
	if flash > 0.55 and tired:
		clip = "hurt"
		f = 0
	sprite.region_rect = Rect2((f % int(clips[clip][1])) * 240, int(clips[clip][0]) * 226, 240, 226)


func shut_in() -> bool:
	return not tired


func threat(p: Vector2) -> int:
	match state:
		"raise":
			return int(_flat(p - mark) < 62.0)
		"stuck":
			return 2 if from_jump and clock < 0.05 and _flat(p - mark) < 54.0 else 0
		"shut":
			return int(_in_line(p, mark, 250.0, 40.0))
		"roll":
			return 2 if p.distance_to(position) < 44.0 else int(_in_line(p, position + velocity, 150.0, 40.0))
	return 0


func strike(power: int, push: Vector2) -> void:
	if not tired and state not in ["home", "feed", "sleep", "kneel"]:
		world.sound("hit1", 0.5, -6.0)
		world.fx.burst(position - Vector2(0, 44), [Color("#cfced8"), Color.WHITE], 5, 80)
		world.hud.say("Está cerrado. Espera a que golpee y se le abra el pecho", 2.5)
		return
	if tired and not world.friend:  # Abierto entra un golpe fuerte y uno normal. Así la pelea tiene varias vueltas.
		blows += 1
		life += power if blows % 2 == 0 else 0
	super(power, push)
