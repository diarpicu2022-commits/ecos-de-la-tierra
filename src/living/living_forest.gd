class_name LivingForest
extends Node2D
## Tramo jugable del Bosque de las Cenizas: dirección nueva de movimiento, mundo y diálogo.
## Suelto a propósito. No toca la partida guardada ni el juego que ya existe.

const DATA := "res://data/world/living_forest.json"
const ART := "res://assets/world/living/"
const SWAY := {"oak": 1.3, "oak2": 1.3, "oak3": 1.1, "pine": 1.0, "fern": 1.6, "berry": 0.8}
const LIFT_LIGHT := Color(0.70, 0.65, 0.84)
const DAY := Color(1.0, 0.98, 0.94)
const ARENA := Rect2(1072, 292, 336, 240)

var tile := 32
var cells: Array = []
var hero := LivingHero.new()
var bruma := LivingCast.new()
var tito := LivingCast.new()
var rasgo := LivingCast.new()
var canopy: Array = []
var guardian := Sprite2D.new()
var boss: LivingBoss
var foes: Array[LivingFoe] = []
var things := Node2D.new()
var fx := LivingFx.new()
var under := Node2D.new()
var camera := Camera2D.new()
var tone := CanvasModulate.new()
var sky := ColorRect.new()
var talk := LivingTalk.new()
var hud := LivingHud.new()
var glow_texture: Texture2D
var ground: ShaderMaterial
var prop_mats := {}
var solids: Array[Vector3] = []
var plants: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var hearts: Array[Dictionary] = []
var birds: Array[Dictionary] = []
var flies: Array[Dictionary] = []
var falls: Array[Sprite2D] = []
var fires: Array[Dictionary] = []
var clock := 0.0
var stop := 0
var tremble := 0.0
var health := 0.0
var heal_radius := 0.0
var healing := false
var cinema := false
var dark := 0.0
var stage := "intro"
var focus: Node2D = null
var focus_point := Vector2.INF
var look := Vector2.ZERO
var trail: Array[Vector2] = []
var bot: Callable  ## La prueba automática pone aquí sus manos.
var music := AudioStreamPlayer.new()
var ambient := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var spawn := Vector2(8.9, 31) * 32.0
var last_attack := -9.0


func _ready() -> void:
	DesignTokens.load_settings()
	GameAudio.process_mode = Node.PROCESS_MODE_DISABLED
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	cells = data.cells
	canopy = data.canopy
	glow_texture = _glow()
	_build_ground(data)
	under.z_index = 0
	under.draw.connect(_draw_under)
	add_child(under)
	things.y_sort_enabled = true
	add_child(things)
	_build_props(data)
	_build_actors()
	fx.z_index = 5
	fx.material = CanvasItemMaterial.new()
	fx.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(fx)
	add_child(tone)
	tone.color = LIFT_LIGHT
	camera.position = Vector2(1240, 420)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = data.w * tile
	camera.limit_bottom = data.h * tile
	add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.material = ShaderMaterial.new()
	sky.material.shader = load("res://src/living/living_sky.gdshader")
	layer.add_child(sky)
	hud.world = self
	layer.add_child(hud)
	talk.world = self
	layer.add_child(talk)
	music.volume_db = -17.0
	ambient.volume_db = -20.0
	add_child(music)
	add_child(ambient)
	ambient.stream = _loop("amb_forest")
	ambient.play()
	_play_music("music_forest")
	for i in 12:
		var v := AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for i in 9:
		birds.append({"p": Vector2(randf_range(100, 1380), randf_range(120, 1000)), "v": Vector2.ZERO, "z": 0.0, "f": false, "o": randf() * 9, "s": 1})
	for i in 10:
		flies.append({"h": Vector2(randf_range(80, 1400), randf_range(330, 1000)), "o": randf() * 99, "c": [DesignTokens.BLOOM_500, DesignTokens.AQUA_300, DesignTokens.EMBER_300, DesignTokens.BLOOM_300].pick_random()})
	hearts.append({"p": Vector2(172, 104), "t": 9.0, "z": 4.0, "v": 0.0, "big": true})
	_opening()


func _glow() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(0.45, 0.45, 0.45, 1), Color(0, 0, 0, 1)])
	g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _loop(file: String) -> AudioStream:
	var s: AudioStreamOggVorbis = load("res://assets/audio/living/%s.ogg" % file)
	s.loop = true
	return s


func _play_music(file: String) -> void:
	var t := create_tween()
	t.tween_property(music, "volume_db", -50.0, 0.5)
	t.tween_callback(func() -> void:
		music.stream = _loop(file)
		music.play())
	t.tween_property(music, "volume_db", -17.0, 1.0)


func sound(file: String, pitch := 1.0, volume := -9.0) -> void:
	for v in voices:
		if not v.playing:
			v.stream = load("res://assets/audio/living/%s.ogg" % file)
			v.pitch_scale = pitch
			v.volume_db = volume
			v.play()
			return


