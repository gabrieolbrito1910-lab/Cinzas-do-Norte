extends SceneTree
## Tira prints do jogo para conferir o visual: godot -s res://tests/captura.gd -- pasta_saida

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
	main.camera_reset()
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
	p.vida = 40
	p.cd_magia = 0
	p.lancar_magia(1)
	await _foto("2b_arco")
	# barra de vocação no topo: toca em Mago, aparecem Single e Área
	for peca in ["chapeu_mago", "manto_mago", "calca_mago", "botas_mago", "capa_mago", "cajado_runico"]:
		p.adicionar_item(peca, 1)
	main.hud._acionar("v_mago")
	for i in 10:
		await process_frame
	await _foto("2c_vocacao")
	main.hud._acionar("m_area")
	main.hud._acionar("v_guerreiro")
	main.hud._acionar("m_single")
	# chefe
	var chefe: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.eh_chefe:
			chefe = e
	p.global_position = chefe.global_position + Vector2(0, 200)
	main.camera_reset()
	for i in 70:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("3_chefe")
	# Terras Sombrias, perto de um cavaleiro e de um necromante
	for alvo in ["cavaleiro_negro", "necromante", "golem"]:
		var m: Node2D = null
		for e in get_nodes_in_group("inimigos"):
			if e.tipo == alvo:
				m = e
				break
		p.global_position = m.global_position + Vector2(-90, 140)
		main.camera_reset()
		for i in 90:
			p.vida = p.vida_max()
			await physics_frame
		main.nivel_escuro = main.world.escuridao(p.global_position)
		await _foto("6_" + alvo)
	p.mana = p.mana_max()
	p.lancar_luz()
	for i in 90:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("6c_luz")
	p.luz_restante = 0.0
	main.alternar_camera()
	main.achatamento = 1.0
	main.camera_reset()
	await _foto("6b_de_cima")
	main.alternar_camera()
	main.achatamento = main.INCLINACAO
	main.hud.alternar_mapa()
	await _foto("7_mapa")
	main.hud.alternar_mapa()
	main.hud.alternar_mochila()
	await _foto("4_mochila")
	main.hud.alternar_mochila()
	main.hud._acionar("habilidades")
	await _foto("4b_habilidades")
	main.hud.fechar_painel_npc()
	main.hud._acionar("bot")
	await _foto("4c_bot")
	main.hud.fechar_painel_npc()
	# resumo da caça com o jogo minimizado (ritmo de exemplo: 10 lobos e 4 ossos a cada 2 min)
	var cf = main.caca_fora
	main.bot.ligar()
	cf.amostras = [cf._foto()]
	for i in 10:
		cf.matou("lobo")
	cf.pegou("osso", 4)
	cf.pegou("carne", 6)
	cf.gastou("pocao_vida", 1)
	cf.treinou("espada", 40.0)
	cf.t_caca += 120.0
	cf.amostras.append(cf._foto())
	cf._calcular_taxas()
	p.mochila["pocao_vida"] = 50
	main.hud._acionar("bot")
	await _foto("4d_bot_minimizado")
	main.hud.fechar_painel_npc()
	cf.creditar(2 * 3600.0 + 15 * 60.0)
	await _foto("4e_caca_fora")
	main.hud.fechar_painel_npc()
	main.bot.desligar()
	p.receber_dano(99999, p.global_position)
	for i in 120:
		await process_frame
	await _foto("5_morte")
	main.hud.morte_ativa = false
	main.renascer()
	# vila inicial
	p.global_position = Vector2(3000, 8530)
	p.direcao = Vector2.DOWN
	main.camera_reset()
	for i in 40:
		await physics_frame
	await _foto("8_vila")
	# loja
	p.mochila = {"osso": 6, "armadura_ferro": 1, "moedas": 120, "carne": 2, "pele_urso": 2}
	for n in main.npcs:
		if n.tipo == "mercador":
			main.hud.abrir_npc(n)
			break
	main.hud.qtd_compra = 10
	main.hud._atualizar_painel_npc()
	await _foto("9_loja")
	main.hud.fechar_painel_npc()
	main.tasks = {"lobo": {"etapa": 1, "feitos": 31}, "esqueleto": {"etapa": 0, "feitos": 12}, "troll": {"etapa": 3, "feitos": 140}}
	main.tasks_recentes = ["lobo", "esqueleto"]
	main.hud.abrir_tasks()
	await _foto("9b_tasks")
	main.hud.abrir_vocacao()
	await _foto("9c_vocacao")
	main.hud.voc_escolhendo = "guerreiro"
	main.hud._atualizar_painel_npc()
	await _foto("9d_vocacao_modos")
	main.hud.abrir_wiki()
	await _foto("9e_wiki")
	main.hud.wiki_pagina = "monstros"
	main.hud.wiki_detalhe = "troll"
	main.hud._atualizar_painel_npc()
	await _foto("9f_wiki_monstro")
	main.hud.fechar_painel_npc()
	# guerreiro em área girando no meio dos monstros
	p.trocar_vocacao("guerreiro", "area")
	p.global_position = Vector2(13300, 4700)
	main.camera_reset()
	for i in 30:
		p.vida = p.vida_max()
		await physics_frame
	p.mana = p.mana_max()
	p.cd_magia = 0
	p.estado = "normal"
	p.lancar_magia(0)
	for i in 4:
		await physics_frame
	await _foto("9g_giro_area")
	p.trocar_vocacao("guerreiro", "single")
	main.renascer()
	# bosque com estrada
	p.global_position = Vector2(7350, 6500)
	main.camera_reset()
	for i in 60:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("10_bosque")
	# costa pescando
	var lago := Vector2.INF
	for y in range(95, 100):
		for x in range(110, 130):
			var q := Vector2(x * 80 + 40, y * 80 + 40)
			if main.world.is_mar(q):
				lago = q
				break
		if lago != Vector2.INF:
			break
	p.global_position = lago - Vector2(60, 0)
	p.mochila["vara_pesca"] = 1
	p.comecar_pesca(lago)
	main.camera_reset()
	for i in 30:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("11_pesca")
	p.estado = "normal"
	# construção
	p.global_position = Vector2(3650, 8250)
	p.direcao = Vector2.UP
	p.mochila["madeira"] = 60
	main.construir("casa")
	p.global_position = Vector2(3650, 8450)
	p.direcao = Vector2.RIGHT
	main.construir("cerca")
	p.global_position = Vector2(3650, 8420)
	main.camera_reset()
	main.hud.abrir_construir()
	await _foto("12_construir")
	main.hud.fechar_painel_npc()
	await _foto("12b_casa")
	# Ilha Esquecida
	p.mochila["moedas"] = 2000
	p.xp = 400000
	p.nivel = root.get_node("Data").nivel_para_xp(p.xp)
	p.vida = p.vida_max()
	main.viajar(true)
	for i in 60:
		await physics_frame
	await _foto("14_ilha_cais")
	p.global_position = Vector2(13300, 4700)
	main.camera_reset()
	for i in 40:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("15_infestacao")
	p.global_position = main.world.ESCADAS[1][1] + Vector2(0, -400)
	main.camera_reset()
	for i in 60:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("16_ruinas")
	# Ilha Gélida (ilha 3)
	p.mochila["moedas"] = 5000
	main.viajar_para("ilha3")
	for i in 60:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("17_ilha3_cais")
	for lugar in [["18_geleira", Vector2(18600, 5200)], ["19_cristal", Vector2(21000, 5000)], ["20_trono", Vector2(19900, 2500)]]:
		p.global_position = lugar[1]
		main.camera_reset()
		for i in 60:
			p.vida = p.vida_max()
			await physics_frame
		await _foto(lugar[0])
	# mapa interativo: zoom na ilha 3 com destino marcado
	main.hud.alternar_mapa()
	main.hud.mapa_centro = Vector2(19900, 5000)
	main.hud.mapa_zoom = 12.0
	main.hud.destino_mapa = Vector2(19900, 2500)
	main.hud.queue_redraw()
	await _foto("21_mapa_ilha3")
	main.hud.mapa_centro = Vector2(3000, 7800)
	main.hud.mapa_zoom = 3.0
	main.hud.queue_redraw()
	await _foto("22_mapa_vila")
	main.hud.alternar_mapa()
	p.global_position = Vector2(19900, 7200)
	main.camera_reset()
	for i in 30:
		await physics_frame
	await _foto("23_destino")
	quit()
