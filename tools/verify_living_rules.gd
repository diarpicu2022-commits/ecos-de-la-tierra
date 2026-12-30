extends Node
## Reglas del Bosque: desde cualquier punto alcanzable, ningún árbol tapa a Ilan,
## y todos los lugares de la historia siguen comunicados.
##
##   godot --headless --path . res://tools/verify_living_rules.tscn

var ok := 0
var bad := 0


func check(text: String, good: bool) -> void:
	ok += int(good)
	bad += int(not good)
	print(("  OK    " if good else "  FALLA ") + text)


func _ready() -> void:
	var world: LivingForest = load("res://scenes/living_forest.tscn").instantiate()
	add_child(world)
	world.set_physics_process(false)
	for f in world.fires:
		f.off = true
	var seen := {Vector2i(world.spawn / 8.0): true}
	var line: Array[Vector2i] = [Vector2i(world.spawn / 8.0)]
	var i := 0
	while i < line.size():
		var c := line[i]
		i += 1
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + d
			if not seen.has(n) and world.open_at(Vector2(n) * 8.0 + Vector2(4, 4)):
				seen[n] = true
				line.append(n)
	var trees: Array[Dictionary] = []
	var art := {}
	for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(LivingForest.DATA)).props:
		if String(p.k).begins_with("oak") or p.k == "pine":
			if not art.has(p.k):
				art[p.k] = [_image(p.k, "sick"), _image(p.k, "well")]
			trees.append(p)
	var worst := 0.0
	var hidden := 0
	for c in line:
		var foot := Vector2(c) * 8.0 + Vector2(4, 4)
		var cover := 0.0
		for p in trees:
			if p.y <= foot.y or absf(p.x - foot.x) > 80.0 or p.y - foot.y > 110.0:
				continue
			for im: Image in art[p.k]:
				var n := 0
				for y in range(-44, 0, 4):
					for x in range(-8, 9, 4):
						var q := Vector2i(foot.x + x - p.x + im.get_width() / 2, foot.y + y - p.y + im.get_height())
						if q.x >= 0 and q.y >= 0 and q.x < im.get_width() and q.y < im.get_height() and im.get_pixelv(q).a > 0.3:
							n += 1
				cover = maxf(cover, n / 55.0)
		worst = maxf(worst, cover)
		hidden += int(cover > 0.12)
	print("  puntos alcanzables ", line.size(), ", árboles ", trees.size())
	check("ningún punto alcanzable queda detrás de una copa (peor caso %d %%, puntos tapados %d)" % [roundi(worst * 100), hidden], hidden == 0)
	for spot: Array in [["Bruma", world.bruma.position + Vector2(-20, 30)], ["prado", Vector2(595, 774)], ["Tito", world.tito.position + Vector2(-24, 12)], ["Rasgo", world.rasgo.position + Vector2(-40, 0)], ["claro de la Llama", Vector2(1240, 470)], ["mirador", Vector2(176, 112)], ["borde para saltar", Vector2(520, 560)]]:
		check("se llega a " + spot[0], line.any(func(c: Vector2i) -> bool: return (Vector2(c) * 8.0).distance_to(spot[1]) < 20.0))
	for who: String in LivingCast.pages():
		var book: Dictionary = LivingCast.pages()[who]
		check("%s camina con 8 cuadros%s" % [who, " y corre con 8" if book.has("run") else ", sin carrera"], int(book.walk.count) == 9 and (not book.has("run") or int(book.run.count) == 8))
	print("%d de %d OK" % [ok, ok + bad])
	get_tree().quit(1 if bad else 0)


func _image(kind: String, state: String) -> Image:
	var im: Image = load("res://assets/world/living/%s_%s.png" % [kind, state]).get_image()
	if im.is_compressed():
		im.decompress()
	return im