func _build_ground(data: Dictionary) -> void:
	var g := Sprite2D.new()
	g.centered = false
	g.texture = load(ART + "ground_sick_0.png")
	ground = ShaderMaterial.new()
	ground.shader = load("res://src/living/living_ground.gdshader")
	for n in ["sick_1", "well_0", "well_1"]:
		ground.set_shader_parameter(n, load(ART + "ground_%s.png" % n))
	g.material = ground
	add_child(g)
	for f: Array in data.falls:
		for row in int(f[2]) + 2:
			var s := Sprite2D.new()
			s.centered = false
			s.position = Vector2(f[0], f[1] + row) * tile - Vector2(0, 6 if row == 0 else 0)
			s.region_enabled = true
			s.set_meta("row", 0 if row == 0 else 4 if row == int(f[2]) + 1 else 2 + row % 2)
			add_child(s)
			falls.append(s)
	var b := Sprite2D.new()
	b.centered = false
	b.texture = load(ART + "bridge.png")
	b.position = Vector2(data.bridge[0], data.bridge[1]) * tile
	add_child(b)


func _build_props(data: Dictionary) -> void:
	for p: Dictionary in data.props:
		var kind: String = p.k
		if not prop_mats.has(kind):
			var m := ShaderMaterial.new()
			m.shader = load("res://src/living/living_prop.gdshader")
			m.set_shader_parameter("well", load(ART + kind + "_well.png"))
			var still := kind.begins_with("rock") or kind in ["stump", "lily"]
			m.set_shader_parameter("sway", 0.0 if still else SWAY.get(kind, 1.9 if kind.begins_with("grass") else 1.0))
			m.set_shader_parameter("bend", 9.0 if kind.begins_with("grass") else 4.0 if kind.begins_with("flower") or kind == "fern" else 0.0)
			prop_mats[kind] = m
		var s := Sprite2D.new()
		s.texture = load(ART + kind + "_sick.png")
		s.centered = false
		s.offset = Vector2(-s.texture.get_width() / 2, -s.texture.get_height())
		s.position = Vector2(p.x, p.y)
		s.material = prop_mats[kind]
		if kind == "lily":
			add_child(s)
			continue
		things.add_child(s)
		if p.r > 0:
			solids.append(Vector3(p.x, p.y - 4, p.r))
		if kind.begins_with("grass") or kind.begins_with("bush"):
			plants.append({"n": s, "k": kind, "i": solids.size() - 1 if p.r > 0 else -1})


func _build_actors() -> void:
	hero.world = self
	hero.position = spawn
	hero.face = Vector2.UP
	things.add_child(hero)
	var lamp := PointLight2D.new()
	lamp.texture = glow_texture
	lamp.color = Color(1.0, 0.86, 0.66)
	lamp.energy = 0.55
	lamp.texture_scale = 1.5
	lamp.position.y = -18
	hero.add_child(lamp)
	bruma.setup("bruma")
	bruma.position = Vector2(14.2, 25.2) * tile
	things.add_child(bruma)
	tito.setup("tito")
	tito.position = Vector2(24.2, 15.6) * tile
	things.add_child(tito)
	rasgo.setup("rasgo")
	rasgo.face = Vector2.LEFT
	rasgo.position = Vector2(1168, 442)
	things.add_child(rasgo)
	boss = LivingBoss.new()
	boss.world = self
	boss.position = Vector2(1240, 420)
	boss.visible = false  # Sale de la tierra cuando Rasgo se va.
	things.add_child(boss)
	for at: Vector2 in [Vector2(18.6, 23.2), Vector2(20.6, 24.6), Vector2(17.6, 25.4)]:
		_foe(at * tile, "leaper", "meadow")
	for at: Vector2 in [Vector2(20.0, 15.6), Vector2(17.5, 14.2)]:
		_foe(at * tile, "spitter", "terrace")
	_foe(Vector2(18.8, 16.6) * tile, "logger", "terrace")
	for at: Vector2 in [Vector2(13.3, 20.6), Vector2(14.0, 20.8), Vector2(14.7, 20.6)]:
		_fire(at * tile, "gate_a")
	for y in 3:
		_fire(Vector2(33.4, 13.0 + y * 0.75) * tile, "gate_b")


func _foe(at: Vector2, kind: String, group: String) -> void:
	var f: LivingFoe = LivingLogger.new() if kind == "logger" else LivingFoe.new()
	f.world = self
	f.kind = kind
	f.position = at
	f.set_meta("group", group)
	things.add_child(f)
	foes.append(f)


## Fuego que cierra el paso hasta que su grupo de brasas se apaga.
func _fire(at: Vector2, gate: String) -> void:
	var s := Sprite2D.new()
	s.texture = load(ART + "fire.png")
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, 48, 48)
	s.centered = false
	s.offset = Vector2(-24, -42)
	s.position = at
	s.material = ShaderMaterial.new()
	s.material.shader = load("res://src/living/living_beast.gdshader")
	s.material.set_shader_parameter("flicker", 2.0)
	var l := PointLight2D.new()
	l.texture = glow_texture
	l.color = Color(1.0, 0.55, 0.25)
	l.position.y = -14
	s.add_child(l)
	things.add_child(s)
	fires.append({"n": s, "g": gate, "f": 0.0, "off": false})


# --- Terreno ---------------------------------------------------------------

func cell(p: Vector2) -> String:
	var x := int(floor(p.x / tile))
	var y := int(floor(p.y / tile))
	if y < 0 or y >= cells.size() or x < 0 or x >= cells[0].length():
		return "F"
	return cells[y][x]


