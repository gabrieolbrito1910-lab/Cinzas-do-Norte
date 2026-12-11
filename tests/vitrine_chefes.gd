extends SceneTree
## Prints dos rascunhos de bosses: godot -s res://tests/vitrine_chefes.gd -- pasta [tempo]

const R = preload("res://scripts/visual_chefes.gd")
const Visual = preload("res://scripts/visual.gd")


class Quadro extends Node2D:
	var nivel := 100
	var t := 1.0
	func _txt(p: Vector2, s: String, tam: int, cor: Color, larg: float = 400.0) -> void:
		draw_string(ThemeDB.fallback_font, p - Vector2(larg / 2, 0), s, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, cor)
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 720), Color(0.1, 0.11, 0.11))
		_txt(Vector2(640, 46), "BOSS NÍVEL %d — escolha 1 de 3" % nivel, 30, Color(1, 0.85, 0.5), 900)
		var lista: Array = R.LISTA[nivel]
		for i in 3:
			var c := Vector2(225 + i * 415, 370)
			var cor: Color = R.COR_RARIDADE[lista[i][2]]
			draw_rect(Rect2(c - Vector2(195, 270), Vector2(390, 590)), Color(0.15, 0.15, 0.16))
			draw_rect(Rect2(c - Vector2(195, 270), Vector2(390, 590)), Color(cor, 0.7), false, 3)
			draw_set_transform(c + Vector2(0, -10), -PI / 2, Vector2(1.9, 1.9))
			R.desenhar(self, lista[i][0], t)
			draw_set_transform(Vector2.ZERO)
			# jogador do lado para ver o tamanho
			draw_set_transform(c + Vector2(-150, 230), -PI / 2, Vector2.ONE)
			Visual.personagem(self, {"arma": "espada_ferro"}, {"t": t})
			draw_set_transform(Vector2.ZERO)
			_txt(c + Vector2(-150, 268), "você", 12, Color(0.7, 0.7, 0.7), 80)
			_txt(c + Vector2(20, 250), "%d. %s" % [i + 1, lista[i][1]], 22, Color(0.95, 0.93, 0.88), 340)
			_txt(c + Vector2(20, 278), lista[i][2], 16, cor, 340)


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	var q := Quadro.new()
	q.t = float(args[1]) if args.size() > 1 else 1.0
	root.add_child(q)
	for n in [100, 200, 300, 350]:
		q.nivel = n
		q.queue_redraw()
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/boss_%d.png" % [pasta, n])
	quit()
