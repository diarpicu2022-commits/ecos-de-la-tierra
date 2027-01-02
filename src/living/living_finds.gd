class_name LivingFinds
extends Node2D
## Lo que se halla explorando una región: cuatro semillas antiguas y lo que pidió alguien de Valdehoja.
## Los sitios salen de `data/world/living_finds.json`, medidos para que siempre se pueda llegar.

const HOPS := 3
var world: LivingForest
var spots: Dictionary = {}
var errand := {}
var number := -1
var here := Vector2.ZERO
var goal := Vector2.ZERO
var hop := 0
var fly := 1.0
var from := Vector2.ZERO
var clock := 0.0
var beat := 0.0
var told := false
var right := 0
var tried: Array[int] = []
var art := {}
var asked := -1  ## Se lee de la partida una sola vez. La prueba lo fuerza.


func setup() -> void:
	var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/living_finds.json"))
	spots = book.get(world.region, {})
	if spots.is_empty():
		return
	for i in LivingErrands.LIST.size():
		if LivingErrands.LIST[i].land == world.region:
			errand = LivingErrands.LIST[i]
			number = i
	art = {"pouch": load("res://assets/world/living/find_pouch.png"), "item": load("res://assets/world/living/find_%s.png" % errand.art)}
	here = _spot(0)
	right = world.region.length() % 4


func _spot(i: int) -> Vector2:
	return Vector2(spots.item[i][0], spots.item[i][1])


func tick(dt: float) -> void:
	if spots.is_empty():
		return
	clock += dt
	if asked < 0 and world.mark >= 1:
		asked = int(LivingErrands.village() & (LivingErrands.ASKED << number) != 0)
	var hero := world.hero.position
	visible = not world.cave.inside(hero)
	queue_redraw()
	if world.cinema or not visible or hero_busy():
		return
	for i in LivingErrands.SEEDS:
		var p := Vector2(spots.seeds[i][0], spots.seeds[i][1])
		if world.bits & (LivingErrands.SEED << i) == 0 and p.distance_to(hero) < 20.0:
			world.bits |= LivingErrands.SEED << i
			world._save()
			world.sound("heart", 1.3, -6.0)
			world.fx.ring(p, 30, DesignTokens.EMBER_300)
			world.fx.burst(p - Vector2(0, 8), [DesignTokens.EMBER_300, Color.WHITE], 14, 90, 80)
			var many := range(4).filter(func(k: int) -> bool: return world.bits & (LivingErrands.SEED << k) != 0).size()
			world.hud.say("Semilla antigua, %d de 4 en esta región. Yara sabe dónde sembrarla" % many, 4.0)
	if asked <= 0 or world.bits & LivingErrands.FOUND:
		return
	match errand.way:
		"chase":
			_chase(dt, hero)
		"listen":
			_listen(dt, hero)
		"pick":
			_pick(hero)


func hero_busy() -> bool:
	return world.stage in ["boss", "title", "intro", "rasgo"]


func _tell(d: float) -> void:
	if not told and d < 190.0:
		told = true
		world.hud.say(errand.say, 5.0)


## Se deja ver, y al acercarse se va al sitio siguiente. A la cuarta se cansa.
func _chase(dt: float, hero: Vector2) -> void:
	if fly < 1.0:
		fly = minf(1.0, fly + dt / 0.9)
		here = from.lerp(goal, smoothstep(0.0, 1.0, fly))
		return
	_tell(here.distance_to(hero))
	if here.distance_to(hero) < (52.0 if hop < HOPS else 20.0):
		if hop < HOPS:
			hop += 1
			from = here
			goal = _spot(hop)
			fly = 0.0
			world.sound("bird" if errand.art == "kite" else "dash", 1.6, -12.0)
			world.hud.say(["", "¡Se fue!", "¡Otra vez!", "Ya casi. Se está cansando"][hop], 2.0)
		else:
			_got()


