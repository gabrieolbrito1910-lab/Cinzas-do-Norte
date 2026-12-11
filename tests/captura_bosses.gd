extends SceneTree
## Prints da rodada 11/12: bosses (painel, arenas, magias), nível da hunt nas tasks e mochila cheia.
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_bosses.gd -- /tmp/fotos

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
	p.mochila = {"pocao_vida": 300, "pocao_mana": 300}
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar"]:
		p.adicionar_item(id)
	p.trocar_vocacao("guerreiro", "area")
	var hud = main.hud
	main.bosses_mortos = {"dragao_dourado": main.tempo_jogo - 3600.0 * 5}
	hud.abrir_bosses()
	await _foto("boss_1_painel")
	hud.fechar_painel_npc()
	main.bosses_mortos = {}
	p.nivel = 360
	for id in ["lobisomem_branco", "colosso_cristal", "anjo_caido", "dragao_dourado"]:
		p.vida = p.vida_max()
		p.t_combate = 0.0
		main.entrar_boss(id)
		var boss = null
		for s in main.spawns:
			if s.get("boss", "") == id:
				boss = s["no"]
		p.global_position = boss.global_position + Vector2(-40, 150)
		main.camera_reset()
		for i in 40:
			await physics_frame
		boss.estado = "perseguir"
		boss._magia_boss(p)
		for i in 45:
			p.vida = p.vida_max()
			await physics_frame
		await _foto("boss_2_%s_aviso" % id)
		for i in 30:
			p.vida = p.vida_max()
			await physics_frame
		await _foto("boss_3_%s_impacto" % id)
	main.sair_arena_boss()
	# tasks com o botão do nível
	main.tasks = {"carranca": {"etapa": 9, "feitos": 900}, "bode_sertao": {"etapa": 13, "feitos": 0}, "cangaceiro": {"etapa": 4, "feitos": 100}}
	main.definir_nivel_hunt("bode_sertao", 2)
	hud.abrir_tasks()
	await _foto("boss_4_tasks_nivel")
	hud.fechar_painel_npc()
	# mochila bem cheia
	var n := 0
	for id in dados.ITENS.keys():
		if not "#" in id and id != "punhos":
			p.mochila[id] = 1 + n % 5
			n += 1
			if n > 160:
				break
	hud.alternar_mochila()
	await _foto("boss_5_mochila_cheia")
	quit()
