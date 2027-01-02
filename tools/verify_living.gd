extends Node

## Juega solo el tramo nuevo del Bosque, de la entrada al bosque sano, y mide lo prometido.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_living.tscn
##
## Con ventana deja capturas en docs/ux/capturas/2026-12-30-vivo *.png.

const OUT := "res://docs/ux/capturas/2026-12-30-vivo %s.png"
var limit := 60 * 60 * 4
var world: LivingForest
var frames := 0
var ok := 0
var bad := 0
var tap := 0
var taken := {}
var speeds: Array[float] = []
var combo := 0
var spun := false
var falls := 0
var least := 99
var known: Array[Vector2i] = []
var known_goal := Vector2i.MAX
var known_age := 0
var was := ""
var fight := 0
var hidden := 0
var starved := 0
var fed := 0
var feeding := false


func check(text: String, good: bool) -> void:
	ok += int(good)
	bad += int(not good)
	print(("  OK    " if good else "  FALLA ") + text)


func shot(name: String) -> void:
	if taken.has(name) or DisplayServer.get_name() == "headless":
		return
	taken[name] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT % name)


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 7)
	world = load("res://scenes/living_forest.tscn").instantiate()
	world.bot = _hands
	print("  semilla fija, sin partida guardada")
	add_child(world)


func _route(goal: Vector2) -> Vector2:
	# Búsqueda en la rejilla de 16 px con la misma regla de paso que usa el juego.
	var s := Vector2i(world.hero.position / 16.0)
	var g := Vector2i(goal / 16.0)
	# Mientras siga sobre la ruta recordada y el destino no cambie, no la vuelve a buscar.
	var at := known.find(s)
	if g == known_goal and at >= 0 and at < known.size() - 1 and known_age < 90:
		known_age += 1
		return Vector2(known[at + 1]) * 16.0 + Vector2(8, 8) - world.hero.position
	var from := {s: s}
	var line: Array[Vector2i] = [s]
	var i := 0
	var best := s
	while i < line.size():
		var c := line[i]
		i += 1
		if Vector2(c - g).length() < Vector2(best - g).length():
			best = c
		if c == g:
			break
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + d
			if not from.has(n) and world.open_at(Vector2(n) * 16.0 + Vector2(8, 8)):
				from[n] = c
				line.append(n)
	var c := best
	known = [best]
	while from[c] != s and from[c] != c:
		c = from[c]
		known.push_front(c)
	known.push_front(s)
	known_goal = g
	known_age = 0
	return (Vector2(c) * 16.0 + Vector2(8, 8) - world.hero.position)


func _hands() -> Dictionary:
	tap += 1
	var out := {"move": Vector2.ZERO}
	if world.talk.visible:
		out.confirm = tap % 50 == 0
		return out
	if world.cinema:
		return out
	var hero := world.hero
	if world.stage == "free":
		return out
	var foe: Node2D = null
	for f: Node2D in world._targets():
		if f.position.distance_to(hero.position) < (400.0 if f == world.boss else 200.0) and (foe == null or f.position.distance_to(hero.position) < foe.position.distance_to(hero.position)):
			foe = f
	if world.stage == "walk" or world.mark == 2 and not world.met:
		foe = null
	if world.boss.state in ["home", "feed"]:
		return _cut_lines()
	if foe:
		var to := foe.position - hero.position
		var danger: bool = foe.state in ["leap", "rush", "jump"] or (foe.state in ["raise", "warn", "brace"] and foe.clock > 0.3)
		for s in world.shots:
			danger = danger or (not s.mine and s.p.distance_to(hero.body()) < 44.0)
		if danger and to.length() < 130.0:
			var side := to.orthogonal().normalized()
			if not world.open_at(hero.position + side * 40.0):
				side = -side
			out.move = side
			out.dodge = tap % 6 == 0
			return out
		if not spun and foe is LivingFoe and to.length() < 90.0 and to.length() > 40.0:
			out.attack_held = hero.held < 0.56
			return out
		if to.length() > (52.0 if foe == world.boss else 34.0):
			out.move = _route(foe.position).normalized() if to.length() > 60.0 else to.normalized()
			return out
		out.move = to.normalized() if hero.state == "free" else Vector2.ZERO
		out.attack = tap % 9 == 0
		return out
	var goal := world.bruma.position + Vector2(-20, 30)
	if world.stage == "meadow":
		goal = Vector2(18.6, 24.2) * 32.0
		if world.foes.size() <= 3:
			goal = Vector2(18.5, 15.2) * 32.0
		if world.foes.size() <= 3 and not world.met:
			goal = world.soldier.position + Vector2(-26, 8)
		if world.foes.is_empty():
			goal = Vector2(36, 13.5) * 32.0
			if world.mark < 5:
				return _cave_hands()
			if world.cave.inside(hero.position):
				goal = world.cave.IN_EAST + Vector2(0, 26)
				if hero.position.distance_to(goal) < 34.0:
					out.move = Vector2.DOWN
					return out
	out.move = _route(goal).normalized()
	return out


