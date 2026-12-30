class_name LivingSave
extends RefCounted
## Partida del Bosque. Un archivo local de texto, sin nombre ni datos de quien juega.

const VERSION := 1
static var path := "user://bosque vivo.json"


static func write(d: Dictionary) -> bool:
	d["version"] = VERSION
	var tmp := path + ".tmp"
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(d, "\t"))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


## La partida, o vacío si no hay o no se puede usar.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if d.get("version") != float(VERSION) or not d.get("mark") is float or not d.get("max_hearts") is float:
		return {}
	d.mark = clampi(int(d.mark), 0, 7)
	d.max_hearts = clampi(int(d.max_hearts), 10, 12)
	d.helped = d.get("helped") is bool and d.helped
	d.met = d.get("met") is bool and d.met
	return d


static func delete() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