## No se ve. Llama cada tanto, y el anillo sale más grande y más agudo entre más cerca.
func _listen(dt: float, hero: Vector2) -> void:
	var d := here.distance_to(hero)
	if d > 420.0:
		return
	_tell(d)
	beat -= dt
	if beat <= 0.0:
		var near := 1.0 - d / 420.0
		beat = lerpf(1.7, 0.45, near)
		world.sound("heart" if errand.art == "cowbell" else "charge", lerpf(0.6, 1.5, near), lerpf(-20.0, -6.0, near))
		var way := (here - hero).normalized()
		for i in 5:
			world.fx.drift(hero - Vector2(0, 20) + way.rotated((i - 2) * 0.12) * (24.0 + i % 2 * 4.0), DesignTokens.AQUA_300, way * 40.0, 0.5, 2, 0.0)
	if d < 18.0:
		_got()


## Cuatro matas iguales. Una se mueve al revés.
func _pick(hero: Vector2) -> void:
	for i in 4:
		var p := _spot(i)
		_tell(p.distance_to(hero))
		if i in tried or p.distance_to(hero) > 20.0:
			continue
		tried.append(i)
		if i == right:
			here = p
			_got()
		else:
			world.fx.burst(p - Vector2(0, 14), [Color("#c8a468"), Color("#6e5038")], 16, 90, 90)
			world.sound("cut", 0.8, -8.0)
			world.hud.say("Paja, nada más. Mira cuál se mueve distinto", 2.5)


func _got() -> void:
	world.bits |= LivingErrands.FOUND
	world._save()
	world.sound("heal", 1.3, -6.0)
	world.fx.ring(here, 44, DesignTokens.EMBER_300)
	world.fx.burst(here - Vector2(0, 12), [DesignTokens.EMBER_300, Color.WHITE], 24, 120, 90, 2)
	world.hud.announce(errand.got, "Alguien la espera en Valdehoja")


func _draw() -> void:
	if spots.is_empty() or world.stage == "title":
		return
	for i in LivingErrands.SEEDS:
		if world.bits & (LivingErrands.SEED << i):
			continue
		var p := Vector2(spots.seeds[i][0], spots.seeds[i][1])
		draw_set_transform(p, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 8.0, Color(0.07, 0.05, 0.16, 0.4))
		draw_set_transform(Vector2.ZERO)
		draw_texture(art.pouch, (p - Vector2(14, 24 + sin(clock * 2.6 + i) * 2.0)).round())
		var k := fmod(clock * 0.7 + i * 0.3, 1.0)
		if k < 0.35:  # Un destello cada tanto, para que se note entre las matas.
			var r := sin(k / 0.35 * PI) * 7.0
			var c := (p + Vector2(5, -20)).round()
			draw_rect(Rect2(c - Vector2(r, 0.5), Vector2(r * 2, 1)), Color.WHITE)
			draw_rect(Rect2(c - Vector2(0.5, r), Vector2(1, r * 2)), Color.WHITE)
	if asked <= 0 or world.bits & LivingErrands.FOUND or errand.is_empty():
		return
	if errand.way == "chase":
		var up := sin(fly * PI) * (60.0 if errand.art == "kite" else 8.0) if fly < 1.0 else 0.0
		draw_set_transform(here, 0.0, Vector2(1, 0.45))
		draw_circle(Vector2.ZERO, 9.0, Color(0.07, 0.05, 0.16, 0.4))
		draw_set_transform(Vector2.ZERO)
		draw_texture(art.item, (here - Vector2(14, 24 + up + absf(sin(clock * 4.0)) * 3.0)).round())
		if errand.art == "conch":
			for s: float in [-1.0, 1.0]:
				draw_line(here + Vector2(s * 5, -4), here + Vector2(s * (9 + sin(clock * 9.0) * 2.0), 0), Color("#cf4038"), 2.0)
	elif errand.way == "pick":
		for i in 4:
			if i in tried:
				continue
			var p := _spot(i)
			var sway := sin(clock * 2.0) * 4.0 * (-1.0 if i == right else 1.0)
			for k in 3:
				var b := p + Vector2((k - 1) * 6, 0)
				draw_line(b, b + Vector2(sway * 0.4, -16), Color("#2c1a1a"), 4.0)
				draw_line(b, b + Vector2(sway * 0.4, -16), Color("#a07c50"), 2.0)
				draw_line(b + Vector2(sway * 0.4, -16), b + Vector2(sway, -30 + k % 2 * 4), Color("#c8a468"), 2.0)
				draw_line(b + Vector2(sway * 0.2, -10), b + Vector2(sway * 0.5 + (k - 1) * 7 + 4, -14), Color("#8a6a40"), 2.0)
