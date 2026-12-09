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
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_rodar.call_deferred()


var D0: Node


func _rodar() -> void:
	D0 = root.get_node("Data")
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

	# magias por classe
	checar(p.magias() == ["cura"], "guerreiro tem cura")
	p.vida = 30
	p.mana = p.mana_max()
	var m: float = p.mana
	p.magia()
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
	p.receber_dano(99999, p.global_position)
	checar(p.estado == "morto", "jogador morre")
	checar(p.xp == 900, "perdeu 10%% da XP (%d)" % p.xp)
	checar(p.mochila.is_empty(), "perdeu a mochila")
	checar(p.skills["espada"] == 14, "skill cai ao morrer (%d)" % p.skills["espada"])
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

	# arqueiro: sagrado (metade do fogo) e cura leve
	p.adicionar_item("arco_curto", 1)
	p.usar_item("arco_curto")
	checar(p.magias() == ["sagrado", "cura_leve"], "arqueiro tem sagrado e cura")
	p.estado = "normal"
	p.cd_magia = 0
	p.mana = p.mana_max()
	p.lancar_magia(0)
	var achou_sagrado := false
	for filho in main.entidades.get_children():
		if "tipo" in filho and filho.get("tipo") == "sagrado":
			achou_sagrado = true
	checar(achou_sagrado, "arqueiro lança sagrado")
	p.cd_magia = 0
	p.vida = 10
	p.mana = p.mana_max()
	p.lancar_magia(1)
	checar(p.vida > 10 and p.vida <= 10 + p.valor_cura() * 0.5 * 1.1 + 1, "cura do arqueiro é a metade (%d)" % (p.vida - 10))
	# mago: fogo barato
	p.adicionar_item("cajado_aprendiz", 1)
	p.usar_item("cajado_aprendiz")
	checar(p.magias() == ["fogo"], "mago tem fogo")
	checar(p.custo_magia("fogo") < p.custo_magia("cura"), "fogo do mago gasta pouca mana")
	await esperar(30)

	# chefe
	var chefe: Node2D = null
	var qtd_chefes := 0
	for e in get_nodes_in_group("inimigos"):
		if e.eh_chefe:
			qtd_chefes += 1
			if chefe == null:
				chefe = e
	checar(qtd_chefes == 3, "3 Guardiões no mapa (%d)" % qtd_chefes)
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
	checar(main.chefe_derrotado and main.chefes_mortos.size() == 1, "chefe derrotado")
	main.tempo_jogo += main.TEMPO_VOLTA_CHEFE + 1.0
	main._checar_volta_dos_chefes()
	var vivos := 0
	for e in get_nodes_in_group("inimigos"):
		if e.eh_chefe and not e.is_queued_for_deletion():
			vivos += 1
	checar(vivos == 3, "Guardião volta depois de 30 minutos")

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
	p.mochila = {"osso": 10, "armadura_ferro": 1, "carne": 2}
	var ganho: int = main.vender_loot()
	checar(ganho == 10 * D2.preco("osso") + D2.preco("armadura_ferro") and p.mochila.has("carne") and not p.mochila.has("osso"), "vender todo o loot (+%d) mantém a comida" % ganho)
	var moedas_antes: int = p.mochila["moedas"]
	checar(main.comprar("pocao_vida") == "" and p.mochila.has("pocao_vida") and p.mochila["moedas"] < moedas_antes, "comprar poção")
	main.hud.fechar_painel_npc()

	# tarefas
	main.tarefas = []
	checar(main.aceitar_tarefa("lobo", 2) == "", "aceitar tarefa")
	var xp_t: int = p.xp
	var lobos := 0
	for e in get_nodes_in_group("inimigos"):
		if e.tipo == "lobo" and lobos < 2:
			lobos += 1
			e.receber_dano(9999, e.global_position)
	await esperar(2)
	checar(main.tarefas.is_empty() and main.tarefas_concluidas >= 1 and p.xp > xp_t + 36, "tarefa conclui e dá XP (%d)" % (p.xp - xp_t))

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

	# save guarda construções e tarefas
	main.aceitar_tarefa("urso", 20)
	main.salvar()
	var dados2 = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	checar(dados2["construidas"].size() >= 1 and dados2["tarefas"].size() == 1, "save guarda construções e tarefas")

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

	# dano: arqueiro +35% e mago +25%
	checar(is_equal_approx(p.ATAQUES["arco"]["mult"], 1.35) and is_equal_approx(p.BONUS_MAGO, 1.25), "arqueiro +35%% por flecha, mago +25%%")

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

	print("\nRESULTADO: %s (%d falhas)" % ["PASSOU" if falhas == 0 else "FALHOU", falhas])
	quit(1 if falhas > 0 else 0)
