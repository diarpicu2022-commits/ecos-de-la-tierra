extends Node
## Recorre Valdehoja: la apertura, los encargos en sus regiones, la acequia, las campanas, la ceiba, la cancha y los finales.
## PART escoge qué revisar: calm, finds, fights o ends. Sin PART corre todo.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_village.tscn

const OUT := "res://docs/ux/capturas/2026-12-31-valdehoja %s.png"
var world: LivingForest
var ok := 0
var bad := 0
var tap := 0
var hands: Callable
var walk_to := Vector2.INF
var way := {}
var way_for := Vector2.INF
var press := false
var stuck := 0
var nudge := 0
var side := Vector2.RIGHT
var last_at := Vector2.ZERO


func check(text: String, right: bool) -> void:
	print("  %s %s" % ["OK   " if right else "FALLA", text])
	if right: ok += 1
	else: bad += 1


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT % name)


func _ready() -> void:
	seed(7)
	LivingSave.path = "user://prueba pueblo %s.json" % OS.get_environment("PART")
	LivingSave.delete()
	var part := OS.get_environment("PART")
	if part in ["", "calm"]: await _calm()
	if part in ["", "finds", "finds2"]: await _finds(range(0, 3) if part == "finds" else range(3, 5) if part == "finds2" else range(5))
	if part in ["", "fights", "trials"]: await _fights(part != "trials", part != "fights")
	if part in ["", "ends"]: await _ends()
	LivingSave.delete()
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(1 if bad else 0)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _open(land: String, how := "continue") -> void:
	if world:
		world.queue_free()
		await _wait(3)
	LivingForest.arrive = how
	world = load("res://scenes/living_%s.tscn" % land).instantiate()
	world.force_save = true
	world.bot = _steer
	hands = Callable()
	walk_to = Vector2.INF
	press = false
	add_child(world)
	await _wait(5)


## Guarda una partida a la medida: qué regiones están sanas y qué lleva el pueblo.
func _state(healed: int, bits: int, helped := 5, region_bits := 0, village_mark := 1) -> void:
	LivingSave.delete()
	for i in healed:
		LivingSave.keep(LivingSave.REGIONS[i], 12, {"mark": 7, "helped": i < helped, "met": true, "heart": true, "bits": region_bits})
	LivingSave.keep("village", 12, {"mark": village_mark, "helped": false, "met": false, "heart": true, "bits": bits | healed << LivingErrands.GROWN})


func _steer() -> Dictionary:
	tap += 1
	if world.talk.visible:
		return {"move": Vector2.ZERO, "confirm": tap % 24 == 0}
	if hands.is_valid():
		return hands.call()
	var d := {"move": Vector2.ZERO, "tool": press}
	press = false
	if walk_to != Vector2.INF and not world.cinema:
		stuck = stuck + 1 if world.hero.position.distance_to(last_at) < 0.3 and world.hero.position.distance_to(walk_to) > 5.0 else maxi(0, stuck - 1)
		last_at = world.hero.position
		if stuck > 24:  # Trabado en una esquina: da un paso a un lado, como haría una persona.
			nudge = 14
			stuck = 0
			side = Vector2.RIGHT.rotated(randi() % 8 * PI / 4.0)
		if nudge > 0:
			nudge -= 1
			d.move = side
			return d
		var to := walk_to - world.hero.position
		d.move = Vector2.ZERO if to.length() < 4.0 else _route(walk_to) if to.length() > 40.0 else to.normalized() * minf(1.0, to.length() / 10.0)
	return d


## Camino por celdas de 8 px alrededor de lo que no se pisa.
func _route(goal: Vector2) -> Vector2:
	if way_for.distance_to(goal) > (60.0 if hands.is_valid() else 0.0) or not way.has("w") or way.w != world:
		way_for = goal
		way = {"w": world}
		var line: Array = []
		var g := Vector2i((goal / 8.0).round())
		for y in range(-2, 3):
			for x in range(-2, 3):
				if world.open_at(Vector2(g + Vector2i(x, y)) * 8.0):
					way[g + Vector2i(x, y)] = 0
					line.append(g + Vector2i(x, y))
		var i := 0
		while i < line.size():
			var c: Vector2i = line[i]
			i += 1
			for s: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if not way.has(c + s) and world.open_at(Vector2(c + s) * 8.0):
					way[c + s] = way[c] + 1
					line.append(c + s)
	var me := Vector2i((world.hero.position / 8.0).round())
	var best := me
	var low: int = 1 << 30
	for y in range(-4, 5):
		for x in range(-4, 5):
			var q := me + Vector2i(x, y)
			if way.has(q) and way[q] < low and (absi(x) + absi(y) <= 1 or _clear(world.hero.position, Vector2(q) * 8.0)):
				low = way[q]
				best = q
	return (Vector2(best) * 8.0 - world.hero.position).normalized()


