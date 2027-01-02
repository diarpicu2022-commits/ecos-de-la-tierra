class_name LivingMate
extends Node2D
## Un compañero. Camina por donde pisó Ilan y, cuando hay pelea, decide con su red neuronal.

const HANDS := {"bruma": "spear", "coral": "oar", "nix": "wrench", "suri": "hoe"}
const GAP := 9  ## Huellas de distancia entre uno y otro. Cada huella son 4 px.
var world: LivingForest
var cast: LivingCast
var who := ""
var row := 0
var joined := false
var tool := Sprite2D.new()

var at := -1  ## Última huella que pisó.
var speed := 0.0
var last_spot := Vector2.INF
var still := 0.0
var stuck := 0.0

var sub := ""  ## Vacío si no pelea.
var clock := 0.0
var wait := 1.0
var target: Node2D
var power := 1
var side := 1.0
var hopping := Vector2.ZERO
var seen := false  ## Ya reaccionó a este peligro.
var alarm := 0.0
var safe := 0.0
var doubt := 0.0
var sure := 0.0
var idle := 0.0
var hits := 0
var boss_hits := 0
var blanks := 0
var falls := 0
var dodges := 0
var acts := [0, 0, 0, 0]


func setup(in_world: LivingForest, of: LivingCast, place: int) -> LivingMate:
	world = in_world
	cast = of
	who = of.who
	row = place
	tool.texture = load("res://assets/world/living/%s.png" % HANDS[who])
	tool.centered = false
	tool.offset = Vector2(-4, -8)
	tool.visible = false
	z_index = 1
	add_child(tool)
	cast.add_child(self)
	return self


func _draw() -> void:
	# Un signo corto sobre la cabeza: lo vio claro o dudó.
	var a := maxf(doubt, sure)
	if a <= 0.0:
		return
	var p := Vector2(0, -58 - roundf(minf(1.0, (0.7 - a) * 8.0) * 4.0))
	var ink := DesignTokens.EMBER_300 if sure > 0.0 else DesignTokens.ASH_200
	draw_rect(Rect2(p - Vector2(5, 7), Vector2(10, 14)), DesignTokens.TV_INK_0)
	if sure > 0.0:
		draw_rect(Rect2(p + Vector2(-1, -5), Vector2(3, 6)), ink)
		draw_rect(Rect2(p + Vector2(-1, 3), Vector2(3, 2)), ink)
	else:
		draw_rect(Rect2(p + Vector2(-3, -5), Vector2(6, 2)), ink)
		draw_rect(Rect2(p + Vector2(1, -4), Vector2(2, 4)), ink)
		draw_rect(Rect2(p + Vector2(-1, -1), Vector2(2, 2)), ink)
		draw_rect(Rect2(p + Vector2(-1, 3), Vector2(2, 2)), ink)


func tick(dt: float) -> void:
	doubt = maxf(0.0, doubt - dt)
	sure = maxf(0.0, sure - dt)
	safe = maxf(0.0, safe - dt)
	cast.scale = cast.scale.lerp(Vector2.ONE, minf(1.0, dt * 12.0))
	tool.visible = false
	queue_redraw()
	if sub != "" or _look_for_fight():
		if _fight(dt):
			return
		sub = ""
		cast.offset = Vector2(-32, -61)
		at = -1
	_walk(dt)


# --- Seguir a Ilan --------------------------------------------------------------

