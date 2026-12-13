extends Node2D
## Monta o jogo: mundo, jogador, inimigos, fogueiras, HUD, morte e salvamento.

const World = preload("res://scripts/world.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Projectile = preload("res://scripts/projectile.gd")
const LootBag = preload("res://scripts/loot_bag.gd")
const Bonfire = preload("res://scripts/bonfire.gd")
const Bush = preload("res://scripts/bush.gd")
const FloatText = preload("res://scripts/float_text.gd")
const Hud = preload("res://scripts/hud.gd")
const Building = preload("res://scripts/building.gd")
const Npc = preload("res://scripts/npc.gd")
const Bot = preload("res://scripts/bot.gd")
const CacaFora = preload("res://scripts/caca_fora.gd")
const CacheMonstros = preload("res://scripts/cache_monstros.gd")
const Visual = preload("res://scripts/visual.gd")
const Efeito = preload("res://scripts/efeito.gd")
const Diagnostico = preload("res://scripts/diagnostico.gd")

const SEMENTE_MUNDO := 1910
const ARQUIVO_SAVE := "user://save.json"
const RAIO_INTERACAO := 70.0

var world: Node2D
var entidades: Node2D
var player: CharacterBody2D
var hud: Control
var fogueiras: Array = []
var arbustos: Array = []
var spawns: Array = []          # {tipo, pos, no}
var chefe_derrotado := false     # algum Guardião já caiu (estatística)
const TEMPO_VOLTA_CHEFE := 1800.0  # 30 minutos de jogo
const TEMPO_RENASCER_MONSTRO := 120.0  # monstros comuns voltam em 2 minutos (longe da sua vista; era 3 até 11/12)
const TEMPO_RENASCER_UM_POR_UM := 120.0  # os de matar um por um (de longe): mesmo tempo dos outros (60 s deixava o single forte demais)
var chefes_mortos := {}           # índice da arena -> tempo_jogo em que morreu
var rei_morto_em := -1.0          # tempo_jogo em que o Rei Dourado (boss diário) morreu; -1 = vivo
var bosses_mortos := {}           # id do boss -> tempo_jogo em que morreu (volta em Data.INIMIGOS[id]["volta"])
var volta_boss := Vector2.INF     # onde estava antes de entrar na arena (o portal leva de volta)
var tempo_jogo := 0.0
## Relógio real (segundos Unix) do último quadro: o tempo dos chefes corre mesmo com o jogo fechado ou minimizado.
var ultimo_relogio := 0.0
var t_checar_chefes := 0.0
var tremor := 0.0

# câmera própria: segue o jogador e pode inclinar a visão (chão achatado, personagens em pé)
const ZOOM := 1.6
const INCLINACAO := 0.72        # 1.0 = vista de cima
var camera_inclinada := true
var graficos_rapidos := true    # true = desenha em 1280x720 e amplia (bem mais leve no celular)
var pos_camera := Vector2.ZERO
var achatamento := INCLINACAO   # valor atual (anima ao trocar)

# clima das Terras Sombrias
var escurecer: CanvasModulate
var vinheta: TextureRect
var nivel_escuro := 0.0
var regiao_atual := ""

# exploração (névoa do minimapa): 1 byte por célula do mapa
var explorado := PackedByteArray()
var imagem_nevoa: Image
var textura_nevoa: ImageTexture
var t_explorar := 0.0

# vilas, construções e tarefas
var npcs: Array = []
var construcoes: Array = []      # casas e cercas (das vilas e do jogador)
var construidas: Array = []      # o que o jogador construiu: {tipo, x, y, ang}
## Tasks automáticas: tipo de monstro -> {etapa, feitos}. Todo monstro morto conta na task dele.
var tasks := {}
var nivel_hunt := {}         # tipo de monstro -> 0 Fácil, 1 Médio, 2 Difícil (Data.NIVEIS_HUNT)
var tasks_concluidas := 0
var tasks_recentes: Array = []   # últimos tipos caçados (para o HUD)
## Conta premium: libera "vender tudo" direto da mochila e o teleporte rápido para a Ilha Esquecida.
## Ainda sem pagamento: o personagem do dono tem premium infinito (ligado por padrão; dá para desligar no painel premium).
var premium := true
var venda_regras: Array = Data.VENDA_PADRAO.duplicate()  # regra do "vender tudo" por raridade
var vocacao_escolhida := false   # false = abre a escolha de vocação ao começar
var pedir_vocacao := true        # os testes desligam para não pausar o jogo
var t_rebrotar := 0.0
var bot: Node
var caca_fora: Node   # caça com o jogo minimizado (caca_fora.gd)
var diag: Node        # diagnóstico de FPS e XP/h para o relatório (diagnostico.gd)
var cache_monstros: Node
var t_autosave := 60.0
var t_economia := 0.0
## Compra automática (premium, dono 11/12): quando acaba, compra sozinho até esta quantidade (0 = não compra).
var auto_compra := {"pocao_vida": 100, "pocao_mana": 100, "carne": 50}
# loot automático (premium, dono 12/12): o que o monstro deixa vai direto para a mochila, sem saco no chão
var auto_loot := true
var t_auto_compra := 0.0
var visto_auto := {}   # quantos tinha na última olhada (só repõe o que foi gasto)
const OPCOES_AUTO_COMPRA := [0, 25, 50, 100, 200, 500]
const REPOR_ABAIXO := 5    # "acabou": repõe quando fica com menos que isso


func _ready() -> void:
	_configurar_teclas()
	world = World.new()
	world.name = "Mundo"
	add_child(world)
	world.gerar(SEMENTE_MUNDO)

	entidades = Node2D.new()
	entidades.name = "Entidades"
	entidades.y_sort_enabled = true
	add_child(entidades)

	for p in world.pontos_fogueira:
		var f := Bonfire.new()
		f.position = p
		entidades.add_child(f)
		fogueiras.append(f)
	for p in world.pos_arbustos:
		var b := Bush.new()
		b.position = p
		entidades.add_child(b)
		arbustos.append(b)

	player = Player.new()
	player.name = "Jogador"
	player.main = self
	player.position = world.inicio
	player.ponto_renascer = world.inicio
	entidades.add_child(player)
	_itens_iniciais()

	for f in fogueiras:
		f.main = self
	for v in world.vilas:
		for c in v["casas"]:
			_criar_construcao("casa", c, 0.0, false)
		for n in v["npcs"]:
			var npc := Npc.new()
			npc.main = self
			npc.tipo = n["tipo"]
			npc.position = n["pos"]
			entidades.add_child(npc)
			npcs.append(npc)
	_criar_clima()
	_criar_nevoa()
	cache_monstros = CacheMonstros.new()
	cache_monstros.name = "CacheMonstros"
	add_child(cache_monstros)
	bot = Bot.new()
	bot.name = "Bot"
	bot.main = self
	add_child(bot)
	caca_fora = CacaFora.new()
	caca_fora.name = "CacaFora"
	caca_fora.main = self
	add_child(caca_fora)
	diag = Diagnostico.new()
	diag.name = "Diagnostico"
	diag.main = self
	add_child(diag)

	var camada := CanvasLayer.new()
	camada.layer = 10
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	hud = Hud.new()
	hud.main = self
	camada.add_child(hud)

	_gerar_spawns()
	_carregar()
	for c in construidas:
		var pos_c := Vector2(float(c["x"]), float(c["y"]))
		if String(c["tipo"]) == "fogueira":
			var f := Bonfire.new()
			f.position = pos_c
			f.main = self
			f.acesa = true
			entidades.add_child(f)
			fogueiras.append(f)
		else:
			_criar_construcao(String(c["tipo"]), pos_c, float(c.get("ang", 0.0)), true)
	_criar_inimigos()
	achatamento = INCLINACAO if camera_inclinada else 1.0
	aplicar_graficos()
	camera_reset()
	_explorar(true)
	hud.mensagem("Bem-vindo ao Norte. Encontre fogueiras e sobreviva.", Color(1, 0.8, 0.5))
	hud.mensagem("Na vila: o Mercador compra seu loot. Toda caça conta como task, sem precisar pegar.", Color(0.8, 0.9, 0.6))
	hud.mensagem("Bosses: toque no ícone BOSS no alto da tela.", Color(0.9, 0.6, 0.5))
	if not vocacao_escolhida and pedir_vocacao:
		hud.abrir_vocacao.call_deferred()


## No celular o app pode ser fechado a qualquer hora: salva ao ir para segundo plano.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if player != null and player.estado != "morto":
			salvar()
		if diag:
			diag.salvar()


func _configurar_teclas() -> void:
	# Teclado só para testar no PC. No celular tudo é por toque.
	var teclas := {
		"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN],
		"esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
		"atacar": [KEY_J], "esquivar": [KEY_SPACE, KEY_K], "magia": [KEY_L], "magia2": [KEY_U], "luz": [KEY_O], "auto": [KEY_B], "microfone": [KEY_M],
		"usar": [KEY_E], "comer": [KEY_F], "pocao": [KEY_Q], "mochila": [KEY_I, KEY_TAB],
	}
	for acao in teclas.keys():
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for tecla in teclas[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			InputMap.action_add_event(acao, ev)


func _itens_iniciais() -> void:
	# começa com espada, mas leva um arco e um cajado para testar as outras classes
	player.mochila = {"frutas": 3, "pocao_vida": 1, "arco_curto": 1, "cajado_aprendiz": 1}
	player.limpar_equipamento()
	player.equip["arma"] = "espada_curta"
	player.equip["capa"] = "capa_viajante"


func _gerar_spawns() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 99
	var tentativas := 0
	while spawns.size() < 150 and tentativas < 2000:
		tentativas += 1
		# mapa antigo: mesma sequência de antes, deslocada para baixo
		var p := Vector2(rng.randf_range(150, world.LARGURA_ANTIGA - 150), rng.randf_range(150, 6000.0 - 150)) + Vector2(0, world.DESLOCAMENTO_SUL)
		if world.is_agua(p) or p.distance_to(world.inicio) < 650.0 or _perto_de_arena(p, 650.0):
			continue
		var perto_fogueira := false
		for f in world.pontos_fogueira:
			if p.distance_to(f) < 380.0:
				perto_fogueira = true
		if perto_fogueira:
			continue
		var z: float = world.zona(p)
		var r := rng.randf()
		var tipo := "lobo"
		if z < 0.3:
			tipo = "lobo"
		elif z < 0.55:
			tipo = "lobo" if r < 0.4 else "esqueleto"
		elif z < 0.8:
			tipo = "esqueleto" if r < 0.35 else ("troll" if r < 0.65 else "espectro")
		else:
			tipo = "troll" if r < 0.4 else "espectro"
		var quantidade := 1
		if tipo == "lobo":
			quantidade = rng.randi_range(1, 3)
		for i in quantidade:
			spawns.append({"tipo": tipo, "pos": p + Vector2(i * 34, (i % 2) * 30), "no": null})
	# 11/12: o Guardião das Cinzas e o Rei Dourado saíram do mapa; os bosses ficam nas arenas (ícone BOSS)
	for id_b in Data.BOSSES:
		spawns.append({"tipo": id_b, "pos": world.ARENAS_BOSS[id_b], "no": null, "boss": id_b})
	_gerar_spawns_sombrios()
	_gerar_spawns_leste()
	_gerar_spawns_ilha()
	_gerar_spawns_ilha3()
	_gerar_spawns_pe()
	_gerar_spawns_ba()
	_gerar_spawns_mg()


## Brasil · Pernambuco (mangue). Tudo corpo a corpo. Cada parte tem um monstro só, separada das outras por mata
## fechada (world.ZONAS_PE); os spawns ficam a FOLGA_PE da divisa, então monstros de partes vizinhas ficam a
## mais de 1300 px. Leste → oeste: Capibaribe (uçá 9 mil), Beberibe (guaiamum 11 mil), Lagoa dos Jacarés (13 mil),
## Manguetown (homem-caranguejo 15 mil): hordas para lurar. Mangue Profundo: Perna Cabeluda (25 mil, norte) e
## Caranguejo-rei (35 mil, sul), soltos, um por um.
const FOLGA_PE := 350.0
const HORDAS_PE := [["capibaribe", "caranguejo_uca", 14], ["beberibe", "guaiamum", 14], ["jacare", "jacare_papo", 13], ["manguetown", "homem_caranguejo", 13]]
## [parte, monstro, quantos, espaço mínimo]. 12/12 noite: mais juntos (dono: "coloque mais junto").
const FORTES_PE := [["perna", "perna_cabeluda", 80, 200.0], ["rei", "caranguejo_rei", 70, 200.0]]


func _gerar_spawns_pe() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 8181
	var caixa: Rect2 = world.caixas_estado["pe"]
	var grade := {}   # spawns de Pernambuco (só eles ficam perto uns dos outros; mais rápido que olhar a lista toda)
	for zona in HORDAS_PE:
		var tentativas := 0
		var hordas := 0
		while hordas < int(zona[2]) and tentativas < 20000:
			tentativas += 1
			var c := Vector2(rng.randf_range(caixa.position.x, caixa.end.x), rng.randf_range(caixa.position.y, caixa.end.y))
			if world.estado_em(c) != "pe" or world.parte_pe(c) != zona[0] or world.folga_parte_pe(c) < FOLGA_PE:
				continue
			if world.distancia_borda_estado(c, "pe") < 260.0 or not _lugar_livre_ilha(c) or _perto_na_grade(grade, c, 420.0):
				continue
			var quantidade := rng.randi_range(5, 7)
			for i in quantidade:
				var p := c + Vector2.from_angle(i * TAU / quantidade) * rng.randf_range(40, 120)
				if world.is_agua(p) or world.estado_em(p) != "pe":
					continue
				spawns.append({"tipo": zona[1], "pos": p, "no": null})
				_marcar_na_grade(grade, p)
			hordas += 1
	for zona in FORTES_PE:
		var tentativas := 0
		var criados := 0
		while criados < int(zona[2]) and tentativas < 60000:
			tentativas += 1
			var p := Vector2(rng.randf_range(caixa.position.x, caixa.end.x), rng.randf_range(caixa.position.y, caixa.end.y))
			if world.estado_em(p) != "pe" or world.parte_pe(p) != zona[0] or world.folga_parte_pe(p) < FOLGA_PE - 100.0:
				continue
			if world.distancia_borda_estado(p, "pe") < 200.0 or not _lugar_livre_ilha(p) or _perto_na_grade(grade, p, float(zona[3])):
				continue
			spawns.append({"tipo": zona[1], "pos": p, "no": null})
			_marcar_na_grade(grade, p)
			criados += 1


## Brasil · Bahia. Mais forte que Pernambuco (lurar 17 a 25 mil XP, um por um 40 a 60 mil).
## Hordas corpo a corpo para lurar: Raso da Catarina (bode-do-sertão 17 mil), Terra do Cangaço (cangaceiro 19,5 mil),
## Chapadões do Oeste (lobo-guará 22 mil), Barrancas do São Francisco (carranca viva 25 mil).
## De longe, um por um: Chapada Diamantina (garimpeiro 40 mil), Mata Atlântica (Curupira 50 mil),
## Costa do Descobrimento (Caipora 60 mil). Corpo a corpo a FOLGA_PERTO da divisa da parte, de longe a FOLGA_DISTANCIA.
const HORDAS_BA := [["raso", "bode_sertao", 17], ["cangaco", "cangaceiro", 17], ["cerrado", "lobo_guara", 21], ["francisco", "carranca", 20]]
const FORTES_BA := [["chapada", "garimpeiro", 90, 200.0], ["mata", "curupira", 90, 200.0], ["descobrimento", "caipora", 80, 200.0]]


func _gerar_spawns_ba() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 8282
	# grade de 600 px com os spawns já postos na Bahia (procurar em todos os 1700 spawns deixava a carga 1 s mais lenta)
	var grade := {}
	var perto := func(p: Vector2, distancia: float) -> bool:
		return _perto_na_grade(grade, p, distancia)
	var marcar := func(p: Vector2) -> void:
		_marcar_na_grade(grade, p)
	for zona in HORDAS_BA:
		var caixa: Rect2 = world.caixa_parte_ba(zona[0])
		var tentativas := 0
		var hordas := 0
		while hordas < int(zona[2]) and tentativas < 12000:
			tentativas += 1
			var c := Vector2(rng.randf_range(caixa.position.x, caixa.end.x), rng.randf_range(caixa.position.y, caixa.end.y))
			if world.estado_em(c) != "ba" or world.parte_ba(c) != zona[0] or world.folga_parte_ba(c) < FOLGA_PERTO + 150.0:
				continue
			if perto.call(c, 480.0) or world.distancia_borda_estado(c, "ba") < 260.0 or not _lugar_livre_ilha(c):
				continue
			var quantidade := rng.randi_range(6, 8)   # 11/12: hordas maiores (eram 5 a 7)
			for i in quantidade:
				var p := c + Vector2.from_angle(i * TAU / quantidade) * rng.randf_range(40, 120)
				if world.is_agua(p) or world.estado_em(p) != "ba":
					continue
				spawns.append({"tipo": zona[1], "pos": p, "no": null})
				marcar.call(p)
			hordas += 1
	for zona in FORTES_BA:
		var caixa: Rect2 = world.caixa_parte_ba(zona[0])
		var tentativas := 0
		var criados := 0
		while criados < int(zona[2]) and tentativas < 60000:
			tentativas += 1
			var p := Vector2(rng.randf_range(caixa.position.x, caixa.end.x), rng.randf_range(caixa.position.y, caixa.end.y))
			if world.estado_em(p) != "ba" or world.parte_ba(p) != zona[0] or world.folga_parte_ba(p) < FOLGA_DISTANCIA:
				continue
			if perto.call(p, float(zona[3])) or world.distancia_borda_estado(p, "ba") < 200.0 or not _lugar_livre_ilha(p):
				continue
			spawns.append({"tipo": zona[1], "pos": p, "no": null})
			marcar.call(p)
			criados += 1


## Brasil · Minas Gerais (12/12, nível 500+). Lurar de 30 a 42 mil XP, um por um (de longe) de 80 a 110 mil.
## Hordas: Triângulo Mineiro (tatu-de-ferro 30 mil), Zona da Mata (onça-pintada 34 mil), Quadrilátero Ferrífero
## (minerador assombrado 38 mil), Sul de Minas (mula sem cabeça 42 mil). De longe: Serra do Espinhaço (Saci 80 mil),
## Grande Sertão: Veredas (alma penada 95 mil), Vale do Jequitinhonha (Pisadeira 110 mil).
const HORDAS_MG := [["triangulo", "tatu_ferro", 16], ["mata_mg", "onca_pintada", 16], ["quadrilatero", "minerador", 16], ["sul_mg", "mula_sem_cabeca", 16]]
## Pisadeira é a melhor hunt um por um (dono 12/12 noite): a mais cheia e a de mais XP.
const FORTES_MG := [["espinhaco", "saci", 40, 210.0], ["veredas", "alma_penada", 38, 210.0], ["jequitinhonha", "pisadeira", 75, 180.0]]


func _gerar_spawns_mg() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 9393
	var grade := {}
	for zona in HORDAS_MG:
		var caixa: Rect2 = world.caixa_parte_mg(zona[0])
		var tentativas := 0
		var hordas := 0
		while hordas < int(zona[2]) and tentativas < 12000:
			tentativas += 1
			var c := Vector2(rng.randf_range(caixa.position.x, caixa.end.x), rng.randf_range(caixa.position.y, caixa.end.y))
			if world.estado_em(c) != "mg" or world.parte_mg(c) != zona[0] or world.folga_parte_mg(c) < FOLGA_PERTO + 150.0:
				continue
			if _perto_na_grade(grade, c, 480.0) or world.distancia_borda_estado(c, "mg") < 260.0 or not _lugar_livre_ilha(c):
				continue
			var quantidade := rng.randi_range(6, 8)
			for i in quantidade:
				var p := c + Vector2.from_angle(i * TAU / quantidade) * rng.randf_range(40, 120)
				if world.is_agua(p) or world.estado_em(p) != "mg":
					continue
				spawns.append({"tipo": zona[1], "pos": p, "no": null})
				_marcar_na_grade(grade, p)
			hordas += 1
	for zona in FORTES_MG:
		var caixa: Rect2 = world.caixa_parte_mg(zona[0])
		var tentativas := 0
		var criados := 0
		while criados < int(zona[2]) and tentativas < 60000:
			tentativas += 1
			var p := Vector2(rng.randf_range(caixa.position.x, caixa.end.x), rng.randf_range(caixa.position.y, caixa.end.y))
			if world.estado_em(p) != "mg" or world.parte_mg(p) != zona[0] or world.folga_parte_mg(p) < FOLGA_DISTANCIA:
				continue
			if _perto_na_grade(grade, p, float(zona[3])) or world.distancia_borda_estado(p, "mg") < 200.0 or not _lugar_livre_ilha(p):
				continue
			spawns.append({"tipo": zona[1], "pos": p, "no": null})
			_marcar_na_grade(grade, p)
			criados += 1


## Quanto tempo um monstro comum leva para voltar: os de matar um por um voltam mais rápido.
func tempo_renascer(tipo: String) -> float:
	var d: Dictionary = Data.INIMIGOS.get(tipo, {})
	return TEMPO_RENASCER_UM_POR_UM if d.get("distancia", false) else TEMPO_RENASCER_MONSTRO


## Grade de 600 px para achar spawns perto sem olhar a lista inteira (distância até 600).
func _perto_na_grade(grade: Dictionary, p: Vector2, distancia: float) -> bool:
	var c := Vector2i(floori(p.x / 600.0), floori(p.y / 600.0))
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for q: Vector2 in grade.get(c + Vector2i(dx, dy), []):
				if q.distance_to(p) < distancia:
					return true
	return false


func _marcar_na_grade(grade: Dictionary, p: Vector2) -> void:
	var c := Vector2i(floori(p.x / 600.0), floori(p.y / 600.0))
	if not grade.has(c):
		grade[c] = []
	grade[c].append(p)


func _perto_de_spawn(p: Vector2, distancia: float) -> bool:
	for s2 in spawns:
		if s2["pos"].distance_to(p) < distancia:
			return true
	return false


## Ilha Gélida (ilha 3).
##  - sul (planície de neve): lobos glaciais e yetis em grupinhos de 2–3, para aquecer;
##  - oeste (geleira): hordas de 5–7 para lurar (yeti, minotauro de gelo, golem de cristal), até 10 mil XP,
##    e gárgulas de gelo soltas (corpo a corpo, um por um);
##  - leste (bosque de cristal) e norte (trono do inverno): monstros que atacam DE LONGE para matar
##    um por um (feiticeira, lich do inverno, dragão de gelo), de 14 a 20 mil XP.
## Regra (pedido do dono, 10/12): corpo a corpo e de longe nunca no mesmo ambiente. Os de longe ficam
## a FOLGA_DISTANCIA da divisa e os corpo a corpo a FOLGA_PERTO, para quem luta na geleira não levar
## tiro (aggro dos de longe ~480) e o bot do guerreiro não se perder.
const FOLGA_DISTANCIA := 600.0
const FOLGA_PERTO := 300.0


func _gerar_spawns_ilha3() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 30303
	var ilha: Rect2 = world.ILHA3.grow(-450.0)
	# sul
	var criados := 0
	var tentativas := 0
	while criados < 26 and tentativas < 2000:
		tentativas += 1
		var p := Vector2(rng.randf_range(ilha.position.x, ilha.end.x), rng.randf_range(world.SUL_ILHA3 + FOLGA_PERTO + 100.0, ilha.end.y - 350.0))
		if not _lugar_livre_ilha(p):
			continue
		var tipo := _sortear([["lobo_glacial", 3], ["yeti", 2]], rng.randf())
		for i in rng.randi_range(2, 3):
			spawns.append({"tipo": tipo, "pos": p + Vector2.from_angle(i * 2.1) * 60.0, "no": null})
		criados += 1
	# geleira (oeste): hordas, longe do bosque de cristal e do trono (onde ficam os de longe)
	tentativas = 0
	var hordas := 0
	var centros: Array = []
	while hordas < 30 and tentativas < 3000:
		tentativas += 1
		var c := Vector2(rng.randf_range(ilha.position.x + 100, world.MEIO_ILHA3 - FOLGA_PERTO - 130.0),
			rng.randf_range(world.NORTE_ILHA3 + FOLGA_PERTO + 130.0, world.SUL_ILHA3 - 200.0))
		if not _lugar_livre_ilha(c):
			continue
		var tipo := _sortear([["yeti", 3], ["minotauro_gelo", 3], ["lobo_glacial", 2], ["golem_cristal", 2]], rng.randf())
		var quantidade := rng.randi_range(5, 7)
		for i in quantidade:
			var p := c + Vector2.from_angle(i * TAU / quantidade) * rng.randf_range(40, 120)
			if world.is_agua(p):
				continue
			spawns.append({"tipo": tipo, "pos": p, "no": null})
		centros.append(c)
		hordas += 1
	# gárgulas de gelo (corpo a corpo) soltas na geleira, entre as hordas
	tentativas = 0
	criados = 0
	while criados < 14 and tentativas < 2000:
		tentativas += 1
		var p := Vector2(rng.randf_range(ilha.position.x + 100, world.MEIO_ILHA3 - FOLGA_PERTO - 100.0),
			rng.randf_range(world.NORTE_ILHA3 + FOLGA_PERTO + 100.0, world.SUL_ILHA3 - 200.0))
		if not _lugar_livre_ilha(p):
			continue
		var perto := false
		for c in centros:
			if c.distance_to(p) < 380.0:
				perto = true
				break
		if perto:
			continue
		spawns.append({"tipo": "gargula_gelo", "pos": p, "no": null})
		criados += 1
	# bosque de cristal (leste) e trono do inverno (norte): só os que atacam de longe, um por um
	tentativas = 0
	criados = 0
	while criados < 65 and tentativas < 4000:
		tentativas += 1
		var p := Vector2(rng.randf_range(ilha.position.x, ilha.end.x), rng.randf_range(ilha.position.y, world.SUL_ILHA3 - FOLGA_DISTANCIA))
		var parte: String = world.parte_ilha3(p)
		if parte == "geleira" or not _lugar_livre_ilha(p):
			continue
		# longe da geleira (corpo a corpo)
		if parte == "cristal" and p.x < world.MEIO_ILHA3 + FOLGA_DISTANCIA:
			continue
		if parte == "trono" and p.y > world.NORTE_ILHA3 - FOLGA_DISTANCIA and p.x < world.MEIO_ILHA3 + FOLGA_DISTANCIA:
			continue
		var perto := false
		for s2 in spawns:
			if s2["pos"].distance_to(p) < 360.0:
				perto = true
				break
		if perto:
			continue
		var tipo := _sortear([["feiticeira_gelo", 3], ["lich_gelo", 1]], rng.randf()) if parte == "cristal" \
			else _sortear([["lich_gelo", 3], ["dragao_gelo", 3], ["feiticeira_gelo", 1]], rng.randf())
		spawns.append({"tipo": tipo, "pos": p, "no": null})
		criados += 1


## Ilha Esquecida. Andar 0: corpo a corpo; no norte, infestações (hordas grandes) para
## o cavaleiro juntar e matar em área. Andar de cima: monstros que atacam de longe,
## espalhados, para arqueiro e mago matarem um por um.
func _gerar_spawns_ilha() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 9001
	var ilha: Rect2 = world.ILHA.grow(-450.0)
	var cima: Rect2 = world.ANDAR_CIMA.grow(-300.0)
	var tentativas := 0
	var criados := 0
	# sul do andar 0: monstros soltos
	while criados < 45 and tentativas < 2000:
		tentativas += 1
		var p := Vector2(rng.randf_range(ilha.position.x, ilha.end.x), rng.randf_range(6400.0, ilha.end.y - 350.0))
		if not _lugar_livre_ilha(p):
			continue
		var tipo := _sortear([["lagarto_guerreiro", 3], ["serpente", 2]], rng.randf())
		spawns.append({"tipo": tipo, "pos": p, "no": null})
		criados += 1
	# norte do andar 0: infestações de 5 a 8
	tentativas = 0
	var hordas := 0
	while hordas < 32 and tentativas < 2000:
		tentativas += 1
		var c := Vector2(rng.randf_range(ilha.position.x + 100, ilha.end.x - 100), rng.randf_range(ilha.position.y + 250, 5900.0))
		if not _lugar_livre_ilha(c):
			continue
		var tipo := _sortear([["lagarto_guerreiro", 3], ["serpente", 3], ["draconato", 2], ["brutamontes", 1]], rng.randf())
		var quantidade := rng.randi_range(5, 7)
		for i in quantidade:
			var p := c + Vector2.from_angle(i * TAU / quantidade) * rng.randf_range(40, 120)
			if world.is_agua(p):
				continue
			spawns.append({"tipo": tipo, "pos": p, "no": null})
		hordas += 1
	# andar de cima: atiradores espalhados
	tentativas = 0
	criados = 0
	while criados < 60 and tentativas < 2000:
		tentativas += 1
		var p := Vector2(rng.randf_range(cima.position.x, cima.end.x), rng.randf_range(cima.position.y, cima.end.y))
		if not _lugar_livre_ilha(p):
			continue
		var perto := false
		for s in spawns:
			if s["pos"].distance_to(p) < 380.0:
				perto = true
				break
		if perto:
			continue
		var tipo := _sortear([["xama_lagarto", 4], ["vigia_arcano", 3], ["dragao_jovem", 2], ["lich", 1]], rng.randf())
		spawns.append({"tipo": tipo, "pos": p, "no": null})
		criados += 1


func _lugar_livre_ilha(p: Vector2) -> bool:
	if world.is_agua(p) or world._perto_de_escada(p, 420.0) or world._perto_de_vila(p, 900.0):
		return false
	if p.distance_to(world.ARENA_REI) < world.RAIO_ARENA_REI + 380.0:
		return false
	for f in world.pontos_fogueira:
		if p.distance_to(f) < 450.0:
			return false
	return true


## Leste: Bosque Antigo (javalis, ursos, bandidos, ents) e Costa (homens-peixe).
func _gerar_spawns_leste() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 4242
	var criados := 0
	var tentativas := 0
	while criados < 150 and tentativas < 3000:
		tentativas += 1
		var p := Vector2(rng.randf_range(world.LARGURA_ANTIGA + 150, world.INICIO_MAR - 120), rng.randf_range(world.LIMITE_SOMBRIO + 200, world.ALTURA_ANTIGA - 150))
		if world.is_agua(p) or world._perto_de_vila(p, 700.0) or world.is_estrada(p):
			continue
		var perto_fogueira := false
		for f in world.pontos_fogueira:
			if p.distance_to(f) < 380.0:
				perto_fogueira = true
		if perto_fogueira:
			continue
		var tabela: Array
		if p.x > world.INICIO_COSTA - 150:
			tabela = [["homem_peixe", 1]]
		elif p.y < 5200:
			tabela = [["urso", 3], ["ent", 2], ["bandido_arqueiro", 2], ["bandido", 2]]
		elif p.y < 7200:
			tabela = [["javali", 3], ["urso", 2], ["bandido", 3], ["bandido_arqueiro", 2]]
		else:
			tabela = [["javali", 5], ["bandido", 2], ["bandido_arqueiro", 1]]
		var tipo := _sortear(tabela, rng.randf())
		var quantidade := 1
		if tipo == "javali" or tipo == "bandido":
			quantidade = rng.randi_range(1, 3)
		for i in quantidade:
			spawns.append({"tipo": tipo, "pos": p + Vector2(i * 36, (i % 2) * 32), "no": null})
			criados += 1


func _sortear(tabela: Array, r: float) -> String:
	var total := 0.0
	for linha in tabela:
		total += float(linha[1])
	var alvo := r * total
	for linha in tabela:
		alvo -= float(linha[1])
		if alvo <= 0.0:
			return linha[0]
	return tabela[-1][0]


## Terras Sombrias: quanto mais ao norte, mais forte.
func _gerar_spawns_sombrios() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 777
	var criados := 0
	var tentativas := 0
	while criados < 120 and tentativas < 3000:
		tentativas += 1
		var p := Vector2(rng.randf_range(150, world.LARGURA_ANTIGA - 150), rng.randf_range(150, world.LIMITE_SOMBRIO - 250))
		if world.is_agua(p) or _perto_de_arena(p, 700.0):
			continue
		var perto_fogueira := false
		for f in world.pontos_fogueira:
			if p.distance_to(f) < 380.0:
				perto_fogueira = true
		if perto_fogueira:
			continue
		var fundo: float = world.profundidade(p)
		var r := rng.randf()
		# [tipo, peso] por faixa: entrada, meio e fundo das Terras Sombrias
		var tabela: Array
		if fundo < 0.35:
			tabela = [["lobo_sombrio", 4], ["cavaleiro_negro", 3], ["aranha", 3]]
		elif fundo < 0.7:
			tabela = [["lobo_sombrio", 2], ["cavaleiro_negro", 2], ["necromante", 2], ["aranha", 2], ["bruxa", 2], ["minotauro", 2]]
		else:
			tabela = [["necromante", 2], ["golem", 2], ["ceifador", 3], ["gargula", 3], ["minotauro", 2], ["bruxa", 2]]
		var tipo := _sortear(tabela, r)
		var quantidade := 1
		if tipo == "lobo_sombrio":
			quantidade = rng.randi_range(2, 3)
		for i in quantidade:
			spawns.append({"tipo": tipo, "pos": p + Vector2(i * 36, (i % 2) * 32), "no": null})
			criados += 1


func _criar_inimigos() -> void:
	for s in spawns:
		if s.has("boss") and not boss_disponivel(String(s["boss"])):
			continue
		if s.has("chefe") and not chefe_disponivel(int(s["chefe"])):
			continue
		if s.has("diario") and not rei_disponivel():
			continue
		var no = s["no"]
		if no != null and is_instance_valid(no):
			no.reiniciar()
		else:
			var e := Enemy.new()
			e.main = self
			e.configurar(s["tipo"], s["pos"])
			entidades.add_child(e)
			s["no"] = e


func _perto_de_arena(p: Vector2, distancia: float) -> bool:
	for a in world.arenas_chefe:
		if p.distance_to(a) < distancia:
			return true
	return false


## O Guardião daquela arena está vivo ou já pode voltar?
func chefe_disponivel(indice: int) -> bool:
	if not chefes_mortos.has(indice):
		return true
	if tempo_jogo - float(chefes_mortos[indice]) >= TEMPO_VOLTA_CHEFE:
		chefes_mortos.erase(indice)
		return true
	return false


# ---------- bosses (arenas fora do mapa) ----------

func boss_disponivel(id: String) -> bool:
	if not bosses_mortos.has(id):
		return true
	if tempo_jogo - float(bosses_mortos[id]) >= float(Data.INIMIGOS[id]["volta"]):
		bosses_mortos.erase(id)
		return true
	return false


func tempo_ate_boss(id: String) -> float:
	if boss_disponivel(id):
		return 0.0
	return maxf(0.0, float(Data.INIMIGOS[id]["volta"]) - (tempo_jogo - float(bosses_mortos[id])))


## Entra na arena do boss (pelo painel BOSS). Retorna "" ou o motivo de não dar.
func entrar_boss(id: String) -> String:
	var d: Dictionary = Data.INIMIGOS[id]
	if player.estado == "morto":
		return "Você está morto."
	if player.nivel < int(d["nivel"]):
		return "%s é para nível %d (você está no %d)." % [d["nome"], d["nivel"], player.nivel]
	if player.t_combate > 0.0 and world.arena_boss_em(player.global_position) == "":
		return "Saia do combate para entrar (%d s)." % int(ceil(player.t_combate))
	if world.arena_boss_em(player.global_position) == "":
		volta_boss = player.global_position
	player.global_position = world.entrada_boss(id)
	player.entrada = Vector2.ZERO
	bot.desligar()
	for s in spawns:
		if s.get("boss", "") == id:
			var no = s["no"]
			if boss_disponivel(id) and (no == null or not is_instance_valid(no)):
				var e := Enemy.new()
				e.main = self
				e.configurar(id, s["pos"])
				entidades.add_child(e)
				s["no"] = e
			elif no != null and is_instance_valid(no):
				no.reiniciar()
	camera_reset()
	efeito_teleporte()
	salvar()
	if boss_disponivel(id):
		hud.mensagem("Arena: %s. O portal embaixo leva de volta." % d["nome"], d["cor"])
	else:
		hud.mensagem("%s volta em %s. O portal embaixo leva de volta." % [d["nome"], texto_tempo(tempo_ate_boss(id))], Color(0.85, 0.8, 0.7))
	return ""


## Sai da arena: volta para onde estava (ou para o último renascer).
func sair_arena_boss() -> void:
	var destino: Vector2 = volta_boss if volta_boss != Vector2.INF and world.arena_boss_em(volta_boss) == "" else player.ponto_renascer
	player.global_position = destino
	player.entrada = Vector2.ZERO
	volta_boss = Vector2.INF
	camera_reset()
	efeito_teleporte()
	salvar()
	hud.mensagem("Você saiu da arena.", Color(0.7, 0.85, 1.0))


func _checar_portal_boss() -> void:
	var id: String = world.arena_boss_em(player.global_position)
	if id == "" or player.estado == "morto":
		return
	if player.global_position.distance_to(world.portal_boss(id)) < 50.0:
		sair_arena_boss()


## O Rei Dourado (boss diário) está vivo ou já pode voltar?
func rei_disponivel() -> bool:
	if rei_morto_em < 0.0:
		return true
	if tempo_jogo - rei_morto_em >= Data.TEMPO_VOLTA_REI:
		rei_morto_em = -1.0
		return true
	return false


## Segundos até o Rei Dourado voltar (0 se já está vivo).
func tempo_ate_rei() -> float:
	if rei_disponivel():
		return 0.0
	return maxf(0.0, Data.TEMPO_VOLTA_REI - (tempo_jogo - rei_morto_em))


## "13h 20min" / "5min".
func texto_tempo(segundos: float) -> String:
	var minutos := int(ceil(segundos / 60.0))
	if minutos >= 60:
		return "%dh %02dmin" % [minutos / 60, minutos % 60]
	return "%dmin" % minutos


func _checar_volta_dos_chefes() -> void:
	for s in spawns:
		if s.has("boss"):
			var id_b := String(s["boss"])
			var no_b = s["no"]
			if (no_b == null or not is_instance_valid(no_b)) and boss_disponivel(id_b):
				var b := Enemy.new()
				b.main = self
				b.configurar(id_b, s["pos"])
				entidades.add_child(b)
				s["no"] = b
				if world.arena_boss_em(player.global_position) == id_b:
					hud.mensagem("%s voltou!" % Data.INIMIGOS[id_b]["nome"], Data.INIMIGOS[id_b]["cor"])
			continue
		if s.has("diario"):
			var no_r = s["no"]
			if (no_r == null or not is_instance_valid(no_r)) and rei_disponivel():
				var rei := Enemy.new()
				rei.main = self
				rei.configurar(s["tipo"], s["pos"])
				entidades.add_child(rei)
				s["no"] = rei
				hud.mensagem("O Rei Dourado voltou ao trono da Ilha Gélida.", Color(1, 0.84, 0.25))
			continue
		if not s.has("chefe"):
			# monstro comum: renasce depois de um tempo, se o jogador não estiver vendo o lugar
			if s.has("morto_em") and tempo_jogo - float(s["morto_em"]) >= tempo_renascer(s["tipo"]) \
					and player.global_position.distance_to(s["pos"]) > 750.0:
				var no_c = s["no"]
				if no_c == null or not is_instance_valid(no_c):
					var novo := Enemy.new()
					novo.main = self
					novo.configurar(s["tipo"], s["pos"])
					entidades.add_child(novo)
					s["no"] = novo
				s.erase("morto_em")
			continue
		var no = s["no"]
		var vivo: bool = no != null and is_instance_valid(no)
		if not vivo and chefe_disponivel(int(s["chefe"])):
			var e := Enemy.new()
			e.main = self
			e.configurar(s["tipo"], s["pos"])
			entidades.add_child(e)
			s["no"] = e
			hud.mensagem("Um Guardião das Cinzas despertou.", Color(1, 0.5, 0.3))


## Monstros longe dormem sem rodar a física (com 1300+ monstros no mapa isso pesava ~8 ms por quadro).
## De 0,1 em 0,1 s acorda quem ficou perto do jogador (ou quem estava perseguindo, se o jogador está vivo).
var t_acordar := 0.0


func _acordar_inimigos(forcar: bool = false) -> void:
	t_acordar -= get_process_delta_time()
	if t_acordar > 0.0 and not forcar:
		return
	t_acordar = 0.1
	if player == null:
		return
	var pos: Vector2 = player.global_position
	var vivo: bool = player.estado != "morto"
	var raio2 := (Enemy.DISTANCIA_ACORDAR + 120.0) * (Enemy.DISTANCIA_ACORDAR + 120.0)
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.dormindo and (pos.distance_squared_to(e.global_position) < raio2 or (vivo and e.estado != "parado")):
			e.dormindo = false
			e.set_physics_process(true)


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_passo(delta)
	if diag:
		diag.medir("main", Time.get_ticks_usec() - t0)


func _passo(delta: float) -> void:
	_acordar_inimigos()
	_checar_portal_boss()
	tempo_jogo += delta
	_somar_tempo_parado(delta)
	t_checar_chefes -= delta
	if t_checar_chefes <= 0.0:
		t_checar_chefes = 5.0
		_checar_volta_dos_chefes()
		world.rebrotar(tempo_jogo)
	_atualizar_camera(delta)
	_atualizar_clima(delta)
	t_auto_compra -= delta
	if t_auto_compra <= 0.0:
		t_auto_compra = 1.0
		repor_auto()
	t_economia -= delta
	if t_economia <= 0.0:
		t_economia = 0.5
		var na_tela := 0
		for e in get_tree().get_nodes_in_group("inimigos"):
			if e.visible:
				na_tela += 1
		Visual.economico = na_tela > 14
	t_autosave -= delta
	if t_autosave <= 0.0:
		t_autosave = 60.0
		if player.estado != "morto":
			salvar()
	t_explorar -= delta
	if t_explorar <= 0.0:
		t_explorar = 0.4
		_explorar(false)


# ---------- câmera ----------

## A câmera mexe direto no canvas_transform da tela: escala Y menor = visão inclinada.
## A física e a lógica continuam no mapa plano; só o desenho muda.
func _atualizar_camera(delta: float) -> void:
	var alvo_achat := INCLINACAO if camera_inclinada else 1.0
	achatamento = move_toward(achatamento, alvo_achat, delta * 1.5)
	pos_camera = pos_camera.lerp(player.global_position, minf(1.0, 8.0 * delta))
	var tela := get_viewport().get_visible_rect().size
	var meia := Vector2(tela.x / (2.0 * ZOOM), tela.y / (2.0 * ZOOM * achatamento))
	var centro := Vector2(
		clampf(pos_camera.x, meia.x, world.TAMANHO.x - meia.x),
		clampf(pos_camera.y, meia.y, world.TAMANHO.y - meia.y))
	if tremor > 0.0:
		tremor = maxf(0.0, tremor - 30.0 * delta)
		centro += Vector2(randf_range(-tremor, tremor), randf_range(-tremor, tremor))
	var escala := Vector2(ZOOM, ZOOM * achatamento)
	get_viewport().canvas_transform = Transform2D(Vector2(escala.x, 0), Vector2(0, escala.y), tela / 2.0 - centro * escala)


func camera_reset() -> void:
	pos_camera = player.global_position
	_atualizar_camera(0.0)
	_acordar_inimigos(true)


func aplicar_graficos() -> void:
	var janela := get_tree().root
	if graficos_rapidos:
		janela.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	else:
		janela.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS


func alternar_graficos() -> void:
	graficos_rapidos = not graficos_rapidos
	aplicar_graficos()
	salvar()


func alternar_camera() -> void:
	camera_inclinada = not camera_inclinada
	salvar()


## Matriz para desenhar algo "em pé" virado para dir, desfazendo o achatamento do chão.
func matriz_em_pe(dir: Vector2, escala: float = 1.0) -> Transform2D:
	var angulo_tela := atan2(dir.y * achatamento, dir.x)
	return Transform2D(0.0, Vector2(escala, escala / achatamento), 0.0, Vector2.ZERO) * Transform2D(angulo_tela, Vector2.ZERO)


## Posição do mundo para a posição desenhada (útil para textos e marcas).
func centro_camera() -> Vector2:
	return pos_camera


# ---------- clima sombrio ----------

func _criar_clima() -> void:
	escurecer = CanvasModulate.new()
	escurecer.color = Color.WHITE
	add_child(escurecer)
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	vinheta = TextureRect.new()
	vinheta.set_anchors_preset(Control.PRESET_FULL_RECT)
	vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vinheta.stretch_mode = TextureRect.STRETCH_SCALE
	var gradiente := Gradient.new()
	gradiente.set_color(0, Color(0, 0, 0, 0))
	gradiente.set_color(1, Color(0.02, 0, 0.04, 1))
	gradiente.add_point(0.32, Color(0, 0, 0, 0))
	gradiente.add_point(0.7, Color(0.02, 0, 0.04, 0.75))
	var tex := GradientTexture2D.new()
	tex.gradient = gradiente
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 0.5)
	tex.width = 256
	tex.height = 256
	vinheta.texture = tex
	vinheta.modulate.a = 0.0
	camada.add_child(vinheta)


func _atualizar_clima(delta: float) -> void:
	var alvo: float = world.escuridao(player.global_position)
	alvo *= 0.75 + 0.25 * world.profundidade(player.global_position)
	nivel_escuro = move_toward(nivel_escuro, alvo, delta * 0.5)
	# a magia de luz tira quase toda a escuridão
	var luz := clampf(player.luz_restante / 3.0, 0.0, 1.0)
	var escuro_visto := nivel_escuro * (1.0 - 0.75 * luz)
	escurecer.color = Color.WHITE.lerp(Color(0.8, 0.74, 0.9), escuro_visto)
	vinheta.modulate.a = escuro_visto * 0.95
	var regiao := "sombria" if world.escuridao(player.global_position) > 0.5 else "norte"
	if regiao != regiao_atual:
		if regiao_atual != "" and regiao == "sombria":
			hud.mensagem("Você entrou nas Terras Sombrias.", Color(0.75, 0.5, 1.0))
		regiao_atual = regiao


# ---------- exploração (minimapa) ----------

func _criar_nevoa() -> void:
	explorado.resize(world.colunas * world.linhas)
	explorado.fill(0)
	imagem_nevoa = Image.create(world.colunas, world.linhas, false, Image.FORMAT_RGBA8)
	imagem_nevoa.fill(Color(0.03, 0.03, 0.04, 1.0))
	textura_nevoa = ImageTexture.create_from_image(imagem_nevoa)


## Revela as células perto do jogador. Retorna true se algo novo apareceu.
func _explorar(forcar: bool) -> bool:
	var raio := 7
	var c := Vector2i(int(player.global_position.x / world.CELULA), int(player.global_position.y / world.CELULA))
	var mudou := false
	for dy in range(-raio, raio + 1):
		for dx in range(-raio, raio + 1):
			if dx * dx + dy * dy > raio * raio:
				continue
			var x: int = c.x + dx
			var y: int = c.y + dy
			if x < 0 or y < 0 or x >= world.colunas or y >= world.linhas:
				continue
			var i: int = y * world.colunas + x
			if explorado[i] == 0:
				explorado[i] = 1
				imagem_nevoa.set_pixel(x, y, Color(0, 0, 0, 0))
				mudou = true
	if mudou or forcar:
		textura_nevoa.update(imagem_nevoa)
	return mudou


func foi_explorado(pos: Vector2) -> bool:
	var x := int(pos.x / world.CELULA)
	var y := int(pos.y / world.CELULA)
	if x < 0 or y < 0 or x >= world.colunas or y >= world.linhas:
		return false
	return explorado[y * world.colunas + x] == 1


func _aplicar_explorado(dados: PackedByteArray, colunas_antigas: int = 0) -> void:
	if dados.size() != explorado.size():
		# o mapa cresceu (ilha 3 para a direita; Brasil para a direita e para baixo):
		# copia linha por linha o que já estava explorado. Saves sem o número de colunas
		# são de antes do Brasil, quando o mapa tinha 9000 de altura (112 linhas).
		if colunas_antigas <= 0:
			var linhas_antes := int(world.ALTURA_ANTIGA / world.CELULA)
			if dados.size() == 0 or dados.size() % linhas_antes != 0:
				return
			colunas_antigas = dados.size() / linhas_antes
		if dados.size() == 0 or dados.size() % colunas_antigas != 0:
			return
		var linhas_antigas: int = dados.size() / colunas_antigas
		var novo := PackedByteArray()
		novo.resize(explorado.size())
		novo.fill(0)
		for y in mini(linhas_antigas, world.linhas):
			for x in mini(colunas_antigas, world.colunas):
				novo[y * world.colunas + x] = dados[y * colunas_antigas + x]
		dados = novo
	explorado = dados
	for y in world.linhas:
		for x in world.colunas:
			if explorado[y * world.colunas + x] == 1:
				imagem_nevoa.set_pixel(x, y, Color(0, 0, 0, 0))
	textura_nevoa.update(imagem_nevoa)


func _unhandled_input(event: InputEvent) -> void:
	if player.estado == "morto":
		return
	if event.is_action_pressed("atacar"):
		player.atacar()
	elif event.is_action_pressed("esquivar"):
		player.esquivar()
	elif event.is_action_pressed("magia"):
		player.lancar_magia(0)
	elif event.is_action_pressed("magia2"):
		player.lancar_magia(1)
	elif event.is_action_pressed("luz"):
		player.lancar_luz()
	elif event.is_action_pressed("auto"):
		bot.alternar()
	elif event.is_action_pressed("microfone"):
		hud.abrir_microfone()
	elif event.is_action_pressed("usar"):
		interagir()
	elif event.is_action_pressed("comer"):
		player.comer()
	elif event.is_action_pressed("pocao"):
		player.usar_pocao()
	elif event.is_action_pressed("mochila"):
		hud.alternar_mochila()


# ---------- consultas ----------

func inimigo_mais_proximo(pos: Vector2, distancia_max: float) -> Node2D:
	var melhor: Node2D = null
	var melhor_d := distancia_max
	for e in get_tree().get_nodes_in_group("inimigos"):
		var d := pos.distance_to(e.global_position) - float(e.raio)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	return melhor


func chefe_em_combate() -> Node2D:
	for s in spawns:
		if s.has("chefe") or s.has("diario") or s.has("boss"):
			var no = s["no"]
			if no != null and is_instance_valid(no) and no.estado != "parado" and no.estado != "voltar" \
					and no.global_position.distance_to(player.global_position) < 900.0:
				return no
	return null


## Objeto perto do jogador que pode ser usado: [tipo, nó/dados] ou [].
## Ordem: morador, fogueira, casa, arbusto, árvore (com machado), água (pescar ou beber).
func objeto_proximo() -> Array:
	var pos := player.global_position
	for n in npcs:
		if pos.distance_to(n.global_position) < RAIO_INTERACAO:
			return ["npc", n]
	for par in world.ESCADAS:
		if pos.distance_to(par[0]) < 75.0:
			return ["subir", par[1]]
		if pos.distance_to(par[1]) < 75.0:
			return ["descer", par[0]]
	for f in fogueiras:
		if pos.distance_to(f.global_position) < RAIO_INTERACAO:
			return ["fogueira", f]
	for c in construcoes:
		if c.tipo == "casa" and pos.distance_to(c.ponto_porta()) < RAIO_INTERACAO:
			return ["casa", c]
		if c.tipo == "casa_caca" and pos.distance_to(c.ponto_porta()) < RAIO_INTERACAO:
			return ["casa_caca", c]
	for b in arbustos:
		if b.com_frutas and absf(pos.x - b.global_position.x) < RAIO_INTERACAO and pos.distance_to(b.global_position) < RAIO_INTERACAO:
			return ["arbusto", b]
	if tem_machado():
		var arvore: Dictionary = world.arvore_proxima(pos, 30.0)
		if not arvore.is_empty():
			return ["arvore", arvore]
	var ponto_agua := agua_por_perto()
	if ponto_agua != Vector2.INF:
		if player.mochila.has("vara_pesca") and player.sede > player.sede_max() * 0.6:
			return ["pescar", ponto_agua]
		return ["agua", ponto_agua]
	return []


func tem_machado() -> bool:
	if player.classe_arma() == "machado":
		return true
	for id in player.mochila.keys():
		if String(Data.ITENS[id].get("classe", "")) == "machado":
			return true
	return false


## Um ponto de água a até ~70 px do jogador (ou Vector2.INF).
func agua_por_perto() -> Vector2:
	var pos := player.global_position
	if world.is_agua(pos):
		return pos + player.direcao * 30.0
	for k in 8:
		var p := pos + Vector2.from_angle(player.direcao.angle() + k * TAU / 8.0) * 60.0
		if world.is_agua(p):
			return p
	return Vector2.INF


func interagir() -> void:
	var obj := objeto_proximo()
	if obj.is_empty():
		hud.mensagem("Nada para usar aqui.")
		return
	match String(obj[0]):
		"npc":
			hud.abrir_npc(obj[1])
		"subir", "descer":
			# sai da escada um pouco para o lado de dentro do andar
			var destino: Vector2 = obj[1]
			player.global_position = destino + (Vector2(0, -110) if obj[0] == "subir" else Vector2(0, 110))
			bot.desligar("mudou de andar")
			camera_reset()
			hud.mensagem("Você %s para %s." % ["subiu" if obj[0] == "subir" else "desceu", world.nome_regiao(destino)], Color(0.85, 0.8, 0.6))
		"fogueira":
			descansar(obj[1])
		"casa":
			_descansar_em(obj[1].ponto_porta(), "Você descansou na casa.")
		"casa_caca":
			hud.abrir_painel_casa()
		"arbusto":
			var qtd: int = obj[1].colher()
			if qtd > 0:
				player.adicionar_item("frutas", qtd)
				hud.mensagem("Você colheu %d frutas." % qtd, Color(0.9, 0.5, 0.7))
		"arvore":
			if player.cd_ataque > 0.0:
				return
			player.cd_ataque = 0.45
			player.estado = "ataque"
			player.duracao_estado = 0.3
			player.t_estado = 0.3
			player.direcao = (obj[1]["pos"] - player.global_position).normalized()
			var madeira: int = world.cortar(obj[1], tempo_jogo)
			tremer_camera(2.0)
			if madeira > 0:
				player.adicionar_item("madeira", madeira)
				hud.mensagem("A árvore caiu! +%d madeira." % madeira, Color(0.85, 0.65, 0.4))
				texto_flutuante("+%d madeira" % madeira, player.global_position + Vector2(0, -36), Color(0.85, 0.65, 0.4))
		"pescar":
			player.comecar_pesca(obj[1])
		"agua":
			player.sede = player.sede_max()
			hud.mensagem("Você bebeu água.", Color(0.5, 0.8, 1))


func descansar(fogueira: Node2D) -> void:
	if player.t_combate > 0.0:
		hud.mensagem("Não dá para descansar em combate.", Color(1, 0.5, 0.4))
		return
	if not fogueira.acesa:
		fogueira.acesa = true
		hud.mensagem("Fogueira acesa.", Color(1, 0.7, 0.3))
	_descansar_em(fogueira.global_position + Vector2(0, 40), "Você descansou. Os inimigos voltaram a andar pelo mundo.")


func _descansar_em(ponto: Vector2, texto: String) -> void:
	if player.t_combate > 0.0:
		hud.mensagem("Não dá para descansar em combate.", Color(1, 0.5, 0.4))
		return
	player.vida = player.vida_max()
	player.mana = player.mana_max()
	player.stamina = player.stamina_max()
	player.ponto_renascer = ponto
	_criar_inimigos()
	salvar()
	hud.mensagem(texto, Color(1, 0.75, 0.4))


# ---------- pesca ----------

## Chamado pelo jogador quando a pesca termina.
func resultado_pesca(ponto: Vector2) -> void:
	player.treinar("pesca")
	var habilidade: int = player.skills["pesca"]
	var chance := clampf(0.35 + (habilidade - 10) * 0.025, 0.35, 0.9)
	if randf() > chance:
		hud.mensagem("Nada mordeu a isca.", Color(0.7, 0.8, 0.9))
		return
	var tabela: Array
	if world.is_mar(ponto):
		tabela = [["peixe", 40], ["salmao", 30 + habilidade], ["peixe_dourado", 2 + habilidade * 0.2], ["perola", 1 + habilidade * 0.1]]
	else:
		tabela = [["peixe", 60], ["truta", 25 + habilidade], ["peixe_dourado", 1 + habilidade * 0.1]]
	var id := _sortear(tabela, randf())
	player.adicionar_item(id, 1)
	var cor := Color(0.6, 0.85, 1.0) if Data.ITENS[id]["tipo"] == "comida" else Color(1, 0.85, 0.3)
	hud.mensagem("Você pescou: %s!" % Data.nome_item(id), cor)
	texto_flutuante(Data.nome_item(id), player.global_position + Vector2(0, -36), cor)


# ---------- construção ----------

func _criar_construcao(tipo: String, pos: Vector2, ang: float, do_jogador: bool) -> Node2D:
	var c := Building.new()
	c.configurar(tipo, pos, ang, do_jogador)
	entidades.add_child(c)
	construcoes.append(c)
	return c


## Tenta construir na frente do jogador. Retorna o motivo se não der.
func construir(tipo: String) -> String:
	var custo: int = Building.CUSTO[tipo]
	if int(player.mochila.get("madeira", 0)) < custo:
		return "Precisa de %d madeira." % custo
	var grande: bool = tipo in ["casa", "casa_caca"]
	var distancia := (125.0 if tipo == "casa_caca" else 110.0) if grande else 50.0
	var pos: Vector2 = player.global_position + player.direcao * distancia
	var raio_livre := (105.0 if tipo == "casa_caca" else 95.0) if grande else 36.0
	if world.is_agua(pos) or world.e_montanha(pos):
		return "Não dá para construir aqui."
	for a in world.arvores:
		if float(a["toco_ate"]) <= 0.0 and pos.distance_to(a["pos"]) < raio_livre:
			return "Tem árvore no caminho."
	for r in world.rochas:
		if pos.distance_to(r[0]) < raio_livre:
			return "Tem pedra no caminho."
	for c in construcoes:
		if tipo == "casa_caca" and c.tipo == "casa_caca":
			continue   # a casa antiga sai do lugar
		if pos.distance_to(c.global_position) < raio_livre + (60.0 if c.tipo in ["casa", "casa_caca"] else 20.0):
			return "Muito perto de outra construção."
	if pos.distance_to(player.global_position) < 20.0:
		return "Afaste-se um pouco."
	player.remover_item("madeira", custo)
	if tipo == "fogueira":
		var f := Bonfire.new()
		f.position = pos
		f.main = self
		f.acesa = true
		entidades.add_child(f)
		fogueiras.append(f)
	else:
		var ang := 0.0
		if tipo == "cerca":
			ang = player.direcao.orthogonal().angle()
		if tipo == "casa_caca":
			_tirar_casa_caca()   # só uma casa de caça: construir outra muda ela de lugar
			caca_fora.instalar_casa(pos, world.nome_regiao(pos))
		_criar_construcao(tipo, pos, ang, true)
		construidas.append({"tipo": tipo, "x": pos.x, "y": pos.y, "ang": ang})
	if tipo == "fogueira":
		construidas.append({"tipo": "fogueira", "x": pos.x, "y": pos.y, "ang": 0.0})
	salvar()
	return ""


## Tira a casa de caça antiga do mapa e da lista de construções.
func _tirar_casa_caca() -> void:
	for c in construcoes.duplicate():
		if c.tipo == "casa_caca":
			construcoes.erase(c)
			c.queue_free()
	construidas = construidas.filter(func(x): return String(x["tipo"]) != "casa_caca")


# ---------- compra automática (premium) ----------

## Repõe poção e comida que acabaram (só premium, só o que foi gasto, até a quantidade escolhida).
func repor_auto() -> void:
	if player == null:
		return
	for id in auto_compra.keys():
		var tem := int(player.mochila.get(id, 0))
		var antes := int(visto_auto.get(id, tem))
		visto_auto[id] = tem
		var alvo := int(auto_compra[id])
		if not premium or alvo <= 0 or tem >= REPOR_ABAIXO or tem >= antes:
			continue
		var preco := Data.preco_compra(id)
		var moedas := int(player.mochila.get("moedas", 0))
		var n := mini(alvo - tem, moedas / maxi(preco, 1))
		if n <= 0:
			if hud:
				hud.mensagem("Compra automática: sem moedas para %s." % Data.nome_item(id), Color(1, 0.6, 0.4))
			continue
		player.remover_item("moedas", preco * n)
		player.adicionar_item(id, n)
		visto_auto[id] = tem + n
		if hud:
			hud.mensagem("Compra automática: +%d %s (-%d moedas)." % [n, Data.nome_item(id), preco * n], Color(0.6, 0.9, 1))


## Fora do jogo (bot minimizado ou casa de caça): compra antes o que vai faltar de cada gasto.
## `gastos`: id -> por segundo. `moedas_ganhas`: moedas que a caça vai render no período.
## Põe os itens na mochila e devolve {id: qtd, "_custo": moedas} (o custo sai depois do loot).
func comprar_para_fora(gastos: Dictionary, segundos: float, moedas_ganhas: float, ganhos: Dictionary = {}) -> Dictionary:
	var feito := {}
	if not premium:
		return feito
	var caixa := float(player.mochila.get("moedas", 0)) + moedas_ganhas
	var custo := 0
	for id in gastos.keys():
		if not auto_compra.has(id) or int(auto_compra[id]) <= 0:
			continue
		# o que a própria caça vai dropar desse item também conta (não compra à toa)
		var falta := int(ceil((float(gastos[id]) - float(ganhos.get(id, 0.0))) * segundos)) - int(player.mochila.get(id, 0))
		if falta <= 0:
			continue
		var preco := Data.preco_compra(id)
		var n := mini(falta, int((caixa - custo) / maxi(preco, 1)))
		if n <= 0:
			continue
		custo += preco * n
		player.adicionar_item(id, n)
		feito[id] = n
	if custo > 0:
		feito["_custo"] = custo
	return feito


func proxima_auto_compra(id: String) -> void:
	var i := OPCOES_AUTO_COMPRA.find(int(auto_compra.get(id, 0)))
	auto_compra[id] = OPCOES_AUTO_COMPRA[(i + 1) % OPCOES_AUTO_COMPRA.size()]
	salvar()


# ---------- mercador ----------

func vender(id: String, quantidade: int) -> int:
	var qtd := mini(quantidade, int(player.mochila.get(id, 0)))
	if qtd <= 0 or not Data.pode_vender(id):
		return 0
	var ganho := Data.preco(id) * qtd
	player.remover_item(id, qtd)
	player.adicionar_item("moedas", ganho)
	visto_auto.erase(id)   # vender não é "gastar": a compra automática não repõe
	return ganho


## Quantos de cada item o "vender tudo" vende, seguindo as regras por raridade (venda_regras).
## Materiais e objetos de valor sempre vão; comida, poções, ferramentas e madeira ficam.
func itens_para_vender() -> Dictionary:
	var lista := {}
	for id in player.mochila.keys():
		var item: Dictionary = Data.ITENS[id]
		var tipo: String = item["tipo"]
		if id == "moedas" or id == "madeira" or tipo in ["comida", "pocao", "ferramenta", "forja"]:
			continue
		var qtd := int(player.mochila[id])
		if item.has("slot"):
			if Data.raridade(id) >= 5:
				continue   # dourado nunca vai no "vender tudo"
			var regra: String = venda_regras[clampi(Data.raridade(id), 0, venda_regras.size() - 1)]
			if regra == "guardar":
				continue
			if regra == "repetidos":
				var vestidos := 0
				for slot in Data.SLOTS:
					if player.equip.get(slot, "") == id:
						vestidos += 1
				qtd -= maxi(0, 1 - vestidos)   # fica 1 (o equipado já conta)
		if qtd > 0:
			lista[id] = qtd
	return lista


func valor_venda() -> int:
	var total := 0
	var lista := itens_para_vender()
	for id in lista:
		total += Data.preco(id) * int(lista[id])
	return total


## Vende o que as regras mandam (ver itens_para_vender).
func vender_loot() -> int:
	var total := 0
	var lista := itens_para_vender()
	for id in lista:
		total += vender(id, int(lista[id]))
	return total


## Põe a mesma regra em todas as cores.
func regra_venda_todas(regra: String) -> void:
	for i in venda_regras.size():
		venda_regras[i] = regra
	salvar()


## Troca a regra de venda de uma raridade: vende todos → só repetidos → não vende.
func trocar_regra_venda(raridade: int) -> void:
	var atual: String = venda_regras[raridade]
	var i := Data.REGRAS_VENDA.find(atual)
	venda_regras[raridade] = Data.REGRAS_VENDA[(i + 1) % Data.REGRAS_VENDA.size()]
	salvar()


# ---------- bênção ----------

## Compra a bênção (protege mochila e equipamento na próxima morte). Retorna o erro ou "".
func comprar_bencao() -> String:
	if player.bencao:
		return "Você já está abençoado."
	var preco := Data.preco_bencao(player.nivel)
	if int(player.mochila.get("moedas", 0)) < preco:
		return "A bênção custa %d moedas." % preco
	player.remover_item("moedas", preco)
	player.bencao = true
	salvar()
	return ""


# ---------- treinador ----------

## Moedas que faltam para a skill subir 1 nível no treinador.
func custo_nivel_skill(sk: String) -> int:
	var falta: float = Data.tentativas_skill(sk, int(player.skills[sk])) - float(player.tentativas.get(sk, 0.0))
	return int(ceil(maxf(falta, 0.0) * Data.preco_tentativa(sk)))


## Treina as skills escolhidas pagando `moedas` (ou menos, se não tiver). Com várias skills, as moedas são
## divididas igualmente entre elas (cada uma anda menos). Devolve {skill: níveis ganhos} ou o erro em "erro".
func treinar_com_moedas(skills_escolhidas: Array, moedas: int) -> Dictionary:
	var sks: Array = skills_escolhidas.filter(func(x): return player.skills.has(x))
	if sks.is_empty():
		return {"erro": "Escolha pelo menos uma skill."}
	var tem := int(player.mochila.get("moedas", 0))
	var gasto := mini(moedas, tem)
	if gasto < sks.size():
		return {"erro": "Moedas insuficientes."}
	player.remover_item("moedas", gasto)
	var ganhos := {}
	var parte := float(gasto) / sks.size()
	for sk in sks:
		var antes := int(player.skills[sk])
		var resta := parte / Data.preco_tentativa(sk)
		var voltas := 0
		while resta > 0.0001 and voltas < 1000:
			var falta: float = Data.tentativas_skill(sk, int(player.skills[sk])) - float(player.tentativas.get(sk, 0.0))
			var pedaco := minf(resta, maxf(falta, 0.01))
			player.treinar(sk, pedaco)
			resta -= pedaco
			voltas += 1
		ganhos[sk] = int(player.skills[sk]) - antes
	ganhos["gasto"] = gasto
	salvar()
	return ganhos


# ---------- forja (ferreiro) ----------

## Põe uma estrela no item (da mochila ou vestido). Paga minério de ferro e moedas de forja. Nunca falha.
func forjar(id: String, vestido: bool) -> String:
	var novo := Data.proxima_forja(id)
	if novo == "":
		return "Este item já está no máximo de estrelas."
	var custo := Data.custo_forja(id)
	if int(player.mochila.get("minerio_ferro", 0)) < int(custo[0]) or int(player.mochila.get("moeda_forja", 0)) < int(custo[1]):
		return "Precisa de %d minério de ferro e %d moedas de forja." % [custo[0], custo[1]]
	if vestido:
		var slot: String = Data.ITENS[id]["slot"]
		if player.equip.get(slot, "") != id:
			return "Você não está vestindo esse item."
	elif not player.mochila.has(id):
		return "Esse item não está na mochila."
	player.remover_item("minerio_ferro", int(custo[0]))
	player.remover_item("moeda_forja", int(custo[1]))
	if vestido:
		player.equip[Data.ITENS[id]["slot"]] = novo
	else:
		player.remover_item(id, 1)
		player.adicionar_item(novo, 1)
	salvar()
	return ""


## Forja até `qtd` estrelas seguidas no mesmo item (para quando faltar material ou chegar no máximo).
## Em `forjados` fica quantas estrelas entraram; devolve o id final ("" se nenhuma).
var forjados := 0


func forjar_varias(id: String, vestido: bool, qtd: int) -> String:
	forjados = 0
	var atual := id
	while forjados < qtd:
		var novo := Data.proxima_forja(atual)
		if novo == "" or forjar(atual, vestido) != "":
			break
		atual = novo
		forjados += 1
	return atual if forjados > 0 else ""


## Troca fragmentos dourados por peças douradas no ferreiro (até `qtd`). Retorna o erro ou "".
## Em `trocados` fica quantas peças saíram.
var trocados := 0


func trocar_fragmentos(id: String, qtd: int = 1) -> String:
	trocados = 0
	var rar := Data.raridade(id)
	if not Data.TROCA_FRAGMENTOS.has(rar) or Data.estrelas(id) > 0:
		return "Essa peça não se troca por fragmentos."
	var frag: String = Data.TROCA_FRAGMENTOS[rar][0]
	var custo: int = Data.TROCA_FRAGMENTOS[rar][1]
	var tem := int(player.mochila.get(frag, 0))
	if tem < custo:
		return "Precisa de %d %ss (você tem %d)." % [custo, Data.nome_item(frag).to_lower(), tem]
	var n := mini(maxi(qtd, 1), tem / custo)
	player.remover_item(frag, custo * n)
	player.adicionar_item(id, n)
	trocados = n
	player.checar_melhor_item(id)
	salvar()
	return ""


## Desmancha `qtd` (padrão 1) de um equipamento da mochila em moedas de forja.
func desmanchar(id: String, qtd: int = 1) -> int:
	if not player.mochila.has(id) or not Data.equipavel(id) or Data.base_item(id) == "punhos":
		return 0
	var n := mini(maxi(qtd, 1), int(player.mochila[id]))
	var ganho := Data.valor_desmanche(id) * n
	player.remover_item(id, n)
	player.adicionar_item("moeda_forja", ganho)
	return ganho


## Itens da mochila que o "desmanchar tudo" pega: equipamento das cores marcadas, sem estrela de forja.
func _ids_desmanche(cores: Array) -> Array:
	return player.mochila.keys().filter(func(id): return Data.equipavel(id) and Data.base_item(id) != "punhos" \
		and Data.estrelas(id) == 0 and Data.raridade(id) in cores)


## [quantidade de itens, moedas de forja] que o desmanchar tudo daria.
func contar_desmanche(cores: Array) -> Array:
	var qtd := 0
	var ganho := 0
	for id in _ids_desmanche(cores):
		qtd += int(player.mochila[id])
		ganho += Data.valor_desmanche(id) * int(player.mochila[id])
	return [qtd, ganho]


## Desmancha de uma vez todos os equipamentos da mochila das cores marcadas (0 branco … 5 dourado).
func desmanchar_tudo(cores: Array) -> Array:
	var conta := contar_desmanche(cores)
	for id in _ids_desmanche(cores):
		player.mochila.erase(id)
	if conta[1] > 0:
		player.adicionar_item("moeda_forja", conta[1])
		salvar()
	return conta


## Compra `qtd` do item (ou o máximo que as moedas pagam, se forem menos). Retorna o erro ou "".
## Em `comprados` fica quantos foram comprados de fato.
var comprados := 0


func comprar(id: String, qtd: int = 1) -> String:
	comprados = 0
	var preco := Data.preco_compra(id)
	var moedas := int(player.mochila.get("moedas", 0))
	if moedas < preco:
		return "Moedas insuficientes."
	var n := mini(qtd, moedas / maxi(preco, 1))
	player.remover_item("moedas", preco * n)
	player.adicionar_item(id, n)
	player.checar_melhor_item(id)
	comprados = n
	return ""


# ---------- barco ----------

## Leva o jogador entre o Porto e a Ilha Esquecida. Retorna o erro ou "".
func viajar(para_ilha: bool) -> String:
	return viajar_para("ilha" if para_ilha else "porto")


## Preço do barco até o destino ("porto", "ilha" ou "ilha3"), saindo de onde o jogador está.
func preco_barco(destino: String) -> int:
	match destino:
		"pe":
			return Data.PRECO_BARCO_PE
		"ba":
			return Data.PRECO_BARCO_BA
		"mg":
			return Data.PRECO_BARCO_MG
		"ilha3":
			return Data.PRECO_BARCO_ILHA3
		"ilha":
			return Data.PRECO_BARCO_VOLTA if world.na_ilha3(player.global_position) else Data.PRECO_BARCO_IDA
	return Data.PRECO_BARCO_VOLTA


func cais_de(destino: String) -> Vector2:
	match destino:
		"ilha":
			return world.CAIS_ILHA
		"ilha3":
			return world.CAIS_ILHA3
		"pe":
			return world.CAIS_PE
		"ba":
			return world.CAIS_BA
		"mg":
			return world.CAIS_MG
	return world.CAIS_PORTO


## Onde o jogador está, em termos de barco: "porto" (continente), "ilha" ou "ilha3".
func lugar_barco() -> String:
	var pos: Vector2 = player.global_position
	if pos.x >= world.BR_INICIO:
		var est: String = world.estado_em(pos)
		return est if est in ["ba", "mg"] else "pe"
	if world.na_ilha3(pos):
		return "ilha3"
	if world.na_ilha(pos) or world.no_andar_cima(pos):
		return "ilha"
	return "porto"


func viajar_para(destino: String) -> String:
	var preco := preco_barco(destino)
	if int(player.mochila.get("moedas", 0)) < preco:
		return "A viagem custa %d moedas." % preco
	player.remover_item("moedas", preco)
	player.global_position = cais_de(destino)
	player.entrada = Vector2.ZERO
	bot.desligar()
	camera_reset()
	salvar()
	hud.mensagem("Você chegou %s." % {"porto": "ao Porto", "ilha": "à Ilha Esquecida", "ilha3": "à Ilha Gélida", "pe": "a Pernambuco", "ba": "a Salvador, na Bahia", "mg": "a Belo Horizonte, em Minas Gerais"}[destino], Color(0.6, 0.85, 1.0))
	return ""


## Teleporte (só premium), grátis: o jogador escolhe o destino numa lista.
## [id, nome, descrição]; a posição sai de `posicao_teleporte`.
const DESTINOS_TELEPORTE := [
	["vila_inicial", "Vila Inicial", "Continente · começo do jogo"],
	["vila_bosque", "Vila do Bosque", "Continente · leste"],
	["porto", "Porto", "Continente · barqueiro e pescador"],
	["ilha", "Ilha Esquecida (ilha 2)", "Hordas de 1800 a 5000 XP"],
	["ilha3", "Ilha Gélida (ilha 3)", "5 a 20 mil XP · itens laranja"],
	["pe", "Pernambuco (Brasil)", "Mangue · 9 a 35 mil XP · mais laranja"],
	["ba", "Salvador, Bahia (Brasil)", "Sertão, cerrado e mata · 17 a 60 mil XP"],
	["juazeiro", "Juazeiro, Bahia", "Divisa com Pernambuco · Raso e Cangaço"],
	["barreiras", "Barreiras, Bahia", "Oeste · cerrado e São Francisco"],
	["mg", "Belo Horizonte, Minas (Brasil)", "Nível 500 · 30 a 110 mil XP"],
	["montes_claros", "Montes Claros, Minas", "Norte · Espinhaço, Veredas, Jequitinhonha"],
	["uberlandia", "Uberlândia, Minas", "Triângulo Mineiro"],
]


func posicao_teleporte(destino: String) -> Vector2:
	match destino:
		"vila_inicial":
			return world.vilas[0]["centro"] + Vector2(0, 120)
		"vila_bosque":
			return world.vilas[1]["centro"] + Vector2(0, -80)
		"juazeiro":
			return world.JUAZEIRO + Vector2(0, 120)
		"barreiras":
			return world.BARREIRAS + Vector2(0, 120)
		"montes_claros":
			return world.MONTES_CLAROS + Vector2(0, 120)
		"uberlandia":
			return world.UBERLANDIA + Vector2(0, 120)
	return cais_de(destino)


## Qual destino da lista é o lugar onde o jogador está (para marcar "Você está aqui").
func destino_teleporte_atual() -> String:
	var pos: Vector2 = player.global_position
	for d in DESTINOS_TELEPORTE:
		if pos.distance_to(posicao_teleporte(d[0])) < 600.0:
			return d[0]
	return ""


## Mantido para compatibilidade: o próximo destino do ciclo antigo.
func destino_teleporte() -> String:
	match lugar_barco():
		"porto":
			return "ilha"
		"ilha":
			return "ilha3"
	return "porto"


func teleporte_premium(destino: String = "") -> String:
	if not premium:
		return "O teleporte rápido é só para conta premium."
	if player.estado == "morto":
		return "Você está morto."
	if player.t_combate > 0.0:
		return "Saia do combate para se teleportar (%d s)." % int(ceil(player.t_combate))
	if destino == "":
		destino = destino_teleporte()
	var nome := ""
	for d in DESTINOS_TELEPORTE:
		if d[0] == destino:
			nome = d[1]
	if nome == "":
		return "Destino desconhecido."
	player.global_position = posicao_teleporte(destino)
	player.entrada = Vector2.ZERO
	bot.desligar()
	camera_reset()
	efeito_teleporte()
	salvar()
	hud.mensagem("Teleporte: você está em %s." % nome.split(" (")[0], Color(0.75, 0.6, 1.0))
	return ""


# ---------- ir pela wiki ----------

## Ponto sem árvore, pedra, casa ou borda (círculo do tamanho do jogador).
func ponto_andavel(pos: Vector2) -> bool:
	var espaco := get_world_2d().direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var c := CircleShape2D.new()
	c.radius = 22.0
	q.shape = c
	q.transform = Transform2D(0.0, pos)
	q.collision_mask = 1
	q.collide_with_areas = false
	return espaco.intersect_shape(q, 1).is_empty()


## Um lugar seguro perto de `alvo`: na mesma região, andável, a uns 250–450 px (para não cair no meio da horda).
func lugar_perto(alvo: Vector2, longe: bool = true) -> Vector2:
	var reg: String = world.nome_regiao(alvo)
	for raio in ([320.0, 420.0, 240.0, 520.0, 160.0] if longe else [0.0, 90.0, 160.0, 240.0]):
		for k in 12:
			var pos: Vector2 = alvo + Vector2.from_angle(k * TAU / 12.0) * float(raio)
			if world.nome_regiao(pos) == reg and ponto_andavel(pos):
				return pos
	return alvo


## O spawn do monstro mais perto do jogador (Vector2.INF se não houver).
func spawn_mais_perto(tipo: String) -> Vector2:
	var melhor := Vector2.INF
	var melhor_d := INF
	for sp in spawns:
		if sp["tipo"] == tipo:
			var d: float = player.global_position.distance_squared_to(sp["pos"])
			if d < melhor_d:
				melhor_d = d
				melhor = sp["pos"]
	return melhor


## Leva o jogador até `pos` (wiki "Ir"). Premium: teleporte na hora. Sem premium: marca o destino com a seta.
func ir_para(pos: Vector2, nome: String) -> String:
	if pos == Vector2.INF:
		return "Lugar desconhecido."
	if player.estado == "morto":
		return "Você está morto."
	if not premium:
		hud.destino_mapa = pos
		return "Destino marcado: siga a seta até %s (ir na hora é premium)." % nome
	if player.t_combate > 0.0:
		return "Saia do combate para ir (%d s)." % int(ceil(player.t_combate))
	bot.desligar()
	player.global_position = pos
	player.entrada = Vector2.ZERO
	camera_reset()
	efeito_teleporte()
	salvar()
	hud.mensagem("Você foi para %s." % nome, Color(0.75, 0.6, 1.0))
	return ""


## Wiki: ir para a hunt do monstro (e ligar o bot lá, se pedir).
func ir_para_caca(tipo: String, ligar_bot: bool = false) -> String:
	var sp := spawn_mais_perto(tipo)
	if sp == Vector2.INF:
		return "Esse monstro não nasce no mapa."
	var destino := lugar_perto(sp)
	var erro := ir_para(destino, "%s (%s)" % [world.nome_regiao(sp), Data.INIMIGOS[tipo]["nome"]])
	if erro == "" and ligar_bot:
		bot.ligar()
	return erro


## Wiki: ir até o NPC mais perto daquele tipo (mercador, ferreiro, treinador, barqueiro…).
func ir_para_npc(tipo: String) -> String:
	var melhor: Node = null
	for n in npcs:
		if n.tipo == tipo and (melhor == null or player.global_position.distance_squared_to(n.global_position) < player.global_position.distance_squared_to(melhor.global_position)):
			melhor = n
	if melhor == null:
		return "Não achei esse morador."
	return ir_para(lugar_perto(melhor.global_position + Vector2(0, 70), false), "%s (%s)" % [melhor.nome(), world.nome_regiao(melhor.global_position)])


func efeito_teleporte() -> void:
	texto_flutuante("TELEPORTE", player.global_position + Vector2(0, -40), Color(0.75, 0.6, 1.0))


## Soma ao tempo do jogo o tempo em que ele ficou parado (app minimizado no celular),
## para o Guardião e os monstros voltarem no horário mesmo sem o jogo aberto.
func _somar_tempo_parado(delta: float) -> void:
	var agora := Time.get_unix_time_from_system()
	if ultimo_relogio > 0.0:
		var parado := agora - ultimo_relogio - delta
		if parado > 2.0:
			tempo_jogo += parado
	ultimo_relogio = agora


# ---------- tasks automáticas ----------

func task_de(tipo: String) -> Dictionary:
	if not tasks.has(tipo):
		tasks[tipo] = {"etapa": 0, "feitos": 0}
	return tasks[tipo]


# ---------- nível da hunt (Fácil / Médio / Difícil) ----------

## Total de monstros desse tipo já mortos (todas as etapas da task + a atual).
func abates_total(tipo: String) -> int:
	if not tasks.has(tipo):
		return 0
	return Data.abates_ate_etapa(int(tasks[tipo]["etapa"])) + int(tasks[tipo]["feitos"])


func nivel_hunt_de(tipo: String) -> int:
	return int(nivel_hunt.get(tipo, 0))


## Maior nível que esse monstro já liberou.
func nivel_hunt_liberado(tipo: String) -> int:
	var n := 0
	var abates := abates_total(tipo)
	for i in Data.NIVEIS_HUNT.size():
		if abates >= int(Data.NIVEIS_HUNT[i]["abates"]):
			n = i
	return n


func mult_hunt(tipo: String) -> Dictionary:
	var m: Dictionary = Data.NIVEIS_HUNT[clampi(nivel_hunt_de(tipo), 0, Data.NIVEIS_HUNT.size() - 1)]
	# monstros de matar um por um (de longe) dão um pouco mais de XP (dono 12/12: single render como lurar)
	var d: Dictionary = Data.INIMIGOS.get(tipo, {})
	if d.get("distancia", false) and not d.get("boss", false) and not d.get("chefe", false):
		m = m.duplicate()
		m["xp"] = float(m["xp"]) * Data.MULT_XP_UM_POR_UM
	return m


## Botão do nível: Fácil → Médio → Difícil → Fácil, pulando o que ainda não liberou.
func trocar_nivel_hunt(tipo: String) -> int:
	var liberado := nivel_hunt_liberado(tipo)
	var novo := nivel_hunt_de(tipo) + 1
	if novo > liberado:
		novo = 0
	definir_nivel_hunt(tipo, novo)
	return novo


func definir_nivel_hunt(tipo: String, n: int) -> void:
	n = clampi(n, 0, Data.NIVEIS_HUNT.size() - 1)
	if n == 0:
		nivel_hunt.erase(tipo)
	else:
		nivel_hunt[tipo] = n
	_aplicar_extras_hunt(tipo)
	# os que já estão no mapa (longe de você) passam a ser do nível novo; os perto ficam até morrer
	for s in spawns:
		if s["tipo"] != tipo:
			continue
		var no = s["no"]
		if no != null and is_instance_valid(no) and no.vida > 0.0 and player.global_position.distance_to(no.global_position) > 1000.0:
			no.configurar(tipo, s["pos"])
	_criar_faltando(tipo)
	salvar()


## Spawns a mais do nível da hunt: entradas com "extra" no fim da lista (não mexe na ordem dos outros).
func _aplicar_extras_hunt(tipo: String) -> void:
	var i := spawns.size() - 1
	while i >= 0:
		var s: Dictionary = spawns[i]
		if s["tipo"] == tipo and s.has("extra"):
			var no = s["no"]
			if no != null and is_instance_valid(no):
				no.queue_free()
			spawns.remove_at(i)
		i -= 1
	var qtd: float = float(mult_hunt(tipo)["qtd"])
	if qtd <= 0.0:
		return
	var originais: Array = spawns.filter(func(x): return x["tipo"] == tipo and not x.has("chefe") and not x.has("diario"))
	var conta := 0.0
	for k in originais.size():
		conta += qtd
		while conta >= 1.0:
			conta -= 1.0
			var base: Vector2 = originais[k]["pos"]
			var p := base
			for tentativa in 8:
				var q := base + Vector2.from_angle(TAU * (k * 0.37 + tentativa * 0.125)) * (55.0 + 10.0 * tentativa)
				if not world.is_agua(q) and world.estado_em(q) == world.estado_em(base) and world.nome_regiao(q) == world.nome_regiao(base):
					p = q
					break
			spawns.append({"tipo": tipo, "pos": p, "no": null, "extra": true})


func _criar_faltando(tipo: String) -> void:
	for s in spawns:
		if s["tipo"] != tipo or s.has("morto_em"):
			continue
		var no = s["no"]
		if no == null or not is_instance_valid(no):
			var e := Enemy.new()
			e.main = self
			e.configurar(tipo, s["pos"])
			entidades.add_child(e)
			s["no"] = e


func _contar_task(tipo: String) -> void:
	if not Data.INIMIGOS.has(tipo) or tipo == "guardiao" or Data.INIMIGOS[tipo].get("boss", false):
		return
	var t := task_de(tipo)
	t["feitos"] = int(t["feitos"]) + 1
	tasks_recentes.erase(tipo)
	tasks_recentes.push_front(tipo)
	if tasks_recentes.size() > 3:
		tasks_recentes.pop_back()
	var alvo := Data.etapa_task(int(t["etapa"]))
	if int(t["feitos"]) >= alvo:
		var premio := Data.premio_task(tipo, int(t["etapa"]))
		t["etapa"] = int(t["etapa"]) + 1
		t["feitos"] = 0
		tasks_concluidas += 1
		hud.mensagem("Task concluída: %d %s! +%d XP. Próxima: %d." % [alvo, Data.INIMIGOS[tipo]["nome"], premio, Data.etapa_task(int(t["etapa"]))], Color(0.5, 1, 0.6))
		player.ganhar_xp(premio)
	_subir_nivel_hunt(tipo, true)


## O nível da hunt sobe sozinho (dono, 11/12): com 2.500 abates vira Médio e com 50.000 vira Difícil.
## "Pela quantidade de bicho, o boneco já está forte o suficiente." Não desce sozinho.
func _subir_nivel_hunt(tipo: String, avisar: bool) -> void:
	var liberado := nivel_hunt_liberado(tipo)
	if liberado <= nivel_hunt_de(tipo):
		return
	definir_nivel_hunt(tipo, liberado)
	if avisar and hud != null:
		var c: Dictionary = Data.NIVEIS_HUNT[liberado]
		var texto := "%s agora no %s!" % [Data.INIMIGOS[tipo]["nome"], c["nome"]]
		texto_flutuante(texto.to_upper(), player.global_position + Vector2(0, -90), c["cor"], "ouro")
		hud.mensagem("%s Vida e dano ×%s, XP ×%s e mais monstros." % [texto, str(c["vida"]).replace(".", ","), str(c["xp"]).replace(".", ",")], c["cor"])


# ---------- eventos ----------

func criar_projetil(pos: Vector2, dir: Vector2, dano: int, tipo: String = "fogo", alcance: float = 560.0, hostil: bool = false, area := 0.0, elemento := "") -> Node2D:
	var p := Projectile.new()
	p.area = area
	p.main = self
	p.tipo = tipo
	p.alcance = alcance
	p.hostil = hostil
	p.position = pos
	p.direcao = dir
	p.dano = dano
	p.elemento = elemento
	p.variante = int(Data.ESTILO_MAGIA.get(elemento, 1))
	entidades.add_child(p)
	return p


var textos_flutuantes: Node2D   # um nó só desenha todos os números (float_text.gd)


func texto_flutuante(texto: String, pos: Vector2, cor: Color, tipo := "") -> void:
	if textos_flutuantes == null or not is_instance_valid(textos_flutuantes):
		textos_flutuantes = FloatText.new()
		textos_flutuantes.main = self
		textos_flutuantes.name = "TextosFlutuantes"
		add_child(textos_flutuantes)
	textos_flutuantes.adicionar(texto, pos, cor, tipo)


## Dano em todos os monstros dentro do raio. Retorna quantos foram atingidos.
func dano_area(centro: Vector2, raio: float, dano: int, origem: Vector2, variar := true, elemento := "fisico") -> int:
	var acertos := 0
	# crítico sorteado uma vez para a magia inteira: se sair, todos os atingidos levam crítico juntos
	var crit := 1 if player != null and randf() < player.chance_critico() else 0
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.vida <= 0.0:
			continue
		if centro.distance_to(e.global_position) - float(e.raio) <= raio:
			var d := dano
			if variar:
				d = int(round(dano * randf_range(0.85, 1.15)))
			e.receber_dano(maxi(1, d), origem, 0.25, crit, elemento)
			acertos += 1
	if crit == 1 and acertos > 0:
		texto_flutuante("CRÍTICO!", centro + Vector2(0, -40), Color(1.0, 0.25, 0.2), "critico_area")
	return acertos


## Efeito de magia (efeito.gd + magia_fx.gd). variante 0 = a escolhida em Data.ESTILO_MAGIA para esse tipo.
## Com dano > 0, o dano entra no instante do impacto do desenho (meteoro, pedregulho, chuva de luz...).
func efeito(pos: Vector2, raio: float, cor: Color, tipo: String, variante := 0, dir := Vector2.RIGHT, dano := 0, alvo_unico: Node2D = null) -> Node2D:
	var f := Efeito.new()
	f.main = self
	f.position = pos
	f.raio = raio
	f.cor = cor
	f.tipo = tipo
	f.variante = variante if variante > 0 else int(Data.ESTILO_MAGIA.get(tipo, 1))
	f.direcao = dir
	f.dano = dano
	f.alvo_unico = alvo_unico
	f.z_index = 5
	entidades.add_child(f)
	return f


func tremer_camera(forca: float) -> void:
	tremor = maxf(tremor, forca)


func inimigo_morreu(e: Node2D) -> void:
	var def: Dictionary = e.def   # já vem com vida/dano/XP do nível da hunt (enemy.configurar)
	player.ganhar_xp(int(def["xp"]))
	caca_fora.matou(e.tipo)
	if diag:
		diag.matou(e.tipo, int(def["xp"]))
	_contar_task(e.tipo)
	texto_flutuante("+%d XP" % int(def["xp"]), e.global_position + Vector2(0, -40), Color(0.6, 1, 0.6))
	var itens := {}
	var raro := float(def.get("mult_raro", 1.0))
	for linha in def["loot"]:
		var chance := float(linha[1])
		if raro > 1.0 and (Data.equipavel(linha[0]) or linha[0] in Data.NAO_VENDE):
			chance *= raro
		if randf() < chance:
			itens[linha[0]] = randi_range(int(linha[2]), int(linha[3]))
	# forja: todo monstro pode deixar minério de ferro (os mais fortes deixam mais)
	if randf() < Data.CHANCE_MINERIO:
		itens["minerio_ferro"] = 1 + int(def["xp"]) / 1200
	if not itens.is_empty():
		entregar_loot(itens, e.global_position)
	if itens.has("fragmento_dourado") and e.tipo != "rei_dourado" and not def.get("boss", false):
		# raro fora do Rei (Bahia): avisa bem, para não passar batido
		texto_flutuante("FRAGMENTO DOURADO!", e.global_position + Vector2(0, -62), Color(1, 0.84, 0.22), "ouro")
		hud.mensagem("Caiu um FRAGMENTO DOURADO! (%d juntam 1 peça no ferreiro)" % Data.FRAGMENTOS_POR_PECA, Color(1, 0.86, 0.2))
	for s in spawns:
		if s["no"] == e and not s.has("chefe") and not s.has("diario") and not s.has("boss"):
			s["morto_em"] = tempo_jogo
			break
	if def.get("boss", false):
		bosses_mortos[e.tipo] = tempo_jogo
		chefe_derrotado = true
		var premio := ""
		if def.get("dourado", false) and randf() < Data.CHANCE_PECA_OURO:
			var pecas_d: Array = Data.pecas_ouro(player.vocacao)
			premio = pecas_d[randi() % pecas_d.size()]
		elif def.has("peca") and randf() < float(def["peca"][1]):
			premio = Data.peca_aleatoria(int(def["peca"][0]), player.vocacao)
		if premio != "":
			_saco_extra(e.global_position, premio)
		hud.mensagem("Ele volta em %s." % texto_tempo(float(def["volta"])), Color(0.9, 0.8, 0.5))
		if itens.has("fragmento_carmesim"):
			hud.mensagem("%d FRAGMENTOS CARMESIM! (%d trocam 1 peça mítica no ferreiro)" % [int(itens["fragmento_carmesim"]), Data.FRAGMENTOS_POR_PECA_MITICO], Data.RARIDADES[6]["cor"])
		if premio != "":
			hud.mensagem("PRÊMIO: %s!" % Data.nome_item(premio), Data.RARIDADES[Data.raridade(premio)]["cor"])
		hud.mensagem("%s CAIU!" % String(def["nome"]).to_upper(), def["cor"])
		texto_flutuante("VITÓRIA!", e.global_position + Vector2(0, -90), def["cor"], "critico_area")
		tremer_camera(18.0)
		salvar()
	elif e.tipo == "rei_dourado":
		rei_morto_em = tempo_jogo
		chefe_derrotado = true
		var peca := ""
		if randf() < Data.CHANCE_PECA_OURO:
			var pecas: Array = Data.pecas_ouro(player.vocacao)
			peca = pecas[randi() % pecas.size()]
			_saco_extra(e.global_position, peca)
		hud.mensagem("Ele volta ao trono em 24 horas.", Color(0.9, 0.8, 0.5))
		if peca != "":
			hud.mensagem("PEÇA DOURADA: %s!" % Data.nome_item(peca), Color(1, 0.86, 0.2))
		hud.mensagem("O REI DOURADO CAIU!", Color(1, 0.86, 0.2))
		tremer_camera(18.0)
		salvar()
	elif e.eh_chefe:
		chefe_derrotado = true
		for s in spawns:
			if s.has("chefe") and s["no"] == e:
				chefes_mortos[int(s["chefe"])] = tempo_jogo
		hud.mensagem("Ele vai despertar de novo em 30 minutos.", Color(0.9, 0.7, 0.5))
		hud.mensagem("O GUARDIÃO DAS CINZAS CAIU!", Color(1, 0.8, 0.3))
		tremer_camera(14.0)
		salvar()


## Um monstro travado quebrou uma árvore ou pedra: a madeira/pedra fica no chão num saco.
var obstaculos_quebrados := 0


func monstro_quebrou(corpo: Object, e: Node2D) -> void:
	var pos: Vector2 = (corpo as Node2D).global_position
	var itens: Dictionary = world.quebrar_obstaculo(corpo)
	if itens.is_empty():
		return
	obstaculos_quebrados += 1
	var saco := LootBag.new()
	saco.main = self
	saco.itens = itens
	saco.position = pos
	entidades.add_child.call_deferred(saco)
	if pos.distance_to(player.global_position) < 900.0:
		texto_flutuante("CRAC!", pos + Vector2(0, -30), Color(0.9, 0.75, 0.5))


## Cor do número de dano pelo elemento (enemy.gd não fala direto com o Data: o teste carrega ele antes do autoload).
func cor_dano(elemento: String) -> Color:
	return Data.cor_dano(elemento)


## Loot automático ligado: premium, opção ligada e vivo.
func loot_direto() -> bool:
	return premium and auto_loot and player != null and player.estado != "morto"


## Loot de um monstro: com o loot automático vai direto para a mochila (como pegar o saco);
## sem ele, cai um saco no chão.
func entregar_loot(itens: Dictionary, pos: Vector2) -> void:
	if loot_direto():
		for id in itens.keys():
			player.adicionar_item(id, itens[id])
			caca_fora.pegou(id, int(itens[id]))
		if hud != null:
			hud.loot(itens)
		for id in itens.keys():
			player.checar_melhor_item(id)
		return
	var saco := LootBag.new()
	saco.main = self
	saco.itens = itens
	saco.position = pos
	entidades.add_child.call_deferred(saco)


## Saco de loot só com um item (peça dourada do Rei), um pouco ao lado do saco normal.
func _saco_extra(pos: Vector2, id: String) -> void:
	if loot_direto():
		entregar_loot({id: 1}, pos)
		return
	var saco := LootBag.new()
	saco.main = self
	saco.itens = {id: 1}
	saco.position = pos + Vector2(36, 18)
	entidades.add_child.call_deferred(saco)


func jogador_morreu() -> void:
	var perda_xp := int(player.xp * Data.PERDA_XP_MORTE)
	if diag:
		diag.morreu(perda_xp)
	var nivel_antes: int = player.nivel
	player.xp -= perda_xp
	player.nivel = Data.nivel_para_xp(player.xp)
	var perdidos: Array = []
	var qtd_mochila := 0
	var abencoado: bool = player.bencao
	player.bencao = false
	if not abencoado:
		for id in player.mochila.keys():
			qtd_mochila += int(player.mochila[id])
		player.mochila = {}
	for slot in (Data.SLOTS if not abencoado else []):
		var id: String = player.equip[slot]
		if id != "" and id != "punhos" and randf() < Data.CHANCE_PERDER_EQUIPADO:
			perdidos.append(Data.nome_item(id))
			player.equip[slot] = "punhos" if slot == "arma" else ""
		# os sets travados das outras vocações também estão no boneco: mesma chance de perder
		for fam in player.sets_voc.keys():
			var s: Dictionary = player.sets_voc[fam]
			if s.has(slot) and randf() < Data.CHANCE_PERDER_EQUIPADO:
				perdidos.append(Data.nome_item(s[slot]))
				s.erase(slot)
	var linhas: Array = ["Você perdeu %d de experiência." % perda_xp]
	if player.nivel < nivel_antes:
		linhas.append("Você caiu para o nível %d." % player.nivel)
	if abencoado:
		linhas.append("A bênção protegeu sua mochila e seu equipamento. Ela se foi.")
	elif qtd_mochila > 0:
		linhas.append("Todos os %d itens da mochila foram perdidos." % qtd_mochila)
	if not perdidos.is_empty():
		linhas.append("Equipamento perdido: " + ", ".join(perdidos))
	var skills_caidas: int = player.perder_skills()
	linhas.append("Suas skills caíram%s." % ("" if skills_caidas == 0 else " (%d nível%s perdido%s)" % [skills_caidas, "" if skills_caidas == 1 else "s", "" if skills_caidas == 1 else "s"]))
	hud.mostrar_morte("\n".join(linhas))
	salvar()


func renascer() -> void:
	player.global_position = player.ponto_renascer
	if player.nivel <= Data.BENCAO_GRATIS_ATE:
		player.bencao = true  # bênção grátis até o nível 80
	player.vida = player.vida_max()
	player.mana = player.mana_max()
	player.stamina = player.stamina_max()
	player.fome = maxf(player.fome, 60.0)
	player.sede = maxf(player.sede, player.sede_max() * 0.6)
	player.estado = "normal"
	player.collision_mask = 1 | 4
	player.t_combate = 0.0
	camera_reset()
	_criar_inimigos()
	salvar()


# ---------- salvar / carregar ----------

func salvar() -> void:
	var dados := {
		"versao": 5,
		"xp": player.xp,
		"vida": player.vida,
		"fome": player.fome,
		"sede": player.sede,
		"mochila": player.mochila,
		"equip": player.equip,
		"sets_voc": player.sets_voc,
		"renascer": [player.ponto_renascer.x, player.ponto_renascer.y],
		"pos": [player.global_position.x, player.global_position.y],
		"mana": player.mana,
		"fogueiras": fogueiras.map(func(f): return f.acesa),
		"chefe_derrotado": chefe_derrotado,
		"chefes_mortos": chefes_mortos,
		"rei_morto_em": rei_morto_em,
		"bosses_mortos": bosses_mortos,
		"volta_boss": [volta_boss.x, volta_boss.y] if volta_boss != Vector2.INF else [],
		"tempo_jogo": tempo_jogo,
		"relogio": Time.get_unix_time_from_system(),
		"skills": player.skills,
		"construidas": construidas,
		"tasks": tasks,
		"nivel_hunt": nivel_hunt,
		"tasks_concluidas": tasks_concluidas,
		"premium": premium,
		"premium_v6": true,
		"bencao": player.bencao,
		"auto_mana": player.auto_mana,
		"auto_comer": player.auto_comer,
		"auto_compra": auto_compra,
		"auto_loot": auto_loot,
		"bot_lurar": bot.lurar,
		"bot_bater": bot.bater,
		"bot_voltar": bot.voltar,
		"bot_area": bot.raio_area,
		"bot_bioma": bot.mesmo_bioma,
		"caca_fora": caca_fora.para_salvar(),
		"venda_regras": venda_regras,
		"venda_v2": true,
		"vocacao": player.vocacao,
		"kits": player.kits_recebidos,
		"modo": player.modo,
		"tentativas": player.tentativas,
		"camera_inclinada": camera_inclinada,
		"graficos_rapidos": graficos_rapidos,
		"explorado": Marshalls.raw_to_base64(explorado.compress(FileAccess.COMPRESSION_DEFLATE)),
		"explorado_colunas": world.colunas,
		"br_px_grau": world.BR_PX_GRAU,
	}
	var arq := FileAccess.open(ARQUIVO_SAVE, FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify(dados))


func _carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO_SAVE):
		return
	var texto := FileAccess.get_file_as_string(ARQUIVO_SAVE)
	var dados = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY:
		return
	player.xp = int(dados.get("xp", 0))
	player.nivel = Data.nivel_para_xp(player.xp)
	player.vida = clampf(float(dados.get("vida", player.vida_max())), 1.0, player.vida_max())
	player.mana = player.mana_max()
	player.fome = float(dados.get("fome", 100.0))
	player.sede = float(dados.get("sede", 100.0))
	var mochila := {}
	var salva = dados.get("mochila", {})
	if typeof(salva) == TYPE_DICTIONARY:
		for id in salva.keys():
			if Data.ITENS.has(id):
				mochila[id] = int(salva[id])
	player.mochila = mochila
	player.limpar_equipamento()
	var equip_salvo = dados.get("equip", {})
	if typeof(equip_salvo) != TYPE_DICTIONARY:
		equip_salvo = {}
	if equip_salvo.is_empty():
		# save antigo (versão 1) só tinha arma e armadura
		equip_salvo = {"arma": dados.get("arma", "espada_curta"), "armadura": dados.get("armadura", "")}
	for slot in Data.SLOTS:
		var id := String(equip_salvo.get(slot, ""))
		if Data.ITENS.has(id) and String(Data.ITENS[id].get("slot", "")) == slot:
			player.equip[slot] = id
	player.sets_voc = {"guerreiro": {}, "arqueiro": {}, "mago": {}}
	var sets_salvos = dados.get("sets_voc", {})
	if sets_salvos is Dictionary:
		for fam in player.sets_voc.keys():
			var s = sets_salvos.get(fam, {})
			if not s is Dictionary:
				continue
			for slot in Data.SLOTS:
				var id := String(s.get(slot, ""))
				if Data.ITENS.has(id) and String(Data.ITENS[id].get("slot", "")) == slot:
					player.sets_voc[fam][slot] = id
	var r = dados.get("renascer", [world.inicio.x, world.inicio.y])
	# o Brasil cresceu (1400 → 2100 px por grau): posições salvas lá vão para a mesma longitude/latitude
	var escala_br := float(dados.get("br_px_grau", world.BR_PX_GRAU_ANTIGO))
	player.ponto_renascer = world.converter_escala_br(Vector2(float(r[0]), float(r[1])), escala_br)
	if int(dados.get("versao", 1)) < 3:
		# na versão 3 o mapa cresceu 3000 px para o norte: tudo que existia desceu
		player.ponto_renascer.y += world.DESLOCAMENTO_SUL
	player.position = player.ponto_renascer
	var pos_salva = dados.get("pos", null)
	if typeof(pos_salva) == TYPE_ARRAY and pos_salva.size() == 2 and int(dados.get("versao", 1)) >= 5:
		player.position = world.converter_escala_br(Vector2(float(pos_salva[0]), float(pos_salva[1])), escala_br)
	player.mana = clampf(float(dados.get("mana", player.mana_max())), 0.0, player.mana_max())
	var acesas = dados.get("fogueiras", [])
	for i in mini(acesas.size(), fogueiras.size()):
		fogueiras[i].acesa = bool(acesas[i])
	chefe_derrotado = bool(dados.get("chefe_derrotado", false))
	tempo_jogo = float(dados.get("tempo_jogo", 0.0))
	# o tempo continua com o jogo fechado: soma o que passou desde o último save
	var relogio := float(dados.get("relogio", 0.0))
	if relogio > 0.0:
		tempo_jogo += maxf(0.0, Time.get_unix_time_from_system() - relogio)
	ultimo_relogio = 0.0
	construidas = []
	var lista_c = dados.get("construidas", [])
	if typeof(lista_c) == TYPE_ARRAY:
		for c in lista_c:
			if typeof(c) == TYPE_DICTIONARY and String(c.get("tipo", "")) in ["casa", "cerca", "fogueira", "casa_caca"]:
				var pc: Vector2 = world.converter_escala_br(Vector2(float(c.get("x", 0)), float(c.get("y", 0))), escala_br)
				c["x"] = pc.x
				c["y"] = pc.y
				construidas.append(c)
	tasks = {}
	var lista_t = dados.get("tasks", {})
	if lista_t is Dictionary:
		for tipo in lista_t.keys():
			if Data.INIMIGOS.has(tipo) and lista_t[tipo] is Dictionary:
				tasks[tipo] = {"etapa": int(lista_t[tipo].get("etapa", 0)), "feitos": int(lista_t[tipo].get("feitos", 0))}
	tasks_concluidas = int(dados.get("tasks_concluidas", dados.get("tarefas_concluidas", 0)))
	nivel_hunt = {}
	var niveis_h = dados.get("nivel_hunt", {})
	if niveis_h is Dictionary:
		for tipo_h in niveis_h.keys():
			if Data.INIMIGOS.has(tipo_h) and int(niveis_h[tipo_h]) > 0:
				nivel_hunt[tipo_h] = mini(int(niveis_h[tipo_h]), nivel_hunt_liberado(tipo_h))
				_aplicar_extras_hunt(tipo_h)
	# o nível sobe sozinho: saves que já tinham liberado e estavam no Fácil sobem ao carregar
	for tipo_l in tasks.keys():
		var liberado_l := nivel_hunt_liberado(tipo_l)
		if liberado_l > nivel_hunt_de(tipo_l):
			nivel_hunt[tipo_l] = liberado_l
			_aplicar_extras_hunt(tipo_l)
	# premium infinito do dono: saves antigos (sem "premium_v6") voltam com premium ligado
	premium = bool(dados.get("premium", true)) if dados.has("premium_v6") else true
	player.bencao = bool(dados.get("bencao", false)) or player.nivel <= Data.BENCAO_GRATIS_ATE
	player.auto_mana = bool(dados.get("auto_mana", true))
	player.auto_comer = bool(dados.get("auto_comer", true))
	auto_loot = bool(dados.get("auto_loot", true))
	var ac = dados.get("auto_compra", {})
	if ac is Dictionary:
		for id in auto_compra.keys():
			if ac.has(id):
				auto_compra[id] = int(ac[id])
	visto_auto = {}
	bot.lurar = int(dados.get("bot_lurar", 1))
	bot.bater = int(dados.get("bot_bater", 0))
	bot.voltar = int(dados.get("bot_voltar", 0))
	bot.raio_area = float(dados.get("bot_area", 1200.0))
	bot.mesmo_bioma = bool(dados.get("bot_bioma", true))
	venda_regras = Data.VENDA_PADRAO.duplicate()
	var regras = dados.get("venda_regras", []) if dados.has("venda_v2") else []
	if regras is Array:
		for i in mini(regras.size(), venda_regras.size()):
			if String(regras[i]) in Data.REGRAS_VENDA:
				venda_regras[i] = String(regras[i])
	var voc_salva := String(dados.get("vocacao", ""))
	if Data.VOCACOES.has(voc_salva):
		player.vocacao = voc_salva
		player.modo = "area" if String(dados.get("modo", "single")) == "area" else "single"
		vocacao_escolhida = true
	var kits = dados.get("kits", [])
	if kits is Array:
		player.kits_recebidos = kits.duplicate()
	rei_morto_em = float(dados.get("rei_morto_em", -1.0))
	bosses_mortos = {}
	var mortos_b = dados.get("bosses_mortos", {})
	if mortos_b is Dictionary:
		for k_b in mortos_b.keys():
			if Data.INIMIGOS.has(k_b):
				bosses_mortos[String(k_b)] = float(mortos_b[k_b])
	var vb = dados.get("volta_boss", [])
	volta_boss = Vector2(float(vb[0]), float(vb[1])) if vb is Array and vb.size() == 2 else Vector2.INF
	chefes_mortos = {}
	var mortos = dados.get("chefes_mortos", {})
	if typeof(mortos) == TYPE_DICTIONARY:
		for k in mortos.keys():
			chefes_mortos[int(k)] = float(mortos[k])
	player.limpar_skills()
	var sk = dados.get("skills", {})
	var tent = dados.get("tentativas", {})
	if typeof(sk) == TYPE_DICTIONARY:
		for k in sk.keys():
			if player.skills.has(k):
				player.skills[k] = maxi(Data.SKILL_INICIAL, int(sk[k]))
	if typeof(tent) == TYPE_DICTIONARY:
		for k in tent.keys():
			if player.tentativas.has(k):
				player.tentativas[k] = float(tent[k])
	camera_inclinada = bool(dados.get("camera_inclinada", true))
	graficos_rapidos = bool(dados.get("graficos_rapidos", true))
	var texto_explorado := String(dados.get("explorado", ""))
	if texto_explorado != "":
		var bruto := Marshalls.base64_to_raw(texto_explorado)
		var colunas_salvas := int(dados.get("explorado_colunas", 0))
		_aplicar_explorado(bruto.decompress(explorado.size(), FileAccess.COMPRESSION_DEFLATE), colunas_salvas)
	# fechado com o bot caçando: volta caçando e credita o tempo fechado
	# set travado da vocação atual é o do corpo; o resto da mochila completa os sets das outras vocações
	var ativo_salvo: Dictionary = player.sets_voc[player.familia_atual()]
	for slot in ativo_salvo.keys():
		player.adicionar_item(ativo_salvo[slot], 1)
	player.sets_voc[player.familia_atual()] = {}
	player.atualizar_sets()
	var fora = dados.get("caca_fora", {})
	if fora is Dictionary and fora.has("centro") and fora["centro"] is Array and fora["centro"].size() == 2:
		var cc: Vector2 = world.converter_escala_br(Vector2(float(fora["centro"][0]), float(fora["centro"][1])), escala_br)
		fora["centro"] = [cc.x, cc.y]
	caca_fora.ao_carregar(fora, maxf(0.0, Time.get_unix_time_from_system() - relogio) if relogio > 0.0 else 0.0)
