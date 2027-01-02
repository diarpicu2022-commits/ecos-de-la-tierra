class_name LivingShadow
extends LivingBoss
## La Sombra de la Avaricia. Cerrada, nada le entra. Se abre con algo que todavía no conozca,
## y lo que aprende lo usa después. Son cinco lecciones, las de las cinco tierras.

const OPEN_FOR := 6.5
var known: Array[int] = []
var learning := -1  ## Lo que la acaba de abrir.
var copying := 0
var repeats := 0
var opened := 0
var used: Array[String] = []  ## Ataques que hizo, para la prueba.


func _init() -> void:
	title = "Sombra de la Avaricia"
	full = 150
	life = full
	meals = 2
	girth = 38.0
	clips = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_shadow.json")).shadow


func _ready() -> void:
	super()
	sprite.texture = load("res://assets/world/living/shadow.png")
	sprite.offset = Vector2(-130, -224)
	glow.color = Color(0.86, 0.6, 1.0)


func _flat(d: Vector2) -> float:
	return Vector2(d.x, d.y / 0.7).length()


func _draw() -> void:
	if state == "raise":
		var k := minf(1.0, clock / 0.75)
		draw_set_transform(mark - position, 0.0, Vector2(1.0, 0.7))
		draw_circle(Vector2.ZERO, 54.0, Color(DesignTokens.EMBER_500, 0.2))
		draw_circle(Vector2.ZERO, 54.0 * k, Color(DesignTokens.EMBER_400, 0.26))
		draw_arc(Vector2.ZERO, 54.0, 0, TAU, 40, DesignTokens.EMBER_300, 2.0)
		draw_set_transform(Vector2.ZERO)
	# Lo que ya aprendió le da vueltas.
	for i in known.size():
		var a := phase * 1.1 + i * TAU / known.size()
		var at := Vector2(cos(a) * 62.0, -70.0 + sin(a) * 20.0)
		draw_circle(at, 6.0, DesignTokens.TV_INK_0)
		draw_circle(at, 4.5, LivingVaults.HUES[known[i]])
		draw_circle(at - Vector2(1, 1), 1.5, Color.WHITE)


func floor_life() -> int:
	return maxi(0, full - full / 5 * opened)


