class_name LivingPlain
extends LivingBasin
## Llanura Marchita. Hereda de la Cuenca la compañía en fila y lo que se tira al suelo, que aquí es rastrojo.
## Marcas: 1 Suri, 2 semillas, 3 parcelas rotadas, 4 patio del silo, 5 libro de compras, 6 Rasgo, 7 llanura sana.

var nix := LivingCast.new()
var suri := LivingCast.new()
var farmer := LivingCast.new()
var kid := LivingCast.new()
var said := {}  ## Con quién ya se habló, y en qué estado de la Llanura.
var moth_art: Texture2D = load("res://assets/world/living/moth.png")
var armadillo_art: Texture2D = load("res://assets/world/living/armadillo.png")
var crops: Texture2D = load("res://assets/world/living/crops.png")


func _init() -> void:
	region = "plain"
	data_path = "res://data/world/living_plain.json"
	arena = Rect2(1040, 392, 352, 288)
	boss_home = Vector2(1216, 540)
	ground_art = "plain"
	gate_art = "husk_gate"
	gate_light = Color(0.30, 0.25, 0.16)  # El rastrojo no alumbra, solo se distingue del suelo.
	fall_sick = "fall"
	ambient_file = "amb_wind"
	wet = false
	tool_mark = 2
	tool_texture = load("res://assets/world/living/seeds.png")
	guardian_art = "milpa_guardian"
	guardian_name = "Guardián de la Milpa"
	guardian_size = Vector2(240, 226)
	guardian_foot = Vector2(120, 188)
	guardian_bust = Rect2(86, 26, 68, 66)
	cover = Vector2(70, 122)
	spawn = Vector2(40, 500)
	big_heart = Vector2(282, 128)
	big_word = "Lo guardaba el pozo de los Rasgo"
	cave = LivingCellar.new()
	litter = LivingBeds.new()
	burns = false
	goo = [Color("#86643f"), Color("#d6b674"), Color("#f6e2a8")]
	lines_down = [{"who": "suri", "text": "Se le abrió el pecho. Ahí está [wave amp=14 freq=6]la primera semilla[/wave]. No la rompas, Ilan. Hay que sembrarla."}]
	lines_after = [
		{"who": "guardian", "text": "Me pidieron que fuera uno solo. Yo era tres que se cuidaban."},
		{"who": "coral", "mood": "happy", "text": "¡La quebrada! ¡Está bajando agua por la quebrada!"},
		{"who": "suri", "mood": "happy", "text": "Huele a lluvia. En este campo nadie decía eso desde que yo era niña."}]
	farewell = ["La Llanura florece", "La quebrada volvió a bajar", "El camino del sur sube a la Cumbre Menguante"]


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
	for q: Array in [[bruma, "bruma", spawn + Vector2(-16, -16)], [coral, "coral", spawn + Vector2(-20, 10)], [nix, "nix", spawn + Vector2(-26, -4)],
			[suri, "suri", Vector2(11.9, 19.2) * tile], [farmer, "campesina", Vector2(22.6, 18.9) * tile], [kid, "nina_llanura", Vector2(29.0, 20.0) * tile], [rasgo, "rasgo", Vector2(1268, 462)]]:
		q[0].setup(q[1])
		q[0].position = q[2]
		things.add_child(q[0])
	for f in falls:
		f.visible = false
	for who in [farmer, kid]:
		solids.append(Vector3(who.position.x, who.position.y - 3, 7))
	rasgo.visible = false
	boss = LivingSpecter.new()
	boss.world = self
	boss.position = boss_home
	boss.visible = false
	things.add_child(boss)
	for at: Array in [[5.4, 21.4, "worm"], [9.4, 23.0, "worm"], [6.6, 24.6, "sack"]]:
		_foe(Vector2(at[0], at[1]) * tile, at[2], "meadow")
	for at: Array in [[24.6, 14.2, "worm"], [26.4, 8.8, "sack"]]:
		_foe(Vector2(at[0], at[1]) * tile, at[2], "yard")
	_worker(Vector2(41.6, 8.8) * tile, "fumigador", "wrench", "El fumigador suelta la llave y corre")
	for y in 3:
		_fire(Vector2(15.6, 17.4 + y * 0.72) * tile, "gate_b")
	air.z_index = 4
	air.draw.connect(_draw_air)
	add_child(air)


