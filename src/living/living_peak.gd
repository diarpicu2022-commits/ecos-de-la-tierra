class_name LivingPeak
extends LivingPlain
## Cumbre Menguante. Hereda de la Llanura la compañía completa y cambia las semillas por tres mantos claros.
## Marcas: 1 abuela, 2 osos sueltos, 3 caldera apagada, 4 rocas frescas, 5 Rasgo en el hielo, 6 Coloso despierto, 7 vuelve a nevar.

const LANE := 44.0
var elder := LivingCast.new()
var balls: Array[Dictionary] = []
var warn: Array[Dictionary] = []  ## Carriles por donde viene la avalancha.
var shield := 0.0
var shield_way := Vector2.DOWN
var blocked := 0  ## Bolas y copos devueltos con el manto, para la prueba.
var ball_art: Texture2D = load("res://assets/world/living/snowball.png")
var cub_art: Texture2D = load("res://assets/world/living/bear_cub.png")
var rabbit_art: Texture2D = load("res://assets/world/living/rabbit.png")


func _init() -> void:
	super()
	region = "peak"
	data_path = "res://data/world/living_peak.json"
	arena = Rect2(1040, 110, 352, 270)
	boss_home = Vector2(1216, 252)
	ground_art = "peak"
	gate_art = "steam_gate"
	gate_light = Color(0.34, 0.42, 0.5)
	tool_mark = 1
	tool_texture = load("res://assets/world/living/mantle.png")
	guardian_art = "glacier_guardian"
	guardian_name = "Guardián del Glaciar"
	guardian_bust = Rect2(86, 26, 68, 66)
	cover = Vector2(70, 122)
	spawn = Vector2(40, 1010)
	big_heart = Vector2(660, 1812)
	big_word = "Lo guardaba el campamento de la séptima expedición"
	cave = LivingIce.new()
	litter = LivingMantle.new()
	shot_tint = Color("#c0dce4")
	lines_down = [{"who": "nix", "text": "Se está enfriando solo. Debajo de esa roca caliente [wave amp=14 freq=6]todo era hielo[/wave]."}]
	lines_after = [
		{"who": "guardian", "text": "Me pusieron hollín encima hasta que olvidé que era blanco."},
		{"who": "ilan", "mood": "happy", "text": "Está nevando. De verdad está nevando."},
		{"who": "bruma", "text": "Cinco regiones, Ilan. Y todavía siento que algo tira de las raíces."},
		{"who": "suri", "text": "Viene de abajo, del paso del occidente. En los libros de la Compañía lo llaman [color=#b8443f]la Cripta[/color]."}]
	farewell = ["La Cumbre respira", "Volvió a nevar sobre el glaciar", "La Cripta de la Avaricia está al occidente, arriba del campamento"]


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
			[suri, "suri", spawn + Vector2(-30, 14)], [elder, "abuela_paramo", Vector2(7.3, 33.4) * tile], [rasgo, "rasgo", cave.at(10.6, 3.72)]]:
		q[0].setup(q[1])
		q[0].position = q[2]
		things.add_child(q[0])
	solids.append(Vector3(elder.position.x, elder.position.y - 3, 7))
	boss = LivingColossus.new()
	boss.world = self
	boss.position = boss_home
	boss.visible = false
	things.add_child(boss)
	for at: Array in [[13.4, 35.6, "ember"], [17.6, 36.4, "ember"], [7.6, 21.4, "frost"]]:
		_foe(Vector2(at[0], at[1]) * tile, at[2], "meadow")
	for at: Array in [[21.8, 19.6, "ember"], [30.4, 20.2, "frost"]]:
		_foe(Vector2(at[0], at[1]) * tile, at[2], "yard")
	_worker(Vector2(27.0, 18.6) * tile, "calderero", "wrench", "El calderero suelta la llave y baja corriendo")
	for y in 3:
		_fire(Vector2(15.6, 17.4 + y * 0.72) * tile, "gate_b")
	air.z_index = 4
	air.draw.connect(_draw_air)
	add_child(air)


func actor(who: String) -> Node2D:
	return elder if who == "abuela_paramo" else super(who)


