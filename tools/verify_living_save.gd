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
	await _pick("Empezar")
	await _wait(420)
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
		LivingSave.write({"mark": m, "max_hearts": 12, "helped": true, "met": true})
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
	for text: String in ["esto no es una partida", "{\"version\":1}", "{\"version\":9,\"mark\":3,\"max_hearts\":10}"]:
		var f := FileAccess.open(LivingSave.path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		check("una partida dañada no se usa", LivingSave.read().is_empty())
	LivingSave.write({"mark": 3, "max_hearts": 10, "helped": false, "met": false})
	await _open()
	await _pick("Empezar de nuevo")
	check("empezar de nuevo pregunta antes de borrar", world.menu.asking and not LivingSave.read().is_empty())
	await _press("confirm")
	check("y borra al confirmar", LivingSave.read().is_empty())
	LivingSave.delete()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameOptions.path))
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(1 if bad else 0)
