class_name LivingBeds
extends LivingLitter
## Rotación de Cultivos. Nueve parcelas donde nada repite lo que ya tuvo ni queda junto a otra igual.
## En la pelea, el Espectro siembra surcos de una sola planta y la misma bolsa de semillas los corta.

enum { DRY = -1, MAIZE, BEAN, SQUASH }
const FROM := Vector2(160, 675)
const STEP := Vector2(75, 64)
const FACE := Vector2(0, -19)  ## Del pie de la parcela a su centro.
const TIME := 60.0
const GROW := 7.5

var now: Array[int] = []
var old: Array[int] = []
var fixed := -1  ## La que ya venía sembrada no se cambia.
var left := 0.0
var going := false
var bits: Array = [Color("#f06a5a"), Color("#f4e0ac"), Color.WHITE]
var straw: Array = [Color("#d6b674"), Color("#f6e2a8")]
var items: Array[Dictionary] = []
var pop: Array[float] = []
var art := {DRY: load("res://assets/world/living/bed_dry.png"), MAIZE: load("res://assets/world/living/bed_maize.png"),
	BEAN: load("res://assets/world/living/bed_bean.png"), SQUASH: load("res://assets/world/living/bed_squash.png")}
var patch := {DRY: load("res://assets/world/living/patch_dry.png"), MAIZE: load("res://assets/world/living/patch_maize.png"), BEAN: load("res://assets/world/living/patch_bean.png")}
var icons: Texture2D = load("res://assets/world/living/crops.png")


func _init() -> void:
	for i in 9:
		now.append(DRY)
		old.append(MAIZE)
		pop.append(0.0)
	now[0] = BEAN
	fixed = 0


static func spot(i: int) -> Vector2:
	return FROM + STEP * Vector2(i % 3, i / 3)


static func field() -> Rect2:
	return Rect2(FROM - Vector2(36, 44), STEP * 2.0 + Vector2(72, 50))


func bed_at(p: Vector2) -> int:
	for i in 9:
		var d := (p - spot(i) - FACE).abs()
		if d.x <= STEP.x / 2.0 and d.y <= STEP.y / 2.0:
			return i
	return -1


## Lo que falta para la cosecha empieza a correr.
func sow(season: int) -> void:
	if season == 1:
		old.fill(MAIZE)
		now.fill(DRY)
		now[0] = BEAN
		fixed = 0
	else:
		old = now.duplicate()
		now.fill(DRY)
		fixed = -1
	begin()


## Repite la misma cosecha sin perder el letrero de lo que hubo.
func again() -> void:
	now.fill(DRY)
	if fixed >= 0:
		now[fixed] = BEAN
	begin()


func begin() -> void:
	left = TIME * (1.6 if GameOptions.calm_combat else 1.0)
	eaten = 0
	going = true


## Como quedan al terminar: tres clases, ninguna junto a otra igual.
func finish() -> void:
	now.assign([MAIZE, BEAN, SQUASH, BEAN, SQUASH, MAIZE, SQUASH, MAIZE, BEAN])
	going = false


func plant(i: int) -> void:
	now[i] = (now[i] + 1) % 3
	pop[i] = 1.0


func repeats(i: int) -> bool:
	return now[i] != DRY and now[i] == old[i]


## Parejas vecinas con la misma semilla.
func pairs() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in 9:
		for k: int in ([i + 1] if i % 3 < 2 else []) + ([i + 3] if i < 6 else []):
			if now[i] != DRY and now[i] == now[k]:
				out.append(Vector2i(i, k))
	return out


func solved() -> bool:
	return not DRY in now and pairs().is_empty() and not range(9).any(repeats)


# --- Surcos del Espectro ----------------------------------------------------------

func load_rows(spots: Array) -> void:
	items.clear()
	eaten = 0
	for p: Vector2 in spots:
		items.append({"p": p, "k": MAIZE, "t": 0.0, "on": false})


func light(_c: Vector2i) -> void:
	for i in items:
		i.on = true


func burning() -> bool:
	return items.any(func(i: Dictionary) -> bool: return i.k == MAIZE)


## Devuelve si ahí había un surco para cortar.
func break_row(p: Vector2) -> bool:
	for i in items:
		if i.k == MAIZE and p.distance_to(i.p + FACE) < 36.0:
			i.k = BEAN
			i.t = 0.0
			world.sound("heart", 1.1, -8.0)
			world.fx.ring(i.p + FACE, 34, DesignTokens.EMBER_300)
			world.fx.burst(i.p + FACE, bits, 14, 90, 70)
			return true
	return false


