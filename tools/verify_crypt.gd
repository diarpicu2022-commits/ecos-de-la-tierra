extends "res://tools/verify_peak.gd"
## Juega sola la Cripta: las cinco cámaras, el despacho y la Sombra. ENDING escoge el desenlace (0, 1 o 2).
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_crypt.tscn

const OUT4 := "res://docs/ux/capturas/2026-12-31-cripta viva %s.png"
const ORDER := [3, 2, 4, 0, 1]
const PULLS := [[Vector2i(37, 19), Vector2.DOWN, Vector2i(37, 20)], [Vector2i(45, 18), Vector2.LEFT, Vector2i(44, 18)], [Vector2i(44, 21), Vector2.UP, Vector2i(44, 20)],
	[Vector2i(39, 19), Vector2.RIGHT, Vector2i(40, 19)], [Vector2i(40, 23), Vector2.UP, Vector2i(40, 22)]]
const POTS := [0, 2, 1, 2, 1, 0, 1, 0, 2]
var pull := 0
var seals: Array = []
var ending := 2


func shot(name: String) -> void:
	if taken.has(name) or DisplayServer.get_name() == "headless":
		return
	taken[name] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT4 % name)


func _ready() -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 11)
	if OS.has_environment("ENDING"):
		ending = int(OS.get_environment("ENDING"))
	limit = 60 * 60 * 8
	world = load("res://scenes/living_crypt.tscn").instantiate()
	(world as LivingCrypt).force = ending
	world.bot = _steer
	add_child(world)


func _at(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 18)


func _to(p: Vector2, near := 6.0) -> Vector2:
	var d := p - world.hero.position
	return Vector2.ZERO if d.length() < near else _route(p).normalized() if d.length() > 30.0 else d.normalized() * minf(1.0, d.length() / 10.0)


func _room(k: int) -> Dictionary:
	var v := (world as LivingCrypt).vaults
	var hero := world.hero
	var free := hero.state == "free"
	match k:
		LivingVaults.WOOD:
			for q: Array in [[Vector2i(9, 22), 1], [Vector2i(6, 21), 1], [Vector2i(4, 22), 1]]:
				if v.blaze.cells.has(q[0]) and v.blaze.cells[q[0]].s == "leaf":
					return _go_dig(q[0], q[1])
			return {"move": _to(Vector2(11.4, 21.0) * 32.0)}
		LivingVaults.OIL:
			for y: int in [30, 34, 32]:
				var c := Vector2i(8, y)
				if v.flow.cells.has(c) and v.flow.cells[c].s == "hold":
					return _go_dig(c, 1)
			for y: int in [30, 34, 32]:
				if v.flow.cells.has(Vector2i(8, y)) and v.flow.cells[Vector2i(8, y)].s == "leaf":
					return _go_dig(Vector2i(8, y), 1)
			return {"move": _to(_at(Vector2i(9, 32)))}
		LivingVaults.SEA:
			if pull < PULLS.size():
				var q: Array = PULLS[pull]
				if v.boxes.any(func(b: Dictionary) -> bool: return b.c == q[2]):
					pull += 1
					return {"move": Vector2.ZERO}
				var go := _to(_at(q[0]), 8.0)
				if go != Vector2.ZERO:
					return {"move": go}
				return {"move": q[1] * 0.3 if hero.face.dot(q[1]) < 0.8 else Vector2.ZERO, "tool": free and hero.face.dot(q[1]) > 0.8 and tap % 10 == 0}
		LivingVaults.SEED:
			for i in 9:
				if v.pots[i] != POTS[i]:
					var go := _to(LivingVaults.pot(i) + LivingBeds.FACE, 9.0)
					return {"move": go} if go != Vector2.ZERO else {"move": Vector2.ZERO, "tool": free and tap % 6 == 0}
		LivingVaults.ICE:
			for s in world.shots:
				if not s.mine and s.p.distance_to(hero.body()) < 60.0:
					return {"move": Vector2.ZERO, "tool": free}
			return {"move": _to(Vector2(208, 330), 10.0)}
	return {"move": Vector2.ZERO}


