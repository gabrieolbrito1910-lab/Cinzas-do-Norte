extends Label
## Número/texto que sobe e some (dano, nível, etc.).

func iniciar(texto: String, cor: Color) -> void:
	text = texto
	z_index = 50
	add_theme_font_size_override("font_size", 20)
	add_theme_color_override("font_color", cor)
	add_theme_color_override("font_outline_color", Color(0, 0, 0))
	add_theme_constant_override("outline_size", 5)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size = Vector2(120, 30)
	position -= Vector2(60, 15)
	position.x += randf_range(-8, 8)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - 40.0, 0.8)
	tween.tween_property(self, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tween.chain().tween_callback(queue_free)
