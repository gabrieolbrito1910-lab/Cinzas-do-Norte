extends SceneTree
## Bot de longe fazendo kite (círculo) numa horda de Pernambuco: mede golpes levados, rolagens e mortes, e tira prints.
## godot --rendering-driver opengl3 -s res://tests/captura_kite.gd -- pasta_saida [arqueiro|mago|guerreiro] [lurar] [bater] [voltar]

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for i in 20:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var voc := args[1] if args.size() > 1 else "arqueiro"
	var lurar := int(args[2]) if args.size() > 2 else 6
	var p = main.player
	p.xp = 0
	p.nivel = 130
	p.mochila = {"pocao_vida": 50, "pocao_mana": 200, "carne": 20}
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar", "arco_fenix", "elmo_fenix", "armadura_fenix", "calca_fenix", "botas_fenix", "capa_fenix",
			"cajado_astral", "chapeu_astral", "manto_astral", "calca_astral", "botas_astrais", "capa_astral"]:
		p.adicionar_item(id)
	p.trocar_vocacao(voc, "area")
	var c := Vector2.ZERO
	for s in main.spawns:
		if s["tipo"] == "caranguejo_uca":
			c = s["pos"]
			break
	p.global_position = c + Vector2(0, 380)
	main.camera_reset()
	for i in 30:
		await physics_frame
	main.bot.lurar = lurar
	main.bot.bater = int(args[3]) if args.size() > 3 else 0
	main.bot.voltar = int(args[4]) if args.size() > 4 else 0
	main.bot.raio_area = 2000.0
	main.bot.ligar()
	var golpes := 0
	var dano := 0.0
	var mortes := 0
	var xp0: int = p.xp
	var andando := 0
	var quadros_grupo := 0
	var rolou := 0
	var dano_feito := 0.0
	var tiros := 0
	var e_ant := ""
	var juntando_q := 0
	for i in 60 * 45:
		var hp0 := 0.0
		for e in get_nodes_in_group("inimigos"):
			if e.visible:
				hp0 += e.vida
		var v0: float = p.vida
		var e0: String = p.estado
		await physics_frame
		if p.estado == "esquiva" and e0 != "esquiva":
			rolou += 1
		if main.bot.juntando:
			juntando_q += 1
		var hp1 := 0.0
		for e in get_nodes_in_group("inimigos"):
			if e.visible:
				hp1 += e.vida
		if hp1 < hp0:
			dano_feito += hp0 - hp1
		if p.estado == "ataque" and e_ant != "ataque":
			tiros += 1
		e_ant = p.estado
		if p.vida < v0 - 1.0:
			golpes += 1
			dano += v0 - p.vida
		p.vida = p.vida_max()
		var atras := 0
		for e in get_nodes_in_group("inimigos"):
			if e.visible and not e.estado in ["parado", "voltar"] and e.global_position.distance_to(p.global_position) < 520.0:
				atras += 1
		if atras >= 2:
			quadros_grupo += 1
			if p.get_real_velocity().length() > 90.0:
				andando += 1
		if i in [60 * 8, 60 * 16, 60 * 24]:
			await _foto("lure_%s_%d" % [voc, i / 60])
	mortes = main.tasks.get("caranguejo_uca", {}).get("feitos", 0) if main.tasks.has("caranguejo_uca") else 0
	print("dano feito %d, tiros %d" % [int(dano_feito), tiros])
	print("KITE %s lurar %d: golpes %d (dano %d), rolagens %d, juntando %ds, XP +%d, mortes(task) %d, andando %d%% com grupo, obstáculos quebrados %d" % [
		voc, lurar, golpes, int(dano), rolou, juntando_q / 60, p.xp - xp0, mortes, int(100.0 * andando / maxf(1, quadros_grupo)), main.obstaculos_quebrados])
	quit()
