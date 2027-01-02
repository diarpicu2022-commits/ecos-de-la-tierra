extends "res://tools/verify_plain.gd"
## Juega sola la Cumbre, de la llegada a la primera nieve, y mide lo prometido.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_peak.tscn

const OUT3 := "res://docs/ux/capturas/2026-12-30-cumbre viva %s.png"
const PLANS := [[2, 11], [1, 8, 10], [2, 5, 9]]
var heated := 0
var cooled := 0
var ball_hits := 0
var most_balls := 0
var gap_ok := true
var paged := false
var seen_mark := -1
var stuck_for := 0  ## Sin avanzar dos minutos de juego no hay nada más que esperar.


func shot(name: String) -> void:
	if taken.has(name) or DisplayServer.get_name() == "headless":
		return
	taken[name] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT3 % name)


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	limit = 60 * 60 * 7
	world = load("res://scenes/living_peak.tscn").instantiate()
	world.bot = _steer
	add_child(world)


func _slabs() -> Dictionary:
	var cloth := world.litter as LivingMantle
	var hero := world.hero
	if (world as LivingPeak).lost == 0:  # El primer intento se pierde a propósito.
		cloth.left = minf(cloth.left, 6.0)
		return {"move": Vector2.ZERO}
	for i: int in PLANS[cloth.turn]:
		if not i in cloth.over:
			var d := cloth.spots[i] - hero.position
			if d.length() > 9.0:
				return {"move": _route(cloth.spots[i]).normalized() if d.length() > 40.0 else d.normalized()}
			return {"move": Vector2.ZERO, "tool": hero.state == "free" and tap % 6 == 0}
	return {"move": Vector2.ZERO}


## Busca en el hielo el siguiente empujón hacia una casilla.
func _push(to: Vector2i) -> Vector2:
	var ice := world.cave as LivingIce
	var here := Vector2i((world.hero.position / 32.0).floor())
	var first := {here: Vector2i.ZERO}
	var line: Array[Vector2i] = [here]
	var i := 0
	while i < line.size():
		var c := line[i]
		i += 1
		if c == to:
			return Vector2(first[c])
		if c != here and world.cell(ice._spot(c)) != "I":
			continue
		for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := ice.reach(c, way)
			if not first.has(n):
				first[n] = way if c == here else first[c]
				line.append(n)
	return Vector2.ZERO


func _ice() -> Dictionary:
	var ice := world.cave as LivingIce
	var hero := world.hero
	if ice.glide != Vector2.ZERO:
		return {"move": Vector2.ZERO}
	var y := hero.position.y / 32.0 - 44.0
	var x := hero.position.x / 32.0
	var here := Vector2i((hero.position / 32.0).floor())
	if world.cell(hero.position) == "I":
		return {"move": _push(Vector2i(17, 55) if not ice.read or not paged else Vector2i(8, 51))}
	if x > 16.9:
		if not ice.read:
			return {"move": (ice.at(19.7, 12.6) - hero.position).normalized()}
		if not paged and world.hearts.any(func(h: Dictionary) -> bool: return h.big):
			return {"move": (world.big_heart - hero.position).normalized()}
		paged = true
		var door := ice.at(17.5, 11.6)
		return {"move": (door - hero.position).normalized() if absf(hero.position.y - door.y) > 5.0 and x > 17.9 else Vector2.LEFT}
	if y > 15.9:
		var door := ice.at(11.5, 16.4)
		return {"move": Vector2.UP if absf(hero.position.x - door.x) < 5.0 else (door - hero.position).normalized()}
	if ice.state == "done":
		return {"move": (ice.at(13.7, 2.8) - hero.position).normalized() if y < 4.8 else Vector2.UP}
	if y > 4.6:
		return {"move": Vector2.UP}
	return {"move": (ice.at(10.4, 4.6) - hero.position).normalized()}


