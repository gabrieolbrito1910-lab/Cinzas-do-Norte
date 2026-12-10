extends SceneTree
## Prints do Rei Dourado (boss diário), do set dourado completo com a aura e da troca no ferreiro:
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_rei.gd -- /tmp/fotos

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
	var dados: Node = root.get_node("Data")
	p.nivel = 120
	p.xp = dados.xp_para_nivel(120)
	p.trocar_vocacao("guerreiro", "single")
	for id in ["coroa_dourada", "armadura_real", "calca_real", "botas_reais", "escudo_real", "capa_real", "espada_real"]:
		p.equip[dados.ITENS[id]["slot"]] = id
	p.vida = p.vida_max()
	main.viajar_para("ilha3")
	for i in 10:
		await process_frame
	p.global_position = main.world.ARENA_REI + Vector2(-60, 170)
	p.direcao = Vector2.UP
	for i in 40:
		await process_frame
	await _foto("rei_arena")
	# Rei preparando os raios contra quem ficou longe
	var rei: Node = null
	for s in main.spawns:
		if s.has("diario"):
			rei = s["no"]
	p.global_position = rei.global_position + Vector2(40, 330)
	rei.estado = "perseguir"
	rei.cd = 0.0
	rei.vida = rei.vida_max * 0.62
	for i in 12:
		p.vida = p.vida_max()
		await physics_frame
	await _foto("rei_raios")
	# ferreiro: troca dourada
	p.global_position = main.world.CAIS_ILHA3
	p.mochila["fragmento_dourado"] = 12
	main.hud._abrir_painel("forja")
	var lista: Node = main.hud.lista_npc
	await process_frame
	var rolagem: Node = lista.get_parent()
	if rolagem is ScrollContainer:
		rolagem.scroll_vertical = 100000
	for i in 4:
		await process_frame
	await _foto("rei_troca_ferreiro")
	quit()
