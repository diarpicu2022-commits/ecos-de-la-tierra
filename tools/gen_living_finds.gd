extends Node
## Busca dónde esconder semillas y encargos: sitios a los que se llega caminando y lejos del camino principal.
## Escribe data/world/living_finds.json.
##
##   godot --headless --path . res://tools/gen_living_finds.tscn

const STEP := 16
const WANT := {"forest": Vector2(640, 850), "basin": Vector2(700, 500), "coast": Vector2(900, 700), "plain": Vector2(470, 880), "peak": Vector2(500, 700)}


func _ready() -> void:
	var out := {}
	for land: String in LivingSave.LANDS:
		var world: LivingForest = load("res://scenes/living_%s.tscn" % land).instantiate()
		world.bot = func() -> Dictionary: return {}
		add_child(world)
		await get_tree().process_frame
		world.set_physics_process(false)
		out[land] = _search(world)
		print(land, " ", out[land])
		world.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open("res://data/world/living_finds.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	get_tree().quit()


func _flood(world: LivingForest, seeds: Array) -> Dictionary:
	var far := {}
	var line: Array = []
	for p: Vector2i in seeds:
		far[p] = 0
		line.append(p)
	var i := 0
	while i < line.size():
		var c: Vector2i = line[i]
		i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := c + d
			if not far.has(q) and world.open_at(Vector2(q) * STEP):
				far[q] = far[c] + 1
				line.append(q)
	return far


func _search(world: LivingForest) -> Dictionary:
	for g in world.fires:
		g.off = true
	var start := Vector2i(world.spawn / STEP)
	var far := _flood(world, [start])
	# El camino principal: de la entrada al claro del jefe.
	var c := Vector2i(world.arena.get_center() / STEP)
	while not far.has(c) and c.y < 400:
		c.y += 1
	var way: Array = [c]
	while c != start:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if far.has(c + d) and far[c + d] < far[c]:
				c += d
				break
		way.append(c)
	var side := _flood(world, way)
	var free: Array = side.keys().filter(func(q: Vector2i) -> bool: return _good(world, Vector2(q) * STEP))
	var taken: Array[Vector2] = [world.big_heart]
	var seeds: Array = []
	for i in 4:
		var best := Vector2i.ZERO
		var top := -1.0
		for q: Vector2i in free:
			var p := Vector2(q) * STEP
			var near := INF
			for t in taken:
				near = minf(near, t.distance_to(p))
			var score: float = minf(side[q] * STEP, 220.0) + minf(near, 420.0)
			if near > 170.0 and score > top:
				top = score
				best = q
		seeds.append([best.x * STEP, best.y * STEP])
		taken.append(Vector2(best) * STEP)
	# El encargo: cuatro sitios encadenados, cada uno a un trote del anterior.
	var item: Array = []
	var at: Vector2 = WANT[world.region]
	var pick := world.region == "plain"
	for i in 4:
		var best := Vector2i.ZERO
		var low := INF
		for q: Vector2i in free:
			var p := Vector2(q) * STEP
			if taken.any(func(t: Vector2) -> bool: return t.distance_to(p) < (44.0 if pick else 90.0)):
				continue
			var want: float = 0.0 if i == 0 else 60.0 if pick else 170.0
			var score: float = absf(p.distance_to(at) - want) - (0.0 if pick else side[q] * 0.5)
			if score < low:
				low = score
				best = q
		item.append([best.x * STEP, best.y * STEP])
		at = Vector2(best) * STEP
		taken.append(at)
	return {"seeds": seeds, "item": item}


## Con aire alrededor, fuera del claro del jefe, de escaleras y del puente.
func _good(world: LivingForest, p: Vector2) -> bool:
	if world.region == "plain" and Rect2(96, 600, 300, 260).has_point(p):
		return false  # Ahí van las camas de la milpa.
	if world.arena.grow(10).has_point(p) or world.cave.inside(p) or p.y > world.under_rows * 32 - 60 or p.x < 60 or p.x > world.cells[0].length() * 32 - 60 or p.y < 50:
		return false
	for d: Vector2 in [Vector2.ZERO, Vector2(12, 0), Vector2(-12, 0), Vector2(0, 10), Vector2(0, -10)]:
		if not world.open_at(p + d) or world.cell(p + d) in "LB":
			return false
	return true
