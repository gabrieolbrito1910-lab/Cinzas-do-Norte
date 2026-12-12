extends SceneTree
## Prints da rodada 11/12 noite: casa de caça (no mapa, painel, resumo de quando estava fora) e compra automática no Bot.
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_casa.gd -- /tmp/fotos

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
	p.nivel = 320
	p.xp = dados.xp_para_nivel(320)
	p.mochila = {"pocao_vida": 300, "pocao_mana": 300, "madeira": 400, "moedas": 200000}
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar"]:
		p.adicionar_item(id)
	p.trocar_vocacao("guerreiro", "area")
	main.ir_para_caca("carranca", false)
	for i in 30:
		await physics_frame
	p.direcao = Vector2.UP
	print("construir: ", main.construir("casa_caca"))
	var cf = main.caca_fora
	for e in main.get_tree().get_nodes_in_group("inimigos"):
		if e.global_position.distance_to(cf.pos_casa()) < 900.0:
			e.global_position = e.casa if "casa" in e else e.global_position
			e.estado = "parado"
	p.global_position = cf.pos_casa() + Vector2(230, 40)
	main.camera_reset()
	for i in 240:
		p.vida = p.vida_max()
		p.global_position = cf.pos_casa() + Vector2(230, 40)
		await physics_frame
	await _foto("casa_1_mapa")
	main.bot.centro = cf.pos_casa()
	main.bot.regiao = String(cf.casa["regiao"])
	cf.checar_recorde_casa({"segundos": 600.0, "mortes": {"carranca": 0.45}, "ganhos": {"moedas": 260.0, "pocao_vida": 0.01},
		"gastos": {"pocao_vida": 0.04, "carne": 0.004}, "treinos": {}})
	cf.casa["rendeu_xp"] = 512000000
	cf.casa["rendeu_moedas"] = 4300000
	main.hud.abrir_painel_casa()
	await _foto("casa_2_painel")
	main.hud.fechar_painel_npc()
	p.mochila["pocao_vida"] = 20
	cf.creditar(8 * 3600.0)
	await _foto("casa_3_fora")
	main.hud.fechar_painel_npc()
	main.hud.npc_aberto = null
	main.hud._abrir_painel("bot")
	var lista = main.hud.lista_npc
	await process_frame
	var rolagem = lista.get_parent()
	if rolagem is ScrollContainer:
		rolagem.scroll_vertical = 100000
	await _foto("casa_4_compra_auto")
	quit()
