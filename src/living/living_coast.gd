class_name LivingCoast
extends LivingBasin
## Costa Quebrada. Hereda de la Cuenca la compañía en fila y lo que se tira al suelo, que aquí son redes.
## Marcas: 1 Nix, 2 gancho, 3 bodega, 4 patio de la prensa, 5 prensa y placa, 6 Rasgo, 7 mar sano.

var nix := LivingCast.new()
var twin := LivingCast.new()
var kid := LivingCast.new()
var tracks: Array[Vector2] = []
var chatted := 0  ## 1 hablaron con la playa sucia, 2 con la playa sana.
var crab_art: Texture2D = load("res://assets/world/living/crab.png")
var turtle_art: Texture2D = load("res://assets/world/living/turtle.png")
var pieces: Texture2D = load("res://assets/world/living/sort_items.png")


func _init() -> void:
	region = "coast"
	data_path = "res://data/world/living_coast.json"
	arena = Rect2(280, 626, 350, 280)
	boss_home = Vector2(470, 780)
	ground_art = "coast"
	gate_art = "bale_gate"
	fall_sick = "fall"
	ambient_file = "amb_sea"
	tool_mark = 2
	tool_texture = load("res://assets/world/living/hook.png")
	guardian_art = "reef_guardian"
	guardian_name = "Guardián del Arrecife"
	guardian_size = Vector2(240, 226)
	guardian_foot = Vector2(120, 188)
	guardian_bust = Rect2(86, 40, 68, 66)
	cover = Vector2(74, 126)
	spawn = Vector2(1280, 40)
	cave = LivingHold.new()
	litter = LivingSort.new()
	burns = false
	goo = [Color("#4484d0"), Color("#d84a40"), Color("#ecebf0")]
	lines_down = [{"who": "nix", "text": "Se quedó sin plástico y no se cayó. [wave amp=14 freq=6]Hay algo debajo.[/wave]"}]
	lines_after = [
		{"who": "guardian", "text": "Me echaron encima todo lo que les sobraba. Ya no me acordaba de que yo era arrecife."},
		{"who": "coral", "mood": "happy", "text": "¡Mira, tortugas! ¡Tres! ¡No, cuatro!"},
		{"who": "nix", "text": "Coral. Debajo de todo tenía coral. Eso sí no lo pude haber armado yo."}]
	farewell = ["La Costa brilla", "Las tortugas encontraron el camino", "El camino sigue a la Llanura Marchita, que todavía se está construyendo"]


func _build_actors() -> void:
	hero.world = self
	hero.position = spawn
	hero.face = Vector2.DOWN
	things.add_child(hero)
	var lamp := PointLight2D.new()
	lamp.texture = glow_texture
	lamp.color = Color(1.0, 0.86, 0.66)
	lamp.energy = 0.55
	lamp.texture_scale = 1.5
	lamp.position.y = -18
	hero.add_child(lamp)
	for q: Array in [[bruma, "bruma", spawn + Vector2(-8, -22)], [coral, "coral", spawn + Vector2(8, -34)], [nix, "nix", Vector2(37.4, 13.4) * tile],
			[twin, "gemela", Vector2(40.3, 27.5) * tile], [kid, "nino_costa", Vector2(41.7, 28.1) * tile], [rasgo, "rasgo", Vector2(540, 706)]]:
		q[0].setup(q[1])
		q[0].position = q[2]
		things.add_child(q[0])
	for who in [twin, kid]:
		solids.append(Vector3(who.position.x, who.position.y - 3, 7))
	rasgo.visible = false
	boss = LivingGolem.new()
	boss.world = self
	boss.position = boss_home
	boss.visible = false
	things.add_child(boss)
	for at: Array in [[30.4, 26.6, "crab"], [35.4, 27.0, "crab"], [33.2, 28.4, "bag"]]:
		_foe(Vector2(at[0], at[1]) * tile, at[2], "meadow")
	for at: Vector2 in [Vector2(8.4, 11.8), Vector2(14.0, 12.0)]:
		_foe(at * tile, "bag", "yard")
	_worker(Vector2(11.6, 12.0) * tile, "vigilante", "hook", "El vigilante suelta el gancho y corre")
	for y in 3:
		_fire(Vector2(26.4, 12.35 + y * 0.72) * tile, "gate_b")
	air.z_index = 4
	air.draw.connect(_draw_air)
	add_child(air)


