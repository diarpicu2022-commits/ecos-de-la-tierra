class_name StoryHud
extends Control

## Lo poco que se dibuja sobre el mundo fuera del combate: el cursor sobre lo que
## responde, con su tecla y su verbo, y el aviso de papel corto (guardado, objeto
## recibido). Mismas piezas que `ActionHud`.

const TOAST_BOTTOM := 344.0
const PAD := 12.0

var world: WorldRoot = null
var story: WorldStory = null
## Casilla señalada y su verbo. Vacío, no hay cursor.
var target := Vector2i.ZERO
var verb := ""
var toast := PackedStringArray()

var _font: Font = null
var _cursor: Texture2D = preload("res://assets/sprites/world/story/cursor.png")
var _frames := 0
var _alpha := 0.0


func _ready() -> void:
	_font = load(DesignTokens.FONT_PATH)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(640, 360)


func say(lines: PackedStringArray) -> void:
	toast = lines
	_frames = roundi(DesignTokens.DUR_TOAST * Engine.physics_ticks_per_second)
	queue_redraw()


func clear() -> void:
	_frames = 0
	verb = ""
	queue_redraw()


## Entra y sale con un fundido corto, nunca de golpe.
func _physics_process(_delta: float) -> void:
	if _frames > 0:
		_frames -= 1
	var goal := 1.0 if _frames > 0 else 0.0
	if _alpha != goal:
		_alpha = move_toward(_alpha, goal, 1.0 / (DesignTokens.DUR_MENU_IN * Engine.physics_ticks_per_second))
	queue_redraw()


## La vida de Ilan sobre su cabeza, mientras una criatura lo ha tocado hace poco.
func _draw_life() -> void:
	if story == null or story.critters.show_life <= 0 or not story.critters.active or story.state.party.is_empty():
		return
	var ilan: Character = story.state.party[0]
	var at: Vector2 = (world.get_viewport().get_canvas_transform() * world.body.global_position).round()
	var ratio := float(ilan.hp) / ilan.max_hp
	TvFrame.bar(self, at + Vector2(-16, -50), 32.0, 6.0, ratio, TvFrame.hp_fill(ratio))


func _draw() -> void:
	_draw_life()
	if verb != "" and world != null:
		var t := DesignTokens.TILE_SIZE
		var at: Vector2 = (world.get_viewport().get_canvas_transform() * Vector2(target * t)).round()
		draw_texture(_cursor, at - Vector2(2, 2))
		var w := TvFrame.width(_font, "Enter") + 8.0 + 4.0 + TvFrame.width(_font, verb) + 12.0
		var x := clampf(at.x + t / 2.0 - w / 2.0, 4.0, 636.0 - w)
		var y := at.y + t + 6.0
		TvFrame.draw(self, TvFrame.PLATE, Rect2(x, y, w, 19).abs())
		var k := TvFrame.badge(self, _font, Vector2(x + 4, y + 4), "Enter", DesignTokens.TV_PAPER_4, DesignTokens.TV_INK_1)
		TvFrame.slate_text(self, _font, Vector2(x + 8 + k, y + 13), verb)
	if _alpha > 0.0 and not toast.is_empty():
		var wide := 0.0
		for line in toast:
			wide = maxf(wide, TvFrame.width(_font, line))
		var h := 20.0 + 13.0 * toast.size()
		var box := Rect2(roundf(320.0 - wide / 2.0 - PAD), TOAST_BOTTOM - h, wide + PAD * 2.0, h)
		_paper(box)


func _paper(box: Rect2) -> void:
	var tint := Color(1, 1, 1, _alpha)
	var sb := TvFrame.box(TvFrame.TEXTBOX)
	sb.modulate_color = tint
	draw_style_box(sb, box)
	sb.modulate_color = Color.WHITE
	for i in toast.size():
		draw_string(_font, box.position + Vector2(PAD, 20 + 13 * i), toast[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			DesignTokens.FONT_SIZE_BODY, Color(DesignTokens.TV_TEXT_ON_PAPER, _alpha))
