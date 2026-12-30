class_name GameOptions
extends RefCounted

## Opciones del jugador (guía, parte 10), aparte de la partida: valen para todas.
## Se guardan en `user://opciones.json` y se aplican al arrancar.

static var path := "user://opciones.json"

const VOLUME_STEPS := 10
const TEXT_SPEEDS := ["Al instante", "Normal", "Rápida"]
const WINDOWS := ["Pequeña", "Mediana", "Grande", "Pantalla completa"]
## Acciones que se pueden cambiar de tecla, en el orden en que se enseñan.
const KEYS := {"attack": "Atacar", "eco": "Habilidad eco", "dodge": "Esquivar", "use_item": "Usar objeto",
	"hero_prev": "Héroe anterior", "hero_next": "Héroe siguiente", "run": "Correr", "notebook": "Cuaderno"}

static var volumes := {GameAudio.BUS_MUSIC: 8, GameAudio.BUS_AMBIENT: 8, GameAudio.BUS_EFFECTS: 8,
	GameAudio.BUS_UI: 8}
static var text_speed := 1
static var window := 1
static var calm_combat := false
## Acción -> código físico de tecla, solo de las cambiadas.
static var keys := {}


static func load_all() -> void:
	var data = null
	if FileAccess.file_exists(path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) == OK:
			data = json.data
	if data is Dictionary:
		if data.get("reduced_motion") is bool:
			DesignTokens.reduced_motion = data["reduced_motion"]
		if data.get("calm_combat") is bool:
			calm_combat = data["calm_combat"]
		text_speed = _index(data.get("text_speed"), TEXT_SPEEDS.size(), text_speed)
		window = _index(data.get("window"), WINDOWS.size(), window)
		if data.get("volumes") is Dictionary:
			for bus in volumes:
				volumes[bus] = _index(data["volumes"].get(bus), VOLUME_STEPS + 1, volumes[bus])
		if data.get("keys") is Dictionary:
			for action in data["keys"]:
				if KEYS.has(action) and (data["keys"][action] is float):
					_bind(action, int(data["keys"][action]))
	apply()


static func _index(v: Variant, size: int, fallback: int) -> int:
	return clampi(int(v), 0, size - 1) if v is float or v is int else fallback


static func save() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"reduced_motion": DesignTokens.reduced_motion,
			"calm_combat": calm_combat, "text_speed": text_speed, "window": window,
			"volumes": volumes, "keys": keys}, "\t"))


static func apply(with_window := true) -> void:
	for bus: String in volumes:
		var index := AudioServer.get_bus_index(bus)
		if index < 0:
			continue
		AudioServer.set_bus_mute(index, volumes[bus] == 0)
		# 8 es la mezcla de siempre; cada paso son 3 dB.
		AudioServer.set_bus_volume_db(index, GameAudio.LEVELS[bus] + (volumes[bus] - 8) * 3.0)
	DialogueBox.typewriter_enabled = text_speed > 0
	DialogueBox.chars_per_step = 2 if text_speed == 2 else 1
	if with_window and DisplayServer.get_name() != "headless" and not OS.has_feature("editor_hint"):
		_apply_window()


static func _apply_window() -> void:
	if window == WINDOWS.size() - 1:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var target := Vector2i(640, 360) * (window + 1)
	if DisplayServer.window_get_size() == target:
		return
	DisplayServer.window_set_size(target)
	var screen := DisplayServer.screen_get_usable_rect()
	DisplayServer.window_set_position(screen.position + (screen.size - target) / 2)


## Cambia la tecla de `action`. Si otra de la lista la tenía, se la cambian: nunca
## quedan dos acciones con la misma tecla ni una sin ninguna.
static func rebind(action: String, code: int) -> bool:
	if not KEYS.has(action) or code in _reserved():
		return false
	var mine := key_code(action)
	for other in KEYS:
		if other != action and key_code(other) == code:
			_bind(other, mine)
	_bind(action, code)
	save()
	return true


## Lo que no se puede asignar: moverse, confirmar y volver.
static func _reserved() -> Array:
	return [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_W, KEY_A, KEY_S, KEY_D, KEY_ENTER, KEY_SPACE, KEY_ESCAPE,
		KEY_1, KEY_2, KEY_3, KEY_4]


static func _bind(action: String, code: int) -> void:
	for e in InputMap.action_get_events(action):
		InputMap.action_erase_event(action, e)
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	InputMap.action_add_event(action, event)
	keys[action] = code


static func reset_keys() -> void:
	InputMap.load_from_project_settings()
	keys.clear()
	save()


static func key_code(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return e.physical_keycode
	return 0


## La tecla como se lee en pantalla: «Z», «Mayús»…
static func key_label(action: String) -> String:
	var code := key_code(action)
	match code:
		KEY_SHIFT: return "Mayús"
		KEY_CTRL: return "Ctrl"
		KEY_ALT: return "Alt"
		KEY_TAB: return "Tab"
	return OS.get_keycode_string(code as Key)
