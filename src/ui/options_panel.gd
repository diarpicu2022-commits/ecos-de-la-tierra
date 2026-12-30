class_name OptionsPanel
extends Control

## Las opciones, iguales en el título y en el cuaderno: sobre papel, una fila por
## ajuste. Arriba y abajo eligen, izquierda y derecha cambian el valor y
## `confirm` abre o ejecuta. Todo se aplica y se guarda al momento.

signal closed
signal save_deleted

const ROW := 17.0
const VALUE_X := 210.0
const BUSES := {"Música": GameAudio.BUS_MUSIC, "Ambiente": GameAudio.BUS_AMBIENT,
	"Efectos": GameAudio.BUS_EFFECTS, "Interfaz": GameAudio.BUS_UI}
const BASE := ["Música", "Ambiente", "Efectos", "Interfaz", "Texto", "Ventana", "Movimiento reducido",
	"Combate tranquilo", "Teclas"]
const DELETE := "Borrar la partida guardada"
const HELP := {"Movimiento reducido": "Quita la ola, los viajes de cámara y las sacudidas.",
	"Combate tranquilo": "Los avisos duran la mitad más y el compañero ayuda antes.",
	"Texto": "Cómo aparecen las letras en los diálogos.",
	"Teclas": "Cambia la tecla de cada acción.",
	DELETE: "Se borra de este equipo y no se puede recuperar.",
	"Restaurar las teclas": "Vuelven Z, X, C, V, Q, E, Mayús y M."}

var rows: Array = []
var focused := 0
## Página de teclas abierta.
var in_keys := false
## Acción que espera su tecla nueva, o "".
var waiting := ""
## Se ofrece borrar la partida (solo desde el título).
var can_delete := false
var confirming_delete := false
var notice := ""

var _font: Font = null


func _ready() -> void:
	_font = load(DesignTokens.FONT_PATH)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open() -> void:
	in_keys = false
	waiting = ""
	notice = ""
	confirming_delete = false
	focused = 0
	_build()


func _build() -> void:
	if in_keys:
		rows = GameOptions.KEYS.keys() + ["Restaurar las teclas"]
	else:
		rows = BASE.duplicate()
		if can_delete and SaveGame.status() != SaveGame.Status.NONE:
			rows.append(DELETE)
	focused = clampi(focused, 0, rows.size() - 1)
	queue_redraw()


func value_of(row: String) -> String:
	if in_keys:
		if row == waiting:
			return "Pulsa una tecla..."
		return GameOptions.key_label(row) if GameOptions.KEYS.has(row) else ""
	match row:
		"Texto": return GameOptions.TEXT_SPEEDS[GameOptions.text_speed]
		"Ventana": return GameOptions.WINDOWS[GameOptions.window]
		"Movimiento reducido": return "Sí" if DesignTokens.reduced_motion else "No"
		"Combate tranquilo": return "Sí" if GameOptions.calm_combat else "No"
	return ""


## Atiende la tecla. Devuelve si era suya; `cancel` en la primera página no lo es.
func handle(event: InputEvent) -> bool:
	if waiting != "":
		if event is InputEventKey and event.is_pressed() and not event.is_echo():
			_assign(event)
		return true
	if not event.is_pressed() or event.is_echo():
		return false
	if event.is_action("move_down") or event.is_action("move_up"):
		focused = wrapi(focused + (1 if event.is_action("move_down") else -1), 0, rows.size())
		confirming_delete = false
		notice = ""
		GameAudio.play("ui_move")
	elif event.is_action("move_left") or event.is_action("move_right"):
		change(1 if event.is_action("move_right") else -1)
	elif event.is_action("confirm"):
		activate()
	elif event.is_action("cancel"):
		if not in_keys:
			closed.emit()
			return false
		in_keys = false
		notice = ""
		focused = BASE.find("Teclas")
		GameAudio.play("ui_cancel")
		_build()
	else:
		return false
	queue_redraw()
	return true


