class_name LivingHold
extends LivingCave
## La Bodega de la Marea. Nix enseña a separar: mezclado es basura, separado es material.

const PLACE := "res://data/world/living_hold.json"
const MOUTH := Vector2(1008, 324)
const INSIDE := Vector2(160, 46 * 32 + 494)
const RUN := [[0, 0], [1, 0], [2, 2], [0, 1], [1, 2], [2, 1], [0, 2], [1, 1], [2, 0]]
const MISSES := 2

var bins: Array[Sprite2D] = []


func _init() -> void:
	title = "La Bodega de la Marea"
	motto = "Lo que el mar devuelve, Nix lo guarda"
	tall = 18
	wide = 31
	off = 46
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
	g.texture = load(ART + "hold.png")
	g.position.y = off * 32
	g.show_behind_parent = true
	add_child(g)
	for i in 3:
		var b := Sprite2D.new()
		_thing(b, "bins", at(13.7, LivingSort.LANES[i] + 0.3), Vector2(-24, -48), Rect2(i * 48, 0, 48, 56))
		world.solids.append(Vector3(b.position.x, b.position.y - 6, 14))
		bins.append(b)
	for p: Array in [["heap", 26.4, 3.4], ["bale", 5.0, 6.0], ["bale", 10.6, 5.7], ["nets", 19.0, 3.3]]:
		var spot := at(p[1], p[2])
		world.add_prop({"k": p[0], "x": spot.x, "y": spot.y, "r": 0 if p[0] == "nets" else 14})
	for spot: Vector2 in [INSIDE, at(20, 6), at(16, 9.2), at(25, 9.2)]:
		var l := PointLight2D.new()
		l.texture = world.glow_texture
		l.color = Color(1.0, 0.86, 0.62)
		l.energy = 0.8
		l.texture_scale = 1.7
		l.position = spot
		add_child(l)
	refill()


func blocks(p: Vector2) -> bool:
	return inside(p) and p.x > at(27.0, 0).x


func refill() -> void:
	(world.litter as LivingSort).load_belt(RUN)


func restore(done: bool, _has_tool: bool) -> void:
	state = "done" if done else "new"


func doors() -> void:
	var p := world.hero.position
	var way := world.hero.velocity.y
	if inside(p):
		if way > 20.0 and p.y > at(0, 15.5).y + 4.0:
			world.travel(MOUTH, Vector2.DOWN)
	elif way < -20.0 and p.y < 306.0 and p.y > 282.0 and absf(p.x - MOUTH.x) < 26.0:
		if world.mark >= 2:
			world.travel(INSIDE, Vector2.UP)
		else:
			world.hud.say("La bodega de Nix. Primero hay que recuperar su gancho", 3.0)


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()
	if not inside(world.hero.position) or world.cinema:
		return
	var sort := world.litter as LivingSort
	if state == "new" and world.hero.position.x > at(12.6, 0).x:
		_explain()
	elif state == "ready" and clock > 2.5:
		state = "lit"
		sort.light(Vector2i.ZERO)
	elif state == "lit":
		if sort.eaten > MISSES:
			_lose()
		elif not sort.burning():
			_win()


func _draw() -> void:
	if state != "lit":
		return
	# Cuántas van y cuántas se mezclaron, sobre los contenedores.
	var sort := world.litter as LivingSort
	for i in RUN.size():
		var c := DesignTokens.AQUA_300 if i < sort.good else DesignTokens.EMBER_500 if i >= RUN.size() - sort.eaten else Color("#4a4354")
		var p := at(17.6, 3.35) + Vector2(i * 13, 0)
		draw_rect(Rect2(p - Vector2(1, 1), Vector2(12, 12)), DesignTokens.TV_INK_0)
		draw_rect(Rect2(p, Vector2(10, 10)), c)


func _explain() -> void:
	state = "talk"
	world.focus_point = at(20, 7.5)
	await world.tell([
		{"who": "nix", "text": "Aquí todo sirve hasta que lo revuelves con lo demás. Tres carriles, tres cajones: envase, lata y hoja."},
		{"who": "ilan", "text": "¿Y si llega por donde no es?"},
		{"who": "nix", "text": "Para eso es el gancho. Párate al lado, [color=#b8443f]mira hacia arriba o hacia abajo[/color] y lo pasas al otro carril."},
		{"who": "nix", "text": "Se me perdonan dos. A la tercera ya es basura otra vez."}])
	clock = 0.0
	state = "ready"
	world.hud.say("%s pasa la pieza al carril hacia donde miras" % GameOptions.key_label("eco"), 11.0)


func _lose() -> void:
	state = "lost"
	tries += 1
	world.shake(4.0)
	(world.litter as LivingSort).going = false
	var lines: Array = [{"who": "nix", "text": "Mezclado. Lo saco a mano y vuelve a empezar. Mira el dibujo del cajón y no la pieza de al lado."}]
	if tries >= 2:
		lines = [{"who": "nix", "text": "No corras detrás de ellas. [color=#b8443f]Quédate entre dos carriles[/color] y espera a que pasen."}]
	await world.tell(lines)
	refill()
	clock = 0.0
	state = "ready"


func _win() -> void:
	state = "talk"
	world.focus_point = at(15, 7.5)
	await world.pause(0.6)
	world.sound("door", 0.8)
	world.shake(3.0)
	await world.tell([
		{"who": "nix", "mood": "happy", "text": "Separado en la fuente. Mezclado es basura, separado es material."},
		{"who": "ilan", "text": "El Gólem es todo lo mezclado junto."},
		{"who": "nix", "text": "Y se cierra como un candado. [color=#b8443f]Solo queda abierto un momento, justo después de golpear.[/color]"},
		{"who": "nix", "text": "Con lo que salió de aquí hago palanca y destapo el puente."}])
	state = "done"
	world.open_gate("gate_b")
	world.hero.hearts = world.hero.max_hearts
	world.reach(3)
	world.hud.announce("Separación en la Fuente", "El puente del río quedó libre")
