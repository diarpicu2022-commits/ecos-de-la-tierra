class_name LivingCrypt
extends LivingPeak
## La Cripta de la Avaricia. Cinco cámaras abren la compuerta y adentro espera lo que dejó el Barón.
## Marcas: 1 Rasgo en la entrada, 2 copias vencidas, 5 cinco sellos, 6 la Sombra despierta, 7 la bóveda sana.
## Los hechos sueltos van en `bits`: 1 a 16 un sello por cámara, 32 el libro del despacho.

const LEDGER := 32
const NIGHT := Color(0.66, 0.58, 0.80)
var vaults: LivingVaults
var door := Sprite2D.new()
var gems := Node2D.new()
var open := false
var carry := -1  ## Pedestal que lleva Ilan en la pelea.
var force := -1  ## La prueba escoge el desenlace: 0 enemigo, 1 retirada, 2 aliado.
var rescued := false


func _init() -> void:
	super()
	region = "crypt"
	data_path = "res://data/world/living_crypt.json"
	arena = Rect2(464, 226, 576, 224)
	boss_home = Vector2(752, 312)
	ground_art = "crypt"
	guardian_art = "five_roots"
	guardian_name = "Árbol de las Cinco Raíces"
	guardian_size = Vector2(260, 262)
	guardian_foot = Vector2(130, 224)
	guardian_bust = Rect2(96, 62, 68, 66)
	cover = Vector2(66, 128)
	spawn = Vector2(752, 1236)
	big_heart = Vector2(1240, 372)
	big_word = "Lo guardaba el cajón del Barón"
	cave = LivingVoid.new()
	boss_tall = 56.0
	vaults = LivingVaults.new()
	litter = vaults
	gloom = NIGHT
	burns = true
	wet = false
	goo = [Color("#2c2538"), Color("#61557a"), Color("#d2508c")]
	shot_tint = Color("#f6cc62")
	lines_down = [
		{"who": "bruma", "text": "Miren adentro de la capa. No hay nadie."},
		{"who": "ilan", "text": "Nunca lo hubo. [wave amp=14 freq=6]Por eso pedía más.[/wave]"}]
	lines_after = [
		{"who": "suri", "text": "Las raíces llegaron solas. Cada una vino de su cámara."},
		{"who": "coral", "mood": "happy", "text": "¡Y los cajones! ¡Están llenos de semillas!"},
		{"who": "nix", "text": "Nadie vuelve a cerrar esto. Le quité los pernos a la compuerta."},
		{"who": "ilan", "text": "Vamos a casa. Quiero que Yara vea esto."}]
	farewell = ["La tierra respira", "Cinco raíces en un solo árbol", "Sal por el sur. En Valdehoja los están esperando"]


func _build_actors() -> void:
	hero.world = self
	hero.position = spawn
	hero.face = Vector2.UP
	things.add_child(hero)
	var lamp := PointLight2D.new()
	lamp.texture = glow_texture
	lamp.color = Color(1.0, 0.86, 0.66)
	lamp.energy = 0.6
	lamp.texture_scale = 1.7
	lamp.position.y = -18
	hero.add_child(lamp)
	for q: Array in [[bruma, "bruma", spawn + Vector2(-16, 12)], [coral, "coral", spawn + Vector2(18, 10)], [nix, "nix", spawn + Vector2(-6, 20)],
			[suri, "suri", spawn + Vector2(8, 24)], [rasgo, "rasgo", Vector2(752, 1050)]]:
		q[0].setup(q[1])
		q[0].position = q[2]
		things.add_child(q[0])
	rasgo.face = Vector2.DOWN
	boss = LivingShadow.new()
	boss.world = self
	boss.position = boss_home
	boss.visible = false
	things.add_child(boss)
	for at: Array in [[18.6, 21.4, "leaper"], [28.4, 21.4, "frog"], [18.4, 25.4, "bag"], [28.6, 25.4, "worm"], [23.5, 20.6, "frost"]]:
		_foe(Vector2(at[0], at[1]) * tile, at[2], "meadow")
		foes[-1].modulate = Color("#8a6ab8")
	door.texture = load("res://assets/world/living/crypt_door.png")
	door.centered = false
	door.offset = Vector2(-52, -78)
	door.position = Vector2(752, 19 * 32 - 2)
	things.add_child(door)
	gems.material = CanvasItemMaterial.new()
	gems.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	gems.draw.connect(_draw_gems)
	door.add_child(gems)
	(cave as LivingVoid).walls = _shut_at
	for p: Array in [[4.0, 17.4], [9.6, 17.4], [37.4, 17.4], [43.6, 17.4], [4.0, 29.4], [9.6, 29.4], [37.4, 29.4], [43.6, 29.4], [20.6, 19.4], [26.4, 19.4], [20.9, 31.3], [26.1, 31.3], [16.4, 5.6], [30.6, 5.6], [40.5, 8.0], [6.5, 9.0]]:
		var l := PointLight2D.new()
		l.texture = glow_texture
		l.color = Color(1.0, 0.76, 0.46)
		l.energy = 0.75
		l.texture_scale = 1.8
		l.position = Vector2(p[0], p[1]) * tile
		add_child(l)
	air.z_index = 4
	air.draw.connect(_draw_air)
	add_child(air)


