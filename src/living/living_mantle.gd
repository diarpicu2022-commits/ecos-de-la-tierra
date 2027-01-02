class_name LivingMantle
extends LivingBeds
## Los tres mantos claros. Cada uno enfría la roca que tapa y las que la tocan de lado.
## En la pelea, el Coloso se calienta con rocas oscuras y el mismo manto se las quita.

const ROUNDS := [["..##.", ".##..", "###.."], ["####.", "#####", "##.#."], ["#####", "#####", "#...#"]]
const HANDS := [2, 3, 3]
const WORDS := ["La sombra de la peña todavía ayuda. Bastan dos mantos", "El sol subió y calienta más roca. Aquí van los tres", "Mediodía. Casi no queda sombra"]
var turn := 0
var spots: Array[Vector2] = []
var hot: Array[bool] = []
var over: Array[int] = []
var slabs := {"hot": load("res://assets/world/living/slab_hot.png"), "covered": load("res://assets/world/living/slab_covered.png"), "cool": load("res://assets/world/living/slab_cool.png")}


func _init() -> void:
	super()
	bits = [Color("#d0e2f2"), Color("#f4f0e4"), Color.WHITE]
	straw = [DesignTokens.EMBER_300, DesignTokens.EMBER_400]
	for p: Array in JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_peak.json")).slabs:
		spots.append(Vector2(p[0], p[1]))
	_lay(0)


func _lay(k: int) -> void:
	turn = k
	over.clear()
	hot.clear()
	for c in "".join(PackedStringArray(ROUNDS[k])):
		hot.append(c == "#")


func ground() -> Rect2:
	return Rect2(spots[0], spots[14] - spots[0]).grow_individual(30, 26, 30, 20)


func sow(k: int) -> void:
	_lay(k)
	begin()


func again() -> void:
	_lay(turn)
	begin()


func begin() -> void:
	super()
	left *= 0.75


func finish() -> void:
	hot.fill(false)
	over.clear()
	going = false


func slab_at(p: Vector2) -> int:
	for i in 15:
		var d := (p - spots[i]).abs()
		if d.x <= 28.0 and d.y <= 24.0:
			return i
	return -1


## Una roca está fresca si la tapa un manto o si lo tiene al lado.
func cooled(i: int) -> bool:
	return over.any(func(m: int) -> bool: return m == i or absi(m % 5 - i % 5) + absi(m / 5 - i / 5) == 1)


func solved() -> bool:
	return range(15).all(func(i: int) -> bool: return not hot[i] or cooled(i))


## Pone el manto, o lo recoge si ya estaba. Devuelve falso si no queda ninguno en la mano.
func lay_on(i: int) -> bool:
	if i in over:
		over.erase(i)
		return true
	if over.size() >= HANDS[turn]:
		return false
	over.append(i)
	return true


func _draw() -> void:
	for i in 15:
		var state := "covered" if i in over else "hot" if hot[i] and not cooled(i) else "cool"
		draw_texture(slabs[state], (spots[i] - Vector2(30, 34)).round())
	if going:
		_draw_sun()
	for i in items:
		var grown := clampf(i.t / GROW, 0.0, 1.0) if i.on else 0.0
		var fade := 1.0 if i.k == MAIZE else clampf(2.4 - i.t, 0.0, 1.0)
		draw_texture(slabs["covered" if i.k == BEAN else "hot"], (i.p + FACE - Vector2(30, 27)).round(), Color(1, 1, 1, fade))
		if i.k == MAIZE:
			draw_set_transform(i.p + FACE, 0.0, Vector2(1.0, 0.62))
			draw_arc(Vector2.ZERO, 38.0, -PI / 2, -PI / 2 + TAU * grown, 36, DesignTokens.EMBER_300, 3.0)
			draw_set_transform(Vector2.ZERO)


## Los mantos que quedan en la mano y el sol que avanza hasta derretir el hielo.
func _draw_sun() -> void:
	var box := ground()
	var top := box.position + Vector2(0, -18)
	var full := TIME * 0.75 * (1.6 if GameOptions.calm_combat else 1.0)
	var k := clampf(left / full, 0.0, 1.0)
	draw_rect(Rect2(top - Vector2(2, 2), Vector2(box.size.x + 4, 10)), DesignTokens.TV_INK_0)
	draw_rect(Rect2(top, Vector2(box.size.x, 6)), Color("#4a4354"))
	draw_rect(Rect2(top, Vector2(roundf(box.size.x * k), 6)), DesignTokens.EMBER_500 if left < 10.0 else DesignTokens.EMBER_300)
	draw_circle(top + Vector2(roundf(box.size.x * k), 3), 7.0, DesignTokens.TV_INK_0)
	draw_circle(top + Vector2(roundf(box.size.x * k), 3), 5.0, Color("#ffe588"))
	for i in int(HANDS[turn]):
		var at := top + Vector2(i * 16.0, -14)
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(14, 9)), DesignTokens.TV_INK_0)
		draw_rect(Rect2(at, Vector2(12, 7)), Color("#f4f0e4") if i < int(HANDS[turn]) - over.size() else Color("#4a4354"))
