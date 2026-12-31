class_name LivingFoe
extends Node2D
## Brasas del Bosque: tocones que saltan y piñas que abren las escamas y escupen semillas.

const ART := {"leaper": "stump_foe", "spitter": "cone_foe", "frog": "tar_frog", "drum": "drum_foe", "crab": "crab_foe", "bag": "bag_foe", "worm": "worm_foe", "sack": "sack_foe", "echo": "echo_foe", "ember": "ember_foe", "frost": "frost_foe"}
const REACH := {"leaper": 92.0, "spitter": 160.0, "frog": 92.0, "drum": 150.0, "crab": 96.0, "bag": 160.0, "worm": 96.0, "sack": 150.0, "echo": 100.0, "ember": 150.0, "frost": 100.0}
const JUMPS := ["leaper", "frog", "crab", "worm", "echo", "frost"]
var world: LivingForest
var kind := "leaper"
var sprite := Sprite2D.new()
var glow := PointLight2D.new()
var life := 3
var state := "roam"
var clock := 0.0
var velocity := Vector2.ZERO
var target := Vector2.ZERO
var home := Vector2.ZERO
var lift := 0.0
var flash := 0.0
var squash := Vector2.ONE
var phase := randf() * 9.0
var gone := false
var side := 1.0


func _ready() -> void:
	home = position
	sprite.texture = load("res://assets/world/living/%s.png" % ART[kind])
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, 0, 64, 72)
	sprite.centered = false
	sprite.offset = Vector2(-32, -62)
	sprite.material = ShaderMaterial.new()
	sprite.material.shader = load("res://src/living/living_beast.gdshader")
	if kind in ["spitter", "drum", "bag", "sack", "ember"]:
		life = 4
	add_child(sprite)
	glow.texture = world.glow_texture
	glow.color = Color(1.0, 0.55, 0.25) if kind in ["leaper", "spitter", "ember"] else Color(0.62, 0.5, 0.95)
	glow.energy = 0.85
	glow.texture_scale = 0.8
	glow.position = Vector2(0, -20)
	add_child(glow)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, maxf(6.0, 13.0 - lift * 0.15), Color(0.07, 0.05, 0.16, 0.42))


func _go(next: String) -> void:
	state = next
	clock = 0.0


