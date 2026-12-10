extends SceneTree
## Prints dos sets travados na mochila e do "desmanchar tudo por cor" no ferreiro:
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_sets.gd -- /tmp/fotos

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	for i in 4:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for i in 20:
		await process_frame
	var p = main.player
	p.nivel = 120
	p.trocar_vocacao("guerreiro", "single")
	# loot caindo: cada peça vai sozinha para o set da vocação dela
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar",
			"arco_fenix", "elmo_fenix", "armadura_fenix", "calca_fenix", "botas_fenix", "capa_fenix",
			"cajado_astral", "chapeu_astral", "manto_astral", "calca_astral", "botas_astrais", "capa_astral",
			"elmo_draconico", "armadura_vento", "capuz_couro", "capuz_couro", "elmo_barbaro", "botas_ferro", "chapeu_mago"]:
		p.adicionar_item(id)
		p.checar_melhor_item(id)
	p.mochila["pocao_vida"] = 12
	p.mochila["minerio_ferro"] = 40
	main.hud.alternar_mochila()
	await _foto("sets_1_mochila")
	main.hud.alternar_mochila()
	for npc in get_nodes_in_group("npcs"):
		if npc.tipo == "ferreiro":
			main.hud.abrir_npc(npc)
			break
	await _foto("sets_2_ferreiro")
	# rola até o desmanchar
	var rol: ScrollContainer = main.hud.lista_npc.get_parent()
	for filho in main.hud.lista_npc.get_children():
		if filho is Label and String(filho.text).begins_with("DESMANCHAR"):
			rol.scroll_vertical = int(filho.position.y) - 10
	await _foto("sets_3_desmanchar")
	main.hud.fechar_painel_npc()
	# painel do bot: lurar, começar a bater e voltar a lurar
	main.bot.lurar = 10
	main.bot.bater = 4
	main.bot.voltar = 2
	main.hud.npc_aberto = null
	main.hud._abrir_painel("bot")
	await _foto("sets_4_bot")
	quit()
