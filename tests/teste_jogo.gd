extends SceneTree

const Enemy = preload("res://scripts/enemy.gd")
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


func Data_nivel(xp: int) -> int:
	return root.get_node("Data").nivel_para_xp(xp)


func reviver(p) -> void:
	if p.estado == "morto":
		main.hud.morte_ativa = false
		main.renascer()
	p.estado = "normal"


func esperar(quadros: int) -> void:
	for i in quadros:
		await physics_frame


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://notas_dev.json"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://diagnostico.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


var D0: Node


func _rodar() -> void:
	D0 = root.get_node("Data")
	await esperar(10)
	var p = main.player
	main.auto_loot = false   # os testes antigos contam os sacos no chão; o loot automático é testado em _testes_12_12_tarde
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

	# magias por classe
	checar(p.vocacao == "guerreiro" and p.magias() == ["golpe", "cura"], "guerreiro single tem golpe e cura")
	p.vida = 30
	p.mana = p.mana_max()
	var m: float = p.mana
	p.lancar_magia(1)
	checar(p.mana < m and p.vida > 30, "cura do guerreiro gasta mana e cura (%d)" % p.vida)
	var cura_guerreiro: float = p.valor_cura()
	await esperar(80)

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
	p.vida = p.vida_max()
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

	# sede cresce com o nível
	var sede_n1: float = p.sede_max()
	p.nivel = 30
	checar(p.sede_max() > sede_n1 and p.gasto_sede() < p.SEDE_POR_SEG, "sede aguenta mais no nível alto")
	p.nivel = Data_nivel(p.xp)
	# skill de escudo treina ao apanhar com escudo
	p.adicionar_item("escudo_madeira", 1)
	p.usar_item("escudo_madeira")
	var t_escudo: float = float(p.tentativas["escudo"])
	p.invulneravel = 0
	p.receber_dano(1, p.global_position + Vector2(10, 0))
	checar(float(p.tentativas["escudo"]) > t_escudo or p.skills["escudo"] > 10, "skill de escudo treina ao levar dano")
	p.skills["espada"] = 15
	p.tentativas["espada"] = 0
	# morte
	p.adicionar_item("carne", 3)
	p.xp = 1000
	p.nivel = root.get_node("Data").nivel_para_xp(1000)
	p.invulneravel = 0
	checar(p.bencao, "começa com a bênção grátis (nível baixo)")
	p.bencao = false
	p.receber_dano(99999, p.global_position)
	checar(p.estado == "morto", "jogador morre")
	checar(p.xp == 900, "perdeu 10%% da XP (%d)" % p.xp)
	checar(p.mochila.is_empty(), "perdeu a mochila")
	checar(p.skills["espada"] == 14, "skill cai ao morrer (%d)" % p.skills["espada"])
	main.hud.morte_ativa = false
	main.renascer()
	checar(p.estado == "normal" and p.global_position.distance_to(p.ponto_renascer) < 5, "renasce na fogueira")
	checar(p.bencao, "bênção grátis volta depois de renascer (até o nível 80)")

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
	var def_esperada := 0
	for peca in ["elmo_ferro", "armadura_ferro", "calca_ferro", "botas_ferro", "capa_viajante"]:
		def_esperada += int(root.get_node("Data").ITENS[peca].get("defesa", 0))
	checar(p.defesa() == def_esperada and def_esperada > 0, "defesa soma o set (%d)" % p.defesa())
	main.hud.alternar_mochila()

	# ===== vocações e modos =====
	var vida_guerreiro: float = p.vida_max()
	for caso in [["arqueiro", "flecha"], ["mago", "orbe"], ["curandeiro", "orbe"]]:
		p.trocar_vocacao(caso[0], "single")
		p.stamina = 100
		p.mana = p.mana_max()
		p.cd_ataque = 0
		p.estado = "normal"
		checar(p.arma_valida(), "%s equipa arma da vocação (%s)" % [caso[0], p.arma_id()])
		p.atacar()
		var achou := false
		for filho in main.entidades.get_children():
			if "tipo" in filho and filho.get("tipo") == caso[1]:
				achou = true
		checar(achou, "%s dispara %s" % [caso[0], caso[1]])
		await esperar(20)
	checar(p.vida_max() < vida_guerreiro or p.nivel <= 1, "mago tem menos vida que o guerreiro")
	p.trocar_vocacao("arqueiro", "single")
	checar(p.magias() == ["sagrado", "cura_media"], "arqueiro single: sagrado e cura")
	p.estado = "normal"
	p.cd_magia = 0
	p.mana = p.mana_max()
	p.lancar_magia(0)
	var achou_sagrado := false
	for filho in main.entidades.get_children():
		if "tipo" in filho and filho.get("tipo") == "sagrado":
			achou_sagrado = true
	checar(achou_sagrado, "arqueiro lança sagrado")
	# curas: curandeiro > guerreiro > arqueiro > mago
	var curas := {}
	for vc: String in ["guerreiro", "arqueiro", "mago", "curandeiro"]:
		p.trocar_vocacao(vc, "single")
		curas[vc] = p.valor_cura()
	checar(curas["curandeiro"] > curas["guerreiro"] and curas["guerreiro"] > curas["arqueiro"] and curas["arqueiro"] > curas["mago"], "curandeiro cura mais, mago menos")
	# dano de magia: mago > arqueiro > guerreiro = curandeiro
	var danos := {}
	for vc: String in ["guerreiro", "arqueiro", "mago", "curandeiro"]:
		p.trocar_vocacao(vc, "single")
		danos[vc] = float(p.voc()["dano"])
	checar(danos["mago"] > danos["arqueiro"] and danos["arqueiro"] > danos["curandeiro"] and is_equal_approx(danos["guerreiro"], danos["curandeiro"]), "mago é o maior dano")
	# modo área: o giro acerta vários monstros
	p.trocar_vocacao("guerreiro", "area")
	checar(p.magias() == ["giro", "cura"], "guerreiro área tem giro")
	p.global_position = Vector2(1500, 8200)
	var cercado: Array = []
	for e in get_nodes_in_group("inimigos"):
		if not e.eh_chefe and cercado.size() < 4:
			cercado.append(e)
	for i in cercado.size():
		cercado[i].global_position = p.global_position + Vector2.from_angle(i * TAU / 4.0) * 50.0
		cercado[i].vida = 99999.0
	p.estado = "normal"
	p.cd_magia = 0
	p.mana = p.mana_max()
	p.lancar_magia(0)
	var atingidos := 0
	for e in cercado:
		if e.vida < 99999.0:
			atingidos += 1
	checar(atingidos == 4, "giro acerta todos em volta (%d)" % atingidos)
	for e in cercado:
		e.receber_dano(999999, e.global_position)
	p.trocar_vocacao("mago", "area")
	checar(p.magias() == ["explosao", "cura_leve"], "mago área tem explosão")
	p.trocar_vocacao("guerreiro", "single")
	# barra rápida no topo: classe veste o melhor set da mochila e mostra Single/Área
	for peca in ["chapeu_mago", "manto_mago", "calca_mago", "cajado_runico"]:
		p.adicionar_item(peca, 1)
	main.hud._layout()
	var ids_botoes: Array = main.hud.botoes.map(func(b): return b["id"])
	checar(ids_botoes.has("v_guerreiro") and ids_botoes.has("v_arqueiro") and ids_botoes.has("v_mago") and ids_botoes.has("v_curandeiro"), "4 botões de classe no topo")
	main.hud._acionar("v_mago")
	checar(p.vocacao == "mago" and p.arma_id() == "cajado_runico" and p.equip["elmo"] == "chapeu_mago" and p.equip["armadura"] == "manto_mago", "botão Mago veste o set de mago (%s, %s)" % [p.arma_id(), p.equip["armadura"]])
	checar(main.hud.t_modos > 0.0, "aparecem Single e Área")
	main.hud._acionar("m_area")
	checar(p.modo == "area" and main.hud.t_modos == 0.0 and p.magias()[0] == "explosao", "botão Área troca o modo")
	main.hud._acionar("v_guerreiro")
	main.hud._acionar("m_single")
	checar(p.vocacao == "guerreiro" and p.modo == "single" and p.equip["armadura"] == "armadura_ferro" and p.arma_valida(), "botão Guerreiro volta o set de ferro (%s)" % p.arma_id())
	await esperar(30)

	# bosses (11/12): fora do mapa, cada um na sua arena; Guardião e Rei Dourado saíram
	var guardioes := 0
	for e in get_nodes_in_group("inimigos"):
		if e.tipo in ["guardiao", "rei_dourado"]:
			guardioes += 1
	checar(guardioes == 0, "Guardião e Rei Dourado não estão mais no mapa")
	var Db: Node = root.get_node("Data")
	checar(Db.BOSSES.size() == 5 and Db.BOSSES.map(func(x): return int(Db.INIMIGOS[x]["nivel"])) == [100, 200, 300, 350, 500], "5 bosses: níveis 100, 200, 300, 350 e 500")
	var fora_do_mapa := true
	for id_b in Db.BOSSES:
		var c_b: Vector2 = main.world.ARENAS_BOSS[id_b]
		if c_b.y < main.world.ALTURA_ANTIGA or main.world.estado_em(c_b) != "" or main.world.is_agua(c_b) or main.world.arena_boss_em(c_b) != id_b:
			fora_do_mapa = false
	checar(fora_do_mapa, "arenas dos bosses fora do mapa, com chão firme")
	var monstro_comum_na_arena := false
	for s_b in main.spawns:
		if not s_b.has("boss") and main.world.arena_boss_em(s_b["pos"]) != "":
			monstro_comum_na_arena = true
	checar(not monstro_comum_na_arena, "nenhum monstro comum dentro das arenas")
	var nivel_antes_b: int = p.nivel
	p.nivel = 50
	checar(main.entrar_boss("lobisomem_branco") != "", "nível baixo não entra no boss do nível 100")
	p.nivel = 120
	var antes_b: Vector2 = p.global_position
	reviver(p)
	p.t_combate = 0.0
	checar(main.entrar_boss("lobisomem_branco") == "" and main.world.arena_boss_em(p.global_position) == "lobisomem_branco", "entra na arena do Lobisomem Branco")
	await esperar(20)
	var chefe: Node2D = null
	for s_b in main.spawns:
		if s_b.get("boss", "") == "lobisomem_branco":
			chefe = s_b["no"]
	checar(chefe != null and is_instance_valid(chefe), "Lobisomem Branco está na arena")
	# não sai andando: paredes da arena
	p.global_position = main.world.ARENAS_BOSS["lobisomem_branco"] + Vector2(main.world.RAIO_ARENA_BOSS - 60.0, 0)
	p.entrada = Vector2.RIGHT
	await esperar(60)
	p.entrada = Vector2.ZERO
	checar(main.world.arena_boss_em(p.global_position) == "lobisomem_branco", "parede da arena segura o jogador")
	# magia grande do boss: aviso e dano em quem fica dentro
	p.global_position = chefe.global_position + Vector2(0, 200)
	reviver(p)
	chefe.estado = "perseguir"
	var vida_m: float = p.vida
	chefe._magia_boss(p)
	var magias := 0
	for n_m in main.entidades.get_children():
		if n_m.get_script() == load("res://scripts/boss_magia.gd"):
			magias += 1
			n_m.global_position = p.global_position
	await esperar(100)
	checar(magias >= 1 and p.vida < vida_m, "magia do boss avisa e acerta quem fica no círculo (%d magias)" % magias)
	reviver(p)
	p.global_position = chefe.global_position + Vector2(0, 200)   # a magia pode ter matado (renasce no templo)
	chefe.estado = "perseguir"
	checar(main.chefe_em_combate() != null, "boss mostra a barra de vida")
	seed(11)
	chefe.receber_dano(int(chefe.vida) + 10, p.global_position)
	await esperar(5)
	checar(not main.boss_disponivel("lobisomem_branco") and absf(main.tempo_ate_boss("lobisomem_branco") - 3600.0) < 30.0, "boss morto volta em 1 h")
	main.tempo_jogo += 3601.0
	main._checar_volta_dos_chefes()
	var voltou := false
	for s_b in main.spawns:
		if s_b.get("boss", "") == "lobisomem_branco" and s_b["no"] != null and is_instance_valid(s_b["no"]):
			voltou = true
	checar(voltou, "boss volta depois do tempo")
	# portal leva de volta
	p.global_position = main.world.portal_boss("lobisomem_branco")
	await esperar(3)
	checar(main.world.arena_boss_em(p.global_position) == "" and p.global_position.distance_to(antes_b) < 5.0, "portal da arena leva de volta para onde estava")
	p.nivel = nivel_antes_b
	var peca_b: String = Db.peca_aleatoria(4, "arqueiro")
	checar(peca_b != "" and Db.raridade(peca_b) == 4 and (Db.familia_item(peca_b) == "arqueiro" or String(Db.ITENS[peca_b].get("classe", "")) == "arco"), "prêmio do boss é da cor e da vocação (%s)" % peca_b)

	# skills sobem com o uso e aumentam o dano
	p.adicionar_item("espada_curta", 1)
	p.usar_item("espada_curta")
	var dano_antes: int = p.rolar_dano_medio()
	var nivel_espada: int = p.skills["espada"]
	p.treinar("espada", D0.tentativas_skill("espada", nivel_espada) + 1)
	checar(p.skills["espada"] == nivel_espada + 1, "skill de espada sobe com o uso")
	p.skills["espada"] = 40
	checar(p.rolar_dano_medio() > dano_antes, "skill alta dá mais dano (%d -> %d)" % [dano_antes, p.rolar_dano_medio()])
	p.skills["espada"] = nivel_espada + 1

	# papéis dos sets
	var vida_base: float = p.vida_max()
	p.adicionar_item("armadura_sombria", 1)
	p.usar_item("armadura_sombria")
	checar(p.vida_max() > vida_base and p._soma("regen") > 0.5, "set de cavaleiro dá vida e regeneração (%d -> %d)" % [vida_base, p.vida_max()])
	p.adicionar_item("manto_mago", 1)
	p.usar_item("manto_mago")
	checar(p.defesa() < 20 and p._soma("regen_mana") > 0.4 and p.mana_max() > 80, "manto de mago dá mana e regen de mana")

	# Terras Sombrias
	var D = D0
	var tipos_sombrios := {}
	for e in get_nodes_in_group("inimigos"):
		if e.global_position.y < 3000:
			tipos_sombrios[e.tipo] = true
	checar(tipos_sombrios.has("cavaleiro_negro") and tipos_sombrios.has("necromante") and tipos_sombrios.has("golem") and tipos_sombrios.has("lobo_sombrio"), "monstros sombrios no norte (%s)" % ", ".join(tipos_sombrios.keys()))
	var nao_sombrios_no_norte := 0
	for e in get_nodes_in_group("inimigos"):
		if e.global_position.y < 2500 and e.global_position.x < 6000 and not D.INIMIGOS[e.tipo].has("equip") and not e.tipo in ["lobo_sombrio", "golem", "aranha", "minotauro", "ceifador", "gargula", "guardiao"]:
			nao_sombrios_no_norte += 1
	checar(nao_sombrios_no_norte == 0, "só monstros fortes nas Terras Sombrias")
	p.vida = p.vida_max()
	p.global_position = Vector2(3000, 1500)
	main.camera_reset()
	await esperar(120)
	checar(main.nivel_escuro > 0.3, "tela escurece nas Terras Sombrias (%.2f)" % main.nivel_escuro)
	checar(main.foi_explorado(Vector2(3000, 1500)) and not main.foi_explorado(Vector2(100, 100)), "minimapa revela só onde andou")
	# luz
	p.mana = p.mana_max()
	var m_luz: float = p.mana
	p.lancar_luz()
	await esperar(60)
	checar(p.luz_restante > 0.0 and p.mana < m_luz, "luz gasta mana e acende")
	checar(main.vinheta.modulate.a < main.nivel_escuro * 0.5, "luz clareia o escuro")
	checar(main.hud._texto_luz().begins_with("LUZ"), "botão de luz aparece no escuro")
	# os 5 monstros novos existem e dão 700 a 900 de XP
	var novos := {}
	for e in get_nodes_in_group("inimigos"):
		if e.tipo in ["aranha", "minotauro", "bruxa", "ceifador", "gargula"]:
			novos[e.tipo] = int(D.INIMIGOS[e.tipo]["xp"])
	checar(novos.size() == 5, "5 monstros novos no mapa (%s)" % str(novos))
	var faixa_ok := true
	for t in novos.keys():
		if novos[t] < 700 or novos[t] > 900:
			faixa_ok = false
	checar(faixa_ok, "XP dos novos entre 700 e 900")

	# necromante ataca de longe
	var necro: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "necromante":
			necro = e
			break
	reviver(p)
	p.global_position = necro.global_position + Vector2(0, 250)
	p.vida = 99999
	var v_antes: float = p.vida
	var viu_feitico := false
	for i in 300:
		await physics_frame
		for filho in main.entidades.get_children():
			if "hostil" in filho and filho.hostil:
				viu_feitico = true
		if p.vida < v_antes:
			break
	checar(viu_feitico, "necromante lança feitiço")
	checar(p.vida < v_antes, "feitiço acerta o jogador")
	p.vida = p.vida_max()

	# bruxa solta 3 feitiços de uma vez
	var bruxa: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "bruxa":
			bruxa = e
			break
	reviver(p)
	p.vida = 99999
	p.global_position = bruxa.global_position + Vector2(0, 260)
	var max_feiticos := 0
	for i in 300:
		await physics_frame
		var n := 0
		for filho in main.entidades.get_children():
			if "hostil" in filho and filho.hostil:
				n += 1
		max_feiticos = maxi(max_feiticos, n)
		if max_feiticos >= 3:
			break
	checar(max_feiticos >= 3, "bruxa lança rajada de 3 (%d)" % max_feiticos)
	# minotauro faz investida
	var mino: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "minotauro":
			mino = e
			break
	reviver(p)
	p.global_position = mino.global_position + Vector2(0, 150)
	p.vida = 99999
	var v_mino: float = p.vida
	var investiu := false
	for i in 400:
		await physics_frame
		if mino.investindo:
			investiu = true
		if p.vida < v_mino:
			break
	checar(investiu and p.vida < v_mino, "minotauro acerta com investida")
	p.vida = p.vida_max()

	# câmera inclinada liga e desliga
	checar(main.camera_inclinada, "câmera inclinada por padrão")
	main.alternar_camera()
	await esperar(90)
	checar(not main.camera_inclinada and is_equal_approx(main.achatamento, 1.0), "câmera volta para vista de cima")
	main.alternar_camera()

	# save guarda exploração e câmera, e lê save antigo
	main.salvar()
	var dados = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	checar(dados["versao"] == 5 and dados.has("skills") and String(dados["explorado"]).length() > 10, "save guarda a exploração")
	var antigo := FileAccess.open("user://save.json", FileAccess.WRITE)
	antigo.store_string(JSON.stringify({"versao": 2, "xp": 500, "renascer": [1500, 4300], "equip": {"arma": "espada_ferro"}}))
	antigo.close()
	main._carregar()
	checar(p.ponto_renascer == Vector2(1500, 7300), "save antigo desce 3000 px (%s)" % str(p.ponto_renascer))

	# ===== leste, vilas, mercador, tarefas, madeira, construção, pesca =====
	reviver(p)
	p.vida = p.vida_max()
	var D2 = root.get_node("Data")
	var tipos_leste := {}
	for e in get_nodes_in_group("inimigos"):
		if e.global_position.x > 6000:
			tipos_leste[e.tipo] = true
	checar(tipos_leste.has("javali") and tipos_leste.has("urso") and tipos_leste.has("bandido") and tipos_leste.has("bandido_arqueiro") and tipos_leste.has("ent") and tipos_leste.has("homem_peixe"), "monstros do leste (%s)" % ", ".join(tipos_leste.keys()))
	checar(main.npcs.size() >= 6 and main.construcoes.size() >= 10, "vilas com casas e moradores (%d npcs, %d casas)" % [main.npcs.size(), main.construcoes.size()])
	checar(main.world.estradas.size() >= 5 and main.world.is_estrada(Vector2(2950, 7700)), "estradas")

	# montanhas bloqueiam
	p.global_position = Vector2(7000, 3150)
	p.entrada = Vector2.UP
	await esperar(90)
	p.entrada = Vector2.ZERO
	checar(p.global_position.y > 2900, "montanhas bloqueiam a passagem (y=%d)" % p.global_position.y)

	# mercador: vender loot e comprar
	var mercador: Node2D = null
	for n in main.npcs:
		if n.tipo == "mercador":
			mercador = n
			break
	p.global_position = mercador.global_position + Vector2(0, 30)
	await esperar(5)
	checar(main.objeto_proximo()[0] == "npc", "perto do mercador o botão vira FALAR")
	main.interagir()
	checar(main.hud.painel_npc.visible and paused, "mercador abre a loja")
	p.mochila = {"osso": 10, "armadura_ferro": 2, "carne": 2}
	var ganho: int = main.vender_loot()
	checar(ganho == 10 * D2.preco("osso") + D2.preco("armadura_ferro") and p.mochila.has("carne") and not p.mochila.has("osso") and int(p.mochila["armadura_ferro"]) == 1, "vender todo o loot (+%d) mantém a comida e 1 de cada item" % ganho)
	var moedas_antes: int = p.mochila["moedas"]
	checar(main.comprar("pocao_vida") == "" and p.mochila.has("pocao_vida") and p.mochila["moedas"] < moedas_antes, "comprar poção")
	main.hud.fechar_painel_npc()

	# tasks automáticas: 25 lobos dão 20% da XP de cada e a meta sobe para 50
	checar(D0.etapa_task(0) == 25 and D0.etapa_task(1) == 50 and D0.etapa_task(8) == 10000 and D0.etapa_task(9) == 20000, "metas das tasks dobram")
	main.tasks = {"lobo": {"etapa": 0, "feitos": 23}}
	var xp_t: int = p.xp
	var lobos := 0
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo" and lobos < 2:
			lobos += 1
			e.receber_dano(9999, e.global_position)
	await esperar(2)
	var premio_lobo := int(round(25 * int(D0.INIMIGOS["lobo"]["xp"]) * 0.2))
	checar(main.tasks["lobo"]["etapa"] == 1 and main.tasks["lobo"]["feitos"] == 0 and p.xp >= xp_t + premio_lobo, "task conclui, dá XP e sobe para 50 (%d)" % (p.xp - xp_t))
	checar(main.npcs.filter(func(n): return n.tipo == "tarefas").is_empty(), "sem NPC de tarefas")
	# vender tudo: no mercador sempre, na mochila só premium
	p.adicionar_item("osso", 5)
	main.premium = false
	main.hud._vender_tudo_mochila()
	checar(p.mochila.has("osso") and main.hud.modo_painel == "premium", "vender tudo na mochila pede premium")
	main.hud.fechar_painel_npc()
	main.premium = true
	main.hud.alternar_mochila()
	main.hud._vender_tudo_mochila()
	checar(not p.mochila.has("osso"), "premium vende tudo pela mochila")
	main.hud.alternar_mochila()
	main.premium = false
	# wiki abre todas as páginas
	main.hud.abrir_wiki()
	for pg in ["classes", "monstros", "itens", "regioes", "sistemas", "controles"]:
		main.hud.wiki_pagina = pg
		main.hud._atualizar_painel_npc()
	main.hud.wiki_pagina = "monstros"
	main.hud.wiki_detalhe = "lobo"
	main.hud._atualizar_painel_npc()
	main.hud.wiki_pagina = "itens"
	main.hud.wiki_detalhe = "osso"
	main.hud._atualizar_painel_npc()
	await esperar(2)
	checar(main.hud.lista_npc.get_child_count() > 1, "wiki mostra quem dropa")
	main.hud.fechar_painel_npc()
	main.hud.abrir_tasks()
	main.hud.abrir_vocacao()
	main.hud.voc_escolhendo = "mago"
	main.hud._atualizar_painel_npc()
	main.hud.fechar_painel_npc()

	# madeira
	p.adicionar_item("machado_lenhador", 1)
	var arvore: Dictionary = {}
	for a2 in main.world.arvores:
		if a2["tipo"] == "carvalho" and a2["pos"].x < 6000 and a2["pos"].y > 7000:
			arvore = a2
			break
	p.global_position = arvore["pos"] + Vector2(0, arvore["raio"] * 0.5 + 16)
	await esperar(3)
	checar(main.objeto_proximo()[0] == "arvore", "com machado, perto da árvore o botão vira CORTAR")
	var madeira_antes := int(p.mochila.get("madeira", 0))
	for i in 6:
		p.cd_ataque = 0
		p.estado = "normal"
		main.interagir()
	checar(int(p.mochila.get("madeira", 0)) > madeira_antes and float(arvore["toco_ate"]) > 0.0, "árvore cai e dá madeira (%d)" % p.mochila.get("madeira", 0))
	main.tempo_jogo += 400.0
	main.world.rebrotar(main.tempo_jogo)
	checar(float(arvore["toco_ate"]) == 0.0, "árvore volta a crescer")

	# construir casa e descansar nela
	p.mochila["madeira"] = 100
	p.global_position = Vector2(3600, 8300)
	p.direcao = Vector2.UP
	var erro_casa: String = main.construir("casa")
	checar(erro_casa == "" and main.construidas.size() >= 1, "construir casa (%s)" % erro_casa)
	var casa: Node2D = main.construcoes[-1]
	p.global_position = casa.ponto_porta()
	p.t_combate = 0
	await esperar(2)
	checar(main.objeto_proximo()[0] == "casa", "porta da casa: DESCANSAR")
	main.interagir()
	checar(p.ponto_renascer.distance_to(casa.ponto_porta()) < 5, "casa vira ponto de renascer")

	# pesca
	p.mochila["vara_pesca"] = 1
	var lago := Vector2.INF
	for y in range(100, 112):
		for x in range(76, 130):
			var q := Vector2(x * 80 + 40, y * 80 + 40)
			if main.world.is_mar(q):
				lago = q
				break
		if lago != Vector2.INF:
			break
	p.global_position = lago - Vector2(120, 0)
	p.sede = p.sede_max()
	var achou_agua := false
	for i in 40:
		p.global_position += Vector2(5, 0)
		await esperar(1)
		var o: Array = main.objeto_proximo()
		if not o.is_empty() and o[0] == "pescar":
			achou_agua = true
			break
	checar(achou_agua, "perto do mar com vara: PESCAR")
	var pesca_antes: float = float(p.tentativas["pesca"]) + p.skills["pesca"] * 1000
	main.interagir()
	checar(p.estado == "pescando", "começa a pescar")
	await esperar(300)
	checar(float(p.tentativas["pesca"]) + p.skills["pesca"] * 1000 > pesca_antes and p.estado == "normal", "pesca termina e treina a skill")

	# save guarda construções, tasks e vocação
	p.trocar_vocacao("guerreiro", "area")
	main.salvar()
	var dados2 = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	checar(dados2["construidas"].size() >= 1 and dados2["tasks"].has("lobo") and dados2["vocacao"] == "guerreiro" and dados2["modo"] == "area", "save guarda construções, tasks e vocação")
	p.trocar_vocacao("guerreiro", "single")

	# ===== bot de caça =====
	reviver(p)
	p.mochila = {"pocao_vida": 5, "carne": 3}
	p.limpar_equipamento()
	p.equip["arma"] = "espada_ferro"
	p.xp = 5000
	p.nivel = Data_nivel(5000)
	p.vida = p.vida_max()
	var lobo_bot: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo" and is_instance_valid(e) and not e.is_queued_for_deletion():
			lobo_bot = e
			break
	p.global_position = lobo_bot.global_position + Vector2(0, 220)
	main.camera_reset()
	await esperar(5)
	main.bot.ligar()
	var xp_bot: int = p.xp
	for i in 60 * 25:
		await physics_frame
		if p.xp > xp_bot + 30:
			break
	checar(p.xp > xp_bot, "bot caça sozinho e ganha XP (+%d)" % (p.xp - xp_bot))
	checar(p.estado != "morto", "bot sobrevive")
	main.bot.desligar()
	checar(not main.bot.ativo, "bot desliga")

	# bot: cura com magia, usa a magia de ataque e deixa o fôlego encher antes de bater de novo
	reviver(p)
	p.mochila = {}
	p.global_position = lobo_bot.global_position + Vector2(0, 220) if is_instance_valid(lobo_bot) else p.global_position
	main.bot.ligar()
	p.mana = p.mana_max()
	p.vida = p.vida_max() * 0.6
	p.cd_magia = 0.0
	var vida_antes: float = p.vida
	await physics_frame
	await physics_frame
	checar(p.vida > vida_antes, "bot usa a magia de cura com 60% de vida")
	p.vida = p.vida_max()
	var magia_usada := false
	var esperou_encher := false
	var viu_vazio := false
	var bateu_antes_de_encher := false
	for i in 60 * 20:
		var mana_antes: float = p.mana
		var cd_antes: float = p.cd_magia
		var st_antes: float = p.stamina
		await physics_frame
		p.vida = p.vida_max()
		if p.cd_magia > cd_antes + 0.1 and p.mana < mana_antes - 1.0:
			magia_usada = true
		if main.bot.recarregando:
			viu_vazio = true
			if p.stamina < st_antes - 1.0 and p.estado == "ataque":
				bateu_antes_de_encher = true
		elif viu_vazio:
			esperou_encher = true
		if magia_usada and esperou_encher:
			break
	checar(magia_usada, "bot usa a magia de ataque")
	checar(viu_vazio and esperou_encher and not bateu_antes_de_encher, "bot espera o fôlego encher antes de atacar de novo")
	main.bot.desligar()

	# bot lurando: junta 3 monstros antes de bater
	reviver(p)
	p.mochila = {"pocao_vida": 5}
	if is_instance_valid(lobo_bot):
		p.global_position = lobo_bot.global_position + Vector2(0, 220)
	main.bot.lurar = 3
	main.bot.ligar()
	checar(main.bot.juntando, "bot com lurar 3 começa juntando")
	var bateu_cedo := false
	var juntou := 0
	var parou_de_juntar := false
	for i in 60 * 40:
		var vidas := {}
		for e in get_nodes_in_group("inimigos"):
			if e.visible:
				vidas[e] = e.vida
		await physics_frame
		p.vida = p.vida_max()
		if main.bot.juntando:
			for e in vidas:
				if is_instance_valid(e) and e.vida < vidas[e] - 0.5:
					bateu_cedo = true
			juntou = maxi(juntou, main.bot.tamanho_grupo())
		else:
			# o grupo pode fechar no mesmo quadro em que o bot para de juntar
			juntou = maxi(juntou, main.bot.tamanho_grupo())
			parou_de_juntar = true
			break
	checar(parou_de_juntar and juntou >= 2, "bot lurando junta o grupo e depois ataca (%d monstros, %s)" % [juntou, main.bot.ultimo_motivo])
	checar(not bateu_cedo, "bot não bate enquanto junta")
	var xp_lure: int = p.xp
	for i in 60 * 20:
		await physics_frame
		p.vida = p.vida_max()
		if p.xp > xp_lure:
			break
	checar(p.xp > xp_lure, "bot mata o grupo que juntou")
	main.bot.desligar()
	main.bot.lurar = 1

	# ----- 10/12: círculo de caça, mesmo bioma, destravar, loot e compra em quantidade -----
	reviver(p)
	p.vida = p.vida_max()
	var B = main.bot
	var area_antes: float = B.raio_area
	B.raio_area = 500.0
	p.global_position = main.world.inicio
	B.ligar()
	checar(B.regiao == main.world.nome_regiao(main.world.inicio), "bot guarda a região onde foi ligado (%s)" % B.regiao)
	checar(B.na_area(main.world.inicio + Vector2(200, 0)) and not B.na_area(main.world.inicio + Vector2(700, 0)), "círculo de caça de 50 m")
	checar(not B.na_area(Vector2(20000, 7500)), "fora do bioma não conta")
	B.proxima_area()
	checar(B.raio_area == 800.0, "trocar o círculo vai para a próxima opção")
	B.desligar()
	# preso atrás de algo enquanto lura: contorna e depois desiste daquele monstro
	var quieto: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo" and e.estado == "parado" and not e.is_queued_for_deletion():
			quieto = e
			break
	B.raio_area = 2000.0
	B.lurar = 3
	p.global_position = quieto.global_position + Vector2(0, 520)
	await esperar(3)
	B.ligar()
	var fixo: Vector2 = p.global_position
	var contornou := false
	for i in 60 * 4:
		await physics_frame
		p.global_position = fixo     # simula um monstro na frente que não deixa passar
		var direto: Vector2 = (quieto.global_position - fixo).normalized() if is_instance_valid(quieto) else Vector2.ZERO
		if p.entrada != Vector2.ZERO and direto != Vector2.ZERO and absf(p.entrada.dot(direto)) < 0.6:
			contornou = true
	checar(contornou, "bot preso tenta contornar pelo lado")
	checar(B.ignorados.size() > 0 or not B.juntando, "bot preso deixa o monstro de lado (não fica tentando para sempre)")
	B.desligar()
	B.lurar = 1
	B.raio_area = area_antes
	# loot a 500 px com monstro por perto: o bot pega antes
	reviver(p)
	p.global_position = main.world.inicio + Vector2(0, -200)
	var saco_t = load("res://scripts/loot_bag.gd").new()
	saco_t.main = main
	saco_t.itens = {"pocao_vida": 1}
	saco_t.position = p.global_position + Vector2(450, 0)
	main.entidades.add_child(saco_t)
	B.ligar()
	for i in 60 * 6:
		await physics_frame
		if not is_instance_valid(saco_t):
			break
	checar(not is_instance_valid(saco_t), "bot vai buscar o loot a 450 px")
	B.desligar()
	# comprar em quantidade
	p.mochila["moedas"] = 1000
	var preco_pv: int = D0.preco_compra("pocao_vida")
	var antes_pv: int = int(p.mochila.get("pocao_vida", 0))
	main.comprar("pocao_vida", 10)
	checar(int(p.mochila.get("pocao_vida", 0)) == antes_pv + 10 and p.mochila["moedas"] == 1000 - preco_pv * 10, "compra 10 poções de uma vez")
	p.mochila["moedas"] = preco_pv * 3
	main.comprar("pocao_vida", 50)
	checar(main.comprados == 3, "sem moedas para 50: compra o que dá (3)")
	# armadura cai na Planície de Neve
	var tem_arm := false
	for linha in D0.INIMIGOS["yeti_gelo" if D0.INIMIGOS.has("yeti_gelo") else "yeti"]["loot"]:
		if D0.ITENS[linha[0]].get("slot", "") == "armadura":
			tem_arm = true
	checar(tem_arm, "yeti deixa armadura")
	# ícones novos e painéis separados
	var ids_novos: Array = main.hud.botoes.map(func(b): return b["id"])
	checar(ids_novos.has("habilidades") and ids_novos.has("bot") and ids_novos.has("bencao") and ids_novos.has("wiki"), "ícones de skills, bot, bênção e wiki na tela")
	main.hud._acionar("habilidades")
	checar(main.hud.modo_painel == "habilidades" and main.hud.painel_npc.visible, "ícone de skills abre o painel")
	main.hud.fechar_painel_npc()
	main.hud._acionar("bot")
	checar(main.hud.modo_painel == "bot" and main.hud.lista_npc.get_child_count() >= 5, "ícone do bot abre as opções do bot")
	main.hud.fechar_painel_npc()
	paused = false

	# monstros agrupáveis: atravessam uns aos outros, mas se espalham de leve
	var dupla: Array = []
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo" and not e.is_queued_for_deletion() and e != lobo_bot:
			dupla.append(e)
			if dupla.size() == 2:
				break
	checar(dupla[0].collision_mask & 4 == 0, "monstro não colide com monstro")
	reviver(p)
	p.global_position = dupla[0].global_position + Vector2(300, 0)
	dupla[1].global_position = dupla[0].global_position
	await esperar(90)
	p.vida = p.vida_max()
	checar(dupla[0].global_position.distance_to(dupla[1].global_position) > 4.0, "monstros no mesmo ponto se espalham (%.0f px)" % dupla[0].global_position.distance_to(dupla[1].global_position))

	# ===== Ilha Esquecida =====
	reviver(p)
	p.vida = p.vida_max()
	var D3 = root.get_node("Data")
	var W = main.world
	var no_chao := {}
	var em_cima := {}
	var horda_norte := 0
	for s in main.spawns:
		if W.ILHA.has_point(s["pos"]):
			no_chao[s["tipo"]] = true
			if s["pos"].y < 6000:
				horda_norte += 1
		elif W.ANDAR_CIMA.has_point(s["pos"]):
			em_cima[s["tipo"]] = true
	checar(no_chao.has("lagarto_guerreiro") and no_chao.has("serpente") and no_chao.has("draconato") and no_chao.has("brutamontes"), "andar 0 com os 4 monstros corpo a corpo")
	checar(horda_norte >= 150, "infestação no norte do andar 0 (%d monstros)" % horda_norte)
	checar(em_cima.has("xama_lagarto") and em_cima.has("vigia_arcano") and em_cima.has("dragao_jovem") and em_cima.has("lich"), "andar de cima com os 4 atiradores")
	var xp_ok := true
	for t in no_chao.keys():
		var x: int = D3.INIMIGOS[t]["xp"]
		if x < 1800 or x > 3200 or D3.INIMIGOS[t].get("distancia", false):
			xp_ok = false
	for t in em_cima.keys():
		var x: int = D3.INIMIGOS[t]["xp"]
		if x < 3400 or x > 5000 or not D3.INIMIGOS[t].get("distancia", false):
			xp_ok = false
	checar(xp_ok, "andar 0: 1800-3200 XP corpo a corpo; andar de cima: 3400-5000 XP à distância")

	# barqueiro cobra e leva
	var barqueiro: Node2D = null
	for n in main.npcs:
		if n.tipo == "barqueiro" and n.global_position.x < 10800:
			barqueiro = n
	checar(barqueiro != null, "barqueiro no Porto")
	p.mochila = {"moedas": 500}
	checar(main.viajar(true) != "" and p.mochila["moedas"] == 500, "sem dinheiro não viaja")
	p.mochila["moedas"] = 1500
	checar(main.viajar(true) == "" and p.mochila["moedas"] == 500 and W.na_ilha(p.global_position), "paga 1000 e chega na ilha")
	# não dá para atravessar o mar a pé
	p.global_position = Vector2(W.ILHA.position.x + 300, 7000)
	p.entrada = Vector2.LEFT
	await esperar(120)
	p.entrada = Vector2.ZERO
	checar(p.global_position.x > W.LIMITE_MAR + 500, "mar bloqueia a volta a pé (x=%d)" % p.global_position.x)
	# escadas
	var escada: Vector2 = W.ESCADAS[1][0]
	p.global_position = escada
	await esperar(2)
	checar(main.objeto_proximo()[0] == "subir", "escada: SUBIR")
	main.interagir()
	checar(W.no_andar_cima(p.global_position), "subiu para as ruínas")
	p.global_position = W.ESCADAS[1][1]
	await esperar(2)
	main.interagir()
	checar(W.na_ilha(p.global_position), "desceu para o andar 0")
	# volta pelo barqueiro da ilha
	p.global_position = W.CAIS_ILHA
	checar(main.viajar(false) == "" and p.global_position.distance_to(W.CAIS_PORTO) < 5, "volta ao Porto por 100")


	# ===== microfone do desenvolvedor =====
	reviver(p)
	var notas = main.hud.notas_dev
	main.hud.abrir_microfone()
	checar(notas.visible and paused, "microfone abre e pausa o jogo")
	notas.caixa.text = "O lobo está forte demais no começo"
	notas.salvar_nota_da_caixa()
	checar(notas.notas.size() == 1 and notas.caixa.text == "", "salva a nota ditada")
	checar(String(notas.notas[0]["contexto"]).contains("nível") and String(notas.notas[0]["contexto"]).contains("versão"), "nota leva o contexto (%s)" % notas.notas[0]["contexto"])
	notas.caixa.text = "Ideia: cavalo para andar mais rápido"
	notas.fechar()
	checar(not notas.visible and not paused and notas.notas.size() == 2, "fechar não perde o que foi ditado")
	var url: String = notas.url_github()
	checar(url.begins_with("https://github.com/gabrieolbrito1910-lab/Cinzas-do-Norte/issues/new?labels=nota-dev") and url.contains("cavalo"), "endereço do GitHub com as notas")
	checar(notas.pendentes().size() == 2, "duas notas esperando envio")
	var recarregadas = load("res://scripts/notas_dev.gd").new()
	recarregadas.carregar()
	checar(recarregadas.notas.size() == 2, "notas ficam salvas no aparelho")
	recarregadas.free()

	# ===== pacote 10/12: raridade, item melhor, modo área com vida, teleporte premium, relógio real =====
	var ilha2 := ["lagarto_guerreiro", "serpente", "draconato", "brutamontes", "xama_lagarto", "vigia_arcano", "dragao_jovem", "lich"]
	var ilha3 := ["lobo_glacial", "yeti", "minotauro_gelo", "golem_cristal", "gargula_gelo", "feiticeira_gelo", "lich_gelo", "dragao_gelo"]
	var brasil := ["caranguejo_uca", "guaiamum", "jacare_papo", "homem_caranguejo", "perna_cabeluda", "caranguejo_rei",
		"bode_sertao", "cangaceiro", "lobo_guara", "carranca", "garimpeiro", "curupira", "caipora",
		"tatu_ferro", "onca_pintada", "minerador", "mula_sem_cabeca", "saci", "alma_penada", "pisadeira"]
	var cores_brasil := {}
	var cores_ilha3 := {}
	var max_continente := 0
	var cores_ilha := {}
	var laranja := false
	for tipo in D.INIMIGOS.keys():
		for l in D.INIMIGOS[tipo]["loot"]:
			if not D.equipavel(l[0]):
				continue
			var r: int = D.raridade(l[0])
			if tipo in brasil:
				cores_brasil[r] = true
				continue
			if tipo in ilha3:
				cores_ilha3[r] = true
				continue
			laranja = laranja or r >= 4
			if tipo in ilha2:
				cores_ilha[r] = true
			else:
				max_continente = maxi(max_continente, r)
	checar(max_continente == 2, "continente dropa no máximo azul (%d)" % max_continente)
	checar(cores_ilha.has(1) and cores_ilha.has(2) and cores_ilha.has(3) and not cores_ilha.has(0), "ilha 2 dropa verde, azul e roxo (%s)" % str(cores_ilha.keys()))
	checar(not laranja, "laranja não cai fora da ilha 3 e do Brasil")
	checar(cores_brasil.keys() == [4], "Pernambuco, Bahia e Minas dropam só laranja (%s)" % str(cores_brasil.keys()))
	checar(cores_ilha3.has(3) and cores_ilha3.has(4) and cores_ilha3.size() == 2, "ilha 3 dropa roxo e laranja (%s)" % str(cores_ilha3.keys()))
	checar(D.raridade("armadura_ferro") == 0 and D.raridade("gibao_cacador") == 1 and D.raridade("manto_druida") == 2 and D.raridade("armadura_draconica") == 3, "ferro branco, caçador verde, druida azul, dracônico roxo")
	# 12 sets: 3 por cor (guerreiro, arqueiro, mago); a mesma cor tem a mesma força e cada cor é mais forte que a anterior
	var sets12 := {0: [["elmo_ferro", "armadura_ferro", "calca_ferro", "botas_ferro", "capa_ferro"], ["capuz_couro", "armadura_couro", "calca_couro", "botas_couro", "capa_viajante"], ["chapeu_aprendiz", "manto_aprendiz", "calca_aprendiz", "botas_aprendiz", "capa_aprendiz"]],
		1: [["elmo_barbaro", "armadura_barbaro", "calca_barbaro", "botas_barbaro", "capa_barbaro"], ["capuz_cacador", "gibao_cacador", "calca_cacador", "botas_cacador", "capa_cacador"], ["chapeu_mago", "manto_mago", "calca_mago", "botas_mago", "capa_mago"]],
		2: [["capuz_sombrio", "armadura_sombria", "calca_sombria", "botas_sombrias", "capa_sombria"], ["elmo_escamas", "armadura_escamas", "calca_escamas", "botas_escamas", "capa_escamas"], ["capuz_druida", "manto_druida", "calca_druida", "botas_druida", "capa_druida"]],
		3: [["elmo_draconico", "armadura_draconica", "calca_draconica", "botas_draconicas", "capa_draconica"], ["elmo_vento", "armadura_vento", "calca_vento", "botas_vento", "capa_vento"], ["chapeu_arcano", "manto_arcano", "calca_arcana", "botas_arcanas", "capa_arcana"]]}
	var forca_ant := [0.0, 0.0, 0.0]
	var sets_ok := true
	for cor_s in 4:
		for k in 3:
			var soma := 0.0
			for id_s in sets12[cor_s][k]:
				sets_ok = sets_ok and D.ITENS.has(id_s) and D.raridade(id_s) == cor_s
				soma += p.nota_item(id_s, ["guerreiro", "arqueiro", "mago"][k])
			sets_ok = sets_ok and soma > forca_ant[k] * 1.25
			forca_ant[k] = soma
	checar(sets_ok, "12 sets completos, cada cor mais forte que a anterior")
	var guardados_caem := false
	for tipo in D.INIMIGOS.keys():
		for l in D.INIMIGOS[tipo]["loot"]:
			if D.ITENS.get(l[0], {}).get("guardado", false):
				guardados_caem = true
	checar(not guardados_caem, "Cinzas, necromante e bruxa não caem mais (guardados)")
	# aviso de item melhor
	reviver(p)
	p.trocar_vocacao("guerreiro", "single")
	p.limpar_equipamento()
	p.equip["arma"] = "espada_curta"
	main.hud.aviso_item = ""
	p.adicionar_item("espada_draconica")
	p.checar_melhor_item("espada_draconica")
	checar(p.equip["arma"] == "espada_draconica", "item melhor da vocação veste sozinho (set travado)")
	p.adicionar_item("espada_curta")
	p.checar_melhor_item("espada_curta")
	checar(p.equip["arma"] == "espada_draconica", "item pior não troca")
	# modo área: mago troca 1 ou 2 peças por vida
	p.limpar_equipamento()
	p.mochila = {}
	for it in ["cajado_arcano", "chapeu_arcano", "manto_arcano", "calca_arcana", "botas_arcanas", "capa_arcana",
			"elmo_draconico", "armadura_draconica", "calca_draconica", "botas_draconicas"]:
		p.adicionar_item(it)
	p.trocar_vocacao("mago", "single")
	var vida_single: int = p.vida_max()
	checar(p.equip["armadura"] == "manto_arcano", "mago single veste o set arcano")
	main.hud.escolher_modo_rapido("area")
	var vida_area: int = p.vida_max()
	var pecas_vida := 0
	for slot in D.SLOTS:
		if String(p.equip[slot]).contains("draconic"):
			pecas_vida += 1
	checar(pecas_vida >= 1 and pecas_vida <= 2 and vida_area > vida_single, "mago área veste %d peça(s) de vida (vida %d -> %d)" % [pecas_vida, vida_single, vida_area])
	checar(p.equip["arma"] == "cajado_arcano", "modo área mantém a arma")
	main.hud.escolher_modo_rapido("single")
	checar(p.equip["armadura"] == "manto_arcano", "voltar ao single devolve o set de mago")
	# teleporte premium
	p.t_combate = 0.0
	p.global_position = main.world.inicio
	main.premium = false
	checar(main.hud._texto_teleporte() == "" and main.teleporte_premium("ilha") != "", "sem premium não há teleporte")
	main.premium = true
	checar(main.hud._texto_teleporte() == "TELEPORT", "botão TELEPORT com premium")
	main.hud.abrir_teleporte()
	checar(main.hud.modo_painel == "teleporte" and main.hud.lista_npc.get_child_count() >= 5, "TELEPORT abre a lista de destinos")
	main.hud.fechar_painel_npc()
	checar(main.teleporte_premium("ilha3") == "" and main.world.na_ilha3(p.global_position), "vai direto do continente para a ilha 3")
	checar(main.destino_teleporte_atual() == "ilha3", "lista marca a ilha 3 como \"você está aqui\"")
	p.t_combate = 3.0
	checar(main.teleporte_premium("porto") != "", "não teleporta em combate")
	p.t_combate = 0.0
	checar(main.teleporte_premium("ilha") == "" and main.world.na_ilha(p.global_position), "vai para a ilha 2")
	checar(main.teleporte_premium("vila_bosque") == "" and main.world.nome_regiao(p.global_position) != "", "vai para a Vila do Bosque")
	checar(main.teleporte_premium("porto") == "" and p.global_position.distance_to(main.world.CAIS_PORTO) < 5, "volta ao Porto")
	# comer sozinho
	p.mochila["carne"] = 3
	p.mochila["frutas"] = 2
	p.fome = 50.0
	p.t_auto_comer = 0.0
	p._auto_comer()
	checar(p.fome > 50.0 and int(p.mochila.get("carne", 0)) == 2, "come sozinho com fome (carne, a que mais mata a fome)")
	p.fome = 95.0
	p.sede = p.sede_max() * 0.2
	p.t_auto_comer = 0.0
	p._auto_comer()
	checar(int(p.mochila.get("frutas", 0)) == 1, "com sede come frutas (matam a sede)")
	p.t_auto_comer = 0.0
	var carne_antes := int(p.mochila.get("carne", 0))
	p.sede = p.sede_max()
	p._auto_comer()
	checar(int(p.mochila.get("carne", 0)) == carne_antes, "sem fome nem sede não come")
	p.auto_comer = false
	p.fome = 20.0
	p.t_auto_comer = 0.0
	p._auto_comer()
	checar(p.fome == 20.0, "auto comer desligado não come")
	p.auto_comer = true
	p.fome = 100.0
	# loot vai para a lista pequena, não para o meio da tela
	var msgs_antes: int = main.hud.mensagens.size()
	main.hud.loot({"carne": 2, "moedas": 15})
	checar(main.hud.lista_loot.size() >= 1 and main.hud.mensagens.size() == msgs_antes, "loot aparece na lista pequena, não no meio")
	# relógio real: o boss volta mesmo com o jogo fechado
	main.bosses_mortos = {"lobisomem_branco": main.tempo_jogo}
	main.salvar()
	var txt := FileAccess.get_file_as_string("user://save.json")
	var dados_s: Dictionary = JSON.parse_string(txt)
	dados_s["relogio"] = float(dados_s["relogio"]) - 3600.0 - 10.0  # "fechou" há 1 h
	var arq := FileAccess.open("user://save.json", FileAccess.WRITE)
	arq.store_string(JSON.stringify(dados_s))
	arq.close()
	main._carregar()
	checar(main.boss_disponivel("lobisomem_branco"), "boss volta com o tempo passado com o jogo fechado")
	checar(main.premium, "premium continua ligado depois de carregar")

	# --- notas do microfone 09/12 ---
	# auto poção de mana
	p.estado = "normal"
	p.mochila = {"pocao_mana": 3}
	p.auto_mana = true
	p.mana = p.mana_max() * 0.2
	p.t_auto_mana = 0.0
	p._auto_pocao_mana()
	checar(int(p.mochila.get("pocao_mana", 0)) == 2, "auto mana bebe uma poção com mana baixa")
	p._auto_pocao_mana()
	checar(int(p.mochila.get("pocao_mana", 0)) == 2, "auto mana espera 1 s entre poções")
	p.auto_mana = false
	p.t_auto_mana = 0.0
	p._auto_pocao_mana()
	checar(int(p.mochila.get("pocao_mana", 0)) == 2, "auto mana desligada não bebe")
	p.auto_mana = true
	checar(D.MULT_SINGLE > 1.0, "single ganhou bônus de dano (x%.2f)" % D.MULT_SINGLE)
	# vender tudo com regras por cor
	main.venda_regras = D.VENDA_PADRAO.duplicate()
	p.equip["arma"] = "espada_draconica"
	p.mochila = {"espada_draconica": 2, "elmo_draconico": 1, "espada_ferro": 2, "elmo_escamas": 1, "osso": 5, "pocao_vida": 2}
	var venda: Dictionary = main.itens_para_vender()
	checar(int(venda.get("espada_draconica", 0)) == 2, "roxo repetido: vende as 2 da mochila (uma está vestida)")
	checar(not venda.has("elmo_draconico") and not venda.has("elmo_escamas"), "padrão: item único de qualquer cor fica")
	checar(int(venda.get("espada_ferro", 0)) == 1 and venda.has("osso"), "branco repetido vende 1 e fica 1; materiais vendem")
	checar(not venda.has("pocao_vida"), "poções ficam")
	main.trocar_regra_venda(2)  # azul: repetidos -> guardar
	main.trocar_regra_venda(2)  # azul: guardar -> tudo
	checar(main.venda_regras[2] == "tudo" and main.itens_para_vender().has("elmo_escamas"), "azul 'vende todos' vende o único")
	main.trocar_regra_venda(3)  # roxo: repetidos -> guardar
	checar(not main.itens_para_vender().has("espada_draconica"), "roxo 'não vende' guarda tudo")
	main.regra_venda_todas("repetidos")
	checar(main.venda_regras == D.VENDA_PADRAO, "botão 'todas: só repetidos'")
	# bênção (paga: acima do nível 80)
	var nivel_antes: int = p.nivel
	p.nivel = 90
	p.t_combate = 0.0
	p.bencao = false
	var preco_b: int = D.preco_bencao(p.nivel)
	p.mochila = {"moedas": preco_b - 1}
	checar(main.comprar_bencao() != "" and not p.bencao, "sem moedas não compra bênção")
	p.mochila = {"moedas": preco_b + 10, "espada_draconica": 1}
	p.t_combate = 3.0
	checar(main.comprar_bencao() == "" and p.bencao and int(p.mochila["moedas"]) == 10, "compra bênção em combate por %d moedas" % preco_b)
	p.t_combate = 0.0
	main.salvar()
	main._carregar()
	checar(p.bencao, "bênção continua depois de carregar")
	var xp_bencao: int = p.xp
	main.jogador_morreu()
	checar((p.mochila.has("espada_draconica") or p.set_travado("guerreiro").get("arma", "") == "espada_draconica") and p.mochila.has("moedas"), "bênção protege mochila e equipamento")
	checar(not p.bencao and p.xp <= xp_bencao, "bênção some na morte e a XP cai")
	main.jogador_morreu()
	checar(p.mochila.is_empty(), "sem bênção a mochila cai")
	p.nivel = 90
	main.renascer()
	checar(not p.bencao, "acima do nível 80 a bênção não volta sozinha")
	p.nivel = nivel_antes

	# ----- 09/12 noite: bênção grátis, forja, arma por skill, bot, contorno -----
	checar(D.preco_bencao(80) == 0 and D.preco_bencao(81) > 0, "bênção grátis até o nível 80")
	# forja
	checar(D.ITENS.has("espada_ferro#1") and not D.ITENS.has("espada_ferro#2"), "branco forja até 1 estrela")
	checar(D.ITENS.has("espada_draconica#4") and not D.ITENS.has("espada_draconica#5"), "roxo forja até 4 estrelas")
	checar(int(D.ITENS["espada_draconica#2"]["dano"]) > int(D.ITENS["espada_draconica#1"]["dano"]) and int(D.ITENS["espada_draconica#1"]["dano"]) > int(D.ITENS["espada_draconica"]["dano"]), "cada estrela dá mais dano")
	checar(D.raridade("espada_draconica#3") == 3 and D.estrelas("espada_draconica#3") == 3, "item forjado mantém a cor")
	p.mochila = {"elmo_escamas": 2}
	var ganho_f: int = main.desmanchar("elmo_escamas")
	checar(ganho_f == D.DESMANCHE[2] and int(p.mochila.get("moeda_forja", 0)) == ganho_f and int(p.mochila["elmo_escamas"]) == 1, "desmanchar azul dá %d moedas de forja" % ganho_f)
	checar(main.forjar("elmo_escamas", false) != "", "sem minério não forja")
	var custo_f: Array = D.custo_forja("elmo_escamas")
	p.mochila["minerio_ferro"] = int(custo_f[0])
	p.mochila["moeda_forja"] = int(custo_f[1])
	checar(main.forjar("elmo_escamas", false) == "" and p.mochila.has("elmo_escamas#1") and not p.mochila.has("elmo_escamas") and not p.mochila.has("minerio_ferro"), "forja 1 estrela na mochila")
	p.equip["arma"] = "espada_draconica#3"
	p.mochila = {"minerio_ferro": 999, "moeda_forja": 999}
	checar(main.forjar("espada_draconica#3", true) == "" and p.equip["arma"] == "espada_draconica#4", "forja a arma vestida")
	checar(main.forjar("espada_draconica#4", true) != "", "não passa do máximo")
	checar(not main.itens_para_vender().has("minerio_ferro"), "vender tudo não vende minério nem moedas de forja")
	main.salvar()
	main._carregar()
	checar(p.equip["arma"] == "espada_draconica#4", "item forjado fica no save")
	# minério cai dos monstros
	main.auto_loot = false
	var achou_minerio := false
	for k in 40:
		var lobo_m = Enemy.new()
		lobo_m.main = main
		lobo_m.configurar("lobo", p.global_position + Vector2(600, 0))
		main.entidades.add_child(lobo_m)
		main.inimigo_morreu(lobo_m)
		lobo_m.queue_free()
	await process_frame
	for filho in main.entidades.get_children():
		if "itens" in filho and filho.itens.has("minerio_ferro"):
			achou_minerio = true
			filho.queue_free()
	checar(achou_minerio, "monstros deixam minério de ferro")
	# guerreiro usa a arma da skill mais alta
	p.trocar_vocacao("guerreiro", "single")
	p.equip["arma"] = "espada_ferro"
	p.mochila = {"machado_lenhador": 1}
	p.skills["espada"] = 10
	p.skills["machado"] = 10
	var machado_dano := int(D.ITENS["machado_lenhador"]["dano"])
	var espada_dano := int(D.ITENS["espada_ferro"]["dano"])
	p.skills["machado"] = 10 + int(ceil((float(espada_dano) / maxf(1.0, machado_dano) - 1.0) / 0.03)) + 15
	p.usar_arma_da_melhor_skill(false)
	checar(p.equip["arma"] == "machado_lenhador", "guerreiro troca para o machado (skill %d) em vez da espada" % p.skills["machado"])
	# bot: guerreiro não rola; mago não ataca de longe demais
	main.bot.ligar()
	checar(p.alvo_preferido == null, "bot liga sem alvo preso")
	main.bot.desligar()
	# monstro contorna árvore para chegar no jogador
	var arv: Dictionary = main.world.arvores[5]
	var lobo_c = Enemy.new()
	lobo_c.main = main
	lobo_c.configurar("lobo", arv["pos"] + Vector2(-90, 0))
	main.entidades.add_child(lobo_c)
	p.global_position = arv["pos"] + Vector2(90, 0)
	p.vida = 99999
	lobo_c.estado = "perseguir"
	var chegou := false
	for k in 150:
		await physics_frame
		if lobo_c.global_position.distance_to(p.global_position) < 50.0:
			chegou = true
			break
	checar(chegou, "monstro contorna a árvore e chega no jogador")
	lobo_c.queue_free()
	p.vida = p.vida_max()


	# ----- 09/12 noite 2: Ilha Gélida (ilha 3), itens laranja, mapa interativo -----
	var W3 = main.world
	var tipos3 := {}
	var xp3_ok := true
	for s3 in main.spawns:
		if W3.ILHA3.has_point(s3["pos"]) and not s3.has("diario"):
			var parte3: String = W3.parte_ilha3(s3["pos"])
			tipos3[s3["tipo"]] = true
			var def3: Dictionary = D.INIMIGOS[s3["tipo"]]
			if parte3 == "geleira" and int(def3["xp"]) > 10000 and s3["tipo"] != "gargula_gelo":
				xp3_ok = false
			if int(def3["xp"]) > 20000:
				xp3_ok = false
	checar(tipos3.size() == 8, "ilha 3 com os 8 monstros novos (%d)" % tipos3.size())
	checar(xp3_ok, "ilha 3: lure até 10 mil XP, um por um até 20 mil XP")
	checar(D.INIMIGOS["golem_cristal"]["xp"] == 10000 and D.INIMIGOS["dragao_gelo"]["xp"] == 20000, "tetos de XP: golem 10 mil, dragão 20 mil")
	var laranjas := 0
	for id3 in D.ITENS_BASE:
		if D.raridade(id3) == 4:
			laranjas += 1
	checar(laranjas == 21, "21 itens laranja (%d)" % laranjas)
	checar(D.ITENS.has("espada_solar#5") and not D.ITENS.has("espada_solar#6"), "laranja forja até 5 estrelas")
	var forca_l := 0.0
	var forca_r := 0.0
	for par3 in [["elmo_solar", "elmo_draconico"], ["armadura_solar", "armadura_draconica"], ["espada_solar", "espada_draconica"]]:
		forca_l += p.nota_item(par3[0], "guerreiro")
		forca_r += p.nota_item(par3[1], "guerreiro")
	checar(forca_l > forca_r * 1.3, "laranja mais forte que roxo")
	# barco para a ilha 3
	reviver(p)
	p.global_position = W3.CAIS_PORTO
	p.mochila = {"moedas": 2000}
	checar(main.viajar_para("ilha3") != "", "sem 3000 moedas não vai para a ilha 3")
	p.mochila["moedas"] = 3500
	checar(main.viajar_para("ilha3") == "" and W3.na_ilha3(p.global_position) and int(p.mochila["moedas"]) == 500, "paga 3000 e chega na ilha 3")
	checar(W3.nome_regiao(p.global_position) == "Planície de Neve", "região: Planície de Neve")
	checar(main.lugar_barco() == "ilha3" and main.preco_barco("porto") == D.PRECO_BARCO_VOLTA, "da ilha 3 a volta é barata")
	# não sai a pé da ilha 3
	p.global_position = Vector2(W3.ILHA3.position.x + 300, 6000)
	p.entrada = Vector2.LEFT
	await esperar(120)
	p.entrada = Vector2.ZERO
	checar(p.global_position.x > W3.ILHA3.position.x - 150, "mar em volta da ilha 3 bloqueia")
	checar(main.viajar_para("porto") == "" and p.global_position.distance_to(W3.CAIS_PORTO) < 5, "volta ao Porto")
	# mapa interativo
	main.hud.alternar_mapa()
	checar(main.hud.mapa_aberto and paused, "mapa abre e pausa")
	main.hud.mapa_centro = W3.inicio
	main.hud.mapa_zoom = 4.0
	main.hud.queue_redraw()
	await process_frame
	main.hud._botao_mapa("mais")
	checar(main.hud.mapa_zoom < 4.0, "botão + aproxima")
	var alvo_m: Vector2 = W3.inicio + Vector2(0, -900)
	p.global_position = alvo_m
	main._explorar(true)
	p.global_position = W3.inicio
	var tela_m: Vector2 = main.hud.rect_mapa.position + (alvo_m - (main.hud.mapa_centro - main.hud.rect_mapa.size * main.hud.mapa_zoom / 2.0)) / main.hud.mapa_zoom
	main.hud._toque_no_mapa(tela_m)
	checar(main.hud.destino_mapa != Vector2.INF and main.hud.destino_mapa.distance_to(alvo_m) < 30.0, "tocar no mapa marca o destino")
	main.hud._botao_mapa("fechar")
	checar(not main.hud.mapa_aberto and not paused, "fecha o mapa")
	p.global_position = alvo_m
	await esperar(3)
	checar(main.hud.destino_mapa == Vector2.INF, "chegou: destino some")

	# ===== caça com o jogo minimizado =====
	var cf = main.caca_fora
	reviver(p)
	p.global_position = W3.inicio
	main.bot.ligar()
	main.bot.desligar()
	p.global_position = main.lugar_perto(main.spawn_mais_perto("lobo"))
	main.bot.ligar()
	checar(cf.pronto() and cf.estimado, "minimizado: sem medir, já tem um ritmo estimado pelos monstros em volta")
	var xp_e: int = p.xp
	var resumo0: Dictionary = cf.creditar(600.0)
	checar(not resumo0.is_empty() and int(resumo0.get("mortos", 0)) > 0 and p.xp > xp_e and resumo0.get("estimado", false), "minimizado sem medir ainda rende (+%d XP)" % (p.xp - xp_e))
	main.hud.fechar_painel_npc()
	var xp_lobo := int(D0.INIMIGOS["lobo"]["xp"])
	var preparar_ritmo := func():
		cf.amostras = [cf._foto()]
		for i in 10:
			cf.matou("lobo")
		cf.pegou("osso", 4)
		cf.gastou("pocao_vida", 2)
		cf.treinou("espada", 30.0)
		cf.t_caca += 120.0
		cf.amostras.append(cf._foto())
		cf._calcular_taxas()
	preparar_ritmo.call()
	checar(cf.pronto() and not cf.estimado and cf.xp_por_hora() == 300 * xp_lobo, "mede o ritmo do bot (%d XP/h)" % cf.xp_por_hora())
	checar(cf.recordes.has(main.bot.regiao), "guarda o ritmo do lugar")
	main.bot.desligar()
	main.bot.ligar()
	checar(cf.pronto() and not cf.estimado and cf.xp_por_hora() == 300 * xp_lobo, "religar o bot no mesmo lugar não perde o ritmo")
	p.mochila["pocao_vida"] = 10
	var xp_f: int = p.xp
	var couro_f := int(p.mochila.get("osso", 0))
	var auto_v: int = main.auto_compra["pocao_vida"]
	main.auto_compra["pocao_vida"] = 0   # sem a compra automática (premium) para ver as poções acabarem
	var r1: Dictionary = cf.creditar(3600.0)
	main.auto_compra["pocao_vida"] = auto_v
	checar(absf(float(r1.get("segundos", 0)) - 3600.0) < 1.0 and String(r1.get("motivo", "")).begins_with("acabou"), "poções acabam: segue caçando a hora toda (%s)" % r1.get("motivo", ""))
	var esperado := 50 + int(3000.0 * 10.0 / 120.0 * 0.5)
	checar(absi(int(r1.get("mortos", 0)) - esperado) <= 3 and p.xp - xp_f >= 150 * xp_lobo, "sem poção rende metade (%d monstros, esperado ~%d)" % [int(r1.get("mortos", 0)), esperado])
	checar(not p.mochila.has("pocao_vida"), "gasta as poções")
	checar(main.bot.ativo, "sem poção o bot continua ligado")
	checar(main.hud.modo_painel == "fora" and main.hud.lista_npc.get_child_count() >= 3, "abre o resumo de quando estava fora")
	main.hud.fechar_painel_npc()
	preparar_ritmo.call()
	p.mochila["pocao_vida"] = 100000
	var r2: Dictionary = cf.creditar(20 * 3600.0)
	checar(absf(float(r2.get("segundos", 0)) - 12 * 3600.0) < 1.0 and main.bot.ativo, "limite de 12 h e o bot continua ligado")
	main.hud.fechar_painel_npc()
	# jogo congelado 40 s (relógio andou, física não): credita sozinho
	var xp_g: int = p.xp
	cf.relogio -= 40.0
	await process_frame
	await process_frame
	checar(p.xp > xp_g and absf(float(cf.ultimo_resumo.get("fora", 0)) - 40.0) < 3.0, "jogo congelado 40 s: credita o buraco (+%d XP)" % (p.xp - xp_g))
	main.hud.fechar_painel_npc()
	# jogo rodando devagar em 2º plano (sem buraco grande): soma o que a física não andou
	var xp_s: int = p.xp
	cf.perdido = 19.0
	cf.relogio -= 2.0
	await process_frame
	await process_frame
	checar(p.xp > xp_s and cf.perdido < 5.0 and not main.hud.painel_npc.visible, "jogo lento em 2º plano: credita aos poucos, sem abrir painel (+%d XP)" % (p.xp - xp_s))
	checar(cf.tela_ligada, "bot ligado: tela não apaga")
	main.hud.fechar_painel_npc()
	# app fechado com o bot ligado: volta caçando e credita o tempo fechado
	main.salvar()
	var dados_cf = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	dados_cf["relogio"] = float(dados_cf["relogio"]) - 3600.0
	var arq_cf := FileAccess.open("user://save.json", FileAccess.WRITE)
	arq_cf.store_string(JSON.stringify(dados_cf))
	arq_cf.close()
	main.bot.desligar()
	cf.zerar()
	var xp_l: int = p.xp
	main._carregar()
	await process_frame
	await process_frame
	checar(main.bot.ativo and absf(float(cf.ultimo_resumo.get("fora", 0)) - 3600.0) < 5.0 and p.xp > xp_l, "fechado 1 h com o bot: volta caçando e ganha (+%d XP)" % (p.xp - xp_l))
	main.hud.fechar_painel_npc()
	main.bot.desligar()

	# ---------- set dourado e boss diário (Rei Dourado) ----------
	print("\n-- set dourado e Rei Dourado --")
	var Dd: Node = root.get_node("Data")
	var todas_ouro: Array = []
	for lista_o in Dd.PECAS_OURO.values():
		todas_ouro.append_array(lista_o)
	checar(todas_ouro.size() == 21 and todas_ouro.all(func(x): return Dd.raridade(x) == 5 and Dd.ITENS.has(x + "#6")), "21 peças douradas, cor dourada e até 6 estrelas")
	checar(int(Dd.ITENS["armadura_real"]["defesa"]) > int(Dd.ITENS["armadura_solar"]["defesa"]) and int(Dd.ITENS["cajado_sol"]["magia"]) > int(Dd.ITENS["cajado_astral"]["magia"]) \
		and int(Dd.ITENS["arco_falcao"]["dano"]) > int(Dd.ITENS["arco_fenix"]["dano"]), "dourado é mais forte que o laranja")
	var cai_em_monstro := false
	for tipo_m in Dd.INIMIGOS:
		for linha_l in Dd.INIMIGOS[tipo_m]["loot"]:
			if Dd.raridade(String(linha_l[0])) == 5:
				cai_em_monstro = true
	checar(not cai_em_monstro, "peça dourada não cai de monstro comum")
	# o Dragão Dourado (boss nível 350) ficou no lugar do Rei Dourado
	reviver(p)
	p.vocacao = "arqueiro"
	var nivel_r: int = p.nivel
	p.nivel = 360
	p.t_combate = 0.0
	checar(main.entrar_boss("dragao_dourado") == "", "entra na arena do Dragão Dourado")
	await esperar(5)
	var spawn_rei: Dictionary = {}
	for s_r in main.spawns:
		if s_r.get("boss", "") == "dragao_dourado":
			spawn_rei = s_r
	var rei = spawn_rei["no"]
	seed(7)
	main.auto_loot = false   # conta os sacos no chão
	rei.receber_dano(int(rei.vida) + 10, p.global_position)
	await esperar(3)
	checar(not main.boss_disponivel("dragao_dourado") and main.tempo_ate_boss("dragao_dourado") > 86000.0, "Dragão Dourado morto: volta em 24 h (%s)" % main.texto_tempo(main.tempo_ate_boss("dragao_dourado")))
	var achou_frag := false
	var achou_peca := ""
	for n_l in main.entidades.get_children():
		if "itens" in n_l and n_l.global_position.distance_to(spawn_rei["pos"]) < 300.0:
			if n_l.itens.has("fragmento_dourado"):
				achou_frag = int(n_l.itens["fragmento_dourado"]) == 3
			for id_l in n_l.itens:
				if Dd.raridade(id_l) == 5:
					achou_peca = id_l
	checar(achou_frag, "Dragão Dourado deixa 3 fragmentos dourados")
	var vezes_peca := 0
	var so_arqueiro := true
	for k_s in 400:
		if randf() < Dd.CHANCE_PECA_OURO:
			vezes_peca += 1
			var pecas_s: Array = Dd.pecas_ouro(p.vocacao)
			if not (pecas_s[randi() % pecas_s.size()] in Dd.PECAS_OURO["arqueiro"]):
				so_arqueiro = false
	checar(vezes_peca > 50 and vezes_peca < 115 and so_arqueiro and (achou_peca == "" or achou_peca in Dd.PECAS_OURO["arqueiro"]), "peça dourada ~20%% e da vocação (%d/400)" % vezes_peca)
	checar(Dd.pecas_ouro("curandeiro") == Dd.PECAS_OURO["mago"], "curandeiro ganha o set do mago")
	main.tempo_jogo += 23 * 3600.0
	main._checar_volta_dos_chefes()
	checar(spawn_rei["no"] == null or not is_instance_valid(spawn_rei["no"]), "Dragão não volta em 23 h")
	main.salvar()
	var dados_r = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	checar(dados_r.get("bosses_mortos", {}).has("dragao_dourado"), "save guarda quando o boss morreu")
	dados_r["relogio"] = float(dados_r["relogio"]) - 2 * 3600.0
	var arq_r := FileAccess.open("user://save.json", FileAccess.WRITE)
	arq_r.store_string(JSON.stringify(dados_r))
	arq_r.close()
	main._carregar()
	main._checar_volta_dos_chefes()
	checar(main.boss_disponivel("dragao_dourado") and spawn_rei["no"] != null and is_instance_valid(spawn_rei["no"]), "Dragão volta 24 h depois (contando o jogo fechado)")
	main.sair_arena_boss()
	p.nivel = nivel_r
	# ---------- nível da hunt (Fácil / Médio / Difícil) ----------
	print("\n-- nível da hunt --")
	var tipo_h := "carranca"
	main.tasks[tipo_h] = {"etapa": 0, "feitos": 10}
	main.definir_nivel_hunt(tipo_h, 0)
	var antes_h: int = main.spawns.filter(func(x): return x["tipo"] == tipo_h).size()
	checar(main.nivel_hunt_liberado(tipo_h) == 0 and main.nivel_hunt_de(tipo_h) == 0, "sem 2.500 abates fica no Fácil")
	# 25+50+100+250+500+1000 = 1925: faltando 1 para 2.500, o abate seguinte sobe sozinho
	main.tasks[tipo_h] = {"etapa": 6, "feitos": 574}
	checar(main.nivel_hunt_de(tipo_h) == 0, "com 2.499 abates ainda é Fácil")
	main._contar_task(tipo_h)
	checar(main.abates_total(tipo_h) == 2500 and main.nivel_hunt_de(tipo_h) == 1, "o 2.500º abate sobe sozinho para o Médio (%d)" % main.abates_total(tipo_h))
	var depois_h: int = main.spawns.filter(func(x): return x["tipo"] == tipo_h).size()
	var e_h = load("res://scripts/enemy.gd").new()
	e_h.main = main
	e_h.configurar(tipo_h, Vector2.ZERO)
	checar(depois_h > antes_h and depois_h < antes_h * 1.5 and int(e_h.def["xp"]) > int(Dd.INIMIGOS[tipo_h]["xp"]) and e_h.vida_max > float(Dd.INIMIGOS[tipo_h]["vida"]),
		"Médio: mais monstros (%d → %d), mais vida e mais XP (%d)" % [antes_h, depois_h, int(e_h.def["xp"])])
	e_h.free()
	# save que liberou o Difícil mas estava no Fácil: sobe ao carregar
	main.tasks[tipo_h] = {"etapa": 12, "feitos": 0}
	main.definir_nivel_hunt(tipo_h, 0)
	main.salvar()
	main._carregar()
	var dobro: int = main.spawns.filter(func(x): return x["tipo"] == tipo_h).size()
	checar(main.abates_total(tipo_h) >= 50000 and main.nivel_hunt_de(tipo_h) == 2 and dobro == int(antes_h * 1.5), "50 mil abates: sobe para o Difícil ao carregar, com 50%% mais monstros (%d)" % dobro)
	main.salvar()
	main._carregar()
	checar(main.nivel_hunt_de(tipo_h) == 2 and main.spawns.filter(func(x): return x["tipo"] == tipo_h).size() == dobro, "nível da hunt fica salvo")
	main.tasks.erase(tipo_h)
	main.definir_nivel_hunt(tipo_h, 0)
	checar(main.spawns.filter(func(x): return x["tipo"] == tipo_h).size() == antes_h, "voltar ao Fácil tira os monstros a mais")
	# crítico por magia: todos os atingidos levam crítico juntos
	var alvos_c: Array = []
	for i_c in 6:
		var e_c = load("res://scripts/enemy.gd").new()
		e_c.main = main
		e_c.configurar("bode_sertao", p.global_position + Vector2(300 + i_c * 10, 0))
		main.entidades.add_child(e_c)
		alvos_c.append(e_c)
	var set_antes = p.equip.duplicate()
	p.equip["arma"] = "arco_falcao"
	var iguais_sempre := true
	for rodada in 40:
		for e_c in alvos_c:
			e_c.vida = e_c.vida_max
		main.dano_area(p.global_position + Vector2(325, 0), 200.0, 100, p.global_position, false)
		var perdas: Array = alvos_c.map(func(x): return int(x.vida_max - x.vida))
		if perdas.min() != perdas.max():
			iguais_sempre = false
	checar(iguais_sempre, "crítico em área sai para todos juntos ou para ninguém")
	for e_c in alvos_c:
		e_c.queue_free()
	p.equip = set_antes

	# troca no ferreiro
	p.mochila["fragmento_dourado"] = 9
	checar(main.trocar_fragmentos("arco_falcao") != "" and not p.mochila.has("arco_falcao"), "9 fragmentos não trocam")
	p.mochila["fragmento_dourado"] = 12
	checar(main.trocar_fragmentos("arco_falcao") == "" and (int(p.mochila.get("arco_falcao", 0)) == 1 or p.set_travado("arqueiro").get("arma", "") == "arco_falcao") and int(p.mochila["fragmento_dourado"]) == 2, "10 fragmentos viram uma peça dourada")
	checar(main.trocar_fragmentos("arco_fenix") != "", "não troca peça que não é dourada")
	main.hud.npc_aberto = null
	main.hud._abrir_painel("forja")
	checar(main.hud.lista_npc.get_child_count() > 6, "painel do ferreiro mostra a troca dourada")
	main.hud.fechar_painel_npc()
	# vender tudo nunca vende dourado
	p.mochila["arco_falcao"] = 3
	checar(not main.itens_para_vender().has("arco_falcao") and not main.itens_para_vender().has("fragmento_dourado"), "vender tudo não vende dourado nem fragmentos")
	# aura do set completo
	var antes_eq: Dictionary = p.equip.duplicate()
	for id_e in ["capuz_falcao", "gibao_falcao", "calca_falcao", "botas_falcao"]:
		p.equip[Dd.ITENS[id_e]["slot"]] = id_e
	checar(not p.set_dourado_completo(), "sem a capa não tem aura")
	p.equip["capa"] = "capa_falcao"
	checar(p.set_dourado_completo(), "set dourado completo liga a aura")
	p.equip = antes_eq
	# o Rei ataca de longe quem foge
	var rei2 = spawn_rei["no"]
	rei2.estado = "perseguir"
	rei2.cd = 0.0
	p.global_position = rei2.global_position + Vector2(0, 380)
	reviver(p)
	await esperar(2)
	checar(rei2.estado == "preparar" and rei2.ataque_atual == "raios", "Rei lança raios em quem está longe")
	p.global_position = main.world.CAIS_ILHA3
	# ----- 10/12 tarde: modo defesa, melhor set da vocação, ilha 3 separada, Brasil · Pernambuco -----
	print("\n-- 10/12 tarde --")
	var Wb = main.world
	reviver(p)
	p.global_position = Vector2(3000, 8300)
	main.camera_reset()
	p.trocar_vocacao("guerreiro", "single")
	p.stamina = 0.0
	await esperar(2)
	checar(p.em_defesa, "guerreiro sem fôlego entra no modo defesa")
	var vida_d: float = p.vida_max()
	p.vida = vida_d
	var pos_d: Vector2 = p.global_position
	p.invulneravel = 0.0
	p.receber_dano(200.0, pos_d + Vector2(-30, 0))
	var perdeu_def: float = vida_d - p.vida
	checar(p.global_position.distance_to(pos_d) < 0.5, "no modo defesa não é empurrado")
	p.em_defesa = false
	p.vida = vida_d
	p.receber_dano(200.0, p.global_position + Vector2(-30, 0))
	var perdeu_normal: float = vida_d - p.vida
	checar(absf(perdeu_def - perdeu_normal * 0.8) <= 1.5, "modo defesa toma 20%% menos (%d contra %d)" % [int(perdeu_def), int(perdeu_normal)])
	p.stamina = p.stamina_max()
	await esperar(2)
	checar(not p.em_defesa, "fôlego cheio: sai do modo defesa")
	p.trocar_vocacao("arqueiro", "single")
	p.stamina = 0.0
	await esperar(2)
	checar(not p.em_defesa, "arqueiro não tem modo defesa")
	p.stamina = p.stamina_max()
	# melhor set ao trocar de vocação (laranja de todas as vocações na mochila)
	p.limpar_equipamento()
	p.mochila = {}
	for it in ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar",
			"arco_fenix", "elmo_fenix", "armadura_fenix", "calca_fenix", "botas_fenix", "capa_fenix",
			"cajado_astral", "chapeu_astral", "manto_astral", "calca_astral", "botas_astrais", "capa_astral"]:
		p.adicionar_item(it)
	p.trocar_vocacao("guerreiro", "single")
	checar(p.equip["armadura"] == "armadura_solar" and p.equip["botas"] == "botas_solares" and p.equip["escudo"] == "escudo_solar", "guerreiro veste o set solar")
	p.trocar_vocacao("arqueiro", "single")
	var set_ok := true
	for slot in ["elmo", "armadura", "calca", "botas", "capa"]:
		if not String(p.equip[slot]).contains("fenix"):
			set_ok = false
	checar(set_ok and p.equip["arma"] == "arco_fenix", "arqueiro troca o solar pelo set da fênix (%s)" % str(p.equip))
	p.trocar_vocacao("mago", "single")
	set_ok = true
	for slot in ["elmo", "armadura", "calca", "botas", "capa"]:
		if not (String(p.equip[slot]).contains("astra")):
			set_ok = false
	checar(set_ok and p.equip["arma"] == "cajado_astral", "mago veste o set astral (%s)" % str(p.equip))
	p.trocar_vocacao("guerreiro", "single")
	checar(p.equip["armadura"] == "armadura_solar" and p.equip["arma"] == "martelo_solar", "volta a guerreiro e veste o solar de novo")
	checar(D.familia_item("botas_solares") == "guerreiro" and D.familia_item("botas_fenix") == "arqueiro" and D.familia_item("botas_astrais") == "mago", "botas de cada vocação")

	# ilha 3: corpo a corpo e de longe nunca juntos
	var perto3: Array = []
	var longe3: Array = []
	for s3 in main.spawns:
		if Wb.ILHA3.has_point(s3["pos"]) and not s3.has("diario"):
			(longe3 if D.INIMIGOS[s3["tipo"]].get("distancia", false) else perto3).append(s3["pos"])
	var menor3 := INF
	for a3 in perto3:
		for b3 in longe3:
			menor3 = minf(menor3, a3.distance_to(b3))
	checar(menor3 > 600.0, "ilha 3: corpo a corpo e de longe a mais de 600 px (%d)" % int(menor3))
	var cristal_perto := 0
	for a3 in perto3:
		if Wb.parte_ilha3(a3) in ["cristal", "trono"]:
			cristal_perto += 1
	checar(cristal_perto == 0, "bosque de cristal e trono só com os de longe, fora o boss diário (%d corpo a corpo)" % cristal_perto)

	# Brasil · Pernambuco
	checar(Wb.contorno_brasil.size() > 50 and Wb.poligonos_estado.has("pe") and Wb.partes_apagadas().size() >= 1, "contorno do Brasil e Pernambuco criados")
	checar(Wb.estado_em(Wb.CAIS_PE) == "pe" and not Wb.is_agua(Wb.CAIS_PE) and Wb.estado_em(Wb.vilas[5]["centro"]) == "pe", "cais e acampamento do Recife em terra")
	checar(Wb.estado_em(Wb.geo(-50.0, -15.0)) == "" and Wb.estado_em(Wb.geo(-36.0, -8.4)) == "pe", "Pernambuco no lugar certo do mapa")
	var tipos_pe := {}
	var pe_ok := true
	var perto_pe := true
	for s4 in main.spawns:
		if Wb.estado_em(s4["pos"]) != "pe":
			continue
		var d4: Dictionary = D.INIMIGOS[s4["tipo"]]
		tipos_pe[s4["tipo"]] = true
		if d4.get("distancia", false):
			perto_pe = false
		var single4: bool = s4["tipo"] in ["perna_cabeluda", "caranguejo_rei"]
		if single4 != (Wb.parte_pe(s4["pos"]) in ["perna", "rei"]):
			pe_ok = false
		if not single4 and int(d4["xp"]) > 15000:
			pe_ok = false
	checar(tipos_pe.size() == 6, "Pernambuco com 6 monstros (%d)" % tipos_pe.size())
	checar(pe_ok, "hordas até 15 mil XP fora do Mangue Profundo; os dois fortes só lá")
	checar(perto_pe, "Pernambuco: todos corpo a corpo")
	checar(D.INIMIGOS["perna_cabeluda"]["xp"] == 25000 and D.INIMIGOS["caranguejo_rei"]["xp"] == 35000, "um por um: 25 e 35 mil XP")
	checar(Wb.nome_regiao(Wb.geo(-36.0, -8.45)) == "Mangue do Capibaribe" and Wb.nome_regiao(Wb.geo(-38.45, -8.5)) == "Lagoa dos Jacarés" \
		and Wb.nome_regiao(Wb.geo(-40.95, -7.8)) == "Mata da Perna Cabeluda" and Wb.nome_regiao(Wb.geo(-37.85, -8.5)) == "Mangue Aberto", "nomes das partes de Pernambuco")
	# barco e teleporte
	main.bot.desligar()
	p.global_position = Wb.CAIS_PORTO
	p.mochila["moedas"] = D.PRECO_BARCO_PE + 50
	checar(main.viajar_para("pe") == "" and Wb.estado_em(p.global_position) == "pe" and main.lugar_barco() == "pe", "barco leva a Pernambuco")
	checar(int(p.mochila.get("moedas", 0)) == 50, "barco para Pernambuco custa %d" % D.PRECO_BARCO_PE)
	var tem_pe := false
	for d5 in main.DESTINOS_TELEPORTE:
		tem_pe = tem_pe or d5[0] == "pe"
	checar(tem_pe, "teleporte tem Pernambuco")
	# a borda do estado segura o jogador (mar e terra ainda não criada)
	await esperar(3)
	p.global_position = Wb.geo(-38.5, -7.5)
	p.entrada = Vector2(0, -1)
	await esperar(150)
	p.entrada = Vector2.ZERO
	checar(Wb.estado_em(p.global_position) == "pe", "não sai de Pernambuco pela borda (%s)" % str(p.global_position))
	p.mochila["moedas"] = 200
	checar(main.viajar_para("porto") == "" and p.global_position.distance_to(Wb.CAIS_PORTO) < 5.0, "volta ao Porto")
	# save antigo (mapa de 22800 x 9000): o explorado é copiado para o mapa novo
	var expl_antigo := PackedByteArray()
	expl_antigo.resize(285 * 112)
	expl_antigo.fill(0)
	expl_antigo[100 * 285 + 40] = 1
	main._aplicar_explorado(expl_antigo)
	checar(main.foi_explorado(Vector2(40.5 * 80, 100.5 * 80)) and not main.foi_explorado(Vector2(41.5 * 80, 100.5 * 80)), "save antigo: exploração copiada para o mapa maior")

	await _testes_10_12_noite(p, Wb, D)
	await _testes_treinador_wiki(p, D)
	await _testes_bahia(p, Wb, D)
	await _testes_11_12(p, Wb, D)
	await _testes_casa_caca(p, Wb, D)
	await _testes_12_12(p, Wb, D)
	await _testes_12_12_tarde(p, Wb, D)
	await _testes_diagnostico(p, Wb, D)

	print("\nRESULTADO: %s (%d falhas)" % ["PASSOU" if falhas == 0 else "FALHOU", falhas])
	quit(1 if falhas > 0 else 0)


