class_name LivingForest
extends Node2D
## Tramo jugable del Bosque de las Cenizas: dirección nueva de movimiento, mundo y diálogo.
## Suelto a propósito. Tiene su propia partida y no toca el juego que ya existe.

const DATA := "res://data/world/living_forest.json"
const ART := "res://assets/world/living/"
const SWAY := {"oak": 1.3, "oak2": 1.3, "oak3": 1.1, "pine": 1.0, "fern": 1.6, "berry": 0.8}
const LIFT_LIGHT := Color(0.70, 0.65, 0.84)
const DAY := Color(1.0, 0.98, 0.94)
const SOLDIER := Vector2(688, 712)
const MUSIC_DB := -2.0
const CAVE_LIGHT := Color(0.50, 0.45, 0.68)

## De dónde viene quien entra: vacío es la portada, «continue» la partida y «walk» a pie desde otra región.
static var arrive := ""
static var came := ""  ## Región de la que se sale.
signal leaving(scene: String)

## Lo que cambia de una región a otra.
var region := "forest"
var data_path := DATA
var arena := Rect2(1072, 292, 336, 240)
var boss_home := Vector2(1240, 420)
var ground_art := "ground"
var gate_art := "fire"
var gate_light := Color(1.0, 0.55, 0.25)
var fall_sick := "fall"
var ambient_file := "amb_forest"
var tool_mark := 4
var tool_texture: Texture2D = load("res://assets/world/living/hoe.png")
var guardian_art := "guardian"
var guardian_name := "Guardián del Bosque"
var guardian_size := Vector2(200, 184)
var guardian_foot := Vector2(100, 146)
var guardian_bust := Rect2(66, 56, 68, 66)
var cover := Vector2(62, 112)  ## Medio ancho del jefe y distancia a la que esperan los compañeros.
var lines_down: Array = [{"who": "bruma", "text": "¡Está de rodillas! No la apagues, Ilan. [wave amp=14 freq=6]Devuélvele la raíz.[/wave]"}]
var lines_after: Array = [
	{"who": "guardian", "text": "Tenía tanta sed que olvidé que era un árbol."},
	{"who": "bruma", "mood": "sad", "text": "El bosque respira otra vez. Hacía años que no veía este verde."},
	{"who": "ilan", "mood": "happy", "text": "No era el fuego, Bruma. Era lo que lo alimentaba."}]
var farewell := ["El Bosque respira", "Camina con calma. Ya nadie te sigue", "El camino del oriente baja a la Cuenca de Alquitrán"]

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
var big_heart := Vector2(172, 104)  ## Corazón escondido de la región.
var big_word := "Lo guardaba el mirador"
var wet := true  ## Hay agua, y peces, desde antes de sanar.
var health := 0.0
var heal_radius := 0.0
var healing := false
var cinema := false
var dark := 0.0
var boss_tall := 0.0
var gloom := LIFT_LIGHT  ## Luz de la región enferma.
var bits := 0  ## Hechos sueltos de la región que no van en orden.
var stage := "intro"
var focus: Node2D = null
var focus_point := Vector2.INF
var look := Vector2.ZERO
var trail: Array[Vector2] = []
var mates: Array[LivingMate] = []
var band := LivingBand.new()
var dice := RandomNumberGenerator.new()
var friend := false  ## El golpe lo da un compañero.
var was_open := false
var bot: Callable  ## La prueba automática pone aquí sus manos.
var music := AudioStreamPlayer.new()
var ambient := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var spawn := Vector2(8.9, 31) * 32.0
var last_attack := -9.0
var cave := LivingCave.new()
var litter := LivingLitter.new()
var finds := LivingFinds.new()
var gifts := {}  ## Lo que el pueblo le enseñó a Ilan.
var bread := false
var force_save := false  ## Las pruebas del pueblo guardan de verdad, en su propio archivo.
var menu := LivingMenu.new()
var soldier := LivingCast.new()
## Hasta dónde va la historia: 1 Bruma, 2 prado, 3 terraza, 4 azada, 5 brote, 6 Rasgo, 7 bosque sano.
var mark := 0
var helped := false  ## Ilan compartió su agua con el soldado.
var met := false  ## Ya habló con el soldado.
var saving := true
var under_rows := 34  ## Filas del mapa de afuera.
var feed_from: Array = []
var shot_tint := DesignTokens.EMBER_400
var walk: Array = []  ## Rejilla de 4 px en hexadecimal: lo que el dibujo no deja pisar (`tools/gen_living_walk.py`).
var bridge := Rect2()


