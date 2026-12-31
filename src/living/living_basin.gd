class_name LivingBasin
extends LivingForest
## Cuenca de Alquitrán. Usa el mundo del Bosque y trae su gente, su desagüe, sus charcos y su jefe.
## Marcas: 1 Coral, 2 barreras, 3 llave cerrada, 4 patio, 5 capataz, 6 Rasgo, 7 río sano.

var coral := LivingCast.new()
var foreman := LivingCast.new()
var steps: Array[Vector2] = []
var puddles: Array[Dictionary] = []
var globs: Array[Dictionary] = []
var frogs: Array[Dictionary] = []
var air := Node2D.new()
var burns := true  ## Los charcos queman. Las redes de la Costa solo enredan.
var goo := [Color("#2c2538"), Color("#61557a"), Color("#d2508c")]
var frog_art: Texture2D = load("res://assets/world/living/frog.png")


func _init() -> void:
	region = "basin"
	data_path = "res://data/world/living_basin.json"
	arena = Rect2(1056, 760, 352, 264)
	boss_home = Vector2(1272, 880)
	ground_art = "basin"
	gate_art = "tar_spout"
	fall_sick = "tar_fall"
	tool_mark = 2
	tool_texture = load("res://assets/world/living/roll.png")
	guardian_art = "river_serpent"
	guardian_name = "Serpiente del Río"
	guardian_size = Vector2(240, 196)
	guardian_foot = Vector2(120, 156)
	guardian_bust = Rect2(54, 22, 68, 66)
	cover = Vector2(86, 138)
	spawn = Vector2(40, 480)
	cave = LivingDrain.new()
	litter = LivingFlow.new()
	lines_down = [{"who": "coral", "text": "¡Ya no puede más! Ilan, no es él. [wave amp=14 freq=6]Es lo que le echaron encima.[/wave]"}]
	lines_after = [
		{"who": "guardian", "text": "Me tragué lo que nadie quiso recoger. Creí que así bajaría limpia."},
		{"who": "coral", "mood": "happy", "text": "¡Se ve el fondo! ¡Ilan, mira, se ve el fondo!"},
		{"who": "ilan", "mood": "happy", "text": "Lo que cae aquí termina en el mar. Hay que seguir el río."}]
	farewell = ["La Cuenca corre", "El agua vuelve a tener fondo", "El camino del sur baja a la Costa Quebrada"]


func _build_actors() -> void:
	hero.world = self
	hero.position = spawn
	hero.face = Vector2.RIGHT
	things.add_child(hero)
	var lamp := PointLight2D.new()
	lamp.texture = glow_texture
	lamp.color = Color(1.0, 0.86, 0.66)
	lamp.energy = 0.55
	lamp.texture_scale = 1.5
	lamp.position.y = -18
	hero.add_child(lamp)
	bruma.setup("bruma")
	bruma.position = spawn - Vector2(22, 0)
	things.add_child(bruma)
	coral.setup("coral")
	coral.position = Vector2(9.4, 14.9) * tile
	coral.face = Vector2.LEFT
	things.add_child(coral)
	foreman.setup("capataz")
	foreman.position = Vector2(36.2, 3.1) * tile
	things.add_child(foreman)
	solids.append(Vector3(foreman.position.x, foreman.position.y - 3, 7))
	rasgo.setup("rasgo")
	rasgo.position = Vector2(1180, 846)
	rasgo.visible = false
	things.add_child(rasgo)
	boss = LivingDevourer.new()
	boss.world = self
	boss.position = boss_home
	boss.visible = false
	things.add_child(boss)
	for at: Vector2 in [Vector2(7.4, 25.6), Vector2(10.4, 25.2), Vector2(9.0, 27.2)]:
		_foe(at * tile, "frog", "meadow")
	for at: Vector2 in [Vector2(32.6, 14.8), Vector2(37.6, 14.2)]:
		_foe(at * tile, "drum", "yard")
	_worker(Vector2(35.4, 15.6) * tile)
	for y in 3:
		_fire(Vector2(26.4, 22.35 + y * 0.72) * tile, "gate_b")
	air.z_index = 4
	air.draw.connect(_draw_air)
	add_child(air)