## 10/12 noite: sets travados por vocação, desmanchar por cor, kite do bot de longe, Pernambuco maior e separado.
func _testes_10_12_noite(p, Wb, D) -> void:
	print("\n-- 10/12 noite --")
	main.bot.desligar()
	reviver(p)
	# ----- sets travados -----
	p.trocar_vocacao("guerreiro", "single")
	p.limpar_equipamento()
	p.sets_voc = {"guerreiro": {}, "arqueiro": {}, "mago": {}}
	p.mochila = {}
	p.equip["arma"] = "espada_solar"
	p.equip["armadura"] = "armadura_solar"
	p.adicionar_item("armadura_vento")
	p.checar_melhor_item("armadura_vento")
	checar(p.sets_voc["arqueiro"].get("armadura", "") == "armadura_vento" and not p.mochila.has("armadura_vento") and p.equip["armadura"] == "armadura_solar",
		"peça do arqueiro cai e vai para o set travado dele (guerreiro continua vestido)")
	p.adicionar_item("armadura_fenix")
	p.checar_melhor_item("armadura_fenix")
	checar(p.sets_voc["arqueiro"]["armadura"] == "armadura_fenix" and p.mochila.has("armadura_vento"), "peça melhor troca no set travado e a velha volta para a mochila")
	p.adicionar_item("arco_fenix")
	p.checar_melhor_item("arco_fenix")
	p.adicionar_item("cajado_astral")
	p.adicionar_item("manto_astral")
	p.checar_melhor_item("cajado_astral")
	p.checar_melhor_item("manto_astral")
	checar(p.sets_voc["arqueiro"].get("arma", "") == "arco_fenix" and p.sets_voc["mago"].get("arma", "") == "cajado_astral" and p.sets_voc["mago"].get("armadura", "") == "manto_astral",
		"os 3 sets ficam montados no boneco ao mesmo tempo")
	p.trocar_vocacao("arqueiro", "single")
	checar(p.equip["arma"] == "arco_fenix" and p.equip["armadura"] == "armadura_fenix" and p.sets_voc["guerreiro"].get("armadura", "") == "armadura_solar"
		and p.sets_voc["guerreiro"].get("arma", "") == "espada_solar", "trocar para arqueiro veste o set dele e trava o do guerreiro")
	p.trocar_vocacao("curandeiro", "single")
	checar(p.equip["arma"] == "cajado_astral" and p.equip["armadura"] == "manto_astral" and p.sets_voc["arqueiro"].get("arma", "") == "arco_fenix", "curandeiro usa o set do mago")
	p.trocar_vocacao("mago", "single")
	checar(p.equip["arma"] == "cajado_astral", "mago e curandeiro dividem o mesmo set")
	p.trocar_vocacao("guerreiro", "single")
	checar(p.equip["armadura"] == "armadura_solar" and p.equip["arma"] == "espada_solar" and p.sets_voc["mago"].get("armadura", "") == "manto_astral", "volta ao guerreiro com o set dele")
	main.salvar()
	main._carregar()
	checar(p.sets_voc["arqueiro"].get("arma", "") == "arco_fenix" and p.sets_voc["mago"].get("arma", "") == "cajado_astral" and p.equip["arma"] == "espada_solar", "sets travados ficam no save")
	p.mochila["moedas"] = 10
	var venda: Dictionary = main.itens_para_vender()
	checar(not "arco_fenix" in venda and not "cajado_astral" in venda, "vender tudo não pega os sets travados")
	main.hud.alternar_mochila()
	await esperar(2)
	checar(main.hud.caixa_sets.get_child_count() == 4, "mochila mostra os 3 sets travados")
	main.hud.alternar_mochila()

	# ----- ferreiro: desmanchar tudo por cor -----
	p.mochila = {"capuz_couro": 2, "elmo_barbaro": 1, "elmo_escamas": 1, "elmo_draconico": 1, "elmo_solar": 1, "carne": 3}
	var forjado: String = D.proxima_forja("capuz_couro")
	p.adicionar_item(forjado)
	var conta: Array = main.contar_desmanche([0, 1])
	var esperado: int = D.valor_desmanche("capuz_couro") * 2 + D.valor_desmanche("elmo_barbaro")
	var moedas_f0 := int(p.mochila.get("moeda_forja", 0))
	var feito: Array = main.desmanchar_tudo([0, 1])
	checar(feito[0] == 3 and feito[1] == esperado and conta == feito and int(p.mochila["moeda_forja"]) == moedas_f0 + esperado,
		"desmanchar tudo branco+verde: 3 itens, +%d moedas de forja" % esperado)
	checar(not p.mochila.has("capuz_couro") and not p.mochila.has("elmo_barbaro") and p.mochila.has("elmo_escamas") and p.mochila.has("elmo_draconico")
		and p.mochila.has("elmo_solar") and p.mochila.has("carne") and p.mochila.has(forjado), "só as cores marcadas; forjado e comida ficam")
	main.desmanchar_tudo([2, 3, 4, 5])
	checar(not p.mochila.has("elmo_solar") and p.sets_voc["arqueiro"].get("arma", "") == "arco_fenix", "desmanchar todas as cores não toca nos sets travados")
	p.adicionar_item("capuz_couro", 3)
	for npc in get_nodes_in_group("npcs"):
		if npc.tipo == "ferreiro":
			main.hud.abrir_npc(npc)
			break
	await esperar(2)
	var achou_botao := false
	for filho in main.hud.lista_npc.get_children():
		if filho is Button:
			for f2 in filho.get_children():
				for f3 in f2.get_children():
					if f3 is Label and String(f3.text).begins_with("DESMANCHAR TUDO: 3 itens"):
						achou_botao = true
	checar(achou_botao, "ferreiro mostra DESMANCHAR TUDO com as cores marcadas")
	main.hud.fechar_painel_npc()

	# ----- Pernambuco maior e separado -----
	var caixa_pe: Rect2 = Wb.caixas_estado["pe"]
	checar(caixa_pe.size.x > 13000.0 and caixa_pe.size.y > 4200.0, "Pernambuco maior (%d x %d)" % [int(caixa_pe.size.x), int(caixa_pe.size.y)])
	var por_tipo := {}
	var zona_certa := true
	var dono_zona := {"capibaribe": "caranguejo_uca", "beberibe": "guaiamum", "jacare": "jacare_papo", "manguetown": "homem_caranguejo", "perna": "perna_cabeluda", "rei": "caranguejo_rei"}
	for s5 in main.spawns:
		if Wb.estado_em(s5["pos"]) != "pe":
			continue
		if not por_tipo.has(s5["tipo"]):
			por_tipo[s5["tipo"]] = []
		por_tipo[s5["tipo"]].append(s5["pos"])
		if dono_zona.get(Wb.parte_pe(s5["pos"]), "") != s5["tipo"]:
			zona_certa = false
	checar(zona_certa, "cada parte de Pernambuco tem um monstro só (um canto só de jacaré etc.)")
	var menor5 := INF
	var tipos5: Array = por_tipo.keys()
	for i in tipos5.size():
		for j in range(i + 1, tipos5.size()):
			for a5 in por_tipo[tipos5[i]]:
				for b5 in por_tipo[tipos5[j]]:
					menor5 = minf(menor5, a5.distance_to(b5))
	checar(menor5 > 1000.0, "monstros de partes diferentes a mais de 1000 px (%d)" % int(menor5))
	checar(por_tipo.get("jacare_papo", []).size() >= 60 and por_tipo.get("caranguejo_uca", []).size() >= 60, "hordas cheias em cada parte (jacaré %d, uçá %d)" % [por_tipo.get("jacare_papo", []).size(), por_tipo.get("caranguejo_uca", []).size()])
	var fog_ok := true
	for f in Wb.pontos_fogueira.slice(21, 26):
		if Wb.estado_em(f) != "pe" or Wb.is_agua(f) or not Wb.parte_pe(f) in ["trilha", "recife"]:
			fog_ok = false
	checar(fog_ok and Wb.pontos_fogueira.size() >= 26, "fogueiras de Pernambuco em terra, nas trilhas e no Recife")
	checar(Wb.parte_pe(Wb.RECIFE) == "recife" and Wb.estado_em(Wb.CAIS_PE) == "pe", "Recife fora das partes com monstros")
	var antigo := Vector2(77440, 18990)
	checar(Wb.estado_em(Wb.converter_escala_br(antigo, 1400.0)) == "pe" and Wb.converter_escala_br(Vector2(3000, 8600), 1400.0) == Vector2(3000, 8600),
		"save antigo em Pernambuco vai para o mesmo lugar no mapa maior")

	# ----- bot de longe: lurar 10 e bater a partir de 4, puxando em linha reta sem rolar -----
	reviver(p)
	p.trocar_vocacao("arqueiro", "single")
	p.mochila = {"pocao_vida": 20}
	p.nivel = 150
	p.xp = 0
	main.bot.desligar()
	main.bot.lurar = 10
	main.bot.bater = 4
	checar(main.bot.limite_bater() == 4, "bater a partir de 4 com lurar 10")
	main.bot.raio_area = 2000.0
	var horda_c := Vector2.ZERO
	for s6 in main.spawns:
		if s6["tipo"] == "caranguejo_uca":
			horda_c = s6["pos"]
			break
	p.global_position = horda_c + Vector2(0, 360)
	main.camera_reset()
	await esperar(5)
	main.bot.ligar()
	main.bot.rolagens = 0
	var bateu_antes := false
	var bateu_entre := false
	var maior_grupo := 0
	var viradas := 0
	var dir_antes := Vector2.ZERO
	var soma_dist := 0.0
	var n_dist := 0
	for i in 60 * 25:
		var vidas := {}
		for e in get_nodes_in_group("inimigos"):
			if e.visible and e.global_position.distance_to(p.global_position) < 900.0:
				vidas[e] = e.vida
		var g0: int = main.bot.tamanho_grupo()
		await physics_frame
		p.vida = p.vida_max()
		p.stamina = maxf(p.stamina, 30.0)
		var acertou := false
		for e in vidas:
			if is_instance_valid(e) and e.vida < vidas[e] - 0.5:
				acertou = true
		if acertou and g0 < 3:
			bateu_antes = true
		if acertou and g0 >= 4 and g0 < 10:
			bateu_entre = true
		maior_grupo = maxi(maior_grupo, main.bot.tamanho_grupo())
		if i % 15 == 0:
			var d: Vector2 = p.entrada
			if d.length() > 0.5 and dir_antes.length() > 0.5 and d.normalized().dot(dir_antes.normalized()) < -0.5:
				viradas += 1
			dir_antes = d
		var perto: Array = main.bot._perseguidores(p, 520.0)
		if perto.size() >= 2:
			var menor6 := INF
			for e in perto:
				menor6 = minf(menor6, e.global_position.distance_to(p.global_position) - float(e.raio))
			soma_dist += menor6
			n_dist += 1
	checar(not bateu_antes, "não bate antes de juntar 4")
	checar(bateu_entre, "começa a bater com 4 ou mais, antes de juntar os 10")
	checar(maior_grupo >= 6, "continua puxando depois de começar a bater (grupo chegou a %d)" % maior_grupo)
	checar(viradas <= 6, "não fica virando de um lado para o outro (%d viradas em 25 s)" % viradas)
	checar(n_dist > 0 and soma_dist / n_dist > 70.0, "fica longe dos monstros (distância média %d px)" % int(soma_dist / maxf(1, n_dist)))
	checar(main.bot.rolagens <= 2, "arqueiro no bot quase não rola (%d)" % main.bot.rolagens)
	main.bot.desligar()
	main.bot.lurar = 1
	main.bot.bater = 0
	# guerreiro: lurar 8, volta a lurar quando sobrarem 2
	reviver(p)
	p.trocar_vocacao("guerreiro", "area")
	main.bot.lurar = 8
	main.bot.voltar = 2
	checar(main.bot.limite_voltar() == 2, "volta a lurar com 2 (lurar 8)")
	main.bot.bater = 2
	checar(main.bot.limite_voltar() == 0, "volta a lurar nunca passa do bater a partir de")
	main.bot.bater = 0
	for s7 in main.spawns:
		if s7["tipo"] == "jacare_papo":
			horda_c = s7["pos"]
			break
	p.global_position = horda_c + Vector2(0, 360)
	main.camera_reset()
	await esperar(5)
	main.bot.ligar()
	var lutou := false
	var voltou := false
	for i in 60 * 50:
		await physics_frame
		p.vida = p.vida_max()
		if not main.bot.juntando and not lutou:
			lutou = true
			# mata o grupo menos 2 (para o teste não depender de quanto tempo a luta leva)
			var grupo7: Array = main.bot._perseguidores(p, 450.0)
			for k in range(2, grupo7.size()):
				grupo7[k].receber_dano(9999999, p.global_position)
		elif lutou and main.bot.juntando and main.bot.ultimo_motivo.begins_with("Sobraram"):
			voltou = true
			break
	checar(voltou, "guerreiro volta a lurar quando sobram poucos (%s)" % main.bot.ultimo_motivo)
	main.bot.desligar()
	main.bot.lurar = 1
	main.bot.voltar = 0
	# monstro travado numa árvore quebra a árvore e deixa madeira no chão
	reviver(p)
	var corpo_arv: StaticBody2D = null
	for filho in Wb.get_children():
		if filho is StaticBody2D and filho.has_meta("arvore") and filho.global_position.distance_to(Wb.inicio) > 1500.0 \
				and filho.global_position.distance_to(Wb.inicio) < 3000.0 and filho.global_position.y > 4000.0:
			corpo_arv = filho
			break
	var arv: Dictionary = corpo_arv.get_meta("arvore")
	var lobo_t: Node2D = null
	for e in get_nodes_in_group("inimigos"):
		if e.tipo in ["lobo", "caranguejo_uca", "jacare_papo"] and is_instance_valid(e) and not e.is_queued_for_deletion():
			lobo_t = e
			break
	var quebrados0: int = main.obstaculos_quebrados
	# (era instável: outro monstro perto quebrava outra árvore e o laço parava antes; agora espera ESTA árvore)
	var casa_lobo: Vector2 = lobo_t.casa
	lobo_t.casa = arv["pos"] + Vector2(0, 40)
	for tentativa in 3:
		if corpo_arv.collision_layer == 0:
			break
		p.global_position = arv["pos"] + Vector2(0, -150)
		lobo_t.global_position = arv["pos"] + Vector2(0, 40)
		lobo_t.estado = "perseguir"
		lobo_t.contorno = Vector2.ZERO
		lobo_t.t_travado = 0.0
		for i in 60 * 4:
			p.global_position = arv["pos"] + Vector2(0, -150)
			p.vida = p.vida_max()
			lobo_t.vida = lobo_t.vida_max
			if lobo_t.estado != "perseguir":
				lobo_t.estado = "perseguir"
			lobo_t.global_position.x = arv["pos"].x   # empurra de frente contra a árvore (sem conseguir contornar)
			lobo_t.global_position.y = minf(lobo_t.global_position.y, arv["pos"].y + 40.0)
			await physics_frame
			if corpo_arv.collision_layer == 0:
				break
	lobo_t.casa = casa_lobo
	await esperar(2)
	var saco_madeira := false
	for f in main.entidades.get_children():
		if "itens" in f and f.itens.has("madeira") and f.global_position.distance_to(arv["pos"]) < 5.0:
			saco_madeira = true
	checar(main.obstaculos_quebrados > quebrados0 and float(arv["toco_ate"]) >= Wb.QUEBRADA and corpo_arv.collision_layer == 0, "monstro travado quebra a árvore")
	checar(saco_madeira, "a madeira da árvore quebrada fica no chão")
	var corpo_rocha: StaticBody2D = null
	for filho in Wb.get_children():
		if filho is StaticBody2D and filho.has_meta("rocha"):
			corpo_rocha = filho
			break
	var itens_r: Dictionary = Wb.quebrar_obstaculo(corpo_rocha)
	checar(itens_r.has("pedra") and Wb.quebrar_obstaculo(corpo_rocha).is_empty(), "pedra também quebra (cai pedra) e só uma vez")
	var casa_ok := true
	for filho in main.entidades.get_children():
		if filho is StaticBody2D and not Wb.quebrar_obstaculo(filho).is_empty():
			casa_ok = false
	checar(casa_ok and Wb.quebrar_obstaculo(null).is_empty(), "casas, cercas e bordas não quebram")

	# cercado: rola para sair
	reviver(p)
	await esperar(2)
	var cerco: Array = []
	for e in get_nodes_in_group("inimigos"):
		if not e.eh_chefe and is_instance_valid(e) and not e.is_queued_for_deletion() and cerco.size() < 4:
			cerco.append(e)
	for k in cerco.size():
		cerco[k].global_position = p.global_position + Vector2.from_angle(k * TAU / 4.0) * (float(cerco[k].raio) + 20.0)
		cerco[k].estado = "perseguir"
		cerco[k].visible = true
	checar(main.bot._saida_do_cerco(p) != Vector2.ZERO, "cercado por 4: o bot acha a saída e rola")
	for e in cerco:
		e.estado = "parado"
		e.global_position = e.casa
	checar(main.bot._saida_do_cerco(p) == Vector2.ZERO, "sem cerco: não rola")
	p.trocar_vocacao("guerreiro", "single")