func on_ladder(p: Vector2) -> bool:
	return cell(p) == "L"


func open_at(p: Vector2, big := false) -> bool:
	for d: Vector2 in [Vector2(-7, -5), Vector2(7, -5), Vector2(-7, 2), Vector2(7, 2)]:
		if cell(p + d) in "FW":
			return false
	if not big and shaded(p):
		return false
	for s in solids:
		var d := Vector2(p.x - s.x, (p.y - s.y) * 1.5)
		if d.length_squared() < (s.z + 5.0) * (s.z + 5.0) and not big:
			return false
	for f in fires:
		if not f.off and p.distance_to(f.n.position) < 20.0:
			return false
	if stage == "boss" and not ARENA.has_point(p):
		return false
	return true


## Detrás de una copa no se camina: el bosque es una masa y el claro es el camino.
func shaded(p: Vector2) -> bool:
	for dx: int in [-10, -3, 3, 10]:
		var x := int(p.x + dx) / 8
		var y := int(p.y) / 8
		if y >= 0 and y < canopy.size() and x >= 0 and x < canopy[0].length() and canopy[y][x] == "1":
			return true
	return false


func slide(p: Vector2, delta: Vector2, big := false) -> Vector2:
	var steps := maxi(1, int(ceil(delta.length() / 4.0)))
	var d := delta / steps
	for i in steps:
		if open_at(p + d, big):
			p += d
		elif open_at(p + Vector2(d.x, 0), big):
			p.x += d.x
		elif open_at(p + Vector2(0, d.y), big):
			p.y += d.y
		else:
			# Rodea esquinas en vez de quedarse pegado.
			var side := d.orthogonal()
			if open_at(p + d + side * 2.0, big):
				p += side * 0.7
			elif open_at(p + d - side * 2.0, big):
				p -= side * 0.7
	return p


func ledge(p: Vector2) -> bool:
	return cell(p + Vector2(0, 8)) == "F" and landing(p) != Vector2.INF


func landing(p: Vector2) -> Vector2:
	var y := floorf((p.y + 8) / tile)
	while cell(Vector2(p.x, y * tile + 4)) == "F":
		y += 1
		if y > 40:
			return Vector2.INF
	for extra in [12, 20, 28]:
		var q := Vector2(p.x, y * tile + extra)
		if open_at(q):
			return q
	return Vector2.INF


# --- Golpes ----------------------------------------------------------------

## El golpe se corrige un poco hacia lo que hay delante. Se siente justo, no automático.
func assist(from: Vector2, dir: Vector2) -> Vector2:
	var best := dir
	var far := 74.0
	for f: Node2D in _targets():
		var d := f.position - from
		if d.length() < far and absf(dir.angle_to(d)) < 0.9:
			far = d.length()
			best = d.normalized()
	return best


func near_foe(reach: float) -> bool:
	return _targets().any(func(f: Node2D) -> bool: return f.position.distance_to(hero.position) < reach)


func _targets() -> Array:
	var out: Array = []
	out.append_array(foes)
	if boss.state not in ["sleep", "kneel"]:
		out.append(boss)
	return out


func hit(from: Vector2, reach: float, dir: Vector2, spread: float, power: int, push: float) -> void:
	var landed := false
	for f: Node2D in _targets():
		var d := f.position - from
		var room := reach + (30.0 if f == boss else 12.0)
		if d.length() < room and (spread >= TAU or d.length() < 18.0 or absf(dir.angle_to(d)) < spread / 2.0):
			f.strike(power, d.normalized() * push)
			landed = true
	for s in shots:
		var d: Vector2 = s.p - from
		if not s.mine and d.length() < reach + 14.0 and (spread >= TAU or absf(dir.angle_to(d)) < spread / 2.0 + 0.3):
			s.mine = true
			s.v = (dir if dir != Vector2.ZERO else d.normalized()) * 260.0
			s.t = 1.4
			landed = true
	if landed:
		freeze(7 if power > 1 else 4)
		shake(4.0 if power > 1 else 2.0)
		sound("hit2" if power > 1 else "hit1", randf_range(0.92, 1.1))
	var cut := false
	for p in plants:
		var n: Sprite2D = p.n
		if n == null:
			continue
		var d := n.position - from
		if d.length() < reach + 6.0 and (spread >= TAU or absf(dir.angle_to(d)) < spread / 2.0 + 0.2):
			cut = true
			_cut(p)
	plants = plants.filter(func(p: Dictionary) -> bool: return p.n != null)
	if cut:
		sound("cut", randf_range(1.0, 1.25), -12.0)


func _cut(p: Dictionary) -> void:
	var n: Sprite2D = p.n
	var well := n.position.distance_to(boss.position) < heal_radius
	var tints: Array = [DesignTokens.TV_LEAF_4, DesignTokens.TV_LEAF_5, DesignTokens.TV_LEAF_6] if well else [Color("#e8c46a"), Color("#c48a52"), Color("#f4d699")]
	fx.burst(n.position - Vector2(0, 8), tints, 9, 90, 90, 2)
	if p.i >= 0:
		solids[p.i] = Vector3(-999, -999, 0)
	if randf() < 0.13 and hero.hearts < hero.max_hearts:
		_drop(n.position)
	p.n = null
	n.queue_free()


