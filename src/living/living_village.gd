class_name LivingVillage
extends LivingForest
## Valdehoja. De aquí sale Ilan y aquí se vuelve: el pueblo reverdece con cada región sana.
## Marcas: 1 Yara ya habló con Ilan, 7 se vio el final. Lo demás va en `bits` (ver LivingErrands).

const FACE := Vector2(0, 34)
const TREE := Vector2(656, 664)
const RINGS := [0.0, 250.0, 380.0, 520.0, 700.0, 960.0, 2300.0]
const GRID := Vector2(736, 30)          ## Esquina de la acequia.
const PIECE := 40
const BELL_AT := Vector2(992, 176)
const YARD := Vector2(1440, 660)
const TUNES := [[1, 3, 2], [2, 4, 1, 3], [3, 1, 4, 2, 4]]
## Piezas de la acequia: 1 es codo. Y el giro en que cada una lleva el agua a la salida, −1 si no importa.
const BENDS := [[0, 1, 1, 1, 0], [1, 0, 0, 0, 1], [0, 1, 1, 1, 1]]
const FIRST := [[0, 3, 1, 2, 0], [1, 1, 1, 1, 0], [0, 1, 3, 2, 2]]
## Cada guerra de la ceiba y cada prueba de la cancha, por oleadas.
const SIEGE := [["leaper", "leaper", "frog"], ["bag", "crab", "drum", "crab"], ["worm", "sack", "echo", "worm"], ["ember", "frost", "leaper", "bag", "frost"]]
const TRIALS := [[["leaper", "leaper", "frog"], ["spitter", "frog", "frog"]], [["crab", "crab", "bag", "drum"], ["worm", "sack", "worm"], ["spitter", "drum", "crab", "echo"]], [["frost", "frost", "ember"], ["echo", "echo", "bag", "sack"], ["frost", "ember", "worm", "drum", "echo"]]]

var folk := {}  ## Quién es cada quien: nombre → LivingCast.
var near := ""  ## Con quién se puede hablar ahora.
var healed := 0
var turns: Array = []
var wet_now := {}
var bells: Sprite2D
var ringing := 0.0
var tune: Array = []
var heard := 0
var round_at := 0
var playing := false
var tolls: Array[AudioStreamPlayer] = []
var wave := 0
var waves: Array = []
var fight := ""  ## siege o trial.
var trial := 0
var tree_life := 14.0
var hold := {}
var art := {}
var roll: LivingCredits
var beds := Node2D.new()
var tip := Node2D.new()
var seeds := 0


func _init() -> void:
	region = "village"
	data_path = "res://data/world/living_village.json"
	ground_art = "village"
	arena = Rect2(390, 500, 540, 330)
	boss_home = TREE
	spawn = Vector2(656, 760)
	big_heart = Vector2.INF
	tool_mark = 99
	cave = LivingVoid.new()
	gloom = Color(0.80, 0.74, 0.84)
	cover = Vector2.ZERO


func _build_actors() -> void:
	hero.world = self
	hero.position = spawn
	things.add_child(hero)
	boss = LivingRoot.new()
	boss.world = self
	boss.position = TREE
	things.add_child(boss)
	bells = Sprite2D.new()
	bells.texture = load(ART + "bells.png")
	bells.region_enabled = true
	bells.region_rect = Rect2(0, 0, 120, 74)
	bells.centered = false
	bells.offset = Vector2(-60, -66)
	bells.position = BELL_AT
	things.add_child(bells)
	solids.append(Vector3(BELL_AT.x - 50, BELL_AT.y - 4, 6))
	solids.append(Vector3(BELL_AT.x + 50, BELL_AT.y - 4, 6))
	art = {"canal": load(ART + "canal.png")}
	for k: String in ["dry", "maize", "bean", "squash"]:
		art[k] = load(ART + "bed_%s.png" % k)
	beds.z_index = 0
	beds.draw.connect(_draw_beds)
	add_child(beds)
	ground.set_shader_parameter("calm", 1.0)
	tip.z_index = 6
	tip.material = CanvasItemMaterial.new()
	tip.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	tip.draw.connect(_draw_tip)
	add_child(tip)
	for i in 4:
		var v := AudioStreamPlayer.new()
		v.stream = _toll(392.0 * pow(2.0, [0, 4, 7, 12][i] / 12.0))
		v.bus = GameAudio.BUS_EFFECTS
		v.volume_db = -7.0
		add_child(v)
		tolls.append(v)
	for q: Array in [[bruma, "bruma"], [tito, "tito"], [rasgo, "rasgo"], [soldier, "soldado"]]:
		q[0].setup(q[1])
		folk[q[1]] = q[0]
	for r in FIRST:
		turns.append(r.duplicate())


