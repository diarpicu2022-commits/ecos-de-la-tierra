class_name LivingSort
extends LivingLitter
## Separar en la fuente. En la bodega los envases bajan por tres carriles y el gancho los pasa al que toca.
## En la pelea los fardos ruedan hacia el Gólem y el mismo gancho los saca del camino.

const LANES := [4.5, 7.5, 10.5]
const FROM_X := 26.6
const BIN_X := 14.4
const NAMES := ["envase", "lata", "hoja"]
var items: Array[Dictionary] = []
var queue: Array = []
var belt := false
var going := false
var wait := 0.0
var gap := 3.4
var speed := 40.0
var good := 0
var art: Texture2D = load("res://assets/world/living/sort_items.png")


## Tanda de la bodega: cada pieza es [tipo, carril por donde sale].
func load_belt(list: Array) -> void:
	_reset(list)
	belt = true
	speed = 40.0 * (0.7 if GameOptions.calm_combat else 1.0)
	gap = 3.4 / (0.7 if GameOptions.calm_combat else 1.0)


## Fardos que el Gólem llama hacia él.
func load_bales(starts: Array) -> void:
	_reset(starts)
	belt = false
	speed = 44.0 * (0.7 if GameOptions.calm_combat else 1.0)
	gap = 1.9


func _reset(list: Array) -> void:
	items.clear()
	cells.clear()
	queue = list.duplicate()
	going = false
	wait = 0.0
	eaten = 0
	good = 0


func light(_c: Vector2i) -> void:
	going = true


func burning() -> bool:
	return not items.is_empty() or not queue.is_empty()


func lane_y(lane: int) -> float:
	return world.cave.at(0, LANES[lane]).y


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()
	if not going:
		return
	wait -= dt
	if wait <= 0.0 and not queue.is_empty():
		wait = gap
		var q: Variant = queue.pop_front()
		if belt:
			items.append({"k": q[0], "lane": q[1], "p": Vector2(world.cave.at(FROM_X, 0).x, lane_y(q[1])), "v": Vector2.ZERO, "t": 0.0})
		else:
			items.append({"k": 3, "p": q, "v": Vector2.ZERO, "t": 0.0})
			world.fx.burst(q, [Color("#4484d0"), Color("#d84a40"), Color("#ecb830")], 10, 80, 50)
		world.sound("foe_leap", 0.6, -16.0)
	for i in items:
		i.t += dt
		if belt:
			i.p.x -= speed * dt
			i.p.y = move_toward(i.p.y, lane_y(i.lane), 260.0 * dt)
			if i.p.x < world.cave.at(BIN_X, 0).x:
				i.t = -9.0
				if i.k == i.lane:
					good += 1
					world.sound("heart", 1.0 + good * 0.04, -10.0)
					world.fx.ring(i.p, 22, DesignTokens.AQUA_300)
				else:
					eaten += 1
					world.sound("foe_die", 0.8, -8.0)
					world.fx.burst(i.p, [Color("#5c5268"), DesignTokens.EMBER_500], 12, 90, 60)
		elif i.v != Vector2.ZERO:
			i.p += i.v * dt
			if i.t > 0.4:  # Fuera del camino el fardo se desarma.
				i.t = -9.0
				world.fx.burst(i.p, [Color("#4484d0"), Color("#d84a40"), Color("#ecb830"), Color.WHITE], 18, 130, 90, 3)
		else:
			i.p = i.p.move_toward(world.boss.position, speed * dt)
			if i.p.distance_to(world.boss.position) < 40.0:
				i.t = -9.0
				eaten += 1
				world.sound("slam", 1.3, -10.0)
				world.fx.ring(world.boss.position - Vector2(0, 40), 50, DesignTokens.EMBER_300)
	items = items.filter(func(i: Dictionary) -> bool: return i.t >= 0.0)


## Engancha lo más cercano hacia donde mira Ilan. Devuelve «hook», «side» o vacío.
func hook(from: Vector2, dir: Vector2) -> String:
	var best := {}
	for i in items:
		var d: float = i.p.distance_to(from + dir * 18.0)
		if d < 34.0 and i.v == Vector2.ZERO and (best.is_empty() or d < best.p.distance_to(from + dir * 18.0)):
			best = i
	if best.is_empty():
		return ""
	if belt:
		if absf(dir.y) < 0.5:
			return "side"
		best.lane = clampi(best.lane + int(signf(dir.y)), 0, 2)
	else:
		best.v = dir.normalized() * 240.0
		best.t = 0.0
	world.fx.burst(best.p, [Color.WHITE, DesignTokens.EMBER_300], 7, 80, 40)
	return "hook"


func _draw() -> void:
	if world.cave.inside(world.hero.position):
		var x0 := world.cave.at(BIN_X, 0).x
		var x1 := world.cave.at(FROM_X + 0.7, 0).x
		for lane in 3:
			var y := lane_y(lane)
			draw_rect(Rect2(x0 - 2, y - 14, x1 - x0 + 4, 28), DesignTokens.TV_INK_0)
			draw_rect(Rect2(x0, y - 12, x1 - x0, 24), Color("#4a4354"))
			draw_rect(Rect2(x0, y - 12, x1 - x0, 2), Color("#8a8098"))
			var shift := fposmod(clock * speed, 24.0) if going else 0.0
			for n in int((x1 - x0) / 24.0):
				var x := x1 - n * 24.0 - shift
				if x > x0 + 10.0:
					draw_line(Vector2(x, y - 7), Vector2(x - 6, y), Color("#6c6478"), 2.0)
					draw_line(Vector2(x - 6, y), Vector2(x, y + 7), Color("#6c6478"), 2.0)
	for i in items:
		var bounce := absf(sin(i.t * 9.0)) * (3.0 if not belt else 0.0)
		draw_texture_rect_region(art, Rect2((i.p - Vector2(16, 24 + bounce)).round(), Vector2(32, 32)), Rect2(i.k * 32, 0, 32, 32))
		if not belt and i.v == Vector2.ZERO:
			draw_arc(i.p, 20.0, 0, TAU, 20, Color(DesignTokens.EMBER_300, 0.7), 1.0)


func _draw_flames() -> void:
	pass