func _walk(dt: float) -> void:
	var trail := world.trail
	var top := trail.size() - 1
	if top < 0:
		return
	if at < 0 or at > top or cast.position.distance_to(last_spot) > 1.0:
		at = _nearest(trail)
	var goal := maxi(0, top - GAP * (row + 1))
	var on := world.on_ladder(cast.position)
	var before := cast.position
	var off := cast.position.distance_to(trail[at])
	if off > 260.0:
		cast.position = trail[goal]
		at = goal
	elif off > 9.0:
		# Está fuera del camino: vuelve derecho a la huella más cercana.
		var next := world.slide(cast.position, (trail[at] - cast.position).limit_length(118.0 * dt))
		stuck = stuck + dt if next.distance_to(cast.position) < 0.5 else 0.0
		cast.position = cast.position.move_toward(trail[at], 118.0 * dt) if stuck > 0.4 else next
	else:
		# Arranca con tres huellas de ventaja y para al llegar. Así no tiembla entre andar y quedarse.
		var gap := goal - at
		var want := 0.0
		if gap >= 3 or speed > 0.0 and gap > 0:
			want = clampf(46.0 + gap * 13.0, 60.0, 190.0) * (0.62 if on and gap < 12 else 1.0)
		# Si Ilan ya viene hacia acá, lo espera en vez de salirle al encuentro.
		if speed == 0.0 and cast.position.distance_to(world.hero.position) < GAP * 6.2 * (row + 1) and world.sees(cast.position, world.hero.position):
			want = 0.0
		speed = move_toward(speed, want, dt * (520.0 if want > speed else 900.0))
		if want == 0.0:
			speed = 0.0
		var left := speed * dt
		while left > 0.0 and at < goal:
			var d := cast.position.distance_to(trail[at + 1])
			if d <= left:
				cast.position = trail[at + 1]
				at += 1
				left -= d
			else:
				cast.position = cast.position.move_toward(trail[at + 1], left)
				left = 0.0
	last_spot = cast.position
	var step := cast.position - before
	if world.on_ladder(cast.position):
		# Siempre de cara a la escalera. Al bajar, los pasos van al revés, y al parar se queda agarrado.
		cast.beat -= step.y / 7.0
		cast.pose("climb", posmod(int(floorf(cast.beat)), 6))
		still = 0.0
	elif step.length() > 0.2:
		still = 0.0
		if world.cell(cast.position + Vector2(0, 8)) == "F":
			cast.face = Vector2.DOWN
			cast.pose("jump", 2)
		else:
			cast.travel(step, dt)
			var ahead := trail[mini(at + 4, top)] - cast.position
			if off <= 9.0 and ahead.length() > 4.0:
				cast.face = ahead.normalized()
				cast.pose(cast.clip, int(cast.region_rect.position.x / 64.0))
	else:
		still += dt
		if still > 0.5 and cast.position.distance_to(world.hero.position) < 120.0:
			cast.face = world.hero.position - cast.position
		cast.travel(Vector2.ZERO, dt)


func _nearest(trail: Array[Vector2]) -> int:
	var best := trail.size() - 1
	for i in range(trail.size() - 1, -1, -1):
		if trail[i].distance_to(cast.position) < trail[best].distance_to(cast.position) - 0.5 and world.sees(cast.position, trail[i]):
			best = i
	return best


# --- Pelear ---------------------------------------------------------------------

func _pick() -> Node2D:
	var hero := world.hero
	var best: Node2D = null
	var low := INF
	for t: Node2D in world._targets():
		var big := t is LivingBoss
		if not big and (t.position.distance_to(hero.position) > 200.0 or not world.sees(cast.position, t.position)):
			continue
		# En sintonía todos van sobre el que golpea Ilan. Sin ella, cada quien por su lado.
		# Un jefe cerrado no se golpea: primero lo que haya alrededor.
		var cost := (400.0 if big and LivingBand.closed(t) else 0.0) + cast.position.distance_to(t.position) * (1.0 - world.band.sync) + hero.position.distance_to(t.position) * world.band.sync
		if cost < low:
			low = cost
			best = t
	return best


func _look_for_fight() -> bool:
	if world.cinema or world.hero.state == "talk":
		return false
	target = _pick()
	if target == null:
		return false
	idle = 0.0
	_go("hold")
	wait = 0.5 + row * 0.35
	return true


func _go(next: String) -> void:
	sub = next
	clock = 0.0


