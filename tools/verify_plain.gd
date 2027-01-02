extends "res://tools/verify_living.gd"
## Juega sola la Llanura, de la llegada a la quebrada con agua, y mide lo prometido.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_plain.tscn

const OUT2 := "res://docs/ux/capturas/2026-12-30-llanura viva %s.png"
var wiped := 0
var closed := 0  ## Golpes de prueba contra el Espectro cerrado.
var splits := 0
var most := 0
var covered := [0, 0, 0, 0]
var was_state := ""
var dry_ok := true
var pinned := 0  ## Cuadros empujando sin moverse: las manos rodean, como haría una persona.
var last := Vector2.ZERO


func shot(name: String) -> void:
	if taken.has(name) or DisplayServer.get_name() == "headless":
		return
	taken[name] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT2 % name)


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	limit = 60 * 60 * 6
	world = load("res://scenes/living_plain.tscn").instantiate()
	world.bot = _steer
	add_child(world)


func _steer() -> Dictionary:
	var out := _hands()
	var move: Vector2 = out.get("move", Vector2.ZERO)
	pinned = pinned + 1 if move != Vector2.ZERO and world.hero.position.distance_to(last) < 0.8 else maxi(0, pinned - 1)
	last = world.hero.position
	if pinned > 30:
		out.move = move.rotated(PI / 2 if tap % 240 < 120 else -PI / 2)
	return out


func _planting() -> Dictionary:
	var beds := world.litter as LivingBeds
	var hero := world.hero
	if world.cave.tries == 0:  # La primera cosecha se deja perder a propósito, con todo igual.
		var i := beds.bed_at(hero.position)
		return {"move": Vector2.ZERO, "tool": tap % 30 == 0 and i > 0 and beds.now[i] == LivingBeds.DRY}
	var goal := -1
	for i in 9:
		var want := (LivingBeds.BEAN if i % 2 == 0 else LivingBeds.SQUASH) if world.cave.season == 1 else (LivingBeds.MAIZE if i % 2 == 0 else LivingBeds.BEAN)
		if beds.now[i] != want and (goal < 0 or LivingBeds.spot(i).distance_to(hero.position) < LivingBeds.spot(goal).distance_to(hero.position)):
			goal = i
	if goal < 0:
		return {"move": Vector2.ZERO}
	var d := LivingBeds.spot(goal) + LivingBeds.FACE - hero.position
	if d.length() > 12.0:
		return {"move": d.normalized()}
	return {"move": Vector2.ZERO, "tool": hero.state == "free" and tap % 4 == 0}


func _rows() -> Dictionary:
	var hero := world.hero
	var near := {}
	for i in (world.litter as LivingBeds).items:
		if i.k == LivingBeds.MAIZE and (near.is_empty() or i.p.distance_to(hero.position) < near.p.distance_to(hero.position)):
			near = i
	if near.is_empty():
		return {"move": Vector2.ZERO}
	var d: Vector2 = near.p + LivingBeds.FACE - hero.position
	return {"move": d.normalized()} if d.length() > 16.0 else {"move": Vector2.ZERO, "tool": tap % 8 == 0}


