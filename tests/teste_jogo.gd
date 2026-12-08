extends SceneTree
## Teste automático: roda o jogo sem tela e simula uma partida.
## Uso: godot --headless -s res://tests/teste_jogo.gd

var main: Node
var falhas := 0


func checar(condicao: bool, texto: String) -> void:
	if condicao:
		print("  ok   ", texto)
	else:
		print("  FALHA ", texto)
		falhas += 1


func esperar(quadros: int) -> void:
	for i in quadros:
		await physics_frame


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_rodar.call_deferred()


func _rodar() -> void:
	await esperar(10)
	var p = main.player
	print("Mundo: %d árvores, %d rochas, %d arbustos, %d inimigos" % [main.world.arvores.size(), main.world.rochas.size(), main.arbustos.size(), get_nodes_in_group("inimigos").size()])
	checar(get_nodes_in_group("inimigos").size() > 100, "inimigos criados")
	checar(root.get_node("Data").xp_para_nivel(2) == 100 and root.get_node("Data").xp_para_nivel(5) == 800, "fórmula de XP do Tibia")

	# andar
	var inicio: Vector2 = p.global_position
	p.entrada = Vector2.UP
	await esperar(60)
	p.entrada = Vector2.ZERO
	checar(p.global_position.distance_to(inicio) > 100, "jogador anda com o joystick")

	# esquiva gasta stamina
	var st: float = p.stamina
	p.esquivar()
	checar(p.estado == "esquiva" and p.stamina < st, "esquiva gasta fôlego")
	await esperar(30)

	# luta contra um lobo
	var lobo: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo":
			lobo = e
			break
	p.global_position = lobo.global_position + Vector2(40, 0)
	var xp_antes: int = p.xp
	for i in 40:
		p.stamina = 100
		p.vida = p.vida_max()
		p.atacar()
		await esperar(30)
		if not is_instance_valid(lobo):
			break
	checar(not is_instance_valid(lobo), "lobo morre com ataques")
	checar(p.xp > xp_antes, "ganhou XP (%d)" % p.xp)

	# magia
	var m: float = p.mana
	p.magia()
	checar(p.mana < m, "magia gasta mana")

	# comer
	p.fome = 50
	p.comer()
	checar(p.fome > 50, "comer recupera fome")

	# inimigo ataca
	var esq: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "esqueleto":
			esq = e
			break
	p.global_position = esq.global_position + Vector2(30, 0)
	var v: float = p.vida
	await esperar(150)
	checar(p.vida < v, "esqueleto causa dano (%.0f -> %.0f)" % [v, p.vida])

	# fogueira
	p.global_position = main.fogueiras[1].global_position + Vector2(20, 0)
	await esperar(5)
	p.t_combate = 0
	main.interagir()
	checar(main.fogueiras[1].acesa, "fogueira acesa ao descansar")
	checar(FileAccess.file_exists("user://save.json"), "jogo salvo")

	# morte
	p.adicionar_item("carne", 3)
	p.xp = 1000
	p.nivel = root.get_node("Data").nivel_para_xp(1000)
	p.receber_dano(99999, p.global_position)
	checar(p.estado == "morto", "jogador morre")
	checar(p.xp == 900, "perdeu 10%% da XP (%d)" % p.xp)
	checar(p.mochila.is_empty(), "perdeu a mochila")
	main.hud.morte_ativa = false
	main.renascer()
	checar(p.estado == "normal" and p.global_position.distance_to(p.ponto_renascer) < 5, "renasce na fogueira")

	# mochila pausa o jogo
	p.adicionar_item("espada_ferro", 1)
	main.hud.alternar_mochila()
	checar(paused, "mochila pausa")
	await process_frame
	p.usar_item("espada_ferro")
	checar(p.equip["arma"] == "espada_ferro", "equipa arma")
	p.adicionar_item("escudo_madeira", 1)
	p.usar_item("escudo_madeira")
	checar(p.equip["escudo"] == "escudo_madeira", "equipa escudo")
	p.adicionar_item("arco_curto", 1)
	p.usar_item("arco_curto")
	checar(p.equip["escudo"] == "" and p.mochila.has("escudo_madeira"), "arco de duas mãos guarda o escudo")
	for peca in ["elmo_ferro", "armadura_ferro", "calca_ferro", "botas_ferro", "capa_viajante"]:
		p.adicionar_item(peca, 1)
		p.usar_item(peca)
	checar(p.defesa() == 3 + 7 + 3 + 2 + 1, "defesa soma o set (%d)" % p.defesa())
	main.hud.alternar_mochila()

	# classes de arma: arco e cajado atiram projéteis
	for classe_teste in [["arco_longo", "flecha"], ["cajado_runico", "orbe"]]:
		p.adicionar_item(classe_teste[0], 1)
		p.usar_item(classe_teste[0])
		p.stamina = 100
		p.mana = p.mana_max()
		p.cd_ataque = 0
		p.estado = "normal"
		p.atacar()
		var achou := false
		for filho in main.entidades.get_children():
			if "tipo" in filho and filho.get("tipo") == classe_teste[1]:
				achou = true
		checar(achou, "%s dispara %s" % [classe_teste[0], classe_teste[1]])
		await esperar(20)
	checar(p.poder_magico() >= 10, "cajado rúnico dá magia (%d)" % p.poder_magico())

	# chefe
	var chefe: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.eh_chefe:
			chefe = e
	p.global_position = chefe.global_position + Vector2(0, 120)
	await esperar(20)
	checar(main.chefe_em_combate() != null, "chefe entra em combate")
	for i in 400:
		p.vida = p.vida_max()
		p.stamina = 100
		chefe.receber_dano(50, p.global_position)
		await esperar(1)
		if not is_instance_valid(chefe):
			break
	await esperar(5)
	checar(main.chefe_derrotado, "chefe derrotado")

	print("\nRESULTADO: %s (%d falhas)" % ["PASSOU" if falhas == 0 else "FALHOU", falhas])
	quit(1 if falhas > 0 else 0)