func _go_dig(c: Vector2i, side: int) -> Dictionary:
	var stand := LivingLitter.center(c + Vector2i(side, 0))
	var d := stand - world.hero.position
	if d.length() > 7.0:
		return {"move": _route(stand).normalized() if d.length() > 22.0 else d.normalized() * minf(1.0, d.length() / 14.0)}
	if signf(world.hero.face.x) != -side or absf(world.hero.face.y) > 0.4:
		return {"move": Vector2(-side, 0)}
	return {"move": Vector2.ZERO, "tool": tap % 8 == 0}


func _cave_hands() -> Dictionary:
	var hero := world.hero
	var cave := world.cave
	if not cave.inside(hero.position):
		if hero.position.distance_to(cave.DOOR_WEST) < 20.0 or hero.position.y < 312.0 and absf(hero.position.x - 144.0) < 16.0:
			return {"move": Vector2.UP}
		return {"move": _route(cave.DOOR_WEST).normalized()}
	if cave.state == "new":
		return {"move": _route(cave.chest.position + Vector2(0, 22)).normalized()}
	if cave.plug.visible:
		return _go_dig(Vector2i(12, 6 + cave.off), -1)
	if cave.state == "hoe":
		return {"move": _route(cave.at(17.5, 7.5)).normalized()}
	if cave.state in ["ready", "lit"]:
		# La primera vez deja un camino abierto, para comprobar que perder también funciona.
		for c: Vector2i in world.litter.goals.slice(0, 2 if cave.tries == 0 else 3):
			if world.litter.cells[c].s == "leaf":
				return _go_dig(c, -1)
	return {"move": Vector2.ZERO}


func _cut_lines() -> Dictionary:
	if world.boss.state == "feed" and world.boss.meals == 2:
		for c: Vector2i in world.litter.goals:
			if world.litter.cells.has(c) and world.litter.cells[c].s == "leaf":
				return _go_dig(c, -1 if c.x < 39 else 1)
	return {"move": Vector2.ZERO}


func _physics_process(_dt: float) -> void:
	frames += 1
	if frames % 1500 == 0:
		print("  · ", frames, " ", world.stage, " ", world.hero.position.round(), " ", world.hero.state, " brasas ", world.foes.size(), " jefe ", world.boss.life, " ms ", Time.get_ticks_msec())
	var hero := world.hero
	if hero.state != was:
		spun = spun or hero.state == "spin"
		was = hero.state
	if hero.state == "attack":
		combo = maxi(combo, hero.step + 1)
	if frames < 420 and hero.state == "free":
		speeds.append(hero.velocity.length())
	if hero.hearts < least:
		least = hero.hearts
	if world.dark > 0.5 and frames % 60 == 0:
		falls += 1
	if world.stage == "boss" and not world.cinema:
		fight += 1
		hidden += int(world.covers(world.bruma.position))
	if feeding and world.boss.state == "stuck":
		starved += int(world.boss.rest > 0.0)
		fed += int(world.boss.rest == 0.0)
	feeding = world.boss.state == "feed"
	if feeding and world.litter.burning() and world.boss.clock > 2.6: shot("jefe come %d" % world.boss.meals)
	if world.boss.rest > 0.0 and world.boss.clock > 0.5: shot("jefe sin comida")
	if world.cave.inside(hero.position) and world.dark < 0.1:
		if world.cave.state == "new" and hero.position.y < world.cave.at(0, 14.8).y: shot("cueva entrada")
		if hero.state == "dig" and hero.clock > 0.2 and world.cave.plug.visible: shot("cueva azada")
		if world.cave.state == "lit" and world.cave.tries == 1 and world.cave.clock > 13.0: shot("cueva fuego")
		if world.cave.state == "done" and world.hud.title_time > 1.0 and world.hud.title_time < 2.4: shot("cueva brote")
	if frames == 60: shot("apertura")
	if frames == 200: shot("cascada")
	if world.talk.visible and world.talk.shown > 30:
		shot("dialogo " + String(world.talk.line().who))
	if world.talk.visible and not world.talk.line().get("options", []).is_empty() and world.talk.shown >= world.talk.plain.length():
		shot("dialogo eleccion")
	if hero.state == "attack" and hero.struck and hero.clock > 0.07 and hero.step == 2 and world.stage == "meadow":
		shot("combo")
	if hero.state == "spin" and hero.clock > 0.06: shot("giro")
	if hero.state == "hop" and hero.clock > 0.16: shot("salto")
	if world.stage == "boss" and world.boss.visible and world.boss.modulate.a > 0.5 and world.boss.modulate.a < 0.95: shot("jefe brota")
	if hero.state == "dash" and hero.clock > 0.1: shot("esquive")
	for f in world.foes:
		if f is LivingLogger and f.state == "warn" and f.clock > 0.4: shot("talador")
		if f.state == "warn" and f.clock > 0.35 and f.kind == "leaper": shot("tocon")
	if world.shots.size() > 0 and world.stage == "meadow": shot("brasas arriba")
	if world.boss.state == "raise" and world.boss.clock > 0.5: shot("jefe anuncia")
	if world.boss.state == "stuck" and world.boss.clock < 0.1: shot("jefe golpea")
	if world.boss.angry() and world.shots.size() > 4: shot("jefe furia")
	if world.healing and world.heal_radius > 170.0: shot("ola")
	if world.stage == "free" and was != "fin":
		was = "fin"
		_finish()
	if frames > limit:
		print("  se acabó el tiempo en ", world.stage, " ", hero.position, " brasas ", world.foes.size(), " jefe ", world.boss.life)
		check("termina", false)
		_end()


