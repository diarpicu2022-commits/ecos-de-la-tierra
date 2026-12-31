class_name LivingVaults
extends LivingMantle
## Las cinco cámaras de la Cripta. Cada una se abre con lo que enseñó su tierra y enciende un sello de la compuerta.
## En la pelea dibuja los cinco pedestales y lo que la Sombra ya aprendió.

enum { ICE, SEA, SEED, OIL, WOOD }
const KEYS := ["ice", "sea", "seed", "oil", "wood"]
const TOOLS := ["mantle", "hook", "seeds", "roll", "hoe"]
const HUES := [Color("#8cbcd4"), Color("#e6c060"), Color("#c6e67c"), Color("#4fc0a8"), Color("#ec7a30")]
const GOAL := ["Devuelve las monedas a las tres bocas con %s", "%s jala el cofre que tengas al frente. Si está pegado, lo empuja", "%s cambia la semilla. En cada fila y en cada columna van las tres", "%s contiene y después absorbe. Salen tres chorros", "%s abre zanjas. El corazón de madera está en el centro"]
const PRIZE := ["El hielo se acuerda", "La marea devuelve", "La tierra descansa", "El agua corre", "La madera respira"]
const PLATES := [Vector2i(37, 20), Vector2i(40, 22), Vector2i(44, 20)]
const STARTS := [Vector2i(43, 18), Vector2i(37, 22), Vector2i(41, 19)]
const MOUTHS := [Vector2(125, 186), Vector2(208, 180), Vector2(291, 186)]
const BED := Vector2(1200, 1012)
const BED_STEP := Vector2(80, 54)

var rooms := {}
var sockets: Array = []
var here := -1  ## Cámara en la que está Ilan.
var busy := 0.0
var fails := 0
var told := {}
var blaze := LivingLitter.new()
var flow := LivingFlow.new()
var pots: Array[int] = []
var boxes: Array[Dictionary] = []
var mouths: Array[bool] = [false, false, false]
var spit_clock := 0.0
var spit_turn := 0
var tap_at := 0.0
var taps := 0
var box_art: Texture2D = load("res://assets/world/living/strongbox.png")
var icons5: Array = []


func _init() -> void:
	super()
	finish()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_crypt.json"))
	for k: String in d.rooms:
		var r: Array = d.rooms[k]
		rooms[k] = Rect2(r[0] * 32, r[1] * 32, (r[2] - r[0] + 1) * 32, (r[3] - r[1] + 1) * 32)
	sockets = d.sockets
	for t: String in TOOLS:
		icons5.append(load("res://assets/world/living/%s.png" % t))
	_plant_pots()


func _ready() -> void:
	super()
	for n: LivingLitter in [blaze, flow]:
		n.world = world
		add_child(n)
	for i in 3:
		var s := Sprite2D.new()
		s.texture = box_art
		s.centered = false
		s.offset = Vector2(-18, -36)
		world.things.add_child(s)
		boxes.append({"c": STARTS[i], "n": s})
		s.position = _foot(STARTS[i])


static func _foot(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 26)


func done(k: int) -> bool:
	return world.bits & (1 << k) != 0


func room_at(p: Vector2) -> int:
	for k in 5:
		if rooms[KEYS[k]].has_point(p):
			return k
	return -1


## Los cofres son pesados: por encima no se pasa.
func blocks(p: Vector2) -> bool:
	return boxes.any(func(b: Dictionary) -> bool: return absf(p.x - b.n.position.x) < 20.0 and absf(p.y - b.n.position.y + 9.0) < 17.0)


func restore_all() -> void:
	if done(SEA):
		for i in 3:
			boxes[i].c = PLATES[i]
			boxes[i].n.position = _foot(PLATES[i])
	if done(SEED):
		pots.assign([0, 2, 1, 2, 1, 0, 1, 0, 2])
	if done(ICE):
		mouths = [true, true, true]


# --- Entrar y ganar --------------------------------------------------------------

func enter(k: int) -> void:
	here = k
	busy = 0.0
	if k < 0:
		blaze.cells.clear()
		flow.cells.clear()
		return
	if done(k):
		return
	if not told.has(k):
		told[k] = true
		(world as LivingCrypt).greet(k)
	_reset(k)
	world.hud.say(GOAL[k] % GameOptions.key_label("eco"), 8.0)