func _hands() -> Dictionary:
	tap += 1
	var hero := world.hero
	var peak := world as LivingPeak
	if world.talk.visible:
		return {"move": Vector2.ZERO, "confirm": tap % 50 == 0}
	if world.cinema or world.stage == "free":
		return {"move": Vector2.ZERO}
	if world.cave.inside(hero.position):
		pinned = 0
		return _ice()
	if world.stage == "boss":
		if world.boss.state in ["home", "feed"]:
			return _rows() if world.boss.meals == 2 else {"move": Vector2.ZERO}
		var coming := peak.balls.filter(func(b: Dictionary) -> bool: return b.p.y < hero.position.y + 10.0)
		if not coming.is_empty():
			var free := []
			for i in 8:
				var x := world.arena.position.x + (i + 0.5) * LivingPeak.LANE
				if not coming.any(func(b: Dictionary) -> bool: return absf(b.p.x - x) < 10.0):
					free.append(x)
			if free.size() >= 2:
				var x: float = (free[0] + free[1]) / 2.0
				if absf(x - hero.position.x) > 8.0:
					var go := Vector2(signf(x - hero.position.x), 0)
					if not world.open_at(hero.position + go * 12.0) or hero.position.distance_to(world.boss.position) < 60.0 and absf(world.boss.position.y - hero.position.y) < 40.0:
						go = Vector2(0, 1) if hero.position.y < 350.0 else Vector2(0, -1)
					return {"move": go}
			return {"move": Vector2.ZERO}
		if world.boss.state == "shut":
			var to := world.boss.position - hero.position
			for s in world.shots:
				if not s.mine and s.p.distance_to(hero.body()) < 58.0:
					return {"move": Vector2.ZERO, "tool": hero.state == "free"}
			if to.length() < 96.0:
				return {"move": -to.normalized()}
			return {"move": to.normalized() * (1.0 if to.length() > 130.0 else 0.25 if tap % 20 == 0 else 0.0)}
	elif world.mark == 3 and (world.litter as LivingMantle).going:
		return _slabs()
	var foe: Node2D = null
	for f: Node2D in world._targets():
		if f.position.distance_to(hero.position) < (420.0 if world.stage == "boss" else 180.0) and (foe == null or f.position.distance_to(hero.position) < foe.position.distance_to(hero.position)):
			foe = f
	if world.mark == 0:
		foe = null
	if foe:
		var to := foe.position - hero.position
		var danger: bool = foe.state == "leap" or foe.state in ["raise", "warn"] and foe.clock > 0.3
		if foe == world.boss and foe.state == "raise" and least >= 10:
			return {"move": Vector2.ZERO}
		if danger and to.length() < 150.0:
			var side := to.orthogonal().normalized() if foe.state != "raise" else -to.normalized()
			if not world.open_at(hero.position + side * 40.0):
				side = side.orthogonal() if foe.state == "raise" else -side
			return {"move": side, "dodge": tap % 6 == 0}
		if to.length() > (58.0 if foe == world.boss else 34.0):
			return {"move": _route(foe.position).normalized() if to.length() > 70.0 else to.normalized()}
		return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0}
	var goal := Vector2.ZERO
	match world.mark:
		0: goal = peak.elder.position + Vector2(24, 6)
		1: goal = world.foes[0].position
		2:
			var shut := world.fires.filter(func(f: Dictionary) -> bool: return not f.off)
			if not shut.is_empty() and hero.position.distance_to(Vector2(462, 574)) < 14.0:
				return {"move": Vector2.ZERO if hero.face.x > 0.7 else Vector2.RIGHT, "tool": hero.face.x > 0.7 and tap % 8 == 0}
			goal = Vector2(462, 574) if not shut.is_empty() else world.foes[0].position if not world.foes.is_empty() else hero.position
		3: goal = Vector2(1300, 650)
		4:
			if absf(hero.position.x - 1392.0) < 14.0 and hero.position.y < 580.0:
				return {"move": Vector2.UP}
			goal = Vector2(1392, 560)
		_: goal = Vector2(1180, 330)
	return {"move": _route(goal).normalized()}


