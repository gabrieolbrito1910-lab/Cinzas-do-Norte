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
		soma_proc += Performance.get_monitor(Performance.TIME_PROCESS)
		soma_fis += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		soma_draw += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		soma_obj += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var total_ms := (Time.get_ticks_usec() - inicio) / 1000.0 / quadros
	p.vida = 99999
	print("DESEMPENHO quadro=%.2f ms  processo=%.2f ms  fisica=%.2f ms  draw_calls=%d  primitivas=%d" % [
		total_ms, soma_proc / quadros * 1000.0, soma_fis / quadros * 1000.0, int(soma_draw / quadros), int(soma_obj / quadros)])
	quit()