func actor(who: String) -> Node2D:
	return {"nix": nix, "suri": suri, "campesina": farmer, "nina_llanura": kid}.get(who, super(who))


func _people() -> Array:
	return [bruma, coral, nix, suri, farmer, kid, rasgo, guardian]


# --- Semillas ------------------------------------------------------------------

func dig(from: Vector2, dir: Vector2) -> void:
	var beds := litter as LivingBeds
	if beds.break_row(from + dir * 16.0) or beds.break_row(from):
		return
	if beds.going:
		var i := beds.bed_at(from)
		if i == beds.fixed and i >= 0:
			hud.say("Esa ya estaba sembrada cuando llegamos", 2.0)
			return
		elif i >= 0:
			beds.plant(i)
			sound("step2" if beds.repeats(i) else "heart", 0.9 + beds.now[i] * 0.12, -9.0)
			fx.burst(LivingBeds.spot(i) + LivingBeds.FACE, [Color("#8e6444"), Color("#5a3828")], 8, 60, 50)
			return
	for q in puddles:
		if _in(q, from + dir * 20.0) or _in(q, from):
			puddles.erase(q)
			sound("cut", 0.9, -8.0)
			fx.burst(q.p, [Color("#d6b674"), Color("#5cae48"), Color.WHITE], 12, 80, 60)
			return
	sound("step2", 0.7, -8.0)


func lay_feed(many: int) -> void:
	(litter as LivingBeds).load_rows([Vector2(1326, 640), Vector2(1088, 572), Vector2(1336, 456)].slice(0, many))
	feed_from = [Vector2i.ZERO]


## Rastrojo de una sola mata: enreda los pies hasta que se le siembra algo encima.
func _draw_puddle() -> void:
	under.draw_circle(Vector2.ZERO, 25.0, Color("#26170f", 0.8))
	under.draw_circle(Vector2.ZERO, 22.0, Color("#4e3320"))
	for i in 11:
		var a := i * TAU / 11.0 + (i % 3) * 0.2
		var from := Vector2.RIGHT.rotated(a) * (5.0 + i % 4 * 3.0)
		var to := from + Vector2.RIGHT.rotated(a + 0.9) * 15.0
		under.draw_line(from, to, Color("#22141a"), 5.0)
		under.draw_line(from, to, [Color("#86643f"), Color("#b08c54"), Color("#d6b674")][i % 3], 3.0)


func _draw_glob(p: Vector2, k: float) -> void:
	air.draw_set_transform(p, k * TAU * 1.5, Vector2.ONE)
	air.draw_texture_rect_region(crops, Rect2(-12, -13, 24, 24), Rect2(0, 0, 24, 24), Color("#e8d6ac"))
	air.draw_set_transform(Vector2.ZERO)


func _freed(foe: LivingFoe) -> void:
	if foe.kind == "worm":
		frogs.append({"p": foe.position, "v": Vector2(randf_range(14, 34), -34), "t": 0.0, "a": moth_art})
	elif foe.kind == "sack":
		frogs.append({"p": foe.position, "v": Vector2(56, 18), "t": 0.0, "a": armadillo_art})


func _draw_freed(f: Dictionary) -> void:
	air.draw_texture_rect_region(f.a, Rect2((f.p - Vector2(16, 26)).round(), Vector2(32, 32)), Rect2(int(f.t * 9.0) % 4 * 32, 0, 32, 32), Color(1, 1, 1, clampf(5.0 - f.t, 0.0, 1.0)))


func _group_down(group: String) -> void:
	if group == "meadow":
		_beds_free()
	elif group == "yard":
		reach(4)
		_story([{"who": "suri", "text": "El silo está lleno hasta arriba y en el pueblo nadie tiene qué sembrar. Vamos a verlo de cerca."}])
		hud.say("El silo está al nororiente", 6.0)


# --- Historia --------------------------------------------------------------------