func _reset(k: int) -> void:
	tap_at = 2.2
	taps = 0
	match k:
		WOOD:
			var list: Array[Vector2i] = []
			for x in range(3, 11):
				list.append(Vector2i(x, 19))
				list.append(Vector2i(x, 22))
			for x: int in [3, 6, 10]:
				list.append(Vector2i(x, 20))
				list.append(Vector2i(x, 21))
			var ends: Array[Vector2i] = [Vector2i(5, 22), Vector2i(6, 22), Vector2i(7, 22), Vector2i(8, 22)]
			blaze.lay(list, ends, 1.25)
		OIL:
			var list: Array[Vector2i] = []
			for x in range(3, 11):
				for y: int in [30, 32, 34]:
					list.append(Vector2i(x, y))
			var ends: Array[Vector2i] = [Vector2i(10, 30), Vector2i(10, 32), Vector2i(10, 34)]
			flow.lay(list, ends, 1.35)
			flow.absorbed = 0
		SEA:
			for i in 3:
				boxes[i].c = STARTS[i]
		ICE:
			mouths = [false, false, false]


func _win(k: int) -> void:
	busy = 1.0
	world.sound("heal", 1.0, -5.0)
	world.shake(3.0)
	var at: Vector2 = rooms[KEYS[k]].get_center()
	world.fx.ring(at, 90, HUES[k], 0.7)
	world.fx.burst(at, [HUES[k], Color.WHITE], 40, 180, 130, 3)
	(world as LivingCrypt).sealed(k)


func _lose(text: String) -> void:
	busy = 1.6
	fails += 1
	world.sound("foe_die", 0.7)
	world.shake(4.0)
	world.hud.say(text, 3.5)


func tick(dt: float) -> void:
	clock += dt
	blaze.tick(dt)
	flow.tick(dt)
	queue_redraw()
	for b in boxes:
		b.n.position = b.n.position.move_toward(_foot(b.c), 230.0 * dt)
	if world.cinema:
		return
	var k := room_at(world.hero.position)
	if k != here:
		enter(k)
	if k < 0 or done(k):
		return
	if busy > 0.0:
		busy -= dt
		if busy <= 0.0:
			_reset(k)
		return
	tap_at -= dt
	match k:
		WOOD:
			if tap_at <= 0.0 and taps == 0:
				taps = 1
				blaze.light(Vector2i(3, 19))
				blaze.light(Vector2i(10, 19))
			elif taps == 1 and blaze.eaten > 0:
				_lose("El fuego llegó al centro. Son tres entradas y tres zanjas")
			elif taps == 1 and not blaze.burning():
				_win(k)
		OIL:
			if tap_at <= 0.0 and taps < 3:
				flow.light(Vector2i(3, [30, 34, 32][taps]))
				taps += 1
				tap_at = 3.2 * (1.5 if GameOptions.calm_combat else 1.0)
			if flow.eaten > 0:
				_lose("El crudo llegó a la salida. Una barrera por canal, y se absorbe cuando esté llena")
			elif flow.absorbed >= 3 and not flow.burning():
				_win(k)
		SEA:
			if PLATES.all(func(c: Vector2i) -> bool: return boxes.any(func(b: Dictionary) -> bool: return b.c == c and b.n.position.distance_to(_foot(c)) < 1.0)):
				_win(k)
		SEED:
			if _latin():
				_win(k)
		ICE:
			_statues(dt)
			if not false in mouths:
				_win(k)


func _statues(dt: float) -> void:
	spit_clock += dt
	if spit_clock > (1.2 if not GameOptions.calm_combat else 1.8):
		spit_clock = 0.0
		for i in 3:
			spit_turn = (spit_turn + 1) % 3
			if not mouths[spit_turn]:
				var to: Vector2 = world.hero.body() - MOUTHS[spit_turn]
				if to.length() > 40.0:
					world.spit(MOUTHS[spit_turn] + Vector2(0, 8), to.normalized())
				break
	for s in world.shots:
		for i in 3:
			if s.mine and not mouths[i] and s.p.distance_to(MOUTHS[i]) < 22.0:
				mouths[i] = true
				s.t = 0.0
				world.sound("crit", 1.2)
				world.shake(3.0)
				world.fx.burst(MOUTHS[i], [HUES[ICE], Color.WHITE], 22, 130, 100, 2)


# --- Semillas ----------------------------------------------------------------------

func _plant_pots() -> void:
	pots.assign([MAIZE, DRY, DRY, DRY, BEAN, DRY, DRY, DRY, DRY])


static func pot(i: int) -> Vector2:
	return BED + BED_STEP * Vector2(i % 3, i / 3)


func _full(list: Array) -> bool:
	return MAIZE in list and BEAN in list and SQUASH in list


func _line(i: int) -> Array:
	return [pots[i * 3], pots[i * 3 + 1], pots[i * 3 + 2]] if i < 3 else [pots[i - 3], pots[i], pots[i + 3]]


func _latin() -> bool:
	return range(6).all(func(i: int) -> bool: return _full(_line(i)))


# --- Herramienta -------------------------------------------------------------------

