class_name Story
extends RefCounted

## La historia entera en un solo sitio: el orden de las regiones, quién se une
## en cada una, qué toca hacer ahora y cómo acaba lo de Rasgo.
##
## No guarda nada: todo sale de las banderas de `GameState`, que son las que se
## escriben en la partida (`SaveGame`).
##
## Banderas: `visited_<zona>`, `puzzle_<zona>` (se aprendió la contramedida),
## `purified_<zona>`, `act_<zona>` (true, a favor de su gente; false, no) y
## `rasgo_left_company`.

const REGIONS := ["ashen_forest", "tar_basin", "broken_coast", "withered_plain", "waning_peak"]
const CRYPT := "greed_crypt"
const HOME := "valdehoja"

const NAMES := {"valdehoja": "Valdehoja", "ashen_forest": "Bosque de las Cenizas",
	"tar_basin": "Cuenca de Alquitrán", "broken_coast": "Costa Quebrada",
	"withered_plain": "Llanura Marchita", "waning_peak": "Cumbre Menguante",
	"greed_crypt": "Cripta de la Avaricia"}

## Quien se une al llegar a cada región: su habilidad es la que hace falta allí.
const JOINS := {"ashen_forest": "bruma", "tar_basin": "coral", "broken_coast": "nix",
	"withered_plain": "suri"}

const ECO := {"ashen_forest": Enums.EcoType.FIRE, "tar_basin": Enums.EcoType.OIL,
	"broken_coast": Enums.EcoType.PLASTIC, "withered_plain": Enums.EcoType.MONOCULTURE,
	"waning_peak": Enums.EcoType.THAW}

## Lo que vuelve a cada región, para la pestaña Ecos del cuaderno.
const RETURNED := {
	"ashen_forest": "Vuelven los robles y el pájaro carpintero. La Llama es ahora un árbol guardián.",
	"tar_basin": "El agua corre limpia y vuelven las garzas. El Devorador guarda la marisma.",
	"broken_coast": "Las tortugas vuelven a la arena. El Gólem lleva corales en vez de basura.",
	"withered_plain": "Hay maíz, fríjol y calabaza juntos. El Espectro cuida las semillas.",
	"waning_peak": "La nieve aguanta y el frailejón guarda agua. El Coloso sostiene el glaciar.",
	"greed_crypt": "El oro volvió a ser piedra y raíz. La Sombra dejó de crecer.",
	"valdehoja": "El río baja claro y las terrazas tienen flor.",
}

## Umbrales de la memoria de Rasgo, sobre cinco actos.
const ALLY_FROM := 4
const RETREAT_FROM := 2

enum Ending { ENEMY, RETREAT, ALLY }


## Compañeros que ya viajan, en el orden en que se unen.
static func party_keys(state: Node) -> Array[String]:
	var out: Array[String] = ["ilan"]
	for zone in REGIONS:
		if JOINS.has(zone) and state.flag("visited_" + zone):
			out.append(JOINS[zone])
	return out


## Los tipos de contramedida que el grupo ya sabe aplicar.
static func knowledge(state: Node) -> Array[int]:
	var out: Array[int] = []
	for zone in REGIONS:
		if state.flag("puzzle_" + zone):
			out.append(ECO[zone])
	return out


static func healed_count(state: Node) -> int:
	return REGIONS.filter(func(z): return state.is_zone_purified(z)).size()


static func all_regions_healed(state: Node) -> bool:
	return healed_count(state) == REGIONS.size()


## La región en la que está la historia: la primera sin purificar, o la Cripta.
static func current_region(state: Node) -> String:
	for zone in REGIONS:
		if not state.is_zone_purified(zone):
			return zone
	return CRYPT


## Lo siguiente que hay que hacer, en una frase. Lo enseña el cuaderno.
static func objective(state: Node) -> String:
	if state.is_zone_purified(CRYPT):
		return "Solmira respira. Recorre lo que devolviste."
	if not state.flag("heard_yara_inicio") and not state.flag("visited_ashen_forest"):
		return "Habla con Yara en su jardín, al este del río."
	var zone := current_region(state)
	var place: String = NAMES[zone]
	if not state.flag("visited_" + zone):
		return "Viaja hasta %s." % _with_article(zone, place)
	if zone == CRYPT:
		return "Baja a la bóveda y combina las cinco habilidades eco contra la Sombra."
	if not state.flag("puzzle_" + zone):
		return {
			"ashen_forest": "Aprende la línea cortafuegos: salva el nido, al norte del camino.",
			"tar_basin": "Aprende a contener el crudo: cierra el canal del oeste con las barreras.",
			"broken_coast": "Aprende a separar: lleva cada fardo a su contenedor, al noroeste.",
			"withered_plain": "Aprende a rotar: siembra las parcelas junto a la entrada.",
			"waning_peak": "Aprende a tapar la roca oscura: despliega los mantos junto a la entrada.",
		}[zone]
	return "Busca al monstruo de %s y ataja su causa." % _with_article(zone, place)


static func _with_article(zone: String, place: String) -> String:
	return ("el " if zone == "ashen_forest" else "la ") + place


## Actos a favor de la gente de Rasgo.
static func rasgo_memory(state: Node) -> int:
	return REGIONS.filter(func(z): return state.flag("act_" + z) == true).size()


static func rasgo_ending(state: Node) -> Ending:
	var n := rasgo_memory(state)
	if n >= ALLY_FROM:
		return Ending.ALLY
	return Ending.RETREAT if n >= RETREAT_FROM else Ending.ENEMY


static func ending_key(state: Node) -> String:
	return ["enemigo", "retirada", "aliado"][rasgo_ending(state)]


## ¿Se cumple una lista de condiciones? «bandera» pide que esté; «!bandera», que
## no; «=clave» que el final de Rasgo sea ese.
static func meets(conditions: Array, state: Node) -> bool:
	for c: String in conditions:
		if c.begins_with("="):
			if ending_key(state) != c.substr(1):
				return false
		elif c.begins_with("?"):
			# «?act_x»: la decisión ya está tomada, en un sentido o en otro.
			if not state.flags.has(c.substr(1)):
				return false
		elif c.begins_with("!?"):
			if state.flags.has(c.substr(2)):
				return false
		elif c.begins_with("!"):
			if state.flag(c.substr(1)):
				return false
		elif not state.flag(c):
			return false
	return true