func _clear(a: Vector2, b: Vector2) -> bool:
	for i in range(1, 9):
		if not world.open_at(a.lerp(b, i / 8.0)):
			return false
	return true


func _go(p: Vector2, near := 8.0, most := 2400) -> bool:
	walk_to = p
	for i in most:
		await get_tree().physics_frame
		if world.hero.position.distance_to(p) < near:
			walk_to = Vector2.INF
			return true
	print("  no llegó a ", p, " quedó en ", world.hero.position)
	walk_to = Vector2.INF
	return false


func _hit() -> void:
	press = true
	await _wait(4)


## Espera a que termine lo que se está contando.
func _quiet(most := 3000) -> bool:
	for i in most:
		await get_tree().physics_frame
		if not world.cinema and not world.talk.visible and world.dark == 0.0 and world.stage != "feast":
			return true
	return false


func _talk(who: String) -> bool:
	var c: LivingCast = (world as LivingVillage).folk[who]
	for i in 12:
		if await _go(c.position + Vector2(0, 26), 16.0, 500) and world.near == who:
			break
	await _wait(3)
	if who == "rosa":
		await shot("tecla")
	press = true
	var said := false
	for i in 27:
		await get_tree().physics_frame
		said = said or world.talk.visible or world.cinema
	if OS.get_environment("PART") in ["", "calm"]:
		await shot("dialogo " + who)
	return await _quiet() and said


