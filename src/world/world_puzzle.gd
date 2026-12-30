class_name WorldPuzzle
extends Node

## El puzzle de una región: el ensayo de su contramedida, en el mundo y sin
## presión (guía, parte 7). Resolverlo es el Conocimiento Ambiental que desbloquea
## la habilidad eco de esa región.
##
## Cinco reglas, una por región (`data/world/puzzles.json`):
## - `firebreak` (Bosque): se despejan `clears` matas y el fuego avanza por las que
##   quedan. Si llega al nido, vuelve a empezar.
## - `push` (Cuenca): se empujan las barreras hasta cerrar el canal.
## - `sort` (Costa): cada fardo, a su contenedor. En el equivocado, vuelve a su sitio.
## - `crops` (Llanura): ninguna parcela repite el maíz ni el cultivo de al lado.
## - `cover` (Cumbre): tres mantos que tapan toda la roca oscura.
##
## Se enseña por disposición y no con carteles. `fails` cuenta los atascos: al
## tercero, `WorldStory` pide la pista en diálogo.

signal solved
signal failed(count: int)
signal said(text: String)

const DIR := "res://assets/sprites/world/story/"
## Cuadros empujando contra una pieza antes de que se mueva.
const PUSH_HOLD := 8
const DUR_FIRE_STEP := 0.16
const CROPS := ["maize", "bean", "squash"]
const KIND := {"p": "plastic", "m": "metal", "c": "paper"}
const NEIGHBORS := [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]

var world: WorldRoot = null
var type := ""
var origin := Vector2i.ZERO
var size := Vector2i.ZERO
var data := {}
var fails := 0
var is_solved := false
var busy := false
## Casilla del puzzle -> lo que hay: `{kind, sprite, body, value}`.
var pieces := {}
## Lo que está debajo y no se mueve: huecos, contenedores.
var ground := {}
var uses := 0

var _hold := 0


func setup(p_world: WorldRoot, p_data: Dictionary) -> void:
	world = p_world
	data = p_data
	type = data["type"]
	origin = Vector2i(int(data["origin"][0]), int(data["origin"][1]))
	size = Vector2i(str(data["rows"][0]).length(), data["rows"].size())
	# El decorado suelto que cayera dentro se aparta: ahí solo hay lo que responde.
	for child in world.entities.get_children():
		if child is Sprite2D and child.has_meta("decor_id"):
			var c := MapMonster.cell_of(Vector2i(child.position)) - origin
			if Rect2i(Vector2i.ZERO, size).has_point(c):
				child.visible = false
	reset()


func _exit_tree() -> void:
	_clear()


func reset() -> void:
	_clear()
	uses = 0
	for y in size.y:
		for x in size.x:
			_place(Vector2i(x, y), str(data["rows"][y])[x])
	if type == "cover":
		_refresh_heat()


func _clear() -> void:
	for group in [pieces, ground]:
		for p in group.values():
			for node in [p["sprite"], p["body"]]:
				if is_instance_valid(node):
					node.queue_free()
		group.clear()


func _place(c: Vector2i, ch: String) -> void:
	if ch == ".":
		return
	if ch == "*":
		_add(pieces, c, "post", "post", true)
		return
	match type:
		"firebreak":
			match ch:
				"F": _add(pieces, c, "source", "ember", true)
				"N": _add(pieces, c, "nest", "nest", true)
				"r": _add(pieces, c, "rock", "rock", true)
				"b": _add(pieces, c, "brush", "brush", false, true)
		"push":
			match ch:
				"o": _add(pieces, c, "box", "boom", true)
				"s": _add(ground, c, "slot", "boom_slot", false, true)
				"r": _add(pieces, c, "rock", "rock", true)
		"sort":
			if ch == "r":
				_add(pieces, c, "rock", "rock", true)
			elif KIND.has(ch):
				_add(pieces, c, "box", "bale_" + KIND[ch], true)
				pieces[c]["value"] = KIND[ch]
				pieces[c]["home"] = c
			else:
				var kind: String = KIND[ch.to_lower()]
				_add(ground, c, "bin", "bin_" + kind, true)
				ground[c]["value"] = kind
		"crops":
			var crop := "maize" if ch == "1" else "bean"
			_add(pieces, c, "plot" if ch == "1" else "fixed", "plot_" + crop, false, true)
			pieces[c]["value"] = crop
		"cover":
			if ch == "x":
				_add(pieces, c, "hot", "hot", false, true)
			else:
				_add(pieces, c, "cover", "cover_off", false, true)
			pieces[c]["value"] = false