func _opening() -> void:
	cinema = true
	hero._go("talk")
	focus_point = Vector2(1180, 260)
	camera.position = focus_point
	await _wait(2.0)
	focus_point = Vector2(560, 560)
	await _wait(1.8)
	focus_point = Vector2.INF
	hud.announce("Llanura Marchita", "La misma mata, mil veces")
	await _wait(2.0)
	hero._go("free")
	cinema = false
	stage = "walk"


func _meet_bruma() -> void:
	stage = "meadow"
	suri.face = hero.position - suri.position
	await _story([
		{"who": "suri", "text": "No corten esas matas. Son las únicas raíces que sujetan el suelo."},
		{"who": "ilan", "text": "¿Esto era maíz?"},
		{"who": "suri", "text": "Maíz, y maíz, y más maíz. Treinta años sin descansar. Soy Suri. Mi familia vendió la última cosecha."},
		{"who": "nix", "text": "Una sola pieza repetida mil veces. Se daña una y se dañan todas."},
		{"who": "suri", "text": "¿Ustedes vienen a comprar o a sembrar?", "options": [
			["A sembrar, si nos enseñas.", {"who": "suri", "mood": "happy", "text": "Eso no me lo decían desde que vivía mi abuelo."}],
			["A saber qué pasó aquí.", {"who": "suri", "text": "Pregúntenle a la tierra. Contesta despacio, pero contesta."}]]},
		{"who": "suri", "text": "Junto a la entrada quedan nueve parcelas vivas. Pero se les metió [color=#b8443f]el cogollero[/color], y ese bulto que rueda tampoco ayuda."}])
	reach(1)
	hud.say("Las parcelas están al sur de la entrada", 7.0)


func _beds_free() -> void:
	await _wait(0.8)
	await _story([
		{"who": "coral", "mood": "happy", "text": "¡Era un armadillo! ¡Estaba enredado en un bulto de abono!"},
		{"who": "suri", "text": "No odien al cogollero. Come maíz porque no le dejaron nada más."},
		{"who": "suri", "text": "Para sembrar hace falta semilla de la buena. Está en la bodega de mi abuelo, [color=#b8443f]al norte de la entrada[/color], bajo la loma."}])
	hud.say("La bodega está al norte de la entrada, bajo la loma", 8.0)


func _meet_silo() -> void:
	met = true
	await _story([
		{"who": "suri", "text": "Miren el letrero. Tres mazorcas, las tres iguales. Si se enferma una, se enferman todas."},
		{"who": "nix", "text": "La puerta ya cedió. Aquí hay un libro de compras."},
		{"who": "suri", "mood": "sad", "text": "Mi familia está en la página doce. Y en la misma página, el mismo año, están los del pozo."},
		{"who": "bruma", "text": "Aquí dice Rasgo."},
		{"who": "ilan", "mood": "sad", "text": "Entonces la casa de la loma era la de él."},
		{"who": "coral", "mood": "scared", "text": "Oigan. En el campo de abajo [wave amp=14 freq=7]las matas se están poniendo en fila.[/wave]"}])
	reach(5)
	hud.say("Algo se arma en el claro, al sur del silo", 6.0)


