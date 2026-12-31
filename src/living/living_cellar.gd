class_name LivingCellar
extends LivingCave
## La bodega de semillas del abuelo de Suri. De aquí salen las tres semillas y afuera se rotan las nueve parcelas.
## Estados: new, seeds, talk, ready, lit, lost, done.

const PLACE := "res://data/world/living_cellar.json"
const MOUTH := Vector2(80, 414)
const INSIDE := Vector2(160, 44 * 32 + 494)

var season := 1
var jars: Array[Sprite2D] = []


func _init() -> void:
	title = "La bodega del abuelo"
	motto = "Lo que la Compañía no supo que compraba"
	tall = 18
	wide = 21
	off = 44
	back = INSIDE


func build() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(PLACE))
	off = int(data.offset)
	var full: int = world.cells[0].length()
	while world.cells.size() < off:
		world.cells.append("X".repeat(full))
	for row: String in data.cells:
		world.cells.append(row + "X".repeat(full - row.length()))
	var g := Sprite2D.new()
	g.centered = false
	g.texture = load(ART + "cellar.png")
	g.position.y = off * 32
	add_child(g)
	for i in 3:
		var j := Sprite2D.new()
		_thing(j, "jars", at(12.2 + i * 1.6, 5.3), Vector2(-24, -52), Rect2(i * 48, 0, 48, 60))
		world.solids.append(Vector3(j.position.x, j.position.y - 6, 15))
		jars.append(j)
	for p: Array in [["sacks", 7.2, 5.2], ["rock2", 16.6, 7.5]]:
		var spot := at(p[1], p[2])
		world.add_prop({"k": p[0], "x": spot.x, "y": spot.y, "r": 18 if p[0] == "sacks" else 11})
	for spot: Vector2 in [INSIDE, at(8, 6.5), at(13.8, 6)]:
		var l := PointLight2D.new()
		l.texture = world.glow_texture
		l.color = Color(1.0, 0.86, 0.62)
		l.energy = 0.85
		l.texture_scale = 1.7
		l.position = spot
		add_child(l)


func blocks(_p: Vector2) -> bool:
	return false


func restore(done: bool, has_seeds: bool) -> void:
	state = "done" if done else "seeds" if has_seeds else "new"
	if done:
		(world.litter as LivingBeds).finish()


func doors() -> void:
	var p := world.hero.position
	var way := world.hero.velocity.y
	if inside(p):
		if way > 20.0 and p.y > at(0, 15.5).y + 4.0:
			world.travel(MOUTH, Vector2.DOWN)
	elif way < -20.0 and p.y < 400.0 and p.y > 376.0 and absf(p.x - MOUTH.x) < 26.0:
		if world.mark >= 2 or world.mark == 1 and not world.foes.any(func(f: LivingFoe) -> bool: return f.get_meta("group") == "meadow"):
			world.travel(INSIDE, Vector2.UP)
		elif world.mark == 1:
			world.hud.say("La bodega de Suri. Primero hay que sacar las plagas de las parcelas", 3.0)


func tick(dt: float) -> void:
	clock += dt
	if world.cinema:
		return
	var beds := world.litter as LivingBeds
	var p := world.hero.position
	if state == "new" and inside(p) and p.distance_to(jars[1].position) < 46.0:
		_take_seeds()
	elif state == "seeds" and LivingBeds.field().grow(6.0).has_point(p):
		_explain()
	elif state == "ready" and clock > 1.0:
		state = "lit"
		beds.sow(1)
	elif state == "lit":
		if beds.solved():
			beds.going = false
			_harvest()
		elif beds.eaten > 0:
			_lose()


func _take_seeds() -> void:
	state = "talk"
	world.focus_point = jars[1].position
	await world.tell([
		{"who": "suri", "text": "La Compañía compró la tierra y nunca preguntó qué había debajo. Mi abuelo tampoco les dijo."},
		{"who": "ilan", "text": "Tres tinajas. ¿Todavía nacen?"},
		{"who": "suri", "mood": "happy", "text": "Nacen. El maíz sube, el fríjol se le trepa y la calabaza tapa el suelo para que no se seque."},
		{"who": "nix", "text": "Tres piezas distintas que se sostienen solas. Eso sí es buena ingeniería."},
		{"who": "suri", "mood": "sad", "text": "En la pared hay dos apellidos tallados. [color=#b8443f]El mío y el de los vecinos del pozo.[/color] Esto era de las dos casas."}])
	state = "seeds"
	world.sound("door", 1.3)
	world.fx.burst(jars[1].position - Vector2(0, 40), [Color("#ffdc60"), Color("#d8483c"), Color("#ffb460")], 24, 90, 120)
	world.reach(2)
	world.hud.announce("Semillas de Suri", "Maíz, fríjol y calabaza")
	world.hud.say("Las nueve parcelas están abajo, junto a la entrada", 8.0)


