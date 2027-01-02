class_name LivingHud
extends Control
## Corazones, vida del jefe, título de zona, ayudas de teclas y bandas de cine.

var world: LivingForest
var bars := 0.0
var title := ""
var sub := ""
var title_time := 0.0
var boss_bar := 0.0
var boss_ghost := 1.0
var hint := ""
var hint_time := 0.0
var clock := 0.0
var beat := 0.0
var last := 10
var black := 1.0
var saved := 0.0
var full: Texture2D = load("res://assets/world/living/heart_full.png")
var empty: Texture2D = load("res://assets/world/living/heart_empty.png")
var font: Font = load(DesignTokens.FONT_PATH)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func announce(big: String, small: String) -> void:
	title = big
	sub = small
	title_time = 3.4


func say(text: String, seconds := 6.0) -> void:
	hint = text
	hint_time = seconds


func tick(dt: float) -> void:
	clock += dt
	title_time = maxf(0.0, title_time - dt)
	hint_time = maxf(0.0, hint_time - dt)
	saved = maxf(0.0, saved - dt)
	beat = maxf(0.0, beat - dt * 3.0)
	if world.hero.hearts != last:
		last = world.hero.hearts
		beat = 1.0
	bars = move_toward(bars, 1.0 if world.cinema else 0.0, dt * 4.0)
	black = move_toward(black, world.dark, dt * 1.6)
	var fighting := world.boss != null and world.boss.state not in ["sleep", "kneel"]
	boss_bar = move_toward(boss_bar, 1.0 if fighting else 0.0, dt * 2.0)
	if world.boss:
		boss_ghost = move_toward(boss_ghost, float(world.boss.life) / world.boss.full, dt * 0.25)
	queue_redraw()


func _text(at: Vector2, text: String, size: int, color: Color, center := false) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := (at - Vector2(w / 2.0 if center else 0.0, 0)).round()
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(0, 2)]:
		draw_string(font, p + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(DesignTokens.TV_INK_0, color.a))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	var h := roundf(26.0 * bars)
	if bars < 1.0:
		var hero := world.hero
		var a := 1.0 - bars
		for i in hero.max_hearts / 2:
			var low := hero.hearts <= 2 and fmod(clock, 0.7) < 0.35
			var grow := 2.0
			var at := Vector2(12 + i * 21, 12 - (roundf(sin(beat * PI) * 3.0) if i == (hero.hearts - 1) / 2 else 0.0) - (1 if low else 0))
			draw_texture_rect(empty, Rect2(at, empty.get_size() * grow), false, Color(1, 1, 1, a))
			var units := clampi(hero.hearts - i * 2, 0, 2)
			if units > 0:
				var part := 9.0 if units == 2 else 5.0
				draw_texture_rect_region(full, Rect2(at, Vector2(part, 8) * grow), Rect2(0, 0, part, 8), Color(1, 1, 1, a))
		if world.mark >= world.tool_mark:
			var key := GameOptions.key_label("eco")
			draw_rect(Rect2(12, 36, 12.0 + world.tool_texture.get_width() + TvFrame.width(font, key), 22), Color(DesignTokens.TV_INK_0, 0.72 * a))
			draw_texture(world.tool_texture, Vector2(14, 38), Color(1, 1, 1, a))
			_text(Vector2(18 + world.tool_texture.get_width(), 51), key, 11, Color(DesignTokens.EMBER_300, a))
		if world.band.show > 0.0:
			# Sintonía del grupo: sube si peleas bien y baja si fallas o te pegan.
			var s := minf(1.0, world.band.show) * a
			var top := 62.0 if world.mark >= world.tool_mark else 36.0
			draw_rect(Rect2(12, top, 116, 20), Color(DesignTokens.TV_INK_0, 0.72 * s))
			_text(Vector2(18, top + 14), "Grupo", 11, Color(DesignTokens.ASH_050, s))
			for i in 5:
				var fill := clampf(world.band.sync * 5.0 - i, 0.0, 1.0)
				var box := Rect2(60 + i * 13, top + 6, 10, 8)
				draw_rect(box, Color(DesignTokens.TV_INK_2, s))
				var ink := DesignTokens.AQUA_300.lerp(Color.WHITE, world.band.pulse * 0.5)
				draw_rect(Rect2(box.position, Vector2(roundf(10 * fill), 8)), Color(ink, s))
	if saved > 0.0:
		_text(Vector2(562, 24), "Guardado", 11, Color(DesignTokens.ASH_050, minf(1.0, saved * 2.0)))
	if boss_bar > 0.0:
		var w := roundf(300.0 * boss_bar)
		var p := Vector2(320 - w / 2.0, 334)
		_text(Vector2(320, 328), world.boss.title, 11, Color(DesignTokens.ASH_050, boss_bar), true)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(w + 4, 11)), DesignTokens.TV_INK_0)
		draw_rect(Rect2(p, Vector2(w, 7)), DesignTokens.TV_INK_2)
		draw_rect(Rect2(p, Vector2(roundf(w * boss_ghost), 7)), DesignTokens.EMBER_300)
		draw_rect(Rect2(p, Vector2(roundf(w * world.boss.life / world.boss.full), 7)), DesignTokens.EMBER_500)
		draw_rect(Rect2(p, Vector2(roundf(w * world.boss.life / world.boss.full), 2)), DesignTokens.EMBER_400)
	if title_time > 0.0:
		var a := minf(1.0, minf(title_time, 3.4 - title_time) * 2.5)
		_text(Vector2(320, 118), title, 22, Color(DesignTokens.EMBER_300, a), true)
		_text(Vector2(320, 136), sub, 11, Color(DesignTokens.ASH_050, a), true)
	if hint_time > 0.0 and bars < 0.5:
		var a := minf(1.0, hint_time * 3.0)
		var w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_rect(Rect2(roundf(320 - w / 2 - 10), 296, w + 20, 18), Color(DesignTokens.TV_INK_0, 0.72 * a))
		draw_string(font, Vector2(320 - w / 2, 309).round(), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(DesignTokens.ASH_050, a))
	if h > 0.0:
		draw_rect(Rect2(0, 0, 640, h), DesignTokens.TV_INK_0)
		draw_rect(Rect2(0, 360 - h, 640, h), DesignTokens.TV_INK_0)
	if black > 0.0:
		draw_rect(Rect2(0, 0, 640, 360), Color(DesignTokens.TV_INK_0, black))
