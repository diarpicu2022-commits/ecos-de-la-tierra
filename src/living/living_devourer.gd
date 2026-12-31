class_name LivingDevourer
extends LivingBoss
## Devorador de Petróleo. Muerde derecho, escupe charcos y se hunde para salir debajo de Ilan.

var shift := Vector2.ZERO


func _init() -> void:
	title = "Devorador de Petróleo"
	full = 52
	life = full
	girth = 50.0
	feed_say = "¡Está bebiendo! Pon barreras en los canales con %s"
	starve_say = "Se quedó sin de dónde beber. ¡Ahora!"
	cover_say = "El alquitrán lo cubre mientras bebe. Barreras con %s"
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_devourer.json")).devourer


func _ready() -> void:
	super()
	sprite.texture = load("res://assets/world/living/devourer.png")
	sprite.offset = Vector2(-120, -156)
	glow.color = Color(0.75, 0.5, 1.0)
	glow.energy = 0.5


func _draw() -> void:
	var k := 0.0
	if state == "raise":
		# La mordida se ve venir: una franja del cuerpo a la marca.
		k = minf(1.0, clock / 0.7)
		var way := (mark - position).normalized()
		var side := way.orthogonal() * 20.0
		var far := way * 150.0
		draw_colored_polygon(PackedVector2Array([side, side + far, far - side, -side]), Color(DesignTokens.EMBER_500, 0.22))
		draw_colored_polygon(PackedVector2Array([side, side + far * k, far * k - side, -side]), Color(DesignTokens.EMBER_400, 0.26))
	elif state == "under":
		k = clampf((clock - 0.9) / 0.6, 0.0, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
		draw_circle(Vector2.ZERO, 30.0 + 34.0 * k, Color("#0c0912", 0.85))
		draw_arc(Vector2.ZERO, 64.0, 0, TAU, 48, DesignTokens.EMBER_300 if k > 0.0 else Color("#61557a"), 2.0)
		draw_set_transform(Vector2.ZERO)


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 9.0))
	var hero := world.hero
	var to := hero.position - position
	var tarry := world as LivingBasin
	match state:
		"stalk":
			velocity = to.normalized() * (52.0 if angry() else 38.0) * (0.0 if to.length() < 62.0 else 1.0)
			if Vector2(to.x, to.y * 1.7).length() < 53.0:
				hero.damage(1, position)
			if meals < 2 and life <= full * (2 - meals) / 3:
				meals += 1
				_go("home")
			elif clock > (0.9 if angry() else 1.4):
				turn += 1
				mark = hero.position
				match turn % 3:
					1:
						mark = world.prey(position, 170.0)
						world.sound("roar", 1.2)
						_go("raise")
					2: _go("inhale")
					_:
						world.sound("roar", 0.9)
						_go("dive")
		"home":
			_go_home()
		"feed":
			_feed()
		"raise":
			velocity = Vector2.ZERO
			if clock > 0.7:
				velocity = (mark - position).normalized() * 420.0
				world.sound("swing3", 0.6)
				_go("bite")
		"bite":
			if to.length() < 52.0 or to.length() < 100.0 and to.normalized().dot(velocity.normalized()) > 0.85:
				hero.damage(2, position)
			if clock > 0.26:
				velocity = Vector2.ZERO
				world.shake(5.0)
				world.sound("slam", 1.2)
				from_jump = true
				_go("stuck")
		"inhale":
			velocity = Vector2.ZERO
			if clock > 0.7:
				var many := 5 if angry() else 3
				for i in many:
					var spread := Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(randf() * TAU) * randf_range(46, 92)
					tarry.throw_tar(position + Vector2(-46.0 if to.x < 0.0 else 46.0, -70), hero.position + spread, 0.75 + i * 0.09)
				world.sound("fire", 0.6)
				from_jump = false
				_go("stuck")
		"dive":
			velocity = Vector2.ZERO
			if clock > 0.55:
				_go("under")
				world.sound("step1", 0.5)
		"under":
			velocity = to.limit_length(1.0) * (150.0 if clock < 0.9 else 0.0)
			if clock > 1.5:
				world.shake(8.0)
				world.freeze(4)
				world.sound("slam", 0.8)
				world.fx.burst(position, [Color("#2c2538"), Color("#61557a"), Color("#d2508c"), Color("#4fc0a8")], 40, 200, 130, 3)
				world.fx.ring(position, 70, Color("#9c92b8"), 0.4)
				if to.length() < 62.0:
					hero.damage(2, position)
				for i in 4 if angry() else 3:
					var p := position + Vector2.RIGHT.rotated(i * TAU / 3.0 + randf()) * randf_range(80, 118)
					tarry.throw_tar(position - Vector2(0, 30), p, 0.5)
				_go("rise")
		"rise":
			velocity = Vector2.ZERO
			if clock > 0.4:
				from_jump = false
				_go("stuck")
		"stuck":
			velocity = Vector2.ZERO
			tired = true
			if clock > (1.2 if angry() else 1.7) + rest + (0.5 if GameOptions.calm_combat else 0.0):
				tired = false
				rest = 0.0
				_go("stalk")
		"kneel":
			velocity = Vector2.ZERO
			tone = minf(1.0, tone + dt * 0.8)
	position = world.slide(position, velocity * dt, true)
	# Los anillos son macizos: nadie queda parado adentro.
	if state not in ["under", "dive", "bite", "sleep"] and not world.cinema:
		var off := hero.position - position
		var flat := Vector2(off.x, off.y * 1.7)
		if flat.length() < 50.0:
			var out := flat.normalized() * 50.0 if flat.length() > 1.0 else Vector2(0, 50)
			hero.position = world.slide(hero.position, Vector2(out.x, out.y / 1.7) - off)
	if state not in ["bite", "stuck", "kneel"]:
		sprite.flip_h = to.x > 0.0
	sprite.scale = squash
	_pose()
	sprite.visible = state != "under"
	sprite.modulate = Color.WHITE.lerp(Color(0.72, 0.66, 0.8), tone if state == "kneel" else (0.5 if tired else 0.0))
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	sprite.material.set_shader_parameter("flicker", 0.0)
	queue_redraw()