func _worker(at: Vector2, who := "operario", tool := "wrench", goodbye := "El operario suelta la llave y corre") -> void:
	var f := LivingLogger.new()
	f.who = who
	f.tool = tool
	f.goodbye = goodbye
	f.world = self
	f.kind = "logger"
	f.position = at
	f.set_meta("group", "yard")
	things.add_child(f)
	foes.append(f)


func actor(who: String) -> Node2D:
	return {"coral": coral, "capataz": foreman}.get(who, super(who))


func _people() -> Array:
	return [bruma, coral, foreman, rasgo, guardian]


# --- Alquitrán ---------------------------------------------------------------

func drag(p: Vector2) -> float:
	return 0.5 if puddles.any(func(q: Dictionary) -> bool: return _in(q, p)) else 1.0


func _in(q: Dictionary, p: Vector2) -> bool:
	var d: Vector2 = p - q.p
	return Vector2(d.x, d.y * 1.6).length() < 24.0


func throw_tar(from: Vector2, to: Vector2, seconds: float) -> void:
	var goal := to.clamp(arena.position + Vector2(20, 20), arena.end - Vector2(20, 14))
	globs.append({"a": from, "b": goal, "t": 0.0, "n": seconds})


## La barrera también sirve en el suelo: absorbe el charco que haya delante.
func dig(from: Vector2, dir: Vector2) -> void:
	for q in puddles:
		if _in(q, from + dir * 20.0) or _in(q, from):
			puddles.erase(q)
			sound("heart", 0.8, -8.0)
			fx.ring(q.p, 26, DesignTokens.AQUA_300)
			fx.burst(q.p, [DesignTokens.AQUA_300, Color.WHITE], 12, 80, 60)
			return
	var way := Vector2(signf(dir.x), 0) if absf(dir.x) > absf(dir.y) else Vector2(0, signf(dir.y))
	# Lo lleno se atiende antes que lo vacío.
	var spots: Array[Vector2i] = []
	for at: Vector2 in [from + way * 26.0, from + way * 12.0, from]:
		spots.append(Vector2i(at / 32.0))
	for c in spots:
		if litter.cells.has(c) and litter.cells[c].s == "hold":
			spots = [c]
			break
	for c in spots:
		var said := litter.dig(c)
		if said in ["cut", "absorb"]:
			sound("heart" if said == "absorb" else "step1", 0.8, -7.0)
			return
		elif said == "none":
			return
		elif said == "hot":
			hud.say("Ahí ya pasó el alquitrán. Ponla más adelante", 2.5)
			return
	sound("step2", 0.7, -8.0)


func lay_feed(many: int) -> void:
	var rows := [[33, 27, 34, 27, 35, 27, 36, 27], [33, 29, 34, 29, 35, 29, 36, 29, 37, 29], [33, 25, 34, 25, 35, 25, 36, 25, 37, 25]]
	var list: Array[Vector2i] = []
	var ends: Array[Vector2i] = []
	feed_from = []
	for i in many:
		for k in rows[i].size() / 2:
			list.append(Vector2i(rows[i][k * 2], rows[i][k * 2 + 1]))
		ends.append(list[-1])
		feed_from.append(Vector2i(rows[i][0], rows[i][1]))
	litter.lay(list, ends, 2.0)


