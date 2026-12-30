class_name LivingCave
extends Node2D
## La Raíz Hueca. Aquí se consigue la azada y se aprende la Línea Cortafuegos salvando un brote.

const DATA := "res://data/world/living_cave.json"
const ART := "res://assets/world/living/"
const DOOR_WEST := Vector2(144, 318)   ## Afuera, bajo la pared del occidente.
const DOOR_EAST := Vector2(1232, 322)  ## Afuera, en el claro de la Llama.
const IN_WEST := Vector2(192, 1786)
const IN_EAST := Vector2(800, 1756)

var world: LivingForest
var title := "La Raíz Hueca"
var motto := "Huele a tierra mojada"
var tall := 19
var wide := 30
var back := IN_WEST  ## Dónde se levanta Ilan si cae adentro.
var data: Dictionary
var off := 40
var chest := Sprite2D.new()
var sprout := Sprite2D.new()
var plug := Sprite2D.new()
var boulder := Sprite2D.new()
var glow := PointLight2D.new()
var state := "new"  ## new, hoe, ready, lit, lost, done
var clock := 0.0
var tries := 0
var plug_life := 2
var warned := false


func build() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	off = int(data.offset)
	while world.cells.size() < off:
		world.cells.append("X".repeat(46))
	for row: String in data.cells:
		world.cells.append(row + "X".repeat(46 - row.length()))
	var g := Sprite2D.new()
	g.centered = false
	g.texture = load(ART + "cave.png")
	g.position.y = off * 32
	add_child(g)
	_thing(chest, "chest", at(6.5, 5.9), Vector2(-18, -28), Rect2(0, 0, 36, 34))
	_thing(sprout, "sprout", at(24.5, 8.7), Vector2(-32, -48), Rect2(0, 0, 64, 56))
	_thing(plug, "roots", at(12.5, 7.6), Vector2(-46, -60), Rect2(0, 0, 92, 72))
	_thing(boulder, "boulder", at(25.0, 13.7), Vector2(-38, -48), Rect2(0, 0, 76, 60))
	for r: Array in data.rocks:
		var p := {"k": "rock%d" % int(r[2]), "x": (r[0] + 0.5) * 32.0, "y": (r[1] + off + 0.8) * 32.0, "r": 11}
		world.add_prop(p)
	world.solids.append(Vector3(chest.position.x, chest.position.y - 5, 13))
	world.solids.append(Vector3(sprout.position.x, sprout.position.y - 6, 9))
	glow.texture = world.glow_texture
	glow.color = Color(0.72, 1.0, 0.7)
	glow.energy = 0.9
	glow.position = sprout.position - Vector2(0, 14)
	add_child(glow)
	for door in [IN_WEST + Vector2(0, 20), IN_EAST + Vector2(0, 20)]:
		var l := PointLight2D.new()
		l.texture = world.glow_texture
		l.color = Color(1.0, 0.84, 0.6)
		l.energy = 0.9
		l.texture_scale = 1.3
		l.position = door
		add_child(l)


func _thing(s: Sprite2D, file: String, where: Vector2, shift: Vector2, region: Rect2) -> void:
	s.texture = load(ART + file + ".png")
	s.region_enabled = true
	s.region_rect = region
	s.centered = false
	s.offset = shift
	s.position = where
	world.things.add_child(s)


func at(x: float, y: float) -> Vector2:
	return Vector2(x, y + off) * 32.0


func inside(p: Vector2) -> bool:
	return p.y > off * 32.0


func blocks(p: Vector2) -> bool:
	return plug.visible and Rect2(at(12, 5.5), Vector2(32, 96)).has_point(p) or boulder.visible and Rect2(at(23.6, 12.9), Vector2(96, 38)).has_point(p)


func refill() -> void:
	var list: Array[Vector2i] = []
	for c: Array in data.litter:
		list.append(Vector2i(int(c[0]), int(c[1]) + off))
	var ends: Array[Vector2i] = [Vector2i(24, 7 + off), Vector2i(23, 8 + off), Vector2i(24, 9 + off)]
	world.litter.lay(list, ends, 1.7)


func restore(done: bool, has_hoe: bool) -> void:
	state = "done" if done else "hoe" if has_hoe else "new"
	chest.region_rect.position.x = 36 if has_hoe else 0
	sprout.region_rect.position.x = 64 if done else 0
	plug.visible = not done
	boulder.visible = not done
	if not done:
		refill()


## Las bocas de la cueva: se entra caminando hacia ellas y se sale igual.
func doors() -> void:
	var p := world.hero.position
	var way := world.hero.velocity.y
	if inside(p):
		if way > 20.0 and p.x < 400.0 and p.y > at(0, 16.5).y + 6.0:
			world.travel(DOOR_WEST, Vector2.DOWN)
		elif way > 20.0 and p.x > 600.0 and p.y > at(0, 15.5).y:
			world.travel(DOOR_EAST, Vector2.DOWN)
	elif way < -20.0 and p.y < 302.0 and p.y > 280.0:
		if absf(p.x - DOOR_WEST.x) < 26.0 and world.mark >= 3:
			world.travel(IN_WEST, Vector2.UP)
		elif absf(p.x - DOOR_EAST.x) < 26.0 and state == "done" and world.stage != "boss":
			world.travel(IN_EAST, Vector2.UP)


