class_name LivingColossus
extends LivingBoss
## Coloso del Deshielo. Ruge y baja una avalancha con un solo hueco, se encierra en hielo
## hasta que le devuelvan la nieve, y se calienta con las rocas oscuras que nadie tape.

const HOLD := 12.0
var cracks := 0
var roars := 0
var broke := 0  ## Veces que se abrió la coraza a punta de nieve, para la prueba.
var again := false


func _init() -> void:
	title = "Coloso del Deshielo"
	full = 150
	life = full
	girth = 42.0
	feed_say = "¡Se calienta con las rocas oscuras! Tápalas con %s"
	starve_say = "Lo claro devolvió el calor. Quedó frío. ¡Ahora!"
	cover_say = "Está tomando calor. Tapa las rocas con %s"
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_colossus.json")).colossus


func _ready() -> void:
	super()
	sprite.texture = load("res://assets/world/living/colossus.png")
	sprite.offset = Vector2(-120, -188)
	glow.color = Color(1.0, 0.56, 0.3)


func _flat(d: Vector2) -> float:
	return Vector2(d.x, d.y / 0.7).length()


func _draw() -> void:
	if state == "raise":
		var k := minf(1.0, clock / 0.8)
		draw_set_transform(mark - position, 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, 58.0, Color(DesignTokens.EMBER_500, 0.2))
		draw_circle(Vector2.ZERO, 58.0 * k, Color(DesignTokens.EMBER_400, 0.26))
		draw_arc(Vector2.ZERO, 58.0, 0, TAU, 40, DesignTokens.EMBER_300, 2.0)
	draw_set_transform(Vector2.ZERO)


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 9.0))
	var peak := world as LivingPeak
	var hero := world.hero
	var to := hero.position - position
	match state:
		"stalk":
			velocity = to.normalized() * (50.0 if angry() else 36.0) * (0.0 if to.length() < 64.0 else 1.0)
			if meals < 2 and life <= full * (2 - meals) / 3:
				meals += 1
				_go("home")
			elif clock > (0.8 if angry() else 1.3):
				turn += 1
				match turn % 4:
					1, 3 when turn % 4 == 1 or angry():
						mark = position + (world.prey(position, 170.0) - position).limit_length(112.0)
						world.sound("roar", 0.8)
						_go("raise")
					2:
						world.sound("roar", 0.55, -4.0)
						world.shake(4.0)
						peak.avalanche(2 if angry() else 1)
						roars += 1
						_go("roar")
					3: _go("gather")
					_:
						world.sound("roar", 0.7)
						cracks = 0
						_go("shut")
						world.hud.say("Se encerró en hielo. Devuélvele la nieve con un golpe o con el manto", 4.0)
		"home":
			_go_home()
		"feed":
			_feed()
		"raise":
			velocity = Vector2.ZERO
			if clock > 0.8:
				world.shake(8.0)
				world.freeze(4)
				world.sound("slam", 0.8)
				world.fx.burst(mark, [Color("#5a4c50"), Color("#8cb8cc"), Color("#f4fcfc")], 34, 190, 120, 3)
				if _flat(hero.position - mark) < 58.0:
					hero.damage(2, mark)
				from_jump = true
				_go("stuck")
		"roar":
			velocity = Vector2.ZERO
			if int(clock * 60) % 5 == 0:
				world.fx.drift(position + Vector2(randf_range(-60, 60), -110), Color.WHITE, Vector2(randf_range(-20, 20), 50), 0.9, 2, 3.0)
			if clock > (3.4 if angry() else 2.6):
				from_jump = false
				_go("stuck")
		"gather":
			velocity = Vector2.ZERO
			if clock > 0.55:
				_go("throw")
				world.sound("swing3", 0.8)
				var many := 5 if angry() else 3
				for i in many:
					world.spit(position + Vector2(0, -40), to.normalized().rotated((i - (many - 1) / 2.0) * 0.3))
		"throw":
			velocity = Vector2.ZERO
			if clock > 0.42:
				from_jump = false
				_go("stuck")
		"shut":
			velocity = Vector2.ZERO
			if clock > 0.9 and fmod(clock, 1.15) < dt:
				world.spit(position + Vector2(signf(to.x) * 20.0, -34), (hero.body() - position - Vector2(signf(to.x) * 20.0, -34)).normalized())
			if cracks >= 2:
				broke += 1
				from_jump = false
				rest = 0.9
				world.sound("cut", 0.5, -2.0)
				world.sound("crit", 0.7)
				world.shake(6.0)
				world.fx.burst(position - Vector2(0, 60), [Color("#8cb8cc"), Color("#c0dce4"), Color.WHITE], 52, 220, 170, 3)
				world.hud.say("Se le quebró la coraza. ¡Ahora!", 2.5)
				_go("stuck")
			elif clock > HOLD * (1.4 if GameOptions.calm_combat else 1.0):
				life = mini(full, life + 8)
				world.hud.say("La coraza se cerró del todo y se repuso", 3.0)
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
		if flat.length() < 42.0:
			var out := flat.normalized() * 42.0 if flat.length() > 1.0 else Vector2(0, 42)
			hero.position = world.slide(hero.position, Vector2(out.x, out.y / 1.7) - off)
	sprite.flip_h = to.x > 0.0 and state in ["gather", "throw"]
	sprite.scale = squash
	_pose()
	sprite.modulate = Color.WHITE.lerp(Color(0.66, 0.7, 0.86), tone if state == "kneel" else 0.0)
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	sprite.material.set_shader_parameter("flicker", 0.0)
	glow.energy = 1.3 if tired else 0.2 if state == "shut" else 0.6
	queue_redraw()


func _pose() -> void:
	var clip := "idle"
	var f := int(phase * 7.0)
	match state:
		"stalk", "home":
			clip = "walk"
			f = int(phase * 8.0)
		"feed":
			clip = "roar"
			f = 2 + int(clock * 5.0) % 3
		"raise":
			clip = "raise"
			f = mini(5, int(clock / 0.13))
		"roar":
			clip = "roar"
			f = mini(3, int(clock / 0.13)) if clock < 0.5 else 3 + int(clock * 9.0) % 3
		"gather":
			clip = "throw"
			f = mini(1, int(clock / 0.25))
		"throw":
			clip = "throw"
			f = mini(4, 2 + int(clock / 0.1))
		"shut":
			clip = "shut"
			f = mini(4, int(clock / 0.09))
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
		return int(_flat(p - mark) < 64.0)
	return 2 if state == "stuck" and from_jump and clock < 0.05 and _flat(p - mark) < 56.0 else 0


func strike(power: int, push: Vector2) -> void:
	if state == "shut":
		# La coraza solo cede con su propia nieve.
		if world.shots.any(func(s: Dictionary) -> bool: return s.mine and s.p.distance_to(position - Vector2(0, 18)) < 60.0):
			cracks += 1
			flash = 1.0
			world.fx.burst(position - Vector2(0, 50), [Color("#8cb8cc"), Color.WHITE], 24, 150, 110, 3)
			world.sound("hit2", 1.2)
			return
		world.sound("hit1", 0.5, -6.0)
		world.fx.burst(position - Vector2(0, 44), [Color("#c0dce4"), Color.WHITE], 5, 80)
		return
	super(power, push)
