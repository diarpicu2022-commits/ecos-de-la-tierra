extends Node
## Bajar y subir la escalera con toda la compañía: nadie gira, nadie se queda atrás.
##
##   godot --headless --fixed-fps 60 --path . res://tools/verify_living_stairs.tscn

var world: LivingForest
var way := Vector2.ZERO
var ok := 0
var bad := 0


func check(text: String, good: bool) -> void:
	ok += int(good)
	bad += int(not good)
	print(("  OK    " if good else "  FALLA ") + text)


func _ready() -> void:
	LivingSave.path = "user://prueba escalera.json"
	LivingForest.arrive = "walk"
	world = load("res://scenes/living_coast.tscn").instantiate()
	world.bot = func() -> Dictionary: return {"move": way}
	world.saving = false
	add_child(world)
	while world.cinema:  # Que termine la apertura.
		await get_tree().physics_frame
	world.restore({"mark": 3, "helped": false, "met": false, "max_hearts": 10})
	var coast := world as LivingCoast
	var team: Array[LivingCast] = [world.bruma, coast.coral, coast.nix]
	world.hero.position = Vector2(33.9, 18.6) * 32.0
	for i in 3:
		team[i].position = world.hero.position + Vector2(0, -14 * (i + 1))
	for part: Array in [["bajar", Vector2.DOWN, 230], ["subir", Vector2.UP, 330]]:
		var spins := {}
		var idle := 0
		var back := 0.0
		var last := {}
		for w in team:
			spins[w.who] = 0
			last[w.who] = [w.side(), w.position, 0]
		for i in part[2]:
			way = part[1] if i < part[2] - 90 else Vector2.ZERO
			await get_tree().physics_frame
			for w in team:
				var old: Array = last[w.who]
				var on := world.on_ladder(w.position)
				var look := -1 if w.clip == "climb" else w.side()
				if on and old[2] and look != old[0]:
					spins[w.who] += 1
				if on and w.clip != "climb":
					idle += 1
				back += maxf(0.0, (old[1].y - w.position.y) * part[1].y) if on else 0.0
				last[w.who] = [look, w.position, on]
		var far := team.map(func(w: LivingCast) -> int: return int(w.position.distance_to(world.hero.position)))
		check("al %s nadie gira en la escalera %s" % [part[0], spins], spins.values().max() == 0)
		check("al %s van siempre agarrados, %d cuadros sueltos" % [part[0], idle], idle == 0)
		check("al %s nadie se devuelve, %.1f px" % [part[0], back], back < 1.0)
		check("al %s llegan todos y en fila, a %s px" % [part[0], far], far.max() < 170 and far.min() > 20)
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(bad)