func _calm() -> void:
	await _open("village", "walk")
	await _wait(120)
	await shot("apertura")
	check("la historia empieza con Yara", world.cinema and await _quiet() and world.mark == 1)
	await shot("plaza enferma")
	for who: String in ["aurelio", "rosa", "julian", "pescadora"]:
		check("se puede hablar con %s" % who, await _talk(who))
	check("quedan cuatro encargos anotados", world.bits & 31 == 0b11110)
	check("la página de encargos los cuenta", "\n".join(LivingErrands.page()).count("▶") >= 5)
	var went: Array = []
	world.leaving.connect(func(to: String) -> void: went.append(to))
	await _go(Vector2(160, 70))
	hands = func() -> Dictionary: return {"move": Vector2.UP}
	await _wait(120)
	check("la senda del norte sube al Bosque", went == ["res://scenes/living_forest.tscn"])
	for n in [1, 3, 6]:
		_state(n, 0, 5, 0, 7 if n == 6 else 1)
		LivingSave.keep("village", 12, {"mark": 7 if n == 6 else 1, "helped": false, "met": false, "heart": true, "bits": (n - 1) << LivingErrands.GROWN})
		await _open("village")
		if n < 6:
			check("con %d regiones sanas el verde avanza" % n, await _quiet() and world.heal_radius == LivingVillage.RINGS[n] and (world.bits >> LivingErrands.GROWN) & 7 == n)
		else:
			await _quiet()
		await _wait(40)
		await shot("plaza con %d" % n)
	var lost: Array = []
	for who: String in world.folk:
		var at: Vector2 = world.folk[who].position
		if world.folk[who].visible and not who in ["tito", "nino_costa", "nina_llanura"]:
			way_for = Vector2.INF
			_route(Vector2(656, 760))
			if not way.has(Vector2i((at / 8.0).round())) and not way.has(Vector2i(((at + Vector2(0, 26)) / 8.0).round())):
				lost.append(who)
	check("a todos los vecinos se llega caminando %s" % [lost], lost.is_empty())
	# La acequia.
	_state(3, 0)
	await _open("village")
	var v := world as LivingVillage
	var goal := [[-1, 1, 2, 1, 1], [-1, 0, 0, 0, -1], [1, 3, 0, 3, -1]]
	check("la acequia empieza seca", not v.wet_now.has(Vector2i(-1, 2)))
	for y in 3:
		for x in 5:
			if goal[y][x] < 0:
				continue
			for k in 5:
				var mod := 4 if LivingVillage.BENDS[y][x] else 2
				if posmod(v.turns[y][x], mod) == goal[y][x] or v.bits & LivingErrands.CANAL:
					break
				await _go(LivingVillage.GRID + Vector2(x * 40 + 20, y * 40 + 24), 7.0)
				await _hit()
				await _wait(26)
				if x == 2 and y == 1: await shot("acequia")
	check("girando las piedras corre el agua", v.bits & LivingErrands.CANAL != 0 and await _quiet())
	await _wait(200)
	await _quiet()
	await shot("acequia con agua")
	# Las campanas.
	for turn in 3:
		if turn == 0:
			await _go(LivingVillage.BELL_AT + Vector2(-34, 14), 5.0)
			await _hit()
		await _wait(420)
		if turn == 1: await shot("campanas")
		for n: int in LivingVillage.TUNES[turn]:
			await _go(LivingVillage.BELL_AT + Vector2(-34 + (n - 1) * 23, 14), 4.0)
			await _hit()
			await _wait(20)
	await _wait(200)
	check("repetir las tres tonadas gana el toque de alba", world.bits & LivingErrands.BELLS != 0 and world.gifts.dawn)
	await _quiet()
	# Compañeros y el ave.
	for who: String in ["coral", "nix", "bruma"]:
		check("%s cuenta lo suyo" % who, await _talk(who))
	check("quedan guardadas las tres charlas", (world.bits >> 23) & 0b1111 == 0b0111)
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	await _go(v.folk.yara.position + Vector2(0, 26), 12.0)
	await _hit()
	for i in 900:
		await get_tree().physics_frame
		if not went.is_empty(): break
	check("el ave de Yara lleva a una región visitada", went == ["res://scenes/living_forest.tscn"])
	# Semillas.
	_state(5, 0, 5, 15 * LivingErrands.SEED)
	await _open("village")
	for i in 4:
		await _talk("yara")
	check("veinte semillas llenan las cuatro camas", (world.bits >> 16) & 15 == 15 and world.gifts.bark)
	await _go(Vector2(610, 150))
	await _wait(30)
	await shot("semillero")
	for mode: String in ["encargos", "pausa"]:
		world.menu.show_home("pause")
		if mode == "encargos": world.menu._go("Encargos")
		await get_tree().process_frame
		await _wait(20)
		await shot(mode)
		var wide := 0.0
		for l in world.menu.lines:
			wide = maxf(wide, TvFrame.width(world.menu.font, l))
		check("los encargos caben en el papel, %d px" % wide, wide <= 385.0)
	world.menu.close()


func _finds(many: Array) -> void:
	for i: int in many:
		var e: Dictionary = LivingErrands.LIST[i]
		_state(5, LivingErrands.ASKED << i)
		await _open(e.land)
		await _wait(20)
		var f := world.finds
		for k in 4:
			var p := Vector2(f.spots.seeds[k][0], f.spots.seeds[k][1])
			var there := await _go(p, 16.0, 3600)
			if k == 0: await shot("semilla " + e.land)
			await _wait(4)
			if not there or world.bits & (LivingErrands.SEED << k) == 0:
				check("la semilla %d de %s se alcanza" % [k + 1, e.land], false)
		check("las cuatro semillas de %s se alcanzan" % e.land, (world.bits >> 9) & 15 == 15)
		for hop in 14:
			if world.bits & LivingErrands.FOUND:
				break
			var at := f.here
			if e.way == "pick":
				at = f._spot(hop % 4)
			await _go(at, 14.0, 3000 if hop == 0 else 900)
			if hop == 1: await shot("encargo " + e.land)
			await _wait(66 if e.way == "chase" else 4)
		check("%s aparece en su región" % e.name, world.bits & LivingErrands.FOUND != 0)
		check("y queda guardado", LivingSave.region(e.land).bits & LivingErrands.FOUND != 0 and LivingErrands.seeds() == 4)
		await _open("village")
		var before := world.hero.max_hearts
		check("%s lo recibe" % e.who, await _talk(e.who) and world.bits & (LivingErrands.GIVEN << i) != 0)
		check("y enseña algo", world.hero.max_hearts == before + 2 if i == 0 else world.gifts[["", "goat", "conch", "bread", "song"][i]])


