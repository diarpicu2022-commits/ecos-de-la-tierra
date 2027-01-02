class_name LivingDrain
extends LivingCave
## El Desagüe Viejo. Aquí se cierra la llave con tres barreras: contener primero y absorber después.

const PLACE := "res://data/world/living_drain.json"
const MOUTH := Vector2(144, 292)
const INSIDE := Vector2(160, 42 * 32 + 494)


func _init() -> void:
	title = "El Desagüe Viejo"
	motto = "Por aquí baja todo lo de la refinería"
	tall = 18
	wide = 31
	back = INSIDE
	off = 42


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
	g.texture = load(ART + "drain.png")
	g.position.y = off * 32
	g.show_behind_parent = true  # El agua de _draw va encima del piso.
	add_child(g)
	for y: float in [4.5, 7.5, 10.5]:
		world.add_prop({"k": "drums", "x": at(13.1, 0).x, "y": at(0, y - 1.2).y, "r": 16} if y < 5.0 else {"k": "rock2", "x": at(12.6, 0).x, "y": at(0, y + 0.9).y, "r": 9})
	world.add_prop({"k": "pipe", "x": at(28.0, 0).x, "y": at(0, 8.0).y, "r": 0})
	plug.visible = false
	boulder.visible = false
	glow.texture = world.glow_texture
	glow.color = Color(0.6, 0.9, 1.0)
	glow.texture_scale = 1.6
	glow.position = at(14.4, 7.5)
	add_child(glow)
	var l := PointLight2D.new()
	l.texture = world.glow_texture
	l.color = Color(1.0, 0.84, 0.6)
	l.texture_scale = 1.3
	l.position = INSIDE
	add_child(l)
	refill()


func blocks(p: Vector2) -> bool:
	return inside(p) and p.x > at(27.0, 0).x


func refill() -> void:
	var list: Array[Vector2i] = []
	var ends: Array[Vector2i] = []
	for c: Array in data.litter:
		list.append(Vector2i(int(c[0]), int(c[1]) + off))
	for c: Array in data.goals:
		ends.append(Vector2i(int(c[0]), int(c[1]) + off))
	world.litter.lay(list, ends, 1.35)


func restore(done: bool, _has_tool: bool) -> void:
	state = "done" if done else "new"


func doors() -> void:
	var p := world.hero.position
	var way := world.hero.velocity.y
	if inside(p):
		if way > 20.0 and p.y > at(0, 15.5).y + 4.0:
			world.travel(MOUTH, Vector2.DOWN)
	elif way < -20.0 and p.y < 274.0 and p.y > 250.0 and absf(p.x - MOUTH.x) < 26.0:
		if world.mark >= 2:
			world.travel(INSIDE, Vector2.UP)
		else:
			world.hud.say("Huele fuerte. Sin barreras no sirve entrar", 3.0)


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()
	glow.color = glow.color.lerp(Color("#5c4a70") if state == "lost" else Color(0.6, 0.9, 1.0), minf(1.0, dt * 3.0))
	if not inside(world.hero.position) or world.cinema:
		return
	if state == "new" and world.hero.position.x > at(12.2, 0).x:
		_explain()
	elif state == "ready" and (clock > 14.0 or world.litter.cuts.size() > 0 and clock > 2.0):
		state = "lit"
		world.sound("roar", 1.6, -14.0)
		for d in LivingLitter.SIDES:
			world.litter.light(Vector2i(int(data.source[0]), int(data.source[1]) + off) + d)
	elif state == "lit":
		if world.litter.eaten > 0:
			_lose()
		elif not world.litter.burning():
			_win()


## La última agua limpia: una franja al occidente a donde llegan los tres canales.
func _draw() -> void:
	var bad := state == "lost"
	var r := Rect2(at(13.9, 3.6), Vector2(30, 7.9 * 32))
	draw_rect(r.grow(2), Color("#3a3044"))
	draw_rect(r, Color("#1c1726") if bad else Color("#2f7fa8"))
	for i in 18:
		var y := fposmod(i * 14.0 + clock * 16.0, r.size.y - 3.0)
		draw_rect(Rect2((r.position + Vector2(4 + (i * 7) % 18, y)).round(), Vector2(6, 1)), Color("#61557a") if bad else Color("#8cdce8"))


func _explain() -> void:
	state = "talk"
	world.focus_point = at(20, 7.5)
	await world.tell([
		{"who": "coral", "text": "Tres canales y todos caen a esta agua. Es la última limpia de la Cuenca."},
		{"who": "ilan", "text": "¿Y si la limpiamos cuando ya haya caído?"},
		{"who": "coral", "text": "Al revés no funciona nunca. Primero [color=#b8443f]contener[/color]: pones la barrera antes de que llegue. Después [color=#b8443f]absorber[/color]: cuando se llene, la usas otra vez."},
		{"who": "coral", "mood": "scared", "text": "Y no te demores. Una barrera llena también se rompe."}])
	clock = 0.0
	state = "ready"
	world.hud.say("%s pone una barrera en el canal. Llena, %s la absorbe" % [GameOptions.key_label("eco"), GameOptions.key_label("eco")], 11.0)


func _lose() -> void:
	state = "lost"
	tries += 1
	world.sound("foe_die", 0.7)
	world.shake(4.0)
	var lines: Array = [{"who": "coral", "mood": "sad", "text": "Cayó un poco. Lo saco con el balde y vuelve a bajar limpia. Otra vez."}]
	if tries >= 2:
		lines = [{"who": "coral", "text": "Los canales se juntan en el medio, pero al final cada uno llega solo. [color=#b8443f]Ponlas al final[/color] y espera ahí."}]
	await world.tell(lines)
	refill()
	clock = 0.0
	state = "ready"


func _win() -> void:
	state = "talk"
	world.focus_point = at(26, 7.5)
	await world.pause(0.8)
	world.sound("door", 0.7)
	world.shake(3.0)
	world.fx.ring(at(26.5, 7.5), 60, DesignTokens.AQUA_300, 0.6)
	await world.pause(0.9)
	await world.tell([
		{"who": "coral", "mood": "happy", "text": "¡Eso! Llave cerrada. Ahora el puente se destapa solo."},
		{"who": "ilan", "text": "¿Y el que está tapando el río?"},
		{"who": "coral", "text": "Igual. Cuando salte deja charcos que queman. Los absorbes y lo dejas sin de dónde beber."}])
	state = "done"
	world.open_gate("gate_b")
	world.hero.hearts = world.hero.max_hearts
	world.reach(3)
	world.hud.announce("Barrera Absorbente", "El puente del sur quedó libre")