func _drop(at: Vector2) -> void:
	hearts.append({"p": at, "t": 9.0, "z": 4.0, "v": 90.0, "big": false})


func may_attack(who: LivingFoe) -> bool:
	# Se turnan: el grupo rodea, pero no salta todo a la vez.
	if clock - last_attack < 0.55:
		return false
	last_attack = clock
	return who.position.distance_to(camera.get_screen_center_position()) < 330.0


func spit(from: Vector2, dir: Vector2) -> void:
	shots.append({"p": from, "v": dir * 118.0, "t": 2.6, "mine": false})
	sound("foe_leap", 1.4, -13.0)


func freeze(frames: int) -> void:
	if not DesignTokens.reduced_motion:
		stop = maxi(stop, frames)


func shake(pixels: float) -> void:
	if not DesignTokens.reduced_motion:
		tremble = maxf(tremble, pixels)


func release(foe: LivingFoe) -> void:
	foes.erase(foe)
	var man := foe is LivingLogger
	if man:
		sound("hit2", 0.8)
		hud.say("El talador suelta el hacha y corre", 3.0)
	else:
		sound("foe_die", randf_range(1.0, 1.2), -13.0)
		fx.ring(foe.position - Vector2(0, 10), 30, DesignTokens.EMBER_300)
		fx.burst(foe.position - Vector2(0, 16), [DesignTokens.EMBER_300, DesignTokens.EMBER_400, Color("#5c5268")], 22, 150, 120, 2)
	if randf() < 0.6:
		_drop(foe.position)
	var group: String = foe.get_meta("group")
	if man:
		(foe as LivingLogger).run_away()
	else:
		foe.queue_free()
	if not foes.any(func(f: LivingFoe) -> bool: return f.get_meta("group") == group):
		if group == "meadow":
			_open("gate_a")
			_story([{"who": "bruma", "mood": "happy", "text": "¡El paso está libre! Sube por la escalera."},
				{"who": "bruma", "text": "Y si tienes prisa por bajar, camina hacia el borde. [color=#b8443f]Se salta.[/color]"}])
		elif group == "terrace":
			_open("gate_b")
			_meet_tito()


func _open(gate: String) -> void:
	sound("door")
	for f in fires:
		if f.g == gate:
			f.off = true
			fx.burst(f.n.position - Vector2(0, 10), [Color("#5c5268"), DesignTokens.EMBER_300], 12, 60, 90)


# --- Historia --------------------------------------------------------------

func actor(who: String) -> Node2D:
	return {"ilan": hero, "bruma": bruma, "tito": tito, "rasgo": rasgo, "guardian": guardian}.get(who)


func point_at(who: Node2D) -> void:
	focus = who


func _story(script: Array) -> void:
	cinema = true
	hero._go("talk")
	talk.start(script)
	await talk.finished
	cinema = false
	focus = null
	hero._go("free")


func _wait(seconds: float) -> void:
	var until := clock + seconds
	while clock < until and is_inside_tree():
		await get_tree().physics_frame


func _opening() -> void:
	cinema = true
	hero._go("talk")
	focus_point = Vector2(1190, 420)
	camera.position = focus_point
	await _wait(1.6)
	focus_point = Vector2(930, 330)
	await _wait(1.5)
	focus_point = Vector2.INF
	hud.announce("Bosque de las Cenizas", "Aquí el río todavía recuerda el verde")
	await _wait(2.0)
	hero._go("free")
	cinema = false
	stage = "walk"
	hud.say("Flechas o WASD para caminar   X esquiva")


func _meet_bruma() -> void:
	stage = "meadow"
	bruma.face = hero.position - bruma.position
	await _story([
		{"who": "bruma", "mood": "scared", "text": "¡Quieto ahí! El suelo sigue [wave amp=14 freq=7]caliente[/wave]."},
		{"who": "ilan", "text": "Vengo de Valdehoja. Busco lo que prendió este fuego."},
		{"who": "bruma", "text": "Soy Bruma. Este bosque era mi casa.", "mood": "sad"},
		{"who": "bruma", "text": "¿De verdad piensas subir?", "options": [
			["Alguien tiene que hacerlo.", {"who": "bruma", "mood": "happy", "text": "Eso mismo dije yo. Voy contigo."}],
			["Solo si vienes conmigo.", {"who": "bruma", "mood": "happy", "text": "Menos mal. Me aburría hablando con los troncos."}]]},
		{"who": "bruma", "text": "Esas [color=#b8443f]brasas[/color] se agachan antes de saltar. Espera, apártate y pega."},
	])
	hud.say("Z golpea, tres seguidos   Sostén Z y suelta para girar", 8.0)


func _meet_tito() -> void:
	await _wait(0.5)
	await _story([
		{"who": "tito", "mood": "scared", "text": "¿Ya... ya se fueron? [shake rate=20 level=6]Escupían fuego[/shake]."},
		{"who": "ilan", "text": "Ya pasó, Tito. ¿Qué haces tan arriba?"},
		{"who": "tito", "mood": "sad", "text": "Mi cometa cayó pasando el puente. Pero allá hay algo [wave amp=16 freq=6]enorme[/wave]."},
		{"who": "bruma", "text": "La Llama. Cuando se estrella contra el suelo queda sin aire. [color=#b8443f]Ahí es cuando.[/color]"},
	])
	hud.say("El puente está al oriente", 5.0)


