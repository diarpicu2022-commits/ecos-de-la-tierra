class_name FightRules
extends RefCounted

## Cómo pelea cada monstruo en el mapa, y qué se dice en su región. Contrato
## «Tajo», ampliado a las seis regiones (docs/ux/anexos/2026-12-30-juego-completo.md).
##
## Cada uno pide leer algo distinto, y lo que hay que leer es su daño:
## - **Llama:** una zona bajo los pies. Enseña a esquivar.
## - **Devorador:** tres charcos que se quedan en el suelo y queman.
## - **Gólem:** un golpe en línea. Va cerrado y solo se abre después de golpear.
## - **Espectro:** se copia. Mientras quede un eco, se rehace.
## - **Coloso:** una avalancha en corro con un hueco.
## Desde la Cuenca el daño tiene capas (`layers`): cada una se quita atajando la
## causa dos veces seguidas, y entre una y otra el monstruo se cierra hasta dar
## `SHUT_STRIKES` golpes. Así hay que leer sus avisos y no basta con llegar primero.
## - **Sombra:** los golpes de todos, por turnos. Pide las cinco habilidades eco
##   seguidas y sin repetir.

const RULES := {
	"ashen_forest": {"patterns": ["single"], "radius": 40, "rest": 1.4, "damage": 0,
		"healed": "El bosque recupera el color a su alrededor.", "entry": "la entrada del bosque"},
	"tar_basin": {"patterns": ["puddles"], "radius": 30, "rest": 1.5, "damage": 26, "linger": 3.0, "layers": 2,
		"healed": "El agua vuelve a dejar ver el fondo.", "entry": "la entrada de la Cuenca"},
	"broken_coast": {"patterns": ["line"], "radius": 26, "rest": 2.4, "damage": 32, "guard": true, "layers": 2,
		"healed": "La arena vuelve a ser arena.", "entry": "la entrada de la Costa"},
	"withered_plain": {"patterns": ["echoes"], "radius": 32, "rest": 1.5, "damage": 26, "echoes": 2, "layers": 2,
		"healed": "La tierra vuelve a oler a lluvia.", "entry": "la entrada de la Llanura"},
	"waning_peak": {"patterns": ["avalanche"], "radius": 28, "rest": 1.6, "damage": 32, "layers": 3,
		"healed": "La nieve vuelve a caer sobre el glaciar.", "entry": "la entrada de la Cumbre"},
	"greed_crypt": {"patterns": ["single", "line", "avalanche", "puddles"], "radius": 30, "rest": 1.5,
		"damage": 34, "linger": 2.0, "guard": true, "healed": "El oro se vuelve piedra y raíz.", "entry": "la entrada de la Cripta"},
}

## La Sombra olvida lo aprendido si pasan estos segundos sin una habilidad nueva.
const COMBO_WINDOW := 14.0
const SHUT_STRIKES := 2
## Con Rasgo de aliado hay menos obreros que defender, y más calma.
const COMBO_ALLY_BONUS := 4.0
## Un héroe caído vuelve a ponerse en pie: la contramedida de cada región vive en
## una sola persona, y sin ella la pelea no tendría salida.
const REVIVE_SECONDS := 12.0
const REVIVE_RATIO := 0.25
const ENERGY_SECONDS := 1.0
## El compañero ayuda cuando el activo baja de aquí. Lo rápido que reacciona es la
## sintonía del grupo (IA-5): aprende de cómo juega quien lo lidera.
const SUPPORT_BELOW := 0.5
const SUPPORT_SLOW := 14.0
const SUPPORT_FAST := 6.0
## Alejarse mucho rompe la pelea sin castigo.
const FLEE_DISTANCE := 300.0
const FLEE_SECONDS := 1.5
## Más allá de esto el monstruo no golpea: se acerca.
const STRIKE_RANGE := 130.0
const PUDDLE_DAMAGE := 5
const PUDDLE_SECONDS := 0.5


static func of(zone: String) -> Dictionary:
	return RULES.get(zone, RULES["ashen_forest"])


## Las zonas de aviso de un golpe: `Vector3(x, y, radio)`. La primera es la que va
## a por el héroe activo.
static func strikes(pattern: String, hero: Vector2, facing: Vector2, monster: Vector2, radius: float,
		echoes: int, turn: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ahead := facing.normalized() if facing != Vector2.ZERO else Vector2.DOWN
	var side := Vector2(-ahead.y, ahead.x) * (1.0 if turn % 2 == 0 else -1.0)
	match pattern:
		"puddles":
			for p in [hero, hero + ahead * 56.0, hero + side * 56.0]:
				out.append(_zone(p, radius))
		"line":
			var dir := (hero - monster).normalized()
			var reach := maxf(hero.distance_to(monster), 60.0)
			out.append(_zone(hero, radius))
			for step in [reach - radius * 1.6, reach - radius * 3.2, reach + radius * 1.6]:
				if step > 20.0:
					out.append(_zone(monster + dir * step, radius))
		"echoes":
			out.append(_zone(hero, radius))
			for i in echoes:
				out.append(_zone(hero + (side if i == 0 else ahead) * 52.0, radius * 0.75))
		"avalanche":
			out.append(_zone(hero, radius))
			# Cinco golpes en corro y un hueco, que gira con cada turno.
			for i in 5:
				out.append(_zone(hero + Vector2.from_angle(TAU * (i + turn * 2 + 1) / 6.0) * 62.0, radius))
		_:
			out.append(_zone(hero, radius))
	return out


static func _zone(at: Vector2, radius: float) -> Vector3:
	return Vector3(roundf(at.x), roundf(at.y), roundf(radius))