func _people() -> Array:
	return [bruma, coral, nix, suri, elder, rasgo, guardian]


func _read() -> Dictionary:
	var out := super()
	return (cave as LivingIce).steer(out) if cave.inside(hero.position) else out


# --- Mantos --------------------------------------------------------------------

func dig(from: Vector2, dir: Vector2) -> void:
	var cloth := litter as LivingMantle
	for f in fires:
		if not f.off and f.n.position.distance_to(from + dir * 14.0) < 62.0:
			f.off = true
			sound("heart", 0.7, -7.0)
			fx.burst(f.n.position - Vector2(0, 12), [Color("#d5dfe6"), Color.WHITE], 16, 70, 110, 3)
			if fires.all(func(g: Dictionary) -> bool: return g.off):
				hud.say("El manto apagó el vapor. El puente quedó libre", 4.0)
			return
	if cloth.going:
		var i := cloth.slab_at(from)
		if i >= 0:
			if cloth.lay_on(i):
				sound("step2", 1.3 if i in cloth.over else 0.9, -6.0)
				fx.burst(cloth.spots[i], [Color("#f4f0e4"), Color("#d0e2f2")], 10, 70, 60)
			else:
				hud.say("No quedan mantos en la mano. Recoge uno pisándolo", 2.5)
			return
	if stage == "boss" and (cloth.break_row(from + dir * 16.0) or cloth.break_row(from)):
		return
	shield = 0.6
	shield_way = dir
	sound("swing1", 0.6, -8.0)


func lay_feed(many: int) -> void:
	(litter as LivingBeds).load_rows([Vector2(1108, 348), Vector2(1326, 340), Vector2(1330, 180)].slice(0, many))
	feed_from = [Vector2i.ZERO]


## El Escudo de Albedo: lo claro devuelve lo que llega de frente.
func _tick_shield(dt: float) -> void:
	shield = maxf(0.0, shield - dt)
	if shield <= 0.0:
		return
	shield_way = hero.face
	for s in shots:
		var d: Vector2 = s.p - hero.body()
		if not s.mine and d.length() < 34.0:
			s.mine = true
			s.v = (boss.position - Vector2(0, 40) - s.p).normalized() * 260.0 if stage == "boss" else -s.v * 2.0
			s.t = 1.6
			blocked += 1
			sound("hit1", 1.5)
	for b in balls:
		if b.t <= 0.0 and b.p.distance_to(hero.position) < 40.0:
			b.gone = true
			blocked += 1
			sound("hit2", 1.1)
			freeze(3)


# --- Avalancha -------------------------------------------------------------------

## Baja por todos los carriles menos dos. El hueco nunca queda lejos de Ilan ni encima de él.
func avalanche(many: int) -> void:
	var lanes := int(arena.size.x / LANE)
	var mine := clampi(int((hero.position.x - arena.position.x) / LANE), 0, lanes - 1)
	for k in many:
		var gap := clampi(mine + (3 if dice.randf() < 0.5 else -3), 0, lanes - 2)
		if absi(gap - mine) < 2:
			gap = mine - 3 if gap > mine or mine > lanes / 2 else mine + 3
		gap = clampi(gap, 0, lanes - 2)
		mine = gap
		for i in lanes:
			if i in [gap, gap + 1]:
				continue
			var x := arena.position.x + (i + 0.5) * LANE
			warn.append({"x": x, "t": 1.05 + k * 1.2})
			balls.append({"p": Vector2(x, arena.position.y - 6.0), "t": 1.05 + k * 1.2 + randf() * 0.12, "v": 190.0, "gone": false, "o": randf() * 8.0})


func _tick_shots(dt: float) -> void:
	_tick_shield(dt)
	super(dt)
	for w in warn:
		w.t -= dt
	warn = warn.filter(func(w: Dictionary) -> bool: return w.t > 0.0)
	for b in balls:
		b.t -= dt
		if b.t > 0.0:
			continue
		b.p.y += b.v * dt
		if randf() < 0.3:
			fx.drift(b.p + Vector2(randf_range(-12, 12), 2), Color("#eef5fb"), Vector2(randf_range(-16, 16), -14), 0.4, 2, 0.0)
		if b.p.distance_to(hero.position) < 22.0:
			hero.damage(1, b.p)
			b.gone = b.gone or hero.state != "dash"
		if b.p.y > arena.end.y or b.gone:
			b.gone = true
			fx.burst(b.p - Vector2(0, 10), [Color("#d0e2f2"), Color.WHITE], 12, 110, 80, 3)
	balls = balls.filter(func(b: Dictionary) -> bool: return not b.gone)