## Rodada 10/12 madrugada: quantidade, treinador, wiki com Ir, crítico/roubo/esquiva.
func _testes_treinador_wiki(p, D) -> void:
	print("\n-- quantidade, treinador, wiki Ir, crítico --")
	reviver(p)
	main.bot.desligar()
	p.t_combate = 0.0
	var hud = main.hud
	# quantidade: comprar, vender, desmanchar, trocar
	p.mochila["moedas"] = 100000
	checar(main.comprar("pocao_vida", 25) == "" and main.comprados == 25, "compra 25 de uma vez")
	var tem_p := int(p.mochila["pocao_vida"])
	hud.qtd_compra = 0
	var ganho_v: int = main.vender("pocao_vida", hud.qtd_toque())
	checar(ganho_v > 0 and not p.mochila.has("pocao_vida") and tem_p >= 25, "vender com Máx vende todas")
	p.mochila["moedas"] = 1000
	main.comprar("carne", hud.qtd_toque())
	checar(main.comprados == 1000 / D.preco_compra("carne") and int(p.mochila["moedas"]) < D.preco_compra("carne"), "comprar com Máx gasta tudo o que dá (%d)" % main.comprados)
	hud.qtd_compra = 1
	p.mochila["elmo_escamas"] = 6
	var mf0 := int(p.mochila.get("moeda_forja", 0))
	checar(main.desmanchar("elmo_escamas", 4) == 4 * D.valor_desmanche("elmo_escamas") and int(p.mochila["elmo_escamas"]) == 2 \
		and int(p.mochila["moeda_forja"]) - mf0 == 4 * D.valor_desmanche("elmo_escamas"), "desmancha 4 de uma vez")
	p.mochila.erase("elmo_escamas")
	p.mochila["fragmento_dourado"] = 35
	checar(main.trocar_fragmentos("capa_sol", 5) == "" and main.trocados == 3 and int(p.mochila["fragmento_dourado"]) == 5, "troca 3 peças douradas de uma vez (pediu 5, dava 3)")
	p.mochila.erase("capa_sol")
	p.mochila["espada_ferro"] = 1
	p.mochila["minerio_ferro"] = 9999
	p.mochila["moeda_forja"] = 9999
	var fim_f: String = main.forjar_varias("espada_ferro", false, 5)
	checar(fim_f == "espada_ferro#%d" % D.max_estrelas("espada_ferro") and p.mochila.has(fim_f), "forja várias estrelas seguidas até o máximo (%s)" % fim_f)
	p.mochila.erase(fim_f)
	# treinador
	checar(main.npcs.filter(func(n): return n.tipo == "treinador").size() >= 6, "treinador em todas as vilas e acampamentos")
	p.skills["espada"] = 30
	p.tentativas["espada"] = 0.0
	var custo_e: int = main.custo_nivel_skill("espada")
	checar(custo_e == int(ceil(D.tentativas_skill("espada", 30) * D.PRECO_TENTATIVA)), "preço do nível = tentativas × %d moedas (%d)" % [int(D.PRECO_TENTATIVA), custo_e])
	p.mochila["moedas"] = custo_e
	var r_t: Dictionary = main.treinar_com_moedas(["espada"], custo_e)
	checar(int(p.skills["espada"]) == 31 and not p.mochila.has("moedas"), "1 skill: as moedas sobem 1 nível exato")
	p.skills["magia"] = 30
	p.tentativas["magia"] = 0.0
	checar(absi(main.custo_nivel_skill("magia") - custo_e) <= 20, "magia custa o mesmo por nível")
	p.skills["espada"] = 30
	p.tentativas["espada"] = 0.0
	p.skills["escudo"] = 30
	p.tentativas["escudo"] = 0.0
	p.mochila["moedas"] = custo_e
	main.treinar_com_moedas(["espada", "escudo"], custo_e)
	checar(int(p.skills["espada"]) == 30 and int(p.skills["escudo"]) == 30 and absf(float(p.tentativas["espada"]) - D.tentativas_skill("espada", 30) * 0.5) < 1.0 \
		and absf(float(p.tentativas["escudo"]) - float(p.tentativas["espada"])) < 0.01, "2 skills: progresso dividido (50% cada)")
	p.mochila["moedas"] = custo_e * 40
	var r_m: Dictionary = main.treinar_com_moedas(["distancia"], custo_e * 40)
	checar(int(r_m.get("distancia", 0)) >= 3, "pacote grande sobe vários níveis (+%d)" % int(r_m.get("distancia", 0)))
	checar(main.treinar_com_moedas([], 100).has("erro") and main.treinar_com_moedas(["espada"], 100).has("erro"), "sem skill ou sem moedas: erro")
	hud.abrir_npc(main.npcs.filter(func(n): return n.tipo == "treinador")[0])
	checar(hud.modo_painel == "treino" and hud.lista_npc.get_child_count() >= 9, "painel do treinador abre")
	hud.fechar_painel_npc()
	# wiki: Ir
	main.premium = true
	p.t_combate = 0.0
	var sp_j: Vector2 = main.spawn_mais_perto("jacare_papo")
	checar(main.ir_para_caca("jacare_papo", true) == "" and p.global_position.distance_to(sp_j) < 600.0 and main.world.nome_regiao(p.global_position) == main.world.nome_regiao(sp_j), \
		"wiki: Ir leva para a hunt do jacaré (%s)" % main.world.nome_regiao(p.global_position))
	checar(main.bot.ativo and main.ponto_andavel(p.global_position), "Ir + bot: chega num lugar livre e o bot liga")
	main.bot.desligar()
	p.t_combate = 0.0
	checar(main.ir_para_npc("treinador") == "" and main.npcs.any(func(n): return n.tipo == "treinador" and n.global_position.distance_to(p.global_position) < 300.0), "wiki: Ir até o treinador mais perto")
	p.t_combate = 3.0
	checar(main.ir_para_caca("lobo") != "", "não vai em combate")
	p.t_combate = 0.0
	main.premium = false
	var antes_np: Vector2 = p.global_position
	main.ir_para_caca("lobo")
	checar(p.global_position == antes_np and hud.destino_mapa != Vector2.INF, "sem premium: marca a seta em vez de teleportar")
	hud.destino_mapa = Vector2.INF
	main.premium = true
	hud.abrir_wiki()
	hud.wiki_pagina = "hunts"
	hud._atualizar_painel_npc()
	checar(hud.lista_npc.get_child_count() > 20, "wiki: página Hunts lista as caças (%d linhas)" % hud.lista_npc.get_child_count())
	hud.wiki_pagina = "lugares"
	hud._atualizar_painel_npc()
	checar(hud.lista_npc.get_child_count() >= 10, "wiki: página Lugares")
	hud.fechar_painel_npc()
	# crítico, roubo e esquiva (set dourado)
	checar(D.ITENS["arco_falcao"].get("critico", 0.0) > 0.0 and D.ITENS["cajado_sol"].get("roubo_mana", 0.0) > 0.0 and D.ITENS["armadura_real"].get("roubo_vida", 0.0) > 0.0 \
		and D.resumo_item("arco_falcao").contains("crítico"), "set dourado tem crítico, roubo e esquiva")
	checar(D.ITENS["arco_fenix"].get("critico", 0.0) == 0.0, "laranja não tem (por enquanto só dourado)")
	p.equip["arma"] = "espada_real"
	p.equip["armadura"] = "armadura_real"
	p.equip["calca"] = "calca_real"
	p.equip["botas"] = "botas_reais"
	checar(absf(p.chance_critico() - 0.04) < 0.001 and absf(p.chance_esquiva() - 0.02) < 0.001, "soma do crítico e da esquiva das peças vestidas")
	p.vida = 100.0
	p.stamina = 0.0
	p.ao_acertar(1000)
	checar(absf(p.vida - 130.0) < 0.01 and absf(p.stamina - p.stamina_max() * 0.01) < 0.01, "roubo de vida (3% de 1000) e de fôlego (1%)")
	p.equip["botas"] = ""
	p.equip["arma"] = "espada_ferro"
	var esquivas := 0
	var p_vida_cheia: float = p.vida_max()
	for i in 2000:
		p.vida = p_vida_cheia
		p.invulneravel = 0.0
		if not p.receber_dano(1.0, p.global_position):
			esquivas += 1
	checar(esquivas == 0, "sem peça de esquiva não esquiva")
	p.equip["botas"] = "botas_falcao"
	p.equip["armadura"] = "gibao_falcao"
	esquivas = 0
	for i in 4000:
		p.vida = p_vida_cheia
		p.invulneravel = 0.0
		if not p.receber_dano(1.0, p.global_position):
			esquivas += 1
	checar(esquivas > 4000 * 0.04 and esquivas < 4000 * 0.08, "esquiva de 6%% (%d de 4000)" % esquivas)
	p.limpar_equipamento()
	p.vida = p.vida_max()


