extends SceneTree
## Prints da rodada 10/12 madrugada: treinador, loja e ferreiro com quantidade, wiki com Ir, lobo no jogo.
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_rodada.gd -- /tmp/fotos

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	for i in 3:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for i in 20:
		await process_frame
	var p = main.player
	var dados: Node = root.get_node("Data")
	p.nivel = 120
	p.xp = dados.xp_para_nivel(120)
	main.premium = true
	p.mochila["moedas"] = 2500000
	p.skills["espada"] = 62
	p.skills["escudo"] = 55
	p.skills["magia"] = 30
	p.mochila["pocao_vida"] = 40
	p.mochila["osso"] = 120
	p.mochila["elmo_escamas"] = 3
	var hud = main.hud
	# treinador com 2 skills marcadas
	hud.treino_escolhidas = ["espada", "escudo"]
	hud.treino_pacote = 100000
	hud.abrir_npc(main.npcs.filter(func(n): return n.tipo == "treinador")[0])
	await _foto("rodada_1_treinador")
	hud.fechar_painel_npc()
	# loja com quantidade
	hud.qtd_compra = 10
	hud.abrir_npc(main.npcs.filter(func(n): return n.tipo == "mercador")[0])
	await _foto("rodada_2_loja")
	hud.fechar_painel_npc()
	# wiki: hunts
	hud.abrir_wiki()
	hud.wiki_pagina = "hunts"
	hud._atualizar_painel_npc()
	await _foto("rodada_3_wiki_hunts")
	hud.wiki_pagina = "monstros"
	hud.wiki_detalhe = "jacare_papo"
	hud._atualizar_painel_npc()
	await _foto("rodada_4_wiki_jacare")
	hud.fechar_painel_npc()
	# Ir + bot no jacaré
	main.ir_para_caca("jacare_papo", true)
	for i in 90:
		await physics_frame
		p.vida = p.vida_max()
	await _foto("rodada_5_chegou_jacare")
	main.bot.desligar()
	# lobos no jogo
	main.premium = true
	p.t_combate = 0.0
	var sp: Vector2 = main.spawn_mais_perto("lobo")
	p.global_position = sp + Vector2(0, 120)
	main.camera_reset()
	for i in 40:
		await physics_frame
		p.vida = p.vida_max()
	await _foto("rodada_6_lobos")
	quit()