func _tick_shots(dt: float) -> void:
	super(dt)
	for g in globs:
		g.t += dt
		if g.t >= g.n:
			sound("step2", 0.5, -8.0)
			fx.burst(g.b, goo, 9, 70, 50, 2)
			if hero.position.distance_to(g.b) < 24.0:
				hero.damage(1, g.b)
			if puddles.size() < 9:
				puddles.append({"p": g.b, "t": 11.0})
	globs = globs.filter(func(g: Dictionary) -> bool: return g.t < g.n)
	for q in puddles:
		q.t -= dt
		if burns and _in(q, hero.position) and hero.state == "free":
			q["burn"] = q.get("burn", 0.0) + dt
			if q.burn > 0.7:
				q.burn = 0.0
				hero.damage(1, q.p)
	puddles = puddles.filter(func(q: Dictionary) -> bool: return q.t > 0.0)
	for f in frogs:
		f.t += dt
		f.p += f.v * dt * (1.0 if fmod(f.t, 0.6) < 0.36 else 0.0)
	frogs = frogs.filter(func(f: Dictionary) -> bool: return f.t < 5.0)
	air.queue_redraw()


func _draw_under() -> void:
	for q in puddles:
		var k := minf(1.0, minf(q.t, 11.0 - q.t) * 4.0)
		under.draw_set_transform(q.p, 0.0, Vector2(1.0, 0.62) * k)
		_draw_puddle()
	under.draw_set_transform(Vector2.ZERO)
	super()


func _draw_puddle() -> void:
	under.draw_circle(Vector2.ZERO, 25.0, Color("#0c0912"))
	under.draw_circle(Vector2.ZERO, 22.0, Color("#2c2538"))
	for i in 4:
		under.draw_arc(Vector2.ZERO, 15.0, clock * 0.8 + i * 1.5, clock * 0.8 + i * 1.5 + 1.0, 8, [Color("#d2508c"), Color("#4fc0a8"), Color("#e6d25a"), Color("#8a5ad0")][i], 2.0)


func _draw_glob(p: Vector2, _k: float) -> void:
	air.draw_circle(p, 7.0, Color("#0c0912"))
	air.draw_circle(p - Vector2(1, 1), 5.0, Color("#413750"))
	air.draw_rect(Rect2((p - Vector2(3, 3)).round(), Vector2(3, 2)), Color("#e6d25a"))


func _draw_freed(f: Dictionary) -> void:
	var jump := fmod(f.t, 0.6) < 0.36
	var up := sin(fmod(f.t, 0.6) / 0.36 * PI) * 12.0 if jump else 0.0
	air.draw_texture_rect_region(frog_art, Rect2((f.p - Vector2(16, 26 + up)).round(), Vector2(32, 32)), Rect2(64 if jump else 0, 0, 32, 32), Color(1, 1, 1, minf(1.0, 5.0 - f.t)))


func _draw_air() -> void:
	for g in globs:
		var k: float = g.t / g.n
		air.draw_set_transform(g.b, 0.0, Vector2(1.0, 0.62))
		air.draw_arc(Vector2.ZERO, 24.0, 0, TAU, 24, DesignTokens.EMBER_300, 2.0)
		air.draw_set_transform(Vector2.ZERO)
		var p: Vector2 = g.a.lerp(g.b, k) - Vector2(0, sin(k * PI) * 60.0)
		_draw_glob(p, k)
	for f in frogs:
		_draw_freed(f)


## La rana queda limpia y se va hacia el agua.
func _freed(foe: LivingFoe) -> void:
	if foe.kind == "frog":
		frogs.append({"p": foe.position, "v": Vector2(randf_range(36, 60), randf_range(6, 26)), "t": 0.0})


func _group_down(group: String) -> void:
	if group == "meadow":
		_get_booms()
	elif group == "yard":
		reach(4)
		_story([{"who": "bruma", "text": "Esos barriles se cansaron de que los patearan. Yo también me enojaría."},
			{"who": "coral", "text": "El capataz está arriba, por la escalera. Él tiene la última llave."}])


# --- Historia ----------------------------------------------------------------

func _opening() -> void:
	cinema = true
	hero._go("talk")
	focus_point = Vector2(720, 860)
	camera.position = focus_point
	await _wait(1.8)
	focus_point = Vector2(500, 520)
	await _wait(1.4)
	focus_point = Vector2.INF
	hud.announce("Cuenca de Alquitrán", "El río baja negro y nadie pregunta por qué")
	await _wait(1.8)
	hero._go("free")
	cinema = false
	stage = "walk"


