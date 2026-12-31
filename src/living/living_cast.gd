class_name LivingCast
extends Sprite2D
## Personaje con cuadros dibujados: 64 × 64, filas arriba, izquierda, abajo y derecha.

const SIZE := 64
static var book: Dictionary = {}

var who := ""
var face := Vector2.DOWN
var clip := "idle"
var beat := 0.0


static func pages() -> Dictionary:
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_cast.json"))
	return book


func setup(name_of: String) -> LivingCast:
	who = name_of
	texture = load("res://assets/world/living/cast_%s.png" % who)
	region_enabled = true
	centered = false
	offset = Vector2(-32, -61)
	pose("idle", 0)
	return self


func side() -> int:
	if absf(face.x) > absf(face.y) * 0.9:
		return 3 if face.x > 0 else 1
	return 2 if face.y > 0 else 0


func count(name_of: String) -> int:
	return int(pages()[who][name_of].count)


func region(name_of: String, frame: int) -> Rect2:
	var c: Dictionary = pages()[who][name_of]
	var row := int(c.row) + (side() if int(c.dirs) == 4 else 0)
	return Rect2(clampi(frame, 0, int(c.count) - 1) * SIZE, row * SIZE, SIZE, SIZE)


func pose(name_of: String, frame: int) -> void:
	clip = name_of
	region_rect = region(name_of, frame)


## La mano en ese cuadro, para que la vara salga de ella y no del aire.
func hand(name_of: String, frame: int) -> Vector2:
	var sides: Array = pages()[who][name_of].hands
	var h: Array = sides[side() if sides.size() == 4 else 0]
	var p: Array = h[clampi(frame, 0, h.size() - 1)]
	return Vector2(p[0], p[1]) + offset


## Avanza el ciclo según lo que se movió de verdad: los pies no resbalan.
func travel(step: Vector2, dt: float) -> void:
	var speed := step.length() / maxf(dt, 0.001)
	if speed < 10.0:
		beat += dt
		pose("idle", int(beat * 1.8) % 2)
		return
	face = step.normalized()
	if speed > 78.0 and pages()[who].has("run"):
		beat += step.length() / 10.5
		pose("run", int(beat) % 8)
	else:
		beat += step.length() / 6.5
		pose("walk", 1 + int(beat) % 8)
