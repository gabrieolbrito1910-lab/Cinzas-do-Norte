extends SceneTree
## Prints da Bahia: xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_bahia.gd -- /tmp/fotos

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


func _ir(pos: Vector2, quadros: int = 40) -> void:
	main.player.global_position = pos
	main.camera_reset()
	for i in quadros:
		await physics_frame


func _perto_de(tipo: String) -> Vector2:
	for s in main.spawns:
		if s["tipo"] == tipo:
			return s["pos"]
	return Vector2.ZERO


func _rodar() -> void:
	for i in 20:
		await process_frame
	var p = main.player
	var w = main.world
	p.nivel = 300
	for it in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar"]:
		p.adicionar_item(it)
	p.trocar_vocacao("guerreiro", "area")
	p.vida = 999999
	await _ir(w.SALVADOR + Vector2(100, 60))
	await _foto("ba_1_salvador")
	await _ir(w.JUAZEIRO + Vector2(0, -350))
	await _foto("ba_2_juazeiro_divisa")
	var fotos := [["bode_sertao", "ba_3_raso"], ["cangaceiro", "ba_4_cangaco"], ["lobo_guara", "ba_5_cerrado"], ["carranca", "ba_6_sao_francisco"],
		["garimpeiro", "ba_7_chapada"], ["curupira", "ba_8_mata"], ["caipora", "ba_9_descobrimento"]]
	for f in fotos:
		var alvo := _perto_de(f[0])
		await _ir(alvo + Vector2(-260, 160), 30)
		p.vida = p.vida_max()
		for i in 25:
			await physics_frame
		p.vida = p.vida_max()
		await _foto(f[1])
	# mapa aberto em cima do Nordeste (tudo explorado só para o print)
	var cx: Rect2 = w.caixas_estado["ba"].merge(w.caixas_estado["pe"])
	for y in range(int(cx.position.y / w.CELULA), int(cx.end.y / w.CELULA)):
		for x in range(int(cx.position.x / w.CELULA), int(cx.end.x / w.CELULA)):
			main.explorado[y * w.colunas + x] = 1
			main.imagem_nevoa.set_pixel(x, y, Color(0, 0, 0, 0))
	main.textura_nevoa.update(main.imagem_nevoa)
	main.player.global_position = w.geo(-41.5, -12.0)
	main.hud.alternar_mapa()
	main.hud.mapa_zoom = 40.0
	main.hud.queue_redraw()
	await _foto("ba_0_mapa")
	quit()
