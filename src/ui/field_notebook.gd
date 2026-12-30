class_name FieldNotebook
extends Control

## El cuaderno de campo (guía, parte 8): lo que Ilan anota del viaje. Cinco
## pestañas sobre papel: Grupo, Bolsa, Habilidades, Ecos y Opciones. Arriba,
## siempre, lo que toca hacer ahora.
##
## Con el cuaderno abierto el mundo se detiene. `hero_prev` y `hero_next` pasan de
## pestaña, y fuera de Opciones también izquierda y derecha.

signal closed
signal title_requested
signal travel_requested(zone: String)

const TABS := ["Mapa", "Grupo", "Bolsa", "Habilidades", "Ecos", "Opciones"]
const PAGE := Rect2(28, 34, 584, 306)
const BODY := Rect2(48, 92, 544, 212)
const TAB_W := 78.0
## El hueco del mapa dentro de la página.
const MAP := Rect2(48, 84, 372, 196)
const PORTRAITS := "res://assets/sprites/portraits/tierra_viva/"

var tab := 0
var focused := 0
var is_open := false
## Bolsa: se eligió un objeto y falta decir para quién.
var picking := false
var hero := 0
var notice := ""
var options := OptionsPanel.new()
## Lo pone `GameFlow`: el mapa necesita saber dónde está Ilan.
var story: WorldStory = null

var _state: Node = null
var _font: Font = null
var _tween: Tween = null
## Retratos ya cargados: lo que se pinta tiene que seguir vivo tras `_draw`.
var _faces := {}
var _map: ImageTexture = null
var _map_scale := 2
## Señales de la zona que se mira: `[clase, casilla]`.
var _marks := []


func _ready() -> void:
	_font = load(DesignTokens.FONT_PATH)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(640, 360)
	visible = false
	options.position = BODY.position
	options.size = BODY.size
	options.visible = false
	add_child(options)


func open(state: Node, at_tab := 0) -> void:
	_state = state
	is_open = true
	visible = true
	get_tree().paused = true
	GameAudio.play("ui_confirm")
	_show_tab(at_tab)
	_fade(1.0)


func close() -> void:
	if not is_open:
		return
	is_open = false
	get_tree().paused = false
	GameAudio.play("ui_cancel")
	_fade(0.0)
	closed.emit()


