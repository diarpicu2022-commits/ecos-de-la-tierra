class_name LivingMenu
extends Control
## Portada y pausa del Bosque sobre papel, con opciones, créditos y privacidad a la mano.

signal chosen(what: String)

const TEXTS := {"Créditos": "res://data/legal/creditos bosque.txt", "Privacidad": "res://data/legal/privacidad.txt"}
const ROWS := 13
var world: LivingForest
var page := ""  ## vacío, title, pause, options o el nombre de un texto.
var home := "pause"
var items: Array = []
var focused := 0
var asking := false
var open := 0.0
var lines: PackedStringArray = []
var top := 0
var options := LivingOptions.new()
var font: Font = load(DesignTokens.FONT_PATH)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	options.position = Vector2(150, 72)
	options.size = Vector2(340, 206)
	options.visible = false
	add_child(options)


func show_home(which: String) -> void:
	home = which
	options.can_delete = which == "title"
	_go(which)


func close() -> void:
	page = ""
	visible = false
	options.visible = false
	get_tree().paused = false


func _go(next: String) -> void:
	page = next
	visible = true
	asking = false
	open = 1.0 if DesignTokens.reduced_motion else 0.0
	options.visible = next == "options"
	if next == "options":
		options.open()
	elif next == "Encargos":
		top = 0
		lines = LivingErrands.page()
	elif TEXTS.has(next):
		top = 0
		lines = []
		for raw in FileAccess.get_file_as_string(TEXTS[next]).split("\n"):
			lines.append_array(_fold(raw, 380.0))
	elif next == "title":
		items = ["Empezar", "Opciones", "Créditos", "Privacidad", "Salir"]
		if not LivingSave.read().is_empty():
			items.push_front("Continuar")
			items[1] = "Empezar de nuevo"
	else:
		items = ["Seguir", "Encargos", "Opciones", "Créditos", "Privacidad", "Volver a la portada"]
		if world.can_leave():
			items.insert(2, "Volver a Valdehoja")
	focused = clampi(focused, 0, items.size() - 1) if next == home else 0
	queue_redraw()


func _fold(text: String, wide: float) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word in text.split(" "):
		var more := word if line == "" else line + " " + word
		if TvFrame.width(font, more) > wide and line != "":
			out.append(line)
			line = word
		else:
			line = more
	out.append(line)
	return out


func _process(dt: float) -> void:
	if visible and open < 1.0:
		open = minf(1.0, open + dt * 6.0)
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	if not visible:
		var esc: bool = event is InputEventKey and event.physical_keycode == KEY_ESCAPE
		if (event.is_action("notebook") or esc) and not event.is_echo() and world.can_pause():
			get_tree().paused = true
			focused = 0
			show_home("pause")
			GameAudio.play("ui_confirm")
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if page == "options":
		if not options.handle(event) and event.is_action("cancel"):
			_back()
	elif TEXTS.has(page) or page == "Encargos":
		if event.is_action("move_down"):
			top = mini(top + 1, maxi(0, lines.size() - ROWS))
		elif event.is_action("move_up"):
			top = maxi(0, top - 1)
		elif (event.is_action("cancel") or event.is_action("confirm")) and not event.is_echo():
			_back()
	elif event.is_action("move_down") or event.is_action("move_up"):
		focused = wrapi(focused + (1 if event.is_action("move_down") else -1), 0, items.size())
		asking = false
		GameAudio.play("ui_move")
	elif (event.is_action("confirm") or event.is_action("attack")) and not event.is_echo():
		_pick()
	elif (event.is_action("cancel") or event.is_action("notebook")) and not event.is_echo() and home == "pause":
		GameAudio.play("ui_cancel")
		close()
	queue_redraw()


func _back() -> void:
	var was := page
	GameAudio.play("ui_cancel")
	_go(home)
	focused = maxi(0, items.find("Opciones" if was == "options" else was))


func _pick() -> void:
	var what: String = items[focused]
	if what == "Empezar de nuevo" and not asking:
		asking = true
		GameAudio.play("ui_denied")
		return
	GameAudio.play("ui_confirm")
	match what:
		"Opciones":
			_go("options")
		"Créditos", "Privacidad", "Encargos":
			_go(what)
		_:
			close()
			chosen.emit(what)


func _big(at: Vector2, text: String, size: int, color: Color) -> void:
	for d: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(2, 3), Vector2(0, 4)]:
		draw_string(font, at + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, DesignTokens.TV_INK_0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw() -> void:
	modulate.a = open
	if page == "title":
		draw_rect(Rect2(0, 0, 640, 360), Color(DesignTokens.TV_INK_0, 0.22))
		_big(Vector2(34, 74), "Ecos", 44, DesignTokens.EMBER_300)
		_big(Vector2(34, 112), "de la Tierra", 33, DesignTokens.ASH_050)
		_big(Vector2(36, 134), "Cinco raíces, un solo pueblo", 11, DesignTokens.EMBER_300)
		_list(Rect2(34, 158, 190, 24 + items.size() * 18))
		return
	draw_rect(Rect2(0, 0, 640, 360), Color(DesignTokens.TV_INK_0, 0.62))
	if page == "pause":
		_list(Rect2(225, 98, 190, 44 + items.size() * 18), "Pausa")
		return
	TvFrame.draw(self, TvFrame.TEXTBOX, Rect2(110, 34, 420, 292))
	TvFrame.paper_text(self, font, Vector2(130, 58), "Opciones" if page == "options" else page)
	draw_rect(Rect2(130, 64, 380, 1), DesignTokens.TV_PAPER_4)
	if page == "options":
		TvFrame.paper_text(self, font, Vector2(130, 312), "Esc vuelve")
		return
	for i in mini(ROWS, lines.size()):
		TvFrame.paper_text(self, font, Vector2(130, 84 + i * 16), lines[top + i])
	var tail := maxi(0, lines.size() - ROWS)
	TvFrame.paper_text(self, font, Vector2(130, 312), "Esc vuelve" if tail == 0 else "Arriba y abajo para leer   Esc vuelve")
	if tail > 0:
		draw_rect(Rect2(516, 74, 3, 208), DesignTokens.TV_PAPER_3)
		draw_rect(Rect2(516, 74 + 176.0 * top / tail, 3, 32), DesignTokens.TV_PAPER_0)


func _list(box: Rect2, heading := "") -> void:
	TvFrame.draw(self, TvFrame.TEXTBOX, box)
	var y := box.position.y + 23
	if heading != "":
		TvFrame.paper_text(self, font, Vector2(box.position.x + 16, y), heading)
		y += 20
	for i in items.size():
		var text: String = items[i]
		if i == focused:
			draw_rect(Rect2(box.position.x + 10, y - 12, box.size.x - 20, 16), DesignTokens.TV_PAPER_3)
			TvFrame.paper_text(self, font, Vector2(box.position.x + 14, y), "▶")
			if asking:
				text = "¿Seguro? Enter la borra"
		TvFrame.paper_text(self, font, Vector2(box.position.x + 28, y), text)
		y += 18
