extends Node
## Si quien juega pelea bien, el grupo pelea bien. Si pelea mal, el grupo pelea mal.
## La misma pelea contra el Gólem con dos manos distintas, y la red aprende de cada una.
##
##   godot --headless --fixed-fps 60 --path . res://tools/verify_living_band.tscn

const TIME := 60 * 50
var world: LivingForest
var skilled := true
var tap := 0
var ok := 0
var bad := 0


func check(text: String, good: bool) -> void:
	ok += int(good)
	bad += int(not good)
	print(("  OK    " if good else "  FALLA ") + text)


func _bot() -> Dictionary:
	tap += 1
	var hero := world.hero
	var boss := world.boss
	var to := boss.position - hero.position
	var move := to.normalized() if to.length() > 60.0 else Vector2.ZERO
	if not skilled:  # Golpea sin mirar, no esquiva nunca.
		return {"move": move, "attack": tap % 9 == 0}
	if world.band.threat(hero.position) == 1 and boss.clock > 0.3:
		var out := to.orthogonal().normalized()
		if not world.open_at(hero.position + out * 50.0):
			out = -out
		return {"move": out, "dodge": tap % 6 == 0}
	if boss.tired:
		return {"move": move if to.length() > 60.0 else to.normalized() * 0.1, "attack": tap % 9 == 0}
	return {"move": -to.normalized() if to.length() < 90.0 else Vector2.ZERO}


func _fight(good: bool) -> Dictionary:
	skilled = good
	seed(5)
	LivingForest.arrive = "walk"
	world = load("res://scenes/living_coast.tscn").instantiate()
	world.bot = func() -> Dictionary: return _bot() if world.stage == "boss" else {}
	add_child(world)
	world.saving = false
	while world.cinema:  # Que termine la apertura.
		await get_tree().physics_frame
	world.restore({"mark": 6, "helped": false, "met": true, "max_hearts": 10})
	world.dice.seed = 5
	world.hero.position = world.boss_home + Vector2(0, -90)
	var coast := world as LivingCoast
	for i in 3:
		world.mates[i].cast.position = world.boss_home + Vector2([-126, 126, -120][i], 30)
	world.stage = "boss"
	world.boss.visible = true
	world.boss._go("stalk")
	var hurt := 0
	var mean := 0.0
	for i in TIME:
		await get_tree().physics_frame
		world.hero.hearts = maxi(world.hero.hearts, 6)  # Que nadie caiga: se compara la pelea completa.
		if world.boss.life < 20:
			world.boss.life = world.boss.full
			world.boss.meals = 0
		mean += world.band.sync / (TIME / 2.0) if i >= TIME / 2 else 0.0
		hurt += int(world.hero.state == "hurt" and world.hero.clock < 0.01)
	var out := {"sync": mean, "last": world.band.sync, "hits": 0, "blanks": 0, "falls": 0, "dodges": 0, "hurt": hurt, "acts": [0, 0, 0, 0], "band": world.band.to_dict()}
	for m in world.mates:
		out.hits += m.hits
		out.blanks += m.blanks
		out.falls += m.falls
		out.dodges += m.dodges
		for k in 4:
			out.acts[k] += m.acts[k]
	world.queue_free()
	await get_tree().physics_frame
	return out


## 24 puños del Gólem caen donde está Bruma, siempre con la misma sintonía.
func _aimed(sync: float) -> int:
	LivingForest.arrive = "walk"
	world = load("res://scenes/living_coast.tscn").instantiate()
	world.bot = func() -> Dictionary: return {}
	add_child(world)
	world.saving = false
	while world.cinema:
		await get_tree().physics_frame
	world.restore({"mark": 6, "helped": false, "met": true, "max_hearts": 10})
	world.hero.position = world.boss_home + Vector2(100, 70)
	var bruma: LivingMate = world.mates[0]
	bruma.cast.position = world.boss_home + Vector2(-110, 30)
	world.stage = "boss"
	world.boss.visible = true
	var down := 0
	for i in 24:
		world.boss.position = world.boss_home
		world.boss._go("stalk")
		bruma.safe = 0.0
		bruma._look_for_fight()
		bruma.wait = 9.0
		for k in 20:
			await get_tree().physics_frame
		world.boss.mark = bruma.cast.position
		world.boss._go("raise")
		var before := bruma.falls
		for k in 60:
			world.band.sync = sync
			world.hero.safe = 1.0
			await get_tree().physics_frame
		down += int(bruma.falls > before)
		if bruma.sub == "down":
			bruma.clock = 2.3
	world.queue_free()
	await get_tree().physics_frame
	return down


func _ready() -> void:
	LivingSave.path = "user://prueba grupo.json"
	var well: Dictionary = await _fight(true)
	var ill: Dictionary = await _fight(false)
	for r: Array in [["bien", well], ["mal ", ill]]:
		print("  jugando %s: sintonía %.2f, aciertos %d, golpes perdidos %d, caídas %d, esquives %d, elige rápido/fuerte/apartarse/esperar %s, a Ilan le pegaron %d" % [r[0], r[1].sync, r[1].hits, r[1].blanks, r[1].falls, r[1].dodges, r[1].acts, r[1].hurt])
	check("la sintonía sube si juegas bien", well.sync > 0.65)
	check("y baja si juegas mal, con distancia clara", ill.sync < 0.42 and well.sync - ill.sync > 0.35)
	check("jugando bien aciertan más", well.hits > ill.hits * 1.4)
	check("jugando mal pierden más golpes", ill.blanks > well.blanks * 1.5)
	var down := [await _aimed(0.85), await _aimed(0.15)]
	check("de 24 golpes dirigidos a Bruma, en sintonía la tumban %d y sin ella %d" % down, down[0] <= 6 and down[1] >= 15)
	# Imita el estilo: dos manos iguales de buenas, una de golpes rápidos y otra de golpes cargados.
	var styles := []
	for act: int in [LivingBand.Act.QUICK, LivingBand.Act.HEAVY]:
		var mind := LivingBand.new().mind("bruma")
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 120:
			var x := PackedFloat32Array([rng.randf() * 0.4, 0, 1, 0, rng.randf(), rng.randf(), 0, rng.randf(), 1, 0, 1, 0])
			mind.train(x, act)
		var same := 0
		for i in 200:
			var x := PackedFloat32Array([rng.randf() * 0.4, 0, 1, 0, rng.randf(), rng.randf(), 0, rng.randf(), 1, 0, 1, 0])
			same += int(mind.preferred(x, PartyMind.Order.FOLLOW, [true, true, true, true]) == act)
		styles.append(same / 2)
	check("la red copia tu estilo, golpe rápido %d %% y cargado %d %%" % styles, styles.min() > 85)
	# Se guarda y vuelve igual, y un archivo dañado no rompe nada.
	var text := JSON.stringify(well.band)
	var again := LivingBand.from_dict(JSON.parse_string(text))
	check("la sintonía y lo aprendido se guardan", absf(again.sync - well.last) < 0.001 and again.minds.size() == 3 and absf(again.mind("nix").w1[3][4] - well.band.minds.nix.w1[3][4]) < 0.0001)
	var broken: Dictionary = JSON.parse_string(text)
	broken.minds.bruma.w1[2] = "roto"
	broken.sync = 90.0
	again = LivingBand.from_dict(broken)
	check("un archivo dañado no rompe la pelea", again.sync <= 1.0 and not again.minds.has("bruma") and LivingBand.from_dict("x").sync == 0.5)
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(bad)