func _add(group: Dictionary, c: Vector2i, kind: String, art: String, solid: bool, flat := false) -> void:
	var sprite := Sprite2D.new()
	sprite.centered = false
	sprite.set_meta("flat", flat)
	world.entities.add_child(sprite)
	var body: StaticBody2D = null
	if solid:
		body = StaticBody2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2.ONE * DesignTokens.TILE_SIZE
		var collider := CollisionShape2D.new()
		collider.shape = shape
		body.add_child(collider)
		world.solids.add_child(body)
	group[c] = {"kind": kind, "sprite": sprite, "body": body, "value": null}
	_art(group[c], art)
	_move(group[c], c)


func _art(piece: Dictionary, art: String) -> void:
	piece["art"] = art
	piece["sprite"].texture = load(DIR + art + ".png")


## Lo plano se ordena por su borde de arriba, para quedar siempre bajo los pies.
func _move(piece: Dictionary, c: Vector2i) -> void:
	var sprite: Sprite2D = piece["sprite"]
	var tex := sprite.texture.get_size()
	var feet := Vector2(WorldRoot.feet_of(origin + c))
	if sprite.get_meta("flat"):
		sprite.position = feet - Vector2(0, DesignTokens.TILE_SIZE)
		sprite.offset = Vector2(-tex.x / 2, DesignTokens.TILE_SIZE - tex.y).round()
	else:
		sprite.position = feet
		sprite.offset = Vector2(-tex.x / 2, -tex.y).round()
	if piece["body"] != null:
		piece["body"].position = feet - Vector2(0, DesignTokens.TILE_SIZE / 2.0)


# --- Lo que hace el jugador ------------------------------------------------------

## Qué diría la ayuda sobre la casilla del mundo `cell`, o "" si ahí no hay nada
## que responda.
func prompt(cell: Vector2i) -> String:
	if is_solved or busy:
		return ""
	var p: Dictionary = pieces.get(cell - origin, {})
	match p.get("kind", ""):
		"post": return "Volver a empezar"
		"brush": return "Despejar (%d)" % (int(data["clears"]) - uses)
		"box": return "Empujar"
		"plot": return "Sembrar otra cosa"
		"cover": return "Recoger" if p["value"] else "Desplegar (%d)" % (int(data["covers"]) - _covers_on())
	return ""


## `confirm` sobre la casilla `cell` del mundo. Devuelve si había algo que hacer.
func use(cell: Vector2i) -> bool:
	if prompt(cell) == "":
		return false
	var c := cell - origin
	var p: Dictionary = pieces[c]
	match p["kind"]:
		"post":
			GameAudio.play("ui_cancel")
			_fail()
			reset()
		"brush":
			uses += 1
			GameAudio.play("dodge")
			p["kind"] = "cleared"
			_art(p, "cleared")
			if uses >= int(data["clears"]):
				_burn()
		"box":
			push(c, world.body.facing)
		"plot":
			uses += 1
			GameAudio.play("push")
			p["value"] = CROPS[(CROPS.find(p["value"]) + 1) % CROPS.size()]
			_art(p, "plot_" + p["value"])
			if _crops_rotated():
				_solve()
			elif uses % int(data["uses"]) == 0:
				_fail()
		"cover":
			if not p["value"] and _covers_on() >= int(data["covers"]):
				GameAudio.play("ui_denied")
				said.emit("Solo hay %d mantos. Recoge uno antes." % int(data["covers"]))
				return true
			p["value"] = not p["value"]
			GameAudio.play("push")
			_art(p, "cover_on" if p["value"] else "cover_off")
			_refresh_heat()
			if _all_cool():
				_solve()
			elif _covers_on() >= int(data["covers"]):
				_fail()
	return true


## Se empuja andando contra la pieza, sin tecla aparte.
func _physics_process(_delta: float) -> void:
	if is_solved or busy or world == null or not world.body.input_enabled or not (type in ["push", "sort"]):
		return
	var d := PlayerBody.read_direction()
	var c := MapMonster.cell_of(Vector2i(world.body.global_position)) + d - origin
	if absi(d.x) + absi(d.y) != 1 or world.body.last_step != Vector2i.ZERO \
			or pieces.get(c, {}).get("kind", "") != "box":
		_hold = 0
		return
	_hold += 1
	if _hold >= PUSH_HOLD:
		_hold = 0
		push(c, d)