func actor(who: String) -> Node2D:
	return {"nix": nix, "gemela": twin, "nino_costa": kid}.get(who, super(who))


func _people() -> Array:
	return [bruma, coral, nix, twin, kid, rasgo, guardian]


# --- Gancho y redes ------------------------------------------------------------

func dig(from: Vector2, dir: Vector2) -> void:
	var said := (litter as LivingSort).hook(from, dir)
	if said == "hook":
		sound("swing2", 1.3, -8.0)
		return
	elif said == "side":
		hud.say("Mira hacia arriba o hacia abajo para cambiarla de carril", 2.5)
		return
	for q in puddles:
		if _in(q, from + dir * 20.0) or _in(q, from):
			puddles.erase(q)
			sound("cut", 1.0, -8.0)
			fx.burst(q.p, [Color("#4f7c84"), Color.WHITE], 12, 80, 60)
			return
	sound("step2", 0.7, -8.0)


func lay_feed(many: int) -> void:
	var spots := [Vector2(608, 700), Vector2(330, 700), Vector2(600, 822)]
	(litter as LivingSort).load_bales(spots.slice(0, many))
	feed_from = [Vector2i.ZERO]


func _draw_puddle() -> void:
	under.draw_circle(Vector2.ZERO, 25.0, Color("#241c2c", 0.45))
	for i in range(-3, 4):
		var h := sqrt(maxf(0.0, 24.0 * 24.0 - i * i * 49.0))
		under.draw_line(Vector2(i * 7, -h), Vector2(i * 7 + 3, h), Color("#6c9ca0"), 1.5)
		under.draw_line(Vector2(-h, i * 7), Vector2(h, i * 7 + 3), Color("#6c9ca0"), 1.5)
	under.draw_arc(Vector2.ZERO, 24.0, 0, TAU, 24, Color("#a8c8c4"), 2.0)
	for i in 3:
		under.draw_circle(Vector2.RIGHT.rotated(i * 2.1) * 22.0, 4.0, Color("#e8642c"))


func _draw_glob(p: Vector2, k: float) -> void:
	air.draw_set_transform(p, k * TAU, Vector2.ONE)
	air.draw_texture_rect_region(pieces, Rect2(-16, -20, 32, 32), Rect2(96, 0, 32, 32))
	air.draw_set_transform(Vector2.ZERO)


func _freed(foe: LivingFoe) -> void:
	if foe.kind == "crab":
		frogs.append({"p": foe.position, "v": Vector2(-24, 16), "t": 0.0, "a": crab_art})
	elif foe.kind == "bag":
		frogs.append({"p": foe.position, "v": Vector2(20, 26), "t": 0.0, "a": turtle_art})


func _draw_freed(f: Dictionary) -> void:
	air.draw_texture_rect_region(f.a, Rect2((f.p - Vector2(16, 26)).round(), Vector2(32, 32)), Rect2(int(f.t * 8.0) % 4 * 32, 0, 32, 32), Color(1, 1, 1, clampf(5.0 - f.t, 0.0, 1.0)))


func _group_down(group: String) -> void:
	if group == "meadow":
		_get_hook()
	elif group == "yard":
		reach(4)
		_story([{"who": "nix", "text": "Esa es la prensa. Todo lo que hay en la playa salió de ahí. Ven, mírala de cerca."}])


# --- Historia --------------------------------------------------------------------

func _opening() -> void:
	cinema = true
	hero._go("talk")
	focus_point = Vector2(480, 940)
	camera.position = focus_point
	await _wait(2.0)
	focus_point = Vector2(1100, 880)
	await _wait(1.8)
	focus_point = Vector2.INF
	hud.announce("Costa Quebrada", "El mar devuelve todo lo que le tiran")
	await _wait(2.0)
	hero._go("free")
	cinema = false
	stage = "walk"


