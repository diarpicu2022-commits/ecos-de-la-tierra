class_name LivingSave
extends RefCounted
## Partida de las regiones nuevas. Un archivo local de texto, sin nombre ni datos de quien juega.

const VERSION := 2
const REGIONS := ["forest", "basin", "coast", "plain", "peak", "crypt", "village"]
const LANDS := ["forest", "basin", "coast", "plain", "peak"]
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


## Guarda una región sin tocar lo hecho en las demás.
static func keep(name: String, max_hearts: int, state: Dictionary, band := {}) -> bool:
	var d := read()
	var all: Dictionary = d.get("regions", {})
	all[name] = state
	return write({"region": name, "max_hearts": max_hearts, "regions": all, "band": band if not band.is_empty() else d.get("band", {})})


## La partida, o vacío si no hay o no se puede usar.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if d.get("version") == 1.0 and d.get("mark") is float:  # La primera versión solo tenía el Bosque.
		d = {"version": 2.0, "region": "forest", "max_hearts": d.get("max_hearts"), "regions": {"forest": d}}
	if d.get("version") != float(VERSION) or not d.get("max_hearts") is float or not d.get("region") in REGIONS or not d.get("regions") is Dictionary:
		return {}
	var out := {"region": d.region, "max_hearts": clampi(int(d.max_hearts), 10, 20), "regions": {}, "band": d.get("band", {})}
	for name: String in REGIONS:
		var r: Variant = d.regions.get(name)
		if r is Dictionary and r.get("mark") is float:
			out.regions[name] = {"mark": clampi(int(r.mark), 0, 7), "helped": r.get("helped") is bool and r.helped, "met": r.get("met") is bool and r.met, "bits": int(r.bits) if r.get("bits") is float else 0,
				# Las partidas de antes no decían cuál corazón se había encontrado: se deduce del total.
				"heart": r.heart if r.get("heart") is bool else d.max_hearts > {"forest": 10.0, "plain": 12.0}.get(name, 99.0)}
	return out if out.regions.has(out.region) else {}


static func region(name: String) -> Dictionary:
	var d := read()
	var out := {"mark": 0, "helped": false, "met": false, "heart": false, "bits": 0}
	out.merge(d.get("regions", {}).get(name, {}), true)
	out["max_hearts"] = d.get("max_hearts", 10)
	return out


## Cuántas veces Ilan ayudó a alguien de la otra orilla. De ahí sale lo que hace Rasgo en la Cripta.
static func kindness() -> int:
	return LANDS.filter(func(name: String) -> bool: return region(name).helped).size()


static func delete() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
