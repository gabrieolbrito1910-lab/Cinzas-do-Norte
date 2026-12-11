extends SceneTree
## Gera prints de todos os sprites: godot -s res://tests/vitrine.gd -- pasta_saida

func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	var quadro: Node2D = load("res://tests/vitrine_quadro.gd").new()
	root.add_child(quadro)
	for pagina in ["itens", "sets", "monstros", "dourados", "mangue", "bahia"]:
		quadro.pagina = pagina
		quadro.queue_redraw()
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/vitrine_%s.png" % [pasta, pagina])
		print("foto ", pagina)
	quit()