## Una campana de bronce: parciales que no son armónicos y se apagan a su ritmo.
func _toll(f: float) -> AudioStreamWAV:
	var data := PackedByteArray()
	var n := 30000
	data.resize(n * 2)
	for i in n:
		var t := i / 22050.0
		var s := 0.0
		for q: Array in [[0.5, 0.25, 1.6], [1.0, 0.45, 2.6], [1.19, 0.2, 3.4], [2.0, 0.22, 5.0], [2.74, 0.12, 8.0]]:
			s += sin(TAU * f * q[0] * t) * q[1] * exp(-t * q[2])
		data.encode_s16(i * 2, int(s * minf(1.0, i / 60.0) * 15000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	return w


func _muster() -> Array[LivingCast]:
	return [bruma, _new("coral"), _new("nix"), _new("suri")]


func _new(who: String) -> LivingCast:
	if not folk.has(who):
		folk[who] = LivingCast.new().setup(who)
	return folk[who]


func _done(land: String) -> bool:
	return LivingSave.region(land).mark == 7


func _air(_well := false) -> String:
	return "music_village" if LivingErrands.healed() > 0 else "music_village_sick"


func _healed_region(land: String) -> bool:
	return LivingSave.region(land).helped


## Quién vive hoy en el pueblo y dónde se para.
func _settle() -> void:
	var list := [["yara", Vector2(560, 236), true], ["aurelio", Vector2(230, 640), true], ["rosa", Vector2(850, 590), true], ["julian", Vector2(918, 214), true], ["pescadora", Vector2(990, 650), true],
		["tito", Vector2(700, 770), _done("forest")], ["bruma", Vector2(1380, 580), _done("forest")], ["coral", Vector2(700, 200), _done("basin")], ["nix", Vector2(884, 780), _done("coast")], ["suri", Vector2(620, 1010), _done("plain")],
		["soldado", Vector2(172, 420), _done("forest") and _healed_region("forest")], ["capataz", Vector2(420, 1010), _done("basin") and _healed_region("basin")], ["nino_costa", Vector2(760, 800), _done("coast")],
		["campesina", Vector2(900, 1010), _done("plain")], ["nina_llanura", Vector2(740, 850), _done("plain")], ["abuela_paramo", Vector2(500, 560), _done("peak")], ["calderero", Vector2(960, 580), _done("peak") and _healed_region("peak")],
		["rasgo", Vector2(1450, 330), _done("crypt") and mark >= 7 and LivingSave.kindness() >= 4]]
	for q: Array in list:
		var c := _new(q[0])
		if c.get_parent() == null:
			things.add_child(c)
		c.position = q[1]
		c.visible = q[2]


func actor(who: String) -> Node2D:
	return hero if who == "ilan" else folk.get(who)


func _people() -> Array:
	var out: Array = folk.values().filter(func(c: LivingCast) -> bool: return c.visible)
	return out


## Los niños juegan. Los demás respiran y miran a quien pasa.
func _tick_friends(dt: float) -> void:
	for who: String in folk:
		var c: LivingCast = folk[who]
		if not c.visible or fight != "" and _joined(c):
			continue
		if who in ["tito", "nino_costa", "nina_llanura"] and fight == "" and not cinema and near != who:
			var i := ["tito", "nino_costa", "nina_llanura"].find(who)
			var a := clock * 0.55 + i * 0.7
			var to := Vector2(656 + cos(a) * 128.0, 690 + sin(a) * 92.0)
			var step := (to - c.position).limit_length(82.0 * dt)
			for other: String in ["tito", "nino_costa", "nina_llanura"]:  # Se rodean en vez de montarse uno en otro.
				var gap: Vector2 = c.position - folk[other].position
				if other != who and folk[other].visible and gap.length() < 40.0:
					step += (gap + Vector2(0.1, 0.0)).normalized().rotated(0.6) * (40.0 - gap.length()) * 5.0 * dt
			step = slide(c.position, step.limit_length(96.0 * dt)) - c.position
			c.travel(step, dt)
			c.position += step
			continue
		if hero.position.distance_to(c.position) < 90.0:
			c.face = hero.position - c.position
		c.travel(Vector2.ZERO, dt)
	_tick_mates(dt)


func _joined(who: LivingCast) -> bool:
	return fight != "" and who.visible


func _tick_mates(dt: float) -> void:
	if fight != "":
		super(dt)


# --- Entrada -----------------------------------------------------------------------

func _enter(walking: bool) -> void:
	healed = LivingErrands.healed()
	seeds = LivingErrands.seeds()
	super(walking)
	if mark >= 1:
		_welcome()


func _opening() -> void:
	_settle()
	_grow_to(0)
	cinema = true
	hero._go("talk")
	hero.position = Vector2(600, 250)
	hero.face = Vector2.LEFT
	focus_point = TREE - Vector2(0, 60)
	camera.position = focus_point
	hud.announce("Valdehoja", "Donde el río nace limpio y ya no llega")
	await _wait(2.6)
	focus_point = Vector2(560, 180)
	await _wait(1.4)
	focus_point = Vector2.INF
	if LivingSave.region("forest").mark == 0:
		await _story([
			{"who": "yara", "text": "Mira el semillero, Ilan. Es lo único verde que queda en Valdehoja."},
			{"who": "ilan", "text": "Las terrazas se secan, y el río huele a hierro. ¿Qué está pasando?"},
			{"who": "yara", "mood": "sad", "text": "La tierra no enferma sola. Alguien la exprimió durante generaciones."},
			{"who": "yara", "text": "La [color=#b8443f]Compañía Áurea[/color]. Sus fuegos, su crudo, su basura. Tus papás fueron a buscar la prueba y no volvieron."},
			{"who": "ilan", "text": "Entonces iré a buscar dónde empieza el daño, y lo pararé."},
			{"who": "yara", "mood": "happy", "text": "Ve por la senda del norte, al Bosque. Y habla antes con los vecinos. A nadie le sobra un amigo."}])
	else:
		await _story([
			{"who": "yara", "mood": "happy", "text": "¡Ilan! Mi ave me contó todo lo que has hecho. Ven, que aquí también hace falta tu mano."}])
	cinema = false
	stage = "free"
	reach(1)
	_say_keys()


func _say_keys() -> void:
	hud.say("%s para hablar   La senda del norte sube al Bosque   %s abre la pausa" % [GameOptions.key_label("eco"), GameOptions.key_label("notebook")], 8.0)


func restore(d: Dictionary) -> void:
	mark = d.mark
	hero.max_hearts = d.max_hearts
	hero.hearts = hero.max_hearts
	_settle()
	hero.position = spawn
	_grow_to((bits >> LivingErrands.GROWN) & 7)
	if bits & LivingErrands.CANAL:
		_flood()
	stage = "free"
	cinema = false
	focus_point = Vector2.INF
	hero._go("free")
	_place_camera()


func _back_door() -> Vector2:
	return Vector2(160, 60) if came == "forest" else spawn


func _grow_to(n: int) -> void:
	heal_radius = RINGS[clampi(n, 0, 6)]
	health = clampf(n / 6.0, 0.0, 1.0)
	tone.color = gloom.lerp(DAY, health)


## Al volver con una región más, el verde avanza a la vista de todos.
func _welcome() -> void:
	var was := (bits >> LivingErrands.GROWN) & 7
	if healed <= was:
		return
	bits = bits & ~(7 << LivingErrands.GROWN) | healed << LivingErrands.GROWN
	if healed == 6 and mark < 7:
		_save()
		await _finale(was)
		return
	cinema = true
	hero._go("talk")
	await _wait(0.8)
	await _bloom(was, healed)
	if was == 0:
		_play_music(_air())
	await _story([[
		{"who": "yara", "text": "El Bosque volvió a beber. Miren la ceiba, le salieron hojas. Ahora la Cuenca de Alquitrán, bajando por el oriente del Bosque."}],
		[{"who": "yara", "text": "El río baja más claro. Allá abajo queda la Costa Quebrada. Pregunta por Amparo, la hermana de Marina."}],
		[{"who": "yara", "text": "Esa placa que hallaron es de la expedición de tus papás, Ilan. Sigue a la Llanura."}, {"who": "yara", "mood": "scared", "text": "Y cuidado. La Compañía ya sabe de dónde sales. Anoche rondaron la ceiba."}],
		[{"who": "yara", "text": "Queda una raíz, la más fría. La Cumbre está al sur de la Llanura. Abríguense."}],
		[{"who": "yara", "text": "Las cinco raíces beben, y aun así algo tira de ellas desde abajo. Entra a la Cripta por la Cumbre."}, {"who": "yara", "text": "Ninguno de ustedes puede solo con eso. Vayan los cinco y usen todo lo que aprendieron."}]][clampi(healed - 1, 0, 4)])
	_save()


func _bloom(a: int, b: int) -> void:
	focus_point = TREE - Vector2(0, 50)
	await _wait(1.0)
	sound("heal", 0.9, -5.0)
	var from: float = RINGS[a]
	for i in 121:
		var k := smoothstep(0.0, 1.0, i / 120.0)
		heal_radius = lerpf(from, RINGS[b], k)
		health = lerpf(a / 6.0, b / 6.0, k)
		tone.color = gloom.lerp(DAY, health)
		if i % 2 == 0 and heal_radius < 900.0:
			var q := randf() * TAU
			fx.drift(TREE + Vector2(cos(q), sin(q)) * heal_radius, [DesignTokens.VITAL_300, Color.WHITE, DesignTokens.EMBER_300].pick_random(), Vector2(0, -30), 0.9, 2, 4.0)
		await _step()
	focus_point = Vector2.INF


# --- Conversaciones -------------------------------------------------------------------

func _nearest() -> String:
	var best := ""
	var low := 48.0
	for who: String in folk:
		var c: LivingCast = folk[who]
		if c.visible and c.position.distance_to(hero.position) < low:
			low = c.position.distance_to(hero.position)
			best = who
	return best


func _triggers() -> void:
	near = ""
	if cinema or stage != "free" or hero.state != "free":
		return
	near = _nearest()
	var p := hero.position
	if p.y < 40.0 and p.x < 210.0 and hero.velocity.y < -10.0:
		_cross("res://scenes/living_forest.tscn")


## La tecla de acción: hablar, girar una piedra, tocar una campana o leer el tablón.
func _act() -> void:
	var p := hero.position
	if _bell_near(p) >= 0:
		_strike(_bell_near(p))
	elif near != "":
		folk[near].face = p - folk[near].position
		hero.face = folk[near].position - p
		_talk_to(near)
	elif _tile(p) != Vector2i(-1, -1):
		_turn(_tile(p))
	elif p.distance_to(Vector2(467, 600)) < 46.0:
		_notice()


func _hint() -> String:
	var p := hero.position
	if _bell_near(p) >= 0:
		return "Tocar"
	if near != "":
		return "Hablar"
	if _tile(p) != Vector2i(-1, -1) and bits & LivingErrands.CANAL == 0:
		return "Girar"
	return "Leer" if p.distance_to(Vector2(467, 600)) < 46.0 else ""


func _talk_to(who: String) -> void:
	for i in LivingErrands.LIST.size():
		if LivingErrands.LIST[i].who == who and bits & (LivingErrands.GIVEN << i) == 0:
			_errand(i)
			return
	match who:
		"yara":
			_yara()
		"bruma", "coral", "nix", "suri":
			_friend(who)
		_:
			_story([{"who": who, "text": _chat(who)}])


func _chat(who: String) -> String:
	var n := healed
	return {
		"aurelio": "Las cabras bajaron solas al río. Yo también probé. Sabe a cuando era niño." if n >= 2 else "El río bajaba claro cuando yo era niño. Ahora ni las cabras lo beben.",
		"rosa": "Tomate, albahaca y cempasúchil en la misma cama. ¡Y ni un gusano! Llévate un pan.",
		"julian": "Con el aire frío la campana suena de aquí a la costa. Escúchala esta noche.",
		"pescadora": "Mi hermana dice que volvieron las tortugas. Mañana mismo me voy a verlas.",
		"tito": "¿Venciste al monstruo de fuego? ¿Y ahora es un árbol? ¡Yo quiero subirme!",
		"soldado": "Me diste tu agua y no me conocías. Ahora cuido la senda, por si alguien llega con sed.",
		"capataz": "Treinta años abriendo pozos. Hoy tapé el primero y dormí como un niño.",
		"nino_costa": "¡Aquí el agua no pica! ¿Y no hay olas? ¿Ni una?",
		"campesina": "Traje fríjol, ahuyama y paciencia. De lo tercero hay que sembrar más.",
		"nina_llanura": "¡Te gano hasta la ceiba! Bueno, si me das ventaja.",
		"abuela_paramo": "Bajé a ver a dónde llegaba mi agua. Llega lejos, mijo. Llega lejísimos.",
		"calderero": "Doña Rosa necesita quien le cuide el horno. De fuego algo sé, y este no le hace daño a nadie.",
		"rasgo": "Volví a la Llanura. Sembré fríjol donde estaba el pozo. Suri dice que lo hice mal, y se quedó a ayudar."}.get(who, "Buen día, Ilan.")


func _errand(i: int) -> void:
	var e: Dictionary = LivingErrands.LIST[i]
	var who: String = e.who
	if bits & (LivingErrands.ASKED << i) == 0:
		await _story([
			[{"who": "tito", "text": "Oye, si vuelves al Bosque... Mi cometa se fue volando y cayó pasando la cabaña."}, {"who": "ilan", "text": "¿Cómo es?"}, {"who": "tito", "mood": "happy", "text": "Roja, con una cola larguísima. Y es [wave amp=14 freq=7]muy[/wave] necia. Si la ves, no la asustes."}],
			[{"who": "aurelio", "text": "Se me perdió una cabra en la Cuenca. Volvió sola, pero sin el cencerro."}, {"who": "aurelio", "mood": "sad", "text": "Era de mi papá. Si lo oyes sonar cerca de la casa vieja, tráemelo. Se encuentra con la oreja, no con el ojo."}],
			[{"who": "pescadora", "text": "Mi hermana Amparo y yo nos llamábamos con una caracola. La escondimos de niñas en la Costa."}, {"who": "pescadora", "text": "Entre las palmas, bajando a la playa. Si nadie se mudó adentro, ahí sigue."}],
			[{"who": "rosa", "text": "Antes el pan lo hacíamos con maíz criollo, de todos los colores. Ya nadie siembra ese."}, {"who": "rosa", "text": "Dicen que en la Llanura quedó una mata viva entre las secas, al occidente. Con una mazorca me basta."}],
			[{"who": "julian", "text": "Subí a la Cumbre de joven y dejé allá mi flauta de caña, cerca del río helado."}, {"who": "julian", "text": "No la necesito. Pero me gustaría oírla una vez más. El viento todavía la toca, dicen."}]][i])
		bits |= LivingErrands.ASKED << i
		_save()
		hud.say("Encargo anotado. Lo ves en la pausa, en Encargos", 5.0)
		return
	if LivingSave.region(e.land).bits & LivingErrands.FOUND == 0:
		await _story([{"who": who, "text": ["¿Y mi cometa? Seguro está en el Bosque, cerca de la cabaña.", "La Cuenca queda pasando el Bosque. Ve con calma y con la oreja abierta.", "Entre las palmas de la Costa. Ojalá siga ahí.", "En la Llanura, por el occidente. Busca la que se mueva distinto.", "La flauta quedó en la Cumbre, cerca del agua. Déjate llevar por el silbido."][i]}])
		return
	await _story([
		[{"who": "tito", "mood": "happy", "text": "¡Mi cometa! Y ni un hueco tiene. Toma, esto lo guardaba para el recreo."}],
		[{"who": "aurelio", "text": "Mira cómo suena todavía. Con esto la encuentro hasta en la niebla. Ven, te enseño a pisar como mis cabras."}],
		[{"who": "pescadora", "mood": "happy", "text": "Es esta. Todavía tiene la marca que le hicimos. Se sopla girando, así. Llega más lejos."}],
		[{"who": "rosa", "mood": "happy", "text": "¡Morada, roja y amarilla! La mitad para sembrar y la otra mitad para ti, hecha pan."}],
		[{"who": "julian", "text": "Hinchada por el frío y sigue afinada. Escuchen esta los cinco. Se toca respirando a la vez."}]][i])
	bits |= LivingErrands.GIVEN << i
	if i == 0:
		hero.max_hearts += 2
	hero.hearts = hero.max_hearts
	_save()
	gifts = LivingErrands.gifts()
	sound("heal", 1.2, -5.0)
	fx.ring(hero.body(), 44, DesignTokens.EMBER_300)
	hud.announce(e.gift.split(".")[0], e.gift.split(".")[1].strip_edges() if "." in e.gift else "Tito dice que era su mejor canica")


func _yara() -> void:
	talk.picks.clear()
	var ready := 0
	for i in 4:
		if bits & (LivingErrands.BEDS << i) == 0 and seeds >= (i + 1) * 5:
			ready = i + 1
			break
	if ready > 0:
		bits |= LivingErrands.BEDS << (ready - 1)
		await _story([[
			{"who": "yara", "mood": "happy", "text": "Cinco semillas antiguas. Creí que ya no quedaban. Esta cama es maíz de tu bisabuela."}],
			[{"who": "yara", "text": "Diez. Este fríjol se llamaba corteza. Quien lo comía aguantaba los golpes."}],
			[{"who": "yara", "text": "Quince. Ahuyama de cuello largo. Tu mamá plantó la primera terraza con ella."}],
			[{"who": "yara", "mood": "happy", "text": "Veinte. No falta ninguna, Ilan. Ya no hay que buscarlas. Ahora hay que repartirlas."}]][ready - 1])
		hero.hearts = hero.max_hearts
		_save()
		gifts = LivingErrands.gifts()
		sound("heal", 1.0, -5.0)
		hud.announce(["Cama de maíz", "Corteza", "Cama de ahuyama", "El semillero completo"][ready - 1], ["El semillero ya se ve desde la plaza", "Después de un golpe tardas más en volver a sentir otro", "Las abejas encontraron el camino", "Hay para sembrar las cinco tierras"][ready - 1])
		return
	var places: Array = LivingSave.REGIONS.filter(func(n: String) -> bool: return n != "village" and LivingSave.region(n).mark >= 1)
	if places.is_empty():
		_story([{"who": "yara", "text": "La senda del norte sube al Bosque de las Cenizas. Mi ave te seguirá. No vayas solo."}])
		return
	var options: Array = places.map(func(n: String) -> Array: return [LivingErrands.NAMES[n], {"who": "yara", "text": "Agárrate del canasto y no mires abajo."}])
	options.append(["Hoy me quedo aquí.", {"who": "yara", "text": "Bien hecho. También hay que saber quedarse."}])
	await _story([{"who": "yara", "text": "Llevas %d de 20 semillas. Mi ave conoce el camino. ¿A dónde?" % seeds, "options": options}])
	var k: int = talk.picks[0]
	if k < places.size():
		sound("bird", 0.7, -4.0)
		_cross("res://scenes/living_%s.tscn" % places[k])


## Cada compañero tiene algo que decir cuando ya pasó lo peor.
func _friend(who: String) -> void:
	var i := ["bruma", "coral", "nix", "suri"].find(who)
	if who == "bruma" and _next_trial() >= 0 and bits & (LivingErrands.MEND << i):
		_offer_trial()
		return
	if bits & (LivingErrands.MEND << i) == 0:
		talk.picks.clear()
		await _story([
			[{"who": "bruma", "text": "Dormí aquí tres noches y las tres me desperté a apagar el fogón. Ya estaba apagado."}, {"who": "ilan", "text": "¿Extrañas el Bosque?"}, {"who": "bruma", "mood": "sad", "text": "Extraño a mi abuela. Ella decía que un bosque no se cuida mirando el humo, sino mirando las semillas."}, {"who": "bruma", "text": "Al otro lado del río hay una cancha. ¿Entrenamos? Quiero que los cinco nos movamos como uno."}],
			[{"who": "coral", "text": "Yo cerraba llaves, ¿sabes? Doce horas al día. La que nunca pude cerrar fue la de mi casa."}, {"who": "coral", "mood": "sad", "text": "Mi papá trabajó en ese pozo hasta que no pudo respirar. Él no era malo. Tenía cuatro hijos."}, {"who": "ilan", "text": "Mira esta acequia. No tiene llave."}, {"who": "coral", "mood": "happy", "text": "¡Tiene piedras! Las giras y el agua escoge. Ven, te ayudo a leerlas."}],
			[{"who": "nix", "text": "No me mires así. Estoy arreglando la balanza de Rosa. Lleva siete años pesando de más y nadie le dijo."}, {"who": "ilan", "text": "Tú sí."}, {"who": "nix", "text": "A mí me botaron de tres pueblos por decir. En este me dieron sopa."}, {"who": "nix", "mood": "happy", "text": "La hice sonar otra vez, por cierto. A la campana chica. Si alguien pregunta, fue el viento."}],
			[{"who": "suri", "text": "Esta tierra es buena. Le falta descanso, como a todos."}, {"who": "suri", "mood": "sad", "text": "Cuando nos quitaron la finca, mi abuelo se echó un puñado de tierra al bolsillo. Lo enterramos con ella."}, {"who": "ilan", "text": "¿Y si la siembras aquí?"}, {"who": "suri", "text": "Eso estoy haciendo. Un surco para él y otro para el que venga."}]][i])
		bits |= LivingErrands.MEND << i
		_save()
		return
	_story([{"who": who, "text": ["Ya no me despierto por el humo. Me despiertan las gallinas, que es peor.", "Hoy no cerré ninguna llave. Hoy abrí cuatro.", "Le puse rueditas al horno. Rosa dice que no. El horno dice que sí.", "Tres semillas juntas, siempre. Una sola se cansa."][i]}])


func _notice() -> void:
	var n := healed
	if n >= 3 and bits & LivingErrands.CEIBA == 0:
		talk.picks.clear()
		await _story([{"who": "ilan", "text": "«La Compañía viene esta noche por la ceiba. Quien pueda, que se quede.»", "options": [
			["Esta noche me quedo.", {"who": "ilan", "text": "Que vengan. La ceiba no está sola."}],
			["Todavía no. Voy a prepararme.", {"who": "ilan", "text": "Vuelvo antes de que oscurezca."}]]}])
		if talk.picks[0] == 0:
			_siege()
		return
	var lines := ["Se busca cabra. No muerde. Miente.", "Acequia tapada. Preguntar en la terraza.", "Campanas flojas. Julián sabe la tonada."]
	_story([{"who": "ilan", "text": "«%s»" % (lines[n % 3] if n < 6 else "Se busca quien quiera sembrar. Hay semillas para todos.")}])


# --- La acequia ---------------------------------------------------------------------------

func _tile(p: Vector2) -> Vector2i:
	var c := Vector2i(((p - Vector2(0, 4) - GRID) / PIECE).floor())
	return c if bits & LivingErrands.CANAL == 0 and Rect2i(0, 0, 5, 3).has_point(c) else Vector2i(-1, -1)


func _turn(c: Vector2i) -> void:
	turns[c.y][c.x] = (turns[c.y][c.x] + 1) % 4
	sound("step2", 0.6, -5.0)
	fx.burst(GRID + Vector2(c) * PIECE + Vector2(20, 20), [Color("#a89a8c"), Color("#e0d6c4")], 6, 50, 40)
	_trace()
	if wet_now.has(Vector2i(-1, 2)):
		_water_runs()


## Bocas de una piedra: 0 arriba, 1 derecha, 2 abajo, 3 izquierda.
func _mouths(c: Vector2i) -> Array:
	var r: int = turns[c.y][c.x]
	return [r % 4, (r + 1) % 4] if BENDS[c.y][c.x] else [r % 4, (r + 2) % 4]


## El agua entra por la derecha de la primera fila y sigue mientras las bocas se encuentren.
func _trace() -> void:
	const WAY := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	wet_now.clear()
	var c := Vector2i(4, 0)
	var enter := 1
	for i in 20:
		if c == Vector2i(-1, 2):
			wet_now[c] = i
			return
		if not Rect2i(0, 0, 5, 3).has_point(c) or not enter in _mouths(c) or wet_now.has(c):
			return
		wet_now[c] = i
		var m := _mouths(c)
		var out: int = m[1] if m[0] == enter else m[0]
		c += WAY[out]
		enter = (out + 2) % 4


func _flood() -> void:
	turns = [[0, 1, 2, 1, 1], [0, 0, 0, 0, 0], [1, 3, 0, 3, 0]]
	_trace()


func _water_runs() -> void:
	bits |= LivingErrands.CANAL
	cinema = true
	hero._go("talk")
	sound("heal", 0.8, -4.0)
	focus_point = Vector2(700, 130)
	for i in 100:
		fx.drift(Vector2(randf_range(490, 940), randf_range(60, 150)), [DesignTokens.AQUA_300, Color.WHITE].pick_random(), Vector2(0, -20), 0.8, 2, 3.0)
		await _step()
	focus_point = Vector2.INF
	cinema = false
	hero.hearts = hero.max_hearts
	_save()
	gifts = LivingErrands.gifts()
	hud.announce("El agua escoge", "Los enemigos sueltan más corazones")
	await _wait(2.5)
	await _story([{"who": "yara", "mood": "happy", "text": "¡Suena! Hacía once años que esa acequia no sonaba."}])


# --- Las campanas --------------------------------------------------------------------------

func _bell_near(p: Vector2) -> int:
	if absf(p.y - BELL_AT.y - 12) > 24.0:
		return -1
	for i in 4:
		if absf(p.x - (BELL_AT.x - 34 + i * 23)) < 11.0:
			return i
	return -1


func _ring(i: int) -> void:
	bells.region_rect.position.x = (i + 1) * 120
	ringing = 0.28
	tolls[i].play()
	fx.ring(BELL_AT + Vector2(-34 + i * 23, -36), 16, DesignTokens.EMBER_300)


## Julián toca una tonada y se repite. Son tres, cada una más larga.
func _strike(i: int) -> void:
	_ring(i)
	if bits & LivingErrands.BELLS or playing:
		return
	if tune.is_empty():
		if healed < 2:
			hud.say("La cuerda está floja. Julián espera a que el aire se limpie un poco más", 3.0)
			return
		_play_tune()
		return
	if tune[heard] != i + 1:
		hud.say("Esa no era. Escucha otra vez", 2.5)
		_play_tune()
		return
	heard += 1
	if heard < tune.size():
		return
	round_at += 1
	tune = []
	if round_at < TUNES.size():
		await _wait(0.7)
		_play_tune()
		return
	bits |= LivingErrands.BELLS
	hero.hearts = hero.max_hearts
	_save()
	gifts = LivingErrands.gifts()
	await _wait(0.8)
	hud.announce("Toque de alba", "Los compañeros se levantan antes cuando caen")
	await _wait(1.5)
	await _story([{"who": "julian", "mood": "happy", "text": "Así sonaba. Tu papá la tocaba los domingos, y siempre se equivocaba en la tercera."}])


func _play_tune() -> void:
	playing = true
	tune = TUNES[round_at]
	heard = 0
	hud.say("Escucha la tonada y repítela", 3.0)
	await _wait(1.0)
	for i: int in tune:
		_ring(i - 1)
		await _wait(0.62 if not GameOptions.calm_combat else 0.9)
	playing = false


# --- La noche de la ceiba y la cancha ----------------------------------------------------------

func _gather(at: Vector2) -> void:
	hold.clear()
	for who: String in ["bruma", "coral", "nix", "suri"]:
		var c: LivingCast = folk[who]
		hold[who] = c.position
		if c.visible:
			c.position = at + Vector2(hold.size() * 22 - 50, 26)
	trail.clear()


func _siege() -> void:
	dark = 1.0
	cinema = true
	hero._go("talk")
	await _wait(1.0)
	hero.position = Vector2(656, 740)
	_gather(hero.position)
	for who: String in folk:
		if not who in ["bruma", "coral", "nix", "suri"]:
			folk[who].set_meta("seen", folk[who].visible)
			folk[who].visible = false
	_place_camera()
	tone.color = Color(0.50, 0.46, 0.72)
	health = 0.0  # De noche no hay rayos de sol.
	tree_life = 14.0
	wave = 0
	waves = SIEGE
	fight = "siege"
	dark = 0.0
	_play_music("music_boss")
	hud.announce("La noche de la ceiba", "Cuatro oleadas. Que ninguna llegue al tronco")
	await _wait(2.4)
	hero._go("free")
	cinema = false
	_next_wave()


func _next_trial() -> int:
	for i in 3:
		if bits & (LivingErrands.TRIAL << i) == 0:
			return i if healed >= [1, 3, 5][i] else -1
	return -1


func _offer_trial() -> void:
	trial = _next_trial()
	talk.picks.clear()
	await _story([{"who": "bruma", "text": "La prueba %d. Hay %d tandas y pelean todos. ¿Vamos?" % [trial + 1, TRIALS[trial].size()], "options": [
		["Vamos.", {"who": "bruma", "mood": "happy", "text": "Míralos a ellos, no a tus pies."}], ["En otro momento.", {"who": "bruma", "text": "La cancha no se va a ningún lado."}]]}])
	if talk.picks[0] != 0:
		return
	hero.position = YARD + Vector2(0, 30)
	_gather(hero.position)
	wave = 0
	waves = TRIALS[trial]
	fight = "trial"
	_play_music("music_boss")
	hud.announce("Prueba %d de la cancha" % (trial + 1), "Peleen como uno")
	await _wait(1.6)
	_next_wave()


func _next_wave() -> void:
	var at := TREE if fight == "siege" else YARD
	var list: Array = waves[wave]
	for i in list.size():
		var a := TAU * i / list.size() + wave * 0.7
		var p := at + Vector2(cos(a) * (236.0 if fight == "siege" else 130.0), sin(a) * (128.0 if fight == "siege" else 84.0))
		for k in 24:
			if open_at(p):
				break
			p = p.move_toward(at + Vector2(0, 60), 10.0)
		_foe(p, list[i], "wave")
		foes[-1].home = at + Vector2(cos(a), sin(a) * 0.6) * (30.0 if fight == "siege" else 60.0)
		fx.burst(p, [Color("#8a6ab8"), Color("#3a2c58")], 18, 90, 60)
	sound("foe_leap", 0.6)
	hud.say("Tanda %d de %d" % [wave + 1, waves.size()], 2.5)


func _group_down(group: String) -> void:
	if group != "wave" or fight == "":
		return
	wave += 1
	if wave < waves.size():
		_drop(hero.position + Vector2(24, 0))
		await _wait(1.6)
		if fight != "" and foes.is_empty():
			_next_wave()
		return
	var what := fight
	await _wait(1.0)
	_peace()
	hero.hearts = hero.max_hearts
	if what == "siege":
		bits |= LivingErrands.CEIBA
		hero.max_hearts = mini(20, hero.max_hearts + 2)
		hero.hearts = hero.max_hearts
		_save()
		hud.announce("La ceiba sigue en pie", "Un corazón más, de parte de todo el pueblo")
		await _wait(1.6)
		await _story([
			{"who": "aurelio", "text": "Oímos todo desde las casas. Mañana salimos nosotros también."},
			{"who": "yara", "mood": "happy", "text": "Vinieron por un árbol y encontraron un pueblo."}])
	else:
		bits |= LivingErrands.TRIAL << trial
		_save()
		gifts = LivingErrands.gifts()
		hud.announce(["Primera prueba", "Segunda prueba", "Filo de guayacán"][trial], ["El grupo ya sabe esperarse", "Nadie pegó solo", "Tu tercer golpe hace más daño"][trial])
		await _wait(1.6)
		await _story([{"who": "bruma", "text": ["Nos faltó aire y nos sobró maña. Así se empieza.", "¿Viste a Nix? Esperó. ¡Nix esperó!", "Mi abuela decía que un palo se rompe y un manojo no. Ya somos manojo."][trial]}])


## El pueblo vuelve a su rutina.
func _peace() -> void:
	fight = ""
	for f: LivingFoe in foes.duplicate():
		foes.erase(f)
		f.queue_free()
	shots.clear()
	for who: String in folk:
		if folk[who].has_meta("seen"):
			folk[who].visible = folk[who].get_meta("seen")
			folk[who].remove_meta("seen")
	for who: String in hold:
		folk[who].position = hold[who]
	_grow_to((bits >> LivingErrands.GROWN) & 7)
	_play_music(_air())


## Lo que llega al tronco lo golpea.
func _tick_siege(dt: float) -> void:
	for f in foes:
		var to := TREE - f.position
		if to.length() < 62.0 and f.state in ["roam", "leap"]:
			tree_life -= dt * 0.55
			if int(clock * 4.0) != int((clock - dt) * 4.0):
				fx.burst(TREE + Vector2(-to.normalized().x * 20.0, -20), [Color("#a09080"), Color("#66a044")], 4, 60, 50)
				sound("hit1", 0.7, -14.0)
	if tree_life <= 0.0:
		_lost("La ceiba perdió una rama. Mañana lo intentan otra vez")


func _lost(text: String) -> void:
	cinema = true
	hero._go("talk")
	dark = 1.0
	await _wait(1.2)
	_peace()
	hero.position = spawn
	hero.hearts = hero.max_hearts
	_place_camera()
	dark = 0.0
	cinema = false
	hero._go("free")
	hud.say(text, 5.0)


func fallen() -> void:
	if fight != "":
		_lost("Hoy no. Descansa, que ellos te esperan")
	else:
		await super()


func _refuge() -> Vector2:
	return spawn


# --- El final ---------------------------------------------------------------------------------

func _finale(was: int) -> void:
	cinema = true
	hero._go("talk")
	stage = "feast"
	var ring := ["yara", "aurelio", "rosa", "julian", "pescadora", "tito", "bruma", "coral", "nix", "suri", "nino_costa", "campesina", "nina_llanura", "abuela_paramo"]
	for i in ring.size():
		var a := PI * (0.02 + 0.96 * i / (ring.size() - 1.0))
		folk[ring[i]].visible = true
		folk[ring[i]].position = TREE + Vector2(cos(a) * 190.0, 30.0 + sin(a) * 104.0)
		folk[ring[i]].face = TREE - folk[ring[i]].position
	hero.position = TREE + Vector2(0, 84)
	hero.face = Vector2.UP
	_place_camera()
	await _wait(1.0)
	await _bloom(was, 6)
	hud.announce("Valdehoja", "La tierra respira")
	await _wait(3.0)
	var n := LivingSave.kindness()
	if n >= 4:
		rasgo.visible = true
		rasgo.position = TREE + Vector2(-250, 60)
		await _story([
			{"who": "rasgo", "text": "No sabía si venir. Traje lo que les debía."},
			{"who": "suri", "text": "¿Sembraste el fríjol donde estaba el pozo?"},
			{"who": "rasgo", "mood": "sad", "text": "Sí. Quedó torcido."},
			{"who": "suri", "mood": "happy", "text": "Entonces mañana voy y lo enderezamos."}])
	elif n >= 2:
		await _story([
			{"who": "yara", "text": "Llegó mi ave con una carta. Es de Rasgo."},
			{"who": "ilan", "text": "«Ilan, te debía una respuesta. Tus papás hallaron la verdad del río. Te mando su diario con el ave.»"},
			{"who": "ilan", "mood": "sad", "text": "La última página dice mi nombre."}])
	else:
		await _story([
			{"who": "yara", "text": "Encontraron este diario en la oficina de Rasgo. Es de tus papás. Él lo tuvo once años y no lo quemó."},
			{"who": "ilan", "mood": "sad", "text": "Pudo habérmelo dicho. Y yo pude habérselo preguntado."}])
	await _story([
		{"who": "ilan", "mood": "sad", "text": "«Si lees esto, ya eres más alto que la mesa. El agua no es de quien la guarda. Vuelve a casa y siembra.»"},
		{"who": "yara", "text": "Ninguno lo hizo solo, y ninguno lo hizo de una vez. Así se cura la tierra."},
		{"who": "ilan", "text": "¿Y si vuelve a enfermar?"},
		{"who": "yara", "mood": "happy", "text": "Entonces volveremos a sembrar. Ven, que el semillero ya no cabe en el jardín."}])
	cinema = true
	hero._go("talk")
	for i in 260:
		for who: String in ring:
			folk[who].pose("jump" if (i / 18 + who.length()) % 3 == 0 else "idle", (i / 7) % 5 if (i / 18 + who.length()) % 3 == 0 else i / 16 % 2)
		if i % 5 == 0:
			fx.drift(TREE + Vector2(randf_range(-240, 240), randf_range(-160, 100)), [DesignTokens.EMBER_300, DesignTokens.BLOOM_300, Color.WHITE].pick_random(), Vector2(randf_range(-8, 8), 26), 2.4, 2, 8.0)
		if i == 60:
			for k in 4:
				tolls[k].play()
		await _step()
	mark = 7
	_save()
	roll = LivingCredits.new()
	roll.good = n >= 4
	hud.add_child(roll)
	await roll.finished
	roll.queue_free()
	_settle()
	stage = "free"
	cinema = false
	hero.position = spawn
	hero._go("free")
	hud.say("Gracias por jugar. El pueblo y las cinco tierras siguen abiertos", 8.0)


# --- Pulso y dibujo -----------------------------------------------------------------------------

func _read() -> Dictionary:
	var d := super()
	if d.get("tool", false) or d.get("confirm", false):
		if not cinema and stage == "free" and fight == "" and hero.state == "free" and hud.black < 0.4 and not talk.visible:
			d["tool"] = false
			d["confirm"] = false
			_act()
	return d


func _tick_air(dt: float) -> void:
	super(dt)
	ringing -= dt
	if ringing <= 0.0:
		bells.region_rect.position.x = 0
	beds.queue_redraw()
	tip.queue_redraw()
	if fight == "siege" and not cinema:
		_tick_siege(dt)


func _tick_heal(_dt: float) -> void:
	pass


## La tecla y lo que hace, sobre la cabeza de Ilan. Solo cuando hay algo que hacer ahí.
func _draw_tip() -> void:
	if cinema or stage != "free" or fight != "" or hero.state != "free":
		return
	var what := _hint()
	if what == "":
		return
	var key := GameOptions.key_label("eco")
	var kw := TvFrame.width(hud.font, key) + 8.0
	var w := kw + TvFrame.width(hud.font, what) + 12.0
	var at := (hero.position + Vector2(-w / 2.0, -74.0)).round()
	tip.draw_rect(Rect2(at, Vector2(w, 16)), DesignTokens.TV_INK_0)
	tip.draw_rect(Rect2(at + Vector2(1, 1), Vector2(kw, 14)), DesignTokens.EMBER_300)
	tip.draw_string(hud.font, at + Vector2(5, 12), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DesignTokens.TV_INK_0)
	tip.draw_string(hud.font, at + Vector2(kw + 6, 12), what, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DesignTokens.ASH_050)


func _draw_beds() -> void:
	# La acequia, con el agua hasta donde llega.
	beds.draw_rect(Rect2(GRID.x + 200, GRID.y + 13, 156, 14), Color("#2c2428"))
	beds.draw_rect(Rect2(GRID.x + 200, GRID.y + 15, 156, 10), Color("#2f8ca4"))
	for i in 6:
		beds.draw_rect(Rect2(GRID.x + 206 + fmod(i * 26.0 - clock * 22.0 + 260.0, 146.0), GRID.y + 17 + i % 3 * 3, 7, 1), Color("#8cdce0"))
	var out: bool = wet_now.has(Vector2i(-1, 2))
	beds.draw_rect(Rect2(500, GRID.y + 93, GRID.x - 500, 14), Color("#2c2428"))
	beds.draw_rect(Rect2(500, GRID.y + 95, GRID.x - 500, 10), Color("#2f8ca4") if out else Color("#5c4438"))
	for y in 3:
		for x in 5:
			var c := Vector2i(x, y)
			var at := GRID + Vector2(c) * PIECE
			beds.draw_set_transform(at + Vector2(20, 20), turns[y][x] * PI / 2.0)
			beds.draw_texture_rect_region(art.canal, Rect2(-20, -20, 40, 40), Rect2(BENDS[y][x] * 40, 40 if wet_now.has(c) else 0, 40, 40))
	beds.draw_set_transform(Vector2.ZERO)
	var c := _tile(hero.position)
	if c != Vector2i(-1, -1) and not cinema and stage == "free":
		beds.draw_rect(Rect2(GRID + Vector2(c) * PIECE + Vector2(1, 1), Vector2(38, 38)), DesignTokens.EMBER_300, false, 2.0)
	for i in 4:
		var kind := "dry"
		if bits & (LivingErrands.BEDS << i):
			kind = ["maize", "bean", "squash", "maize"][i]
		elif i == 0:
			kind = "bean"
		beds.draw_texture(art[kind], Vector2(486 + i * 60, 42) - Vector2(6, 0))


func _draw_under() -> void:
	super()
	if fight == "siege":
		under.draw_set_transform(TREE, 0.0, Vector2(1.0, 0.55))
		under.draw_arc(Vector2.ZERO, 66.0, 0, TAU, 40, Color(DesignTokens.EMBER_300, 0.6), 2.0)
		under.draw_set_transform(Vector2.ZERO)