func _physics_process(_dt: float) -> void:
	frames += 1
	var hero := world.hero
	var peak := world as LivingPeak
	var ice := world.cave as LivingIce
	var boss := world.boss as LivingColossus
	var cloth := world.litter as LivingMantle
	if frames % 1500 == 0:
		print("  · ", frames, " marca ", world.mark, " ", world.stage, " ", ice.state, " ", (hero.position / 32.0).round(), " ", hero.state, " enemigos ", world.foes.size(), " jefe ", boss.life, " ", boss.state)
	least = mini(least, hero.hearts)
	if world.stage == "boss" and not world.cinema:
		fight += 1
		for i in 4:
			covered[i] += int(boss.state != "shut" and world.covers(world.mates[i].cast.position) and world.mates[i].sub != "down")
		most_balls = maxi(most_balls, peak.balls.size())
	if was_state == "feed" and boss.state == "stuck":
		starved += int(boss.rest > 0.0)
		fed += int(boss.rest == 0.0)
	was_state = boss.state
	if world.dark > 0.5 and frames % 60 == 0: falls += 1
	if frames == 60: shot("apertura")
	if world.talk.visible and world.talk.shown > 30: shot("dialogo " + String(world.talk.line().who))
	if boss.state == "feed" and boss.meals == 2 and boss.clock > 4.5: shot("jefe calor")
	if boss.state == "raise" and boss.clock > 0.5: shot("jefe golpe")
	if boss.state == "shut" and boss.clock > 0.5: shot("jefe coraza")
	if boss.state == "roar" and boss.clock > 0.6 and boss.clock < 1.0: shot("avalancha aviso")
	if boss.state == "roar" and peak.balls.any(func(b: Dictionary) -> bool: return b.p.y > 220.0): shot("avalancha")
	if peak.shield > 0.25 and world.stage == "boss": shot("escudo")
	if boss.tired and boss.clock > 0.6 and boss.clock < 1.2: shot("jefe abierto")
	for f in world.foes:
		if f.kind in ["ember", "frost"] and f.state == "leap" and f.clock > 0.15: shot("oso" if f.kind == "ember" else "liebre")
		if f is LivingLogger and f.position.distance_to(hero.position) < 90.0: shot("calderero")
	if peak.frogs.size() > 0 and peak.frogs[-1].t > 0.6: shot("animales libres")
	if world.mark == 2 and hero.position.distance_to(Vector2(462, 574)) < 20.0: shot("vapor")
	if cloth.going and cloth.turn == 0 and cloth.over.size() == 1: shot("mantos uno")
	if cloth.going and cloth.turn == 2 and cloth.over.size() == 2: shot("mantos tres")
	if ice.glide != Vector2.ZERO and ice.slips > 2: shot("hielo")
	if ice.inside(hero.position) and hero.position.x > 600.0 and not world.cinema: shot("campamento")
	if world.healing and world.heal_radius > 200.0: shot("ola")
	if world.stage == "free" and was != "fin":
		was = "fin"
		_finish()
	stuck_for = stuck_for + 1 if seen_mark == world.mark + ice.slips else 0
	seen_mark = world.mark + ice.slips
	if frames > limit or stuck_for > (60 * 180 if world.stage == "boss" else 60 * 75):
		print("  se acabó el tiempo en marca ", world.mark, " ", hero.position / 32.0, " jefe ", boss.life, " ", boss.state, " enemigos ", world.foes.map(func(f: LivingFoe) -> Array: return [f.kind, f.state, f.position / 32.0]), " manos ", _hands())
		check("termina", false)
		_end()


func _finish() -> void:
	set_physics_process(false)
	for spot: Array in [["sana glaciar", Vector2(1216, 330)], ["sana morrena", Vector2(1180, 600)], ["sana puente", Vector2(420, 600)], ["sana laguna", Vector2(400, 1130)], ["sana compuerta", Vector2(90, 390)]]:
		world.hero.position = spot[1]
		for i in 150:
			await get_tree().physics_frame
		await shot(spot[0])
	var peak := world as LivingPeak
	var ice := world.cave as LivingIce
	var boss := world.boss as LivingColossus
	check("se llega de la entrada a la nieve en %.1f min" % (frames / 3600.0), true)
	check("la historia avanzó hasta la marca %d" % world.mark, world.mark == 7)
	check("el rompecabezas de los mantos se puede perder y repetir, %d vez" % peak.lost, peak.lost == 1)
	check("se resolvieron los tres tiempos del sol", (world.litter as LivingMantle).turn == 2 and not true in (world.litter as LivingMantle).hot)
	check("la cueva se cruzó resbalando, %d empujones" % ice.slips, ice.slips >= 8)
	check("se leyó la página y se halló el corazón", ice.read and world.hero.max_hearts == 12)
	check("el Coloso rugió %d veces, hasta %d bolas en el aire" % [boss.roars, most_balls], boss.roars >= 2 and most_balls >= 6)
	check("la coraza se quebró devolviendo nieve, %d veces, %d devueltos con el manto" % [boss.broke, peak.blocked], boss.broke >= 1 and peak.blocked >= 2)
	check("tomó calor %d vez y se quedó frío %d" % [fed, starved], fed >= 1 and starved >= 1)
	var part := covered.map(func(n: int) -> String: return "%.1f %%" % (100.0 * n / maxi(1, fight)))
	check("nadie tapa al jefe más del 3 %% de la pelea %s" % [part], covered.max() * 33 < fight)
	check("la decisión sobre Rasgo quedó guardada", world.met and world.helped)
	check("no quedan enemigos ni vapor cerrando el paso", world.foes.is_empty() and world.fires.all(func(f: Dictionary) -> bool: return f.off))
	check("la pelea dura %.0f s" % (fight / 60.0), fight > 1800 and fight < 9000)
	check("todo el mapa quedó sano", world.heal_radius > 1500.0 and world.health == 1.0)
	var team := world.mates.map(func(m: LivingMate) -> int: return m.boss_hits)
	check("los cuatro compañeros le pegan al jefe %s, sintonía %.2f" % [team, world.band.sync], team.min() >= 1)
	check("los enemigos sí hacen daño, mínimo %d medios corazones, %d caídas" % [least, falls], least < 10)
	_end()