func _meet_bruma() -> void:
	stage = "meadow"
	nix.face = hero.position - nix.position
	await _story([
		{"who": "nix", "text": "Quieto. Estás pisando mi motor."},
		{"who": "ilan", "text": "Perdón. Pensé que era basura."},
		{"who": "nix", "text": "Es las dos cosas. Soy Nix. Aquí todo sirve hasta que lo revuelves con lo demás."},
		{"who": "coral", "text": "Nosotros venimos bajando por el río. Arriba ya está limpio.", "options": [
			["Queremos que llegue limpio al mar.", {"who": "nix", "text": "Entonces llegaron al sitio peor. Bien. Por algo se empieza."}],
			["¿Todo esto sale de la Compañía?", {"who": "nix", "text": "De la Compañía y de cada casa de aquí para arriba. También de la mía."}]]},
		{"who": "nix", "text": "Los cangrejos de la playa se llevaron mi gancho. Usan baldes de casa porque [color=#b8443f]ya no encuentran conchas[/color]."}])
	reach(1)
	hud.say("Baja a la playa por la escalera del sur", 7.0)


func _get_hook() -> void:
	await _wait(0.8)
	await _story([
		{"who": "coral", "mood": "happy", "text": "¡Había una tortuga adentro de la bolsa! ¡Va para el agua!"},
		{"who": "nix", "text": "Y mi gancho. Llévalo tú, que yo cargo lo demás."},
		{"who": "bruma", "text": "El puente está tapado con fardos. Por ahí no pasa nadie."},
		{"who": "nix", "text": "En mi bodega hay con qué abrirlo. Es la cueva de arriba, [color=#b8443f]al norte del camino[/color]. Te enseño a separar."}])
	reach(2)
	hud.announce("Gancho de Nix", "Cambia las cosas de carril y suelta las redes")
	hud.say("La bodega está arriba, al norte del camino", 8.0)


func _meet_press() -> void:
	met = true
	talk.picks.clear()
	await _story([
		{"who": "nix", "text": "La prensa todavía funciona. Puedo ajustarla para que coma basura y saque piezas útiles."},
		{"who": "bruma", "text": "O la tiramos al mar de una vez, que bastante daño hizo.", "options": [
			["Reconvertirla con Nix.", {"who": "nix", "mood": "happy", "text": "Dale media vuelta a esa llave. Eso. Ahora trabaja para la playa."}],
			["Destruirla.", {"who": "nix", "mood": "sad", "text": "Listo. Chatarra, otra vez."}]]}])
	helped = talk.picks == [0]
	cinema = true
	sound("door" if helped else "slam", 0.6)
	shake(4.0 if helped else 9.0)
	if not helped:
		_break_press()
		fx.burst(Vector2(290, 290), [Color("#53505f"), Color("#a09aa8"), DesignTokens.EMBER_300], 40, 200, 140, 3)
	await _wait(0.9)
	await _story([
		{"who": "nix", "text": "Espera, hay una placa detrás. «Expedición Siete, Compañía Áurea.» Trae nombres grabados."},
		{"who": "ilan", "mood": "sad", "text": "Esos nombres son los de mis padres."},
		{"who": "bruma", "mood": "scared", "text": "Ilan. Allá abajo, en la playa. [wave amp=14 freq=7]Los fardos se están moviendo.[/wave]"}])
	reach(5)
	hud.say("Algo se arma en la playa del occidente", 6.0)


## Sin prensa queda el montón de hierro. Al sanar la Costa, ese montón también se vuelve jardín.
func _break_press() -> void:
	for n in things.get_children():
		if n is Sprite2D and n.material == prop_mats.get("press"):
			n.texture = load(ART + "heap_sick.png")
			n.offset = Vector2(-n.texture.get_width() / 2, -n.texture.get_height())
			n.material = prop_mats["heap"]