## 11/12: Bahia, o estado ao lado de Pernambuco. Lurar acima de 15 mil XP (até 25 mil), um por um acima de 35 mil (até 60 mil).
func _testes_bahia(p, Wb, D) -> void:
	print("\n--- Bahia ---")
	checar(Wb.poligonos_estado.has("ba") and Wb.estado_em(Wb.geo(-41.5, -12.8)) == "ba" and Wb.estado_em(Wb.geo(-36.0, -8.4)) == "pe"
		and Wb.estado_em(Wb.geo(-48.0, -12.0)) == "", "Bahia no lugar certo do mapa")
	var caixa_ba: Rect2 = Wb.caixas_estado["ba"]
	checar(caixa_ba.size.x > 17000.0 and caixa_ba.size.y > 18000.0, "Bahia do tamanho real (%d x %d)" % [int(caixa_ba.size.x), int(caixa_ba.size.y)])
	checar(Wb.estado_em(Wb.CAIS_BA) == "ba" and not Wb.is_agua(Wb.CAIS_BA) and Wb.estado_em(Wb.SALVADOR) == "ba" and Wb.estado_em(Wb.JUAZEIRO) == "ba"
		and Wb.estado_em(Wb.BARREIRAS) == "ba", "Salvador, Juazeiro e Barreiras em terra na Bahia")
	var lurar := {"bode_sertao": "raso", "cangaceiro": "cangaco", "lobo_guara": "cerrado", "carranca": "francisco"}
	var longe := {"garimpeiro": "chapada", "curupira": "mata", "caipora": "descobrimento"}
	var xp_ok := true
	for t in lurar.keys():
		var xp: int = D.INIMIGOS[t]["xp"]
		if xp <= 15000 or xp > 25000 or D.INIMIGOS[t].get("distancia", false):
			xp_ok = false
	checar(xp_ok, "lurar na Bahia: corpo a corpo, acima de 15 mil e até 25 mil XP")
	xp_ok = true
	for t in longe.keys():
		var xp: int = D.INIMIGOS[t]["xp"]
		if xp <= 35000 or xp > 60000 or not D.INIMIGOS[t].get("distancia", false):
			xp_ok = false
	checar(xp_ok, "um por um na Bahia: de longe, acima de 35 mil e até 60 mil XP")
	var por_tipo := {}
	var zona_certa := true
	var fora := 0
	for s in main.spawns:
		if Wb.estado_em(s["pos"]) != "ba":
			continue
		if not por_tipo.has(s["tipo"]):
			por_tipo[s["tipo"]] = []
		por_tipo[s["tipo"]].append(s["pos"])
		var parte: String = Wb.parte_ba(s["pos"])
		if lurar.get(s["tipo"], longe.get(s["tipo"], "")) != parte:
			zona_certa = false
			fora += 1
	checar(por_tipo.size() == 7, "Bahia com 7 monstros (%s)" % ", ".join(por_tipo.keys()))
	checar(zona_certa, "cada parte da Bahia tem um monstro só (%d fora)" % fora)
	var perto: Array = []
	var de_longe: Array = []
	for t in por_tipo.keys():
		(de_longe if D.INIMIGOS[t].get("distancia", false) else perto).append_array(por_tipo[t])
	var menor := INF
	for a in perto:
		for b in de_longe:
			menor = minf(menor, a.distance_to(b))
	checar(menor > 600.0, "Bahia: corpo a corpo e de longe a mais de 600 px (%d)" % int(menor))
	var menor2 := INF
	var tipos: Array = por_tipo.keys()
	for i in tipos.size():
		for j in range(i + 1, tipos.size()):
			for a in por_tipo[tipos[i]]:
				for b in por_tipo[tipos[j]]:
					menor2 = minf(menor2, a.distance_to(b))
	checar(menor2 > 1000.0, "Bahia: monstros de partes diferentes a mais de 1000 px (%d)" % int(menor2))
	var hordas_ok := true
	for t in lurar.keys():
		if por_tipo.get(t, []).size() < 60:
			hordas_ok = false
	checar(hordas_ok, "hordas cheias em cada parte (bode %d, cangaceiro %d, guará %d, carranca %d)" % [por_tipo.get("bode_sertao", []).size(),
		por_tipo.get("cangaceiro", []).size(), por_tipo.get("lobo_guara", []).size(), por_tipo.get("carranca", []).size()])
	checar(por_tipo.get("garimpeiro", []).size() >= 20 and por_tipo.get("curupira", []).size() >= 18 and por_tipo.get("caipora", []).size() >= 14,
		"um por um espalhados (garimpeiro %d, curupira %d, caipora %d)" % [por_tipo.get("garimpeiro", []).size(), por_tipo.get("curupira", []).size(), por_tipo.get("caipora", []).size()])
	checar(Wb.nome_regiao(Wb.geo(-38.9, -10.25)) == "Raso da Catarina" and Wb.nome_regiao(Wb.geo(-41.5, -12.8)) == "Chapada Diamantina"
		and Wb.nome_regiao(Wb.SALVADOR) == "Salvador" and Wb.nome_regiao(Wb.geo(-42.35, -12.4)) == "Serras da Chapada", "nomes das partes da Bahia")
	var fog_ok := true
	for f in Wb.pontos_fogueira.slice(26, 33):
		if Wb.estado_em(f) != "ba" or Wb.is_agua(f) or not Wb.parte_ba(f) in ["trilha", "salvador", "juazeiro", "barreiras"]:
			fog_ok = false
	checar(fog_ok and Wb.pontos_fogueira.size() >= 33, "fogueiras da Bahia em terra, fora das partes com monstros")
	checar(Wb.bordas_externas("ba").size() == Wb.poligonos_estado["ba"].size() - 13 and Wb.bordas_externas("pe").size() == Wb.poligonos_estado["pe"].size() - 4,
		"divisa Pernambuco–Bahia sem parede (4 lados em comum)")
	# barco e teleporte
	main.bot.desligar()
	reviver(p)
	p.global_position = Wb.CAIS_PORTO
	p.mochila["moedas"] = D.PRECO_BARCO_BA + 50
	checar(main.viajar_para("ba") == "" and Wb.estado_em(p.global_position) == "ba" and main.lugar_barco() == "ba", "barco leva a Salvador")
	checar(int(p.mochila.get("moedas", 0)) == 50, "barco para a Bahia custa %d" % D.PRECO_BARCO_BA)
	var tem := 0
	for d in main.DESTINOS_TELEPORTE:
		if d[0] in ["ba", "juazeiro", "barreiras"]:
			tem += 1
			if Wb.estado_em(main.posicao_teleporte(d[0])) != "ba":
				tem -= 10
	checar(tem == 3, "teleporte para Salvador, Juazeiro e Barreiras")
	# a pé de Pernambuco para a Bahia (sem parede na divisa)
	await esperar(3)
	p.global_position = Wb.geo(-40.0, -9.2)
	main.camera_reset()
	checar(Wb.estado_em(p.global_position) == "pe", "começa em Pernambuco, perto da divisa")
	p.entrada = Vector2(0, 1)
	await esperar(150)
	p.entrada = Vector2.ZERO
	checar(Wb.estado_em(p.global_position) == "ba", "atravessa a pé de Pernambuco para a Bahia (%s)" % Wb.nome_regiao(p.global_position))
	# e a borda de fora da Bahia segura (oeste)
	p.global_position = Wb.geo(-46.2, -12.3)
	main.camera_reset()
	p.entrada = Vector2(-1, 0)
	await esperar(150)
	p.entrada = Vector2.ZERO
	checar(Wb.estado_em(p.global_position) == "ba", "não sai da Bahia pela borda oeste")
	p.mochila["moedas"] = 200
	checar(main.viajar_para("porto") == "", "volta ao Porto")