## Empuja la pieza de `c` una casilla hacia `d`. Devuelve si se movió.
func push(c: Vector2i, d: Vector2i) -> bool:
	if absi(d.x) + absi(d.y) != 1 or pieces.get(c, {}).get("kind", "") != "box":
		return false
	var to := c + d
	if not Rect2i(Vector2i.ZERO, size).has_point(to) or pieces.has(to):
		GameAudio.play("ui_denied")
		return false
	var p: Dictionary = pieces[c]
	pieces.erase(c)
	pieces[to] = p
	_move(p, to)
	GameAudio.play("push")
	var under: Dictionary = ground.get(to, {})
	if under.get("kind", "") == "slot":
		p["kind"] = "set"
		p["sprite"].set_meta("flat", true)
		_art(p, "boom_set")
		_move(p, to)
		p["body"].queue_free()
		p["body"] = null
		if ground.keys().all(func(s): return pieces.get(s, {}).get("kind", "") == "set"):
			_solve()
	elif under.get("kind", "") == "bin":
		_deliver(to, p, under)
	elif _cornered(to):
		said.emit("Así no sale. El poste lo devuelve todo a su sitio.")
	return true


func _deliver(c: Vector2i, bale: Dictionary, target: Dictionary) -> void:
	pieces.erase(c)
	if bale["value"] == target["value"]:
		bale["sprite"].queue_free()
		bale["body"].queue_free()
		target["value"] = "full"
		GameAudio.play("ui_confirm")
		if ground.values().all(func(b): return b["value"] == "full"):
			_solve()
		return
	GameAudio.play("ui_denied")
	said.emit("Mezclado ya no sirve. El fardo vuelve a su sitio.")
	_fail()
	var home: Vector2i = bale["home"]
	if pieces.has(home):
		bale["sprite"].queue_free()
		bale["body"].queue_free()
		reset()
		return
	pieces[home] = bale
	_move(bale, home)


## Una pieza sin salida: algo la frena en horizontal y algo en vertical.
func _cornered(c: Vector2i) -> bool:
	var shut := func(n: Vector2i) -> bool:
		return not Rect2i(Vector2i.ZERO, size).has_point(n) or pieces.get(n, {}).get("kind", "") in ["rock", "post"]
	return (shut.call(c + Vector2i.LEFT) or shut.call(c + Vector2i.RIGHT)) \
		and (shut.call(c + Vector2i.UP) or shut.call(c + Vector2i.DOWN))


# --- Reglas ------------------------------------------------------------------------

## El fuego avanza casilla a casilla por la maleza que quedó.
func _burn() -> void:
	busy = true
	world.body.input_enabled = false
	var front: Array[Vector2i] = []
	for c in pieces:
		if pieces[c]["kind"] == "source":
			front.append(c)
	var lost := false
	while not front.is_empty() and not lost:
		GameAudio.play("hit_resisted")
		await get_tree().create_timer(DUR_FIRE_STEP).timeout
		var next: Array[Vector2i] = []
		for c in front:
			for d in NEIGHBORS:
				var p: Dictionary = pieces.get(c + d, {})
				if p.get("kind", "") == "nest":
					lost = true
				elif p.get("kind", "") == "brush":
					p["kind"] = "fire"
					_art(p, "brush_fire")
					next.append(c + d)
		front = next
	await get_tree().create_timer(DUR_FIRE_STEP * 3.0).timeout
	busy = false
	world.body.input_enabled = true
	if lost:
		said.emit("El fuego encontró por dónde pasar. La maleza vuelve a crecer.")
		_fail()
		reset()
		return
	for p in pieces.values():
		if p["kind"] == "fire":
			_art(p, "cleared")
	_solve()


func _crops_rotated() -> bool:
	for c in pieces:
		var v = pieces[c]["value"]
		if v == null:
			continue
		if v == "maize":
			return false
		for d in NEIGHBORS:
			if pieces.get(c + d, {}).get("value") == v:
				return false
	return true


func _covers_on() -> int:
	return pieces.values().filter(func(p): return p["kind"] == "cover" and p["value"]).size()


func _refresh_heat() -> void:
	for c in pieces:
		if pieces[c]["kind"] != "hot":
			continue
		var cool := NEIGHBORS.any(func(d):
			var n: Dictionary = pieces.get(c + d, {})
			return n.get("kind", "") == "cover" and n["value"])
		pieces[c]["value"] = cool
		_art(pieces[c], "cool" if cool else "hot")


func _all_cool() -> bool:
	return pieces.values().all(func(p): return p["kind"] != "hot" or p["value"])


func _fail() -> void:
	fails += 1
	failed.emit(fails)


func _solve() -> void:
	is_solved = true
	GameAudio.play("solve")
	solved.emit()
