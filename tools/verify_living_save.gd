extends Node
## Guardado, portada, pausa, opciones y créditos del Bosque. Usa archivos de prueba, nunca los de quien juega.
##
##   godot --fixed-fps 60 --disable-vsync --path . res://tools/verify_living_save.tscn

const OUT := "res://docs/ux/capturas/2026-12-30-vivo %s.png"
var ok := 0
var bad := 0
var world: LivingForest


func check(text: String, good: bool) -> void:
	ok += int(good)
	bad += int(not good)
	print(("  OK    " if good else "  FALLA ") + text)


func shot(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT % name)


func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _press(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(2)


func _open() -> void:
	if world:
		get_tree().paused = false
		world.queue_free()
		await _wait(3)
	world = load("res://scenes/living_forest.tscn").instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	await _wait(30)


func _pick(item: String) -> void:
	for i in 8:
		if world.menu.items[world.menu.focused] == item:
			break
		await _press("move_down")
	await _press("confirm")


## Pasar de una región a otra y continuar en la Cuenca desde cada marca.
func _regions() -> void:
	var went: Array[String] = []
	LivingSave.keep("forest", 12, {"mark": 7, "helped": true, "met": true})
	await _open()
	await _pick("Continuar")
	await _wait(30)
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(1425, 378)
	Input.action_press("move_right")
	await _wait(110)
	Input.action_release("move_right")
	check("con el Bosque sano, el borde del oriente lleva a la Cuenca", went == ["res://scenes/living_basin.tscn"] and LivingForest.arrive == "walk")
	await _enter_basin("walk")
	check("la Cuenca empieza por su apertura y guarda la región", world.mark == 0 and world.cinema and LivingSave.read().region == "basin" and world.hero.max_hearts == 12 and LivingSave.region("forest").mark == 7)
	for m in range(1, 8):
		LivingSave.keep("basin", 12, {"mark": m, "helped": true, "met": m >= 5})
		await _enter_basin("continue")
		await _wait(50)
		var h := world.hero
		var right := world.mark == m and h.state == "free" and not world.cinema and world.open_at(h.position)
		right = right and world.foes.size() == (6 if m == 1 else 3 if m <= 3 else 0)
		right = right and (world.cave.state == "done") == (m >= 3) and world.fires.all(func(f: Dictionary) -> bool: return f.off) == (m >= 3) and (world.health == 1.0) == (m == 7)
		check("la Cuenca continúa bien desde la marca %d" % m, right)
	# De la Cuenca sana se baja a la Costa y se puede volver.
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(1180, 1096)
	Input.action_press("move_down")
	await _wait(110)
	Input.action_release("move_down")
	check("con la Cuenca sana, el sur lleva a la Costa", went == ["res://scenes/living_coast.tscn"] and LivingForest.arrive == "walk")
	await _enter_basin("walk", "coast")
	check("la Costa empieza por su apertura y guarda la región", world.mark == 0 and world.cinema and LivingSave.read().region == "coast" and LivingSave.region("basin").mark == 7)
	for m in range(1, 8):
		LivingSave.keep("coast", 12, {"mark": m, "helped": m % 2 == 0, "met": m >= 5})
		await _enter_basin("continue", "coast")
		await _wait(50)
		var h := world.hero
		var right := world.mark == m and h.state == "free" and not world.cinema and world.open_at(h.position)
		right = right and world.foes.size() == (6 if m == 1 else 3 if m <= 3 else 0)
		right = right and (world.cave.state == "done") == (m >= 3) and world.fires.all(func(f: Dictionary) -> bool: return f.off) == (m >= 3) and (world.health == 1.0) == (m == 7)
		check("la Costa continúa bien desde la marca %d" % m, right)
	# De la Costa sana se sale por la playa del oriente a la Llanura y se puede volver.
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(1396, 890)
	Input.action_press("move_right")
	await _wait(110)
	Input.action_release("move_right")
	check("con la Costa sana, la playa del oriente lleva a la Llanura", went == ["res://scenes/living_plain.tscn"] and LivingForest.arrive == "walk")
	await _enter_basin("walk", "plain")
	check("la Llanura empieza por su apertura y guarda la región", world.mark == 0 and world.cinema and LivingSave.read().region == "plain" and LivingSave.region("coast").mark == 7)
	for m in range(1, 8):
		LivingSave.keep("plain", 12, {"mark": m, "helped": m >= 6, "met": m >= 5})
		await _enter_basin("continue", "plain")
		await _wait(50)
		var h := world.hero
		var right := world.mark == m and h.state == "free" and not world.cinema and world.open_at(h.position)
		right = right and world.foes.size() == (6 if m == 1 else 3 if m <= 3 else 0)
		right = right and (world.cave.state == "done") == (m >= 3) and world.fires.all(func(f: Dictionary) -> bool: return f.off) == (m >= 3) and (world.health == 1.0) == (m == 7)
		right = right and world.mates.all(func(w: LivingMate) -> bool: return w.cast.position.distance_to(h.position) < 60.0)
		check("la Llanura continúa bien desde la marca %d" % m, right)
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(1088, 1160)
	Input.action_press("move_down")
	await _wait(110)
	Input.action_release("move_down")
	check("con la Llanura sana, el camino del sur sube a la Cumbre", went == ["res://scenes/living_peak.tscn"] and LivingForest.arrive == "walk")
	await _enter_basin("walk", "peak")
	check("la Cumbre empieza por su apertura y guarda la región", world.mark == 0 and world.cinema and LivingSave.read().region == "peak" and LivingSave.region("plain").mark == 7)
	for m in range(1, 8):
		LivingSave.keep("peak", 12, {"mark": m, "helped": m >= 5, "met": m >= 5, "heart": m >= 5})
		await _enter_basin("continue", "peak")
		await _wait(50)
		var h := world.hero
		var right := world.mark == m and h.state == "free" and not world.cinema and world.open_at(h.position)
		right = right and world.foes.size() == (6 if m == 1 else 3 if m == 2 else 0)
		right = right and (world.cave.state == "done") == (m >= 5) and world.fires.all(func(f: Dictionary) -> bool: return f.off) == (m >= 3) and (world.health == 1.0) == (m == 7)
		right = right and world.hearts.any(func(q: Dictionary) -> bool: return q.big) == (m < 5)
		check("la Cumbre continúa bien desde la marca %d" % m, right)
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(48, 368)
	Input.action_press("move_up")
	await _wait(110)
	Input.action_release("move_up")
	check("con la Cumbre sana, la compuerta baja a la Cripta", went == ["res://scenes/living_crypt.tscn"])
	await _enter_basin("walk", "crypt")
	check("la Cripta empieza por su apertura y guarda la región", world.mark == 0 and world.cinema and LivingSave.read().region == "crypt")
	for m: int in [1, 2, 5, 6, 7]:
		LivingSave.keep("crypt", 12, {"mark": m, "helped": false, "met": false, "heart": m >= 5, "bits": 63 if m >= 5 else 12 if m == 2 else 0})
		await _enter_basin("continue", "crypt")
		await _wait(50)
		var h := world.hero
		var crypt := world as LivingCrypt
		var right := world.mark == m and h.state == "free" and not world.cinema and world.open_at(h.position)
		right = right and world.foes.size() == (5 if m == 1 else 0) and crypt.open == (m >= 5) and (world.health == 1.0) == (m == 7)
		right = right and crypt.vaults.done(LivingVaults.SEED) == (m >= 2) and crypt.vaults.done(LivingVaults.WOOD) == (m >= 5)
		check("la Cripta continúa bien desde la marca %d" % m, right)
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(752, 1256)
	Input.action_press("move_down")
	await _wait(110)
	Input.action_release("move_down")
	check("por el sur se vuelve a la Cumbre", went == ["res://scenes/living_peak.tscn"])
	await _enter_basin("walk", "peak")
	await _wait(10)
	check("y se llega junto a la compuerta", world.hero.position.x < 120.0 and world.hero.position.y < 460.0 and world.open_at(world.hero.position))
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(30, 1010)
	Input.action_press("move_left")
	await _wait(110)
	Input.action_release("move_left")
	check("por el occidente se vuelve a la Llanura", went == ["res://scenes/living_plain.tscn"])
	await _enter_basin("walk", "plain")
	await _wait(10)
	check("y se llega por el camino del sur", world.hero.position.y > 1100.0 and world.open_at(world.hero.position))
	check("el corazón del pozo se puede alcanzar", world.open_at(world.big_heart) and world.hearts.any(func(h: Dictionary) -> bool: return h.big))
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(30, 500)
	Input.action_press("move_left")
	await _wait(110)
	Input.action_release("move_left")
	check("por el occidente se vuelve a la Costa", went == ["res://scenes/living_coast.tscn"])
	await _enter_basin("walk", "coast")
	await _wait(10)
	check("y se llega por la playa del oriente", world.hero.position.x > 1350.0 and world.open_at(world.hero.position))
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(1280, 40)
	Input.action_press("move_up")
	await _wait(110)
	Input.action_release("move_up")
	check("por el norte se vuelve a la Cuenca", went == ["res://scenes/living_basin.tscn"])
	await _enter_basin("walk")
	await _wait(10)
	check("y se llega por el camino del sur", world.hero.position.y > 1050.0)
	went.clear()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	world.hero.position = Vector2(30, 480)
	Input.action_press("move_left")
	await _wait(110)
	Input.action_release("move_left")
	check("por el occidente se vuelve al Bosque", went == ["res://scenes/living_forest.tscn"])
	LivingForest.arrive = ""
	await _open()
	world.leaving.connect(func(to: String) -> void: went.append(to))
	went.clear()
	await _pick("Continuar")
	await _wait(10)
	check("continuar abre la región donde se quedó", went == ["res://scenes/living_basin.tscn"] and LivingForest.arrive == "continue")


func _enter_basin(how: String, region := "basin") -> void:
	if world:
		world.queue_free()
		await _wait(2)
	LivingForest.arrive = how
	world = load("res://scenes/living_%s.tscn" % region).instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	await _wait(3)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	LivingSave.path = "user://prueba bosque.json"
	GameOptions.path = "user://prueba opciones bosque.json"
	LivingSave.delete()
	if DisplayServer.get_name() == "headless":
		GameOptions.window = 0
	await _open()
	check("sin partida la portada ofrece empezar", world.menu.page == "title" and world.menu.items[0] == "Empezar")
	await _wait(60)
	await shot("portada")
	for page: String in ["Créditos", "Privacidad", "Opciones"]:
		await _pick(page)
		await _wait(15)
		await shot("menú " + page.to_lower())
		if page != "Opciones":
			var wide := 0.0
			for l in world.menu.lines:
				wide = maxf(wide, TvFrame.width(world.menu.font, l))
			check("%s cabe en el papel, %d px de 380" % [page, wide], wide <= 380.0 and world.menu.lines.size() > 5)
			var all := "\n".join(world.menu.lines)
			for i in 60:
				await _press("move_down")
			check("%s se lee hasta el final" % page, world.menu.top == maxi(0, world.menu.lines.size() - LivingMenu.ROWS) and all.length() > 100)
		else:
			var before: int = GameOptions.volumes[GameAudio.BUS_MUSIC]
			await _press("move_left")
			check("el volumen de la música baja un paso", GameOptions.volumes[GameAudio.BUS_MUSIC] == before - 1)
			await _press("move_right")
		await _press("cancel")
	check("volver deja la portada", world.menu.page == "title")
	var gone: Array[String] = []
	world.leaving.connect(func(to: String) -> void: gone.append(to))
	await _pick("Empezar")
	await _wait(5)
	check("empezar lleva a Valdehoja", gone == ["res://scenes/living_village.tscn"] and LivingForest.arrive == "walk")
	LivingSave.keep("village", 10, {"mark": 1, "helped": false, "met": false, "heart": true, "bits": 0})
	await _enter_basin("walk", "forest")
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	await _wait(420)
	check("Bruma espera en su sitio", world.bruma.position.distance_to(Vector2(14.2, 25.2) * 32.0) < 2.0)
	check("empezar lleva a la entrada", world.stage == "walk" and not world.cinema)
	await _press("notebook")
	var still := world.clock
	await _wait(30)
	await shot("pausa")
	check("la pausa detiene el mundo", world.menu.page == "pause" and world.clock == still)
	await _press("cancel")
	await _wait(5)
	check("seguir lo reanuda", world.clock > still and not get_tree().paused)
	for m in range(1, 8):
		LivingSave.keep("forest", 12, {"mark": m, "helped": true, "met": true})
		await _open()
		await _pick("Continuar")
		await _wait(50)
		var h := world.hero
		var right := world.mark == m and h.max_hearts == 12 and world.helped and h.state == "free" and not world.cinema and world.open_at(h.position)
		right = right and world.foes.size() == (6 if m == 1 else 3 if m == 2 else 0)
		right = right and (world.cave.state == "done") == (m >= 5) and world.rasgo.visible == (m < 6) and (world.health == 1.0) == (m == 7)
		check("continúa bien desde la marca %d" % m, right)
		if m == 7:
			await shot("continuar sano")
	await _regions()
	LivingForest.arrive = ""
	var f1 := FileAccess.open(LivingSave.path, FileAccess.WRITE)
	f1.store_string("{\"version\":1,\"mark\":4,\"max_hearts\":12,\"helped\":true,\"met\":true}")
	f1.close()
	check("la partida de la versión anterior se conserva", LivingSave.region("forest").mark == 4 and LivingSave.region("forest").max_hearts == 12 and LivingSave.region("basin").mark == 0)
	for text: String in ["esto no es una partida", "{\"version\":1}", "{\"version\":9,\"mark\":3,\"max_hearts\":10}"]:
		var f := FileAccess.open(LivingSave.path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		check("una partida dañada no se usa", LivingSave.read().is_empty())
	LivingSave.keep("forest", 10, {"mark": 3, "helped": false, "met": false})
	await _open()
	await _pick("Empezar de nuevo")
	check("empezar de nuevo pregunta antes de borrar", world.menu.asking and not LivingSave.read().is_empty())
	await _press("confirm")
	check("y borra al confirmar", LivingSave.read().is_empty())
	# Cada región con su melodía, apagada si está enferma y completa si ya sanó.
	for land: String in ["basin", "coast", "plain", "peak", "crypt", "village"]:
		for well: bool in [false, true]:
			LivingSave.delete()
			if well:
				LivingSave.keep("forest" if land == "village" else land, 10, {"mark": 7, "helped": false, "met": false, "heart": true, "bits": 0})
			await _enter_basin("walk", land)
			await _wait(45)
			var file := world.music.stream.resource_path.get_file()
			check("música de %s %s" % [land, "sana" if well else "enferma"], file == "music_%s%s.ogg" % [land, "" if well else "_sick"])
	LivingSave.delete()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameOptions.path))
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(1 if bad else 0)
