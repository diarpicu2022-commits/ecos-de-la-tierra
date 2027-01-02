class_name LivingIce
extends LivingCave
## La cueva de hielo. El salón se resbala: Ilan sigue derecho hasta que algo lo para.
## Al norte está Rasgo y al oriente el último campamento de la Expedición Siete.

const PLACE := "res://data/world/living_ice.json"
const MOUTH := Vector2(1392, 552)
const INSIDE := Vector2(368, 44 * 32 + 602)
const RIFT := Vector2(1230, 404)  ## Afuera, junto al claro del Coloso.
const SPEED := 260.0

var glide := Vector2.ZERO
var goal := Vector2.ZERO
var slips := 0
var cage := Sprite2D.new()
var camp := Sprite2D.new()
var read := false  ## Ya se leyó la página.


func _init() -> void:
	title = "La cueva de hielo"
	motto = "El piso no se deja caminar"
	tall = 21
	wide = 24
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
	g.texture = load(ART + "ice_cave.png")
	g.position.y = off * 32
	add_child(g)
	for i in data.blocks.size():
		_thing(Sprite2D.new(), "ice_block%d" % (i % 3), at(data.blocks[i][0] + 0.5, data.blocks[i][1] + 0.85), Vector2(-22, -44), Rect2(0, 0, 44, 52))
	_thing(cage, "ice_cage", at(10.6, 3.75), Vector2(-30, -62), Rect2(0, 0, 60, 72))
	_thing(camp, "camp", at(19.7, 11.5), Vector2(-48, -62), Rect2(0, 0, 96, 72))
	world.solids.append(Vector3(camp.position.x - 14, camp.position.y - 8, 26))
	world.solids.append(Vector3(camp.position.x + 28, camp.position.y - 8, 15))
	world.solids.append(Vector3(cage.position.x, cage.position.y - 8, 22))
	for spot: Vector2 in [INSIDE, at(8.5, 10), at(14.5, 12), at(10, 3.4), at(19.6, 11.6)]:
		var l := PointLight2D.new()
		l.texture = world.glow_texture
		l.color = Color(0.72, 0.9, 1.0)
		l.energy = 0.8
		l.texture_scale = 2.0
		l.position = spot
		add_child(l)


func blocks(_p: Vector2) -> bool:
	return false


func restore(done: bool, _unused: bool) -> void:
	state = "done" if done else "new"
	if done:
		_free_cage()


func _free_cage() -> void:
	cage.visible = false
	world.solids = world.solids.filter(func(s: Vector3) -> bool: return s != Vector3(cage.position.x, cage.position.y - 8, 22))


func doors() -> void:
	var p := world.hero.position
	var way := world.hero.velocity
	if inside(p):
		if way.y > 20.0 and p.y > at(0, 19.3).y:
			world.travel(MOUTH, Vector2.DOWN)
		elif state == "done" and p.distance_to(at(13.7, 2.8)) < 24.0:
			world.travel(RIFT, Vector2.UP)
	elif way.y < -20.0 and p.y < 556.0 and p.y > 520.0 and absf(p.x - MOUTH.x) < 30.0:
		if world.mark >= 4:
			world.travel(INSIDE, Vector2.UP)
		elif world.hud.hint_time <= 0.0:
			world.hud.say("Sale agua a chorros. Mientras el hielo se derrita, por ahí no se entra", 3.0)


func tick(dt: float) -> void:
	clock += dt
	var p := world.hero.position
	if world.cinema or not inside(p):
		return
	if state == "new" and p.distance_to(cage.position) < 66.0:
		_meet()
	elif not read and p.distance_to(camp.position) < 60.0:
		_page()


# --- Hielo ---------------------------------------------------------------------

func _spot(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 22)


## Hasta dónde sigue quien se empuja en esa dirección.
func reach(from: Vector2i, way: Vector2i) -> Vector2i:
	var c := from
	while true:
		var next := world.cell(_spot(c + way))
		if next in "XF":
			return c
		c += way
		if next != "I":
			return c
	return c


## Sobre el hielo las flechas no caminan, empujan.
func steer(input: Dictionary) -> Dictionary:
	var hero := world.hero
	var here := Vector2i((hero.position / 32.0).floor())
	if world.cinema or hero.state not in ["free", "dash", "attack", "dig"]:
		return input
	if glide == Vector2.ZERO:
		if world.cell(hero.position) != "I":
			return input
		var move: Vector2 = input.get("move", Vector2.ZERO)
		if hero.velocity.length() > 20.0 and move == Vector2.ZERO:
			move = hero.velocity
		if move.length() > 0.4:
			var way := Vector2i(int(signf(move.x)), 0) if absf(move.x) > absf(move.y) else Vector2i(0, int(signf(move.y)))
			hero.face = Vector2(way)
			var to := reach(here, way)
			if to != here:
				glide = Vector2(way)
				goal = _spot(to)
				slips += 1
				hero._go("free")
				hero.velocity = Vector2.ZERO
				world.sound("dash", 1.5, -14.0)
	else:
		var p := hero.position
		var step := SPEED / 60.0
		if glide.x != 0.0:
			p = Vector2(move_toward(p.x, goal.x, step), move_toward(p.y, goal.y, 1.6))
		else:
			p = Vector2(move_toward(p.x, goal.x, 1.6), move_toward(p.y, goal.y, step))
		hero.position = p
		if int(clock * 60.0) % 3 == 0:
			world.fx.drift(p + Vector2(randf_range(-7, 7), 0), Color("#d0e2f2"), -glide * 30.0 + Vector2(0, -14), 0.5, 2, 0.0)
		if absf((goal - p).dot(glide)) < 0.5:
			glide = Vector2.ZERO
			if world.cell(p) == "I":
				world.sound("step2", 1.4, -9.0)
				world.shake(1.5)
	var out := input.duplicate()
	out.move = Vector2.ZERO
	for k in ["attack", "attack_held", "dodge", "tool"]:
		out[k] = false
	return out