func tick(dt: float) -> void:
	clock += dt
	queue_redraw()
	for i in 9:
		pop[i] = maxf(0.0, pop[i] - dt * 5.0)
	if world.cinema:
		return
	if going:
		var before := left
		left -= dt
		if left <= 10.0 and floorf(left) != floorf(before):
			world.sound("step1", 1.6, -8.0)
		if left <= 0.0:
			going = false
			eaten = 1
	for i in items:
		i.t += dt
		if i.k == MAIZE and i.on and i.t > GROW * (1.5 if GameOptions.calm_combat else 1.0):
			i.k = DRY  # Creció igual a todos: se vuelve parte del Espectro.
			i.t = 0.0
			eaten += 1
			world.sound("foe_die", 0.6, -8.0)
			for n in 16:
				var from: Vector2 = i.p + FACE + Vector2(randf_range(-28, 28), randf_range(-14, 14))
				world.fx.drift(from, straw.pick_random(), (world.boss.position - Vector2(0, 60) - from) * 1.3, 0.75, 3, 0.0)
	items = items.filter(func(i: Dictionary) -> bool: return i.k == MAIZE or i.t < 2.4)


# --- Dibujo ------------------------------------------------------------------------

func _icon(kind: int, at: Vector2) -> void:
	draw_texture_rect_region(icons, Rect2(at.round(), Vector2(24, 24)), Rect2(kind * 24, 0, 24, 24))


func _draw() -> void:
	for i in 9:
		var hop := roundf(sin(pop[i] * PI) * 3.0)
		draw_texture(art[now[i]], (spot(i) - Vector2(36, 50 + hop)).round())
	if going:
		_draw_season()
	for i in items:
		var grown := clampf(i.t / GROW, 0.0, 1.0) if i.on else 0.0
		var at: Vector2 = (i.p - Vector2(36, 50)).round()
		var fade := 1.0 if i.k == MAIZE else clampf(2.4 - i.t, 0.0, 1.0)
		draw_texture(patch[DRY], at, Color(1, 1, 1, fade))
		if i.k == BEAN:
			draw_texture(patch[BEAN], at, Color(1, 1, 1, fade))
		elif i.k == MAIZE:
			# Las filas salen del suelo de atrás hacia adelante.
			var rows := roundf(6.0 + 54.0 * grown)
			draw_texture_rect_region(patch[MAIZE], Rect2(at, Vector2(72, rows)), Rect2(0, 0, 72, rows))
			draw_set_transform(i.p + FACE, 0.0, Vector2(1.0, 0.62))
			draw_arc(Vector2.ZERO, 38.0, -PI / 2, -PI / 2 + TAU * grown, 36, DesignTokens.EMBER_300, 3.0)
			draw_set_transform(Vector2.ZERO)


## Letrero de lo que hubo, aviso de lo que choca y el sol que baja hasta la cosecha.
func _draw_season() -> void:
	for i in 9:
		if i == fixed:
			continue
		var at := spot(i) + Vector2(-35, -48)
		draw_rect(Rect2(at + Vector2(-1, -1), Vector2(22, 20)), DesignTokens.TV_INK_0)
		draw_rect(Rect2(at, Vector2(20, 18)), DesignTokens.EMBER_500 if repeats(i) else Color("#8a5424"))
		draw_rect(Rect2(at + Vector2(2, 2), Vector2(16, 14)), Color("#fff0c8"))
		_icon(old[i], at + Vector2(-2, -3))
	var beat := 0.7 + 0.3 * sin(clock * 9.0)
	for p in pairs():
		var a := spot(p.x) + FACE
		var b := spot(p.y) + FACE
		var mid := (a + b) / 2.0
		var side := Vector2(0, 26) if p.y - p.x == 1 else Vector2(30, 0)
		draw_line(mid - side, mid + side, DesignTokens.TV_INK_0, 8.0)
		draw_line(mid - side, mid + side, Color(DesignTokens.EMBER_500, 1.0).lightened(0.25 * beat), 4.0)
	var top := field().position + Vector2(0, -20)
	var wide := field().size.x
	draw_rect(Rect2(top - Vector2(2, 2), Vector2(wide + 4, 10)), DesignTokens.TV_INK_0)
	draw_rect(Rect2(top, Vector2(wide, 6)), Color("#4a4354"))
	var full := TIME * (1.6 if GameOptions.calm_combat else 1.0)
	var k := clampf(left / full, 0.0, 1.0)
	draw_rect(Rect2(top, Vector2(roundf(wide * k), 6)), DesignTokens.EMBER_500 if left < 10.0 else DesignTokens.EMBER_300)
	draw_circle(top + Vector2(roundf(wide * k), 3), 7.0, DesignTokens.TV_INK_0)
	draw_circle(top + Vector2(roundf(wide * k), 3), 5.0, Color("#ffe588"))


func _draw_flames() -> void:
	pass