func _testes_11_12(p, Wb, D) -> void:
	print("\n--- 11/12: lurar no ritmo, fragmento na Bahia, sinais, magias por elemento ---")
	# guerreiro juntando anda no ritmo do mais atrasado
	reviver(p)
	p.trocar_vocacao("guerreiro", "area")
	var lento: Node2D = null
	for s in main.spawns:
		if s["tipo"] == "carranca" and s["no"] != null and is_instance_valid(s["no"]):
			lento = s["no"]
			break
	p.global_position = Wb.SALVADOR
	main.camera_reset()
	await esperar(3)
	lento.estado = "perseguir"
	lento.global_position = p.global_position + Vector2(0, -100)
	await esperar(8)
	lento.estado = "perseguir"
	lento.global_position = p.global_position + Vector2(0, -100)
	checar(is_equal_approx(main.bot._ritmo_do_grupo(p), 1.0), "lurar: monstro perto, anda na velocidade toda")
	lento.global_position = p.global_position + Vector2(0, -340)
	checar(main.bot._ritmo_do_grupo(p) == 0.0, "lurar: o mais lento ficou para trás, o guerreiro espera")
	lento.estado = "voltar"
	await esperar(2)
	checar(main.bot.OPCOES_AREA.max() >= 5000, "círculo de caça vai até %d m" % int(main.bot.OPCOES_AREA.max() / 10))
	checar(main.TEMPO_RENASCER_MONSTRO <= 120.0, "monstros voltam em até 2 minutos")
	var hordas_ba := 0
	for s2 in main.spawns:
		if s2["tipo"] in ["bode_sertao", "cangaceiro", "lobo_guara", "carranca"]:
			hordas_ba += 1
	checar(hordas_ba > 420, "mais monstros nas hordas da Bahia (%d)" % hordas_ba)
	# fragmento dourado raro nos monstros da Bahia
	var todos := true
	for t in ["bode_sertao", "cangaceiro", "lobo_guara", "carranca", "garimpeiro", "curupira", "caipora"]:
		var chance := 0.0
		for linha in D.INIMIGOS[t]["loot"]:
			if linha[0] == "fragmento_dourado":
				chance = float(linha[1])
		if chance <= 0.0 or chance > 0.01:
			todos = false
	checar(todos, "todo monstro da Bahia dropa fragmento dourado (raro, até 1%)")
	# crítico e roubo aparecem na tela com selo
	var ft: Node = main.textos_flutuantes
	p.equip["arma"] = "espada_real"
	var antes_crit: int = ft.quantos_tipo("critico") if ft else 0
	var alvo_c: Node2D = main.inimigo_mais_proximo(p.global_position, 2000.0)
	var critou := false
	for i in 200:
		alvo_c.vida = alvo_c.vida_max
		alvo_c.receber_dano(10, p.global_position)
		if main.textos_flutuantes.quantos_tipo("critico") > antes_crit:
			critou = true
			break
	checar(critou, "crítico aparece com o selo CRÍTICO")
	p.vida = p.vida_max() * 0.5
	p.ao_acertar(5000)
	p.t_roubo = 0.0
	p._mostrar_roubo(0.1)
	checar(main.textos_flutuantes.quantos_tipo("roubo_vida") > 0, "roubo de vida aparece (coração + número)")
	# magias por elemento: cada vocação lança e cada opção de desenho funciona
	var MFx = load("res://scripts/magia_fx.gd")
	for grupo in MFx.OPCOES.keys():
		checar(D.ESTILO_MAGIA.has(grupo), "magia %s tem opção escolhida" % grupo)
	var casos := [["mago", "area", "explosao"], ["mago", "single", "fogo"], ["arqueiro", "area", "chuva"], ["arqueiro", "single", "sagrado"],
		["curandeiro", "area", "terremoto"], ["curandeiro", "single", "terra"], ["guerreiro", "single", "golpe"], ["guerreiro", "area", "giro"]]
	var ok_magias := true
	for c in casos:
		for v in range(1, MFx.OPCOES[c[2]].size() + 1):
			D.ESTILO_MAGIA[c[2]] = v
			reviver(p)
			p.trocar_vocacao(c[0], c[1])
			var m: Node2D = main.inimigo_mais_proximo(p.global_position, 2000.0)
			p.global_position = m.global_position + Vector2(-70, 0)
			p.mana = p.mana_max()
			p.cd_magia = 0.0
			p.estado = "normal"
			var vidas := {}
			for e in get_nodes_in_group("inimigos"):
				if e.global_position.distance_to(p.global_position) < 700.0:
					vidas[e] = e.vida
			var acertou := false
			for tentativa in 2:
				if acertou:
					break
				p.mana = p.mana_max()
				p.cd_magia = 0.0
				p.estado = "normal"
				p.lancar_magia(0)
				await _esperar_acerto(p, vidas, 70)
				for e in vidas.keys():
					if not is_instance_valid(e) or e.vida < vidas[e]:
						acertou = true
			for q in 0:
				await physics_frame
				p.vida = p.vida_max()
				for e in vidas.keys():
					if not is_instance_valid(e) or e.vida < vidas[e]:
						acertou = true
			if acertou:
				pass
			else:
				ok_magias = false
				print("    magia sem dano: ", c, " opção ", v)
		D.ESTILO_MAGIA[c[2]] = 1
	checar(ok_magias, "todas as opções das magias acertam o monstro")
	p.trocar_vocacao("mago", "single")
	p.mana = p.mana_max()
	p.cd_ataque = 0.0
	p.stamina = 100
	p.estado = "normal"
	p.atacar()
	var elem := ""
	for filho in main.entidades.get_children():
		if "elemento" in filho and filho.tipo == "orbe":
			elem = filho.elemento
	checar(elem == "energia", "cajado do mago atira energia")
	p.trocar_vocacao("curandeiro", "single")
	checar(p.magias()[0] == "terra", "curandeiro single é terra")
	p.trocar_vocacao("guerreiro", "area")
	reviver(p)


