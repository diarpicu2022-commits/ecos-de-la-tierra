class_name LivingCredits
extends Control
## Los créditos suben despacio sobre el pueblo sano. Sostener una tecla los apura.

signal finished
const ROWS := [["Ecos de la Tierra", 22], ["", 11], ["Dirección, diseño y desarrollo", 11], ["Diego Armando Pinta Cuasquen", 13], ["", 11], ["Desarrollo e integración", 11], ["Juan José Rueda", 13], ["", 11],
	["Diseño de Interfaces de Software", 11], ["", 11], ["", 11], ["Terreno y personajes", 11], ["Liberated Pixel Cup y sus artistas", 13], ["", 11], ["Música y sonido", 11], ["OpenGameArt, licencia CC0", 13], ["", 11],
	["Motor", 11], ["Godot, licencia MIT", 13], ["", 11], ["", 11], ["La lista completa está en Créditos, en la pausa", 11], ["", 11], ["", 11], ["El agua no es de quien la guarda", 13], ["Vuelve a casa y siembra", 13]]
const STEP := 24.0
var good := false
var up := 0.0
var fade := 0.0
var gone := false
var font: Font = load(DesignTokens.FONT_PATH)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	var fast := Input.is_action_pressed("confirm") or Input.is_action_pressed("attack") or Input.is_action_pressed("eco")
	var full := 380.0 + ROWS.size() * STEP
	if up < full:
		fade = minf(1.0, fade + dt * 0.8)
		up += dt * (170.0 if fast else 30.0)
	else:
		fade -= dt
		if fade <= 0.0 and not gone:
			gone = true
			finished.emit()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(DesignTokens.TV_INK_0, 0.66 * fade))
	for i in ROWS.size():
		var y := 372.0 + i * STEP - up
		if y < -10 or y > 372 or ROWS[i][0] == "":
			continue
		var a := clampf(minf(y / 50.0, (360.0 - y) / 50.0), 0.0, 1.0) * fade
		var size: int = 22 if ROWS[i][1] == 22 else 11
		var w := font.get_string_size(ROWS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(font, Vector2(320 - w / 2.0, y).round(), ROWS[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(DesignTokens.EMBER_300 if ROWS[i][1] != 11 else DesignTokens.ASH_050, a))