func _draw_under() -> void:
	for w in warn:
		var a := 0.16 + 0.12 * sin(clock * 16.0)
		under.draw_rect(Rect2(w.x - LANE / 2 + 2, arena.position.y, LANE - 4, arena.size.y), Color(0.75, 0.9, 1.0, a))
		for k in 5:
			var y: float = arena.position.y + fposmod(clock * 120.0 + k * 54.0, arena.size.y)
			under.draw_polyline(PackedVector2Array([Vector2(w.x - 9, y - 6), Vector2(w.x, y + 3), Vector2(w.x + 9, y - 6)]), Color(1, 1, 1, 0.75), 3.0)
	for b in balls:
		if b.t <= 0.0:
			under.draw_set_transform(b.p, 0.0, Vector2(1.0, 0.45))
			under.draw_circle(Vector2.ZERO, 17.0, Color(0.07, 0.07, 0.2, 0.42))
			under.draw_set_transform(Vector2.ZERO)
	super()


func _draw_air() -> void:
	super()
	for b in balls:
		if b.t <= 0.0:
			air.draw_texture_rect_region(ball_art, Rect2((b.p - Vector2(20, 38)).round(), Vector2(40, 44)), Rect2(int(clock * 14.0 + b.o) % 8 * 40, 0, 40, 44))
	if shield > 0.0:
		var k := minf(1.0, minf(shield, 0.6 - shield) * 9.0)
		var at := hero.body() + shield_way * 13.0
		var side := shield_way.orthogonal() * 17.0 * k
		if absf(shield_way.x) > absf(shield_way.y):
			side = Vector2(4.0 * shield_way.x, 17.0 * k)
		var up := Vector2(0, -7) if absf(shield_way.y) >= absf(shield_way.x) else Vector2(6 * shield_way.x, 0)
		var cloth := PackedVector2Array([at - side - up, at - side + up, at + up * 1.5, at + side + up, at + side - up, at - up * 0.6])
		air.draw_colored_polygon(cloth, Color("#f4f0e4"))
		air.draw_polyline(cloth + PackedVector2Array([cloth[0]]), DesignTokens.TV_INK_0, 2.0)
		air.draw_line(at - side * 0.8, at + side * 0.8, Color("#c0443c"), 2.0)


# --- Animales y grupos -------------------------------------------------------------

func _freed(foe: LivingFoe) -> void:
	if foe.kind == "ember":
		frogs.append({"p": foe.position, "v": Vector2(40, 14), "t": 0.0, "a": cub_art})
	elif foe.kind == "frost":
		frogs.append({"p": foe.position, "v": Vector2(-64, -10), "t": 0.0, "a": rabbit_art})


func _group_down(group: String) -> void:
	if group == "meadow":
		_bears_free()
	elif group == "yard":
		_boiler_off()


func _tick_air(dt: float) -> void:
	super(dt)
	for f in falls:
		f.visible = true
	if health > 0.5 and not cave.inside(hero.position):
		var view := camera.get_screen_center_position() - Vector2(320, 180)
		for i in 2:
			fx.drift(view + Vector2(randf() * 700 - 30, randf() * 300 - 20), Color.WHITE, Vector2(randf_range(-22, -6), randf_range(26, 48)), 3.0, randi_range(1, 3), 10.0)


func _let_moths_go() -> void:
	pass


func _sweep() -> void:
	super()
	balls.clear()
	warn.clear()


# --- Historia --------------------------------------------------------------------

func _opening() -> void:
	cinema = true
	hero._go("talk")
	focus_point = Vector2(1216, 220)
	camera.position = focus_point
	await _wait(2.0)
	focus_point = Vector2(520, 1000)
	await _wait(2.0)
	focus_point = Vector2.INF
	hud.announce("Cumbre Menguante", "Aquí debería haber nieve hasta la rodilla")
	await _wait(2.0)
	hero._go("free")
	cinema = false
	stage = "walk"