func _esperar_acerto(p, vidas: Dictionary, quadros: int) -> void:
	for q in quadros:
		await physics_frame
		p.vida = p.vida_max()
		for e in vidas.keys():
			if not is_instance_valid(e) or e.vida < vidas[e]:
				return



func _testes_casa_caca(p, Wb, D) -> void:
	print("\n--- 11/12 noite: venda, magia lurando, casa de caça, compra automática ---")
	reviver(p)
	# venda: fragmento dourado não vende; laranja vale 3× (dourado 4×)
	p.mochila["fragmento_dourado"] = 3
	checar(main.vender("fragmento_dourado", 3) == 0 and int(p.mochila["fragmento_dourado"]) == 3, "fragmento dourado não vende no mercador")
	p.mochila.erase("fragmento_dourado")
	var laranja := ""
	var roxo := ""
	for id in D.ITENS_BASE.keys():
		if D.ITENS_BASE[id].has("slot") and laranja == "" and D.raridade(id) == 4:
			laranja = id
		if D.ITENS_BASE[id].has("slot") and roxo == "" and D.raridade(id) == 3:
			roxo = id
	checar(D.preco(laranja) > D.preco(roxo) * 2, "laranja vende bem mais caro que roxo (%s %d, %s %d)" % [laranja, D.preco(laranja), roxo, D.preco(roxo)])
	# guerreiro lurando solta magia sem parar de andar
	p.trocar_vocacao("guerreiro", "area")
	p.mana = p.mana_max()
	p.cd_magia = 0.0
	p.global_position = Wb.SALVADOR
	main.camera_reset()
	await esperar(3)
	var perto: Node2D = null
	for s in main.spawns:
		if s["tipo"] == "carranca" and s["no"] != null and is_instance_valid(s["no"]):
			perto = s["no"]
			break
	perto.global_position = p.global_position + Vector2(60, 0)
	perto.vida = perto.vida_max
	await esperar(1)
	checar(main.bot._magia_andando(p) and p.cd_magia > 0.0, "lurando: guerreiro solta magia com monstro perto")
	p.cd_magia = 0.0
	perto.global_position = p.global_position + Vector2(900, 0)
	await esperar(1)
	checar(not main.bot._magia_andando(p), "lurando: sem monstro no alcance não gasta mana")
	p.mana = p.mana_max()
	perto.global_position = p.global_position + Vector2(60, 0)
	perto.visible = true
	await esperar(1)
	perto.vida = 1.0
	perto.global_position = p.global_position + Vector2(60, 0)
	checar(main.bot._morre_com_magia(p), "monstro quase morto: solta a magia antes de sair lurando (vida %.0f, dist %.0f, vis %s)" % [perto.vida, perto.global_position.distance_to(p.global_position), perto.visible])
	perto.vida = perto.vida_max
	perto.estado = "voltar"
	# casa de caça
	var cf = main.caca_fora
	cf.casa = {}
	p.mochila["madeira"] = 399
	checar(main.construir("casa_caca") != "" and not cf.tem_casa(), "casa de caça precisa de 400 madeira")
	p.mochila["madeira"] = 800
	p.direcao = Vector2.RIGHT
	var erro_c: String = main.construir("casa_caca")
	checar(erro_c == "" and cf.tem_casa(), "constrói a casa de caça (%s)" % erro_c)
	var regiao_c := String(cf.casa["regiao"])
	p.global_position += Vector2(0, 400)
	var erro_c2: String = main.construir("casa_caca")
	var casas: int = main.construcoes.filter(func(c): return c.tipo == "casa_caca").size()
	var lista: int = main.construidas.filter(func(c): return String(c["tipo"]) == "casa_caca").size()
	checar(erro_c2 == "" and casas == 1 and lista == 1, "só uma casa de caça: a segunda muda ela de lugar (%d)" % casas)
	var volta_pos: Vector2 = p.global_position
	p.global_position = main.construcoes.filter(func(c): return c.tipo == "casa_caca")[0].ponto_porta()
	var obj_c: Array = main.objeto_proximo()
	checar(not obj_c.is_empty() and obj_c[0] == "casa_caca", "porta da casa de caça abre o painel (%s)" % str(obj_c.slice(0, 1)))
	p.global_position = volta_pos
	# recorde: só na hunt da casa, só se for maior
	main.bot.centro = cf.pos_casa()
	main.bot.regiao = regiao_c
	var tx := {"segundos": 600.0, "mortes": {"carranca": 0.5}, "ganhos": {"moedas": 300.0}, "gastos": {"pocao_vida": 0.05}, "treinos": {"espada": 1.0}}
	checar(cf.checar_recorde_casa(tx) and int(cf.casa["xp_h"]) == cf.xp_hora_de(tx), "10 min na hunt viram o recorde da casa (%d XP/h)" % int(cf.casa["xp_h"]))
	var menor := tx.duplicate(true)
	menor["mortes"]["carranca"] = 0.2
	checar(not cf.checar_recorde_casa(menor), "ritmo menor não troca o recorde")
	main.bot.regiao = "outro lugar"
	var maior := tx.duplicate(true)
	maior["mortes"]["carranca"] = 0.9
	checar(not cf.checar_recorde_casa(maior), "caçando fora da hunt da casa não conta")
	main.bot.regiao = regiao_c
	# rende com o jogo fechado: XP, moedas, gasta poção; 24 h no máximo
	main.bot.desligar()
	main.premium = false
	p.mochila["pocao_vida"] = 10000
	var xp0: int = p.xp
	var m0 := int(p.mochila.get("moedas", 0))
	var r: Dictionary = cf.creditar(3600.0)
	main.hud.fechar_painel_npc()
	checar(r.get("casa", false) and p.xp > xp0 and int(p.mochila.get("moedas", 0)) > m0 and int(r["usados"].get("pocao_vida", 0)) == 180, "casa rende 1 h: XP, moedas e gasta 180 poções (%d)" % int(r["usados"].get("pocao_vida", 0)))
	checar((r.get("skills", {}) as Dictionary).is_empty(), "casa não treina skill")
	r = cf.creditar(7 * 24 * 3600.0)
	main.hud.fechar_painel_npc()
	checar(is_equal_approx(float(r["segundos"]), 24.0 * 3600.0), "casa rende no máximo 24 h")
	# sem poção: metade
	p.mochila["pocao_vida"] = 0
	var mortos_cheio := 0.5 * 3600.0
	r = cf.creditar(3600.0)
	main.hud.fechar_painel_npc()
	checar(int(r["mortos"]) > mortos_cheio * 0.4 and int(r["mortos"]) < mortos_cheio * 0.6, "sem poção a casa rende a 50%% (%d monstros)" % int(r["mortos"]))
	# premium: compra a poção que vai faltar antes
	main.premium = true
	main.auto_compra["pocao_vida"] = 100
	p.mochila["moedas"] = 1000000
	r = cf.creditar(3600.0)
	main.hud.fechar_painel_npc()
	checar(int(r["comprados"].get("pocao_vida", 0)) == 180 and int(r["mortos"]) > mortos_cheio * 0.8, "premium: casa compra as poções que faltam e rende inteiro")
	# bot ligado com ritmo menor que a casa: vale o da casa (não soma)
	main.bot.ligar()
	cf.taxas = {"segundos": 600.0, "mortes": {"carranca": 0.1}, "ganhos": {}, "gastos": {}, "treinos": {}}
	r = cf.creditar(3600.0)
	main.hud.fechar_painel_npc()
	checar(r.get("casa", false) and int(r["mortos"]) > mortos_cheio * 0.8, "com o bot mais fraco que a casa, vale a casa (sem somar)")
	main.bot.desligar()
	# salva e carrega a casa
	var xp_h := int(cf.casa["xp_h"])
	main.salvar()
	main._carregar()
	main.hud.fechar_painel_npc()
	checar(cf.casa_pronta() and int(cf.casa["xp_h"]) == xp_h, "casa de caça fica salva")
	# compra automática no jogo
	main.auto_compra["pocao_vida"] = 100
	p.mochila["pocao_vida"] = 10
	main.repor_auto()
	p.mochila["pocao_vida"] = 3
	main.repor_auto()
	checar(int(p.mochila["pocao_vida"]) == 100, "premium: poção acabou, compra até 100")
	main.premium = false
	p.mochila["pocao_vida"] = 10
	main.repor_auto()
	p.mochila["pocao_vida"] = 2
	main.repor_auto()
	checar(int(p.mochila["pocao_vida"]) == 2, "sem premium não compra sozinho")
	main.premium = true
	p.mochila["pocao_vida"] = 10
	main.repor_auto()
	main.vender("pocao_vida", 10)
	main.repor_auto()
	checar(int(p.mochila.get("pocao_vida", 0)) == 0, "vender poção não dispara a compra automática")
	cf.casa = {}
	main._tirar_casa_caca()
	# tela travada (bolso): preta, mundo sem desenho, física segue; 4 toques destravam
	var tt = main.hud.tela_travada
	reviver(p)
	var x_antes: int = p.xp
	tt.travar()
	checar(tt.visible and not main.world.visible and Engine.max_fps == tt.FPS_TRAVADA, "travar a tela: preta e sem desenhar o mundo")
	var fis0: float = main.caca_fora.fisica
	await esperar(10)
	checar(p.estado != "morto", "com a tela travada o jogo continua rodando")
	for k in 3:
		var ev := InputEventScreenTouch.new()
		ev.pressed = true
		ev.position = Vector2(300, 200)
		tt._input(ev)
	checar(tt.visible, "3 toques não destravam")
	var ev4 := InputEventScreenTouch.new()
	ev4.pressed = true
	ev4.position = Vector2(300, 200)
	tt._input(ev4)
	checar(not tt.visible and main.world.visible and main.entidades.visible, "4 toques seguidos destravam")
	tt.travar()
	var ini: Vector2 = tt._centro_cadeado()
	var ev_t := InputEventScreenTouch.new()
	ev_t.pressed = true
	ev_t.position = ini
	tt._input(ev_t)
	var ev_d := InputEventScreenDrag.new()
	ev_d.position = Vector2(tt._rect_barra().end.x, ini.y)
	tt._input(ev_d)
	checar(not tt.visible, "arrastar o cadeado até o fim destrava")