func _meet_rasgo() -> void:
	stage = "rasgo"
	rasgo.visible = true
	rasgo.modulate.a = 1.0
	rasgo.face = hero.position - rasgo.position
	hero.face = -rasgo.face
	talk.picks.clear()
	await _story([
		{"who": "rasgo", "text": "No pensaba volver a pisar este campo."},
		{"who": "suri", "text": "Yo te conozco. Eres el hijo de los Rasgo, los del pozo. Nuestras familias perdieron la tierra el mismo año."},
		{"who": "rasgo", "text": "Cállate. Eso no le importa a nadie.", "options": [
			["Dejar que Suri lo cuente.", {"who": "suri", "text": "Tu madre repartió su última harina entre las dos casas. Yo comí de ese pan. Nunca lo pude decir."}],
			["Cortarla y seguir.", {"who": "rasgo", "text": "Mejor así. Las historias no dan de comer."}]]}])
	helped = talk.picks == [0]
	if helped:
		await _story([
			{"who": "rasgo", "mood": "sad", "text": "Yo tenía quince años. La Compañía pagaba en monedas y con comida. No pregunté nada más."},
			{"who": "rasgo", "mood": "sad", "text": "Gracias por acordarte de ella."}])
	else:
		await _story([{"who": "suri", "text": "Tampoco el silencio."}])
	cinema = true
	hero._go("talk")
	focus = rasgo
	for goal: Vector2 in [Vector2(1344, 420), Vector2(1344, 330)]:
		while rasgo.position.distance_to(goal) > 2.0:
			var next := rasgo.position.move_toward(goal, 1.2 if helped else 1.8)
			rasgo.travel(next - rasgo.position, 1.0 / 60.0)
			rasgo.position = next
			if goal.y < 400.0:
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
	# Las hojas de todo el campo se amarran en un solo atado.
	for i in 80:
		var a := randf() * TAU
		var from := boss.position + Vector2(cos(a), sin(a) * 0.7) * 130.0
		fx.drift(from, [Color("#86643f"), Color("#b08c54"), Color("#d6b674"), Color("#f6e2a8")].pick_random(), (boss.position - Vector2(0, 40) - from) * 1.2, 0.8, 4, 0.0)
		if i % 12 == 0:
			sound("cut", 0.6 + i * 0.006, -6.0)
			shake(1.0 + i * 0.04)
		await _step()
	boss.visible = true
	boss._go("sleep")
	boss.squash = Vector2(0.6, 1.4)
	sound("roar", 0.9, -4.0)
	shake(8.0)
	fx.ring(boss.position, 120, Color("#ffe588"), 0.7)
	fx.burst(boss.position - Vector2(0, 50), [Color("#86643f"), Color("#d6b674"), Color("#f6e2a8"), Color.WHITE], 56, 230, 170, 3)
	hud.announce("Espectro del Monocultivo", "Una sola semilla, mil veces")
	await _wait(2.0)
	focus = null
	cinema = false
	hero._go("free")
	boss.tired = false
	boss._go("stalk")


## Lo que el jefe tenga regado se recoge antes de contar cómo quedó.
func _sweep() -> void:
	if boss is LivingSpecter:
		(boss as LivingSpecter).clear_echoes()
	(litter as LivingBeds).items.clear()


func boss_down() -> void:
	_sweep()
	puddles.clear()
	globs.clear()
	await super()
	_let_moths_go()


## Mariposas sobre la milpa cada tanto: el cogollero ya tiene más de una cosa que comer.
func _let_moths_go() -> void:
	while is_inside_tree() and mark >= 7:
		for i in 4:
			frogs.append({"p": hero.position + Vector2(-150 + i * 90, 90 + (i % 2) * 40), "v": Vector2(26, -40 - i * 6), "t": -0.5 * i, "a": moth_art})
		await _wait(8.0)


func _chat(who: LivingCast) -> void:
	var well := mark >= 7
	said[who.who] = 2 if well else 1
	who.face = hero.position - who.position
	var line := {
		"campesina1": {"who": "campesina", "text": "Cada año echamos más abono y cada año sale menos. La tierra está llena y está vacía."},
		"campesina2": {"who": "campesina", "text": "Sembré tres cosas en la misma parcela y ninguna se peleó. Mi abuela tenía razón."},
		"nina_llanura1": {"who": "nina_llanura", "mood": "sad", "text": "El espantapájaros está triste porque ya no hay pájaros que espantar."},
		"nina_llanura2": {"who": "nina_llanura", "mood": "happy", "text": "¡Un pájaro se le paró en el hombro! Creo que ahora son amigos."}}
	await _story([line["%s%d" % [who.who, said[who.who]]]])


