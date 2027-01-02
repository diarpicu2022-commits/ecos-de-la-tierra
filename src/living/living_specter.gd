class_name LivingSpecter
extends LivingBoss
## Espectro del Monocultivo. Se copia, y mientras quede un eco está cerrado y se rehace.

const HOLD := 13.0  ## Lo que aguanta cerrado antes de recoger a sus ecos.
var mend := 0.0
var again := false  ## Bravo, hasta el golpe lo repite.
var copies := 0  ## Ecos que alcanzó a recoger, para la prueba.


func _init() -> void:
	title = "Espectro del Monocultivo"
	full = 140
	life = full
	girth = 40.0
	feed_say = "¡Siembra lo mismo en todas partes! Mete fríjol en sus surcos con %s"
	starve_say = "No creció nada igual a él. ¡Ahora!"
	cover_say = "Está sembrando. Corta los surcos con %s"
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_specter.json")).specter


func _ready() -> void:
	super()
	sprite.texture = load("res://assets/world/living/specter.png")
	sprite.offset = Vector2(-120, -188)
	glow.color = Color(1.0, 0.8, 0.46)
	glow.energy = 0.4


func _flat(d: Vector2) -> float:
	return Vector2(d.x, d.y / 0.7).length()


func _draw() -> void:
	if state == "raise":
		var k := minf(1.0, clock / 0.75)
		draw_set_transform(mark - position, 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, 54.0, Color(DesignTokens.EMBER_500, 0.2))
		draw_circle(Vector2.ZERO, 54.0 * k, Color(DesignTokens.EMBER_400, 0.26))
		draw_arc(Vector2.ZERO, 54.0, 0, TAU, 40, DesignTokens.EMBER_300, 2.0)
	elif state == "shut":
		# Un hilo lo une a cada eco: se ve de dónde saca la vida.
		for f in echoes():
			var to := f.position - position - Vector2(0, 26)
			var from := Vector2(0, -56)
			for i in 9:
				var k := fposmod(i / 9.0 - phase * 0.5, 1.0)
				var at := from.lerp(to, k) + Vector2(0, -sin(k * PI) * 18.0)
				draw_rect(Rect2(at.round() - Vector2(3, 3), Vector2(6, 6)), DesignTokens.TV_INK_0)
				draw_rect(Rect2(at.round() - Vector2(2, 2), Vector2(4, 4)), Color("#ffe588"))
	draw_set_transform(Vector2.ZERO)


func echoes() -> Array[LivingFoe]:
	return world.foes.filter(func(f: LivingFoe) -> bool: return f.kind == "echo")


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 9.0))
	var hero := world.hero
	var to := hero.position - position
	match state:
		"stalk":
			velocity = to.normalized() * (54.0 if angry() else 40.0) * (0.0 if to.length() < 62.0 else 1.0)
			if meals < 2 and life <= full * (2 - meals) / 3:
				meals += 1
				_go("home")
			elif clock > (0.7 if angry() else 1.2):
				turn += 1
				match turn % 3:
					1:
						mark = position + (world.prey(position, 170.0) - position).limit_length(108.0)
						world.sound("roar", 1.0)
						_go("raise")
					2:
						world.sound("roar", 0.6)
						_go("split")
					_: _go("gather")
		"home":
			_go_home()
		"feed":
			_feed()
		"raise":
			velocity = Vector2.ZERO
			if clock > 0.75:
				world.shake(7.0)
				world.freeze(4)
				world.sound("slam", 0.9)
				world.fx.burst(mark, [Color("#8c5046"), Color("#ba7e66"), Color("#d6b674")], 32, 180, 120, 3)
				if _flat(hero.position - mark) < 54.0:
					hero.damage(2, mark)
				from_jump = true
				again = angry() and not again
				if again:
					mark = position + (world.prey(position, 170.0) - position).limit_length(108.0)
					_go("raise")
				else:
					_go("stuck")
		"gather":
			velocity = Vector2.ZERO
			if clock > 0.55:
				_go("throw")
				world.sound("swing3", 0.9)
				var many := 5 if angry() else 3
				for i in many:
					var spread := Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(randf() * TAU) * randf_range(46, 92)
					(world as LivingBasin).throw_tar(position + Vector2(-46, -110), hero.position + spread, 0.8 + i * 0.1)
		"throw":
			velocity = Vector2.ZERO
			if clock > 0.42:
				from_jump = false
				_go("stuck")
		"split":
			velocity = Vector2.ZERO
			if int(clock * 60) % 4 == 0:
				var a := randf() * TAU
				world.fx.drift(position + Vector2(cos(a) * 50, -60 + sin(a) * 40), Color("#f6e2a8"), Vector2(cos(a), sin(a)) * 70, 0.5, 2, 0.0)
			if clock > 0.8:
				_copy()
				mend = 0.0
				_go("shut")
		"shut":
			velocity = Vector2.ZERO
			mend += dt
			if mend > 1.5:
				mend = 0.0
				life = mini(full, life + 1)
				world.fx.ring(position - Vector2(0, 50), 34, Color("#ffe588"), 0.3)
			if echoes().is_empty():
				from_jump = false
				rest = 0.7
				world.sound("crit", 0.7)
				world.shake(5.0)
				world.hud.say("Sin ecos no tiene de dónde copiarse. ¡Ahora!", 3.0)
				_go("stuck")
			elif clock > HOLD * (1.4 if GameOptions.calm_combat else 1.0):
				copies += 1
				life = mini(full, life + 4 * echoes().size())
				clear_echoes()
				world.sound("roar", 1.2)
				world.hud.say("Recogió sus ecos y se rehízo", 3.0)
				_go("stalk")
		"stuck":
			velocity = Vector2.ZERO
			tired = true
			if clock > (1.2 if angry() else 1.6) + rest + (0.5 if GameOptions.calm_combat else 0.0):
				tired = false
				rest = 0.0
				_go("stalk")
		"kneel":
			velocity = Vector2.ZERO
			tone = minf(1.0, tone + dt * 0.8)
	position = world.slide(position, velocity * dt, true)
	if state != "sleep" and not world.cinema:
		var off := hero.position - position
		var flat := Vector2(off.x, off.y * 1.7)
		if flat.length() < 40.0:
			var out := flat.normalized() * 40.0 if flat.length() > 1.0 else Vector2(0, 40)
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