func _ready() -> void:
	DesignTokens.load_settings()
	saving = force_save or not bot.is_valid()
	if saving:
		GameOptions.load_all()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	cells = data.cells
	under_rows = cells.size()
	canopy = data.canopy
	walk = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_walk.json")).get(data_path.get_file().trim_prefix("living_").trim_suffix(".json"), [])
	glow_texture = _glow()
	_build_ground(data)
	under.z_index = 0
	under.draw.connect(_draw_under)
	cave.world = self
	add_child(cave)
	litter.world = self
	add_child(litter)
	add_child(under)
	finds.world = self
	finds.setup()
	finds.z_index = 1
	add_child(finds)
	things.y_sort_enabled = true
	add_child(things)
	_build_props(data)
	_build_actors()
	_meet_band(LivingBand.new())
	for who in _muster():
		mates.append(LivingMate.new().setup(self, who, mates.size()))
	dice.seed = randi()  # Azar al jugar, repetible en las pruebas.
	cave.build()
	fx.z_index = 5
	fx.material = CanvasItemMaterial.new()
	fx.material.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	add_child(fx)
	add_child(tone)
	tone.color = gloom
	camera.position = boss_home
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
	menu.world = self
	menu.chosen.connect(_menu_chosen)
	layer.add_child(menu)
	music.bus = GameAudio.BUS_MUSIC
	music.process_mode = Node.PROCESS_MODE_ALWAYS
	music.volume_db = MUSIC_DB
	ambient.bus = GameAudio.BUS_AMBIENT
	ambient.volume_db = -6.0
	add_child(music)
	add_child(ambient)
	ambient.stream = _loop(ambient_file)
	ambient.play()
	_play_music(_air())
	for i in 12:
		var v := AudioStreamPlayer.new()
		v.bus = GameAudio.BUS_EFFECTS
		add_child(v)
		voices.append(v)
	for i in 9:
		birds.append({"p": Vector2(randf_range(100, 1380), randf_range(120, 1000)), "v": Vector2.ZERO, "z": 0.0, "f": false, "o": randf() * 9, "s": 1})
	for i in 10:
		flies.append({"h": Vector2(randf_range(80, 1400), randf_range(330, 1000)), "o": randf() * 99, "c": [DesignTokens.BLOOM_500, DesignTokens.AQUA_300, DesignTokens.EMBER_300, DesignTokens.BLOOM_300].pick_random()})
	if big_heart != Vector2.INF:
		hearts.append({"p": big_heart, "t": 9.0, "z": 4.0, "v": 0.0, "big": true})
	var how := arrive
	arrive = ""
	if not saving:
		_opening()
	elif how == "" and region == "forest":
		_title()
	else:
		_enter(how == "walk")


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


## La melodía de la región: tapada y casi vacía mientras está enferma, completa cuando sana.
func _air(well := false) -> String:
	if region == "forest":
		return "music_forest"
	return "music_" + region + ("" if well or int(LivingSave.region(region).get("mark", 0)) >= 7 else "_sick")


func _play_music(file: String) -> void:
	var t := create_tween()
	t.tween_property(music, "volume_db", -50.0, 0.5)
	t.tween_callback(func() -> void:
		music.stream = _loop(file)
		music.play())
	t.tween_property(music, "volume_db", MUSIC_DB, 1.0)


func sound(file: String, pitch := 1.0, volume := -9.0) -> void:
	for v in voices:
		if not v.playing:
			v.stream = load("res://assets/audio/living/%s.ogg" % file)
			v.pitch_scale = pitch
			v.volume_db = volume + 7.0
			v.play()
			return


func _build_ground(data: Dictionary) -> void:
	var g := Sprite2D.new()
	g.centered = false
	g.texture = load(ART + ground_art + "_sick_0.png")
	ground = ShaderMaterial.new()
	ground.shader = load("res://src/living/living_ground.gdshader")
	for n in ["sick_1", "well_0", "well_1"]:
		ground.set_shader_parameter(n, load(ART + "%s_%s.png" % [ground_art, n]))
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
	# La baranda de adelante va en el orden de los personajes: tapa las piernas de quien cruza.
	var rail := Sprite2D.new()
	rail.centered = false
	rail.texture = load(ART + "bridge_rail.png")
	rail.position = b.position + Vector2(0, 47)
	rail.offset = Vector2(0, -47)
	things.add_child(rail)
	bridge = Rect2(b.position, Vector2(160, 64))


func _build_props(data: Dictionary) -> void:
	for p: Dictionary in data.props:
		add_prop(p)