func _meet_bruma() -> void:
	stage = "meadow"
	elder.face = hero.position - elder.position
	await _story([
		{"who": "abuela_paramo", "text": "¿También vienen a despedirse del glaciar? Los de la semana pasada trajeron flores."},
		{"who": "ilan", "text": "Venimos a que se quede."},
		{"who": "abuela_paramo", "text": "Ese hielo tenía nombre propio. En esa placa dice hasta dónde llegaba en 1985. Suban y miren [color=#b8443f]lo lejos que quedó[/color]."},
		{"who": "nix", "text": "La roca oscura guarda el calor y derrite lo que tiene al lado. Mientras más roca, más calor."},
		{"who": "abuela_paramo", "text": "Y lo claro lo devuelve. Mi mamá tapaba el hielo con mantas para llevarlo al pueblo. Tengan, son tres.", "options": [
			["Se las devolvemos limpias.", {"who": "abuela_paramo", "mood": "happy", "text": "Devuélvanme el frío, que las mantas se lavan."}],
			["¿Y usted no baja al pueblo?", {"who": "abuela_paramo", "text": "Alguien tiene que contar los frailejones. Crecen un centímetro al año y yo voy por el cuarenta y dos."}]]},
		{"who": "abuela_paramo", "text": "Hay osos con la piedra caliente pegada al lomo. Corren porque les arde. [color=#b8443f]Háganse a un lado[/color] y pegan después."}])
	reach(1)
	hud.announce("Mantos claros", "Apagan el calor y devuelven lo que llega de frente")
	hud.say("Hay dos osos al oriente de la abuela y algo salta arriba, junto al campamento", 8.0)


func _bears_free() -> void:
	await _wait(0.8)
	await _story([
		{"who": "coral", "mood": "happy", "text": "¡Era un osito de anteojos! ¡Se fue directo a un charco!"},
		{"who": "bruma", "text": "El puente está lleno de vapor. Viene de una caldera, al otro lado."},
		{"who": "ilan", "text": "Vapor es agua caliente. Para eso traemos los mantos."}])
	reach(2)
	hud.say("%s tapa el vapor del puente" % GameOptions.key_label("eco"), 8.0)


func _boiler_off() -> void:
	await _wait(0.6)
	await _story([
		{"who": "nix", "text": "Listo, apagada. ¿Saben qué hacía esta caldera? Hollín. Lo soplaba sobre el glaciar."},
		{"who": "suri", "text": "¿Para qué ensuciar el hielo?"},
		{"who": "nix", "text": "Porque [color=#b8443f]lo negro se calienta[/color]. Derretían el glaciar para llevarse el agua en tubos."},
		{"who": "coral", "mood": "sad", "text": "Y esas rocas de la derecha siguen ardiendo. El agua sale a chorros por la cueva."}])
	reach(3)
	hud.say("Las rocas ardientes están al oriente, bajo el risco", 7.0)


func _explain() -> void:
	busy = true
	focus_point = (litter as LivingMantle).ground().get_center()
	await tell([
		{"who": "ilan", "text": "Quince rocas y tres mantos. No alcanza."},
		{"who": "nix", "text": "Alcanza si pensamos. Cada manto enfría la roca que tapa y [color=#b8443f]las que la tocan de lado[/color]. En diagonal no."},
		{"who": "suri", "text": "Como las parcelas. Lo que haces en una le llega a la vecina."}])
	hud.say("%s pone el manto en la roca que pisas. Otro toque lo recoge" % GameOptions.key_label("eco"), 10.0)
	(litter as LivingMantle).sow(0)
	busy = false


var busy := false
var lost := 0


## El sol avanza en tres tiempos y cada uno deja menos sombra.
func _tick_slabs() -> void:
	var cloth := litter as LivingMantle
	if busy or mark != 3 or cinema:
		return
	if not cloth.going and cloth.eaten == 0 and cloth.ground().grow(4).has_point(hero.position):
		_explain()
	elif cloth.going and cloth.solved():
		cloth.going = false
		_cooled(cloth)
	elif cloth.eaten > 0 and not cloth.going:
		_too_hot(cloth)