func _people() -> Array:
	return [bruma, coral, nix, suri, rasgo, guardian]


func _read() -> Dictionary:
	if bot.is_valid():
		return bot.call()
	return {"move": Input.get_vector("move_left", "move_right", "move_up", "move_down").normalized(),
		"attack": Input.is_action_just_pressed("attack"), "attack_held": Input.is_action_pressed("attack"),
		"dodge": Input.is_action_just_pressed("dodge"), "tool": Input.is_action_just_pressed("eco"), "confirm": Input.is_action_just_pressed("confirm"),
		"up": Input.is_action_just_pressed("move_up"), "down": Input.is_action_just_pressed("move_down")}


## Lo que cierra el paso y no está en el plano: la compuerta y los cofres.
func _shut_at(p: Vector2) -> bool:
	return not open and Rect2(700, 536, 104, 70).has_point(p) or vaults.blocks(p)


func _draw_gems() -> void:
	for k in 5:
		var at := Vector2(vaults.sockets[k][0], vaults.sockets[k][1])
		if vaults.done(k):
			gems.draw_circle(at, 5.0, LivingVaults.HUES[k])
			gems.draw_circle(at - Vector2(1, 1), 2.0, Color.WHITE)


# --- Herramientas ----------------------------------------------------------------

func tool_now() -> int:
	return carry if stage == "boss" else vaults.here if vaults.here >= 0 else LivingVaults.ICE


func dig(from: Vector2, dir: Vector2) -> void:
	if stage == "boss":
		for q in puddles:
			if _in(q, from + dir * 20.0) or _in(q, from):
				puddles.erase(q)
				sound("heart", 0.8, -8.0)
				fx.ring(q.p, 26, DesignTokens.AQUA_300)
				return
		if carry >= 0 and from.distance_to(boss.position) < 104.0 and (boss as LivingShadow).shown(carry):
			return
	elif vaults.use(from, dir):
		return
	if tool_now() == LivingVaults.ICE:
		shield = 0.6
		shield_way = dir
	sound("swing1", 0.6, -8.0)


static func stand(k: int) -> Vector2:
	var a := PI / 2 + k * TAU / 5.0
	return Vector2(752 + cos(a) * 236.0, 344 + sin(a) * 88.0)


func _tick_stands() -> void:
	tool_texture = vaults.icons5[maxi(0, tool_now())]
	if stage != "boss" or cinema:
		return
	for k in 5:
		if k != carry and hero.position.distance_to(stand(k)) < 22.0:
			carry = k
			sound("heart", 1.2, -6.0)
			fx.ring(stand(k), 28, LivingVaults.HUES[k])
			var knows: bool = k in (boss as LivingShadow).known
			hud.say("Eso ya se lo sabe" if knows else "%s se lo muestra a la Sombra, de cerca" % GameOptions.key_label("eco"), 2.5)


