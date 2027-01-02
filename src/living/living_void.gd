class_name LivingVoid
extends LivingCave
## Una región sin cueva: todo pasa en el mismo mapa.

var walls: Callable  ## Lo que la región quiera cerrar además del plano.


func build() -> void:
	off = 999


func inside(_p: Vector2) -> bool:
	return false


func blocks(p: Vector2) -> bool:
	return walls.is_valid() and walls.call(p)


func restore(_done: bool, _tool: bool) -> void:
	pass


func doors() -> void:
	pass


func tick(dt: float) -> void:
	clock += dt