var lowest := 99.0


func _brawl() -> Dictionary:
	var hero := world.hero
	var foe: Node2D = null
	for f in world.foes:
		if foe == null or f.position.distance_to(hero.position) < foe.position.distance_to(hero.position):
			foe = f
	if world is LivingVillage and (world as LivingVillage).fight == "siege":
		lowest = minf(lowest, (world as LivingVillage).tree_life)
	if foe == null or world.cinema:
		return {"move": Vector2.ZERO}
	var to := foe.position - hero.position
	if (foe.state == "leap" or foe.state == "warn" and foe.clock > 0.3) and to.length() < 100.0:
		var side := to.orthogonal().normalized()
		return {"move": side if world.open_at(hero.position + side * 36.0) else -side, "dodge": tap % 6 == 0}
	if to.length() > 34.0:
		return {"move": _route(Vector2(656, 740) if to.length() > 200.0 and (world as LivingVillage).fight == "siege" else foe.position) if to.length() > 90.0 or not _clear(hero.position, foe.position) else to.normalized()}
	return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0}


func _fight(bit: int, name: String) -> void:
	hands = _brawl
	var shots := 0
	for i in 60 * 170:
		await get_tree().physics_frame
		way.clear() if i % 150 == 0 else null
		if world.foes.size() >= 3 and shots < 2 and i % 200 == 199:
			shots += 1
			await shot("%s %d" % [name, shots])
		if world.bits & bit:
			break
	hands = Callable()


func _fights(siege: bool, yard: bool) -> void:
	_state(5, 15 * LivingErrands.MEND)
	await _open("village")
	var v := world as LivingVillage
	if siege:
		await _go(Vector2(467, 620), 12.0)
		await _hit()
		await _wait(200)
		check("el tablón llama a defender la ceiba", v.fight == "siege")
		await _fight(LivingErrands.CEIBA, "noche")
		check("la ceiba aguanta las cuatro oleadas, le quedan %.1f de 14" % lowest, v.bits & LivingErrands.CEIBA != 0)
		check("y da un corazón", v.hero.max_hearts == 14 and await _quiet())
		await _wait(120)
		await _quiet()
		check("los vecinos vuelven a sus puestos", v.fight == "" and v.folk.rosa.visible and v.folk.suri.position == Vector2(620, 1010))
		# Perder no rompe nada.
		v.bits &= ~LivingErrands.CEIBA
		v.healed = 5
		v._siege()
		await _wait(260)
		v.tree_life = 0.0
		await _wait(200)
		for i in 600:
			await get_tree().physics_frame
			if v.fight == "" and not v.cinema: break
		check("si la ceiba cae se puede intentar otra vez", v.fight == "" and v.foes.is_empty() and v.folk.rosa.visible and not v.cinema)
	if yard:
		_state(5, 15 * LivingErrands.MEND)
		await _open("village")
		v = world as LivingVillage
		for i in 3:
			await _talk("bruma")
			await _wait(20)
			await _fight(LivingErrands.TRIAL << i, "cancha")
			check("se gana la prueba %d de la cancha" % (i + 1), v.bits & (LivingErrands.TRIAL << i) != 0)
			await _wait(150)
			await _quiet()
		check("queda el filo de guayacán", v.gifts.edge)


func _ends() -> void:
	for q: Array in [[5, "aliado"], [2, "retirada"], [0, "enemigo"]]:
		_state(6, 0, q[0])
		LivingSave.keep("village", 14, {"mark": 1, "helped": false, "met": false, "heart": true, "bits": 5 << LivingErrands.GROWN})
		await _open("village", "walk")
		await _wait(520)
		await shot("final fiesta " + q[1])
		var v := world as LivingVillage
		for i in 6000:
			await get_tree().physics_frame
			if v.roll != null: break
		check("el final %s llega a los créditos, con Rasgo %s" % [q[1], v.rasgo.visible], v.roll != null and v.rasgo.visible == (q[0] == 5) and v.mark == 7)
		await _wait(300)
		await shot("final creditos")
		v.roll.up = 2000.0
		check("y después el pueblo sigue abierto", await _quiet(400) and v.stage == "free" and LivingSave.region("village").mark == 7)
	await _open("village")
	check("continuar no repite el final", not world.cinema and world.heal_radius > 2000.0)