## Lo que la Sombra aprendió, contra quien se lo enseñó.
func copy_attack(what: int, from: Vector2) -> void:
	var to := hero.position - from
	match what:
		LivingVaults.ICE:
			sound("roar", 0.6, -4.0)
			avalanche(1)
		LivingVaults.SEA:
			sound("swing3", 0.7)
			for i in 14:
				if i > 1:  # Queda un hueco para pasar.
					spit(from - Vector2(0, 30), to.normalized().rotated(0.5 + i * TAU / 14.0))
		LivingVaults.SEED:
			sound("foe_leap", 0.5, -4.0)
			for side: float in [-1.0, 1.0]:
				var spot := from + Vector2(side * 104.0, 26.0)
				if foes.size() < 3 and open_at(spot):
					_foe(spot, "echo", "echo")
					foes[-1].life = 3
					foes[-1].clock = -0.5
					foes[-1].modulate = Color("#8a6ab8")
		LivingVaults.OIL:
			for i in 4:
				throw_tar(from + Vector2(0, -90), hero.position + (Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(dice.randf() * TAU) * dice.randf_range(50, 96)), 0.8 + i * 0.1)
		LivingVaults.WOOD:
			sound("fire")
			for i in 7:
				spit(from - Vector2(0, 40), to.normalized().rotated((i - 3) * 0.26))


func _draw_puddle() -> void:
	under.draw_circle(Vector2.ZERO, 25.0, Color("#0c0912"))
	under.draw_circle(Vector2.ZERO, 22.0, Color("#2c2538"))
	for i in 4:
		under.draw_arc(Vector2.ZERO, 15.0, clock * 0.8 + i * 1.5, clock * 0.8 + i * 1.5 + 1.0, 8, [Color("#d2508c"), Color("#4fc0a8"), Color("#e6d25a"), Color("#8a5ad0")][i], 2.0)


func _draw_glob(p: Vector2, _k: float) -> void:
	air.draw_circle(p, 7.0, Color("#0c0912"))
	air.draw_circle(p - Vector2(1, 1), 5.0, Color("#413750"))
	air.draw_rect(Rect2((p - Vector2(3, 3)).round(), Vector2(3, 2)), Color("#e6d25a"))


func _draw_under() -> void:
	if stage == "boss":
		for k in 5:
			var at := stand(k)
			var knows: bool = k in (boss as LivingShadow).known
			var beat := 0.0 if knows else 2.0 * sin(clock * 4.0 + k)
			under.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
			under.draw_circle(Vector2.ZERO, 25.0, DesignTokens.TV_INK_0)
			under.draw_circle(Vector2.ZERO, 22.0, Color("#3a305a") if knows else LivingVaults.HUES[k])
			under.draw_circle(Vector2.ZERO, 16.0 + beat, Color("#1c1630"))
			under.draw_set_transform(Vector2.ZERO)
			var t: Texture2D = vaults.icons5[k]
			under.draw_texture(t, (at - Vector2(t.get_width() / 2.0, t.get_height() / 2.0 + 2.0)).round(), Color(0.5, 0.45, 0.6, 0.6) if knows else Color.WHITE)
	super()


# --- Pulso ------------------------------------------------------------------------

func _tick_air(dt: float) -> void:
	super(dt)
	_tick_stands()
	gems.queue_redraw()
	if open and door.modulate.a > 0.0:
		door.position.y -= 40.0 * dt
		door.modulate.a = maxf(0.0, door.modulate.a - dt * 0.8)
	if stage == "boss" and not rescued and _ending() == 2 and hero.hearts <= 4 and not cinema:
		rescued = true
		_drop(hero.position + Vector2(20, 0))
		_drop(hero.position + Vector2(-20, 0))
		hud.say("Rasgo lanzó su cantimplora desde la puerta", 4.0)


func _place_camera() -> void:
	super()
	sky.visible = false
	camera.limit_bottom = cells.size() * tile


func _group_down(group: String) -> void:
	if group == "meadow":
		reach(2)
		hud.say("Eran copias. Cinco cámaras, cinco sellos en la compuerta", 6.0)
	elif group == "duel":
		_duel_over()