## Ilan le muestra una herramienta. Si no la conoce, la capa se abre a mirar.
func shown(tool: int) -> bool:
	if state in ["sleep", "kneel", "learn"] or tired:
		return false
	if tool in known:
		repeats += 1
		world.sound("hit1", 0.5, -4.0)
		world.shake(4.0)
		world.fx.ring(position - Vector2(0, 50), 80, LivingVaults.HUES[tool], 0.4)
		for i in 6:
			world.spit(position - Vector2(0, 40), Vector2.RIGHT.rotated(i * TAU / 6.0 + 0.3))
		world.hud.say("Eso ya se lo sabe. Busca otro pedestal", 3.0)
		return true
	known.append(tool)
	learning = tool
	opened += 1
	world.sound("crit", 0.7)
	world.sound("cut", 0.5, -4.0)
	world.shake(6.0)
	world.freeze(5)
	world.fx.burst(position - Vector2(0, 60), [LivingVaults.HUES[tool], Color.WHITE], 50, 220, 160, 3)
	world.hud.say(["Se asomó a mirar el manto. ¡Ahora!", "Quiso quedarse con el gancho. ¡Ahora!", "Se abrió por una semilla. ¡Ahora!", "Quiso tragarse la barrera. ¡Ahora!", "Nunca había visto una azada. ¡Ahora!"][tool], 3.0)
	from_jump = false
	_go("stuck")
	tired = true
	return true


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 9.0))
	var crypt := world as LivingCrypt
	var hero := world.hero
	var to := hero.position - position
	match state:
		"stalk":
			velocity = to.normalized() * (34.0 + 5.0 * known.size()) * (0.0 if to.length() < 66.0 else 1.0)
			if clock > (1.5 if known.size() < 3 else 1.1):
				turn += 1
				if turn % 2 == 1 or known.is_empty():
					mark = position + (world.prey(position, 170.0) - position).limit_length(118.0)
					world.sound("roar", 1.1, -8.0)
					_go("raise")
				else:
					copying = known[(turn / 2) % known.size()]
					_go("gather")
		"raise":
			velocity = Vector2.ZERO
			if clock > 0.75:
				world.shake(7.0)
				world.freeze(3)
				world.sound("slam", 0.9)
				world.fx.burst(mark, [Color("#d89a3c"), Color("#fff2b4"), Color("#632a64")], 32, 180, 120, 3)
				if _flat(hero.position - mark) < 54.0:
					hero.damage(2, mark)
				_go("slam")
		"slam":
			velocity = Vector2.ZERO
			if clock > 0.8:
				_go("stalk")
		"gather":
			velocity = Vector2.ZERO
			if clock > 0.5:
				used.append(LivingVaults.KEYS[copying])
				crypt.copy_attack(copying, position)
				_go("throw")
		"throw":
			velocity = Vector2.ZERO
			if clock > (2.4 if copying == LivingVaults.ICE else 0.9):
				_go("stalk")
		"stuck":
			velocity = Vector2.ZERO
			tired = true
			if life <= floor_life():
				tired = false
				_go("learn")
				world.sound("roar", 0.9, -4.0)
				world.hud.say(["Ya sabe devolver la nieve", "Ya sabe mover la marea", "Ya sabe copiarse", "Ya sabe regar el crudo", "Ya sabe soltar brasas"][learning], 3.0)
			elif clock > OPEN_FOR * (1.4 if GameOptions.calm_combat else 1.0):
				# No alcanzó: olvida lo que vio y ese pedestal vuelve a servir.
				tired = false
				known.erase(learning)
				opened -= 1
				world.hud.say("Se cerró antes de tiempo. Ese pedestal vuelve a servir", 3.0)
				_go("stalk")
		"learn":
			velocity = Vector2.ZERO
			if clock > 1.0:  # Estrena enseguida lo que acaba de aprender.
				copying = learning
				_go("gather")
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
	sprite.flip_h = to.x < 0.0 and state in ["raise", "slam"] or to.x > 0.0 and state in ["gather", "throw"]
	sprite.scale = squash
	_pose()
	sprite.modulate = Color.WHITE.lerp(Color(1, 1, 1, 0.55), tone if state == "kneel" else 0.0)
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	sprite.material.set_shader_parameter("flicker", 0.0)
	glow.energy = 1.2 if tired else 0.6
	if randf() < 0.25:
		world.fx.drift(position + Vector2(randf_range(-50, 50), randf_range(-12, 4)), [Color("#f6cc62"), Color("#8a4688")].pick_random(), Vector2(0, -26), 1.0, 2, 3.0)
	queue_redraw()


func _pose() -> void:
	var clip := "idle"
	var f := int(phase * 7.0)
	match state:
		"stalk":
			clip = "walk"
			f = int(phase * 8.0)
		"raise":
			clip = "raise"
			f = mini(5, int(clock / 0.12))
		"slam":
			clip = "slam"
			f = mini(4, int(clock / 0.08))
		"gather":
			clip = "throw"
			f = mini(1, int(clock / 0.25))
		"throw":
			clip = "throw"
			f = mini(4, 2 + int(clock / 0.12))
		"learn":
			clip = "shut"
			f = mini(4, int(clock / 0.1))
		"stuck", "sleep", "kneel":
			clip = "tired"
			f = int(phase * 5.0)
	if flash > 0.55 and tired:
		clip = "hurt"
		f = 0
	sprite.region_rect = Rect2((f % int(clips[clip][1])) * 260, int(clips[clip][0]) * 262, 260, 262)


func shut_in() -> bool:
	return not tired


func threat(p: Vector2) -> int:
	if state == "raise":
		return int(_flat(p - mark) < 60.0)
	return 2 if state == "slam" and clock < 0.05 and _flat(p - mark) < 52.0 else 0


func strike(power: int, _push: Vector2) -> void:
	if state in ["sleep", "kneel"]:
		return
	if not tired:
		world.sound("hit1", 0.5, -8.0)
		world.fx.burst(position - Vector2(0, 50), [Color("#8a4688"), Color("#f6cc62")], 5, 80)
		if not world.friend and world.hud.hint_time <= 0.0:
			world.hud.say("La capa se traga los golpes. Muéstrale algo que no conozca", 3.0)
		return
	life = maxi(floor_life(), life - power * (1 if world.friend else 2))
	flash = 1.0
	world.fx.burst(position - Vector2(0, 60), [Color.WHITE, Color("#ffe588"), Color("#8c7cc0")], 14, 150)
	world.sound("crit", randf_range(0.95, 1.1), -11.0)
	if life == 0:
		tired = false
		_go("kneel")
		world.boss_down()