func _hands() -> Dictionary:
	tap += 1
	var hero := world.hero
	var plain := world as LivingPlain
	if world.talk.visible:
		return {"move": Vector2.ZERO, "confirm": tap % 50 == 0}
	if world.cinema or world.stage == "free":
		return {"move": Vector2.ZERO}
	if world.stage == "boss" and world.boss.state in ["home", "feed"]:
		return _rows() if world.boss.meals == 2 else {"move": Vector2.ZERO}
	for q in plain.puddles:
		if plain._in(q, hero.position):
			return {"move": Vector2.ZERO, "tool": tap % 10 == 0}
	var cave := world.cave as LivingCellar
	if cave.state in ["ready", "lit"]:
		return _planting()
	var foe: Node2D = null
	for f: Node2D in world._targets():
		if f == world.boss and world.boss.state == "shut" and closed >= 3:
			continue
		if f.position.distance_to(hero.position) < (420.0 if world.stage == "boss" else 190.0) and (foe == null or f.position.distance_to(hero.position) < foe.position.distance_to(hero.position)):
			foe = f
	if world.mark == 0:
		foe = null
	if foe:
		var to := foe.position - hero.position
		var danger: bool = foe.state == "leap" or foe.state in ["raise", "warn"] and foe.clock > 0.3
		for g in plain.globs:
			danger = danger or g.b.distance_to(hero.position) < 30.0
		if foe == world.boss and foe.state == "raise" and least >= 10:
			return {"move": Vector2.ZERO}  # Mientras nadie le haya pegado, no se aparta, para saber que duele.
		if danger and to.length() < 150.0:
			var side := to.orthogonal().normalized() if foe.state != "raise" else -to.normalized()
			if not world.open_at(hero.position + side * 40.0):
				side = side.orthogonal() if foe.state == "raise" else -side
			return {"move": side, "dodge": tap % 6 == 0}
		if to.length() > (56.0 if foe == world.boss else 34.0):
			return {"move": _route(foe.position).normalized() if to.length() > 70.0 else to.normalized()}
		return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0}
	var goal := Vector2.ZERO
	match world.mark:
		0: goal = Vector2(10.4, 18.6) * 32.0
		1:
			if world.foes.size() > 3:
				goal = Vector2(7.2, 22.0) * 32.0
			elif cave.inside(hero.position):
				goal = cave.at(13.8, 6.3)
			elif hero.position.distance_to(cave.MOUTH) < 14.0 or hero.position.y < 408.0 and absf(hero.position.x - cave.MOUTH.x) < 16.0:
				return {"move": Vector2.UP}
			else:
				goal = cave.MOUTH
		2:
			if cave.inside(hero.position):
				if hero.position.distance_to(cave.INSIDE) < 24.0 or hero.position.y > cave.INSIDE.y:
					return {"move": Vector2.DOWN}
				goal = cave.INSIDE
			else:
				goal = LivingBeds.spot(4) + LivingBeds.FACE
		3:
			goal = Vector2(41.4, 10.4) * 32.0
			if not plain.said.has("campesina"):
				goal = plain.farmer.position + Vector2(-26, 14)
			elif not plain.said.has("nina_llanura"):
				goal = plain.kid.position + Vector2(-26, 14)
			elif not world.foes.any(func(f: LivingFoe) -> bool: return f.position.x < 700.0) or hero.position.x > 1000.0:
				goal = world.foes[0].position if not world.foes.is_empty() else goal
		4: goal = Vector2(1273, 232)
		_: goal = Vector2(1300, 470)
	return {"move": _route(goal).normalized()}


func _physics_process(_dt: float) -> void:
	frames += 1
	var hero := world.hero
	var plain := world as LivingPlain
	var cave := world.cave as LivingCellar
	var boss := world.boss as LivingSpecter
	if frames % 1500 == 0:
		print("  · ", frames, " marca ", world.mark, " ", world.stage, " ", cave.state, " ", (hero.position / 32.0).round(), " ", hero.state, " enemigos ", world.foes.size(), " jefe ", boss.life, " ", boss.state)
	least = mini(least, hero.hearts)
	if world.stage == "boss" and boss.state == "shut" and world.hud.hint.begins_with("Mientras quede"):
		closed += 1
	if world.stage == "boss" and not world.cinema:
		fight += 1
		for i in 4:  # Cerrado no anuncia nada: ahí no hay qué tapar.
			covered[i] += int(boss.state != "shut" and world.covers(world.mates[i].cast.position) and world.mates[i].sub != "down")
		wiped = maxi(wiped, plain.puddles.size())
		most = maxi(most, boss.echoes().size())
	splits += int(boss.state == "shut" and was_state != "shut")
	if was_state == "feed" and boss.state == "stuck":
		starved += int(boss.rest > 0.0)
		fed += int(boss.rest == 0.0)
	was_state = boss.state
	dry_ok = dry_ok and (world.heal_radius > 0.0 or not world.falls.any(func(f: Sprite2D) -> bool: return f.visible))
	if boss.state == "feed" and boss.meals == 2 and boss.clock > 4.5: shot("jefe siembra")
	if boss.state == "raise" and boss.clock > 0.5: shot("jefe garras")
	if boss.state == "shut" and boss.clock > 0.9: shot("jefe ecos")
	if boss.state == "throw" and boss.clock > 0.2: shot("jefe tira")
	if boss.tired and boss.clock > 0.6 and boss.clock < 1.2: shot("jefe abierto")
	if plain.puddles.size() > 2 and not world.cinema: shot("rastrojo")
	for m in world.mates:
		if world.stage == "boss" and m.sub == "swing" and m.clock > 0.18 and boss.tired: shot("grupo golpea")
	if world.dark > 0.5 and frames % 60 == 0: falls += 1
	if frames == 60: shot("apertura")
	if world.talk.visible and world.talk.shown > 30: shot("dialogo " + String(world.talk.line().who))
	for f in world.foes:
		if f.kind in ["worm", "sack"] and f.state == "leap" and f.clock > 0.15: shot("gusano" if f.kind == "worm" else "bulto")
		if f is LivingLogger and f.position.distance_to(hero.position) < 90.0: shot("fumigador")
	if plain.frogs.size() > 0 and plain.frogs[-1].t > 0.6: shot("animales libres")
	if cave.inside(hero.position) and world.dark < 0.1 and hero.position.x > cave.at(10, 0).x: shot("bodega")
	if cave.state == "lit" and cave.tries == 0 and (world.litter as LivingBeds).left < 52.0:
		shot("parcelas mal")
		(world.litter as LivingBeds).left = minf((world.litter as LivingBeds).left, 9.0)
	if cave.state == "lit" and cave.tries == 1 and cave.season == 1 and (world.litter as LivingBeds).pairs().size() > 0: shot("parcelas chocan")
	if cave.state == "lit" and cave.season == 2 and not LivingBeds.DRY in (world.litter as LivingBeds).now.slice(0, 6): shot("parcelas segunda")
	if world.healing and world.heal_radius > 200.0: shot("ola")
	if world.stage == "free" and was != "fin":
		was = "fin"
		_finish()
	if frames > limit:
		print("  se acabó el tiempo en marca ", world.mark, " ", hero.position / 32.0, " jefe ", boss.life, " ", boss.state, " enemigos ", world.foes.map(func(f: LivingFoe) -> Array: return [f.kind, f.state, f.position / 32.0]), " manos ", _hands())
		check("termina", false)
		_end()


