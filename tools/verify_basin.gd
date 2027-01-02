extends "res://tools/verify_living.gd"
## Juega sola la Cuenca, de la llegada al río sano, y mide lo prometido.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_basin.tscn

const OUT2 := "res://docs/ux/capturas/2026-12-30-cuenca viva %s.png"
var wiped := 0
var coral_hidden := 0


func shot(name: String) -> void:
	if taken.has(name) or DisplayServer.get_name() == "headless":
		return
	taken[name] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT2 % name)


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	limit = 60 * 60 * 5
	world = load("res://scenes/living_basin.tscn").instantiate()
	world.bot = _hands
	add_child(world)


func _booms(count: int, side: int) -> Dictionary:
	var cells := world.litter.cells
	var goals := world.litter.goals.slice(0, count)
	var worst: Vector2i = Vector2i.ZERO
	var most := -1.0
	for c: Vector2i in goals:
		if cells.has(c) and cells[c].s == "hold" and cells[c].t > most:
			most = cells[c].t
			worst = c
	if most >= 0.0:
		return _go_dig(worst, side)
	for c: Vector2i in goals:
		if cells.has(c) and cells[c].s == "leaf":
			return _go_dig(c, side)
	return {"move": Vector2.ZERO}


func _hands() -> Dictionary:
	tap += 1
	var hero := world.hero
	var basin := world as LivingBasin
	if world.talk.visible:
		return {"move": Vector2.ZERO, "confirm": tap % 50 == 0}
	if world.cinema or world.stage == "free":
		return {"move": Vector2.ZERO}
	if world.stage == "boss" and world.boss.state in ["home", "feed"]:
		return _booms(3, -1) if world.boss.state == "feed" and world.boss.meals == 2 else {"move": Vector2.ZERO}
	for q in basin.puddles:
		if basin._in(q, hero.position):
			return {"move": Vector2.ZERO, "tool": tap % 10 == 0}
	var foe: Node2D = null
	for f: Node2D in world._targets():
		if f.position.distance_to(hero.position) < (420.0 if f == world.boss else 190.0) and (foe == null or f.position.distance_to(hero.position) < foe.position.distance_to(hero.position)):
			foe = f
	if world.mark == 0:
		foe = null
	if foe:
		var to := foe.position - hero.position
		var danger: bool = foe.state in ["leap", "bite"] or foe.state in ["raise", "warn"] and foe.clock > 0.3 or foe.state == "under" and foe.clock > 0.75
		for g in basin.globs:
			danger = danger or g.b.distance_to(hero.position) < 30.0
		if danger and to.length() < 150.0:
			var side := to.orthogonal().normalized() if foe.state != "under" else -to.normalized()
			if not world.open_at(hero.position + side * 40.0):
				side = side.orthogonal() if foe.state == "under" else -side
			return {"move": side, "dodge": tap % 6 == 0}
		if to.length() > (66.0 if foe == world.boss else 34.0):
			return {"move": _route(foe.position).normalized() if to.length() > 70.0 else to.normalized()}
		return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0}
	var cave := world.cave as LivingDrain
	if world.mark == 2:
		if not cave.inside(hero.position):
			if hero.position.distance_to(cave.MOUTH) < 20.0 or hero.position.y < 286.0 and absf(hero.position.x - 144.0) < 16.0:
				return {"move": Vector2.UP}
			return {"move": _route(cave.MOUTH).normalized()}
		if cave.state == "new":
			return {"move": _route(cave.at(14.4, 6.2)).normalized()}
		return _booms(2 if cave.tries == 0 else 3, -1)
	if cave.inside(hero.position):
		if hero.position.distance_to(cave.INSIDE) < 24.0 or hero.position.y > cave.INSIDE.y:
			return {"move": Vector2.DOWN}
		return {"move": _route(cave.INSIDE).normalized()}
	var goal: Vector2 = [basin.coral.position + Vector2(-20, 10), Vector2(9, 25.8) * 32.0, Vector2.ZERO, Vector2(35, 14.8) * 32.0,
		basin.foreman.position + Vector2(-20, 24), Vector2(37.5, 26) * 32.0, Vector2(37.5, 26) * 32.0, Vector2.ZERO][world.mark]
	return {"move": _route(goal).normalized()}