func _pose() -> void:
	var clip := "idle"
	var f := int(phase * 8.0)
	match state:
		"stalk", "home":
			clip = "slide"
			f = int(phase * 10.0)
		"feed":
			clip = "inhale"
			f = 2 + int(clock * 7.0) % 3
		"raise":
			clip = "raise"
			f = mini(5, int(clock / 0.11))
		"bite":
			clip = "bite"
			f = mini(1, int(clock / 0.08))
		"inhale":
			clip = "inhale"
			f = mini(4, int(clock / 0.14))
		"dive":
			clip = "dive"
			f = mini(6, int(clock / 0.08))
		"rise":
			clip = "dive"
			f = maxi(0, 6 - int(clock / 0.055))
		"under", "sleep":
			clip = "dive"
			f = 6
		"stuck":
			clip = "bite" if from_jump else "spit"
			f = (2 if from_jump else 0) + int(clock / 0.1)
			if f >= int(clips[clip][1]):
				clip = "tired"
				f = int(phase * 6.0)
		"kneel":
			clip = "tired"
			f = int(phase * 3.0)
	if flash > 0.55 and state in ["stalk", "stuck"]:
		clip = "hurt"
		f = 0
	sprite.region_rect = Rect2((f % int(clips[clip][1])) * 240, int(clips[clip][0]) * 196, 240, 196)


func shut_in() -> bool:
	return super() or state in ["dive", "under", "rise"]


func threat(p: Vector2) -> int:
	var d := p.distance_to(position)
	match state:
		"raise":
			return int(_in_line(p, mark, 160.0, 26.0))
		"bite":
			return 2 if d < 52.0 or _in_line(p, position + velocity, 100.0, 30.0) else 0
		"under":
			return int(clock > 0.7 and d < 68.0)
		"rise":
			return 2 if clock < 0.05 and d < 60.0 else 0
	return 0


func strike(power: int, push: Vector2) -> void:
	if state in ["dive", "under", "rise"]:
		return
	super(power, push)