func add_prop(p: Dictionary) -> void:
	var kind: String = p.k
	if not prop_mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://src/living/living_prop.gdshader")
		m.set_shader_parameter("well", load(ART + kind + "_well.png"))
		var still := kind.begins_with("rock") or kind in ["stump", "lily", "tank", "pump", "flare", "pipe", "drums", "heap", "bale", "press", "hut", "boat", "nets", "mill", "silo", "harvester", "home", "home2", "cabin", "shack", "shack2", "hut2", "refuge", "refuge2", "crag", "serac0", "serac1", "serac2", "tent", "boiler", "crates", "cairn", "canvas", "mast", "year1985", "year2000", "year2019", "stone0", "stone1", "column", "vault_lamp", "statue", "desk", "hoard0", "hoard1", "hoard2", "well", "scarecrow", "sacks", "sign"] or kind.begins_with("shell")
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
		return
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
	soldier.setup("soldado")
	soldier.position = SOLDIER
	things.add_child(soldier)
	solids.append(Vector3(SOLDIER.x, SOLDIER.y - 3, 7))
	boss = LivingBoss.new()
	boss.world = self
	boss.position = boss_home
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
	s.texture = load(ART + gate_art + ".png")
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
	l.color = gate_light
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


## Cuánto deja avanzar el suelo. El alquitrán agarra las botas.
func drag(_p: Vector2) -> float:
	return 1.0


func on_ladder(p: Vector2) -> bool:
	return cell(p) == "L"


func open_at(p: Vector2, big := false) -> bool:
	for d: Vector2 in [Vector2(-7, -5), Vector2(7, -5), Vector2(-7, 2), Vector2(7, 2)]:
		if cell(p + d) in "FWX":
			return false
	if not big and (shaded(p) or drawn(p + Vector2(-5, 0)) or drawn(p + Vector2(5, 0))):
		return false
	for s in solids:
		var d := Vector2(p.x - s.x, (p.y - s.y) * 1.5)
		if d.length_squared() < (s.z + 5.0) * (s.z + 5.0) and not big:
			return false
	for f in fires:
		if not f.off and p.distance_to(f.n.position) < 20.0:
			return false
	if not big and cave.blocks(p):
		return false
	if stage == "boss" and not arena.has_point(p):
		return false
	return true


## Lo que está dibujado ahí es roca, agua, baranda o la base de una máquina.
func drawn(p: Vector2) -> bool:
	var x := int(p.x) >> 2
	var y := int(p.y) >> 2
	if y < 0 or y >= walk.size() or x < 0 or x >= walk[0].length() * 4:
		return false
	return (walk[y].unicode_at(x >> 2) & 15) + (9 if walk[y].unicode_at(x >> 2) > 57 else 0) & (8 >> (x & 3)) != 0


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
		elif not big and absf(d.x) > absf(d.y) and bridge.grow(14).has_point(p) and _board(p, d):
			p.y += clampf(bridge.position.y + 45 - p.y, -absf(d.x), absf(d.x))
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


## Al llegar al puente por un lado de la entrada, los pies buscan las tablas.
func _board(p: Vector2, _d: Vector2) -> bool:
	var to := bridge.position.y + 45.0
	return absf(p.y - to) > 1.0 and open_at(p + Vector2(0, signf(to - p.y) * 2.0))


func ledge(p: Vector2) -> bool:
	return _brink(p) > 0.0 and landing(p) != Vector2.INF


## A cuánto queda la pared hacia abajo. Los pies paran antes, donde empieza la roca dibujada.
func _brink(p: Vector2) -> float:
	if cell(p + Vector2(0, 8)) == "F":
		return 8.0
	return 26.0 if drawn(p + Vector2(0, 6)) and cell(p + Vector2(0, 26)) == "F" else 0.0


func landing(p: Vector2) -> Vector2:
	var y := floorf((p.y + _brink(p)) / tile)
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
	var verdict := -0.6 if near_foe(110.0) else 0.0  # Golpear al aire también se nota.
	for f: Node2D in _targets():
		var d := f.position - from
		var room := reach + (boss.girth if f == boss else 12.0)
		if d.length() < room and (spread >= TAU or d.length() < 18.0 or absf(dir.angle_to(d)) < spread / 2.0):
			verdict = -1.3 if LivingBand.closed(f) else 1.2 if LivingBand.open(f) else 0.8
			f.strike(power, d.normalized() * push)
			landed = true
	for s in shots:
		var d: Vector2 = s.p - from
		if not s.mine and d.length() < reach + 14.0 and (spread >= TAU or absf(dir.angle_to(d)) < spread / 2.0 + 0.3):
			s.mine = true
			s.v = (dir if dir != Vector2.ZERO else d.normalized()) * 260.0
			s.t = 1.4
			landed = true
			verdict = maxf(verdict, 1.2)
	if verdict != 0.0:
		band.judge(verdict)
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
		hud.say((foe as LivingLogger).goodbye, 3.0)
	else:
		sound("foe_die", randf_range(1.0, 1.2), -13.0)
		fx.ring(foe.position - Vector2(0, 10), 30, DesignTokens.EMBER_300)
		fx.burst(foe.position - Vector2(0, 16), [DesignTokens.EMBER_300, DesignTokens.EMBER_400, Color("#5c5268")], 22, 150, 120, 2)
	if randf() < (0.15 if foe.kind == "echo" else 0.85 if gifts.get("water", false) else 0.6):
		_drop(foe.position)
	var group: String = foe.get_meta("group")
	if man:
		(foe as LivingLogger).run_away()
	else:
		_freed(foe)
		foe.queue_free()
	if not foes.any(func(f: LivingFoe) -> bool: return f.get_meta("group") == group):
		_group_down(group)


