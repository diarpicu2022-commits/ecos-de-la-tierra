class_name StoryEnding
extends Node

## El final (guía, parte 12): de la Cripta a Valdehoja, la última ola, lo que
## fue de Rasgo y los créditos, que son un paseo por las zonas ya sanas.
## Vuelve al título con todo devuelto.
##
## Con movimiento reducido no hay paseo ni ola: cada lugar entra con un fundido.

signal finished

## Lugar del paseo: casilla de salida, casilla de llegada y su panel.
const TOUR := [
	{"zone": "valdehoja", "from": [40, 20], "to": [66, 24], "lines": ["Ecos de la Tierra", "Un proyecto de Diseño de Interfaces de Software"]},
	{"zone": "broken_coast", "from": [100, 18], "to": [70, 24], "lines": ["Dirección, diseño y desarrollo", "Diego Armando Pinta Cuasquen"]},
	{"zone": "tar_basin", "from": [40, 24], "to": [64, 40], "lines": ["Desarrollo e integración", "Juan José Rueda"]},
	{"zone": "withered_plain", "from": [24, 14], "to": [52, 20], "lines": ["Personajes y monstruos", "Generados con PixelLab desde el sistema Tierra Viva", "Mundo e interfaz hechos en código por el equipo"]},
	{"zone": "waning_peak", "from": [70, 22], "to": [50, 40], "lines": ["Fuente Brote, música y sonido", "Hechos en código por el equipo", "Motor: Godot 4.7.2"]},
	{"zone": "greed_crypt", "from": [40, 74], "to": [40, 54], "lines": ["Gracias por devolverle el color a Solmira"]},
]
const SECONDS := 7.0
const HOME_CELL := Vector2i(66, 27)
const FADE := 0.6

var world: WorldRoot = null
var state: Node = null
var story: WorldStory = null
## Paso actual del paseo, o -1. Lo lee la prueba.
var step := -1
var skipping := false

var _curtain := ColorRect.new()
var _panel := CreditsPanel.new()
var _hint := false


func start(p_world: WorldRoot, p_state: Node, p_story: WorldStory) -> void:
	world = p_world
	state = p_state
	story = p_story
	var layer := CanvasLayer.new()
	layer.layer = 9
	_curtain.color = Color(DesignTokens.TV_INK_0, 0.0)
	_curtain.size = Vector2(640, 360)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	layer.add_child(_curtain)
	layer.add_child(_panel)
	_run()


func _run() -> void:
	await _fade_to(1.0)
	GameAudio.play_music("music_ending")
	world.body.facing = Vector2i.UP
	world.enter_zone(Story.HOME, HOME_CELL)
	world.body.input_enabled = false
	await _fade_to(0.0)
	await _wait(1.0)
	GameAudio.play("wave")
	await world.purify_wave(HOME_CELL)
	world.body.input_enabled = false
	await _wait(0.8)
	await _say("final_" + Story.ending_key(state))
	await _say("final_yara")
	state.set_flag("finished")
	story.save(true)
	story.autosave = false
	world.body.input_enabled = false
	_hint = true
	for i in TOUR.size():
		if skipping:
			break
		step = i
		await _visit(TOUR[i])
	step = -1
	await _fade_to(1.0)
	finished.emit()


func _say(id: String) -> void:
	world.talk(id)
	while world.dialogue.is_running():
		await get_tree().process_frame
	world.body.input_enabled = false


func _visit(place: Dictionary) -> void:
	await _fade_to(1.0)
	var from := Vector2i(int(place["from"][0]), int(place["from"][1]))
	var to := Vector2i(int(place["to"][0]), int(place["to"][1]))
	world.body.visible = false
	world.enter_zone(place["zone"], from)
	world.label.visible = false
	world.body.input_enabled = false
	_panel.show_lines(PackedStringArray(place["lines"]))
	await _fade_to(0.0)
	var frames := roundi(SECONDS * Engine.physics_ticks_per_second)
	var a := Vector2(WorldRoot.feet_of(from))
	var b := Vector2(WorldRoot.feet_of(to))
	for f in frames:
		if skipping:
			break
		if not DesignTokens.reduced_motion:
			world.body.global_position = a.lerp(b, smoothstep(0.0, 1.0, float(f) / frames)).round()
		await get_tree().physics_frame
	_panel.hide_lines()


func _unhandled_input(event: InputEvent) -> void:
	if step >= 0 and event.is_action_pressed("cancel"):
		skipping = true
		get_viewport().set_input_as_handled()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(_curtain, "color:a", alpha, FADE)
	await tween.finished


## El panel de los créditos: la pizarra del menú, abajo a la izquierda.
class CreditsPanel extends Control:
	var lines := PackedStringArray()
	var _font: Font = null

	func _ready() -> void:
		_font = load(DesignTokens.FONT_PATH)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(640, 360)
		modulate.a = 0.0

	func show_lines(p_lines: PackedStringArray) -> void:
		lines = p_lines
		queue_redraw()
		create_tween().tween_property(self, "modulate:a", 1.0, StoryEnding.FADE)

	func hide_lines() -> void:
		create_tween().tween_property(self, "modulate:a", 0.0, StoryEnding.FADE)

	func _draw() -> void:
		if lines.is_empty():
			return
		var wide := TvFrame.width(_font, lines[0], DesignTokens.FONT_SIZE_BODY * 2)
		for line in lines:
			wide = maxf(wide, TvFrame.width(_font, line))
		var h := 38.0 + 14.0 * (lines.size() - 1)
		var box := Rect2(20, 340 - h, wide + 28, h)
		TvFrame.draw(self, TvFrame.PLATE, box)
		TvFrame.text(self, _font, box.position + Vector2(14, 25), lines[0], DesignTokens.TV_TEXT_HIGHLIGHT,
			DesignTokens.TV_UI_0, DesignTokens.FONT_SIZE_BODY * 2)
		for i in range(1, lines.size()):
			TvFrame.slate_text(self, _font, box.position + Vector2(14, 27 + 14 * i), lines[i])
		var hint := "Esc salta los créditos"
		TvFrame.slate_text(self, _font, Vector2(628 - TvFrame.width(_font, hint), 350), hint)
