class_name LivingTalk
extends Control
## Diálogo junto a quien habla: busto del propio personaje, globo con cola,
## voz por sílabas, pausas en la puntuación y palabras que se mueven.

signal finished

const CAST := ["ilan", "bruma", "tito", "rasgo", "soldado", "coral", "capataz", "operario", "nix", "gemela", "nino_costa", "suri", "campesina", "fumigador", "nina_llanura", "abuela_paramo", "calderero", "yara", "aurelio", "rosa", "julian", "pescadora"]
const NAMES := {"ilan": "Ilan", "bruma": "Bruma", "tito": "Tito", "rasgo": "Comandante Rasgo", "guardian": "Guardián del Bosque", "coral": "Coral", "capataz": "Capataz", "nix": "Nix", "gemela": "Amparo", "nino_costa": "Niño de la playa", "suri": "Suri", "campesina": "Campesina", "nina_llanura": "Niña de la Llanura", "abuela_paramo": "Abuela del páramo", "calderero": "Calderero", "yara": "Yara", "aurelio": "Aurelio", "rosa": "Rosa", "julian": "Julián", "pescadora": "Marina"}
const PITCH := {"ilan": 1.0, "bruma": 1.18, "tito": 1.5, "rasgo": 0.72, "guardian": 0.55, "coral": 1.32, "capataz": 0.66, "soldado": 0.9, "nix": 1.08, "gemela": 1.12, "nino_costa": 1.6, "suri": 0.94, "campesina": 1.05, "nina_llanura": 1.55, "abuela_paramo": 0.86, "calderero": 0.78, "yara": 0.92, "aurelio": 0.7, "rosa": 1.1, "julian": 0.76, "pescadora": 1.16}
const WIDTH := 236.0

var world: LivingForest
var lines: Array = []
var index := -1
var shown := 0.0
var wait := 0.0
var clock := 0.0
var speaker: Node2D = null
var open := 0.0
var label := RichTextLabel.new()
var plain := ""
var voice := AudioStreamPlayer.new()
var picks: Array = []  ## Opciones elegidas, en orden.
var pulse := 0.0
var choice := 0
var picked := -1


func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.bbcode_enabled = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("normal_font", load(DesignTokens.FONT_PATH))
	label.add_theme_font_size_override("normal_font_size", DesignTokens.FONT_SIZE_BODY)
	label.add_theme_color_override("default_color", DesignTokens.TV_INK_0)
	label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	add_child(label)
	voice.stream = _syllable()
	voice.volume_db = -10.0
	voice.bus = GameAudio.BUS_EFFECTS
	voice.max_polyphony = 3
	add_child(voice)