func _sweep() -> void:
	super()
	for f: LivingFoe in foes.duplicate():
		if f.kind == "echo":
			foes.erase(f)
			f.queue_free()


# --- Historia -----------------------------------------------------------------------

func _opening() -> void:
	cinema = true
	hero._go("talk")
	focus_point = Vector2(752, 540)
	camera.position = focus_point
	sky.visible = false
	await _wait(2.2)
	focus_point = Vector2(752, 1000)
	await _wait(2.0)
	focus_point = Vector2.INF
	hud.announce("Cripta de la Avaricia", "Lo que le quitaron a las cinco tierras")
	await _wait(2.0)
	hero._go("free")
	cinema = false
	stage = "walk"


## 0 enemigo, 1 retirada, 2 aliado. Lo decide a cuánta gente ayudó Ilan en el camino.
func _ending() -> int:
	if force >= 0:
		return force
	var n := LivingSave.kindness()
	return 2 if n >= 4 else 1 if n >= 2 else 0


func _meet_bruma() -> void:
	stage = "gate"
	hero.face = Vector2.UP
	match _ending():
		2:
			await _story([
				{"who": "rasgo", "text": "Llegan tarde. Ya saqué a los obreros y abrí la reja."},
				{"who": "rasgo", "mood": "sad", "text": "Ilan, toma. Es el diario de la [color=#b8443f]Expedición Siete[/color]. Tus papás descubrieron que la Compañía sabía lo del río."},
				{"who": "rasgo", "mood": "sad", "text": "Quisieron contarlo. El Barón los dejó en el glaciar y a mí me ordenó callar. Callé once años."},
				{"who": "ilan", "mood": "sad", "text": "Mi mamá escribió la última página para mí."},
				{"who": "suri", "text": "Comandante. Usted también tenía quince años."},
				{"who": "rasgo", "text": "Dejo la gorra aquí. Bajen tranquilos, que esta puerta no se cierra."}])
			hero.hearts = hero.max_hearts
			await _walk_off(Vector2(620, 1090))
		1:
			await _story([
				{"who": "rasgo", "text": "No voy a detenerlos. Tampoco voy a bajar."},
				{"who": "rasgo", "mood": "sad", "text": "Conocí a tus papás, Ilan. Fueron valientes. Pregúntame otro día, cuando yo también lo sea."},
				{"who": "ilan", "text": "Te voy a buscar para preguntártelo."}])
			await _walk_off(Vector2(752, 1250))
		_:
			await _story([
				{"who": "rasgo", "text": "Hasta aquí. En todo el camino no te importó uno solo de los míos."},
				{"who": "rasgo", "text": "Lo de allá adentro al menos paga lo que promete. Si vas a pasar, pasa por encima de mí."},
				{"who": "ilan", "text": "No quiero pelear contigo."},
				{"who": "rasgo", "text": "Eso debiste pensarlo antes."}])
			_duel()
			return
	_past_gate()


func _past_gate() -> void:
	stage = "meadow"
	reach(1)
	hud.say("La compuerta del norte tiene cinco cavidades vacías", 7.0)


func _walk_off(to: Vector2) -> void:
	cinema = true
	hero._go("talk")
	var way: Array[Vector2] = [to]
	if to.y > 1200.0:
		way = [Vector2(700, 1080), Vector2(700, 1170), to]
	for goal: Vector2 in way:
		while rasgo.position.distance_to(goal) > 2.0:
			var next := rasgo.position.move_toward(goal, 1.5)
			rasgo.travel(next - rasgo.position, 1.0 / 60.0)
			rasgo.position = next
			if to.y > 1200.0 and next.y > 1180.0:
				rasgo.modulate.a = maxf(0.0, rasgo.modulate.a - 0.05)
			await _step()
	rasgo.visible = to.y < 1200.0
	rasgo.face = Vector2.RIGHT
	cinema = false
	hero._go("free")


func _duel() -> void:
	stage = "duel"
	rasgo.visible = false
	_worker(rasgo.position, "rasgo", "baton", "Rasgo suelta el bastón")
	foes[-1].life = 14
	foes[-1].set_meta("group", "duel")
	hud.announce("Comandante Rasgo", "Once años cuidando una puerta")


