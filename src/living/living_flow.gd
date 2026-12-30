class_name LivingFlow
extends LivingLitter
## Alquitrán que corre por canales. La barrera lo contiene un rato y después hay que absorberlo.
## Primero contener y después absorber. Al revés no funciona nunca.

const HOLD := 7.0  ## Segundos que aguanta una barrera llena.
const GROOVE := Color("#8a7c96")  ## Piedra clara: el canal seco se lee antes de que baje nada.
const EDGE := Color("#2a2236")
var boom_h: Texture2D = load("res://assets/world/living/boom_h.png")
var boom_v: Texture2D = load("res://assets/world/living/boom_v.png")
var absorbed := 0


func light(c: Vector2i) -> void:
	if not cells.has(c):
		return
	if cells[c].s == "leaf":
		cells[c] = {"s": "burn", "t": 0.0}
		world.sound("step2", randf_range(0.5, 0.7), -14.0)
	elif cells[c].s == "cut":
		cells[c] = {"s": "hold", "t": 0.0}
		world.sound("foe_leap", 0.7, -12.0)


func dig(c: Vector2i) -> String:
	if not cells.has(c):
		return ""
	match cells[c].s:
		"hold":
			cells[c] = {"s": "clean", "t": 0.0}
			absorbed += 1
			world.fx.ring(center(c), 26, DesignTokens.AQUA_300)
			world.fx.burst(center(c), [DesignTokens.AQUA_300, Color.WHITE], 14, 90, 60)
			return "absorb"
		"cut":  # Una barrera seca se puede recoger.
			cells[c] = {"s": "leaf", "t": 0.0}
			return "cut"
		"leaf":
			if cells.values().filter(func(v: Dictionary) -> bool: return v.s in ["cut", "hold", "clean"]).size() >= LIMIT:
				world.hud.say("No quedan barreras. Recoge una que esté seca", 3.0)
				return "none"
			cells[c] = {"s": "cut", "t": 0.0}
			cuts.append(c)
			return "cut"
	return "hot"


func burning() -> bool:
	return cells.values().any(func(v: Dictionary) -> bool: return v.s in ["burn", "hold"])


func tick(dt: float) -> void:
	clock += dt
	for c: Vector2i in cells.keys():
		var v: Dictionary = cells[c]
		v.t += dt
		if v.s == "burn" and v.t >= pace:
			v.s = "ash"
			if c in goals:
				eaten += 1
			for d in SIDES:
				light(c + d)
		elif v.s == "hold" and v.t >= HOLD * (1.5 if GameOptions.calm_combat else 1.0):
			cells[c] = {"s": "burn", "t": 0.0}
			world.sound("foe_die", 0.6, -8.0)
			world.shake(2.0)
			world.hud.say("La barrera se llenó y se rompió", 3.0)
	queue_redraw()


## Canal que se une con sus vecinas, para que se lea el camino antes de que baje nada.
func _shape(c: Vector2i, inset: float) -> Array:
	var at := Vector2(c) * 32.0
	var out := [Rect2(at + Vector2(inset, inset), Vector2(32 - inset * 2, 32 - inset * 2))]
	for d in SIDES:
		if cells.has(c + d) or c in goals and d == Vector2i.LEFT and world.cave.inside(world.hero.position):
			out.append(Rect2(at + Vector2(inset, inset) + Vector2(d) * inset, Vector2(32 - inset * 2, 32 - inset * 2)))
	return out


func _draw() -> void:
	for c: Vector2i in cells:
		for r: Rect2 in _shape(c, 6.0):
			draw_rect(r, EDGE)
	for c: Vector2i in cells:
		for r: Rect2 in _shape(c, 8.0):
			draw_rect(r, GROOVE)
	for c: Vector2i in cells:
		var v: Dictionary = cells[c]
		var at := Vector2(c) * 32.0
		if v.s in ["burn", "ash", "hold"]:
			var k: float = clampf(v.t / pace, 0.15, 1.0) if v.s == "burn" else 1.0
			for r: Rect2 in _shape(c, 9.0):
				draw_rect(Rect2(r.get_center() - r.size * k / 2.0, r.size * k), Color("#0c0912"))
			var glint := [Color("#d2508c"), Color("#4fc0a8"), Color("#e6d25a"), Color("#8a5ad0")]
			for i in 3:
				var p := at + Vector2(10 + fposmod(clock * 7.0 + i * 5.0 + c.y * 3.0, 11.0), 12 + i * 4)
				draw_rect(Rect2(p.round(), Vector2(3, 1)), glint[(i + c.x) % 4])
		if v.s in ["cut", "hold", "clean"]:
			var across := cells.has(c + Vector2i.LEFT) or cells.has(c + Vector2i.RIGHT)
			var tint := Color.WHITE if v.s == "cut" else Color("#8fd8e8") if v.s == "clean" else Color("#8a7488")
			var push := Vector2(roundf(sin(clock * 30.0)), 0) if v.s == "hold" else Vector2.ZERO
			draw_texture(boom_v if across else boom_h, at + push, tint)
			if v.s == "hold":  # Cuánto le queda antes de romperse.
				var left: float = 1.0 - v.t / (HOLD * (1.5 if GameOptions.calm_combat else 1.0))
				draw_rect(Rect2(at + Vector2(3, -7), Vector2(26, 5)), DesignTokens.TV_INK_0)
				draw_rect(Rect2(at + Vector2(4, -6), Vector2(roundf(24.0 * left), 3)), DesignTokens.EMBER_300 if left > 0.35 or int(clock * 8.0) % 2 == 0 else DesignTokens.EMBER_500)


func _draw_flames() -> void:
	pass