func _meet_bruma() -> void:
	stage = "meadow"
	coral.face = hero.position - coral.position
	await _story([
		{"who": "coral", "mood": "scared", "text": "¡Cuidado con las botas! Esto no es barro. Ojalá fuera barro."},
		{"who": "ilan", "text": "¿Vives aquí?"},
		{"who": "coral", "text": "Aquí trabajo. Soy Coral, limpio agua. O la limpiaba, cuando bajaba agua."},
		{"who": "bruma", "text": "¿Y cómo se limpia un río entero?", "options": [
			["Empezando por donde se ensucia.", {"who": "coral", "mood": "happy", "text": "¡Por fin alguien! Hay que cerrar la llave primero."}],
			["Con mucha gente.", {"who": "coral", "mood": "happy", "text": "Ya somos tres. Ayer era yo sola."}]]},
		{"who": "coral", "text": "Dejé mis barreras abajo, en el prado, y las ranas ya no me conocen. Están [color=#b8443f]cubiertas de brea[/color]. No les pegues de más."}])
	reach(1)
	hud.say("Baja por la escalera del sur, al prado de las ranas", 7.0)


func _get_booms() -> void:
	await _wait(0.8)
	await _story([
		{"who": "coral", "mood": "happy", "text": "¡Mira cómo brincan! Debajo de la brea seguían siendo ranas."},
		{"who": "coral", "text": "Y aquí están mis tres barreras. Llévalas tú, que yo ya no aguanto los brazos."},
		{"who": "bruma", "text": "El puente está tapado. El alquitrán sale a chorros."},
		{"who": "coral", "text": "Viene del Desagüe Viejo. La boca queda arriba, [color=#b8443f]al norte de donde nos vimos[/color]."}])
	reach(2)
	hud.announce("Barreras de Coral", "Contienen el alquitrán y lo absorben")
	hud.say("%s absorbe un charco. La cueva está arriba, al noroccidente" % GameOptions.key_label("eco"), 8.0)


func _meet_foreman() -> void:
	met = true
	foreman.face = hero.position - foreman.position
	talk.picks.clear()
	await _story([
		{"who": "capataz", "text": "Si cierran la refinería, yo aguanto. Los muchachos no. ¿A dónde los mando?"},
		{"who": "bruma", "text": "En Valdehoja hay terrazas caídas y bosque por sembrar. Manos es justo lo que falta.", "options": [
			["Ofrecerles trabajo en Valdehoja.", {"who": "capataz", "mood": "sad", "text": "¿Trabajo pagado y agua limpia? Deje que se lo diga a ellos. No me van a creer."}],
			["Ese no es mi problema.", {"who": "capataz", "text": "Eso mismo me dijo la Compañía cuando pregunté por el río."}]]},
		{"who": "capataz", "text": "Tome, la cierro yo mismo. Pero [color=#b8443f]lo que vive en el lago[/color] se alimentaba de esto. Se va a poner bravo."}])
	helped = talk.picks == [0]
	sound("door", 0.6)
	shake(6.0)
	reach(5)
	hud.say("Algo se mueve en el claro del sur", 6.0)