func _finish() -> void:
	set_physics_process(false)
	for spot: Array in [["sano claro", Vector2(1150, 470)], ["sano puente", Vector2(905, 470)], ["sano prado", Vector2(560, 780)], ["sano lago", Vector2(800, 900)], ["sano mirador", Vector2(172, 112)]]:
		world.hero.position = spot[1]
		for i in 150:
			await get_tree().physics_frame
		await shot(spot[0])
	check("se llega de la entrada al bosque sano en %.1f min" % (frames / 3600.0), true)
	check("Ilan acelera poco a poco hasta %d px/s" % speeds.max(), speeds.max() > 100.0 and speeds.filter(func(v: float) -> bool: return v > 5.0 and v < 90.0).size() >= 3)
	check("la primera vez el fuego llega al brote y se puede repetir, %d intento perdido" % world.cave.tries, world.cave.tries == 1)
	check("la historia avanzó hasta la marca %d" % world.mark, world.mark == 7)
	check("la Llama comió %d vez y se quedó sin comida %d" % [fed, starved], fed >= 1 and starved >= 1)
	check("Bruma tapa a la Llama en %.1f %% de la pelea" % (100.0 * hidden / maxi(1, fight)), hidden * 50 < fight)
	check("la decisión del soldado quedó guardada, habló %s, ayudó %s, elecciones %s" % [world.met, world.helped, world.talk.picks], world.met and world.helped)
	check("el combo encadena %d golpes" % combo, combo == 3)
	check("el golpe cargado gira", spun)
	world.hero.position = Vector2(520, 560)
	world.hero._go("free")
	var high := world.cell(world.hero.position)
	world.bot = func() -> Dictionary: return {"move": Vector2.DOWN}
	var top := 0.0
	for i in 70:
		await get_tree().physics_frame
		top = maxf(top, world.hero.lift)
		if world.hero.state == "hop" and world.hero.clock > 0.2: shot("salto")
	check("se salta desde el borde, de la altura %s a la %s" % [high, world.cell(world.hero.position)], high == "1" and world.cell(world.hero.position) == "0" and top > 20.0)
	check("el mirador guarda un corazón más", world.hero.max_hearts == 12)
	check("no quedan brasas ni fuegos cerrando el paso", world.foes.is_empty() and world.fires.all(func(f: Dictionary) -> bool: return f.off))
	check("todo el mapa quedó sano", world.heal_radius > 1500.0 and world.health == 1.0)
	var team := world.mates.map(func(m: LivingMate) -> int: return m.boss_hits)
	check("los compañeros sí le pegan al jefe %s, sintonía %.2f" % [team, world.band.sync], team.min() >= 1)
	check("los enemigos sí hacen daño, mínimo %d medios corazones" % least, least < 10)
	_end()


func _end() -> void:
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(1 if bad else 0)
