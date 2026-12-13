extends SceneTree
## XP por hora do bot no Fácil, Médio e Difícil de uma hunt:
## godot --headless --fixed-fps 60 -s res://tests/hunt_nivel.gd -- monstro vocacao nivel nivel_hunt segundos lurar bater skill modo

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _rodar() -> void:
	for i in 20:
		await process_frame
	var args := OS.get_cmdline_user_args()
	var tipo := args[0]
	var voc := args[1]
	var nivel := int(args[2])
	var nh := int(args[3])
	var segundos := int(args[4])
	var p = main.player
	p.nivel = nivel
	p.xp = root.get_node("Data").xp_para_nivel(nivel)
	p.bencao = true
	p.mochila = {"pocao_vida": 500, "pocao_mana": 500, "carne": 50}
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar", "arco_fenix", "elmo_fenix", "armadura_fenix", "calca_fenix", "botas_fenix", "capa_fenix",
			"cajado_astral", "chapeu_astral", "manto_astral", "calca_astral", "botas_astrais", "capa_astral"]:
		p.adicionar_item(id)
	if args.size() > 10 and args[10] == "ouro":
		for id in root.get_node("Data").pecas_ouro(voc):
			p.adicionar_item(id)
	p.trocar_vocacao(voc, args[9] if args.size() > 9 else "area")
	for sk in p.skills.keys():
		p.skills[sk] = int(nivel * (float(args[8]) if args.size() > 8 else 0.55)) + 20
	p.vida = p.vida_max()
	main.tasks[tipo] = {"etapa": 14, "feitos": 0}
	main.definir_nivel_hunt(tipo, nh)
	main.ir_para_caca(tipo, false)
	for i in 30:
		await physics_frame
	main.bot.lurar = int(args[6]) if args.size() > 6 else 20
	main.bot.bater = int(args[7]) if args.size() > 7 else 15
	main.bot.raio_area = 2000.0
	main.bot.ligar()
	print("equip=", p.equip, " vida=", p.vida_max(), " pos=", p.global_position, " regiao=", main.world.nome_regiao(p.global_position))
	var xp0: int = p.xp
	var abates0: int = main.abates_total(tipo)
	var todos0 := {}
	for k in main.tasks.keys():
		todos0[k] = main.abates_total(k)
	var mortes := 0
	var pocoes0: int = int(p.mochila["pocao_vida"])
	var t := 0.0
	var sem_bicho := 0.0
	var sem_folego := 0.0
	while t < segundos:
		await physics_frame
		t += 1.0 / 60.0
		if OS.get_environment("DEBUG") != "" and int(t * 60) % 300 == 0:
			var perto = get_nodes_in_group("inimigos").filter(func(e): return e.global_position.distance_to(p.global_position) < 700.0)
			print("t=%d xp=%d mana=%d/%d vida=%d perto=%d alvo=%s estado=%s bot=%s" % [t, p.xp - xp0, p.mana, p.mana_max(), p.vida, perto.size(), str(main.bot.get("alvo")), p.estado, str(main.bot.get("fase"))])
		var tem_perto := false
		for e in get_nodes_in_group("inimigos"):
			if e.tipo == tipo and e.global_position.distance_to(p.global_position) < 700.0:
				tem_perto = true
				break
		if not tem_perto:
			sem_bicho += 1.0 / 60.0
		if p.stamina < p.custo_ataque() or main.bot.recarregando:
			sem_folego += 1.0 / 60.0
		if p.estado == "morto":
			mortes += 1
			break
	var xp_h := float(p.xp - xp0) / t * 3600.0
	print("tempo sem fôlego (esperando recarregar): %.0f s (%.0f%%)" % [sem_folego, sem_folego / t * 100.0])
	print("tempo sem %s a 700 px: %.0f s de %.0f s (%.0f%%)" % [tipo, sem_bicho, t, sem_bicho / t * 100.0])
	var outros := {}
	for k in main.tasks.keys():
		var d: int = main.abates_total(k) - int(todos0.get(k, 0))
		if d > 0:
			outros[k] = d
	print("abates por tipo: ", outros)
	print("abates=%d (%.1f por minuto)  xp por abate=%d" % [main.abates_total(tipo) - abates0, float(main.abates_total(tipo) - abates0) / t * 60.0, (p.xp - xp0) / maxi(1, main.abates_total(tipo) - abates0)])
	if mortes > 0:
		print("morreu em %.0f s" % t)
	if OS.get_environment("RELATORIO") != "":
		main.diag._fechar_sessao()
		print(main.diag.relatorio())
	print("RESULTADO %s %s nível %d hunt %s: %.1f kk XP/h em %.0f s, mortes %d, poções %d" % [tipo, voc, nivel, root.get_node("Data").NIVEIS_HUNT[nh]["nome"], xp_h / 1000000.0, t, mortes, pocoes0 - int(p.mochila.get("pocao_vida", 0))])
	quit()
