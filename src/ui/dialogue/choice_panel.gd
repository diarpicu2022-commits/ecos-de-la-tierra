class_name ChoicePanel
extends Control

## Las opciones de una decisión, encima de la caja de diálogo. Arriba y abajo
## eligen, `confirm` decide. No hay opción marcada como buena: el juego enseña la
## consecuencia después.
##
## Lo que cuesta un objeto que no se tiene se lista apagado y dice por qué.

signal chosen(index: int)

const RIGHT := 628.0
const BOTTOM := 260.0
const ROW := 18.0

var options: Array = []
var focused := 0

var _state: Node = null
var _font: Font = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	_font = load(DesignTokens.FONT_PATH)
	size = Vector2(640, 360)


func open(p_options: Array, state: Node) -> void:
	options = p_options
	_state = state
	focused = 0
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, DesignTokens.DUR_MENU_IN)
	queue_redraw()


func close() -> void:
	visible = false


func affordable(i: int) -> bool:
	var take: Array = options[i].get("take", [])
	return take.is_empty() or _state == null or _state.item_count(take[0]) >= int(take[1])


func label(i: int) -> String:
	return options[i]["text"] + ("" if affordable(i) else " (no te queda)")


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	if event.is_action("move_down") or event.is_action("move_up"):
		focused = wrapi(focused + (1 if event.is_action("move_down") else -1), 0, options.size())
		GameAudio.play("ui_move")
	elif event.is_action("confirm"):
		if affordable(focused):
			GameAudio.play("ui_confirm")
			chosen.emit(focused)
		else:
			GameAudio.play("ui_denied")
	else:
		return
	queue_redraw()
	get_viewport().set_input_as_handled()


func _draw() -> void:
	var wide := 0.0
	for i in options.size():
		wide = maxf(wide, TvFrame.width(_font, label(i)))
	var h := ROW * options.size() + 12.0
	var box := Rect2(RIGHT - wide - 40.0, BOTTOM - h, wide + 40.0, h)
	TvFrame.draw(self, TvFrame.PLATE, box)
	for i in options.size():
		var y := box.position.y + 18.0 + ROW * i
		var on := i == focused
		if on:
			TvFrame.slate_text(self, _font, Vector2(box.position.x + 12, y), "▶", DesignTokens.TV_TEXT_HIGHLIGHT)
		var color := DesignTokens.TV_TEXT_HIGHLIGHT if on else DesignTokens.TV_TEXT_ON_SLATE
		TvFrame.slate_text(self, _font, Vector2(box.position.x + 26, y), label(i),
			color if affordable(i) else DesignTokens.TV_UI_3)