func _physics_process(_dt: float) -> void:
	frames += 1
	var hero := world.hero
	var basin := world as LivingBasin
	var cave := world.cave
	if frames % 1500 == 0:
		print("  · ", frames, " marca ", world.mark, " ", world.stage, " ", (hero.position / 32.0).round(), " ", hero.state, " enemigos ", world.foes.size(), " jefe ", world.boss.life, " ", world.boss.state, " ms ", Time.get_ticks_msec())
	least = mini(least, hero.hearts)
	if world.stage == "boss" and not world.cinema:
		fight += 1
		hidden += int(world.covers(world.bruma.position) and world.mates[0].sub != "down")
		coral_hidden += int(world.covers(basin.coral.position) and world.mates[1].sub != "down")
		wiped = maxi(wiped, basin.puddles.size())
		if basin.puddles.size() > 1 and basin.globs.size() > 0: shot("charcos")
	if feeding and world.boss.state == "stuck":
		starved += int(world.boss.rest > 0.0)
		fed += int(world.boss.rest == 0.0)
	feeding = world.boss.state == "feed"
	if feeding and world.boss.meals == 2 and world.litter.cells.values().any(func(v: Dictionary) -> bool: return v.s == "hold"): shot("jefe bebe")
	if world.boss.state == "raise" and world.boss.clock > 0.5: shot("jefe mordida")
	if world.boss.state == "under" and world.boss.clock > 1.2 and not world.cinema: shot("jefe hundido")
	if world.boss.rest > 0.0 and world.boss.clock > 0.5: shot("jefe rendido")
	if world.dark > 0.5 and frames % 60 == 0: falls += 1
	if frames == 60: shot("apertura")
	if world.talk.visible and world.talk.shown > 30: shot("dialogo " + String(world.talk.line().who))
	for f in world.foes:
		if f.kind == "frog" and f.state == "warn" and f.clock > 0.35: shot("ranas")
		if f.kind == "drum" and f.state == "leap" and f.clock > 0.2: shot("barril")
		if f is LivingLogger and f.position.distance_to(hero.position) < 90.0: shot("operario")
	if basin.frogs.size() > 0 and basin.frogs[-1].t > 0.8: shot("rana limpia")
	if cave.inside(hero.position) and world.dark < 0.1 and cave.state == "lit" and cave.tries == 1:
		if world.litter.cells.values().filter(func(v: Dictionary) -> bool: return v.s == "hold").size() > 0: shot("desague")
	if world.healing and world.heal_radius > 200.0: shot("ola")
	if world.stage == "free" and was != "fin":
		was = "fin"
		_finish()
	if frames > limit:
		print("  se acabó el tiempo en marca ", world.mark, " ", hero.position / 32.0, " jefe ", world.boss.life, " ", world.boss.state)
		check("termina", false)
		_end()


func _finish() -> void:
	set_physics_process(false)
	for spot: Array in [["sano claro", Vector2(1140, 880)], ["sano lago", Vector2(720, 740)], ["sano patio", Vector2(1100, 480)], ["sano prado", Vector2(300, 840)]]:
		world.hero.position = spot[1]
		for i in 150:
			await get_tree().physics_frame
		await shot(spot[0])
	check("se llega de la entrada al río sano en %.1f min" % (frames / 3600.0), true)
	check("la historia avanzó hasta la marca %d" % world.mark, world.mark == 7)
	check("el alquitrán alcanza el agua y se puede repetir, %d intento perdido" % world.cave.tries, world.cave.tries == 1)
	check("el Devorador bebió %d vez y se quedó sin beber %d" % [fed, starved], fed >= 1 and starved >= 1)
	check("Bruma lo tapa el %.1f %% de la pelea y Coral el %.1f %%" % [100.0 * hidden / maxi(1, fight), 100.0 * coral_hidden / maxi(1, fight)], hidden * 50 < fight and coral_hidden * 50 < fight)
	check("dejó charcos, hasta %d a la vez" % wiped, wiped >= 2)
	check("la decisión del capataz quedó guardada", world.met and world.helped)
	check("no quedan enemigos ni chorros cerrando el paso", world.foes.is_empty() and world.fires.all(func(f: Dictionary) -> bool: return f.off))
	check("la pelea dura %.0f s" % (fight / 60.0), fight > 1200 and fight < 9000)
	check("todo el mapa quedó sano", world.heal_radius > 1500.0 and world.health == 1.0)
	var team := world.mates.map(func(m: LivingMate) -> int: return m.boss_hits)
	check("los compañeros sí le pegan al jefe %s, sintonía %.2f" % [team, world.band.sync], team.min() >= 1)
	check("los enemigos sí hacen daño, mínimo %d medios corazones, %d caídas" % [least, falls], least < 10)
	_end()