## El hombre detrás del fuego: primero se le oye, después aparece lo que dejó arder.
func _meet_rasgo() -> void:
	stage = "rasgo"
	hero.face = Vector2.RIGHT
	await _story([
		{"who": "rasgo", "text": "Alto. Este bosque es de la Compañía Áurea. Da pan a mil familias."},
		{"who": "ilan", "text": "Lo que da es ceniza. Mira a tu alrededor."},
		{"who": "rasgo", "mood": "sad", "text": "Yo también crecí entre campos muertos. ¿Y tú qué les das?", "options": [
			["Todavía no lo sé.", {"who": "rasgo", "text": "Al menos no mientes. Vete antes de que despierte."}],
			["Agua, para empezar.", {"who": "rasgo", "text": "Agua. Mi madre decía lo mismo. Vete antes de que despierte."}]]},
	])
	cinema = true
	hero._go("talk")
	focus = rasgo
	for goal: Vector2 in [Vector2(1300, 440), Vector2(1452, 372)]:
		while rasgo.position.distance_to(goal) > 2.0:
			var next := rasgo.position.move_toward(goal, 1.15)
			rasgo.travel(next - rasgo.position, 1.0 / 60.0)
			rasgo.position = next
			if rasgo.position.x > 1400.0:
				rasgo.modulate.a = maxf(0.0, rasgo.modulate.a - 0.03)
			await get_tree().physics_frame
	rasgo.visible = false
	focus = null
	stage = "meadow"
	_meet_boss()


func _meet_boss() -> void:
	stage = "boss"
	cinema = true
	hero._go("talk")
	focus = boss
	_play_music("music_boss")
	boss.modulate.a = 0.0
	boss.visible = true
	for i in 54:
		if i % 9 == 0:
			sound("slam", 0.6 + i * 0.006, -14.0)
			shake(2.0 + i * 0.06)
		fx.burst(boss.position + Vector2(randf_range(-34, 34), randf_range(-10, 8)), [Color("#7d4b35"), Color("#a06741"), DesignTokens.EMBER_400], 3, 70, 120, 3)
		boss.modulate.a = clampf((i - 22) / 20.0, 0.0, 1.0)
		boss.squash = Vector2(1.0, lerpf(0.35, 1.0, clampf((i - 22) / 30.0, 0.0, 1.0)))
		await get_tree().physics_frame
	boss.modulate.a = 1.0
	boss.squash = Vector2(0.86, 1.2)
	sound("roar", 0.7, -4.0)
	shake(9.0)
	fx.ring(boss.position, 120, DesignTokens.EMBER_300, 0.7)
	fx.burst(boss.position - Vector2(0, 50), [DesignTokens.EMBER_300, DesignTokens.EMBER_400, DesignTokens.EMBER_500], 50, 220, 160, 3)
	hud.announce("Llama de la Deforestación", "Arde donde ya no quedó sombra")
	await _wait(2.0)
	focus = null
	cinema = false
	hero._go("free")
	boss._go("stalk")


func boss_down() -> void:
	stage = "calm"
	shots.clear()
	freeze(16)
	shake(10.0)
	cinema = true
	hero._go("talk")
	focus = boss
	var t := create_tween()
	t.tween_property(music, "volume_db", -50.0, 1.2)
	await _wait(1.5)
	await _story([{"who": "bruma", "text": "¡Está de rodillas! No la apagues, Ilan. [wave amp=14 freq=6]Devuélvele la raíz.[/wave]"}])
	cinema = true
	hero._go("talk")
	focus = boss
	for i in 40:
		var a := randf() * TAU
		fx.drift(boss.position + Vector2(cos(a), sin(a)) * 80 - Vector2(0, 40), [DesignTokens.VITAL_300, Color.WHITE].pick_random(), -Vector2(cos(a), sin(a)) * 80, 1.0, 2, 2.0)
	sound("heal", 0.8, -4.0)
	await _wait(0.9)
	guardian.texture = load(ART + "guardian.png")
	guardian.region_enabled = true
	guardian.region_rect = Rect2(0, 0, 200, 184)
	guardian.centered = false
	guardian.offset = Vector2(-100, -146)
	guardian.position = boss.position
	things.add_child(guardian)
	solids.append(Vector3(boss.position.x, boss.position.y - 6, 24))
	boss.visible = false
	healing = true
	heal_radius = 4.0
	shake(6.0)
	_play_music("music_forest")
	for f in fires:
		f.off = true
	hero.hearts = hero.max_hearts
	await _wait(3.4)
	await _story([
		{"who": "guardian", "text": "Tenía tanta sed que olvidé que era un árbol."},
		{"who": "bruma", "mood": "sad", "text": "El bosque respira otra vez. Hacía años que no veía este verde."},
		{"who": "ilan", "mood": "happy", "text": "No era el fuego, Bruma. Era lo que lo alimentaba."}])
	stage = "free"
	hud.announce("El Bosque respira", "Camina con calma. Esta prueba termina aquí")
	hud.say("Esc cierra   R empieza de nuevo", 12.0)


