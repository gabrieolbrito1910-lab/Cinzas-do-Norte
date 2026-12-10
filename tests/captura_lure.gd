extends SceneTree
## Print do bot lurando: godot -s res://tests/captura_lure.gd -- pasta_saida

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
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
	var p = main.player
	p.xp = 20000
	p.nivel = 20
	var lobo: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo":
			lobo = e
			break
	p.global_position = lobo.global_position + Vector2(0, 200)
	main.camera_reset()
	for i in 30:
		await physics_frame
	main.bot.lurar = 6
	main.bot.ligar()
	var fotos := 0
	for i in 60 * 50:
		await physics_frame
		p.vida = p.vida_max()
		if fotos == 0 and main.bot.tamanho_grupo() >= 3:
			await _foto("lure_1_juntando")
			fotos = 1
		if fotos == 1 and not main.bot.juntando:
			await _foto("lure_2_atacando")
			print(main.bot.ultimo_motivo)
			break
	quit()
