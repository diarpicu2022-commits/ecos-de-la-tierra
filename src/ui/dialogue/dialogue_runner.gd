class_name DialogueRunner
extends CanvasLayer

## Lleva una conversación de `data/dialogue/<id>.json` línea a línea sobre una
## `DialogueBox` (`components/DialogBox`). Cada línea dice quién habla y con qué
## expresión; el lado, el nombre y su color salen de `voices.json`. Avanza solo
## con `confirm`, y al terminar cierra la caja y emite `finished`.

signal finished(conversation_id: String)

const DATA := "res://data/dialogue/"
## Retratos del sistema (`tools/gen_tierra_viva_portraits.py`). Quien no lo tenga
## habla sin retrato: el sistema lo pide solo «si lo hay», y no se enseña uno viejo.
const SYSTEM_PORTRAITS := "res://assets/sprites/portraits/tierra_viva/"

var box := DialogueBox.new()
var conversation := ""
var index := -1
var _lines: Array = []
var _voices := {}
## Decisión del jugador: una línea con `choice` abre estas opciones al terminar.
var choice := ChoicePanel.new()


func _init() -> void:
	layer = 8
	add_child(box)
	add_child(choice)


func _ready() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA + "voices.json"))
	_voices = data["voices"] if data is Dictionary else {}
	box.advanced.connect(_on_advanced)
	choice.chosen.connect(choose)


func is_running() -> bool:
	return index >= 0


func start(conversation_id: String) -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA + conversation_id + ".json"))
	if not (data is Dictionary):
		push_error("No hay conversación «%s»" % conversation_id)
		return
	start_lines(conversation_id, data["lines"])


## Una conversación con las líneas ya en la mano (las pistas de Yara).
func start_lines(conversation_id: String, lines: Array) -> void:
	conversation = conversation_id
	_lines = lines.duplicate()
	index = -1
	_next()


func _on_advanced() -> void:
	if index >= 0 and _lines[index].has("choice"):
		if not choice.visible:
			box.set_process_unhandled_input(false)
			choice.open(_lines[index]["choice"], get_node_or_null("/root/GameState"))
		return
	_next()


## Se elige la opción `i`: escribe su bandera, gasta lo que cueste y sigue con su
## conversación. La llama el panel; la prueba, a mano.
func choose(i: int) -> void:
	var option: Dictionary = _lines[index]["choice"][i]
	var state := get_node_or_null("/root/GameState")
	if state != null:
		if option.has("take") and not state.take_item(option["take"][0], int(option["take"][1])):
			return
		if option.has("flag"):
			state.set_flag(option["flag"], option["value"])
	choice.close()
	box.set_process_unhandled_input(true)
	if option.has("goto"):
		var data = JSON.parse_string(FileAccess.get_file_as_string(DATA + option["goto"] + ".json"))
		_lines = _lines.slice(0, index + 1) + data["lines"]
	_next()


func _next() -> void:
	index += 1
	if index >= _lines.size():
		index = -1
		box.close()
		finished.emit(conversation)
		return
	var line: Dictionary = _lines[index]
	var voice: Dictionary = _voices.get(line["who"], {})
	var side: int = DialogueBox.Side.RIGHT if voice.get("side", "left") == "right" else DialogueBox.Side.LEFT
	var system_face: String = SYSTEM_PORTRAITS + "%s.png" % line["who"]
	var face: Texture2D = load(system_face) if ResourceLoader.exists(system_face) else null
	box.show_line(voice.get("name", line["who"]), line["text"], side, face, name_color(voice))


## Color del nombre: fuego mientras la voz sirve a la Compañía,
## blanco cuando la bandera `ember_until` de `GameState` dice que la dejó.
func name_color(voice: Dictionary) -> Color:
	if voice.get("name_color", "") != "ember":
		return DesignTokens.TV_TEXT_ON_SLATE
	var state := get_node_or_null("/root/GameState")
	var left: bool = state != null and voice.has("ember_until") and bool(state.flag(voice["ember_until"]))
	return DesignTokens.TV_TEXT_ON_SLATE if left else DesignTokens.TV_FIRE_4