## Una sílaba corta y blanda; cada persona la oye a su altura.
func _syllable() -> AudioStreamWAV:
	var data := PackedByteArray()
	var n := 1500
	data.resize(n * 2)
	for i in n:
		var t := i / 22050.0
		var env := minf(1.0, i / 90.0) * pow(1.0 - float(i) / n, 1.6)
		var f := 250.0 + 40.0 * sin(t * 60.0)
		var s := sin(TAU * f * t) * 0.6 + sin(TAU * f * 2.0 * t) * 0.25 + sin(TAU * f * 3.0 * t) * 0.12
		data.encode_s16(i * 2, int(s * env * 15000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = data
	return w


func start(script: Array) -> void:
	lines = script
	index = -1
	open = 0.0
	visible = true
	_next()


func line() -> Dictionary:
	return lines[index]


func _next() -> void:
	index += 1
	if index >= lines.size():
		visible = false
		speaker = null
		finished.emit()
		return
	shown = 0.0
	wait = 0.12
	picked = -1
	choice = 0
	open = 0.0
	speaker = world.actor(line().who)
	label.text = line().text
	plain = label.get_parsed_text()
	label.visible_characters = 0
	if world.has_method("point_at"):
		world.point_at(speaker)


func tick(dt: float, pressed: Dictionary) -> void:
	if not visible:
		return
	clock += dt
	open = minf(1.0, open + dt * (100.0 if DesignTokens.reduced_motion else 7.0))
	pulse = maxf(0.0, pulse - dt * 9.0)
	var full := shown >= plain.length()
	if not full:
		wait -= dt
		while wait <= 0.0 and shown < plain.length():
			var c := plain[int(shown)]
			shown += 1
			var slow: float = {"sad": 1.7, "scared": 0.8}.get(line().get("mood", ""), 1.0)
			wait += (0.26 if c in ".?!" else 0.13 if c == "," else 0.026) * slow * [0.0, 1.0, 0.5][GameOptions.text_speed]
			if c != " " and int(shown) % 2 == 0:
				pulse = 1.0
				voice.pitch_scale = PITCH.get(line().who, 1.0) * randf_range(0.92, 1.1)
				voice.play()
		label.visible_characters = int(shown)
	var options: Array = line().get("options", [])
	if full and not options.is_empty():
		if pressed.get("up", false) or pressed.get("down", false):
			choice = posmod(choice + (1 if pressed.get("down", false) else -1), options.size())
			world.sound("step1", 1.6)
	if pressed.get("confirm", false) or pressed.get("attack", false):
		if not full:
			shown = plain.length()
			label.visible_characters = -1
		elif not options.is_empty():
			var reply: Dictionary = options[choice][1]
			picks.append(choice)
			lines.insert(index + 1, reply)
			_next()
		else:
			_next()
	if visible:
		_layout()
		queue_redraw()


func _layout() -> void:
	label.size = Vector2(WIDTH - 20, 120)
	label.position = _box().position + Vector2(10, 17)


func _box() -> Rect2:
	var rows := maxi(2, label.get_line_count())
	var h: float = 26.0 + rows * DesignTokens.LINE_HEIGHT + line().get("options", []).size() * 14.0
	var at := world.to_screen(speaker.position) if speaker else Vector2(320, 200)
	var x := clampf(at.x - WIDTH * 0.35, 92.0, 628.0 - WIDTH)
	var y := at.y - (132.0 if speaker == world.guardian else 66.0) - h
	if y < 30.0:
		y = at.y + 22.0
	return Rect2(Vector2(x, clampf(y, 30.0, 322.0 - h)).round(), Vector2(WIDTH, h))


func _draw() -> void:
	if index < 0 or index >= lines.size():
		return
	var ink := DesignTokens.TV_INK_0
	var paper := Color("#fbf1dc")
	var box := _box()
	var k := 1.0 - pow(1.0 - open, 3.0)
	label.modulate.a = k
	var at := world.to_screen(speaker.position) if speaker else box.get_center()
	box.position.y += roundf((1.0 - k) * 6.0)
	# Globo con esquinas comidas y cola hacia quien habla.
	draw_rect(Rect2(box.position + Vector2(3, 4), box.size), Color(ink, 0.35 * k))
	for r: Array in [[0, 2, ink], [2, 0, ink]]:
		draw_rect(box.grow_individual(-r[0], -r[1], -r[0], -r[1]), Color(r[2], k))
	draw_rect(box.grow_individual(-2, -4, -2, -4), Color(paper, k))
	draw_rect(box.grow_individual(-4, -2, -4, -2), Color(paper, k))
	var below := at.y > box.end.y
	var tx := clampf(at.x, box.position.x + 14, box.end.x - 14)
	for i in 8:
		var w := 8 - i
		var ty := box.end.y - 2 + i if below else box.position.y + 1 - i
		draw_rect(Rect2(roundf(tx - w), ty, w * 2, 1), Color(ink, k))
		if w > 2:
			draw_rect(Rect2(roundf(tx - w + 2), ty, w * 2 - 4, 1), Color(paper, k))
	_bust(box, k)
	var font: Font = load(DesignTokens.FONT_PATH)
	var name: String = world.guardian_name if line().who == "guardian" else NAMES.get(line().who, line().who)
	var nw := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 12
	draw_rect(Rect2(box.position + Vector2(8, -7), Vector2(nw, 16)), Color(ink, k))
	draw_rect(Rect2(box.position + Vector2(9, -6), Vector2(nw - 2, 14)), Color(DesignTokens.EMBER_300, k))
	draw_string(font, box.position + Vector2(14, 5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(ink, k))
	if shown < plain.length():
		return
	var options: Array = line().get("options", [])
	for i in options.size():
		var y: float = box.end.y - 6 - (options.size() - 1 - i) * 14.0
		if i == choice:
			draw_rect(Rect2(box.position.x + 8, y - 10, box.size.x - 16, 13), Color(DesignTokens.EMBER_300, 0.55))
			draw_string(font, Vector2(box.position.x + 12 + roundf(sin(clock * 7.0)), y), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		draw_string(font, Vector2(box.position.x + 22, y), options[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
	if options.is_empty():
		var p := box.end + Vector2(-15, -11 + roundf(sin(clock * 6.0) * 1.5))
		for i in 4:
			draw_rect(Rect2(p + Vector2(i, i), Vector2(8 - i * 2, 1)), ink)


## El busto es el sprite del personaje a 2x, con vida según el ánimo.
func _bust(box: Rect2, k: float) -> void:
	var who: String = line().who
	var frame := Rect2(box.position + Vector2(-80, box.size.y - 74), Vector2(74, 74))
	frame.position.x -= roundf((1.0 - k) * 14.0)
	var mood: String = line().get("mood", "")
	var bob := Vector2(0, -roundf(pulse * 2.0))
	match mood:
		"scared": bob.x += roundf(sin(clock * 42.0) * 1.2)
		"happy": bob.y -= absf(roundf(sin(clock * 7.0) * 4.0))
		"sad": bob.y += 4
	draw_rect(Rect2(frame.position + Vector2(3, 4), frame.size), Color(DesignTokens.TV_INK_0, 0.35 * k))
	draw_rect(frame, Color(DesignTokens.TV_INK_0, k))
	draw_rect(frame.grow(-2), Color(Color("#6f4a63") if mood in ["sad", "scared"] else Color("#d98b4a"), k))
	draw_rect(Rect2(frame.position + Vector2(2, 46), Vector2(70, 26)), Color(DesignTokens.TV_INK_2 if mood in ["sad", "scared"] else Color("#b4623f"), k))
	var tex: Texture2D
	var src: Rect2
	if CAST.has(who):
		tex = load("res://assets/world/living/cast_%s.png" % who)
		var idle: Dictionary = LivingCast.pages()[who].idle
		var breath := int(clock * 1.8) % 2
		src = Rect2(breath * 64 + 15, (int(idle.row) + 2) * 64 + (17 if who in ["tito", "nino_costa"] else 9), 34, 33)
	else:
		tex = load("res://assets/world/living/%s.png" % world.guardian_art)
		src = world.guardian_bust
	var scale2 := Vector2(68, 66)
	var dst := Rect2(frame.position + Vector2(3, 5) + bob, scale2)
	var cut := maxf(0.0, dst.end.y - (frame.end.y - 2))
	dst.size.y -= cut
	src.size.y -= cut * src.size.y / scale2.y
	draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, k))
