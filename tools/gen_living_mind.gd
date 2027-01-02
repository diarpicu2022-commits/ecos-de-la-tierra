extends Node
## Enseña a la red el punto de partida: qué haría alguien que pelea bien. Después cada compañero
## aprende de quien juega. Escribe data/balance/living_init.json.
##
##   godot --headless --path . res://tools/gen_living_mind.tscn

static func expert(x: PackedFloat32Array) -> int:
	if x[6] > 0.5:
		return LivingBand.Act.AWAY
	if x[3] > 0.5:
		return LivingBand.Act.WAIT
	if x[2] > 0.5:
		return LivingBand.Act.HEAVY if x[8] > 0.5 and x[4] > 0.35 else LivingBand.Act.QUICK
	if x[1] > 0.5:
		return LivingBand.Act.AWAY if x[0] < 0.4 else LivingBand.Act.WAIT
	return LivingBand.Act.QUICK


static func sample(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var boss := rng.randf() < 0.5
	var state := rng.randi_range(0, 3)  # Tranquilo, anuncia, abierto, cerrado.
	if state == 3 and not boss:
		state = 0
	var hit := rng.randf()
	return PackedFloat32Array([rng.randf(), float(state == 1), float(state == 2), float(state == 3), rng.randf(), rng.randf(),
		float(state == 1 and rng.randf() < 0.5), rng.randi_range(0, 6) / 6.0, float(boss), float(state == 3 and rng.randf() < 0.5),
		float(hit < 0.5), float(hit > 0.8)])


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var mind := PartyMind.new(7)
	for i in 14000:
		var x := sample(rng)
		mind.train(x, expert(x))
	var right := 0
	for i in 1000:
		var x := sample(rng)
		right += int(mind.preferred(x, PartyMind.Order.FOLLOW, [true, true, true, true]) == expert(x))
	print("acierto %.1f %%" % (right / 10.0))
	var out := FileAccess.open(LivingBand.INIT, FileAccess.WRITE)
	out.store_string(JSON.stringify({"_doc": "Punto de partida de los compañeros en la pelea en vivo. Lo escribe tools/gen_living_mind.gd.", "weights": mind.to_dict()}))
	out.close()
	get_tree().quit()
