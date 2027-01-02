extends "res://tools/verify_living.gd"
## Juega sola la Costa, de la llegada al mar sano, y mide lo prometido.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_coast.tscn

const OUT2 := "res://docs/ux/capturas/2026-12-30-costa viva %s.png"
var wiped := 0
var closed := 0  ## Golpes de prueba contra el Gólem cerrado.
var kept := 0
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
	world = load("res://scenes/living_coast.tscn").instantiate()
	world.bot = _hands
	add_child(world)


## Se para entre carriles y engancha la pieza mal puesta que esté más cerca de los cajones.
func _sorting() -> Dictionary:
	var sort := world.litter as LivingSort
	var hero := world.hero
	var pick := {}
	for i in sort.items:
		if i.k != i.lane and i.p.x > world.cave.at(15.4, 0).x and (pick.is_empty() or i.p.x < pick.p.x):
			pick = i
	if pick.is_empty():
		return {"move": Vector2.ZERO}
	var down := signf(pick.k - pick.lane)
	var stand := Vector2(pick.p.x - 12.0, sort.lane_y(pick.lane) - down * 20.0)
	var d := stand - hero.position
	if d.length() > 12.0:
		return {"move": _route(stand).normalized() if d.length() > 40.0 else d.normalized()}
	if hero.face.y * down < 0.6:
		return {"move": Vector2(0, down)}
	return {"move": Vector2.ZERO, "tool": tap % 8 == 0}


func _bales() -> Dictionary:
	var hero := world.hero
	var near := {}
	for i in (world.litter as LivingSort).items:
		if i.v == Vector2.ZERO and (near.is_empty() or i.p.distance_to(world.boss.position) < near.p.distance_to(world.boss.position)):
			near = i
	if near.is_empty():
		return {"move": Vector2.ZERO}
	var d: Vector2 = near.p - hero.position
	if d.length() > 30.0:
		return {"move": d.normalized()}
	return {"move": d.normalized() if hero.face.dot(d.normalized()) < 0.5 else Vector2.ZERO, "tool": tap % 8 == 0}


func _hands() -> Dictionary:
	tap += 1
	var hero := world.hero
	var basin := world as LivingCoast
	if world.talk.visible:
		return {"move": Vector2.ZERO, "confirm": tap % 50 == 0}
	if world.cinema or world.stage == "free":
		return {"move": Vector2.ZERO}
	if world.stage == "boss" and world.boss.state in ["home", "feed"]:
		return _bales() if world.boss.meals == 2 else {"move": Vector2.ZERO}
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
		var danger: bool = foe.state in ["leap", "roll"] or foe.state in ["raise", "warn", "shut"] and foe.clock > 0.3
		for g in basin.globs:
			danger = danger or g.b.distance_to(hero.position) < 30.0
		if danger and to.length() < 150.0:
			var side := to.orthogonal().normalized() if foe.state != "raise" else -to.normalized()
			if not world.open_at(hero.position + side * 40.0):
				side = side.orthogonal() if foe.state == "raise" else -side
			return {"move": side, "dodge": tap % 6 == 0}
		if to.length() > (62.0 if foe == world.boss else 34.0):
			return {"move": _route(foe.position).normalized() if to.length() > 70.0 else to.normalized()}
		return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0 and (foe != world.boss or world.boss.tired or closed < 3)}
	var cave := world.cave as LivingHold
	if world.mark == 2 and basin.chatted == 0:
		return {"move": _route(basin.twin.position + Vector2(-20, 26)).normalized()}
	if world.mark == 2:
		if not cave.inside(hero.position):
			if hero.position.distance_to(cave.MOUTH) < 20.0 or hero.position.y < 318.0 and absf(hero.position.x - cave.MOUTH.x) < 16.0:
				return {"move": Vector2.UP}
			return {"move": _route(cave.MOUTH).normalized()}
		if cave.state == "new":
			return {"move": _route(cave.at(15.6, 6.2)).normalized()}
		return _sorting() if cave.tries > 0 else {"move": Vector2.ZERO}
	if cave.inside(hero.position):
		if hero.position.distance_to(cave.INSIDE) < 24.0 or hero.position.y > cave.INSIDE.y:
			return {"move": Vector2.DOWN}
		return {"move": _route(cave.INSIDE).normalized()}
	var goal: Vector2 = [Vector2(38, 12.6) * 32.0, Vector2(33, 26.6) * 32.0, Vector2.ZERO, Vector2(12.5, 12.4) * 32.0,
		Vector2(330, 366), Vector2(16, 22.4) * 32.0, Vector2(16, 22.4) * 32.0, Vector2.ZERO][world.mark]
	return {"move": _route(goal).normalized()}


