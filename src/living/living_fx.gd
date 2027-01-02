class_name LivingFx
extends Node2D
## Partículas, ondas y aire. Todo se dibuja en píxeles enteros.

const LIMIT := 420
var bits: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var slashes: Array[Dictionary] = []
var ghosts: Array[Dictionary] = []


func burst(at: Vector2, colors: Array, count: int, speed := 90.0, lift := 60.0, size := 2) -> void:
	for i in count:
		if bits.size() >= LIMIT:
			return
		var a := randf() * TAU
		bits.append({"p": at, "z": randf_range(2, 12), "v": Vector2(cos(a), sin(a) * 0.6) * randf_range(0.3, 1.0) * speed,
			"vz": randf_range(0.3, 1.0) * lift, "g": 190.0, "t": randf_range(0.35, 0.75), "c": colors[randi() % colors.size()], "s": size, "drag": 3.0})


## Lo que flota: hojas, ceniza, chispas, motas de sol.
func drift(at: Vector2, color: Color, velocity: Vector2, life: float, size := 1, sway := 10.0) -> void:
	if bits.size() < LIMIT:
		bits.append({"p": at, "z": 0.0, "v": velocity, "vz": 0.0, "g": 0.0, "t": life, "c": color, "s": size, "drag": 0.0, "w": sway, "o": randf() * TAU})


func ring(at: Vector2, radius: float, color: Color, life := 0.3) -> void:
	rings.append({"p": at, "r": radius, "c": color, "t": life, "m": life})


func slash(at: Vector2, angle: float, reach: float, spread: float, side: int, life := 0.13) -> void:
	slashes.append({"p": at, "a": angle, "r": reach, "w": spread, "d": side, "t": life, "m": life})


func ghost(tex: Texture2D, region: Rect2, at: Vector2) -> void:
	ghosts.append({"x": tex, "r": region, "p": at, "t": 0.22})


func tick(dt: float) -> void:
	for b in bits:
		b.t -= dt
		b.p += b.v * dt
		b.v *= maxf(0.0, 1.0 - b.drag * dt)
		if b.g > 0.0:
			b.vz -= b.g * dt
			b.z = maxf(0.0, b.z + b.vz * dt)
	bits = bits.filter(func(b: Dictionary) -> bool: return b.t > 0.0)
	for group: Array[Dictionary] in [rings, slashes, ghosts]:
		for g in group:
			g.t -= dt
	rings = rings.filter(func(g: Dictionary) -> bool: return g.t > 0.0)
	slashes = slashes.filter(func(g: Dictionary) -> bool: return g.t > 0.0)
	ghosts = ghosts.filter(func(g: Dictionary) -> bool: return g.t > 0.0)
	queue_redraw()


func _draw() -> void:
	for g in ghosts:
		draw_texture_rect_region(g.x, Rect2(g.p, g.r.size), g.r, Color(0.45, 0.95, 0.95, g.t * 2.2))
	for r in rings:
		var k: float = 1.0 - r.t / r.m
		var c: Color = r.c
		c.a = 1.0 - k
		draw_set_transform(r.p, 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, maxf(2.0, r.r * (1.0 - pow(1.0 - k, 3.0))), 0, TAU, 40, c, 3.0 if k < 0.5 else 2.0)
	draw_set_transform(Vector2.ZERO)
	for s in slashes:
		_draw_slash(s)
	for b in bits:
		var p: Vector2 = b.p - Vector2(0, b.z)
		if b.has("w"):
			p.x += sin(b.t * 2.4 + b.o) * b.w
		var c: Color = b.c
		c.a *= minf(1.0, b.t * 4.0)
		draw_rect(Rect2(p.round(), Vector2(b.s, b.s)), c)


## Media luna que barre: gruesa donde va el golpe y fina en la cola.
func _draw_slash(s: Dictionary) -> void:
	var k: float = 1.0 - s.t / s.m
	var head: float = s.a + s.d * s.w * (minf(1.0, k * 2.2) - 0.5)
	var length: float = s.w * (1.0 - maxf(0.0, k - 0.45) * 1.6)
	for band: Array in [[0.0, DesignTokens.EMBER_400], [2.0, DesignTokens.EMBER_300], [4.0, Color.WHITE]]:
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 13:
			var f := i / 12.0
			var a: float = head - s.d * length * f
			var thick: float = (13.0 - band[0] * 2.4) * pow(1.0 - f, 0.8)
			var dir := Vector2(cos(a), sin(a) * 0.8)
			outer.append(s.p + dir * (s.r - band[0] * 0.5))
			inner.append(s.p + dir * (s.r - band[0] * 0.5 - maxf(0.6, thick)))
		for i in 12:
			draw_colored_polygon(PackedVector2Array([outer[i], outer[i + 1], inner[i + 1]]), band[1])
			draw_colored_polygon(PackedVector2Array([outer[i], inner[i + 1], inner[i]]), band[1])
