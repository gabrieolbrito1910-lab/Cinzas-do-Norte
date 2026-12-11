extends SceneTree
## Close do lobo (e do lobo sombrio) em vários quadros: godot -s res://tests/vitrine_lobo.gd -- arquivo.png

const Visual = preload("res://scripts/visual.gd")


class Quadro extends Node2D:
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1200, 560), Color(0.3, 0.42, 0.24))
		var estados := [{"t": 0.0, "passo": 0.0}, {"t": 0.3, "passo": 1.4}, {"t": 0.6, "passo": 3.0, "estado": "preparar", "progresso": 0.8}, {"t": 0.9, "passo": 4.6, "estado": "recuperar"}]
		for k in estados.size():
			for linha in 2:
				var anim: Dictionary = estados[k].duplicate()
				anim["raio"] = 13.0
				draw_set_transform(Vector2(160 + k * 280, 140 + linha * 270), 0.0, Vector2(5, 5))
				Visual.monstro(self, "lobo" if linha == 0 else "lobo_sombrio", anim)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var q := Quadro.new()
	root.add_child(q)
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(args[0] if args.size() > 0 else "/tmp/lobo.png")
	quit()
