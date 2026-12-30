class_name LivingLitter
extends Node2D
## Hojarasca que lleva el fuego de casilla en casilla. Una zanja la corta: es la Línea Cortafuegos.
## La misma regla sirve en La Raíz Hueca y contra la Llama.

const LIMIT := 3  ## Zanjas que aguantan a la vez. La cuarta tapa la primera.
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
var world: LivingForest
var cells := {}
var goals: Array[Vector2i] = []
var cuts: Array[Vector2i] = []
var pace := 1.6
var eaten := 0
var clock := 0.0
var leaves: Texture2D = load("res://assets/world/living/leaves.png")
var ash: Texture2D = load("res://assets/world/living/ash.png")
var furrow: Texture2D = load("res://assets/world/living/furrow.png")
var fire: Texture2D = load("res://assets/world/living/fire.png")
var flames := Node2D.new()
var lights: Array[PointLight2D] = []


func _ready() -> void:
	flames.material = CanvasItemMaterial.new()
	flames.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	flames.draw.connect(_draw_flames)
	add_child(flames)
	for i in 4:
		var l := PointLight2D.new()
		l.texture = world.glow_texture
		l.color = Color(1.0, 0.55, 0.25)
		l.enabled = false
		add_child(l)
		lights.append(l)


static func center(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 16)


func lay(list: Array[Vector2i], ends: Array[Vector2i], seconds: float) -> void:
	cells.clear()
	cuts.clear()
	eaten = 0
	goals = ends
	pace = seconds * (1.5 if GameOptions.calm_combat else 1.0)
	for c in list:
		cells[c] = {"s": "leaf", "t": 0.0}


func light(c: Vector2i) -> void:
	if cells.has(c) and cells[c].s == "leaf":
		cells[c] = {"s": "burn", "t": 0.0}
		world.sound("fire", randf_range(1.2, 1.5), -18.0)


## Devuelve «cut», «hot» si ya arde, o vacío si ahí no hay hojas.
func dig(c: Vector2i) -> String:
	if not cells.has(c) or cells[c].s in ["ash", "cut"]:
		return ""
	if cells[c].s == "burn":
		return "hot"
	cells[c] = {"s": "cut", "t": 0.0}
	cuts.append(c)
	if cuts.size() > LIMIT:
		cells[cuts.pop_front()] = {"s": "leaf", "t": 0.0}
		world.hud.say("Solo aguantan tres zanjas. La primera se tapó", 3.0)
	return "cut"


func burning() -> bool:
	return cells.values().any(func(v: Dictionary) -> bool: return v.s == "burn")


func tick(dt: float) -> void:
	clock += dt
	var lit := 0
	for c: Vector2i in cells.keys():
		var v: Dictionary = cells[c]
		if v.s != "burn":
			continue
		v.t += dt
		if lit < lights.size():
			lights[lit].position = center(c)
			lights[lit].energy = 0.9 + sin(clock * 11.0 + c.x) * 0.15
			lit += 1
		if Vector2i(world.hero.position / 32.0) == c:
			world.hero.damage(1, center(c))
		if v.t >= pace:
			v.s = "ash"
			if c in goals:
				eaten += 1
			for d in SIDES:
				light(c + d)
	for i in lights.size():
		lights[i].enabled = i < lit
	queue_redraw()
	flames.queue_redraw()


func _draw() -> void:
	for c: Vector2i in cells:
		var at := Vector2(c) * 32.0
		match cells[c].s:
			"leaf", "burn":
				draw_texture_rect_region(leaves, Rect2(at, Vector2(32, 32)), Rect2(posmod(c.x * 3 + c.y * 5, 4) * 32, 0, 32, 32))
			"ash":
				draw_texture(ash, at)
			"cut":
				draw_texture(furrow, at)


func _draw_flames() -> void:
	for c: Vector2i in cells:
		if cells[c].s == "burn":
			var k := minf(1.0, cells[c].t * 4.0)
			var size := Vector2(40, 40) * lerpf(0.4, 1.0, k)
			var f := int(clock * 12.0 + c.x * 3) % 8
			flames.draw_texture_rect_region(fire, Rect2((center(c) + Vector2(-size.x / 2.0, 12 - size.y)).round(), size.round()), Rect2(f * 48, 0, 48, 48))