func _meet_rasgo() -> void:
	stage = "rasgo"
	rasgo.visible = true
	rasgo.modulate.a = 1.0
	rasgo.face = hero.position - rasgo.position
	hero.face = -rasgo.face
	var last := {"who": "rasgo", "text": "Ni el capataz les importó. Entonces no me digan que esto es por la gente."}
	if helped:
		last = {"who": "rasgo", "mood": "sad", "text": "El capataz dice que les ofrecieron trabajo. En once años nadie de la Compañía hizo eso."}
	await _story([
		{"who": "rasgo", "text": "Otra vez tú. ¿Sabes cuántos comen de esa refinería? Cuatrocientos doce. Yo los conté."},
		{"who": "coral", "text": "¿Y sabe cuántos se bañan en ese río?"},
		last])
	cinema = true
	hero._go("talk")
	focus = rasgo
	for goal: Vector2 in [Vector2(1216, 760), Vector2(1216, 700)]:
		while rasgo.position.distance_to(goal) > 2.0:
			var next := rasgo.position.move_toward(goal, 1.6)
			rasgo.travel(next - rasgo.position, 1.0 / 60.0)
			rasgo.position = next
			if goal.y < 720.0:
				rasgo.modulate.a = maxf(0.0, rasgo.modulate.a - 0.03)
			await _step()
	rasgo.visible = false
	focus = null
	stage = "meadow"
	reach(6)
	_meet_boss()


func _meet_boss() -> void:
	stage = "boss"
	cinema = true
	hero._go("talk")
	focus = boss
	_play_music("music_boss")
	hero.position.x = minf(hero.position.x, boss_home.x - 100.0) if hero.position.distance_to(boss_home) < 90.0 else hero.position.x
	boss._go("under")
	boss.visible = true
	for i in 70:
		if i % 10 == 0:
			sound("slam", 0.5 + i * 0.004, -14.0)
			shake(1.5 + i * 0.05)
		fx.burst(boss.position + Vector2(randf_range(-44, 44), randf_range(-12, 12)), [Color("#2c2538"), Color("#61557a"), Color("#4fc0a8")], 2, 60, 110, 3)
		boss.clock = 0.0
		await _step()
	boss._go("rise")
	sound("roar", 0.8, -4.0)
	shake(9.0)
	fx.ring(boss.position, 120, Color("#9c92b8"), 0.7)
	fx.burst(boss.position - Vector2(0, 40), [Color("#2c2538"), Color("#61557a"), Color("#d2508c"), Color("#4fc0a8"), Color("#e6d25a")], 56, 230, 170, 3)
	hud.announce("Devorador de Petróleo", "Se tragó lo que nadie quiso recoger")
	await _wait(2.0)
	focus = null
	cinema = false
	hero._go("free")
	boss.tired = false
	boss._go("stalk")


func boss_down() -> void:
	puddles.clear()
	globs.clear()
	litter.cells.clear()
	await super()
	foreman.position = Vector2(35.0, 15.0) * tile


func _triggers() -> void:
	if cinema:
		return
	cave.doors()
	if stage == "walk" and hero.position.distance_to(coral.position) < 80.0:
		_meet_bruma()
	elif stage == "meadow" and mark == 4 and hero.position.distance_to(foreman.position) < 44.0:
		_meet_foreman()
	elif stage == "meadow" and mark >= 5 and arena.grow(-20).has_point(hero.position):
		if mark < 6:
			_meet_rasgo()
		else:
			_meet_boss()
	elif hero.position.x < 14.0 and hero.velocity.x < -10.0 and stage != "boss" and not cave.inside(hero.position):
		_cross("res://scenes/living_forest.tscn")
	elif mark >= 7 and hero.position.y > 1130.0 and hero.velocity.y > 10.0 and not cave.inside(hero.position):
		_cross("res://scenes/living_coast.tscn")


func _back_door() -> Vector2:
	return Vector2(1180, 1096) if came == "coast" else spawn


func _refuge() -> Vector2:
	if hero.position.y > 740.0:
		return Vector2(12.9, 24.4) * tile
	return Vector2(34.0, 12.0) * tile if hero.position.x > 860.0 else Vector2(12.9, 16.0) * tile


func fallen() -> void:
	puddles.clear()
	globs.clear()
	await super()