## Lo que queda al vencer a un enemigo.
func _freed(_foe: LivingFoe) -> void:
	pass


func _group_down(group: String) -> void:
	if group == "meadow":
		_open("gate_a")
		reach(2)
		_story([{"who": "bruma", "mood": "happy", "text": "¡El paso está libre! Sube por la escalera."},
			{"who": "bruma", "text": "Y si tienes prisa por bajar, camina hacia el borde. [color=#b8443f]Se salta.[/color]"}])
	elif group == "terrace":
		reach(3)
		_meet_tito()


func _open(gate: String) -> void:
	sound("door")
	for f in fires:
		if f.g == gate:
			f.off = true
			fx.burst(f.n.position - Vector2(0, 10), [Color("#5c5268"), DesignTokens.EMBER_300], 12, 60, 90)


# --- Historia --------------------------------------------------------------

func actor(who: String) -> Node2D:
	return {"ilan": hero, "bruma": bruma, "tito": tito, "rasgo": rasgo, "guardian": guardian, "soldado": soldier}.get(who)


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


## Un cuadro de juego. En pausa no corre.
func _step() -> void:
	await get_tree().physics_frame
	while get_tree().paused:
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
	hud.say("Flechas o WASD para caminar   %s esquiva   %s abre la pausa" % [GameOptions.key_label("dodge"), GameOptions.key_label("notebook")])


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
	reach(1)
	hud.say("%s golpea, tres seguidos   Sostén y suelta para girar" % GameOptions.key_label("attack"), 8.0)


func _meet_tito() -> void:
	await _wait(0.5)
	await _story([
		{"who": "tito", "mood": "scared", "text": "¿Ya... ya se fueron? [shake rate=20 level=6]Escupían fuego[/shake]."},
		{"who": "ilan", "text": "Ya pasó, Tito. ¿Qué haces tan arriba?"},
		{"who": "tito", "mood": "sad", "text": "Mi cometa cayó pasando el puente. Pero allá hay algo [wave amp=16 freq=6]enorme[/wave]."},
		{"who": "bruma", "text": "La Llama. Y ese fuego del puente no se apaga a golpes. Siempre encuentra más hojas."},
		{"who": "ilan", "text": "¿Hay otro camino?"},
		{"who": "bruma", "mood": "happy", "text": "La Raíz Hueca, junto a la escalera de arriba. [color=#b8443f]Al occidente.[/color] Ahí guardaba la azada mi abuela."},
	])
	hud.say("La cueva está al occidente, al lado de la escalera", 7.0)