func _physics_process(_dt: float) -> void:
	frames += 1
	var hero := world.hero
	var basin := world as LivingCoast
	var cave := world.cave
	if frames % 1500 == 0:
		print("  · ", frames, " marca ", world.mark, " ", world.stage, " ", (hero.position / 32.0).round(), " ", hero.state, " enemigos ", world.foes.size(), " jefe ", world.boss.life, " ", world.boss.state, " ms ", Time.get_ticks_msec())
	least = mini(least, hero.hearts)
	if world.stage == "boss" and not world.cinema and not world.boss.tired and world.hud.hint.begins_with("Está cerrado"):
		closed += 1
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
	if feeding and world.boss.meals == 2 and (world.litter as LivingSort).items.size() > 1: shot("jefe se arma")
	if world.boss.state == "raise" and world.boss.clock > 0.5: shot("jefe puños")
	for m in world.mates:
		if world.stage == "boss" and m.sub == "swing" and m.clock > 0.18 and world.boss.tired: shot("grupo golpea")
		if world.stage == "boss" and m.sub == "down" and m.clock > 0.5: shot("grupo cae")
		if world.stage != "boss" and m.sub == "swing" and m.clock > 0.18: shot("grupo playa")
	if world.on_ladder(world.mates[0].cast.position) and world.on_ladder(world.mates[1].cast.position): shot("escalera")
	if world.boss.state == "roll" and world.boss.clock > 0.2: shot("jefe rueda")
	if world.boss.tired and world.boss.clock > 0.6 and world.boss.clock < 1.2: shot("jefe abierto")
	if world.dark > 0.5 and frames % 60 == 0: falls += 1
	if frames == 60: shot("apertura")
	if world.talk.visible and world.talk.shown > 30: shot("dialogo " + String(world.talk.line().who))
	for f in world.foes:
		if f.kind == "crab" and f.state == "warn" and f.clock > 0.35: shot("cangrejo")
		if f.kind == "bag" and f.state == "warn" and f.clock > 0.3: shot("bolsa")
		if f is LivingLogger and f.position.distance_to(hero.position) < 90.0: shot("vigilante")
	if basin.frogs.size() > 0 and basin.frogs[-1].t > 0.8: shot("animales libres")
	if cave.inside(hero.position) and world.dark < 0.1 and cave.state == "lit" and cave.tries == 1:
		if (world.litter as LivingSort).items.size() > 2: shot("bodega")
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
	for spot: Array in [["sano arrecife", Vector2(540, 860)], ["sano casa", Vector2(1270, 850)], ["sano prensa", Vector2(400, 380)], ["sano muelle", Vector2(1216, 1060)]]:
		world.hero.position = spot[1]
		for i in 150:
			await get_tree().physics_frame
		await shot(spot[0])
	check("se llega de la entrada al mar sano en %.1f min" % (frames / 3600.0), true)
	check("la historia avanzó hasta la marca %d" % world.mark, world.mark == 7)
	check("la bodega se puede perder y repetir, %d intento perdido" % world.cave.tries, world.cave.tries == 1)
	check("el Gólem se armó %d vez y se quedó sin fardos %d" % [fed, starved], fed >= 1 and starved >= 1)
	check("Bruma lo tapa el %.1f %% de la pelea y Coral el %.1f %%" % [100.0 * hidden / maxi(1, fight), 100.0 * coral_hidden / maxi(1, fight)], hidden * 50 < fight and coral_hidden * 50 < fight)
	check("dejó redes, hasta %d a la vez" % wiped, wiped >= 2)
	check("la decisión de la prensa quedó guardada", world.met and world.helped)
	check("no quedan enemigos ni fardos cerrando el paso", world.foes.is_empty() and world.fires.all(func(f: Dictionary) -> bool: return f.off))
	check("la pelea dura %.0f s" % (fight / 60.0), fight > 1800 and fight < 9000)
	check("cerrado no recibe daño y lo dice", closed > 0)
	check("se habló con la playa sucia", basin_chat())
	check("todo el mapa quedó sano", world.heal_radius > 1500.0 and world.health == 1.0)
	var team := world.mates.map(func(m: LivingMate) -> int: return m.boss_hits)
	check("los compañeros sí le pegan al jefe %s, sintonía %.2f" % [team, world.band.sync], team.min() >= 1)
	check("los enemigos sí hacen daño, mínimo %d medios corazones, %d caídas" % [least, falls], least < 10)
	_end()


func basin_chat() -> bool:
	return (world as LivingCoast).chatted >= 1
