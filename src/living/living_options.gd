class_name LivingOptions
extends OptionsPanel
## Las opciones del juego, con las teclas que el Bosque usa y su propia partida.

const USED := ["attack", "eco", "dodge", "notebook"]


func _build() -> void:
	if in_keys:
		rows = USED + ["Restaurar las teclas"]
	else:
		rows = BASE.duplicate()
		if can_delete and not LivingSave.read().is_empty():
			rows.append(DELETE)
	focused = clampi(focused, 0, rows.size() - 1)
	queue_redraw()


func activate() -> void:
	if in_keys or rows[focused] != DELETE:
		super()
		return
	if not confirming_delete:
		confirming_delete = true
		GameAudio.play("ui_denied")
	else:
		LivingSave.delete()
		confirming_delete = false
		notice = "Partida borrada de este equipo."
		GameAudio.play("ui_confirm")
		save_deleted.emit()
		_build()
	queue_redraw()


func footer() -> String:
	var row: String = rows[focused] if not rows.is_empty() else ""
	if waiting == "" and not confirming_delete and notice == "":
		if row == "Combate tranquilo":
			return "Quedas a salvo más tiempo y el fuego avanza más lento."
		if row == "Movimiento reducido":
			return "Quita las sacudidas y las pausas de los golpes."
	return super()