func _triggers() -> void:
	if cinema:
		return
	cave.doors()
	if cinema:
		return
	if stage in ["meadow", "free"] and hud.title_time <= 0.0 and not near_foe(150.0):
		for who in [farmer, kid]:
			if said.get(who.who, 0) < (2 if mark >= 7 else 1) and hero.position.distance_to(who.position) < 48.0:
				_chat(who)
				return
	if stage == "walk" and hero.position.distance_to(suri.position) < 84.0:
		_meet_bruma()
	elif stage == "meadow" and mark == 4 and hero.position.distance_to(Vector2(1273, 226)) < 60.0:
		_meet_silo()
	elif stage == "meadow" and mark >= 5 and arena.grow(-20).has_point(hero.position):
		if mark < 6:
			_meet_rasgo()
		else:
			_meet_boss()
	elif hero.position.x < 14.0 and hero.velocity.x < -10.0 and not cave.inside(hero.position):
		_cross("res://scenes/living_coast.tscn")
	elif hero.position.y > 1170.0 and hero.velocity.y > 10.0 and not cave.inside(hero.position) and stage != "boss":
		if mark >= 7:
			_cross("res://scenes/living_peak.tscn")
		elif hud.title_time <= 0.0 and hud.hint_time <= 0.0:
			hud.say("Por ahí se sube a la Cumbre. Primero hay que sanar la Llanura", 3.0)


func _back_door() -> Vector2:
	return Vector2(1088, 1140) if came == "peak" else spawn


func _refuge() -> Vector2:
	return Vector2(6.0, 18.4) * tile if hero.position.x < 600.0 else Vector2(24.0, 18.4) * tile


func fallen() -> void:
	_sweep()
	await super()


func restore(d: Dictionary) -> void:
	mark = d.mark
	helped = d.helped
	met = d.met
	hero.max_hearts = d.max_hearts
	hero.hearts = hero.max_hearts
	if d.get("heart", false):
		hearts = hearts.filter(func(h: Dictionary) -> bool: return not h.big)
	if mark >= 2:
		_clear("meadow", "")
	if mark >= 3:
		_clear("", "gate_b")
	if mark >= 4:
		_clear("yard", "")
	cave.restore(mark >= 3, mark >= 2)
	hero.position = [spawn, Vector2(13.0, 17.2), Vector2(2.5, 13.4), Vector2(13.0, 18.4), Vector2(38.0, 9.0), Vector2(41.4, 8.4), Vector2(41.4, 10.6), Vector2(33.6, 23.0)][mark] * (1.0 if mark == 0 else 32.0)
	bruma.position = hero.position + Vector2(-20, 2)
	coral.position = hero.position + Vector2(18, 4)
	nix.position = hero.position + Vector2(2, -14)
	suri.position = hero.position + Vector2(-8, 14)
	trail.clear()
	stage = "free" if mark == 7 else "meadow"
	if mark == 7:
		_plant_guardian()
		heal_radius = 2300.0
		health = 1.0
		_let_moths_go()
	cinema = false
	focus_point = Vector2.INF
	hero.face = Vector2.DOWN
	hero._go("free")
	_place_camera()
	hud.say(["", "Las parcelas están al sur de la entrada", "Las nueve parcelas están abajo, junto a la entrada", "El puente de la quebrada quedó libre", "El silo está al nororiente", "Algo se arma en el claro, al sur del silo", "Algo se arma en el claro, al sur del silo", "La Llanura florece"][mark], 6.0)


func travel(to: Vector2, way: Vector2) -> void:
	await super(to, way)
	nix.position = to - way * 2.0 + Vector2(0, -8)
	suri.position = to - way * 2.0 + Vector2(-8, 6)


# --- Compañía ----------------------------------------------------------------------

func _muster() -> Array[LivingCast]:
	return [bruma, coral, nix, suri]


func _joined(who: LivingCast) -> bool:
	return who != suri or super(who)


func _tick_friends(dt: float) -> void:
	guardian.region_rect.position.x = guardian_size.x * (int(clock * 5.0) % 8)
	for f in fires:
		f.n.region_rect.position.x = 48.0 * (int(clock * 7.0 + f.n.position.y) % 8)
	if rasgo.visible and stage == "rasgo" and talk.visible:
		rasgo.travel(Vector2.ZERO, dt)
	for who in [farmer, kid]:
		who.travel(Vector2.ZERO, dt)
	_tick_mates(dt)


## La quebrada está seca: la caída solo se ve cuando el agua vuelve hasta ahí.
func _tick_air(dt: float) -> void:
	super(dt)
	for f in falls:
		f.visible = f.position.distance_to(boss.position) <= heal_radius