func change(step: int) -> void:
	if in_keys:
		return
	var row: String = rows[focused]
	if BUSES.has(row):
		var bus: String = BUSES[row]
		GameOptions.volumes[bus] = clampi(GameOptions.volumes[bus] + step, 0, GameOptions.VOLUME_STEPS)
	else:
		match row:
			"Texto":
				GameOptions.text_speed = wrapi(GameOptions.text_speed + step, 0, GameOptions.TEXT_SPEEDS.size())
			"Ventana":
				GameOptions.window = wrapi(GameOptions.window + step, 0, GameOptions.WINDOWS.size())
			"Movimiento reducido":
				DesignTokens.reduced_motion = not DesignTokens.reduced_motion
			"Combate tranquilo":
				GameOptions.calm_combat = not GameOptions.calm_combat
			_:
				return
	GameOptions.apply(row == "Ventana")
	GameOptions.save()
	GameAudio.play("ui_move")
	queue_redraw()


func activate() -> void:
	var row: String = rows[focused]
	if in_keys:
		if row == "Restaurar las teclas":
			GameOptions.reset_keys()
			notice = "Teclas restauradas."
		else:
			waiting = row
			notice = ""
		GameAudio.play("ui_confirm")
	elif row == "Teclas":
		in_keys = true
		focused = 0
		notice = ""
		GameAudio.play("ui_confirm")
		_build()
	elif row == DELETE:
		if not confirming_delete:
			confirming_delete = true
			GameAudio.play("ui_denied")
		else:
			SaveGame.delete()
			confirming_delete = false
			notice = "Partida borrada de este equipo."
			GameAudio.play("ui_confirm")
			save_deleted.emit()
			_build()
	else:
		change(1)
	queue_redraw()


func _assign(event: InputEventKey) -> void:
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code != KEY_ESCAPE:
		if GameOptions.rebind(waiting, code):
			notice = "%s ahora es %s." % [GameOptions.KEYS[waiting], GameOptions.key_label(waiting)]
			GameAudio.play("ui_confirm")
		else:
			notice = "Esa tecla ya mueve, confirma o elige objeto."
			GameAudio.play("ui_denied")
	waiting = ""
	queue_redraw()


func _draw() -> void:
	for i in rows.size():
		var row: String = rows[i]
		var y := 12.0 + ROW * i
		var on := i == focused
		if on:
			draw_rect(Rect2(0, y - 11, size.x, 15), DesignTokens.TV_PAPER_3)
			TvFrame.paper_text(self, _font, Vector2(4, y), "▶")
		TvFrame.paper_text(self, _font, Vector2(18, y), GameOptions.KEYS.get(row, row) if in_keys else row)
		if not in_keys and BUSES.has(row):
			_draw_volume(Vector2(VALUE_X, y - 7), GameOptions.volumes[BUSES[row]])
		else:
			var value := value_of(row)
			if on and not in_keys and row in ["Texto", "Ventana", "Movimiento reducido", "Combate tranquilo"]:
				value = "< %s >" % value
			TvFrame.paper_text(self, _font, Vector2(VALUE_X, y), value)
	TvFrame.paper_text(self, _font, Vector2(4, size.y - 2), footer())


func footer() -> String:
	if waiting != "":
		return "Pulsa la tecla nueva o Esc para dejarla como estaba."
	if confirming_delete:
		return "¿Seguro? Enter otra vez la borra para siempre."
	if notice != "":
		return notice
	return HELP.get(rows[focused] if not rows.is_empty() else "",
		"Enter cambia la tecla y Esc vuelve." if in_keys else "Izquierda y derecha cambian el valor.")


## Diez marcas: las llenas son el volumen, y el número al lado para no depender
## del dibujo.
func _draw_volume(at: Vector2, value: int) -> void:
	for i in GameOptions.VOLUME_STEPS:
		var r := Rect2(at + Vector2(i * 9, 0), Vector2(7, 8))
		draw_rect(r, DesignTokens.TV_PAPER_0)
		if i >= value:
			draw_rect(r.grow(-1), DesignTokens.TV_PAPER_4)
	TvFrame.paper_text(self, _font, at + Vector2(96, 7), "%d" % value if value > 0 else "Silencio")