func _finish() -> void:
	set_physics_process(false)
	for spot: Array in [["sano milpa", Vector2(1080, 700)], ["sano parcelas", Vector2(400, 620)], ["sano quebrada", Vector2(600, 560)], ["sano silo", Vector2(1273, 240)], ["sano laguna", Vector2(1000, 1050)]]:
		world.hero.position = spot[1]
		for i in 150:
			await get_tree().physics_frame
		await shot(spot[0])
	var plain := world as LivingPlain
	var boss := world.boss as LivingSpecter
	check("se llega de la entrada a la quebrada con agua en %.1f min" % (frames / 3600.0), true)
	check("la historia avanzó hasta la marca %d" % world.mark, world.mark == 7)
	check("la cosecha se puede perder y repetir, %d intento perdido" % world.cave.tries, world.cave.tries == 1)
	check("las parcelas pasaron por dos cosechas", (world.cave as LivingCellar).season == 2 and (world.litter as LivingBeds).solved())
	check("el Espectro se copió %d veces, hasta %d ecos juntos" % [splits, most], splits >= 2 and most >= 2)
	check("creció igual a todos %d vez y se quedó sin surcos %d" % [fed, starved], fed >= 1 and starved >= 1)
	var part := covered.map(func(n: int) -> String: return "%.1f %%" % (100.0 * n / maxi(1, fight)))
	check("nadie tapa al jefe más del 3 %% de la pelea %s" % [part], covered.max() * 33 < fight)
	check("dejó rastrojo, hasta %d a la vez" % wiped, wiped >= 2)
	check("la decisión sobre Rasgo quedó guardada", world.met and world.helped)
	check("no quedan enemigos, ecos ni rastrojo cerrando el paso", world.foes.is_empty() and world.fires.all(func(f: Dictionary) -> bool: return f.off))
	check("la pelea dura %.0f s" % (fight / 60.0), fight > 1800 and fight < 9000)
	check("cerrado no recibe daño y lo dice", closed > 0)
	check("se habló con la campesina y con la niña", plain.said.size() == 2)
	check("la quebrada estaba seca y ahora corre", dry_ok and world.falls.all(func(f: Sprite2D) -> bool: return f.visible))
	check("todo el mapa quedó sano", world.heal_radius > 1500.0 and world.health == 1.0)
	var team := world.mates.map(func(m: LivingMate) -> int: return m.boss_hits)
	check("los cuatro compañeros le pegan al jefe %s, sintonía %.2f" % [team, world.band.sync], team.min() >= 1)
	check("los enemigos sí hacen daño, mínimo %d medios corazones, %d caídas" % [least, falls], least < 10)
	_end()
