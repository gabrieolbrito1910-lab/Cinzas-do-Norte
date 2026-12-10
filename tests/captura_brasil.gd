extends SceneTree
## Prints do Brasil · Pernambuco e do modo defesa:
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_brasil.gd -- /tmp/fotos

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


func _rodar() -> void:
	for i in 20:
		await process_frame
	var p = main.player
	var w = main.world
	p.nivel = 140
	p.vida = 999999
	for it in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar"]:
		p.adicionar_item(it)
	p.trocar_vocacao("guerreiro", "area")
	p.vida = p.vida_max()
	# acampamento do Recife
	await _ir(w.CAIS_PE + Vector2(-200, -100))
	await _foto("br_1_recife")
	# hordas do Lamaçal do Beberibe, guerreiro no modo defesa
	var alvo: Vector2 = Vector2.ZERO
	for s in main.spawns:
		if s["tipo"] == "jacare_papo":
			alvo = s["pos"]
			break
	await _ir(alvo + Vector2(-260, 0), 10)
	p.global_position = alvo + Vector2(-60, 0)
	p.stamina = 0.0
	for i in 50:
		p.vida = p.vida_max()
		p.stamina = 0.0
		await physics_frame
	await _foto("br_2_defesa_lamacal")
	# mangue profundo: os dois fortes
	for s in main.spawns:
		if s["tipo"] == "caranguejo_rei":
			alvo = s["pos"]
			break
	p.stamina = p.stamina_max()
	await _ir(alvo + Vector2(-200, 0), 30)
	await _foto("br_3_mangue_profundo")
	# capibaribe: rio e hordas de caranguejo
	for s in main.spawns:
		if s["tipo"] == "caranguejo_uca":
			alvo = s["pos"]
			break
	await _ir(alvo + Vector2(-350, 0), 30)
	await _foto("br_4_capibaribe")
	# Lagoa dos Jacarés e Manguetown (cada parte com um monstro só) e a trilha de mata entre elas
	for par in [["jacare_papo", "br_4b_lagoa_jacares"], ["homem_caranguejo", "br_4c_manguetown"]]:
		for s in main.spawns:
			if s["tipo"] == par[0]:
				alvo = s["pos"]
				break
		await _ir(alvo + Vector2(-300, 0), 30)
		await _foto(par[1])
	await _ir(w.pontos_fogueira[25] + Vector2(0, 120), 30)
	await _foto("br_4d_entre_partes")
	# mapa aberto: formato do Brasil com Pernambuco
	main.explorado.fill(1)
	main.hud.alternar_mapa()
	main.hud.mapa_zoom = 1000.0
	main.hud.mapa_centro = w.geo(-54.0, -14.0)
	for i in 3:
		await process_frame
	main.hud.queue_redraw()
	await _foto("br_5_mapa_brasil")
	main.hud.mapa_zoom = 13.0
	main.hud.mapa_centro = w.geo(-38.1, -8.4)
	main.hud.queue_redraw()
	await _foto("br_6_mapa_pernambuco")
	main.hud.alternar_mapa()
	quit()