func tick(dt: float) -> void:
	clock += dt
	phase += dt
	flash = maxf(0.0, flash - dt * 7.0)
	squash = squash.lerp(Vector2.ONE, minf(1.0, dt * 12.0))
	var hero := world.hero
	var to := hero.position - position
	var facing := signf(to.x) if absf(to.x) > 3.0 else 1.0
	match state:
		"roam":
			# Avanza a saltitos, no resbalando.
			var beat := fmod(phase, 0.62)
			var aim := home + Vector2(cos(phase * 0.5), sin(phase * 0.7)) * 40.0
			if to.length() < 170.0 and hero.state != "talk":
				aim = hero.position
				if clock > 0.8 and to.length() < REACH[kind] and world.may_attack(self):
					_go("warn")
					return
				if kind in ["spitter", "bag"] and to.length() < 90.0:
					aim = position - to
			lift = absf(sin(beat / 0.62 * PI)) * 7.0
			velocity = (aim - position).normalized() * (52.0 if beat < 0.45 and aim.distance_to(position) > 6.0 else 0.0)
			if beat < dt * 1.5:
				squash = Vector2(1.18, 0.82)
		"warn":
			velocity = Vector2.ZERO
			lift = 0.0
			squash = squash.lerp(Vector2(1.12, 0.86), 0.25)
			flash = 0.5 if int(clock * 14) % 2 == 0 else 0.0
			if clock > (0.4 if kind == "echo" else 0.48):
				if kind in ["drum", "sack", "ember"]:
					# Rueda derecho: se esquiva de lado.
					velocity = to.normalized() * 250.0
					side = signf(to.x) if absf(to.x) > 3.0 else 1.0
					world.sound("slam", 1.5, -14.0)
					_go("leap")
				elif kind in JUMPS:
					target = world.prey(position, 90.0)
					if target == hero.position:
						target += hero.velocity * 0.15
					velocity = (target - position).limit_length(120.0) / 0.42
					squash = Vector2(0.88, 1.16)
					world.sound("foe_leap", randf_range(0.9, 1.1))
					_go("leap")
				else:
					world.spit(position - Vector2(0, 18), to.normalized())
					squash = Vector2(0.8, 1.3)
					_go("rest")
		"leap" when kind in ["drum", "sack", "ember"]:
			facing = side
			if to.length() < 22.0:
				hero.damage(1, position)
			if int(clock * 60) % 6 == 0:
				world.fx.burst(position, [Color("#2c2538"), Color("#61557a")] if kind == "drum" else [DesignTokens.EMBER_400, DesignTokens.EMBER_300] if kind == "ember" else [Color("#c8b8a4"), Color("#f6eed8")], 2, 50, 30)
			if clock > 0.8:
				velocity = Vector2.ZERO
				squash = Vector2(0.9, 1.12)
				_go("rest")
		"leap":
			lift = sin(minf(1.0, clock / 0.42) * PI) * 30.0
			if lift < 14.0 and clock > 0.2 and to.length() < 20.0:
				hero.damage(1, position)
			if clock > 0.42:
				lift = 0.0
				velocity = Vector2.ZERO
				squash = Vector2(1.2, 0.82)
				world.fx.burst(position, [DesignTokens.EMBER_400, DesignTokens.EMBER_300], 8, 70, 40)
				_go("rest")
		"rest":
			velocity = velocity.lerp(Vector2.ZERO, dt * 8.0)
			if clock > (0.75 if kind in JUMPS else 1.3):
				_go("roam")
		"hit":
			velocity = velocity.lerp(Vector2.ZERO, dt * 7.0)
			lift = maxf(0.0, sin(minf(1.0, clock / 0.25) * PI) * 9.0)
			if clock > 0.34:
				_go("roam")
	for other in world.foes:
		var d := position - other.position
		if other != self and d.length() < 24.0:
			velocity += d.normalized() * 30.0
	position = world.slide(position, velocity * dt)
	sprite.flip_h = facing < 0
	sprite.scale = squash
	_pose()
	sprite.position = Vector2(0, -lift).round()
	sprite.material.set_shader_parameter("clock", phase)
	sprite.material.set_shader_parameter("flash", flash)
	glow.energy = (0.8 if kind in ["leaper", "spitter", "ember"] else 0.4) + sin(phase * 11.0) * 0.12
	if randf() < 0.12 and kind in ["leaper", "spitter", "drum", "ember"]:
		world.fx.drift(position + Vector2(randf_range(-9, 9), -26 - lift), [DesignTokens.EMBER_300, DesignTokens.EMBER_400].pick_random(), Vector2(0, -34), 0.7, 1, 3.0)
	queue_redraw()


func _pose() -> void:
	var row := 0
	var f := int(phase * 12.0) % 8
	match state:
		"warn":
			row = 1
			f = mini(4, int(clock / 0.09))
		"leap":
			row = 2
			f = int(phase * 12.0) % (4 if kind in ["sack", "ember"] else 2)
		"rest":
			row = 3
			f = mini(3, int(clock / 0.1))
			if clock > 0.42:
				row = 4
				f = int(phase * 8.0) % 6
		"hit":
			row = 5
			f = 0 if clock < 0.18 else 1
	sprite.region_rect = Rect2(f * 64, row * 72, 64, 72)


## 0 nada, 1 se ve venir, 2 está pegando ahí.
func threat(p: Vector2) -> int:
	var d := position.distance_to(p)
	if state == "leap" and d < 20.0 and lift < 14.0:
		return 2
	return 1 if state in ["warn", "leap"] and d < 46.0 else 0


func strike(power: int, push: Vector2) -> void:
	life -= power
	flash = 1.0
	velocity = push
	squash = Vector2(0.7, 1.3)
	_go("hit")
	world.fx.burst(position - Vector2(0, 18), [Color.WHITE, DesignTokens.EMBER_300, DesignTokens.EMBER_400], 9, 130)
	if life <= 0 and not gone:
		gone = true
		world.release(self)