## 12/12: Minas Gerais (nível 500), Demônio das Cinzas (boss 500, set mítico), bosses com 45% menos vida,
## vocações mais parelhas contra boss (mago não toma IK, guerreiro sente o dano).
func _testes_12_12(p, Wb, D) -> void:
	print("\n--- 12/12: Minas Gerais, Demônio das Cinzas, set mítico, vocações ---")
	# --- Minas no mapa
	checar(Wb.poligonos_estado.has("mg") and Wb.estado_em(Wb.geo(-44.5, -18.5)) == "mg" and Wb.estado_em(Wb.geo(-41.5, -12.8)) == "ba"
		and Wb.estado_em(Wb.geo(-49.5, -16.0)) == "", "Minas Gerais no lugar certo do mapa")
	var caixa_mg: Rect2 = Wb.caixas_estado["mg"]
	checar(caixa_mg.size.x > 22000.0 and caixa_mg.size.y > 17000.0, "Minas do tamanho real (%d x %d)" % [int(caixa_mg.size.x), int(caixa_mg.size.y)])
	checar(Wb.estado_em(Wb.BELO_HORIZONTE) == "mg" and Wb.estado_em(Wb.MONTES_CLAROS) == "mg" and Wb.estado_em(Wb.UBERLANDIA) == "mg"
		and Wb.estado_em(Wb.CAIS_MG) == "mg" and not Wb.is_agua(Wb.CAIS_MG), "Belo Horizonte, Montes Claros e Uberlândia em terra em Minas")
	var lurar := {"tatu_ferro": "triangulo", "onca_pintada": "mata_mg", "minerador": "quadrilatero", "mula_sem_cabeca": "sul_mg"}
	var longe := {"saci": "espinhaco", "alma_penada": "veredas", "pisadeira": "jequitinhonha"}
	var xp_ok := true
	for t in lurar.keys():
		var xp: int = D.INIMIGOS[t]["xp"]
		if xp <= 25000 or xp > 45000 or D.INIMIGOS[t].get("distancia", false):
			xp_ok = false
	checar(xp_ok, "lurar em Minas: corpo a corpo, acima de 25 mil e até 45 mil XP")
	xp_ok = true
	for t in longe.keys():
		var xp: int = D.INIMIGOS[t]["xp"]
		if xp <= 60000 or xp > 120000 or not D.INIMIGOS[t].get("distancia", false):
			xp_ok = false
	checar(xp_ok, "um por um em Minas: de longe, acima de 60 mil e até 120 mil XP (Pisadeira 120 mil desde 12/12 noite)")
	var por_tipo := {}
	var fora := 0
	for s in main.spawns:
		if Wb.estado_em(s["pos"]) != "mg":
			continue
		if not por_tipo.has(s["tipo"]):
			por_tipo[s["tipo"]] = []
		por_tipo[s["tipo"]].append(s["pos"])
		if lurar.get(s["tipo"], longe.get(s["tipo"], "")) != Wb.parte_mg(s["pos"]):
			fora += 1
	checar(por_tipo.size() == 7, "Minas com 7 monstros (%s)" % ", ".join(por_tipo.keys()))
	checar(fora == 0, "cada parte de Minas tem um monstro só (%d fora)" % fora)
	var perto: Array = []
	var de_longe: Array = []
	for t in por_tipo.keys():
		(de_longe if D.INIMIGOS[t].get("distancia", false) else perto).append_array(por_tipo[t])
	var menor := INF
	for a in perto:
		for b in de_longe:
			menor = minf(menor, a.distance_to(b))
	checar(menor > 600.0, "Minas: corpo a corpo e de longe a mais de 600 px (%d)" % int(menor))
	var menor2 := INF
	var tipos: Array = por_tipo.keys()
	for i in tipos.size():
		for j in range(i + 1, tipos.size()):
			for a in por_tipo[tipos[i]]:
				for b in por_tipo[tipos[j]]:
					menor2 = minf(menor2, a.distance_to(b))
	checar(menor2 > 1000.0, "Minas: monstros de partes diferentes a mais de 1000 px (%d)" % int(menor2))
	var hordas_ok := true
	var txt := []
	for t in lurar.keys():
		txt.append("%s %d" % [t, por_tipo.get(t, []).size()])
		if por_tipo.get(t, []).size() < 60:
			hordas_ok = false
	checar(hordas_ok, "hordas cheias em Minas (%s)" % ", ".join(txt))
	checar(por_tipo.get("saci", []).size() >= 18 and por_tipo.get("alma_penada", []).size() >= 18 and por_tipo.get("pisadeira", []).size() >= 16,
		"um por um espalhados (saci %d, alma %d, pisadeira %d)" % [por_tipo.get("saci", []).size(), por_tipo.get("alma_penada", []).size(), por_tipo.get("pisadeira", []).size()])
	checar(Wb.nome_regiao(Wb.geo(-43.75, -20.9)) == "Quadrilátero Ferrífero" and Wb.nome_regiao(Wb.geo(-43.6, -18.3)) == "Serra do Espinhaço"
		and Wb.nome_regiao(Wb.BELO_HORIZONTE) == "Belo Horizonte" and Wb.nome_regiao(Wb.geo(-45.5, -21.1)) != "Minas Gerais", "nomes das partes de Minas")
	var fog_ok := true
	for f in Wb.pontos_fogueira.slice(33):
		if Wb.estado_em(f) != "mg" or Wb.is_agua(f) or not Wb.parte_mg(f) in ["trilha", "belo_horizonte", "montes_claros", "uberlandia"]:
			fog_ok = false
	checar(fog_ok and Wb.pontos_fogueira.size() == 40, "fogueiras de Minas em terra, fora das partes com monstros")
	checar(Wb.bordas_externas("mg").size() == Wb.poligonos_estado["mg"].size() - 9, "divisa Bahia–Minas sem parede (9 lados em comum)")
	# barco + carroça e teleporte
	main.bot.desligar()
	reviver(p)
	p.global_position = Wb.CAIS_PORTO
	p.mochila["moedas"] = D.PRECO_BARCO_MG + 50
	checar(main.viajar_para("mg") == "" and Wb.estado_em(p.global_position) == "mg" and main.lugar_barco() == "mg", "barco + carroça levam a Belo Horizonte")
	checar(int(p.mochila.get("moedas", 0)) == 50, "viagem para Minas custa %d" % D.PRECO_BARCO_MG)
	var tem := 0
	for d in main.DESTINOS_TELEPORTE:
		if d[0] in ["mg", "montes_claros", "uberlandia"] and Wb.estado_em(main.posicao_teleporte(d[0])) == "mg":
			tem += 1
	checar(tem == 3, "teleporte para Belo Horizonte, Montes Claros e Uberlândia")
	# a pé da Bahia para Minas (sem parede na divisa) e a borda de fora segura
	await esperar(3)
	p.global_position = Wb.geo(-43.5, -14.45)
	main.camera_reset()
	checar(Wb.estado_em(p.global_position) == "ba", "começa na Bahia, perto da divisa com Minas")
	p.entrada = Vector2(0, 1)
	await esperar(150)
	p.entrada = Vector2.ZERO
	checar(Wb.estado_em(p.global_position) == "mg", "atravessa a pé da Bahia para Minas (%s)" % Wb.nome_regiao(p.global_position))
	p.global_position = Wb.geo(-46.85, -21.3)
	main.camera_reset()
	p.entrada = Vector2(-1, 0)
	await esperar(150)
	p.entrada = Vector2.ZERO
	checar(Wb.estado_em(p.global_position) == "mg", "não sai de Minas pela borda oeste (São Paulo ainda não existe)")
	# --- bosses: 45% menos vida; Demônio das Cinzas no 500, só ele dá fragmento carmesim
	checar(int(D.INIMIGOS["lobisomem_branco"]["vida"]) == 99000 and int(D.INIMIGOS["colosso_cristal"]["vida"]) == 286000
		and int(D.INIMIGOS["anjo_caido"]["vida"]) == 577500 and int(D.INIMIGOS["dragao_dourado"]["vida"]) == 880000, "vida dos bosses 45% menor")
	var dem: Dictionary = D.INIMIGOS["demonio_cinzas"]
	checar(int(dem["nivel"]) == 500 and dem.get("boss", false) and Wb.arena_boss_em(Wb.ARENAS_BOSS["demonio_cinzas"]) == "demonio_cinzas"
		and not Wb.is_agua(Wb.ARENAS_BOSS["demonio_cinzas"]), "Demônio das Cinzas (boss 500) tem arena própria")
	var so_ele := true
	for id in D.INIMIGOS.keys():
		for linha in D.INIMIGOS[id].get("loot", []):
			if linha[0] == "fragmento_carmesim" and id != "demonio_cinzas":
				so_ele = false
	checar(so_ele, "só o Demônio das Cinzas deixa fragmento carmesim")
	var miticas := 0
	for v in ["guerreiro", "arqueiro", "mago"]:
		for id in D.pecas_miticas(v):
			if D.raridade(id) == 6 and D.ITENS.has(id):
				miticas += 1
	checar(miticas == 21 and D.RARIDADES[6]["nome"] == "Mítico", "set mítico: 21 peças carmesim (guerreiro, arqueiro, mago)")
	checar(int(D.ITENS["armadura_infernal"]["defesa"]) > int(D.ITENS["armadura_real"]["defesa"]) and int(D.ITENS["cajado_abismo"]["magia"]) > int(D.ITENS["cajado_sol"]["magia"]),
		"mítico mais forte que o dourado")
	checar(not D.pode_vender("fragmento_carmesim") and D.FRAGMENTOS_POR_PECA_MITICO > D.FRAGMENTOS_POR_PECA, "fragmento carmesim não vende e a peça mítica custa mais fragmentos")
	p.mochila["fragmento_carmesim"] = D.FRAGMENTOS_POR_PECA_MITICO - 1
	checar(main.trocar_fragmentos("armadura_infernal") != "", "sem fragmentos suficientes não troca")
	p.mochila["fragmento_carmesim"] = D.FRAGMENTOS_POR_PECA_MITICO
	checar(main.trocar_fragmentos("armadura_infernal") == "" and main.trocados == 1 and not p.mochila.has("fragmento_carmesim"), "troca 15 fragmentos carmesim por uma peça mítica")
	p.mochila["fragmento_dourado"] = 10
	checar(main.trocar_fragmentos("coroa_dourada") == "" and main.trocados == 1 and not p.mochila.has("fragmento_dourado"), "troca dourada continua funcionando")
	# --- vocações contra boss: nenhuma magia/golpe de boss mata de vida cheia; o guerreiro sente o dano
	var nivel0: int = p.nivel
	p.nivel = 500
	p.trocar_vocacao("mago", "single")
	p.vida = p.vida_max()
	p.invulneravel = 0.0
	var antes: float = p.vida
	p.receber_dano(99999.0, p.global_position + Vector2(10, 0), true)
	checar(p.estado != "morto" and antes - p.vida <= p.vida_max() * D.TETO_GOLPE_BOSS + 1.0, "mago não toma IK de boss (levou %d de %d)" % [int(antes - p.vida), int(p.vida_max())])
	checar(p.fator_dano() < 0.6, "mago tem proteção pelo nível (entra %d%%)" % int(p.fator_dano() * 100.0))
	reviver(p)
	p.trocar_vocacao("guerreiro", "single")
	checar(p.fator_dano() >= 0.05 - 0.0001, "guerreiro corta no máximo 95%% do dano (entra %.1f%%)" % (p.fator_dano() * 100.0))
	p.vida = p.vida_max()
	antes = p.vida
	p.receber_dano(float(dem["dano"]), p.global_position + Vector2(10, 0), true, float(dem["perfura"]))
	checar(antes - p.vida >= float(dem["dano"]) * float(dem["perfura"]) * 0.99, "golpe do Demônio fura a defesa do guerreiro (%d)" % int(antes - p.vida))
	p.nivel = nivel0
	reviver(p)
	p.mochila["moedas"] = 200
	main.viajar_para("porto")


