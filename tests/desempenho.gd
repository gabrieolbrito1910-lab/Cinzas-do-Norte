extends SceneTree
## Mede o custo por quadro do jogo: godot -s res://tests/desempenho.gd
## Mostra o tempo de processo, de física e quantos desenhos são enviados por quadro.

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _rodar() -> void:
	for i in 30:
		await process_frame
	var p = main.player
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "ilha":
		p.global_position = Vector2(13300, 4700)
		main.camera_reset()
		for i in 20:
			await process_frame
	if args.size() > 0 and args[0] == "sombrio":
		p.global_position = Vector2(3000, 1500)
		main.camera_reset()
		for i in 20:
			await process_frame
	p.entrada = Vector2(0.3, -1).normalized()
	if args.size() > 2 and args[0] == "ponto":
		# fica parado num ponto (ex.: onde o dono sentiu travar), sem morrer
		p.global_position = Vector2(float(args[1]), float(args[2]))
		p.entrada = Vector2.ZERO
		p.vida = 99999
		main.camera_reset()
		for i in 20:
			await process_frame
	if args.size() > 2 and args[0] == "onda":
		# lurando uma onda grande: godot -s res://tests/desempenho.gd -- onda jacare_papo 20 guerreiro
		var tipo_o: String = args[1]
		var n_o := int(args[2])
		p.nivel = 300
		p.xp = root.get_node("Data").xp_para_nivel(300)
		p.trocar_vocacao(args[3] if args.size() > 3 else "guerreiro", "area")
		p.global_position = main.lugar_perto(main.spawn_mais_perto(tipo_o))
		main.camera_reset()
		for i in 20:
			await process_frame
		for i in n_o:
			var e = main.Enemy.new()
			e.main = main
			e.configurar(tipo_o, p.global_position + Vector2.from_angle(i * TAU / n_o) * 170.0)
			e.vida = 1e9
			e.vida_max = 1e9
			main.entidades.add_child(e)
		main.bot.lurar = 20
		main.bot.ligar()
		p.vida = 9e9
		for i in 60:
			await process_frame
			p.vida = 9e9
	var soma_proc := 0.0
	var soma_fis := 0.0
	var soma_draw := 0.0
	var soma_obj := 0.0
	var quadros := 240
	var inicio := Time.get_ticks_usec()
	for i in quadros:
		await process_frame
		if p.vida < 1000 and args.size() > 0 and args[0] == "ponto":
			p.vida = 99999
		if args.size() > 0 and args[0] == "onda":
			p.vida = 9e9
			p.mana = p.mana_max()
		soma_proc += Performance.get_monitor(Performance.TIME_PROCESS)
		soma_fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		soma_draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		soma_obj += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var total_ms := (Time.get_ticks_usec() - inicio) / 1000.0 / quadros
	p.vida = 99999
	if args.size() > 0 and args[0] == "onda":
		print("monstros perto: %d  textos na tela: %d" % [get_nodes_in_group("inimigos").filter(func(e): return e.global_position.distance_to(p.global_position) < 700.0).size(),
			(main.textos_flutuantes.quantos() if main.textos_flutuantes else 0)])
	print("DESEMPENHO quadro=%.2f ms  processo=%.2f ms  fisica=%.2f ms  draw_calls=%d  primitivas=%d" % [
		total_ms, soma_proc / quadros * 1000.0, soma_fis / quadros * 1000.0, int(soma_draw / quadros), int(soma_obj / quadros)])
	quit()