## Devuelve falso cuando ya no hay con quién pelear.
func _fight(dt: float) -> bool:
	clock += dt
	if sub != "down" and sub != "dodge" and (not is_instance_valid(target) or target not in world._targets() or sub == "hold" and int(clock * 60) % 20 == 0):
		target = _pick()
	if target == null or not is_instance_valid(target) or world.cinema:
		if sub in ["down", "dodge"] and not world.cinema:
			target = null
		else:
			return false
	if target == null and sub not in ["down", "dodge"]:
		return false
	var band := world.band
	var before := cast.position
	var danger := band.threat(cast.position)
	alarm = alarm + dt if danger > 0 else 0.0
	if danger == 0:
		seen = false
	elif sub not in ["dodge", "down"] and safe <= 0.0:
		if danger == 2:
			_fall()
		elif not seen and alarm > lerpf(0.45, 0.06, band.sync):
			seen = true
			if randf() < lerpf(0.0, 1.2, band.sync):
				_dodge()
	match sub:
		"hold":
			wait -= dt
			_step(_spot(false), 118.0, dt)
			if wait <= 0.0:
				_think()
		"go":
			var spot := _spot(true)
			_step(spot, 165.0, dt)
			var near := cast.position.distance_to(spot) < 10.0
			if LivingBand.closed(target) and world.dice.randf() < band.sync * 0.25:
				wait = 0.2
				_go("hold")
			elif near or clock > 1.0:
				if near or cast.position.distance_to(target.position) < 44.0:
					_go("swing")
				else:
					wait = 0.4
					_go("hold")
		"swing":
			var wind := 0.4 if power == 2 else 0.16
			if target is LivingBoss and world.covers(cast.position):
				_step(cast.position, 190.0, dt)  # El jefe se movió: golpea mientras se aparta.
			if clock < wind and LivingBand.closed(target) and world.dice.randf() < band.sync * 0.25:
				wait = 0.3
				_go("hold")  # Se cerró antes del golpe: lo guarda para la próxima.
			elif clock > wind and clock - dt <= wind:
				_hit()
			if clock > wind + (0.42 if power == 2 else 0.3):
				wait = lerpf(3.2, 1.5, band.sync) * randf_range(0.85, 1.15)
				_go("hold")
		"back":
			_step(cast.position + (cast.position - target.position).normalized() * 30.0, 130.0, dt)
			if clock > 0.4:
				wait = 0.5
				_go("hold")
		"dodge":
			cast.position = world.slide(cast.position, hopping * 250.0 * dt)
			if clock > 0.3:
				wait = minf(wait, lerpf(1.4, 0.3, band.sync))
				_go("hold")
		"down":
			if clock < 0.2:
				cast.position = world.slide(cast.position, hopping * 150.0 * dt)
			elif clock < 0.9 and target is LivingBoss and world.covers(cast.position):
				_step(cast.position, 120.0, dt)
			if clock > (1.2 if world.gifts.get("dawn", false) else 2.2):
				safe = 1.2
				wait = 0.8
				_go("hold")
	last_spot = cast.position
	_show(cast.position - before, dt)
	return true