func _meet_rasgo() -> void:
	stage = "rasgo"
	rasgo.visible = true
	rasgo.modulate.a = 1.0
	rasgo.face = hero.position - rasgo.position
	hero.face = -rasgo.face
	var first := {"who": "rasgo", "text": "Dejé un herido en el bosque. Pasaste a su lado. Eso también lo cuento."}
	if LivingSave.region("forest").helped:
		first = {"who": "rasgo", "text": "El soldado que dejé en el bosque volvió hablando de ti. No entendí qué ganabas."}
	await _story([first,
		{"who": "rasgo", "text": "Esa planta da envases baratos a medio continente. Si la rompes, mañana abren otra peor."},
		{"who": "nix", "text": "O la arreglamos. Eso también se puede." if helped else "Ya está rota. Que vengan a abrir la otra."}])
	cinema = true
	hero._go("talk")
	focus = rasgo
	for goal: Vector2 in [Vector2(448, 634), Vector2(448, 560)]:
		while rasgo.position.distance_to(goal) > 2.0:
			var next := rasgo.position.move_toward(goal, 1.8)
			rasgo.travel(next - rasgo.position, 1.0 / 60.0)
			rasgo.position = next
			if goal.y < 600.0:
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
	if hero.position.distance_to(boss_home) < 80.0:
		hero.position = boss_home + Vector2(0, -96)
	# Los fardos ruedan de toda la playa y se apilan antes de que se levante.
	for i in 80:
		var a := randf() * TAU
		var from := boss.position + Vector2(cos(a), sin(a) * 0.7) * 130.0
		fx.drift(from, [Color("#4484d0"), Color("#d84a40"), Color("#ecb830"), Color.WHITE].pick_random(), (boss.position - from) * 1.2, 0.8, 4, 0.0)
		if i % 12 == 0:
			sound("slam", 1.4 - i * 0.008, -14.0)
			shake(1.0 + i * 0.05)
		await _step()
	boss.visible = true
	boss._go("sleep")
	boss.squash = Vector2(1.3, 0.5)
	sound("roar", 0.6, -4.0)
	shake(9.0)
	fx.ring(boss.position, 120, Color("#ecb830"), 0.7)
	fx.burst(boss.position - Vector2(0, 40), [Color("#4484d0"), Color("#d84a40"), Color("#ecb830"), Color.WHITE], 56, 230, 170, 3)
	hud.announce("Gólem de Plástico", "Todo lo mezclado, junto")
	await _wait(2.0)
	focus = null
	cinema = false
	hero._go("free")
	boss.tired = false
	boss._go("stalk")


func boss_down() -> void:
	(litter as LivingSort).items.clear()
	await super()
	_let_turtles_go()


## Cuatro tortugas cruzan la playa cada tanto, como contó Coral.
func _let_turtles_go() -> void:
	while is_inside_tree() and mark >= 7:
		for i in 4:
			frogs.append({"p": boss_home + Vector2(-70 + i * 44, 34 + (i % 2) * 16), "v": Vector2(-6, 22), "t": -0.6 * i, "a": turtle_art})
		await _wait(9.0)


func _chat() -> void:
	var clean := mark >= 7
	chatted = 2 if clean else 1
	twin.face = hero.position - twin.position
	kid.face = hero.position - kid.position
	if clean:
		await _story([
			{"who": "gemela", "text": "Hoy saqué once peces y una sola botella. Le voy a escribir a mi hermana para que vuelva."},
			{"who": "nino_costa", "mood": "happy", "text": "¡Encontré una concha! ¿Ves? Suena. Las tapas se las di a Nix."}])
	else:
		await _story([
			{"who": "gemela", "text": "Mi hermana se fue a Valdehoja. Yo me quedé a sacar redes, y saco más bolsas que peces."},
			{"who": "nino_costa", "text": "Yo colecciono tapas. Tengo de siete colores. Conchas no he visto ninguna."}])