func fallen() -> void:
	dark = 1.0
	cinema = true
	hero._go("talk")
	await _wait(1.2)
	hero.hearts = hero.max_hearts
	hero.safe = 1.5
	shots.clear()
	if stage == "boss":
		hero.position = ARENA.position + Vector2(24, 150)
		boss.life = LivingBoss.LIFE
		boss.position = Vector2(1240, 400)
		boss.lift = 0.0
		boss.tired = false
		boss._go("stalk")
	else:
		hero.position = Vector2(13.9, 27) * tile if stage == "meadow" and hero.position.y > 640 else Vector2(14, 16) * tile
	dark = 0.0
	cinema = false
	hero._go("free")


# --- Pulso -----------------------------------------------------------------

func to_screen(p: Vector2) -> Vector2:
	return p - camera.get_screen_center_position() + Vector2(320, 180)


func _read() -> Dictionary:
	if bot.is_valid():
		return bot.call()
	return {"move": Input.get_vector("move_left", "move_right", "move_up", "move_down").normalized(),
		"attack": Input.is_action_just_pressed("attack"), "attack_held": Input.is_action_pressed("attack"),
		"dodge": Input.is_action_just_pressed("dodge"), "confirm": Input.is_action_just_pressed("confirm"),
		"up": Input.is_action_just_pressed("move_up"), "down": Input.is_action_just_pressed("move_down")}


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event.physical_keycode == KEY_ESCAPE:
			get_tree().quit()
		elif event.physical_keycode == KEY_R and stage == "free":
			get_tree().reload_current_scene()


func _physics_process(dt: float) -> void:
	var input := _read()
	hud.tick(dt)
	talk.tick(dt, input)
	if stop > 0:
		stop -= 1
		_camera(dt)
		return
	clock += dt
	hero.tick(dt, input.get("move", Vector2.ZERO), input)
	if not cinema:
		for f in foes:
			if f.position.distance_to(hero.position) < 460.0:
				f.tick(dt)
	if stage != "intro" or boss.state == "sleep":
		boss.tick(dt)
	_tick_shots(dt)
	_tick_hearts(dt)
	_tick_friends(dt)
	_tick_air(dt)
	_tick_heal(dt)
	fx.tick(dt)
	_camera(dt)
	_paint()
	_triggers()


func _triggers() -> void:
	if cinema:
		return
	if stage == "walk" and hero.position.distance_to(bruma.position) < 96.0:
		_meet_bruma()
	elif stage == "meadow" and not foes.any(func(f: LivingFoe) -> bool: return f.get_meta("group") == "terrace") and ARENA.grow(-14).has_point(hero.position):
		if rasgo.visible:
			_meet_rasgo()
		else:
			_meet_boss()


func _tick_shots(dt: float) -> void:
	for s in shots:
		s.p += s.v * dt
		s.t -= dt
		fx.drift(s.p + Vector2(randf_range(-2, 2), randf_range(-2, 2)), DesignTokens.EMBER_400 if not s.mine else Color.WHITE, Vector2(0, -12), 0.25, 2, 0.0)
		if s.mine:
			for f: Node2D in _targets():
				if (f.position - Vector2(0, 18) - s.p).length() < (44.0 if f == boss else 20.0):
					f.strike(2, s.v.normalized() * 180.0)
					sound("hit2")
					freeze(4)
					s.t = 0.0
					break
		elif (hero.body() - s.p).length() < 12.0:
			hero.damage(1, s.p)
			s.t = 0.0 if hero.state != "dash" else s.t
		if s.t <= 0.0 or cell(s.p + Vector2(0, 14)) == "F":
			s.t = 0.0
			fx.burst(s.p, [DesignTokens.EMBER_300, DesignTokens.EMBER_400], 6, 60)
	shots = shots.filter(func(s: Dictionary) -> bool: return s.t > 0.0)


func _tick_hearts(dt: float) -> void:
	for h in hearts:
		if h.big:
			h.z = 5.0 + sin(clock * 3.0) * 3.0
		else:
			h.t -= dt
		if not h.big:
			h.v -= 320.0 * dt
			h.z = maxf(0.0, h.z + h.v * dt)
		if h.p.distance_to(hero.position) < 18.0 and h.z < 14.0:
			h.t = 0.0
			if h.big:
				hero.max_hearts += 2
				hero.hearts = hero.max_hearts
				hud.announce("Un corazón más", "Lo guardaba el mirador")
				fx.ring(hero.body(), 40, DesignTokens.BLOOM_500, 0.5)
			hero.hearts = mini(hero.max_hearts, hero.hearts + 2)
			sound("heart")
			fx.burst(hero.body(), [DesignTokens.BLOOM_500, Color.WHITE], 9, 80)
	hearts = hearts.filter(func(h: Dictionary) -> bool: return h.t > 0.0)