## Salen del suelo a los dos lados, siempre donde se pueda pisar.
func _copy() -> void:
	world.sound("foe_leap", 0.5, -4.0)
	world.shake(5.0)
	var many := 3 if angry() else 2
	for i in many:
		var spot := position + Vector2(0, 40)
		for turn in 12:
			var a := (PI if i == 0 else 0.0 if i == 1 else PI / 2) + turn * 0.5
			var next := position + Vector2(cos(a) * 116.0, sin(a) * 84.0)
			if world.open_at(next) and next.distance_to(world.hero.position) > 40.0:
				spot = next
				break
		world._foe(spot, "echo", "echo")
		var f: LivingFoe = world.foes[-1]
		f.life = 3
		f.clock = -0.5
		f.squash = Vector2(1.5, 0.3)
		world.fx.burst(spot, [Color("#ba7e66"), Color("#d6b674"), Color("#f6e2a8")], 18, 120, 110, 3)


func clear_echoes() -> void:
	for f in echoes():
		for i in 8:
			world.fx.drift(f.position - Vector2(0, 20), Color("#f6e2a8"), (position - Vector2(0, 50) - f.position) * 1.4, 0.7, 3, 0.0)
		world.foes.erase(f)
		f.queue_free()


func _pose() -> void:
	var clip := "idle"
	var f := int(phase * 7.0)
	match state:
		"stalk", "home":
			clip = "walk"
			f = int(phase * 9.0)
		"feed":
			clip = "split"
			f = 2 + int(clock * 5.0) % 3
		"raise":
			clip = "raise"
			f = mini(5, int(clock / 0.12))
		"gather":
			clip = "throw"
			f = mini(1, int(clock / 0.25))
		"throw":
			clip = "throw"
			f = mini(4, 2 + int(clock / 0.1))
		"split":
			clip = "split"
			f = mini(4, int(clock / 0.13))
		"shut":
			clip = "shut"
			f = mini(4, int(clock / 0.08))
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
	return state in ["shut", "home", "feed", "sleep", "kneel"]


func threat(p: Vector2) -> int:
	if state == "raise":
		return int(_flat(p - mark) < 60.0)
	return 2 if state == "stuck" and from_jump and clock < 0.05 and _flat(p - mark) < 52.0 else 0


func strike(power: int, push: Vector2) -> void:
	if state == "shut":
		world.sound("hit1", 0.5, -6.0)
		world.fx.burst(position - Vector2(0, 44), [Color("#f6e2a8"), Color.WHITE], 5, 80)
		if not world.friend:
			world.hud.say("Mientras quede un eco, se rehace. Primero los ecos", 2.5)
		return
	super(power, push)