func _duel_over() -> void:
	await _wait(1.2)
	await _story([
		{"who": "suri", "text": "Déjalo ir. Nuestras familias perdieron la tierra el mismo año."},
		{"who": "ilan", "mood": "sad", "text": "Tenía algo mío en el bolsillo. Lo vi. Era un cuaderno."},
		{"who": "bruma", "text": "Ya lo encontraremos. Primero esto."}])
	_past_gate()


func greet(k: int) -> void:
	var lines: Array = [
		[{"who": "nix", "text": "Tres veces el mismo señor, y los tres escupen monedas. Devuélvaselas."}],
		[{"who": "nix", "text": "Placas en el piso y cofres pesados. Con el gancho de Amparo salen."}],
		[{"who": "suri", "text": "Nueve parcelas en una bóveda. Aquí la regla es otra. [color=#b8443f]Cada fila y cada columna, las tres semillas.[/color]"}],
		[{"who": "coral", "mood": "scared", "text": "¡Tres llaves abiertas al tiempo! Una barrera en cada canal y corre a absorber."}],
		[{"who": "bruma", "text": "Dos brasas, una a cada lado, y en el centro madera viva. Ciérrale las tres entradas."}]][k]
	await _story(lines)


func sealed(k: int) -> void:
	bits |= 1 << k
	hero.hearts = hero.max_hearts
	_save()
	await _wait(0.8)
	var lines: Array = [
		[{"who": "ilan", "mood": "sad", "text": "Detrás de la estatua hay dos mochilas. Una tiene mi nombre bordado por dentro."}, {"who": "bruma", "text": "Te las llevas puestas, las dos."}],
		[{"who": "nix", "text": "Todo esto lo botaron al mar y después lo guardaron bajo llave. Ni la basura sabían soltar."}],
		[{"who": "suri", "mood": "happy", "text": "El libro de compras decía lote doce. Aquí está, en un frasco. [color=#b8443f]Es el maíz de mi abuelo.[/color]"}],
		[{"who": "coral", "text": "Cerré mil llaves que otro volvía a abrir. Esta la soldó Nix. Esta no la abre nadie."}],
		[{"who": "bruma", "mood": "sad", "text": "Esa viga era de mi casa. Tiene la raya de cuando medí un metro."}, {"who": "ilan", "text": "¿Nos la llevamos?"}, {"who": "bruma", "mood": "happy", "text": "No. Déjala que eche raíz."}]][k]
	await _story(lines)
	hud.announce(LivingVaults.PRIZE[k], "Un sello en la compuerta")
	if bits & 31 == 31:
		reach(5)
		_open_door()


func _open_door() -> void:
	open = true
	sound("door", 0.6)
	shake(6.0)
	hud.say("La compuerta se abrió", 6.0)


func _ledger() -> void:
	bits |= LEDGER
	_save()
	await _story([
		{"who": "suri", "text": "El despacho del Barón Cendral. Miren el polvo de la silla. Nadie se sienta ahí hace años."},
		{"who": "nix", "text": "Entonces explíquenme esto. La última firma del libro es [color=#b8443f]de esta mañana[/color]."},
		{"who": "coral", "mood": "scared", "text": "¿Y quién firma, si no hay nadie?"},
		{"who": "ilan", "text": "El Barón se fue con todo lo que pudo cargar. Lo que se quedó fueron las ganas de más."}])


