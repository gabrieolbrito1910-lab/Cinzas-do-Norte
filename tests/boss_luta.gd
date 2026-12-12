extends SceneTree
## Mede a luta contra um boss com o bot: tempo para matar, vida perdida, poções e mortes.
## godot --headless -s res://tests/boss_luta.gd -- boss vocacao nivel segundos [dourado]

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
	var boss := args[0] if args.size() > 0 else "lobisomem_branco"
	var voc := args[1] if args.size() > 1 else "guerreiro"
	var nivel := int(args[2]) if args.size() > 2 else 120
	var segundos := int(args[3]) if args.size() > 3 else 240
	var p = main.player
	p.nivel = nivel
	p.xp = root.get_node("Data").xp_para_nivel(nivel)
	p.mochila = {"pocao_vida": 300, "pocao_mana": 300, "carne": 20}
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar", "arco_fenix", "elmo_fenix", "armadura_fenix", "calca_fenix", "botas_fenix", "capa_fenix",
			"cajado_astral", "chapeu_astral", "manto_astral", "calca_astral", "botas_astrais", "capa_astral"]:
		p.adicionar_item(id)
	if args.size() > 4 and args[4] == "dourado":  # set dourado (todas as vocações)
		for v in ["guerreiro", "arqueiro", "mago"]:
			for id in root.get_node("Data").pecas_ouro(v):
				p.adicionar_item(id)
	p.trocar_vocacao(voc, "single")
	for sk in p.skills.keys():
		p.skills[sk] = int(nivel * 0.55) + 20
	p.vida = p.vida_max()
	main.entrar_boss(boss)
	for i in 30:
		await physics_frame
	var no = null
	for s in main.spawns:
		if s.get("boss", "") == boss:
			no = s["no"]
	main.bot.raio_area = 2000.0
	main.bot.ligar()
	var mortes := 0
	var pocoes0: int = int(p.mochila.get("pocao_vida", 0))
	var t := 0.0
	var vida_boss0: float = no.vida_max
	var menor := 1.0
	var levou := 0.0
	var vida_ant: float = p.vida
	while t < segundos:
		await physics_frame
		t += 1.0 / 60.0
		menor = minf(menor, p.vida / p.vida_max())
		if p.vida < vida_ant:
			levou += vida_ant - p.vida
		vida_ant = p.vida
		if p.estado == "morto":
			mortes += 1
			p.estado = "normal"
			p.vida = p.vida_max()
			p.global_position = main.world.entrada_boss(boss)
			main.bot.ligar()
			vida_ant = p.vida
		if not is_instance_valid(no):
			break
	var restou: float = 0.0 if not is_instance_valid(no) else no.vida / vida_boss0
	print("RESULTADO %s %s nível %d: %s em %.0f s, vida do boss restante %.0f%%, mortes %d, poções %d, vida max %d, dano médio %d, menor vida %.0f%%, dano levado %d (%.0f/s)" % [
		boss, voc, nivel, "MATOU" if restou <= 0.0 else "não matou", t, restou * 100.0, mortes, pocoes0 - int(p.mochila.get("pocao_vida", 0)), p.vida_max(), p.rolar_dano_medio(), menor * 100.0, levou, levou / t])
	quit()
