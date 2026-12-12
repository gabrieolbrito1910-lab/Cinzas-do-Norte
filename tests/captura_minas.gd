extends SceneTree
## Prints de Minas Gerais, do Demônio das Cinzas e do set mítico (12/12):
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_minas.gd -- /tmp/fotos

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
	var D: Node = root.get_node("Data")
	p.nivel = 500
	p.xp = D.xp_para_nivel(500)
	p.mochila = {"pocao_vida": 300, "pocao_mana": 300}
	for it in D.pecas_miticas("guerreiro"):
		p.adicionar_item(it)
	p.trocar_vocacao("guerreiro", "area")
	p.vida = p.vida_max()
	await _ir(w.BELO_HORIZONTE + Vector2(100, 60))
	await _foto("mg_1_belo_horizonte")
	var fotos := [["tatu_ferro", "mg_3_triangulo"], ["onca_pintada", "mg_4_zona_da_mata"], ["minerador", "mg_5_quadrilatero"], ["mula_sem_cabeca", "mg_6_sul"],
		["saci", "mg_7_espinhaco"], ["alma_penada", "mg_8_veredas"], ["pisadeira", "mg_9_jequitinhonha"]]
	for f in fotos:
		var alvo := _perto_de(f[0])
		await _ir(alvo + Vector2(-260, 160), 30)
		p.vida = p.vida_max()
		for i in 25:
			p.vida = p.vida_max()
			await physics_frame
		await _foto(f[1])
	# Demônio das Cinzas: painel e magia
	var hud = main.hud
	hud.abrir_bosses()
	await _foto("boss_0_painel")
	hud.fechar_painel_npc()
	main.entrar_boss("demonio_cinzas")
	for i in 30:
		await physics_frame
	var boss = null
	for s in main.spawns:
		if s.get("boss", "") == "demonio_cinzas":
			boss = s["no"]
	if boss != null:
		p.global_position = boss.global_position + Vector2(-40, 170)
		main.camera_reset()
		for i in 40:
			p.vida = p.vida_max()
			await physics_frame
		await _foto("boss_1_demonio")
		boss.estado = "perseguir"
		boss._magia_boss(p)
		for i in 45:
			p.vida = p.vida_max()
			await physics_frame
		await _foto("boss_2_demonio_magia")
	main.sair_arena_boss()
	# ferreiro: troca mítica
	p.mochila["fragmento_carmesim"] = 23
	p.mochila["fragmento_dourado"] = 12
	for npc in get_nodes_in_group("npcs"):
		if npc.tipo == "ferreiro":
			hud.abrir_npc(npc)
			break
	for i in 5:
		await process_frame
	if hud.painel_npc.visible:
		var rolar = hud.painel_npc.find_children("*", "ScrollContainer", true, false)
		if rolar.size() > 0:
			rolar[0].scroll_vertical = 100000
		await _foto("set_1_ferreiro_troca_mitica")
		hud.fechar_painel_npc()
	# mapa aberto em cima de Minas
	var cx: Rect2 = w.caixas_estado["mg"].merge(w.caixas_estado["ba"])
	for y in range(int(cx.position.y / w.CELULA), int(cx.end.y / w.CELULA)):
		for x in range(int(cx.position.x / w.CELULA), int(cx.end.x / w.CELULA)):
			main.explorado[y * w.colunas + x] = 1
			main.imagem_nevoa.set_pixel(x, y, Color(0, 0, 0, 0))
	main.textura_nevoa.update(main.imagem_nevoa)
	main.player.global_position = w.geo(-44.5, -17.0)
	main.hud.alternar_mapa()
	main.hud.mapa_zoom = 50.0
	main.hud.queue_redraw()
	await _foto("mg_0_mapa")
	quit()