func _hands() -> Dictionary:
	tap += 1
	var hero := world.hero
	var crypt := world as LivingCrypt
	var v := crypt.vaults
	if world.talk.visible:
		return {"move": Vector2.ZERO, "confirm": tap % 50 == 0}
	if world.cinema or world.stage == "free":
		return {"move": Vector2.ZERO}
	if world.stage == "boss":
		return _fight()
	if v.here >= 0 and not v.done(v.here):
		pinned = 0
		return _room(v.here)
	var foe: Node2D = null
	for f: Node2D in world._targets():
		if f.position.distance_to(hero.position) < 170.0 and (foe == null or f.position.distance_to(hero.position) < foe.position.distance_to(hero.position)):
			foe = f
	if foe:
		var to := foe.position - hero.position
		if (foe.state == "leap" or foe.state == "warn" and foe.clock > 0.3) and to.length() < 110.0:
			var side := to.orthogonal().normalized()
			return {"move": side if world.open_at(hero.position + side * 40.0) else -side, "dodge": tap % 6 == 0}
		if to.length() > 34.0:
			return {"move": _route(foe.position).normalized() if to.length() > 70.0 else to.normalized()}
		return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0}
	if world.mark == 0:
		return {"move": Vector2.UP}
	if world.mark == 1 and not world.foes.is_empty():
		return {"move": _route(world.foes[0].position).normalized()}
	for k: int in ORDER:
		if not v.done(k):
			return {"move": _route(v.rooms[LivingVaults.KEYS[k]].get_center()).normalized()}
	if world.bits & LivingCrypt.LEDGER == 0:
		return {"move": _route(Vector2(1296, 330)).normalized()}
	if world.hearts.any(func(h: Dictionary) -> bool: return h.big):
		return {"move": _route(world.big_heart).normalized()}
	return {"move": _route(Vector2(752, 400)).normalized()}


func _fight() -> Dictionary:
	var hero := world.hero
	var crypt := world as LivingCrypt
	var boss := world.boss as LivingShadow
	var coming := crypt.balls.filter(func(b: Dictionary) -> bool: return b.p.y < hero.position.y + 10.0)
	if not coming.is_empty():
		var best := INF
		for i in int(world.arena.size.x / LivingPeak.LANE) - 1:
			var x := world.arena.position.x + (i + 1) * LivingPeak.LANE
			if not coming.any(func(b: Dictionary) -> bool: return absf(b.p.x - x) < 40.0) and absf(x - hero.position.x) < absf(best - hero.position.x):
				best = x
		if best < INF and absf(best - hero.position.x) > 6.0:
			var go := Vector2(signf(best - hero.position.x), 0)
			return {"move": go if world.open_at(hero.position + go * 12.0) else Vector2(0, 1)}
		return {"move": Vector2.ZERO}
	if boss.state == "raise" and boss._flat(hero.position - boss.mark) < 62.0 and least < 10:
		var out := hero.position - boss.mark
		out = out.normalized() if out.length() > 4.0 else Vector2.DOWN
		return {"move": out if world.open_at(hero.position + out * 24.0) else out.orthogonal(), "dodge": tap % 7 == 0}
	for f in world.foes:
		if f.position.distance_to(hero.position) < 60.0:
			var d := f.position - hero.position
			return {"move": d.normalized() if d.length() > 30.0 else Vector2.ZERO, "attack": tap % 9 == 0}
	var to := boss.position - hero.position
	if boss.tired:
		if to.length() > 58.0:
			return {"move": to.normalized()}
		return {"move": to.normalized() if hero.state == "free" else Vector2.ZERO, "attack": tap % 9 == 0}
	var want := crypt.carry
	if boss.opened == 2 and boss.repeats == 0:  # Una vez repite a propósito, para ver que no sirve.
		want = boss.known[0]
	elif want < 0 or want in boss.known:
		for k in 5:
			if not k in boss.known and (want < 0 or want in boss.known or LivingCrypt.stand(k).distance_to(hero.position) < LivingCrypt.stand(want).distance_to(hero.position)):
				want = k
	if crypt.carry != want:
		return {"move": _route(LivingCrypt.stand(want)).normalized() if LivingCrypt.stand(want).distance_to(hero.position) > 24.0 else (LivingCrypt.stand(want) - hero.position).normalized()}
	if to.length() > 84.0:
		var step := to.normalized()
		for k in 5:  # Da la vuelta a los pedestales que no quiere pisar.
			var away := hero.position + step * 30.0 - LivingCrypt.stand(k)
			if k != want and away.length() < 30.0:
				step = (step + away.normalized() * 1.4).normalized()
		return {"move": step}
	return {"move": Vector2.ZERO, "tool": hero.state == "free" and tap % 6 == 0}


