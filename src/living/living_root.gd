class_name LivingRoot
extends LivingBoss
## La ceiba de Valdehoja ocupa el lugar del jefe: es el centro desde donde el pueblo reverdece y no pelea con nadie.


func _init() -> void:
	title = "Ceiba"
	state = "sleep"


func _ready() -> void:
	visible = false


func _draw() -> void:
	pass


func tick(_dt: float) -> void:
	pass


func strike(_power: int, _push: Vector2) -> void:
	pass


func threat(_p: Vector2) -> int:
	return 0
