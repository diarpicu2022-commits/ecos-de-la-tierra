class_name LivingBand
extends RefCounted
## La sintonía del grupo en la pelea en vivo. Usa la misma red del combate por turnos (PartyMind):
## cada compañero tiene la suya y aprende de cada decisión de Ilan. La sintonía mide qué tan bien
## pelea quien juega y decide cuánto aciertan, esquivan y coordinan los demás.

enum Act { QUICK, HEAVY, AWAY, WAIT }
const INIT := "res://data/balance/living_init.json"
const FLOOR := 0.1
const UP := 0.09
const DOWN := 0.07

var world: LivingForest
var sync := DesignTokens.SYNC_START
var minds := {}
var told := false
var last := Act.WAIT
var quiet := 0.0  ## Segundos cerca del rival sin hacer nada.
var good := 0
var wrong := 0
var show := 0.0  ## Lo que falta para que el medidor se apague.
var pulse := 0.0


func mind(who: String) -> PartyMind:
	if not minds.has(who):
		var m := PartyMind.new(hash(who))
		m.load_dict((JSON.parse_string(FileAccess.get_file_as_string(INIT)).weights as Dictionary).duplicate(true))
		minds[who] = m
	return minds[who]


func fighting() -> bool:
	return not world.cinema and world.near_foe(190.0)


func tick(dt: float) -> void:
	show = maxf(0.0, show - dt)
	pulse = maxf(0.0, pulse - dt * 3.0)
	if not fighting() or world.mates.is_empty():
		quiet = 0.0
		return
	show = 3.0
	if not told and world.mates.any(func(m: LivingMate) -> bool: return m.joined):
		told = true
		world.hud.say("Tu grupo pelea como tú. Esquiva y golpea a tiempo y ellos también lo harán", 7.0)
	quiet += dt
	if quiet > 0.9:
		quiet = 0.0
		learn(Act.WAIT)


## El blanco más cercano a un punto.
func target(from: Vector2) -> Node2D:
	var best: Node2D = null
	for t: Node2D in world._targets():
		if best == null or t.position.distance_to(from) < best.position.distance_to(from):
			best = t
	return best


static func warns(t: Node2D) -> bool:
	if t is LivingBoss:
		return t.state in ["raise", "jump", "brace", "rush", "inhale", "bite", "dive", "under", "gather", "shut", "roll"]
	return (t as LivingFoe).state in ["warn", "leap"]


static func open(t: Node2D) -> bool:
	return t.tired if t is LivingBoss else (t as LivingFoe).state in ["rest", "hit"]


static func closed(t: Node2D) -> bool:
	return t is LivingBoss and (t as LivingBoss).shut_in()


## 0 nada, 1 se ve venir, 2 está pegando ahora.
func threat(p: Vector2) -> int:
	var worst := 0
	for t: Node2D in world._targets():
		worst = maxi(worst, t.threat(p))
	return worst


## Las 12 entradas de la red, todas entre 0 y 1.
func features(from: Vector2, t: Node2D, health: float) -> PackedFloat32Array:
	var full: float = t.full if t is LivingBoss else 6.0
	return PackedFloat32Array([
		clampf(from.distance_to(t.position) / 200.0, 0.0, 1.0), float(warns(t)), float(open(t)), float(closed(t)),
		clampf(t.life / full, 0.0, 1.0), health, float(threat(from) > 0), clampf(world.foes.size() / 6.0, 0.0, 1.0),
		float(t is LivingBoss), float(t is LivingBoss and t.state in ["home", "feed"]),
		float(last in [Act.QUICK, Act.HEAVY]), float(last == Act.AWAY)])


## Ilan decidió algo: todos lo aprenden.
func learn(act: int) -> void:
	quiet = 0.0
	if not fighting():
		return
	var hero := world.hero
	var x := features(hero.position, target(hero.position), float(hero.hearts) / hero.max_hearts)
	for m in world.mates:
		if m.joined:
			for i in 2:
				mind(m.who).train(x, act)
	if act == Act.AWAY and (threat(hero.position) > 0 or world.shots.any(func(s: Dictionary) -> bool: return not s.mine and s.p.distance_to(hero.position) < 60.0)):
		judge(1.6)
	last = act


## Sube con lo bien hecho y baja con lo mal hecho.
func judge(verdict: float) -> void:
	if verdict > 0.0:
		good += 1
		sync += UP * verdict * (1.0 - sync)
	else:
		wrong += 1
		sync = maxf(FLOOR, sync + DOWN * verdict * sync)
	pulse = 1.0


func to_dict() -> Dictionary:
	var out := {}
	for who: String in minds:
		out[who] = minds[who].to_dict()
	return {"sync": sync, "told": told, "minds": out}


## Lee lo guardado. Lo que no tenga la forma correcta se ignora y se empieza de nuevo.
static func from_dict(d: Variant) -> LivingBand:
	var b := LivingBand.new()
	if not d is Dictionary or not d.get("sync") is float or not is_finite(d.sync):
		return b
	b.sync = clampf(d.sync, FLOOR, 1.0)
	b.told = d.get("told") is bool and d.told
	if d.get("minds") is Dictionary:
		for who: Variant in d.minds:
			var w: Variant = d.minds[who]
			if who in LivingMate.HANDS and w is Dictionary and _grid(w.get("w1"), DesignTokens.PARTY_HIDDEN, DesignTokens.PARTY_INPUTS) \
					and _row(w.get("b1"), DesignTokens.PARTY_HIDDEN) and _grid(w.get("w2"), DesignTokens.PARTY_OUTPUTS, DesignTokens.PARTY_HIDDEN) and _row(w.get("b2"), DesignTokens.PARTY_OUTPUTS):
				b.mind(who).load_dict(w.duplicate(true))
	return b


static func _row(v: Variant, many: int) -> bool:
	return v is Array and v.size() == many and v.all(func(n: Variant) -> bool: return n is float and is_finite(n) and absf(n) < 1000.0)


static func _grid(v: Variant, rows: int, many: int) -> bool:
	return v is Array and v.size() == rows and v.all(func(r: Variant) -> bool: return _row(r, many))