## Con el jefe se reparten los lados, y de frente queda libre la pelea. Con los demás se rodea.
func _spot(close: bool) -> Vector2:
	var t := target.position
	if target is LivingBoss:
		var room := world.arena.grow(-14)
		var room_at := func(s: float) -> bool: return room.has_point(t + Vector2(s * (world.cover.x + 14.0), 20))
		var own := signf(cast.position.x - t.x) if absf(cast.position.x - t.x) > 20.0 else side
		side = own
		# Van por parejas, uno a cada lado, si hay cómo pasar por detrás del jefe.
		if row % 2 == 1 and world.mates[row - 1].side == own and room_at.call(-own) and t.y - 40.0 > world.arena.position.y:
			side = -own
		if not room_at.call(side) and room_at.call(-side):
			side = -side
		var y: float = [28.0, 44.0, -24.0, 4.0][row]
		var spot := t + Vector2(side * ((world.cover.x + 10.0) if close else world.cover.y), y)
		spot = spot.clamp(world.arena.position + Vector2(16, 40), world.arena.end - Vector2(16, 12))
		if absf(spot.x - t.x) < world.cover.x + 4.0:
			spot.y = maxf(world.arena.position.y + 16.0, t.y - 24.0)  # No cabe al lado: pasa por detrás.
		return spot
	# Lo rodean: Ilan de un lado y ellos en los otros tres.
	var way := (world.hero.position - t).normalized().rotated([2.1, -2.1, PI, 1.2][row])
	if way == Vector2.ZERO or not world.open_at(t + way * 30.0) or world.cell(t + way * 66.0) in "FWX":
		way = (cast.position - t).normalized() if cast.position != t else Vector2.RIGHT
	if not close:
		way = way.rotated(sin(world.clock * 0.7 + row * 2.0) * 0.12)
	return t + way * (28.0 if close else 66.0 + row * 8.0)


func _step(goal: Vector2, fast: float, dt: float) -> void:
	var ring := world.arena.grow(-8)
	if target is LivingBoss and not ring.has_point(cast.position):
		# Venía atrás cuando empezó la pelea: entra derecho al claro.
		cast.position = cast.position.move_toward(cast.position.clamp(ring.position, ring.end - Vector2.ONE), 118.0 * dt)
		return
	var d := goal - cast.position
	if target is LivingBoss:
		var t := target.position
		var rel := cast.position - t
		var out := signf(rel.x) if rel.x != 0.0 else side
		if absf(rel.x) < world.cover.x * 0.5:
			out = side
		var behind := t.y - 48.0
		if world.covers(cast.position):
			# Quedó delante: sale por el lado más cercano, o por detrás si ahí no cabe.
			fast = 190.0
			if world.arena.grow(-10).has_point(Vector2(t.x + out * (world.cover.x + 4.0), cast.position.y)) and world.open_at(cast.position + Vector2(out * 8.0, 0)):
				d = Vector2(out * 60.0, 0)
			else:  # Arrinconado: por detrás si hay campo y si no, cruza rápido por delante.
				d = Vector2(0, -60) if behind > world.arena.position.y + 6.0 else Vector2(-out * 60.0, 0)
		elif signf(goal.x - t.x) != out and absf(rel.x) > 8.0 and rel.y > -30.0 and behind > world.arena.position.y + 6.0:
			d = Vector2(t.x + out * (world.cover.x + 8.0), behind) - cast.position  # Cruza por detrás, nunca por delante.
			if absf(d.y) < 10.0:
				d = Vector2(-out * 60.0, 0)
		elif rel.y <= -20.0 and absf(rel.x) < world.cover.x:
			d = Vector2(goal.x, minf(cast.position.y, behind)) - cast.position
	elif not target is LivingBoss:
		for m in world.mates:
			var o: Vector2 = cast.position - m.cast.position
			if m != self and m.joined and o.length() < 22.0:
				d += o.normalized() * 30.0
	if d.length() > 7.0:
		cast.position = world.slide(cast.position, d.limit_length(minf(fast, d.length() * 6.0) * dt))


func _think() -> void:
	var band := world.band
	var x := band.features(cast.position, target, 1.0)
	var pick := band.mind(who).choose(x, PartyMind.Order.FOLLOW, band.sync, [true, true, true, true], world.dice)
	acts[pick.choice] += 1
	if pick.doubted:
		doubt = 0.7
	match int(pick.choice):
		LivingBand.Act.QUICK, LivingBand.Act.HEAVY:
			power = 2 if pick.choice == LivingBand.Act.HEAVY else 1
			if not pick.doubted and LivingBand.open(target):
				sure = 0.7
			_go("go")
		LivingBand.Act.AWAY:
			_go("back")
		_:
			wait = lerpf(0.9, 0.3, band.sync)