## Bruma sigue los pasos de Ilan con retraso, así nunca atraviesa un muro.
func _tick_friends(_dt: float) -> void:
	_tick_tito()
	guardian.region_rect.position.x = 200.0 * (int(clock * 6.0) % 8)
	for f in fires:
		f.n.region_rect.position.x = 48.0 * (int(clock * 12.0 + f.n.position.y) % 8)
	if stage != "rasgo" and rasgo.visible or talk.visible and rasgo.visible:
		rasgo.travel(Vector2.ZERO, _dt)
	if stage in ["intro", "walk"]:
		bruma.travel(Vector2.ZERO, _dt)
		if stage == "walk":
			bruma.face = hero.position - bruma.position
		return
	if trail.is_empty() or trail[-1].distance_to(hero.position) > 4.0:
		trail.append(hero.position)
	var fight := _targets().any(func(f: Node2D) -> bool: return f.position.distance_to(hero.position) < 190.0)
	var gap := 24 if fight else 9
	var near := bruma.position.distance_to(hero.position) < 40.0
	var scorched := stage == "boss" and bruma.position.distance_to(boss.position) < 74.0
	if near and trail.size() <= gap + 2 and not scorched:
		if hero.state != "attack":
			bruma.face = hero.position - bruma.position
		bruma.travel(Vector2.ZERO, _dt)
		return
	if trail.size() > gap:
		var next: Vector2 = trail[0]
		var d := next - bruma.position
		var from := bruma.position
		bruma.position = bruma.position.move_toward(next, 2.0 + maxf(0.0, trail.size() - gap - 7.0) * 0.2)
		if d.length() < 3.0:
			trail.pop_front()
		var away := bruma.position - boss.position
		if stage == "boss" and away.length() < 74.0:
			bruma.position = slide(bruma.position, away.normalized() * 3.0)
		if on_ladder(bruma.position):
			bruma.beat += (bruma.position - from).length() / 7.0
			bruma.pose("climb", int(bruma.beat) % 6)
		else:
			bruma.travel(bruma.position - from, _dt)
	elif scorched:
		var step := slide(bruma.position, (bruma.position - boss.position).normalized() * 2.0)
		bruma.travel(step - bruma.position, _dt)
		bruma.position = step
	else:
		bruma.travel(Vector2.ZERO, _dt)


## Se esconde sentado mientras hay brasas y salta de alegría cuando el bosque vuelve.
func _tick_tito() -> void:
	tito.face = hero.position - tito.position
	if healing:
		tito.pose("jump", [0, 1, 2, 3, 4, 1][int(clock * 9.0) % 6])
	elif foes.any(func(f: LivingFoe) -> bool: return f.get_meta("group") == "terrace"):
		tito.pose("sit", 0)
		tito.position.x = roundf(24.2 * tile + sin(clock * 40.0) * 0.6)
	else:
		tito.pose("idle", int(clock * 1.8) % 2)


func _tick_air(dt: float) -> void:
	var view := Rect2(camera.get_screen_center_position() - Vector2(320, 180), Vector2(640, 360))
	if randf() < 0.32:
		var at := view.position + Vector2(randf() * 640, randf() * 360)
		if health > 0.5:
			fx.drift(at, [DesignTokens.TV_LEAF_6, DesignTokens.EMBER_300, Color(1, 1, 0.85)].pick_random(), Vector2(randf_range(8, 22), randf_range(4, 14)), 3.0, randi_range(1, 2), 9.0)
		else:
			fx.drift(at, [DesignTokens.EMBER_400, DesignTokens.EMBER_300, DesignTokens.ASH_200, Color("#dc6a4c")].pick_random(), Vector2(randf_range(6, 26), randf_range(-22, 10)), 2.6, randi_range(1, 2), 8.0)
	for f in falls:
		f.texture = load(ART + "fall_%d.png" % (int(clock * 9.0) % 4))
		f.region_rect = Rect2(0, int(f.get_meta("row")) * 32, 96, 32)
		if f.get_meta("row") == 4 and randf() < 0.35 and view.grow(60).has_point(f.position):
			fx.drift(f.position + Vector2(randf_range(10, 86), randf_range(6, 24)), Color(0.85, 0.97, 1.0, 0.8), Vector2(randf_range(-10, 10), randf_range(-26, -8)), 0.8, randi_range(1, 2), 2.0)
	for f in fires:
		if f.off:
			f.f = minf(1.0, f.f + dt * 1.6)
			f.n.visible = f.f < 1.0
		f.n.material.set_shader_parameter("fade", f.f)
		f.n.material.set_shader_parameter("clock", clock + f.n.position.x)
	for b in birds:
		if not b.f and b.p.distance_to(hero.position) < 74.0:
			b.f = true
			b.s = 1 if b.p.x > hero.position.x else -1
			b.v = Vector2(b.s * randf_range(90, 140), randf_range(-50, -10))
			sound("bird", randf_range(1.5, 1.9), -20.0)
		if b.f:
			b.p += b.v * dt
			b.z += 70.0 * dt
			if not view.grow(90).has_point(b.p - Vector2(0, b.z)):
				b.f = false
				b.z = 0.0
				b.p = Vector2(randf_range(100, 1380), randf_range(330, 1000))
				while not cell(b.p) in "012" or view.has_point(b.p):
					b.p = Vector2(randf_range(60, 1410), randf_range(60, 1040))
		elif fmod(clock + b.o, 2.3) < dt:
			b.s = -b.s