func _meet_boss() -> void:
	stage = "boss"
	carry = -1
	cinema = true
	hero._go("talk")
	reach(6)
	focus = boss
	_play_music("music_boss")
	hero.position = Vector2(752, 420)
	for i in 90:
		var a := randf() * TAU
		var from := boss.position + Vector2(cos(a) * 170.0, sin(a) * 90.0)
		fx.drift(from, [Color("#f6cc62"), Color("#fff2b4"), Color("#8a4688")].pick_random(), (boss.position - Vector2(0, 40) - from) * 1.2, 0.8, 4, 0.0)
		if i % 12 == 0:
			sound("heart", 0.5 + i * 0.006, -8.0)
			shake(1.0 + i * 0.04)
		await _step()
	boss.visible = true
	boss._go("learn")
	boss.squash = Vector2(0.5, 1.5)
	sound("roar", 0.8, -3.0)
	shake(9.0)
	fx.ring(boss.position, 130, Color("#f6cc62"), 0.7)
	fx.burst(boss.position - Vector2(0, 60), [Color("#f6cc62"), Color("#8a4688"), Color("#fff2b4")], 60, 240, 180, 3)
	hud.announce("Sombra de la Avaricia", "Lo quiere todo y no guarda nada")
	await _wait(1.6)
	await _story([
		{"who": "nix", "text": "Esa cosa aprende. Lo que le muestren una vez ya no vuelve a servir."},
		{"who": "ilan", "text": "Entonces los cinco, uno tras otro, y [color=#b8443f]sin repetir[/color]."}])
	focus = null
	hud.say("Pisa un pedestal, acércate y muéstraselo con %s" % GameOptions.key_label("eco"), 8.0)
	boss.tired = false
	boss._go("stalk")


func fallen() -> void:
	carry = -1
	var s := boss as LivingShadow
	var keep := s.life
	await super()
	if stage == "boss":
		# Lo aprendido se queda aprendido: caer no obliga a empezar de cero.
		s.life = maxi(keep, s.floor_life())
		s.meals = 2
		hero.position = Vector2(752, 436)


func boss_down() -> void:
	carry = -1
	await super()


func _refuge() -> Vector2:
	return Vector2(752, 900) if hero.position.y < 960.0 else Vector2(752, 1120)


func _back_door() -> Vector2:
	return spawn


func _triggers() -> void:
	if cinema:
		return
	var p := hero.position
	if stage == "walk" and p.y < 1130.0:
		_meet_bruma()
	elif stage == "meadow" and bits & LEDGER == 0 and p.distance_to(Vector2(1296, 296)) < 58.0:
		_ledger()
	elif stage == "meadow" and open and arena.grow(-14).has_point(p):
		_meet_boss()
	elif p.y > 1262.0 and hero.velocity.y > 10.0:
		_cross("res://scenes/living_peak.tscn")


func restore(d: Dictionary) -> void:
	mark = d.mark
	bits = d.get("bits", 0)
	hero.max_hearts = d.max_hearts
	hero.hearts = hero.max_hearts
	if d.get("heart", false):
		hearts = hearts.filter(func(h: Dictionary) -> bool: return not h.big)
	if mark >= 2:
		_clear("meadow", "")
	vaults.restore_all()
	rasgo.visible = _ending() == 2
	rasgo.position = Vector2(620, 1090)
	rasgo.face = Vector2.RIGHT
	if bits & 31 == 31:
		open = true
		door.modulate.a = 0.0
	hero.position = [spawn, Vector2(752, 1010), Vector2(752, 900), Vector2(752, 900), Vector2(752, 900), Vector2(752, 700), Vector2(752, 700), Vector2(752, 430)][mark]
	bruma.position = hero.position + Vector2(-20, 2)
	coral.position = hero.position + Vector2(18, 4)
	nix.position = hero.position + Vector2(2, 14)
	suri.position = hero.position + Vector2(-8, 20)
	trail.clear()
	stage = "free" if mark == 7 else "meadow"
	if mark == 7:
		_plant_guardian()
		heal_radius = 2300.0
		health = 1.0
	cinema = false
	focus_point = Vector2.INF
	hero.face = Vector2.UP
	hero._go("free")
	_place_camera()
	hud.say(["", "La compuerta del norte tiene cinco cavidades vacías", "Cinco cámaras, cinco sellos en la compuerta", "", "", "La compuerta está abierta", "La compuerta está abierta", "La tierra respira"][mark], 6.0)


func _joined(_who: LivingCast) -> bool:
	return stage not in ["title", "intro"]


func _tick_friends(dt: float) -> void:
	guardian.region_rect.position.x = guardian_size.x * (int(clock * 5.0) % 8)
	if rasgo.visible and not cinema:
		rasgo.travel(Vector2.ZERO, dt)
	_tick_mates(dt)