## Devuelve si esta cámara usó la herramienta.
func use(from: Vector2, dir: Vector2) -> bool:
	if here < 0 or done(here) or busy > 0.0:
		return false
	var way := Vector2(signf(dir.x), 0) if absf(dir.x) > absf(dir.y) else Vector2(0, signf(dir.y))
	match here:
		WOOD, OIL:
			var on: LivingLitter = blaze if here == WOOD else flow
			var spots: Array[Vector2i] = []
			for at: Vector2 in [from + way * 26.0, from + way * 12.0, from]:
				spots.append(Vector2i(at / 32.0))
			for c in spots:
				if on.cells.has(c) and on.cells[c].s == "hold":
					spots = [c]
					break
			for c in spots:
				var said := on.dig(c)
				if said != "":
					world.sound("heart" if said == "absorb" else "cut" if here == WOOD else "step1", 0.8, -7.0)
					if said == "hot":
						world.hud.say("Ahí ya pasó. Más adelante", 2.0)
					break
			world.sound("step2", 0.7, -10.0)
		SEA:
			_drag(from, way)
		SEED:
			for i in 9:
				var d := (from - pot(i) - FACE).abs()
				if d.x < BED_STEP.x / 2.0 and d.y < BED_STEP.y / 2.0:
					if i in [0, 4]:
						world.hud.say("Esa ya estaba sembrada. Es la que manda", 2.0)
					else:
						pots[i] = (pots[i] + 1) % 3
						world.sound("heart", 0.9 + pots[i] * 0.12, -9.0)
						world.fx.burst(pot(i) + FACE, [Color("#8e6444"), Color("#5a3828")], 8, 60, 50)
					break
		_:
			return false
	return true


func _drag(from: Vector2, way: Vector2) -> void:
	var mine := Vector2i((from / 32.0).floor())
	var step := Vector2i(way)
	for far in range(1, 7):
		var c := mine + step * far
		for b in boxes:
			if b.c != c:
				continue
			var to := c
			if far == 1:
				if _room_for(c + step):
					to = c + step
			else:
				while to != mine + step and _room_for(to - step):
					to -= step
			if to == c:
				world.hud.say("Por ahí no cabe", 1.5)
			b.c = to
			world.sound("slam", 1.6, -12.0)
			world.sound("swing3", 1.3, -14.0)
			world.fx.burst(_foot(c), [Color("#c8b490"), Color.WHITE], 8, 70, 30)
			return
		if world.cell(_foot(c)) == "X":
			break
	world.sound("swing1", 1.2, -10.0)


func _room_for(c: Vector2i) -> bool:
	return rooms.sea.grow(-4).has_point(_foot(c)) and world.cell(_foot(c)) != "X" and not boxes.any(func(b: Dictionary) -> bool: return b.c == c) and Vector2i((world.hero.position / 32.0).floor()) != c


# --- Dibujo --------------------------------------------------------------------------

func _draw() -> void:
	for i in 3:  # Placas de la cámara del mar.
		var at := Vector2(PLATES[i]) * 32.0
		var on := boxes.any(func(b: Dictionary) -> bool: return b.c == PLATES[i])
		draw_rect(Rect2(at + Vector2(1, 1), Vector2(30, 30)), DesignTokens.TV_INK_0)
		draw_rect(Rect2(at + Vector2(3, 3), Vector2(26, 26)), HUES[SEA] if on else Color("#6e3c28"))
		draw_rect(Rect2(at + Vector2(6, 6), Vector2(20, 20)), Color("#fff2b4") if on else Color("#a8662c"))
		draw_rect(Rect2(at + Vector2(12, 12), Vector2(8, 8)), DesignTokens.TV_INK_0)
	for i in 9:
		draw_texture(art[pots[i]], (pot(i) - Vector2(36, 50)).round())
	for i in 6:  # Una lámpara por fila y otra por columna: encendida, esa línea ya tiene las tres.
		var at := pot(i * 3) + Vector2(-54, -20) if i < 3 else pot(i - 3) + Vector2(0, -60)
		var lit := _full(_line(i))
		draw_circle(at, 7.0, DesignTokens.TV_INK_0)
		draw_circle(at, 5.0, HUES[SEED] if lit else Color("#4a4354"))
		if lit:
			draw_circle(at - Vector2(1, 1), 2.0, Color.WHITE)
	# El corazón de madera en el centro de la cámara del Bosque.
	if here == WOOD and not done(WOOD) and not blaze.cells.is_empty():
		var beat := 1.0 + 0.08 * sin(clock * 5.0)
		draw_arc(Vector2(7.0, 22.5) * 32.0, 26.0 * beat, 0, TAU, 28, DesignTokens.EMBER_300, 2.0)
	for i in 3:
		if here == ICE and not mouths[i]:
			draw_circle(MOUTHS[i], 4.0 + spit_clock * 2.0, Color(DesignTokens.EMBER_300, 0.6))


func _draw_flames() -> void:
	pass
