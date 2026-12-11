extends SceneTree
## Guerreiro lurando na Bahia: conta quantos monstros desistiram (voltaram para casa) enquanto ele juntava.
## godot --headless -s res://tests/lure_guerreiro.gd -- [tipo] [lurar] [segundos] [bonus_vel]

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
	var tipo := args[0] if args.size() > 0 else "carranca"
	var lurar := int(args[1]) if args.size() > 1 else 10
	var segundos := float(args[2]) if args.size() > 2 else 40.0
	var p = main.player
	p.nivel = 300
	p.mochila = {"pocao_vida": 50, "pocao_mana": 200, "carne": 20}
	for id in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar"]:
		p.adicionar_item(id)
	p.trocar_vocacao("guerreiro", "area")
	var c := Vector2.ZERO
	for s in main.spawns:
		if s["tipo"] == tipo:
			c = s["pos"]
			break
	p.global_position = c + Vector2(0, 380)
	main.camera_reset()
	for i in 30:
		await physics_frame
	main.bot.lurar = lurar
	main.bot.raio_area = 3000.0
	p.vida = p.vida_max()
	p.invulneravel = 5.0
	main.bot.ligar()
	var desistiu := {}
	var maior := 0
	var juntando_q := 0
	for i in int(segundos * 60):
		await physics_frame
		p.vida = p.vida_max()
		p.invulneravel = 5.0
		if main.bot.juntando:
			juntando_q += 1
			for e in get_nodes_in_group("inimigos"):
				if e.estado == "voltar" and e.global_position.distance_to(p.global_position) < 1600.0:
					if not desistiu.has(e.get_instance_id()) and OS.get_cmdline_user_args().has("debug"):
						print("desistiu t=%.1f agua_m=%s agua_p=%s vel=%.0f est_p=%s dist=%.0f casa=%.0f ritmo=%.2f" % [i / 60.0, main.world.is_agua(e.global_position), main.world.is_agua(p.global_position), e.get_real_velocity().length(), p.estado, e.global_position.distance_to(p.global_position), e.global_position.distance_to(e.casa), main.bot._ritmo_do_grupo(p)])
					desistiu[e.get_instance_id()] = true
		maior = maxi(maior, main.bot.tamanho_grupo())
		if OS.get_cmdline_user_args().has("debug") and i % 30 == 0 and i > 300 and i < 900:
			var ds := []
			for e in main.bot._perseguidores(p, 900.0):
				ds.append("%d%s" % [int(e.global_position.distance_to(p.global_position)), e.estado.substr(0, 2)])
			print("t=%.1f entrada=%.2f pos=%s %s" % [i / 60.0, p.entrada.length(), p.global_position.round(), ds])
	print("RESULTADO tipo=%s lurar=%d desistiram=%d maior_grupo=%d juntando=%.1fs motivo=%s" % [tipo, lurar, desistiu.size(), maior, juntando_q / 60.0, main.bot.ultimo_motivo])
	quit()