# --- Historia ------------------------------------------------------------------

func _page() -> void:
	read = true
	world.focus_point = camp.position - Vector2(0, 20)
	await world.tell([
		{"who": "nix", "text": "Una carpa, una lámpara y una caja con un siete pintado a mano. Esto lleva años aquí."},
		{"who": "ilan", "text": "Hay una página suelta. Dice que el glaciar se recoge nueve metros cada año, y que en la caja siete van [color=#b8443f]las muestras del río[/color]."},
		{"who": "coral", "text": "¿Las muestras del río? ¿De mi río?"},
		{"who": "ilan", "mood": "sad", "text": "La letra se inclina hacia atrás. Mi mamá escribía así."},
		{"who": "bruma", "text": "Ilan..."},
		{"who": "ilan", "text": "La caja está vacía. Alguien se llevó lo que había."}])


func _meet() -> void:
	state = "talk"
	var rasgo := world.rasgo
	world.focus_point = cage.position - Vector2(0, 20)
	rasgo.face = world.hero.position - rasgo.position
	world.talk.picks.clear()
	await world.tell([
		{"who": "rasgo", "text": "No te molestes. El hielo me agarró las piernas y tu monstruo está ahí arriba."},
		{"who": "suri", "text": "Usted vino a buscar algo. Aquí no hay oro ni crudo."},
		{"who": "rasgo", "mood": "sad", "text": "Vine por una caja. Llegué tarde once años."},
		{"who": "coral", "text": "El hielo está pegado a la piel. Para soltarlo hay que calentarlo con las manos, y eso quema.", "options": [
			["Soltarlo, aunque me cueste un corazón.", {"who": "rasgo", "mood": "sad", "text": "Podías haber seguido. Yo habría seguido."}],
			["Dejarlo y subir por el Coloso.", {"who": "rasgo", "text": "Eso pensé. Al final todos calculamos lo mismo."}]]}])
	world.helped = world.talk.picks == [0]
	world.met = true
	if world.helped:
		await _break_out(rasgo)
	else:
		await world.tell([{"who": "rasgo", "text": "Sigue. Ya saldré por mi cuenta. La grieta de allá da al claro."}])
	state = "done"
	world.reach(5)
	world.hud.say("La grieta del oriente sube al glaciar", 6.0)


func _break_out(rasgo: LivingCast) -> void:
	var hero := world.hero
	world.cinema = true
	hero._go("talk")
	hero.hearts = maxi(1, hero.hearts - 2)
	for i in 3:
		world.sound("hit1", 1.3 + i * 0.1, -6.0)
		world.shake(2.0 + i)
		world.fx.burst(cage.position - Vector2(0, 22), [Color("#84cce0"), Color("#c0ecf0"), Color.WHITE], 14 + i * 8, 110, 90, 2)
		await world.pause(0.45)
	_free_cage()
	world.sound("cut", 0.6, -2.0)
	world.fx.burst(cage.position - Vector2(0, 26), [Color("#4c9cc4"), Color("#c0ecf0"), Color.WHITE], 46, 200, 150, 3)
	await world.pause(0.6)
	await world.tell([
		{"who": "rasgo", "mood": "sad", "text": "Había otra expedición, hace once años. [color=#b8443f]La séptima.[/color] Yo cargaba las cajas."},
		{"who": "ilan", "text": "¿Qué pasó con ellos?"},
		{"who": "rasgo", "mood": "sad", "text": "Ya hablaremos de eso. Primero sube. Si el Coloso termina de derretir esto, no va a quedar nada que contar."}])
	world.cinema = true
	hero._go("talk")
	var way := at(13.4, 3.0)
	while rasgo.position.distance_to(way) > 2.0:
		var next := rasgo.position.move_toward(way, 1.2)
		rasgo.travel(next - rasgo.position, 1.0 / 60.0)
		rasgo.position = next
		if next.distance_to(way) < 34.0:
			rasgo.modulate.a = maxf(0.0, rasgo.modulate.a - 0.04)
		await world._step()
	rasgo.visible = false
	world.cinema = false
	hero._go("free")