func _physics_process(_dt: float) -> void:
	frames += 1
	var hero := world.hero
	var crypt := world as LivingCrypt
	var boss := world.boss as LivingShadow
	var v := crypt.vaults
	if frames % 1500 == 0:
		print("  · ", frames, " marca ", world.mark, " ", world.stage, " sellos ", world.bits, " cámara ", v.here, " ", (hero.position / 32.0).round(), " ", hero.state, " jefe ", boss.life, " ", boss.state, " sabe ", boss.known)
	least = mini(least, hero.hearts)
	if world.stage == "boss" and not world.cinema:
		fight += 1
		most_balls = maxi(most_balls, crypt.balls.size())
		wiped = maxi(wiped, crypt.puddles.size())
		for i in 4:
			covered[i] += int(boss.tired and world.covers(world.mates[i].cast.position) and world.mates[i].sub != "down")
	if world.dark > 0.5 and frames % 60 == 0: falls += 1
	if frames == 90: shot("apertura")
	if world.talk.visible and world.talk.shown > 30: shot("dialogo %s %d" % [world.talk.line().who, world.bits & 31])
	if v.here >= 0 and v.busy <= 0.0 and not v.done(v.here) and not world.talk.visible:
		if v.here != LivingVaults.WOOD or v.blaze.cells.values().filter(func(c: Dictionary) -> bool: return c.s == "burn").size() > 2: shot("camara " + LivingVaults.KEYS[v.here])
	if world.stage == "meadow" and world.bits & 31 == 7 | 8 and v.here < 0: shot("rotonda")
	if boss.state == "raise" and boss.clock > 0.5: shot("sombra baston")
	if boss.tired and boss.clock > 0.6: shot("sombra abierta")
	if boss.state == "throw" and boss.clock > 0.3 and not boss.used.is_empty(): shot("sombra copia " + boss.used[-1])
	if world.stage == "boss" and boss.state == "stalk" and boss.known.size() == 3: shot("sombra sabe")
	if world.stage == "duel" and frames % 200 == 0: shot("duelo")
	if world.healing and world.heal_radius > 200.0: shot("ola")
	if world.stage == "free" and was != "fin":
		was = "fin"
		_finish()
	stuck_for = stuck_for + 1 if seen_mark == world.mark * 100 + world.bits + boss.opened + pull else 0
	seen_mark = world.mark * 100 + world.bits + boss.opened + pull
	if frames > limit or stuck_for > 60 * 75:
		print("  se acabó el tiempo en marca ", world.mark, " ", hero.position / 32.0, " cámara ", v.here, " fallos ", v.fails, " sabe ", boss.known, " ", boss.state, " cofres ", v.boxes.map(func(b: Dictionary) -> Vector2i: return b.c), " bocas ", v.mouths, " semillas ", v.pots, " manos ", _hands())
		check("termina", false)
		_end()


func _finish() -> void:
	set_physics_process(false)
	for spot: Array in [["sana arbol", Vector2(752, 420)], ["sana rotonda", Vector2(752, 840)], ["sana despacho", Vector2(1296, 340)], ["sana entrada", Vector2(752, 1100)]]:
		world.hero.position = spot[1]
		for i in 120:
			await get_tree().physics_frame
		await shot(spot[0])
	var crypt := world as LivingCrypt
	var boss := world.boss as LivingShadow
	check("se recorre la Cripta en %.1f min con el desenlace %d" % [frames / 3600.0, ending], true)
	check("la historia avanzó hasta la marca %d" % world.mark, world.mark == 7)
	check("los cinco sellos y el libro del despacho", world.bits == 63 and crypt.open)
	check("se halló el corazón del despacho", world.hero.max_hearts == 12)
	check("la Sombra se abrió con las cinco herramientas %s" % [boss.known], boss.known.size() == 5)
	check("repetir no sirvió, %d vez" % boss.repeats, boss.repeats >= 1)
	check("usó lo que aprendió %s" % [boss.used], boss.used.size() >= 3)
	var part := covered.map(func(n: int) -> String: return "%.1f %%" % (100.0 * n / maxi(1, fight)))
	check("nadie tapa a la Sombra más del 3 %% de la pelea %s" % [part], covered.max() * 33 < fight)
	check("la pelea dura %.0f s" % (fight / 60.0), fight > 1800 and fight < 12000)
	check("no quedan enemigos", world.foes.is_empty())
	check("toda la bóveda quedó sana", world.heal_radius > 1500.0 and world.health == 1.0)
	var team := world.mates.map(func(m: LivingMate) -> int: return m.boss_hits)
	check("los cuatro compañeros le pegan %s, sintonía %.2f" % [team, world.band.sync], team.min() >= 1)
	check("los enemigos sí hacen daño, mínimo %d medios corazones, %d caídas" % [least, falls], least < 10)
	_end()