func _cooled(cloth: LivingMantle) -> void:
	busy = true
	sound("heal", 1.1, -6.0)
	for i in 15:
		fx.burst(cloth.spots[i], [Color("#d0e2f2"), Color.WHITE], 6, 70, 90, 2)
	await pause(0.9)
	if cloth.turn < 2:
		await tell([{"who": ["ilan", "bruma"][cloth.turn], "text": ["Se enfriaron. Pero mira la sombra, se está corriendo.", "Otra vez se mueve el sol. Dicen que al mediodía no hay dónde esconderse."][cloth.turn]}])
		cloth.sow(cloth.turn + 1)
		hud.say(LivingMantle.WORDS[cloth.turn], 7.0)
		busy = false
		return
	cloth.finish()
	await tell([
		{"who": "coral", "mood": "happy", "text": "¡El chorro de la cueva paró!"},
		{"who": "ilan", "text": "Lo claro devuelve la luz. Eso es el [color=#b8443f]Escudo de Albedo[/color]."},
		{"who": "nix", "text": "Y si devuelve luz, devuelve nieve. Póntelo de frente cuando algo te venga encima."}])
	hero.hearts = hero.max_hearts
	reach(4)
	hud.announce("Escudo de Albedo", "La cueva de hielo quedó abierta")
	hud.say("La cueva está en el risco, encima de las rocas", 7.0)
	busy = false


func _too_hot(cloth: LivingMantle) -> void:
	busy = true
	lost += 1
	shake(4.0)
	sound("fire", 0.8)
	var lines := [{"who": "nix", "text": "Se nos pasó la hora. El hielo aguanta otro intento. Mira primero cuáles no tienen vecina."}]
	if lost >= 2:
		lines = [{"who": "nix", "text": "%s" % ["Arriba, el del medio. [color=#b8443f]Abajo, el segundo.[/color]", "Arriba, el segundo. Al centro, el cuarto. [color=#b8443f]Y el que falta va en la esquina de abajo.[/color]", "Arriba, el del medio. [color=#b8443f]Y los otros dos, uno en cada punta de la fila del centro.[/color]"][cloth.turn]}]
	await tell(lines)
	cloth.again()
	busy = false


func _meet_rasgo() -> void:
	stage = "rasgo"
	await _story([
		{"who": "suri", "text": "La placa de 2019 está aquí mismo. En esos años el hielo caminó hacia atrás todo lo que subimos."},
		{"who": "bruma", "mood": "scared", "text": "Ilan. Esa peña [wave amp=14 freq=7]está respirando[/wave]."},
		{"who": "nix", "text": "Cuando ruja va a bajar nieve por todos lados. Siempre queda un hueco. Búscalo antes de correr."}])
	stage = "meadow"
	reach(6)
	_meet_boss()


func _meet_boss() -> void:
	stage = "boss"
	cinema = true
	hero._go("talk")
	focus = boss
	_play_music("music_boss")
	if hero.position.distance_to(boss_home) < 90.0:
		hero.position = boss_home + Vector2(0, 100)
	for i in 80:
		fx.burst(boss.position + Vector2(randf_range(-50, 50), randf_range(-14, 12)), [Color("#5a4c50"), Color("#8cb8cc"), DesignTokens.EMBER_400], 2, 70, 110, 3)
		if i % 12 == 0:
			sound("slam", 0.5 + i * 0.004, -12.0)
			shake(1.5 + i * 0.05)
		await _step()
	boss.visible = true
	boss._go("sleep")
	boss.squash = Vector2(1.3, 0.5)
	sound("roar", 0.6, -2.0)
	shake(9.0)
	fx.ring(boss.position, 130, Color("#c0dce4"), 0.7)
	fx.burst(boss.position - Vector2(0, 50), [Color("#5a4c50"), Color("#8cb8cc"), Color.WHITE, DesignTokens.EMBER_300], 60, 240, 180, 3)
	hud.announce("Coloso del Deshielo", "Hielo por dentro, hollín por fuera")
	await _wait(2.0)
	focus = null
	cinema = false
	hero._go("free")
	boss.tired = false
	boss._go("stalk")