## 12/12 tarde: loot automático (premium), cor do dano por elemento, single mais forte, mago bate no de longe.
func _testes_12_12_tarde(p, Wb, D) -> void:
	print("\n--- 12/12 tarde: loot automático, cor do dano, single ---")
	main.bot.desligar()
	reviver(p)
	# --- loot automático: premium recebe direto na mochila, sem saco (madeira: nada gasta nem compra sozinho)
	var lugar: Vector2 = p.global_position + Vector2(400, 0)
	var saco_em := func(pos: Vector2) -> bool:
		for c in main.entidades.get_children():
			if c.get_script() == main.LootBag and c.global_position.distance_to(pos) < 5.0 and c.itens.has("madeira"):
				return true
		return false
	main.premium = true
	main.auto_loot = true
	var madeira0 := int(p.mochila.get("madeira", 0))
	reviver(p)   # no GitHub o boneco às vezes ainda estava morto aqui (morto não pega loot)
	main.entregar_loot({"madeira": 3}, lugar)
	await esperar(3)
	checar(int(p.mochila.get("madeira", 0)) == madeira0 + 3 and not saco_em.call(lugar), "premium: loot vai direto para a mochila (sem saco)")
	main.auto_loot = false
	var lugar2: Vector2 = lugar + Vector2(0, 37)
	reviver(p)
	main.entregar_loot({"madeira": 3}, lugar2)
	await esperar(3)
	checar(int(p.mochila.get("madeira", 0)) == madeira0 + 3 and saco_em.call(lugar2), "loot automático desligado: cai o saco no chão")
	main.auto_loot = true
	main.premium = false
	checar(not main.loot_direto(), "sem premium não tem loot automático")
	main.premium = true
	# um monstro morto pelo jogador premium: o loot entra na mochila
	var m = main.Enemy.new()
	m.main = main
	m.configurar("lobo", p.global_position + Vector2(60, 0))
	main.entidades.add_child(m)
	await esperar(2)
	var total0 := 0
	for k in p.mochila.keys():
		total0 += int(p.mochila[k])
	m.receber_dano(999999, p.global_position)
	await esperar(3)
	var achou_saco := false
	for c in main.entidades.get_children():
		if c.get_script() == main.LootBag and c.global_position.distance_to(p.global_position + Vector2(60, 0)) < 40.0:
			achou_saco = true
	checar(not achou_saco, "monstro morto não deixa saco com o loot automático")
	# --- cor do número de dano por elemento
	checar(D.cor_dano("energia").b > 0.9 and D.cor_dano("energia").r < 0.6, "energia: número azul")
	checar(D.cor_dano("fogo").r > 0.9 and D.cor_dano("fogo").b < 0.3, "fogo: número laranja")
	checar(D.cor_dano("sagrado").r > 0.9 and D.cor_dano("sagrado").g > 0.8 and D.cor_dano("sagrado").b < 0.4, "sagrado: número amarelo")
	checar(D.cor_dano("gelo").b > 0.9 and D.cor_dano("gelo").g > D.cor_dano("energia").g, "gelo: azul mais claro que a energia")
	checar(D.cor_dano("terra").g > 0.8 and D.cor_dano("terra").r < 0.6, "terra: número verde")
	checar(D.cor_dano("fisico") == D.cor_dano("flecha_que_nao_existe"), "físico continua na cor normal")
	checar(D.elemento_dano("explosao") == "fogo" and D.elemento_dano("chuva") == "sagrado" and D.elemento_dano("terremoto") == "terra"
		and D.elemento_dano("orbe") == "energia" and D.elemento_dano("flecha") == "fisico", "cada magia/arma tem o seu elemento")
	var alvo = main.Enemy.new()
	alvo.main = main
	alvo.configurar("lobo", p.global_position + Vector2(300, 0))
	main.entidades.add_child(alvo)
	await esperar(2)
	alvo.vida = 1e9
	alvo.vida_max = 1e9
	main.dano_area(alvo.global_position, 50.0, 10, p.global_position, false, "fogo")
	checar(alvo.ultimo_elemento == "fogo", "dano em área de fogo chega como fogo no monstro")
	var proj = main.criar_projetil(alvo.global_position - Vector2(30, 0), Vector2.RIGHT, 10, "orbe", 200.0, false, 0.0, "energia")
	await esperar(10)
	checar(alvo.ultimo_elemento == "energia", "orbe do mago chega como energia")
	alvo.queue_free()
	# --- single mais forte e mais XP nos de matar um por um
	checar(D.MULT_SINGLE >= 1.2 and D.MULT_SINGLE < 1.45, "single dá +20% (12/12 noite: dano um pouco menor, hunt mais cheia)")
	# Pisadeira é a melhor hunt um por um (dono): mais XP por vida e a hunt mais cheia de Minas
	var raz := func(t): return float(D.INIMIGOS[t]["xp"]) / float(D.INIMIGOS[t]["vida"])
	checar(raz.call("pisadeira") > raz.call("saci") and raz.call("pisadeira") > raz.call("alma_penada")
		and D.INIMIGOS["pisadeira"]["xp"] > D.INIMIGOS["alma_penada"]["xp"], "Pisadeira dá mais XP por vida que Saci e Alma penada")
	# hunt um por um cheia (12/12 tarde: o boneco rodava sem bicho)
	var n_saci := 0
	var n_pisa := 0
	for sp in main.spawns:
		if sp["tipo"] == "saci":
			n_saci += 1
		elif sp["tipo"] == "pisadeira":
			n_pisa += 1
	checar(n_saci >= 35 and n_pisa >= 50 and n_pisa > n_saci, "hunt um por um cheia, Pisadeira a mais cheia (Saci %d, Pisadeira %d)" % [n_saci, n_pisa])
	checar(main.tempo_renascer("saci") <= 120.0, "Saci volta em até 2 minutos")


func _testes_diagnostico(p, Wb, D) -> void:
	print("\n--- 12/12 noite: fôlego do mago e diagnóstico ---")
	main.bot.desligar()
	reviver(p)
	# fôlego: a calça do mago (dourada e mítica) rouba fôlego como as do guerreiro e do arqueiro
	checar(float(D.ITENS["calca_sol"].get("roubo_folego", 0.0)) >= 0.01 and float(D.ITENS["calca_abismo"].get("roubo_folego", 0.0)) >= 0.015,
		"calça do Sol Eterno e do Abismo roubam fôlego")
	checar(float(D.ITENS["calca_sol#3"].get("roubo_folego", 0.0)) >= 0.01, "a calça forjada continua roubando fôlego")
	var diag = main.diag
	checar(diag != null, "diagnóstico ligado no jogo")
	diag.zerar()
	diag.sessao = {}
	diag.tempos.clear()
	diag.aquecendo = 0.0
	# um segundo lento vira episódio com a foto do momento
	diag.quadros = 6
	diag.pior_quadro = 0.31
	diag.medir("inimigos", 120000)
	diag._fechar_segundo(1.0)
	for i in 3:
		diag.quadros = 60
		diag._fechar_segundo(1.0)
	checar(diag.episodios.size() == 1 and int(diag.episodios[0]["foto"]["pior_ms"]) == 310
		and float(diag.episodios[0]["foto"]["ms_partes"]["inimigos"]) == 120.0, "FPS baixo vira uma queda com a foto do momento")
	diag.quadros = 8
	diag._fechar_segundo(5.0)
	checar(diag.episodios.size() == 1, "buraco grande (app minimizado) não conta como lag")
	checar(diag.aquecendo > 0.0, "volta do minimizado: espera o jogo assentar antes de medir")
	diag.aquecendo = 0.0
	var lugar: String = diag.lugar_de(p.global_position)
	checar(diag.por_regiao.has(lugar) and int(diag.por_regiao[lugar]["ruins"]) == 1, "FPS por lugar guarda os segundos ruins")
	# hunt: abates viram sessão com XP/h
	for i in 70:
		if i % 5 == 0:
			diag.matou("lobo", 1000)
		diag.quadros = 60
		diag._fechar_segundo(1.0)
	diag.gastou("pocao_vida", 2)
	diag._fechar_sessao()
	print("    sessões: ", diag.sessoes, " episodios: ", diag.episodios.size())
	checar(diag.sessoes.size() == 1 and int(diag.sessoes[0]["abates"]) == 14 and int(diag.sessoes[0]["xp"]) == 14000
		and int(diag.sessoes[0]["gastos"].get("pocao_vida", 0)) == 2, "abates viram uma sessão de hunt (14 abates, 14 mil XP)")
	var txt: String = diag.relatorio()
	checar(txt.contains("### FPS por lugar") and txt.contains("### Quedas de FPS") and txt.contains("### Hunts") and txt.contains("inimigos 120"),
		"relatório tem FPS por lugar, quedas e hunts")
	# muitas quedas: o endereço do GitHub ainda cabe
	for i in 40:
		diag.quadros = 5 + i % 10
		diag._fechar_segundo(1.0)
		for k in 3:
			diag.quadros = 60
			diag._fechar_segundo(1.0)
	checar(diag.episodios.size() <= diag.MAX_EPISODIOS, "guarda no máximo %d quedas" % diag.MAX_EPISODIOS)
	var notas = main.hud.notas_dev
	var url: String = notas.url_github()
	var corpo := url.substr(url.find("&body=") + 6)
	checar(url.contains("diagnostico") and corpo.length() <= notas.LIMITE_URL and corpo.uri_decode().contains("Quedas de FPS"),
		"relatório vai junto no GitHub e cabe no endereço (%d)" % corpo.length())
	checar(notas.contexto().contains("FPS"), "nota do microfone leva o FPS")
	diag.salvar()
	var outro = load("res://scripts/diagnostico.gd").new()
	outro.carregar()
	checar(outro.sessoes.size() == 1 and outro.episodios.size() == diag.episodios.size(), "relatório fica salvo no aparelho")
	outro.free()
	diag.zerar()
	checar(not diag.tem_dados() or diag.por_regiao.is_empty(), "depois de enviar começa do zero")
