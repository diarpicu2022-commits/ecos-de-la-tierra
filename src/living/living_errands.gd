class_name LivingErrands
extends RefCounted
## Encargos, semillas y dones de Valdehoja. Todo sale de la partida guardada:
## el pueblo guarda en sus `bits` qué se pidió, qué se entregó y qué se ganó, y cada región qué se halló en ella.

const FOUND := 256          ## Bit de una región: ya se halló lo que piden de ahí.
const SEED := 512           ## Bits de una región: 512, 1024, 2048 y 4096, una semilla cada uno.
const SEEDS := 4
const ASKED := 1            ## Bits del pueblo, del 0 al 4: encargo aceptado.
const GIVEN := 32           ## Del 5 al 9: encargo entregado.
const CANAL := 1 << 10
const BELLS := 1 << 11
const CEIBA := 1 << 12
const TRIAL := 1 << 13      ## 13, 14 y 15: las tres pruebas de la cancha.
const BEDS := 1 << 16       ## 16 a 19: premio por cada cinco semillas.
const GROWN := 20           ## Tres bits: hasta dónde ha reverdecido el pueblo.
const MEND := 1 << 23       ## 23 a 26: la charla larga con cada compañero.

## Tierra, quien lo pide, qué busca, cómo se deja encontrar y qué entrega a cambio.
const LIST := [
	{"land": "forest", "who": "tito", "art": "kite", "way": "chase", "name": "La cometa de Tito", "say": "La cometa roja anda suelta por aquí", "got": "La cometa de Tito", "gift": "Un corazón más"},
	{"land": "basin", "who": "aurelio", "art": "cowbell", "way": "listen", "name": "El cencerro de Aurelio", "say": "Suena un cencerro. Sigue el sonido", "got": "El cencerro de Aurelio", "gift": "Paso de cabra. Esquivas más seguido"},
	{"land": "coast", "who": "pescadora", "art": "conch", "way": "chase", "name": "La caracola de las hermanas", "say": "Un cangrejo se mudó a esa caracola", "got": "La caracola de Amparo", "gift": "Remolino ancho. El giro llega más lejos"},
	{"land": "plain", "who": "rosa", "art": "cob", "way": "pick", "name": "La mazorca de colores", "say": "Cuatro matas secas. Una se mueve contra el viento", "got": "Una mazorca criolla", "gift": "Pan de Rosa. Una vez por región te levanta"},
	{"land": "peak", "who": "julian", "art": "flute", "way": "listen", "name": "La flauta de Julián", "say": "El viento silba en algo hueco. Sigue el sonido", "got": "La flauta de Julián", "gift": "Canción de los cinco. El grupo empieza más unido"}]
const NAMES := {"forest": "Bosque de las Cenizas", "basin": "Cuenca de Alquitrán", "coast": "Costa Quebrada", "plain": "Llanura Marchita", "peak": "Cumbre Menguante", "crypt": "Cripta de la Avaricia"}


static func village() -> int:
	return LivingSave.region("village").bits


static func healed() -> int:
	return LivingSave.REGIONS.filter(func(n: String) -> bool: return n != "village" and LivingSave.region(n).mark == 7).size()


static func seeds() -> int:
	var many := 0
	for land: String in LivingSave.LANDS:
		var b: int = LivingSave.region(land).bits
		for i in SEEDS:
			many += int(b & (SEED << i) != 0)
	return many


## Lo que Ilan ya sabe hacer gracias al pueblo.
static func gifts() -> Dictionary:
	var b := village()
	return {"goat": b & (GIVEN << 1) != 0, "conch": b & (GIVEN << 2) != 0, "bread": b & (GIVEN << 3) != 0, "song": b & (GIVEN << 4) != 0,
		"water": b & CANAL != 0, "dawn": b & BELLS != 0, "edge": b & (TRIAL << 2) != 0, "bark": b & (BEDS << 1) != 0}


## La página de encargos de la pausa.
static func page() -> PackedStringArray:
	var out: PackedStringArray = []
	var b := village()
	var n := healed()
	out.append("Regiones sanas %d de 6   Semillas antiguas %d de 20" % [n, seeds()])
	out.append("")
	var next := ""
	for name: String in LivingSave.REGIONS:
		if name != "village" and LivingSave.region(name).mark < 7:
			next = name
			break
	out.append("▶ Sanar la región que sigue, %s" % NAMES[next] if next != "" else "✓ Las seis regiones respiran")
	for i in LIST.size():
		var e: Dictionary = LIST[i]
		if b & (GIVEN << i):
			out.append("✓ %s" % e.name)
		elif b & (ASKED << i):
			out.append("▶ %s   %s" % [e.name, "La tienes, llévala al pueblo" if LivingSave.region(e.land).bits & FOUND else NAMES[e.land]])
	for q: Array in [[CANAL, "La acequia de las terrazas", n >= 1], [BELLS, "Las cuatro campanas", n >= 2], [CEIBA, "La noche de la ceiba", n >= 3]]:
		if b & q[0]:
			out.append("✓ %s" % q[1])
		elif q[2]:
			out.append("▶ %s   Valdehoja" % q[1])
	for i in 3:
		if b & (TRIAL << i):
			out.append("✓ Prueba %d de la cancha" % (i + 1))
		elif n >= [1, 3, 5][i]:
			out.append("▶ Prueba %d de la cancha   Valdehoja, al otro lado del río" % (i + 1))
			break
	out.append("")
	out.append("Cada región guarda cuatro semillas. Brillan entre las matas")
	return out