func tick(dt: float) -> void:
	clock += dt
	glow.energy = 0.8 + sin(clock * 2.0) * 0.14
	sprout.modulate = sprout.modulate.lerp(Color("#6a5560") if state == "lost" else Color.WHITE, minf(1.0, dt * 4.0))
	if not inside(world.hero.position):
		return
	if state in ["ready", "lit"] and randf() < 0.4:
		world.fx.drift(source() + Vector2(randf_range(-9, 9), 4), [DesignTokens.EMBER_300, DesignTokens.EMBER_500].pick_random(), Vector2(0, -26), 0.8, 2, 3.0)
	if world.cinema:
		return
	var p := world.hero.position
	if state == "new" and p.distance_to(chest.position) < 32.0:
		_open_chest()
	elif state == "hoe" and p.x > at(15.2, 0).x:
		_meet_sprout()
	elif state == "ready" and (clock > 12.0 or not world.litter.cuts.is_empty() and clock > 1.0):
		state = "lit"
		world.litter.light(Vector2i(int(data.source[0]), int(data.source[1]) + off))
		for d in LivingLitter.SIDES:
			world.litter.light(Vector2i(int(data.source[0]), int(data.source[1]) + off) + d)
	elif state == "lit":
		if world.litter.eaten > 0:
			_lose()
		elif not world.litter.burning():
			_win()


func source() -> Vector2:
	return LivingLitter.center(Vector2i(int(data.source[0]), int(data.source[1]) + off))


## Un golpe de azada: la maraña cede en dos y la hojarasca se vuelve zanja.
func dig(p: Vector2) -> bool:
	if plug.visible and p.distance_to(plug.position - Vector2(0, 14)) < 46.0:
		plug_life -= 1
		world.fx.burst(plug.position - Vector2(0, 24), [Color("#64423c"), Color("#9c705a"), Color("#e8a850")], 18, 130, 90, 2)
		world.sound("cut", 0.7, -5.0)
		world.shake(3.0)
		if plug_life <= 0:
			plug.visible = false
			world.sound("door", 1.2)
		return true
	return false


func _open_chest() -> void:
	state = "hoe"
	chest.region_rect.position.x = 36
	world.sound("door", 1.3)
	world.fx.burst(chest.position - Vector2(0, 20), [DesignTokens.EMBER_300, Color.WHITE], 22, 90, 120)
	refill()
	await world.tell([
		{"who": "bruma", "mood": "happy", "text": "¡La azada de mi abuela! Con esa cuidaba el monte."},
		{"who": "ilan", "text": "¿Una azada contra un incendio?"},
		{"who": "bruma", "text": "Ella decía que al fuego no se le pega. [color=#b8443f]Se le quita la comida.[/color]"}])
	world.reach(4)
	world.hud.announce("Azada de Bruma", "Abre zanjas y corta raíces secas")
	world.hud.say("%s usa la azada. Prueba con la maraña del oriente" % GameOptions.key_label("eco"), 8.0)


func _meet_sprout() -> void:
	state = "talk"
	world.focus_point = sprout.position
	await world.tell([
		{"who": "bruma", "mood": "sad", "text": "Mira ese brote. Es lo último verde que queda aquí abajo."},
		{"who": "ilan", "text": "Y esa brasa va a despertar. Toda la hojarasca lleva hasta él."},
		{"who": "bruma", "text": "El fuego camina por las hojas. Donde hay tierra pelada, [color=#b8443f]no pasa[/color]."}])
	clock = 0.0
	state = "ready"
	world.hud.say("%s abre una zanja en las hojas. Solo aguantan tres" % GameOptions.key_label("eco"), 9.0)


func _lose() -> void:
	state = "lost"
	tries += 1
	world.sound("foe_die", 0.7)
	world.shake(4.0)
	var lines: Array = [{"who": "bruma", "text": "Se cerró, pero sigue vivo. El techo ya está soltando más hojas. Otra vez."}]
	if tries >= 2:
		lines = [{"who": "bruma", "text": "Todos los caminos salen de la brasa y todos llegan al brote. Corta [color=#b8443f]donde son menos[/color]."}]
	await world.tell(lines)
	refill()
	clock = 0.0
	state = "ready"


func _win() -> void:
	state = "talk"
	world.focus_point = sprout.position
	await world.pause(0.7)
	sprout.region_rect.position.x = 64
	world.sound("heal", 1.0, -4.0)
	world.fx.ring(sprout.position - Vector2(0, 16), 70, DesignTokens.VITAL_300, 0.7)
	world.fx.burst(sprout.position - Vector2(0, 26), [DesignTokens.VITAL_300, Color.WHITE], 36, 150, 120, 2)
	await world.pause(1.0)
	await world.tell([
		{"who": "bruma", "mood": "happy", "text": "¿Viste? No tocamos el fuego. Le quitamos lo que iba a comer."},
		{"who": "ilan", "mood": "happy", "text": "Una línea cortafuegos. Eso mismo hay que hacerle a la Llama."}])
	state = "done"
	boulder.visible = false
	world.sound("slam", 1.1, -6.0)
	world.shake(5.0)
	world.fx.burst(boulder.position - Vector2(0, 14), [Color("#70637c"), Color("#b0a4b8")], 30, 160, 110, 3)
	world.open_gate("gate_b")
	world.hero.hearts = world.hero.max_hearts
	world.reach(5)
	world.hud.announce("Línea Cortafuegos", "La raíz abrió una salida al oriente")