func _chat(who: LivingCast) -> void:
	var well := mark >= 7
	said[who.who] = 2 if well else 1
	who.face = hero.position - who.position
	await _story([{"who": "abuela_paramo", "mood": "happy", "text": "El frailejón crece un centímetro al año. Con paciencia, hijo. Con paciencia volvió."} if well
		else {"who": "abuela_paramo", "text": "Cuando era niña, desde esta puerta se veía el hielo. Ahora toca subir medio día para saludarlo."}])


func _triggers() -> void:
	if cinema:
		return
	cave.doors()
	if cinema:
		return
	_tick_slabs()
	if cinema or busy:
		return
	var p := hero.position
	if stage in ["meadow", "free"] and mark >= 3 and hud.title_time <= 0.0 and not near_foe(150.0) and said.get("abuela_paramo", 0) < (2 if mark >= 7 else 1) and p.distance_to(elder.position) < 48.0:
		_chat(elder)
	elif stage == "walk" and p.distance_to(elder.position) < 84.0:
		_meet_bruma()
	elif stage == "meadow" and mark >= 5 and arena.grow(-20).has_point(p):
		if mark < 6:
			_meet_rasgo()
		else:
			_meet_boss()
	elif p.x < 14.0 and hero.velocity.x < -10.0 and p.y > 900.0 and not cave.inside(p):
		_cross("res://scenes/living_plain.tscn")
	elif p.y < 372.0 and p.x < 96.0 and hero.velocity.y < -10.0 and not cave.inside(p):
		_crypt_door()


func _crypt_door() -> void:
	if mark >= 7:
		_cross("res://scenes/living_crypt.tscn")
		return
	if hud.title_time <= 0.0 and hud.hint_time <= 0.0:
		hud.say("Una compuerta con el sello de la Compañía. Está cerrada desde adentro", 3.0)


func _back_door() -> Vector2:
	return Vector2(48, 384) if came == "crypt" else spawn


func _refuge() -> Vector2:
	if hero.position.y > 860.0:
		return Vector2(6.0, 32.4) * tile
	return Vector2(9.6, 19.0) * tile if hero.position.x < 500.0 else Vector2(33.0, 17.9) * tile


func fallen() -> void:
	await super()
	if stage == "boss":
		hero.position = Vector2(1070, 350)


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
		_clear("yard", "gate_b")
	if mark >= 4:
		(litter as LivingMantle).finish()
	cave.restore(mark >= 5, false)
	if mark >= 5:
		rasgo.visible = false
	hero.position = [spawn, Vector2(8.4, 32.4), Vector2(12.0, 17.9), Vector2(33.0, 17.9), Vector2(43.5, 17.8), Vector2(38.4, 12.7), Vector2(38.4, 12.7), Vector2(38.4, 11.4)][mark] * (1.0 if mark == 0 else 32.0)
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
	cinema = false
	focus_point = Vector2.INF
	hero.face = Vector2.DOWN
	hero._go("free")
	_place_camera()
	hud.say(["", "Hay dos osos al oriente de la abuela y algo salta arriba, junto al campamento", "Los mantos apagan el vapor del puente", "Las rocas ardientes están al oriente, bajo el risco", "La cueva está en el risco, encima de las rocas", "El Coloso está en el claro del glaciar", "El Coloso está en el claro del glaciar", "La Cumbre respira"][mark], 6.0)


# --- Compañía ----------------------------------------------------------------------

func _joined(_who: LivingCast) -> bool:
	return stage not in ["title", "intro"]


func _tick_friends(dt: float) -> void:
	guardian.region_rect.position.x = guardian_size.x * (int(clock * 5.0) % 8)
	for f in fires:
		f.n.region_rect.position.x = 48.0 * (int(clock * 9.0 + f.n.position.y) % 8)
	if rasgo.visible and not cinema:
		rasgo.travel(Vector2.ZERO, dt)
	elder.travel(Vector2.ZERO, dt)
	_tick_mates(dt)