## El hombre detrás del fuego: primero se le oye, después aparece lo que dejó arder.
func _meet_rasgo() -> void:
	stage = "rasgo"
	hero.face = (rasgo.position - hero.position).normalized()
	var word := {"who": "rasgo", "text": "Dejaste a uno de los míos tirado en el humo. No me hables de cuidar."}
	if helped:
		word = {"who": "rasgo", "mood": "sad", "text": "Uno de los míos dice que le diste tu agua. No lo entiendo."}
	await _story([
		word,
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
			await _step()
	rasgo.visible = false
	focus = null
	stage = "meadow"
	reach(6)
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
		await _step()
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
	await _story(lines_down)
	cinema = true
	hero._go("talk")
	focus = boss
	for i in 40:
		var a := randf() * TAU
		fx.drift(boss.position + Vector2(cos(a), sin(a)) * 80 - Vector2(0, 40), [DesignTokens.VITAL_300, Color.WHITE].pick_random(), -Vector2(cos(a), sin(a)) * 80, 1.0, 2, 2.0)
	sound("heal", 0.8, -4.0)
	await _wait(0.9)
	_plant_guardian()
	healing = true
	heal_radius = 4.0
	shake(6.0)
	_play_music(_air(true))
	for f in fires:
		f.off = true
	hero.hearts = hero.max_hearts
	await _wait(3.4)
	await _story(lines_after)
	stage = "free"
	reach(7)
	hud.announce(farewell[0], farewell[1])
	hud.say(farewell[2], 9.0)


func _plant_guardian() -> void:
	guardian.texture = load(ART + guardian_art + ".png")
	guardian.region_enabled = true
	guardian.region_rect = Rect2(Vector2.ZERO, guardian_size)
	guardian.centered = false
	guardian.offset = -guardian_foot
	guardian.position = boss.position
	things.add_child(guardian)
	solids.append(Vector3(boss.position.x, boss.position.y - 6, 24))
	boss.visible = false


## El soldado que Rasgo dejó atrás. Ayudarlo cuesta de verdad y cambia lo que Rasgo dice.
func _meet_soldier() -> void:
	met = true
	soldier.face = hero.position - soldier.position
	talk.picks.clear()
	await _story([
		{"who": "soldado", "mood": "scared", "text": "No te acerques... El humo me quemó las manos. Los míos se fueron sin mí."},
		{"who": "bruma", "text": "Es de la patrulla de Rasgo. Ellos prendieron esto."},
		{"who": "ilan", "text": "Me queda agua en el calabazo. Es la mía.", "options": [
			["Dársela, aunque me cueste un corazón.", {"who": "soldado", "mood": "sad", "text": "¿Por qué me ayudas? Se lo voy a contar al Comandante."}],
			["Guardarla y seguir de largo.", {"who": "soldado", "text": "Claro. Para ustedes también somos solo un uniforme."}]]}])
	helped = talk.picks == [0]
	if helped:
		hero.hearts = maxi(1, hero.hearts - 2)
		sound("heal", 1.3, -10.0)
		fx.ring(soldier.position - Vector2(0, 16), 26, DesignTokens.AQUA_300)
	_save()


# --- Partida, portada y cueva ----------------------------------------------

func tell(script: Array) -> void:
	await _story(script)
	focus_point = Vector2.INF


func pause(seconds: float) -> void:
	cinema = true
	hero._go("talk")
	await _wait(seconds)


## El ave de Yara solo baja cuando nadie está peleando.
func can_leave() -> bool:
	return region != "village" and mark >= 1 and not cinema and stage in ["meadow", "free"] and not near_foe(220.0) and not cave.inside(hero.position)


func can_pause() -> bool:
	return stage != "title" and dark < 0.5


func open_gate(gate: String) -> void:
	_open(gate)


## La historia avanza y se guarda sola. Nunca retrocede.
func reach(step: int) -> void:
	mark = maxi(mark, step)
	_save()


func _save() -> void:
	if not saving:
		return
	if LivingSave.keep(region, hero.max_hearts, {"mark": mark, "helped": helped, "met": met, "bits": bits, "heart": big_heart != Vector2.INF and not hearts.any(func(h: Dictionary) -> bool: return h.big)}, band.to_dict()):
		hud.saved = 2.2
	else:
		hud.say("No se pudo guardar la partida en este equipo", 5.0)


func _title() -> void:
	stage = "title"
	cinema = true
	hud.visible = false
	hero._go("talk")
	focus_point = Vector2(1040, 330)
	camera.position = focus_point
	menu.show_home("title")


func _menu_chosen(what: String) -> void:
	if what == "Salir":
		get_tree().quit()
	elif what == "Volver a Valdehoja":
		_cross("res://scenes/living_village.tscn")
	elif what == "Volver a la portada":
		_go_scene("res://scenes/living_forest.tscn", "")
	elif what in ["Empezar", "Empezar de nuevo", "Continuar"]:
		if what == "Empezar de nuevo":
			LivingSave.delete()
		if what != "Continuar":  # La historia empieza en el pueblo.
			_go_scene("res://scenes/living_village.tscn", "walk")
			return
		if what == "Continuar" and LivingSave.read().region != region:
			_go_scene("res://scenes/living_%s.tscn" % LivingSave.read().region, "continue")
			return
		hud.visible = true
		hud.black = 1.0
		_enter(false)


## Entra a la región como quedó. A pie se llega por el borde y no por el último lugar.
func _enter(walking: bool) -> void:
	var old := LivingSave.region(region)
	_meet_band(LivingBand.from_dict(LivingSave.read().get("band")))
	gifts = LivingErrands.gifts()
	bread = gifts.bread
	if gifts.song:
		band.sync = maxf(band.sync, 0.45)
	bits = old.bits
	if int(old.mark) == 0:
		hero.max_hearts = old.max_hearts
		hero.hearts = hero.max_hearts
		if not LivingSave.read().is_empty():  # Llega de otra región con una partida empezada.
			_save()
		_opening()
		return
	restore(old)
	if walking:
		hero.position = _back_door()
		bruma.position = hero.position + Vector2(20, 2)
		_place_camera()


func _meet_band(b: LivingBand) -> void:
	band = b
	band.world = self


func _back_door() -> Vector2:
	return Vector2(285, 1040) if came == "village" else Vector2(1410, 378)


func _go_scene(path: String, how: String) -> void:
	arrive = how
	came = region
	get_tree().paused = false
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file(path)
	else:
		leaving.emit(path)


## Cruza a otra región con un fundido.
func _cross(path: String) -> void:
	cinema = true
	hero._go("talk")
	dark = 1.0
	_save()
	await _wait(0.9)
	_go_scene(path, "walk")


## Pone el mundo como quedó. Cada marca incluye todo lo anterior.
func restore(d: Dictionary) -> void:
	mark = int(d.mark)
	helped = d.helped
	met = d.met
	hero.max_hearts = d.max_hearts
	hero.hearts = hero.max_hearts
	if d.get("heart", false):
		hearts = hearts.filter(func(h: Dictionary) -> bool: return not h.big)
	if mark >= 2:
		_clear("meadow", "gate_a")
	if mark >= 3:
		_clear("terrace", "")
	if mark >= 5:
		_clear("", "gate_b")
	rasgo.visible = mark < 6
	if mark >= 4:
		cave.restore(mark >= 5, true)
	hero.position = [spawn, Vector2(13.9, 27) * tile, Vector2(14, 16) * tile, Vector2(14, 16) * tile, cave.at(6.5, 7.4), Vector2(1010, 464), Vector2(1010, 464), Vector2(1150, 480)][mark]
	bruma.position = hero.position + Vector2(-22, 2)
	trail.clear()
	stage = "free" if mark == 7 else "meadow"
	if mark == 7:
		_plant_guardian()
		heal_radius = 2300.0
		health = 1.0
	cinema = false
	focus_point = Vector2.INF
	hero.face = Vector2.DOWN
	hero._go("free")
	_place_camera()
	hud.say(["", "Las brasas del prado cierran el paso", "Arriba hay brasas nuevas", "La cueva está al occidente, al lado de la escalera", "La maraña del oriente cede con la azada", "La Llama está al oriente", "La Llama está al oriente", "El Bosque respira"][mark], 6.0)


func _clear(group: String, gate: String) -> void:
	for f: LivingFoe in foes.duplicate():
		if f.get_meta("group") == group:
			foes.erase(f)
			f.queue_free()
	for f in fires:
		if f.g == gate:
			f.off = true


func _place_camera() -> void:
	var inside := cave.inside(hero.position)
	camera.limit_left = 0
	camera.limit_top = cave.off * tile if inside else 0
	camera.limit_right = cave.wide * tile if inside else cells[0].length() * tile
	camera.limit_bottom = (cave.off + cave.tall) * tile if inside else under_rows * tile
	sky.visible = not inside
	tone.color = CAVE_LIGHT if inside else gloom.lerp(DAY, health)
	look = Vector2.ZERO
	camera.position = hero.position - Vector2(0, 16)


## Pasa de un lado al otro de la cueva con un fundido.
func travel(to: Vector2, way: Vector2) -> void:
	cinema = true
	hero._go("talk")
	dark = 1.0
	hud.hint_time = 0.0
	sound("step1", 0.7)
	await _wait(0.7)
	hero.position = to
	hero.face = way
	bruma.position = to - way * 4.0 + Vector2(-20, 0)
	trail.clear()
	_place_camera()
	dark = 0.0
	if cave.inside(to):
		hud.announce(cave.title, cave.motto)
	await _wait(0.35)
	cinema = false
	hero._go("free")


## La azada busca hojas delante de Ilan y, si no hay, bajo sus pies.
func dig(from: Vector2, dir: Vector2) -> void:
	var way := Vector2(signf(dir.x), 0) if absf(dir.x) > absf(dir.y) else Vector2(0, signf(dir.y))
	if cave.dig(from + way * 16.0):
		return
	var said := ""
	for at: Vector2 in [from + way * 26.0, from + way * 12.0, from]:
		said = litter.dig(Vector2i(at / 32.0))
		if said != "":
			break
	if said == "cut":
		sound("cut", 0.8, -7.0)
		shake(1.5)
	elif said == "hot":
		sound("hurt", 1.5, -14.0)
		hud.say("Eso ya arde. Corta más adelante", 2.5)
	else:
		sound("step2", 0.7, -8.0)
	fx.burst(from + way * 22.0, [Color("#7c5040"), Color("#a07058"), Color("#3a2226")], 10, 80, 90, 2)


## La Llama llama a las hojas: líneas que van del borde del claro hasta ella.
func lay_feed(many: int) -> void:
	var rows := [[34, 13, 35, 13, 36, 13, 37, 13], [43, 13, 42, 13, 41, 13, 40, 13], [42, 15, 41, 15, 40, 15, 39, 15, 38, 15]]
	var list: Array[Vector2i] = []
	var ends: Array[Vector2i] = []
	for i in many:
		for k in rows[i].size() / 2:
			list.append(Vector2i(rows[i][k * 2], rows[i][k * 2 + 1]))
		ends.append(list[-1])
	litter.lay(list, ends, 1.35)
	feed_from = []
	for i in many:
		feed_from.append(Vector2i(rows[i][0], rows[i][1]))


func fallen() -> void:
	dark = 1.0
	cinema = true
	hero._go("talk")
	await _wait(1.2)
	hero.hearts = hero.max_hearts
	hero.safe = 1.5
	shots.clear()
	if stage == "boss":
		hero.position = arena.position + Vector2(24, 150)
		boss.life = boss.full
		boss.meals = 0
		litter.cells.clear()
		bruma.position = hero.position + Vector2(-14, 20)
		boss.position = boss_home - Vector2(0, 20)
		boss.lift = 0.0
		boss.tired = false
		boss._go("stalk")
	elif cave.inside(hero.position):
		hero.position = cave.back
	else:
		hero.position = _refuge()
	dark = 0.0
	cinema = false
	hero._go("free")


## Dónde se levanta Ilan si cae fuera de la pelea grande.
func _refuge() -> Vector2:
	return Vector2(13.9, 27) * tile if stage == "meadow" and hero.position.y > 640 else Vector2(14, 16) * tile


# --- Pulso -----------------------------------------------------------------

func to_screen(p: Vector2) -> Vector2:
	return p - camera.get_screen_center_position() + Vector2(320, 180)


func _read() -> Dictionary:
	if bot.is_valid():
		return bot.call()
	return {"move": Input.get_vector("move_left", "move_right", "move_up", "move_down").normalized(),
		"attack": Input.is_action_just_pressed("attack"), "attack_held": Input.is_action_pressed("attack"),
		"dodge": Input.is_action_just_pressed("dodge"), "tool": Input.is_action_just_pressed("eco"), "confirm": Input.is_action_just_pressed("confirm"),
		"up": Input.is_action_just_pressed("move_up"), "down": Input.is_action_just_pressed("move_down")}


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
	litter.tick(dt)
	cave.tick(dt)
	finds.tick(dt)
	fx.tick(dt)
	_camera(dt)
	_paint()
	_triggers()


func _triggers() -> void:
	if cinema:
		return
	cave.doors()
	if hero.position.y > 1072.0 and absf(hero.position.x - 285.0) < 60.0 and hero.velocity.y > 10.0 and mark >= 1:
		_cross("res://scenes/living_village.tscn")
	elif stage == "meadow" and not met and mark >= 2 and hero.position.distance_to(soldier.position) < 46.0:
		_meet_soldier()
	elif stage == "walk" and hero.position.distance_to(bruma.position) < 96.0:
		_meet_bruma()
	elif mark >= 7 and hero.position.x > 1434.0 and hero.velocity.x > 10.0:
		_cross("res://scenes/living_basin.tscn")
	elif stage == "meadow" and mark >= 5 and arena.grow(-14).has_point(hero.position):
		if rasgo.visible:
			_meet_rasgo()
		else:
			_meet_boss()


func _tick_shots(dt: float) -> void:
	for s in shots:
		s.p += s.v * dt
		s.t -= dt
		fx.drift(s.p + Vector2(randf_range(-2, 2), randf_range(-2, 2)), shot_tint if not s.mine else Color.WHITE, Vector2(0, -12), 0.25, 2, 0.0)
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
				hud.announce("Un corazón más", big_word)
				h.big = false  # Así la partida guarda que este ya se encontró.
				_save()
				fx.ring(hero.body(), 40, DesignTokens.BLOOM_500, 0.5)
			hero.hearts = mini(hero.max_hearts, hero.hearts + 2)
			sound("heart")
			fx.burst(hero.body(), [DesignTokens.BLOOM_500, Color.WHITE], 9, 80)
	hearts = hearts.filter(func(h: Dictionary) -> bool: return h.t > 0.0)


## Bruma sigue los pasos de Ilan con retraso, así nunca atraviesa un muro.
func _tick_friends(_dt: float) -> void:
	_tick_tito()
	soldier.pose("sit" if not helped else "idle", 0 if not helped else int(clock * 1.8) % 2)
	guardian.region_rect.position.x = guardian_size.x * (int(clock * 6.0) % 8)
	for f in fires:
		f.n.region_rect.position.x = 48.0 * (int(clock * 12.0 + f.n.position.y) % 8)
	if stage != "rasgo" and rasgo.visible or talk.visible and rasgo.visible:
		rasgo.travel(Vector2.ZERO, _dt)
	_tick_mates(_dt)


# --- Compañía --------------------------------------------------------------------

## A quién apunta un golpe. Casi siempre a Ilan, a veces a un compañero que esté a la mano.
func prey(from: Vector2, reach: float) -> Vector2:
	if dice.randf() < 0.36:
		var near := mates.filter(func(m: LivingMate) -> bool: return m.joined and m.sub not in ["", "down"] and m.cast.position.distance_to(from) < reach)
		if not near.is_empty():
			return near[dice.randi() % near.size()].cast.position
	return hero.position


func _muster() -> Array[LivingCast]:
	return [bruma]


## Quién ya camina con Ilan. Los demás esperan en su sitio.
func _joined(_who: LivingCast) -> bool:
	return stage not in ["title", "intro", "walk"]


func _tick_mates(dt: float) -> void:
	if trail.is_empty() or trail[-1].distance_to(hero.position) > 60.0:
		trail.clear()
		trail.append(hero.position)
	elif trail[-1].distance_to(hero.position) > 4.0:
		trail.append(hero.position)
		# Si Ilan pasa al lado de alguien, ese ya no repite el rodeo: sigue desde ahí.
		for m in mates:
			if m.sub == "" and m.cast.position.distance_to(hero.position) < 11.0:
				m.at = trail.size() - 1
		if trail.size() > 500:
			trail = trail.slice(200)
			for m in mates:
				m.at -= 200
	var gap: bool = _targets().any(func(t: Node2D) -> bool: return LivingBand.open(t))
	if gap and not was_open:
		for m in mates:
			m.cue()
	was_open = gap
	band.tick(dt)
	for m in mates:
		m.joined = _joined(m.cast)
		if m.joined:
			m.tick(dt)
		else:
			m.cast.travel(Vector2.ZERO, dt)
			if stage == "walk":
				m.cast.face = hero.position - m.cast.position


## Hay paso derecho entre dos puntos.
func sees(a: Vector2, b: Vector2) -> bool:
	var many := int(a.distance_to(b) / 10.0)
	for i in range(1, many):
		var c := cell(a.lerp(b, float(i) / many))
		if c in "FWX":
			return false
	return true


func covers(p: Vector2) -> bool:
	var d := p - boss.position
	return absf(d.x) < cover.x and d.y > 0.0 and d.y < 74.0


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
		var sick := f.position.distance_to(boss.position) > heal_radius
		f.texture = load(ART + "%s_%d.png" % [fall_sick if sick else "fall", int(clock * 9.0) % 4])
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
	if not cave.inside(hero.position):
		tone.color = gloom.lerp(DAY, health)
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
			if boss_tall > 0.0:  # Un jefe alto tiene que caber con la cabeza.
				want.y = maxf(minf(want.y, boss.position.y - boss_tall), hero.position.y - 130.0)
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
	GameAudio._filter.cutoff_hz = 700.0 if cave.inside(hero.position) else lerpf(3500.0, 16000.0, health)
	sky.material.set_shader_parameter("cam", camera.get_screen_center_position())
	under.queue_redraw()


func _people() -> Array:
	return [bruma, tito, rasgo, guardian, soldier]


func _draw_under() -> void:
	for n: Node2D in _people():
		if n.is_inside_tree() and n.visible:
			under.draw_set_transform(n.position, 0.0, Vector2(1.0, 0.45))
			under.draw_circle(Vector2.ZERO, 40.0 if n == guardian else 11.0, Color(0.07, 0.05, 0.16, 0.42))
	under.draw_set_transform(Vector2.ZERO)
	# Peces: sombras que cruzan el lago y el río.
	for i in 6:
		var t := clock * (0.35 + i * 0.05) + i * 2.1
		var p := Vector2(960 + sin(t) * 120, 868 + i * 18 + sin(t * 1.7) * 9).round()
		var d := signf(cos(t))
		if cell(p) == "W" and (wet or health > 0.5):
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
