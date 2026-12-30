class_name HintModel
extends RefCounted

## IA-3: cuánto parece haber entendido el jugador la contramedida de cada región.
##
## Empieza en la duda. Usar la buena lo sube, y dejar que el monstruo se rehaga o
## caer lo baja. Por debajo del umbral, el ave de Yara trae la pista siguiente: de
## la más sutil a la más directa, nunca dos veces la misma. Quien juega bien no ve
## ninguna.

const START := 0.5
const LOW := 0.25
const GOOD := 0.25
const REGENERATED := -0.12
const DEFEATED := -0.3
const LEVELS := 3
const DATA := "res://data/world/hints.json"


static func understanding(state: Node, zone: String) -> float:
	return float(state.flag("hint_p_" + zone, START))


static func record(state: Node, zone: String, change: float) -> void:
	state.set_flag("hint_p_" + zone, clampf(understanding(state, zone) + change, 0.0, 1.0))


## La pista que toca, o "" si no hace falta o ya se dieron todas. Al darla, vuelve
## a la duda: la siguiente solo llega si esta no bastó.
static func next(state: Node, zone: String) -> String:
	var level := int(state.flag("hint_level_" + zone, 0))
	if understanding(state, zone) >= LOW or level >= LEVELS:
		return ""
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not (data is Dictionary) or not data.has(zone):
		return ""
	state.set_flag("hint_level_" + zone, level + 1)
	state.set_flag("hint_p_" + zone, START)
	return data[zone][level]
