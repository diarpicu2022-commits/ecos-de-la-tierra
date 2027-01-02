class_name ImpactFx
extends Node2D

## Lo que se siente en un golpe: astillas de color que saltan y se apagan, y una
## sacudida corta de cámara en píxeles enteros. Todo color es un token.
##
## Con movimiento reducido no hay sacudida y las astillas no viajan: se quedan donde
## salieron y se funden.

const LIFE := 20
const GRAVITY := 0.12

var world: WorldRoot = null

var _bits: Array[Dictionary] = []
var _shake := 0
var _power := 0
var _total := 1


func _ready() -> void:
	z_index = 70


func burst(at: Vector2, colors: Array, amount := 8, speed := 1.6) -> void:
	for i in amount:
		var a := TAU * (i + randf() * 0.7) / amount
		_bits.append({"at": at, "vel": Vector2(cos(a), sin(a) * 0.7 - 0.6) * speed * randf_range(0.6, 1.2),
			"color": colors[i % colors.size()], "left": LIFE - randi() % 6, "size": 3 + randi() % 2})


func shake(power: int, frames: int) -> void:
	if DesignTokens.reduced_motion:
		return
	_power = maxi(power, _power if _shake > 0 else 0)
	_shake = maxi(_shake, frames)
	_total = _shake


func is_shaking() -> bool:
	return _shake > 0


func bits() -> int:
	return _bits.size()


func _physics_process(_delta: float) -> void:
	for b in _bits:
		b["left"] -= 1
		if not DesignTokens.reduced_motion:
			b["at"] += b["vel"]
			b["vel"].y += GRAVITY
	if not _bits.is_empty():
		_bits = _bits.filter(func(b): return b["left"] > 0)
		queue_redraw()
	if world == null:
		return
	if _shake > 0:
		var p := ceili(float(_power * _shake) / _total)
		_shake -= 1
		world.camera.offset = _inside(Vector2i(p if _shake % 4 < 2 else -p, p if _shake % 3 == 0 else 0))
	elif world.camera.offset != Vector2.ZERO:
		world.camera.offset = Vector2.ZERO


## La sacudida nunca enseña fuera del mapa.
func _inside(push: Vector2i) -> Vector2:
	var cam := world.camera
	var seen := cam.visible_rect()
	for axis in 2:
		if seen.position[axis] + push[axis] < cam.limits.position[axis] or seen.end[axis] + push[axis] > cam.limits.end[axis]:
			push[axis] = 0
	return Vector2(push)


func _exit_tree() -> void:
	if world != null and is_instance_valid(world.camera):
		world.camera.offset = Vector2.ZERO


func _draw() -> void:
	for b in _bits:
		var side: int = b["size"] if b["left"] > 6 else 1
		draw_rect(Rect2(b["at"].round(), Vector2(side, side)), b["color"])
