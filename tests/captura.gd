extends SceneTree
## Tira prints do jogo para conferir o visual: godot -s res://tests/captura.gd -- pasta_saida

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for i in 20:
		await process_frame
	await _foto("1_inicio")
	var p = main.player
	for peca in ["elmo_ferro", "armadura_ferro", "calca_ferro", "botas_ferro", "escudo_ferro", "espada_ferro"]:
		p.adicionar_item(peca, 1)
		p.usar_item(peca)
	# perto de esqueletos e lobos, com aviso de ataque
	var esq: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "esqueleto":
			esq = e
			break
	p.global_position = esq.global_position + Vector2(-60, 30)
	main.camera.reset_smoothing()
	for i in 40:
		await physics_frame
	p.atacar()
	for i in 4:
		await physics_frame
	await _foto("2_combate")
	p.adicionar_item("arco_longo", 1)
	p.usar_item("arco_longo")
	p.cd_ataque = 0
	p.estado = "normal"
	p.atacar()
	for i in 5:
		await physics_frame
	await _foto("2b_arco")
	# chefe
	var chefe: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.eh_chefe:
			chefe = e
	p.global_position = chefe.global_position + Vector2(0, 200)
	main.camera.reset_smoothing()
	for i in 70:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("3_chefe")
	main.hud.alternar_mochila()
	await _foto("4_mochila")
	main.hud.alternar_mochila()
	p.receber_dano(99999, p.global_position)
	for i in 120:
		await process_frame
	await _foto("5_morte")
	quit()