func restore(d: Dictionary) -> void:
	mark = d.mark
	helped = d.helped
	met = d.met
	hero.max_hearts = d.max_hearts
	hero.hearts = hero.max_hearts
	if mark >= 2:
		_clear("meadow", "")
	if mark >= 3:
		_clear("", "gate_b")
	if mark >= 4:
		_clear("yard", "")
	cave.restore(mark >= 3, true)
	hero.position = [spawn, Vector2(9.0, 15.6), Vector2(12.9, 24.6), Vector2(4.6, 9.6), Vector2(34.0, 11.4), Vector2(36.0, 4.2), Vector2(37.8, 19.6), Vector2(36.0, 28.4)][mark] * (1.0 if mark == 0 else 32.0)
	bruma.position = hero.position + Vector2(-22, 2)
	coral.position = hero.position + Vector2(20, 4)
	trail.clear()
	steps.clear()
	stage = "free" if mark == 7 else "meadow"
	if mark == 7:
		_plant_guardian()
		heal_radius = 2300.0
		health = 1.0
		foreman.position = Vector2(35.0, 15.0) * tile
	cinema = false
	focus_point = Vector2.INF
	hero.face = Vector2.DOWN
	hero._go("free")
	_place_camera()
	hud.say(["", "Baja por la escalera del sur, al prado de las ranas", "La boca del desagüe está arriba, al noroccidente", "El puente del sur quedó libre", "El capataz está arriba, por la escalera", "Algo se mueve en el claro del sur", "Algo se mueve en el claro del sur", "La Cuenca corre"][mark], 6.0)


func travel(to: Vector2, way: Vector2) -> void:
	await super(to, way)
	coral.position = to - way * 2.0 + Vector2(20, 0)
	steps.clear()


# --- Compañía ----------------------------------------------------------------

func _tick_friends(dt: float) -> void:
	guardian.region_rect.position.x = guardian_size.x * (int(clock * 6.0) % 8)
	for f in fires:
		f.n.region_rect.position.x = 48.0 * (int(clock * 12.0 + f.n.position.y) % 8)
	if rasgo.visible and stage == "rasgo" and talk.visible:
		rasgo.travel(Vector2.ZERO, dt)
	foreman.travel(Vector2.ZERO, dt)
	if stage == "boss" and boss.state != "sleep":
		_bruma_in_fight(dt)
		_coral_in_fight(dt)
		return
	_follow(bruma, hero.position, trail, 9, dt)
	if stage in ["intro", "walk"]:
		coral.travel(Vector2.ZERO, dt)
		coral.face = hero.position - coral.position
	else:
		_follow(coral, bruma.position, steps, 9, dt)


## Pisa donde pisó quien va delante, así nunca atraviesa un muro.
func _follow(who: LivingCast, ahead: Vector2, path: Array[Vector2], gap: int, dt: float) -> void:
	if path.is_empty() or path[-1].distance_to(ahead) > 4.0:
		path.append(ahead)
	if path.size() <= gap or who.position.distance_to(ahead) < 24.0:
		who.travel(Vector2.ZERO, dt)
		return
	var from := who.position
	who.position = from.move_toward(path[0], 2.0 + maxf(0.0, path.size() - gap - 5.0) * 0.2)
	if who.position.distance_to(path[0]) < 3.0:
		path.pop_front()
	if on_ladder(who.position):
		who.beat += (who.position - from).length() / 7.0
		who.pose("climb", int(who.beat) % 6)
	else:
		who.travel(who.position - from, dt)


## Coral espera del otro lado de Bruma. Entre los dos queda libre la cara del Devorador.
func _coral_in_fight(dt: float) -> void:
	var side := -signf(bruma.position.x - boss.position.x)
	var goal := (boss.position + Vector2(side * cover.y, 44.0)).clamp(arena.position + Vector2(16, 40), arena.end - Vector2(16, 12))
	var d := goal - coral.position
	if covers(coral.position):
		d = Vector2(side * 60.0, 0)
	var step := Vector2.ZERO
	if d.length() > 10.0:
		step = slide(coral.position, d.limit_length(clampf(d.length() * 0.06, 1.2, 3.4))) - coral.position
	coral.position += step
	coral.travel(step, dt)
	if step == Vector2.ZERO:
		coral.face = boss.position - coral.position