## Cuando el rival se abre y hay sintonía, no esperan su turno.
func cue() -> void:
	if sub == "hold" and world.band.sync > 0.6:
		wait = minf(wait, 0.1 + row * 0.16)


func _hit() -> void:
	var to := target.position - cast.position
	var reach := 44.0 + ((world.cover.x + 6.0) if target is LivingBoss else 0.0)
	world.sound("swing%d" % (3 if power == 2 else 1), 1.1 - row * 0.08, -12.0)
	world.fx.slash(cast.position + Vector2(0, -18) + to.normalized() * 5.0, to.angle(), 34.0, 2.2, 1, 0.14)
	if to.length() > reach or LivingBand.closed(target):
		blanks += 1
		if to.length() <= reach:
			world.sound("hit1", 0.5, -14.0)
			world.fx.burst(cast.position + to.normalized() * 34.0 - Vector2(0, 18), [Color("#cfced8")], 4, 70)
		return
	hits += 1
	boss_hits += int(target is LivingBoss)
	world.friend = true
	target.strike(power, to.normalized() * 120.0)
	world.friend = false
	world.sound("hit1", 1.15, -8.0)


func _dodge() -> void:
	dodges += 1
	var from := target.position if target else world.hero.position
	hopping = (cast.position - from).normalized()
	if hopping == Vector2.ZERO:
		hopping = Vector2(side, 0)
	# Salta hacia donde no va a caer el golpe. Sin sintonía salta para atrás y a lo que salga.
	if randf() < world.band.sync:
		for turn: float in [0.0, PI / 2, -PI / 2, PI / 4, -PI / 4, PI]:
			var to := cast.position + hopping.rotated(turn) * 66.0
			if world.band.threat(to) == 0 and world.open_at(to) and not (target is LivingBoss and world.covers(to)):
				hopping = hopping.rotated(turn)
				break
	safe = 0.7
	cast.scale = Vector2(1.2, 0.82)
	_go("dodge")


func _fall() -> void:
	falls += 1
	var from := target.position if target else world.hero.position
	hopping = (cast.position - from).normalized()
	world.sound("hurt", 1.3, -10.0)
	world.fx.burst(cast.position - Vector2(0, 20), [DesignTokens.EMBER_500, Color.WHITE], 8, 110)
	_go("down")


func _show(step: Vector2, dt: float) -> void:
	var look := (target.position - cast.position) if target and is_instance_valid(target) else cast.face
	match sub:
		"swing":
			var wind := 0.4 if power == 2 else 0.16
			cast.face = look
			var f := 1 if clock < wind else 3 if clock < wind + 0.1 else 5
			cast.pose("slash", f)
			tool.visible = true
			tool.position = (cast.hand("slash", f)).round()
			var a := look.angle() + (lerpf(-0.6, -2.0, minf(1.0, clock / wind)) if clock < wind else lerpf(-1.4, 0.9, minf(1.0, (clock - wind) / 0.1)))
			tool.rotation = snappedf(a, PI / 16.0)
			tool.z_index = -2 if cast.side() == 0 else 0
		"dodge":
			cast.face = -hopping
			cast.pose("jump", clampi(1 + int(clock / 0.08), 1, 4))
		"down":
			if clock < 1.6:
				cast.pose("hurt", mini(5, int(clock / 0.07)))
			else:
				cast.pose("sit", 0)
		_:
			if world.on_ladder(cast.position):
				cast.beat -= step.y / 7.0
				cast.pose("climb", posmod(int(floorf(cast.beat)), 6))
			elif step.length() > 0.35:
				idle = 0.0
				cast.travel(step, dt)
				if sub in ["hold", "back"]:
					# Se acomoda sin darle la espalda al rival.
					cast.face = look
					cast.pose(cast.clip, int(cast.region_rect.position.x / 64.0))
			else:
				idle += dt
				cast.face = look
				cast.pose("combat_idle", int(idle * 2.2) % 2)
