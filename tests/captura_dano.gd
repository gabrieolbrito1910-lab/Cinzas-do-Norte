extends SceneTree
## Print dos números de dano coloridos por elemento (12/12):
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_dano.gd -- /tmp/fotos

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _rodar() -> void:
	for i in 20:
		await process_frame
	var p = main.player
	p.nivel = 520
	p.global_position = main.world.BELO_HORIZONTE + Vector2(0, 420)
	p.vida = 9e9
	main.camera_reset()
	for i in 20:
		await process_frame
	var elementos := ["fisico", "energia", "fogo", "gelo", "terra", "sagrado"]
	var alvos := []
	for k in elementos.size():
		var e = main.Enemy.new()
		e.main = main
		e.configurar("mula_sem_cabeca", p.global_position + Vector2(-340 + k * 136, -60 + (k % 2) * 60))
		main.entidades.add_child(e)
		e.vida = 1e9
		e.vida_max = 1e9
		e.set_physics_process(false)   # parados para a foto
		alvos.append(e)
	for rodada in 3:
		for k in elementos.size():
			alvos[k].receber_dano(randi_range(18000, 42000), p.global_position, 0.0, 0, elementos[k])
			if rodada == 2:
				main.texto_flutuante(elementos[k].to_upper(), alvos[k].global_position + Vector2(0, 46), Color(1, 1, 1, 0.8))
		for i in (14 if rodada < 2 else 4):
			await process_frame
			p.vida = 9e9
	for e in alvos:
		e.flash = 0.0
		e.queue_redraw()
	await process_frame
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else "/tmp"
	root.get_texture().get_image().save_png(pasta + "/dano_cores.png")
	print("foto dano_cores")
	quit()