func _explain() -> void:
	state = "talk"
	world.focus_point = LivingBeds.field().get_center()
	await world.tell([
		{"who": "suri", "text": "Aquí hubo maíz treinta años. A la tierra le hicieron siempre la misma pregunta y se cansó de contestar."},
		{"who": "suri", "text": "Son dos reglas. [color=#b8443f]Ninguna parcela repite lo que ya tuvo[/color] y [color=#b8443f]ninguna queda junto a otra igual[/color]."},
		{"who": "bruma", "text": "¿Y si nos equivocamos?"},
		{"who": "suri", "text": "Vuelve el cogollero. Donde todo es igual, él pasa caminando de una mata a la otra. El letrero dice qué hubo antes."}])
	clock = 0.0
	season = 1
	state = "ready"
	world.hud.say("%s siembra la parcela que pisas. Otro toque cambia la semilla" % GameOptions.key_label("eco"), 11.0)


func _lose() -> void:
	state = "lost"
	tries += 1
	world.shake(4.0)
	world.sound("foe_die", 0.7)
	for i in 9:
		world.fx.burst(LivingBeds.spot(i) + LivingBeds.FACE, [Color("#94b050"), Color("#86643f")], 6, 80, 60)
	var lines: Array = [{"who": "suri", "text": "Llegó antes de que termináramos y se lo comió. Queda semilla. Otra vez, y miren a los lados antes de sembrar."}]
	if tries >= 2 and season == 1:
		lines = [{"who": "suri", "text": "Ya hay una de fríjol en la esquina. Las de al lado, calabaza. Y así, [color=#b8443f]como un tablero[/color]."}]
	elif tries >= 2:
		lines = [{"who": "suri", "text": "Donde hubo fríjol va maíz. Donde hubo calabaza va fríjol. [color=#b8443f]El tablero se queda, cambian las fichas.[/color]"}]
	await world.tell(lines)
	(world.litter as LivingBeds).again()
	state = "lit"


func _harvest() -> void:
	state = "talk"
	world.focus_point = LivingBeds.field().get_center()
	world.sound("heal", 1.0, -6.0)
	for i in 9:
		world.fx.burst(LivingBeds.spot(i) + LivingBeds.FACE, [Color("#ffdc60"), Color("#ffb460"), Color.WHITE], 8, 90, 100)
	await world.pause(1.0)
	if season == 1:
		await world.tell([
			{"who": "suri", "mood": "happy", "text": "Primera cosecha. Ahora viene lo que nadie hizo aquí en treinta años. Se cambia todo de sitio."},
			{"who": "coral", "text": "¿Otra vez las nueve? ¡Si ya quedaron bonitas!"},
			{"who": "suri", "text": "Por eso mismo. Ya puede volver el maíz, pero [color=#b8443f]miren el letrero[/color]. Dice qué hubo en cada una."}])
		season = 2
		(world.litter as LivingBeds).sow(2)
		state = "lit"
		return
	await world.tell([
		{"who": "suri", "mood": "happy", "text": "Fríjol que alimenta el suelo, calabaza que lo tapa. Ninguna repite, ninguna manda."},
		{"who": "ilan", "text": "¿Y lo que hay en el campo grande?"},
		{"who": "suri", "text": "El Espectro hace lo contrario, se copia. [color=#b8443f]Mientras quede una copia, él se rehace.[/color] Primero los ecos."},
		{"who": "bruma", "text": "Miren el puente. Las raíces agarraron la tierra y el viento ya no trae más rastrojo."}])
	state = "done"
	world.open_gate("gate_b")
	world.hero.hearts = world.hero.max_hearts
	world.reach(3)
	world.hud.announce("Rotación de Cultivos", "El puente de la quebrada quedó libre")