func _tick_heal(dt: float) -> void:
	if not healing:
		return
	heal_radius += (60.0 + heal_radius * 0.75) * dt
	health = minf(1.0, health + dt * 0.4)
	tone.color = LIFT_LIGHT.lerp(DAY, health)
	if heal_radius < 900.0:
		for i in 6:
			var a := randf() * TAU
			fx.drift(boss.position + Vector2(cos(a), sin(a)) * heal_radius, [DesignTokens.VITAL_300, Color.WHITE, DesignTokens.EMBER_300].pick_random(), Vector2(0, -30), 0.9, 2, 4.0)
	if heal_radius > 2200.0:
		healing = false


func _camera(dt: float) -> void:
	var want: Vector2
	if focus_point != Vector2.INF:
		want = focus_point
	elif focus:
		want = focus.position.lerp(hero.position, 0.35) - Vector2(0, 22)
	else:
		look = look.lerp(hero.velocity.limit_length(118.0) * 0.32, minf(1.0, dt * 2.2))
		want = hero.position - Vector2(0, 16) + look
		if stage == "boss":
			want = want.lerp(boss.position, 0.3)
	camera.position = camera.position.lerp(want, minf(1.0, dt * (2.3 if cinema else 6.0)))
	tremble = maxf(0.0, tremble - dt * 22.0)
	camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * tremble
	camera.offset = camera.offset.round()


func _paint() -> void:
	ground.set_shader_parameter("clock", clock)
	ground.set_shader_parameter("heal_center", boss.position)
	ground.set_shader_parameter("heal_radius", heal_radius)
	for m: ShaderMaterial in prop_mats.values():
		m.set_shader_parameter("clock", clock)
		m.set_shader_parameter("hero", hero.position)
		m.set_shader_parameter("heal_center", boss.position)
		m.set_shader_parameter("heal_radius", heal_radius)
	sky.material.set_shader_parameter("clock", clock)
	sky.material.set_shader_parameter("health", health)
	sky.material.set_shader_parameter("cam", camera.get_screen_center_position())
	under.queue_redraw()


func _draw_under() -> void:
	for n: Node2D in [bruma, tito, rasgo, guardian]:
		if n.is_inside_tree() and n.visible:
			under.draw_set_transform(n.position, 0.0, Vector2(1.0, 0.45))
			under.draw_circle(Vector2.ZERO, 40.0 if n == guardian else 11.0, Color(0.07, 0.05, 0.16, 0.42))
	under.draw_set_transform(Vector2.ZERO)
	# Peces: sombras que cruzan el lago y el río.
	for i in 6:
		var t := clock * (0.35 + i * 0.05) + i * 2.1
		var p := Vector2(960 + sin(t) * 120, 868 + i * 18 + sin(t * 1.7) * 9).round()
		var d := signf(cos(t))
		if cell(p) == "W":
			under.draw_rect(Rect2(p, Vector2(9, 3)), Color(0.05, 0.13, 0.28, 0.55))
			under.draw_rect(Rect2(p + Vector2(-3 if d > 0 else 9, -1), Vector2(3, 5)), Color(0.05, 0.13, 0.28, 0.55))
	for s in shots:
		under.draw_circle(s.p + Vector2(0, 18), 4.0, Color(0.07, 0.05, 0.16, 0.35))
	for b in birds:
		var p: Vector2 = (b.p - Vector2(0, b.z)).round()
		var body := Color("#3f75be") if health > 0.5 else Color("#5c5268")
		if b.f:
			var up := int(clock * 14.0 + b.o) % 2 == 0
			under.draw_rect(Rect2(p, Vector2(6, 3)), body)
			under.draw_rect(Rect2(p + Vector2(1, -4 if up else 3), Vector2(4, 4)), body.lightened(0.3))
		else:
			var peck := 2 if fmod(clock + b.o, 1.9) < 0.25 else 0
			under.draw_rect(Rect2(p - Vector2(1, 0), Vector2(8, 2)), Color(0.07, 0.05, 0.16, 0.35))
			under.draw_rect(Rect2(p + Vector2(0, -4), Vector2(6, 4)), body)
			under.draw_rect(Rect2(p + Vector2(4 if b.s > 0 else -1, -7 + peck), Vector2(3, 3)), body.lightened(0.25))
			under.draw_rect(Rect2(p + Vector2(7 if b.s > 0 else -2, -6 + peck), Vector2(1, 1)), DesignTokens.EMBER_300)
	for h in hearts:
		if h.t > 2.0 or int(h.t * 10) % 2 == 0:
			var wide := Vector2(27, 24) if h.big else Vector2(18, 16)
			under.draw_texture_rect(hud.full, Rect2((h.p - Vector2(wide.x / 2.0, wide.y + h.z)).round(), wide), false)
	if health > 0.4:
		for f in flies:
			var t: float = clock * 0.7 + f.o
			var p: Vector2 = (f.h + Vector2(sin(t) * 46 + sin(t * 3.1) * 9, cos(t * 1.3) * 26 - 14)).round()
			var wide := 2 if int(clock * 11.0 + f.o) % 2 == 0 else 1
			under.draw_rect(Rect2(p - Vector2(wide, 1), Vector2(wide, 3)), f.c)
			under.draw_rect(Rect2(p + Vector2(1, -1), Vector2(wide, 3)), f.c)
			under.draw_rect(Rect2(p, Vector2(1, 3)), DesignTokens.TV_INK_0)