func _triggers() -> void:
	if cinema:
		return
	cave.doors()
	if stage == "walk" and hero.position.distance_to(nix.position) < 84.0:
		_meet_bruma()
	elif mark >= 2 and stage in ["meadow", "free"] and hud.title_time <= 0.0 and chatted < (2 if mark >= 7 else 1) and hero.position.distance_to(twin.position) < 52.0:
		_chat()
	elif stage == "meadow" and mark == 4 and hero.position.distance_to(Vector2(318, 350)) < 52.0:
		_meet_press()
	elif stage == "meadow" and mark >= 5 and arena.grow(-20).has_point(hero.position):
		if mark < 6:
			_meet_rasgo()
		else:
			_meet_boss()
	elif hero.position.y < 14.0 and hero.velocity.y < -10.0:
		_cross("res://scenes/living_basin.tscn")


func _back_door() -> Vector2:
	return spawn


func _refuge() -> Vector2:
	if hero.position.y > 700.0 and hero.position.x > 800.0:
		return Vector2(34.0, 23.8) * tile
	return Vector2(17.0, 13.0) * tile if hero.position.x < 700.0 else Vector2(38.0, 14.0) * tile


func fallen() -> void:
	(litter as LivingSort).items.clear()
	(litter as LivingSort).queue.clear()
	(boss as LivingGolem).wave_at = -1.0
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
	if mark >= 5 and not helped:
		_break_press()
	cave.restore(mark >= 3, true)
	hero.position = [spawn, Vector2(38.0, 14.6), Vector2(33.9, 24.0), Vector2(31.5, 10.0), Vector2(17.0, 13.0), Vector2(13.6, 14.6), Vector2(13.9, 19.3), Vector2(18.0, 26.4)][mark] * (1.0 if mark == 0 else 32.0)
	bruma.position = hero.position + Vector2(-20, 2)
	coral.position = hero.position + Vector2(18, 4)
	nix.position = hero.position + Vector2(2, -14)
	trail.clear()
	steps.clear()
	tracks.clear()
	stage = "free" if mark == 7 else "meadow"
	if mark == 7:
		_plant_guardian()
		heal_radius = 2300.0
		health = 1.0
		_let_turtles_go()
	cinema = false
	focus_point = Vector2.INF
	hero.face = Vector2.DOWN
	hero._go("free")
	_place_camera()
	hud.say(["", "Baja a la playa por la escalera del sur", "La bodega está arriba, al norte del camino", "El puente del río quedó libre", "La prensa está al occidente", "Algo se arma en la playa del occidente", "Algo se arma en la playa del occidente", "La Costa brilla"][mark], 6.0)


func travel(to: Vector2, way: Vector2) -> void:
	await super(to, way)
	nix.position = to - way * 2.0 + Vector2(0, -8)
	tracks.clear()


# --- Compañía ----------------------------------------------------------------------

func _tick_friends(dt: float) -> void:
	guardian.region_rect.position.x = guardian_size.x * (int(clock * 5.0) % 8)
	for f in fires:
		f.n.region_rect.position.x = 48.0 * (int(clock * 5.0 + f.n.position.y) % 8)
	if rasgo.visible and stage == "rasgo" and talk.visible:
		rasgo.travel(Vector2.ZERO, dt)
	for who in [twin, kid]:
		who.travel(Vector2.ZERO, dt)
	if stage == "boss" and boss.state != "sleep":
		_bruma_in_fight(dt)
		_coral_in_fight(dt)
		_nix_in_fight(dt)
		return
	_follow(bruma, hero.position, trail, 9, dt)
	_follow(coral, bruma.position, steps, 9, dt)
	if stage in ["intro", "walk"]:
		nix.travel(Vector2.ZERO, dt)
		nix.face = hero.position - nix.position
	else:
		_follow(nix, coral.position, tracks, 9, dt)


## Nix mira desde la orilla de la pelea que esté más lejos del Gólem.
func _nix_in_fight(dt: float) -> void:
	var goal := arena.position + Vector2(24, 46)
	if boss.position.distance_to(goal) < 130.0:
		goal = arena.position + Vector2(arena.size.x - 24, 60)
	var d := goal - nix.position
	var step := Vector2.ZERO
	if d.length() > 10.0:
		step = slide(nix.position, d.limit_length(clampf(d.length() * 0.06, 1.2, 3.2))) - nix.position
	nix.position += step
	nix.travel(step, dt)
	if step.length() < 0.2:
		nix.face = boss.position - nix.position
