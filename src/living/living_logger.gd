class_name LivingLogger
extends LivingFoe
## Talador de la Compañía. Es una persona: al perder suelta el hacha y sale corriendo.

const WIND := 0.52
const CHOP := 0.12
const REST := 0.95
var man := LivingCast.new()
var axe := Sprite2D.new()
var aim := Vector2.LEFT
var hit_done := false
var leaving := 0.0
var who := "talador"
var tool := "axe"
var goodbye := "El talador suelta el hacha y corre"


func _ready() -> void:
	home = position
	life = 6
	man.setup(who)
	man.material = ShaderMaterial.new()
	man.material.shader = load("res://src/living/living_beast.gdshader")
	man.material.set_shader_parameter("flicker", 0.0)
	axe.texture = load("res://assets/world/living/%s.png" % tool)
	axe.centered = false
	axe.offset = Vector2(-4, -6)
	add_child(axe)
	add_child(man)
	set_process(false)


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	var hero := world.hero
	var to := hero.position - position
	var before := position
	match state:
		"roam":
			var goal := home + Vector2(cos(phase * 0.5) * 34.0, sin(phase * 0.8) * 12.0)
			if to.length() < 170.0 and hero.state != "talk":
				goal = hero.position
				if clock > 0.5 and to.length() < 40.0 and world.may_attack(self):
					aim = to.normalized()
					world.sound("swing1", 0.6)
					_go("warn")
			velocity = (goal - position).limit_length(1.0) * (58.0 if goal.distance_to(position) > 30.0 else 0.0)
		"warn":
			velocity = Vector2.ZERO
			if clock > WIND * 0.6 and clock - dt <= WIND * 0.6:
				flash = 0.6
			if clock > WIND:
				hit_done = false
				velocity = aim * 210.0
				world.sound("swing3", 0.7)
				world.fx.slash(position - Vector2(0, 18) + aim * 6.0, aim.angle(), 36.0, 2.2, 1, 0.14)
				_go("leap")
		"leap":
			if not hit_done and to.length() < 40.0 and to.normalized().dot(aim) > 0.2:
				hit_done = true
				hero.damage(1, position)
			if clock > CHOP:
				world.shake(2.5)
				world.fx.burst(position + aim * 24.0, [Color("#7d4b35"), Color("#c48a52")], 8, 90, 60)
				_go("rest")
		"rest":
			velocity = velocity.lerp(Vector2.ZERO, dt * 12.0)
			if clock > REST:
				_go("roam")
		"hit":
			velocity = velocity.lerp(Vector2.ZERO, dt * 9.0)
			if clock > 0.3:
				_go("roam")
	position = world.slide(position, velocity * dt)
	_act(position - before, dt)
	queue_redraw()


func _act(step: Vector2, dt: float) -> void:
	man.material.set_shader_parameter("flash", flash)
	var a := aim.angle()
	var clip := "slash"
	var f := 0
	match state:
		"roam":
			man.face = world.hero.position - position if step.length() < 0.1 else step
			man.travel(step, dt)
			clip = man.clip
			f = int(man.region_rect.position.x / 64.0)
			a = -PI / 2.0 + (0.7 if man.side() in [1] else -0.7 if man.side() == 3 else 0.5)
		"warn":
			var k := clampf(clock / (WIND * 0.7), 0.0, 1.0)
			f = 1 + int(k * 1.9)
			a += lerpf(-0.6, -2.5, k)
		"leap":
			f = 3
			a += lerpf(-1.9, 0.9, clampf(clock / CHOP, 0.0, 1.0))
		"rest":
			f = 5 if clock < 0.6 else 4
			a += 1.0
		"hit":
			clip = "hurt"
			f = 1
			a = 0.5
	if state != "roam":
		man.face = aim
		man.pose(clip, f)
	axe.position = (man.hand(clip, f) if LivingCast.pages()[who][clip].has("hands") else Vector2(8, -22)).round()
	axe.rotation = snappedf(a, PI / 16.0)
	axe.scale.y = -1.0 if absf(wrapf(a, -PI, PI)) > PI / 2.0 else 1.0
	axe.show_behind_parent = false
	axe.z_index = -1 if man.side() == 0 else 1


func threat(p: Vector2) -> int:
	var to := p - position
	if to.length() > 44.0 or to.normalized().dot(aim) < 0.2:
		return 0
	return 2 if state == "leap" else 1 if state == "warn" else 0


func strike(power: int, push: Vector2) -> void:
	life -= power
	flash = 1.0
	velocity = push * 0.8
	if state not in ["warn", "leap"] or power > 1:
		_go("hit")
	world.fx.burst(position - Vector2(0, 22), [Color.WHITE, Color("#c48a52")], 7, 110)
	if life <= 0 and not gone:
		gone = true
		world.release(self)


## Deja el hacha en el suelo y corre lejos de Ilan hasta perderse.
func run_away() -> void:
	axe.z_index = 0
	axe.rotation = 0.4
	axe.position = Vector2(12, -2)
	axe.reparent(world.things)
	flash = 0.0
	man.material.set_shader_parameter("flash", 0.0)
	aim = (position - world.hero.position).normalized()
	set_process(true)


func _process(dt: float) -> void:
	leaving += dt
	var before := position
	var next := world.slide(position, aim * 120.0 * dt)
	if next.distance_to(before) < 0.6:
		aim = aim.rotated(0.5)
	position = next
	man.travel(position - before, dt)
	if leaving > 1.1:
		modulate.a = maxf(0.0, 1.0 - (leaving - 1.1) / 0.5)
	if leaving > 1.6:
		queue_free()