## El papel sube 6 px y se funde. Con movimiento reducido, solo se funde.
func _fade(to: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	if to > 0.0:
		modulate.a = 0.0
		position.y = 0.0 if DesignTokens.reduced_motion else 6.0
		_tween.tween_property(self, "position:y", 0.0, DesignTokens.DUR_MENU_IN)
	_tween.tween_property(self, "modulate:a", to, DesignTokens.DUR_MENU_IN)
	if to == 0.0:
		_tween.chain().tween_callback(func(): visible = false)


func _show_tab(i: int) -> void:
	tab = wrapi(i, 0, TABS.size())
	focused = 0
	picking = false
	notice = ""
	options.visible = TABS[tab] == "Opciones"
	if TABS[tab] == "Mapa":
		focused = maxi(0, _zones().find(_here()))
		_load_map()
	if options.visible:
		options.open()
	queue_redraw()


func _row_count() -> int:
	match TABS[tab]:
		"Mapa": return _zones().size()
		"Grupo": return _state.party.size()
		"Bolsa": return _state.bag.get_all().size()
		"Habilidades": return _skills().size()
		"Ecos": return _zones().size()
	return 0


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	get_viewport().set_input_as_handled()
	if TABS[tab] == "Opciones" and options.handle(event):
		return
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("notebook"):
		close()
	elif event.is_action("cancel"):
		if picking:
			picking = false
			GameAudio.play("ui_cancel")
			queue_redraw()
		else:
			close()
	elif event is InputEventKey and event.physical_keycode == KEY_T:
		title_requested.emit()
	elif event.is_action("hero_next") or (event.is_action("move_right") and not picking):
		GameAudio.play("ui_move")
		_show_tab(tab + 1)
	elif event.is_action("hero_prev") or (event.is_action("move_left") and not picking):
		GameAudio.play("ui_move")
		_show_tab(tab - 1)
	elif event.is_action("move_down") or event.is_action("move_up"):
		var step := 1 if event.is_action("move_down") else -1
		if picking:
			hero = wrapi(hero + step, 0, _state.party.size())
		elif _row_count() > 0:
			focused = wrapi(focused + step, 0, _row_count())
			if TABS[tab] == "Mapa":
				_load_map()
		notice = ""
		GameAudio.play("ui_move")
		queue_redraw()
	elif event.is_action("confirm") and TABS[tab] == "Mapa":
		_travel()
	elif event.is_action("confirm") and TABS[tab] == "Bolsa":
		_confirm_item()


# --- Mapa ----------------------------------------------------------------------------

func _here() -> String:
	return story.world.zone_id if story != null else Story.HOME


func _known(zone: String) -> bool:
	return _state.is_zone_purified(zone) or _state.flag("visited_" + zone)


func _load_map() -> void:
	var zone: String = _zones()[focused]
	_map = null
	_marks = []
	if not _known(zone):
		return
	_map_scale = RegionMap.scale_for(zone, MAP.size)
	_map = RegionMap.build(_state, zone, _map_scale)
	var bed := WorldGuide.piece(zone, "seedbed")
	if bed.x >= 0 and WorldGuide.is_seen(_state, zone, bed):
		_marks.append(["bed", bed])
	if story != null:
		# Las semillas que faltan solo salen cuando la región ya está sana.
		for item in story.finds.seeds(zone):
			if _state.is_zone_purified(zone) and not story.finds.found(item):
				_marks.append(["seed", WorldFinds.cell_of(item)])
	var goal := WorldGuide.goal(_state, zone)
	if goal.x >= 0:
		_marks.append(["goal", goal])
	if zone == _here() and story != null:
		_marks.append(["ilan", MapMonster.cell_of(Vector2i(story.world.body.global_position))])


func _travel() -> void:
	var zone: String = _zones()[focused]
	if zone == _here():
		notice = "Ya estás aquí."
	elif not _known(zone):
		notice = "Todavía no conoces el camino."
	elif WorldGuide.piece(zone, "seedbed").x < 0:
		notice = "Allá no hay semillero. Hay que ir a pie."
	elif story == null or not story.near_seedbed():
		notice = "Para viajar, párate junto a un semillero."
	else:
		travel_requested.emit(zone)
		return
	GameAudio.play("ui_denied")
	queue_redraw()


func _draw_map() -> void:
	var zones := _zones()
	var zone: String = zones[focused]
	draw_rect(MAP, DesignTokens.TV_PAPER_3)
	if _map == null:
		_text(MAP.position + Vector2(118, 100), "Esta hoja está en blanco.", true)
	else:
		var at := (MAP.position + (MAP.size - _map.get_size()) / 2.0).round()
		draw_rect(Rect2(at - Vector2.ONE, _map.get_size() + Vector2(2, 2)), DesignTokens.TV_PAPER_0)
		draw_texture(_map, at)
		for m in _marks:
			RegionMap.mark(self, m[0], at + (Vector2(m[1]) + Vector2(0.5, 0.5)) * _map_scale)
	var x := MAP.position.x + 6.0
	for pair in [["ilan", "Ilan"], ["goal", "Meta"], ["bed", "Semillero"], ["seed", "Semilla por hallar"]]:
		RegionMap.mark(self, pair[0], Vector2(x, 295))
		_text(Vector2(x + 10, 299), pair[1], true)
		x += 24.0 + TvFrame.width(_font, pair[1])
	var left := MAP.end.x + 14.0
	for i in zones.size():
		var y := 96.0 + 19.0 * i
		_marker(Vector2(left, y), BODY.end.x - left - 4.0, i == focused)
		_text(Vector2(left + 14, y), Story.NAMES[zones[i]] if _known(zones[i]) else "Sin visitar", not _known(zones[i]))
	var y := 240.0
	if _known(zone) and story != null and not story.finds.seeds(zone).is_empty():
		_text(Vector2(left, y), "Semillas nativas: %d de %d" % [story.finds.seeds_found(zone), story.finds.seeds(zone).size()])
		y += 16.0
	if zone != _here() and story != null and story.near_seedbed() and WorldGuide.can_travel(_state, _here(), zone):
		_text(Vector2(left, y), "Enter viaja hasta allá")
	elif zone == _here():
		_text(Vector2(left, y), "Estás aquí", true)


## Los encargos de los vecinos que siguen abiertos, y las semillas halladas.
const ERRANDS := {
	"ashen_forest": ["tito", "cometa", "Tito perdió su cometa en un claro del sur."],
	"tar_basin": ["aurelio", "cencerro", "Aurelio busca un cencerro, junto a una charca."],
	"broken_coast": ["pescadora", "caracola", "La pescadora escondió una caracola junto a una poza."],
	"withered_plain": ["rosa", "mazorca", "Rosa quiere una mazorca criolla, monte adentro."],
	"waning_peak": ["julian", "flauta", "Julián dejó una flauta junto a una laguna."],
}


func _errand(zone: String) -> String:
	if not ERRANDS.has(zone):
		return ""
	var e: Array = ERRANDS[zone]
	if _state.flag("heard_%s_%s" % [e[0], e[1]]):
		return ""
	if _state.flag("found_" + e[1]):
		return "Encargo: llevar lo hallado a Valdehoja."
	return "Encargo: " + e[2] if _state.flag("heard_%s_pide" % e[0]) else ""


func _confirm_item() -> void:
	var items: Array = _state.bag.get_all()
	if items.is_empty():
		return
	var item: Item = items[focused]
	if not (item is HealingItem):
		notice = "Eso no cura a nadie. Sirve para otra cosa."
		GameAudio.play("ui_denied")
	elif not picking:
		picking = true
		hero = 0
		GameAudio.play("ui_confirm")
	else:
		use_item(item, _state.party[hero])
	queue_redraw()


## Usa el objeto fuera del combate. Si no serviría de nada, no lo gasta.
func use_item(item: HealingItem, who: Character) -> bool:
	var helps := (item.heal_amount > 0 and who.hp < who.max_hp) \
		or (item.energy_amount > 0 and who.energy < who.max_energy) \
		or (item.cures_status and who.has_status(item.cured_status_type))
	if not helps:
		notice = "%s no lo necesita." % who.display_name
		GameAudio.play("ui_denied")
		return false
	var before := who.hp
	var energy := who.energy
	item.use(who, who)
	_state.bag.remove(item, 1)
	var gains := PackedStringArray()
	if who.hp > before:
		gains.append("%d PV" % (who.hp - before))
	if who.energy > energy:
		gains.append("%d de energía" % (who.energy - energy))
	notice = "%s recupera %s." % [who.display_name, " y ".join(gains) if not gains.is_empty() else "la calma"]
	GameAudio.play("heal")
	if _state.bag.get_amount(item) <= 0:
		picking = false
		focused = clampi(focused, 0, maxi(0, _state.bag.get_all().size() - 1))
	return true


func _skills() -> Array:
	var out := []
	for c in _state.party:
		for s in c.skills:
			out.append([c, s])
	return out


func _zones() -> Array:
	return Story.REGIONS + [Story.CRYPT, Story.HOME]


# --- Dibujo ------------------------------------------------------------------------

func _text(at: Vector2, value: String, muted := false) -> void:
	if muted:
		TvFrame.text(self, _font, at, value, DesignTokens.TV_PAPER_0, DesignTokens.TV_PAPER_4)
	else:
		TvFrame.paper_text(self, _font, at, value)


## Parte un texto en líneas que caben en `wide`.
func fold(value: String, wide: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in value.split(" ", false):
		var probe := word if line == "" else line + " " + word
		if TvFrame.width(_font, probe) > wide and line != "":
			out.append(line)
			line = word
		else:
			line = probe
	if line != "":
		out.append(line)
	return out


func _paragraph(at: Vector2, value: String, wide: float, muted := false) -> float:
	for line in fold(value, wide):
		_text(at, line, muted)
		at.y += 13.0
	return at.y


func _draw() -> void:
	if _state == null:
		return
	draw_rect(Rect2(0, -6, 640, 372), Color(DesignTokens.TV_INK_0, 0.72))
	for i in TABS.size():
		var on := i == tab
		var r := Rect2(PAGE.position.x + 44 + i * (TAB_W + 4), PAGE.position.y - (22 if on else 18), TAB_W, 28)
		TvFrame.draw(self, TvFrame.TEXTBOX if on else TvFrame.PLATE, r)
		var x := r.position.x + roundf((TAB_W - TvFrame.width(_font, TABS[i])) / 2.0)
		if on:
			_text(Vector2(x, r.position.y + 16), TABS[i])
		else:
			TvFrame.slate_text(self, _font, Vector2(x, r.position.y + 14), TABS[i])
	TvFrame.badge(self, _font, Vector2(PAGE.position.x + 14, 20), GameOptions.key_label("hero_prev"),
		DesignTokens.TV_PAPER_4, DesignTokens.TV_INK_1)
	TvFrame.badge(self, _font, Vector2(PAGE.end.x - 32, 20), GameOptions.key_label("hero_next"),
		DesignTokens.TV_PAPER_4, DesignTokens.TV_INK_1)
	TvFrame.draw(self, TvFrame.TEXTBOX, PAGE)
	_text(Vector2(BODY.position.x, 56), "Ahora", true)
	_paragraph(Vector2(BODY.position.x + 44, 56), Story.objective(_state), BODY.size.x - 44)
	draw_rect(Rect2(BODY.position.x, 76, BODY.size.x, 1), DesignTokens.TV_PAPER_2)
	match TABS[tab]:
		"Mapa": _draw_map()
		"Grupo": _draw_party()
		"Bolsa": _draw_bag()
		"Habilidades": _draw_skills()
		"Ecos": _draw_echoes()
	draw_rect(Rect2(BODY.position.x, 312, BODY.size.x, 1), DesignTokens.TV_PAPER_2)
	_text(Vector2(BODY.position.x, 327), notice if notice != "" else "Esc cierra el cuaderno")
	var out := "T guarda y sale al título"
	_text(Vector2(BODY.end.x - TvFrame.width(_font, out), 327), out)


func _marker(at: Vector2, wide: float, on: bool) -> void:
	if on:
		draw_rect(Rect2(at - Vector2(4, 11), Vector2(wide, 15)), DesignTokens.TV_PAPER_3)
		_text(at, "▶")


func _bars(c: Character, at: Vector2, wide: float) -> void:
	TvFrame.bar(self, at, wide, 6, c.get_hp_ratio(), TvFrame.hp_fill(c.get_hp_ratio()))
	_text(at + Vector2(wide + 6, 7), "%d / %d PV" % [c.hp, c.max_hp])
	TvFrame.bar(self, at + Vector2(0, 14), wide, 6, float(c.energy) / c.max_energy, DesignTokens.TV_ICE_1)
	_text(at + Vector2(wide + 6, 21), "%d / %d EN" % [c.energy, c.max_energy])


func _draw_party() -> void:
	for i in _state.party.size():
		var c: Character = _state.party[i]
		var at := BODY.position + Vector2(4, 12 + 40 * i)
		_marker(at, 176, i == focused)
		_text(at + Vector2(14, 0), c.display_name)
		_text(at + Vector2(90, 0), "Nivel %d" % c.level, true)
		TvFrame.bar(self, at + Vector2(14, 8), 120, 5, c.get_hp_ratio(), TvFrame.hp_fill(c.get_hp_ratio()))
	var who: Character = _state.party[clampi(focused, 0, _state.party.size() - 1)]
	var x := BODY.position.x + 206
	var path: String = PORTRAITS + str(who.display_name).to_lower() + ".png"
	TvFrame.draw(self, TvFrame.PORTRAIT, Rect2(x, BODY.position.y, 52, 56))
	if not _faces.has(path) and ResourceLoader.exists(path):
		_faces[path] = load(path)
	if _faces.has(path):
		draw_texture(_faces[path], Vector2(x + 6, BODY.position.y + 6))
	_text(Vector2(x + 62, BODY.position.y + 12), who.display_name)
	_bars(who, Vector2(x + 62, BODY.position.y + 22), 110)
	var y := _paragraph(Vector2(x, BODY.position.y + 76), who.specialty, 336)
	_text(Vector2(x, y + 6), "Ataque %d    Defensa %d    Experiencia %d de %d" % [who.base_attack,
		who.base_defense, who.experience, Character.EXPERIENCE_PER_LEVEL], true)
	for s in who.get_eco_skills():
		_text(Vector2(x, y + 28), s.display_name)
		_paragraph(Vector2(x, y + 42), _knows(who, s), 336, true)


func _knows(c: Character, s: Skill) -> String:
	if c.has_knowledge(s.weakness_type):
		return "La domina. Ataja %s." % _cause(s.weakness_type)
	return "Falta ensayarla. Se aprende en la región que sufre %s." % _cause(s.weakness_type)


static func _cause(eco: int) -> String:
	return {Enums.EcoType.FIRE: "el fuego", Enums.EcoType.OIL: "el petróleo", Enums.EcoType.PLASTIC: "el plástico",
		Enums.EcoType.MONOCULTURE: "el monocultivo", Enums.EcoType.THAW: "el deshielo"}.get(eco, "la avaricia")


func _draw_bag() -> void:
	var items: Array = _state.bag.get_all()
	if items.is_empty():
		_paragraph(BODY.position + Vector2(4, 12),
			"La bolsa está vacía. En las regiones, resolver los puzzles y hablar con la gente la vuelve a llenar.", 500)
		return
	for i in items.size():
		var at := BODY.position + Vector2(4, 12 + 18 * i)
		_marker(at, 230, i == focused)
		_text(at + Vector2(14, 0), items[i].display_name)
		_text(at + Vector2(196, 0), "x %d" % _state.bag.get_amount(items[i]))
	var x := BODY.position.x + 256
	var y := _paragraph(Vector2(x, BODY.position.y + 12), items[focused].description, 284)
	if not picking:
		if items[focused] is HealingItem:
			_text(Vector2(x, y + 8), "Enter para usarlo", true)
		return
	_text(Vector2(x, y + 8), "¿Para quién?", true)
	for i in _state.party.size():
		var c: Character = _state.party[i]
		var at := Vector2(x + 4, y + 28 + 18 * i)
		_marker(at, 284, i == hero)
		_text(at + Vector2(14, 0), c.display_name)
		_text(at + Vector2(80, 0), "%d / %d PV" % [c.hp, c.max_hp])
		_text(at + Vector2(180, 0), "%d / %d EN" % [c.energy, c.max_energy])


func _draw_skills() -> void:
	var all := _skills()
	var visible_rows := 11
	var first := clampi(focused - visible_rows + 1, 0, maxi(0, all.size() - visible_rows))
	for i in range(first, mini(all.size(), first + visible_rows)):
		var at := BODY.position + Vector2(4, 12 + 18 * (i - first))
		_marker(at, 250, i == focused)
		_text(at + Vector2(14, 0), all[i][1].display_name)
		_text(at + Vector2(200, 0), all[i][0].display_name, true)
	var c: Character = all[focused][0]
	var s: Skill = all[focused][1]
	var x := BODY.position.x + 272
	var y := _paragraph(Vector2(x, BODY.position.y + 12), s.description, 268)
	_text(Vector2(x, y + 8), "Cuesta %d de energía" % s.energy_cost, true)
	if s is EcoSkill:
		TvFrame.badge(self, _font, Vector2(x, y + 18), Enums.eco_type_name(s.weakness_type).to_upper(),
			TvFrame.type_fill(s.weakness_type))
		_paragraph(Vector2(x, y + 46), _knows(c, s), 268)
	_text(Vector2(x, BODY.end.y - 6), "%d de %d" % [focused + 1, all.size()], true)


## Lo que volvió a cada región. Lo que no se ha visitado no se adelanta.
func _draw_echoes() -> void:
	var zones := _zones()
	for i in zones.size():
		var zone: String = zones[i]
		var at := BODY.position + Vector2(4, 12 + 24 * i)
		var pure: bool = _state.is_zone_purified(zone)
		var known: bool = pure or _state.flag("visited_" + zone)
		_marker(at, 236, i == focused)
		_text(at + Vector2(14, 0), Story.NAMES[zone] if known else "Sin visitar", not known)
		if pure:
			TvFrame.badge(self, _font, at + Vector2(164, -9), "SANA" if zone != "ashen_forest" else "SANO",
				DesignTokens.TV_STATUS_PURIFIED)
		elif known:
			TvFrame.badge(self, _font, at + Vector2(164, -9), "ENFERMA" if zone != "ashen_forest" else "ENFERMO",
				DesignTokens.TV_STATUS_CORRUPT)
	var zone: String = zones[focused]
	var x := BODY.position.x + 258
	var y := BODY.position.y + 12
	if _state.is_zone_purified(zone):
		y = _paragraph(Vector2(x, y), Story.RETURNED[zone], 282)
	elif _state.flag("visited_" + zone):
		y = _paragraph(Vector2(x, y), "Todavía está enferma. Lo que vuelva se anotará aquí.", 282)
	else:
		y = _paragraph(Vector2(x, y), "Aún no hay nada escrito en esta hoja.", 282)
	if story != null and story.finds.seeds_found(zone) > 0:
		var got := story.finds.seeds(zone).filter(story.finds.found).map(func(i): return str(i["name"]).to_lower())
		y = _paragraph(Vector2(x, y + 8), "Semillas halladas: %s." % ", ".join(got), 282)
	if _errand(zone) != "":
		y = _paragraph(Vector2(x, y + 8), _errand(zone), 282)
	var act := "act_" + zone
	if _state.flags.has(act):
		var kind: String = "a favor" if _state.flag(act) else "en contra"
		_paragraph(Vector2(x, y + 8), "La gente de Rasgo recordará lo que hiciste aquí %s de los suyos." % kind, 282, true)
	_text(Vector2(x, BODY.end.y - 6), "%d de %d lugares sanos" % [
		zones.filter(func(z): return _state.is_zone_purified(z)).size(), zones.size()], true)
