extends Control
## Interface de toque: joystick flutuante (esquerda), botões de ação (direita),
## barras, mensagens, mochila e tela de morte. Aceita vários dedos ao mesmo tempo.

const Visual = preload("res://scripts/visual.gd")
const IconItem = preload("res://scripts/icon_item.gd")
const NotasDev = preload("res://scripts/notas_dev.gd")
const TelaTravada = preload("res://scripts/tela_travada.gd")

const RAIO_JOYSTICK := 75.0

var main: Node
var fonte: Font
var botoes: Array = []          # {id, texto, centro, raio, cor}
var toques := {}                # índice do dedo -> id do botão
var dedo_joystick := -1
var base_joystick := Vector2.ZERO
var pos_joystick := Vector2.ZERO
var mensagens: Array = []       # [texto, cor, tempo]
var morte_ativa := false
var texto_morte := ""
var t_morte := 0.0
var painel_mochila: PanelContainer
var lista_itens: VBoxContainer
var rotulo_equip: Label
var grade_slots: GridContainer
var caixa_sets: VBoxContainer
var texto_usar := "USAR"
var rect_minimapa := Rect2()
var no_minimapa: Control
var t_minimapa := 0.0
var t_redesenho := 0.0
var rolagem_itens: ScrollContainer
var rolagem_equip: ScrollContainer
var rolagem_arrastada: ScrollContainer
var painel_npc: PanelContainer
var titulo_npc: Label
var info_npc: Label
var lista_npc: VBoxContainer
var rolagem_npc: ScrollContainer
var notas_dev: PanelContainer
var tela_travada: Control   # tela preta para o bolso (tela_travada.gd)
var npc_aberto: Node = null
var modo_painel := ""   # loja, barco, construir, vocacao, tasks, wiki, premium
var voc_escolhendo := ""  # vocação tocada no painel (mostra os 2 modos)
var wiki_pagina := ""     # página aberta da wiki ("" = índice)
var wiki_detalhe := ""    # monstro ou item aberto na wiki
var arrastando_lista := false
var arrastou := false       # true = o dedo rolou a lista, então o toque não usa item
var arrasto_total := 0.0
var mapa_aberto := false
# mapa aberto interativo: arrastar com um dedo, pinça (ou +/-) para zoom, tocar para ver/marcar
var mapa_centro := Vector2.ZERO
var mapa_zoom := 8.0                # pixels do mundo por pixel da tela
var mapa_dedos := {}                # índice -> posição
var mapa_arrastou := 0.0
var mapa_info := ""                 # nome do que foi tocado
var mapa_info_pos := Vector2.ZERO
var destino_mapa := Vector2.INF     # destino marcado (seta na tela)
var mapa_botoes: Array = []         # [id, Rect2]
var rect_mapa := Rect2()
# faixa com o nome da região ao entrar nela
var regiao_banner := ""
var t_banner := 0.0
const RAIO_MINIMAPA := 1400.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fonte = ThemeDB.fallback_font
	no_minimapa = Control.new()
	no_minimapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	no_minimapa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no_minimapa.draw.connect(func():
		if main != null and main.player != null and not morte_ativa and not mapa_aberto:
			_minimapa(no_minimapa))
	add_child(no_minimapa)
	_criar_camada_botoes()
	_criar_mochila()
	_criar_painel_npc()
	notas_dev = NotasDev.new()
	notas_dev.main = main
	add_child(notas_dev)
	tela_travada = TelaTravada.new()
	tela_travada.main = main
	tela_travada.name = "TelaTravada"
	add_child(tela_travada)   # por último: fica por cima de tudo


func _layout() -> void:
	var t := size
	rect_minimapa = Rect2(t.x - 196, 124, 176, 176)
	botoes = [
		{"id": "atacar", "texto": _texto_ataque(), "centro": Vector2(t.x - 135, t.y - 135), "raio": 72.0, "cor": Color(0.85, 0.35, 0.25)},
		{"id": "esquivar", "texto": "ROLAR", "centro": Vector2(t.x - 285, t.y - 85), "raio": 48.0, "cor": Color(0.35, 0.6, 0.85)},
		{"id": "magia", "texto": _texto_magia(0), "centro": Vector2(t.x - 105, t.y - 285), "raio": 44.0, "cor": _cor_magia(0)},
		{"id": "usar", "texto": texto_usar, "centro": Vector2(t.x - 250, t.y - 235), "raio": 42.0, "cor": Color(0.75, 0.75, 0.7)},
		{"id": "comer", "texto": "COMER", "centro": Vector2(t.x - 410, t.y - 70), "raio": 34.0, "cor": Color(0.85, 0.55, 0.3)},
		{"id": "pocao", "texto": "POÇÃO", "centro": Vector2(t.x - 400, t.y - 165), "raio": 34.0, "cor": Color(0.85, 0.25, 0.3)},
		{"id": "magia2", "texto": _texto_magia(1), "centro": Vector2(t.x - 215, t.y - 345), "raio": 38.0, "cor": _cor_magia(1)},
		{"id": "luz", "texto": _texto_luz(), "centro": Vector2(t.x - 330, t.y - 300), "raio": 32.0, "cor": Color(1.0, 0.85, 0.45)},
		{"id": "auto", "texto": "AUTO", "centro": Vector2(t.x - 108, 340), "raio": 30.0, "cor": Color(0.35, 0.85, 0.45) if (main and main.bot and main.bot.ativo) else Color(0.45, 0.45, 0.5)},
		{"id": "travar", "texto": "TRAVAR", "centro": Vector2(t.x - 40, 392), "raio": 24.0, "cor": Color(0.4, 0.42, 0.5)},
		{"id": "mic", "texto": " ", "centro": Vector2(386, 46), "raio": 24.0, "cor": Color(0.35, 0.7, 0.95)},
		{"id": "mochila", "texto": "MOCHILA", "centro": Vector2(t.x - 70, 70), "raio": 40.0, "cor": Color(0.65, 0.5, 0.35)},
		# ícones do alto: cada informação no seu lugar (a mochila ficou só com itens e equipamento)
		{"id": "habilidades", "texto": "SKILLS", "centro": Vector2(t.x - 162, 66), "raio": 40.0, "cor": Color(0.35, 0.65, 0.9)},
		{"id": "bot", "texto": "BOT", "centro": Vector2(t.x - 252, 66), "raio": 40.0, "cor": Color(0.35, 0.8, 0.5)},
		{"id": "bencao", "texto": "BÊNÇÃO", "centro": Vector2(t.x - 342, 66), "raio": 40.0, "cor": Color(0.95, 0.8, 0.35) if (main and main.player and main.player.bencao) else Color(0.55, 0.5, 0.4)},
		{"id": "wiki", "texto": "WIKI", "centro": Vector2(t.x - 432, 66), "raio": 40.0, "cor": Color(0.7, 0.55, 0.9)},
		# teleporte (só premium): abre a lista de destinos e o jogador escolhe direto
		{"id": "teleporte", "texto": _texto_teleporte(), "centro": Vector2(t.x - 252, 172), "raio": 38.0, "cor": Color(0.65, 0.45, 0.95)},
		# bosses: lista por nível e entrada nas arenas
		{"id": "bosses", "texto": "BOSS", "centro": Vector2(t.x - 342, 172), "raio": 38.0, "cor": Color(0.85, 0.3, 0.25)},
	]
	# barra rápida de vocação no topo: 4 classes; depois de tocar numa, aparecem Single e Área
	for i in Data.ORDEM_VOCACOES.size():
		var id_v: String = Data.ORDEM_VOCACOES[i]
		botoes.append({"id": "v_" + id_v, "texto": NOME_CURTO_VOC[id_v], "centro": Vector2(X_BARRA_VOC + i * 78.0, 48), "raio": 36.0, "cor": CORES_VOCACAO[id_v]})
	var x_modo := X_BARRA_VOC + Data.ORDEM_VOCACOES.find(main.player.vocacao if main and main.player else "guerreiro") * 78.0
	x_modo = clampf(x_modo, X_BARRA_VOC + 38.0, X_BARRA_VOC + 196.0)
	for j in 2:
		var m: String = ["single", "area"][j]
		botoes.append({"id": "m_" + m, "texto": ("SINGLE" if m == "single" else "ÁREA") if t_modos > 0.0 else "",
			"centro": Vector2(x_modo - 37.0 + j * 74.0, 122), "raio": 32.0, "cor": Color(0.95, 0.75, 0.35) if m == "single" else Color(0.95, 0.45, 0.3)})


func _texto_teleporte() -> String:
	if main == null or main.player == null or not main.premium:
		return ""
	return "TELEPORT"


# ---------- aviso de item melhor ----------
var aviso_item := ""        # id do item melhor que o equipado (toque no aviso para equipar)
var t_aviso := 0.0
var rect_aviso := Rect2()
const TEMPO_AVISO := 10.0


func avisar_melhor_item(id: String) -> void:
	aviso_item = id
	t_aviso = TEMPO_AVISO
	rect_aviso = Rect2()


func _equipar_aviso() -> void:
	var p: Node = main.player
	var id := aviso_item
	aviso_item = ""
	t_aviso = 0.0
	if p.mochila.has(id):
		p.equipar(id)
		main.salvar()


func _desenhar_aviso() -> void:
	if aviso_item == "" or t_aviso <= 0.0 or not Data.ITENS.has(aviso_item):
		rect_aviso = Rect2()
		return
	var largura := minf(620.0, size.x - 900.0 + 400.0)
	rect_aviso = Rect2(Vector2((size.x - largura) / 2.0, 162), Vector2(largura, 64))
	var alfa := clampf(t_aviso, 0.0, 1.0)
	var cor_r := Data.cor_raridade(aviso_item)
	draw_rect(rect_aviso, Color(0.08, 0.07, 0.1, 0.85 * alfa))
	draw_rect(rect_aviso, Color(cor_r, alfa), false, 3.0)
	var slot: String = Data.ITENS[aviso_item]["slot"]
	var topo := "NOVO MELHOR ITEM (%s)" % Data.NOME_SLOT[slot]
	var nome := "%s  [%s]" % [Data.nome_item(aviso_item), Data.nome_raridade(aviso_item)]
	var cx := rect_aviso.position.x + largura / 2.0
	_texto_centro(Vector2(cx, rect_aviso.position.y + 15), topo, 15, Color(1, 0.9, 0.6, alfa), largura)
	_texto_centro(Vector2(cx, rect_aviso.position.y + 36), nome, 20, Color(cor_r, alfa), largura)
	_texto_centro(Vector2(cx, rect_aviso.position.y + 54), "toque aqui para equipar", 13, Color(1, 1, 1, 0.7 * alfa), largura)


func _id_magia(i: int) -> String:
	if main == null or main.player == null:
		return ""
	var lista: Array = main.player.magias()
	return lista[i] if i < lista.size() else ""


func _texto_magia(i: int) -> String:
	var id := _id_magia(i)
	return "" if id == "" else String(main.player.MAGIAS[id]["nome"])


func _cor_magia(i: int) -> Color:
	match _id_magia(i):
		"fogo", "explosao":
			return Color(0.95, 0.55, 0.2)
		"gelo", "tempestade":
			return Color(0.5, 0.75, 1.0)
		"terra", "terremoto":
			return Color(0.72, 0.52, 0.3)
		"sagrado", "chuva":
			return Color(0.95, 0.85, 0.4)
		"golpe", "giro":
			return Color(0.8, 0.8, 0.9)
		"cura", "cura_leve", "cura_media", "cura_forte":
			return Color(0.35, 0.8, 0.45)
	return Color.GRAY


const X_BARRA_VOC := 456.0
const NOME_CURTO_VOC := {"guerreiro": "GUERREIRO", "arqueiro": "ARQUEIRO", "mago": "MAGO", "curandeiro": "CURANDEIRO"}
var t_modos := 0.0   # tempo que os botões Single/Área ficam na tela depois de escolher a classe

const CORES_VOCACAO := {"guerreiro": Color(0.8, 0.35, 0.3), "arqueiro": Color(0.4, 0.75, 0.35),
	"mago": Color(0.85, 0.45, 0.95), "curandeiro": Color(0.35, 0.75, 0.9)}


## O botão de luz só aparece no escuro (ou com a luz acesa).
func _texto_luz() -> String:
	if main == null or main.player == null:
		return ""
	var p: Node = main.player
	if p.luz_restante > 0.0:
		return "LUZ %d" % int(ceil(p.luz_restante))
	if main.nivel_escuro > 0.15:
		return "LUZ"
	return ""


func _texto_ataque() -> String:
	if main == null or main.player == null:
		return "ATACAR"
	var area: bool = main.player.modo == "area"
	match String(main.player.classe_ataque()):
		"arco":
			return "RAJADA" if area else "ATIRAR"
		"cajado":
			return "ORBE"
	return "GIRAR" if area else "ATACAR"


func _texto_usar() -> String:
	if main == null or main.player == null:
		return "USAR"
	var obj: Array = main.objeto_proximo()
	if obj.is_empty():
		return "USAR"
	match String(obj[0]):
		"fogueira":
			return "DESCANSAR"
		"arbusto":
			return "COLHER"
		"agua":
			return "BEBER"
		"npc":
			return "FALAR"
		"casa":
			return "DESCANSAR"
		"casa_caca":
			return "CASA"
		"arvore":
			return "CORTAR"
		"pescar":
			return "PESCAR"
		"subir":
			return "SUBIR"
		"descer":
			return "DESCER"
	return "USAR"


## Loot pego: vai para uma lista pequena à esquerda (embaixo das tasks), não para o meio da tela.
## Cada saco vira uma linha com o ícone do melhor item; some sozinha em alguns segundos.
var lista_loot: Array = []   # [texto, cor, tempo, id do ícone]
const TEMPO_LOOT := 5.0
const MAX_LOOT := 4


func loot(itens: Dictionary) -> void:
	if itens.is_empty():
		return
	var ids: Array = itens.keys()
	# o mais raro primeiro (ele dá a cor e o ícone da linha)
	ids.sort_custom(func(a, b): return Data.raridade(a) > Data.raridade(b) if Data.raridade(a) != Data.raridade(b) else (Data.equipavel(a) and not Data.equipavel(b)))
	var partes: Array = []
	for id in ids:
		partes.append("%d %s" % [int(itens[id]), Data.nome_item(id)] if int(itens[id]) > 1 else Data.nome_item(id))
	var principal: String = ids[0]
	var cor := Data.cor_raridade(principal) if Data.equipavel(principal) and Data.raridade(principal) > 0 else Color(0.95, 0.9, 0.75)
	lista_loot.append([", ".join(partes), cor, TEMPO_LOOT, principal])
	if lista_loot.size() > MAX_LOOT:
		lista_loot.pop_front()


func _desenhar_loot(y: float) -> void:
	var largura_max := 330.0
	for l in lista_loot:
		var alfa := clampf(float(l[2]), 0.0, 1.0)
		var inteiro: String = l[0]
		var texto := inteiro
		var tam := 15
		var corte := inteiro.length()
		while corte > 4 and fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largura_max - 34.0:
			corte -= 1
			texto = inteiro.left(corte) + "…"
		var w := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 40.0
		draw_rect(Rect2(18, y - 17, w, 24), Color(0, 0, 0, 0.45 * alfa))
		Visual.icone(self, String(l[3]), Vector2(31, y - 5), 18.0, 0.0)
		var cor: Color = l[1]
		cor.a = alfa
		_so(Vector2(46, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 4, Color(0, 0, 0, 0.8 * alfa))
		_ss(Vector2(46, y), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)
		y += 28.0


func mensagem(texto: String, cor: Color = Color(0.92, 0.92, 0.9)) -> void:
	mensagens.append([texto, cor, 6.0])
	if mensagens.size() > 5:
		mensagens.pop_front()


func _process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_passo_hud(delta)
	var d = main.diag if main else null
	if d:
		d.medir("hud", Time.get_ticks_usec() - t0)


func _passo_hud(delta: float) -> void:
	var tela := get_viewport_rect().size
	if size != tela:
		position = Vector2.ZERO
		size = tela
	for m in mensagens:
		m[2] -= delta
	for l in lista_loot:
		l[2] -= delta
	lista_loot = lista_loot.filter(func(l): return l[2] > 0.0)
	t_modos = maxf(0.0, t_modos - delta)
	t_aviso = maxf(0.0, t_aviso - delta)
	if t_aviso <= 0.0:
		aviso_item = ""
	mensagens = mensagens.filter(func(m): return m[2] > 0.0)
	if morte_ativa:
		t_morte += delta
	elif not painel_mochila.visible:
		if toques.values().has("atacar"):
			main.player.atacar()
	texto_usar = _texto_usar()
	# nome da região ao entrar
	var regiao_agora: String = main.world.nome_regiao(main.player.global_position)
	if regiao_agora != regiao_banner:
		regiao_banner = regiao_agora
		t_banner = 3.0
	t_banner = maxf(0.0, t_banner - delta)
	# chegou no destino marcado
	if destino_mapa != Vector2.INF and main.player.global_position.distance_to(destino_mapa) < 160.0:
		destino_mapa = Vector2.INF
		mensagem("Você chegou ao destino marcado.", Color(1, 0.85, 0.5))
	_layout()
	if camada_botoes != null:
		camada_botoes.visible = not mapa_aberto and not morte_ativa
	# HUD a ~30 quadros por segundo e minimapa a ~7: o jogo continua a 60
	t_redesenho -= delta
	if t_redesenho <= 0.0 or not toques.is_empty():
		t_redesenho = 1.0 / 30.0
		queue_redraw()
	t_minimapa -= delta
	if t_minimapa <= 0.0:
		t_minimapa = 0.15
		no_minimapa.size = size
		no_minimapa.queue_redraw()


# ---------- toque ----------

func _input(event: InputEvent) -> void:
	if tela_travada != null and tela_travada.visible:
		return
	if morte_ativa:
		if event is InputEventScreenTouch and event.pressed and t_morte > 1.5:
			morte_ativa = false
			main.renascer()
			get_viewport().set_input_as_handled()
		return
	if painel_mochila.visible:
		var rol := rolagem_itens
		if (event is InputEventScreenTouch or event is InputEventScreenDrag) and rolagem_equip.get_global_rect().has_point(event.position):
			rol = rolagem_equip
		if event is InputEventScreenDrag and arrastando_lista and rol != rolagem_arrastada:
			rol = rolagem_arrastada
		_input_rolagem(event, rol)
		return
	if painel_npc.visible:
		_input_rolagem(event, rolagem_npc)
		return
	if notas_dev.visible:
		notas_dev.input_rolagem(event)
		return
	if mapa_aberto:
		_input_mapa(event)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if rect_minimapa.has_point(event.position):
				alternar_mapa()
				get_viewport().set_input_as_handled()
				return
			_toque_inicio(event.index, event.position)
		else:
			_toque_fim(event.index)
	elif event is InputEventScreenDrag:
		if event.index == dedo_joystick:
			pos_joystick = event.position
			_atualizar_joystick()


func _toque_inicio(indice: int, pos: Vector2) -> void:
	if aviso_item != "" and rect_aviso.has_point(pos):
		_equipar_aviso()
		get_viewport().set_input_as_handled()
		return
	for b in botoes:
		if b["texto"] == "":
			continue  # botão escondido (magia que a classe não tem)
		if pos.distance_to(b["centro"]) <= float(b["raio"]) * 1.2:
			toques[indice] = b["id"]
			_acionar(b["id"])
			get_viewport().set_input_as_handled()
			return
	if pos.x < size.x * 0.5 and dedo_joystick == -1:
		dedo_joystick = indice
		base_joystick = pos
		pos_joystick = pos
		_atualizar_joystick()
		get_viewport().set_input_as_handled()


func _toque_fim(indice: int) -> void:
	toques.erase(indice)
	if indice == dedo_joystick:
		dedo_joystick = -1
		main.player.entrada = Vector2.ZERO


func _atualizar_joystick() -> void:
	var desvio := pos_joystick - base_joystick
	if desvio.length() > RAIO_JOYSTICK:
		# a base acompanha o dedo quando ele passa do limite
		base_joystick = pos_joystick - desvio.normalized() * RAIO_JOYSTICK
		desvio = pos_joystick - base_joystick
	var v := desvio / RAIO_JOYSTICK
	main.player.entrada = v if v.length() > 0.15 else Vector2.ZERO


func _acionar(id: String) -> void:
	var p: Node = main.player
	if p.estado == "morto":
		return
	match id:
		"atacar":
			p.atacar()
		"esquivar":
			p.esquivar()
		"magia":
			p.lancar_magia(0)
		"magia2":
			p.lancar_magia(1)
		"luz":
			p.lancar_luz()
		"auto":
			main.bot.alternar()
		"travar":
			tela_travada.travar()
		"mic":
			abrir_microfone()
		"usar":
			main.interagir()
		"comer":
			p.comer()
		"pocao":
			p.usar_pocao()
		"mochila":
			alternar_mochila()
		"habilidades":
			abrir_habilidades()
		"bot":
			abrir_bot()
		"bencao":
			abrir_bencao()
		"wiki":
			abrir_wiki()
		"teleporte":
			abrir_teleporte()
		"bosses":
			abrir_bosses()
		_:
			if id.begins_with("v_"):
				escolher_vocacao_rapida(id.substr(2))
			elif id.begins_with("m_"):
				escolher_modo_rapido(id.substr(2))


## Botão de classe no topo: vira a classe na hora, veste o melhor set da mochila e mostra Single/Área.
func escolher_vocacao_rapida(id_v: String) -> void:
	var p: Node = main.player
	if p.vocacao != id_v:
		p.trocar_vocacao(id_v, p.modo)
		main.vocacao_escolhida = true
		main.salvar()
		mensagem("Agora você é %s. Escolha: Single ou Área." % p.voc()["nome"], Color(1, 0.85, 0.5))
	t_modos = 8.0


func escolher_modo_rapido(m: String) -> void:
	var p: Node = main.player
	p.modo = m
	t_modos = 0.0
	main.vocacao_escolhida = true
	# troca o set: no modo área entram 1 ou 2 peças de vida para aguentar as waves
	var trocas: int = p.vestir_melhor_set()
	main.salvar()
	mensagem("Modo %s: %s" % [Data.MODOS[m]["nome"], Data.MODOS[m]["resumo"]], Color(1, 0.85, 0.5))
	if trocas > 0:
		mensagem("Trocou %d peça%s para o modo %s%s." % [trocas, "" if trocas == 1 else "s", Data.MODOS[m]["nome"],
			" (mais vida para tankar)" if m == "area" else ""], Color(0.9, 0.85, 0.6))


func abrir_vocacao() -> void:
	npc_aberto = null
	voc_escolhendo = ""
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("vocacao")


func abrir_wiki() -> void:
	npc_aberto = null
	wiki_pagina = ""
	wiki_detalhe = ""
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("wiki")


func abrir_teleporte() -> void:
	if not main.premium:
		mensagem("O teleporte rápido é só para conta premium.", Color(1, 0.7, 0.4))
		return
	_abrir_painel("teleporte")


func abrir_bosses() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("bosses")


## Bosses por nível: entra na arena (fora do mapa). Cada um volta um tempo depois de morto.
func _painel_bosses() -> void:
	var p: Node = main.player
	titulo_npc.text = "Bosses  ·  você está no nível %d" % p.nivel
	info_npc.text = "Cada boss tem a sua arena, fora do mapa. Toque em Entrar; para sair, pise no portal azul embaixo da arena. Eles soltam magias grandes: saia dos círculos antes de cair."
	var arena_atual: String = main.world.arena_boss_em(p.global_position)
	if arena_atual != "":
		_linha("", "Você está na arena: %s" % Data.INIMIGOS[arena_atual]["nome"], "Sair  ›", func():
			main.sair_arena_boss()
			fechar_painel_npc())
	for id in Data.BOSSES:
		var d: Dictionary = Data.INIMIGOS[id]
		var id_b: String = id
		var liberado: bool = p.nivel >= int(d["nivel"])
		var falta: float = main.tempo_ate_boss(id)
		var estado := "VIVO" if falta <= 0.0 else "volta em %s" % main.texto_tempo(falta)
		var premio := "fragmentos CARMESIM (set mítico)" if d.get("mitico", false) else "fragmentos e peça DOURADA" if d.get("dourado", false) else "peça %s" % String(NOMES_COR[int(d["peca"][0])]).to_lower()
		_secao("NÍVEL %d" % d["nivel"])
		_linha("", "%s  ·  %s\nVida %s  ·  XP %s  ·  %s" % [d["nome"], estado, _numero(int(d["vida"])), _numero(int(d["xp"])), premio],
			("Entrar  ›" if liberado else "Nível %d" % d["nivel"]), func():
				var erro: String = main.entrar_boss(id_b)
				if erro != "":
					mensagem(erro, Color(1, 0.75, 0.4))
				else:
					fechar_painel_npc(), liberado)


func abrir_tasks() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("tasks")


# ---------- microfone do desenvolvedor ----------

func abrir_microfone() -> void:
	toques.clear()
	dedo_joystick = -1
	main.player.entrada = Vector2.ZERO
	notas_dev.abrir()


# ---------- ícones dos botões ----------
const BRANCO_ICONE := Color(1, 1, 1, 0.95)
const SOMBRA_ICONE := Color(0, 0, 0, 0.55)


## Desenha o ícone do botão (acima do nome). Retorna false se o botão não tem ícone.
func _icone_botao(b: Dictionary) -> bool:
	var raio: float = b["raio"]
	var c: Vector2 = b["centro"] + Vector2(0, -raio * 0.14)
	var tam := raio * 1.05
	var id: String = b["id"]
	var p: Node = main.player
	match id:
		"atacar":
			match String(p.classe_ataque()):
				"cajado":
					_ic_orbe(c, tam * 0.36)
				_:
					var arma: String = p.arma_id()
					Visual.icone(_ci, arma if arma != "" and arma != "punhos" else "espada_ferro", c, tam, 0.0)
			if p.modo == "area":
				_ci.draw_arc(c, tam * 0.5, 0.3, TAU - 0.3, 24, Color(1, 1, 1, 0.8), 2.5, true)
		"esquivar":
			_ic_rolar(c, tam * 0.42)
		"magia", "magia2":
			_ic_magia(_id_magia(0 if id == "magia" else 1), c, tam * 0.42)
		"usar":
			_ic_usar(String(b["texto"]), c, tam * 0.42)
		"comer":
			Visual.icone(_ci, "carne", c, tam * 1.3, 0.0)
		"pocao":
			Visual.icone(_ci, "pocao_vida", c, tam * 1.3, 0.0)
		"luz":
			if String(b["texto"]) == "":
				return false
			_ic_sol(c, tam * 0.3, Color(1, 0.92, 0.55))
		"auto":
			_ic_auto(c, tam * 0.42)
		"travar":
			_ci.draw_rect(Rect2(c + Vector2(-tam * 0.28, -tam * 0.05), Vector2(tam * 0.56, tam * 0.42)), BRANCO_ICONE)
			_ci.draw_arc(c + Vector2(0, -tam * 0.06), tam * 0.19, PI, TAU, 10, BRANCO_ICONE, 2.5)
		"mochila":
			_ic_mochila(c, tam * 0.42)
		"bosses":
			_ic_boss(c, tam * 0.42)
		"habilidades":
			_ic_habilidades(c, tam * 0.42)
		"bot":
			_ic_bot(c, tam * 0.42)
		"bencao":
			_ic_bencao(c, tam * 0.42)
		"wiki":
			_ic_wiki(c, tam * 0.42)
		"teleporte":
			if String(b["texto"]) == "":
				return false
			_ic_portal(c, tam * 0.42)
		"m_single":
			_ic_mira(c, tam * 0.36)
		"m_area":
			_ic_area(c, tam * 0.38)
		_:
			if id.begins_with("v_"):
				var arma_v: String = {"guerreiro": "espada_ferro", "arqueiro": "arco_longo", "mago": "cajado_runico", "curandeiro": "cajado_druida"}[id.substr(2)]
				Visual.icone(_ci, arma_v, c, tam * 0.95, 0.0)
				return true
			return false
	return true


func _ic_portal(c: Vector2, r: float) -> void:
	# portal: anel com espiral e brilho no meio
	_ci.draw_arc(c, r, 0, TAU, 28, SOMBRA_ICONE, 6.0, true)
	_ci.draw_arc(c, r, 0, TAU, 28, BRANCO_ICONE, 3.0, true)
	for k in 3:
		var a0 := k * TAU / 3.0
		_ci.draw_arc(c, r * 0.62, a0, a0 + 1.4, 10, BRANCO_ICONE, 2.5, true)
	_ci.draw_circle(c, r * 0.22, BRANCO_ICONE)


func _linha_icone(a: Vector2, b: Vector2, largura: float, cor: Color = BRANCO_ICONE) -> void:
	_ci.draw_line(a, b, SOMBRA_ICONE, largura + 3.0, true)
	_ci.draw_line(a, b, cor, largura, true)


func _ic_orbe(c: Vector2, r: float) -> void:
	_ci.draw_circle(c, r * 1.35, Color(0.55, 0.75, 1.0, 0.3))
	_ci.draw_circle(c, r, Color(0.55, 0.78, 1.0))
	_ci.draw_circle(c + Vector2(-r, -r) * 0.3, r * 0.35, Color(1, 1, 1, 0.85))


func _ic_rolar(c: Vector2, r: float) -> void:
	# setas curvas de quem rola para o lado
	_ci.draw_arc(c, r, PI * 0.15, PI * 1.45, 18, SOMBRA_ICONE, 6.0, true)
	_ci.draw_arc(c, r, PI * 0.15, PI * 1.45, 18, BRANCO_ICONE, 3.5, true)
	var ponta := c + Vector2.from_angle(PI * 1.45) * r
	_ci.draw_colored_polygon(PackedVector2Array([ponta + Vector2(r * 0.45, -r * 0.1), ponta + Vector2(-r * 0.15, -r * 0.45), ponta + Vector2(-r * 0.1, r * 0.3)]), BRANCO_ICONE)
	for k in 3:
		_linha_icone(c + Vector2(r * 0.3 + k * r * 0.28, r * 0.75), c + Vector2(r * 0.95 + k * r * 0.28, r * 0.75), 2.0, Color(1, 1, 1, 0.6 - k * 0.15))


func _ic_magia(id_m: String, c: Vector2, r: float) -> void:
	match id_m:
		"golpe":
			Visual.icone(_ci, "espada_ferro", c + Vector2(-r * 0.2, r * 0.1), r * 2.0, 0.0)
			for k in 5:
				var a := -PI * 0.75 + k * 0.35
				_linha_icone(c + Vector2(r * 0.5, -r * 0.5) + Vector2.from_angle(a) * r * 0.35, c + Vector2(r * 0.5, -r * 0.5) + Vector2.from_angle(a) * r * 0.8, 2.0, Color(1, 0.9, 0.5))
		"giro":
			for k in 3:
				_ci.draw_arc(c, r * (0.45 + k * 0.28), k * 2.0, k * 2.0 + PI * 1.2, 14, Color(0.85, 0.92, 1.0, 0.95 - k * 0.2), 3.0, true)
		"fogo", "explosao":
			_ic_chama(c, r, Color(1, 0.55, 0.15), Color(1, 0.9, 0.4))
			if id_m == "explosao":
				for k in 8:
					var a := k * TAU / 8.0
					_linha_icone(c + Vector2.from_angle(a) * r * 1.05, c + Vector2.from_angle(a) * r * 1.3, 2.0, Color(1, 0.7, 0.3))
		"gelo", "tempestade":
			for k in 3:
				var a := k * PI / 3.0
				_linha_icone(c - Vector2.from_angle(a) * r, c + Vector2.from_angle(a) * r, 2.8, Color(0.75, 0.92, 1.0))
				for s: float in [-1.0, 1.0]:
					var ponta := c + Vector2.from_angle(a) * r * 0.62 * s
					_linha_icone(ponta, ponta + Vector2.from_angle(a + 0.7 * s) * r * 0.3 * s, 2.0, Color(0.75, 0.92, 1.0))
		"terra", "terremoto":
			var pedra := PackedVector2Array()
			for k in 7:
				pedra.append(c + Vector2(0, -r * 0.15) + Vector2.from_angle(k * TAU / 7.0) * r * (0.55 + 0.15 * float(k % 3) / 2.0))
			_ci.draw_colored_polygon(pedra, Color(0.62, 0.45, 0.28))
			pedra.append(pedra[0])
			_ci.draw_polyline(pedra, Color(0.3, 0.2, 0.12), 2.0)
			if id_m == "terremoto":
				for k in 3:
					var x := (k - 1) * r * 0.55
					_linha_icone(c + Vector2(x, r * 0.55), c + Vector2(x + r * 0.15, r * 0.8), 2.0, Color(0.9, 0.75, 0.5))
					_linha_icone(c + Vector2(x + r * 0.15, r * 0.8), c + Vector2(x - r * 0.05, r * 1.05), 2.0, Color(0.9, 0.75, 0.5))
		"sagrado":
			_ic_sol(c, r * 0.55, Color(1, 0.95, 0.6))
		"chuva":
			for k in 3:
				var x := (k - 1) * r * 0.6
				var topo := c + Vector2(x, -r * 0.9 + (k % 2) * r * 0.3)
				_linha_icone(topo, topo + Vector2(0, r * 1.2), 2.2, Color(1, 0.92, 0.65))
				_ci.draw_colored_polygon(PackedVector2Array([topo + Vector2(-r * 0.2, r * 1.1), topo + Vector2(r * 0.2, r * 1.1), topo + Vector2(0, r * 1.5)]), Color(1, 0.92, 0.65))
		_:
			if id_m.begins_with("cura"):
				var verde := Color(0.45, 1.0, 0.55)
				_ci.draw_rect(Rect2(c + Vector2(-r * 0.3, -r), Vector2(r * 0.6, r * 2.0)), SOMBRA_ICONE)
				_ci.draw_rect(Rect2(c + Vector2(-r, -r * 0.3), Vector2(r * 2.0, r * 0.6)), SOMBRA_ICONE)
				_ci.draw_rect(Rect2(c + Vector2(-r * 0.22, -r * 0.92), Vector2(r * 0.44, r * 1.84)), verde)
				_ci.draw_rect(Rect2(c + Vector2(-r * 0.92, -r * 0.22), Vector2(r * 1.84, r * 0.44)), verde)


func _ic_chama(c: Vector2, r: float, cor: Color, miolo: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r * 1.1), c + Vector2(r * 0.55, -r * 0.3), c + Vector2(r * 0.7, r * 0.35),
		c + Vector2(0, r * 0.85), c + Vector2(-r * 0.7, r * 0.35), c + Vector2(-r * 0.45, -r * 0.2), c + Vector2(-r * 0.15, r * 0.05)])
	_ci.draw_colored_polygon(pts, cor)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.3), c + Vector2(r * 0.35, r * 0.3), c + Vector2(0, r * 0.65), c + Vector2(-r * 0.35, r * 0.3)]), miolo)


func _ic_sol(c: Vector2, r: float, cor: Color) -> void:
	for k in 8:
		var a := k * TAU / 8.0
		_linha_icone(c + Vector2.from_angle(a) * r * 1.35, c + Vector2.from_angle(a) * r * 1.9, 2.5, cor)
	_ci.draw_circle(c, r * 1.05, SOMBRA_ICONE)
	_ci.draw_circle(c, r, cor)


func _ic_usar(texto: String, c: Vector2, r: float) -> void:
	match texto:
		"DESCANSAR":
			for k in 3:
				var a := -0.5 + k * 0.5
				_linha_icone(c + Vector2(0, r * 0.7) + Vector2.from_angle(a) * r * 0.9, c + Vector2(0, r * 0.7) - Vector2.from_angle(a) * r * 0.9, 3.0, Color(0.6, 0.42, 0.25))
			_ic_chama(c + Vector2(0, -r * 0.1), r * 0.7, Color(1, 0.55, 0.15), Color(1, 0.9, 0.4))
		"COLHER":
			Visual.icone(_ci, "frutas", c, r * 2.2, 0.0)
		"BEBER":
			_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.6, r * 0.1), c + Vector2(0, r * 0.75), c + Vector2(-r * 0.6, r * 0.1)]), Color(0.45, 0.75, 1.0))
			_ci.draw_circle(c + Vector2(0, r * 0.15), r * 0.6, Color(0.45, 0.75, 1.0))
		"FALAR":
			_ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.85, SOMBRA_ICONE)
			_ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.78, BRANCO_ICONE)
			_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4, r * 0.4), c + Vector2(-r * 0.7, r * 0.95), c + Vector2(0, r * 0.55)]), BRANCO_ICONE)
			for k in 3:
				_ci.draw_circle(c + Vector2((k - 1) * r * 0.38, -r * 0.1), r * 0.11, Color(0.2, 0.2, 0.25))
		"CORTAR":
			Visual.icone(_ci, "machado_lenhador", c, r * 2.2, 0.0)
		"PESCAR":
			Visual.icone(_ci, "vara_pesca", c, r * 2.2, 0.0)
		"SUBIR", "DESCER":
			var s := -1.0 if texto == "SUBIR" else 1.0
			for k in 3:
				_ci.draw_rect(Rect2(c + Vector2(-r + k * r * 0.6, r * 0.6 - k * r * 0.5 * (1.0 if s < 0 else 1.0)), Vector2(r * 0.6, r * 0.16)), BRANCO_ICONE)
			_linha_icone(c + Vector2(r * 0.6, -s * r * 0.9), c + Vector2(r * 0.6, s * r * 0.2), 2.5)
			_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.6, -s * r * 1.1), c + Vector2(r * 0.3, -s * r * 0.7), c + Vector2(r * 0.9, -s * r * 0.7)]) if s < 0 else PackedVector2Array([c + Vector2(r * 0.6, r * 0.45), c + Vector2(r * 0.3, r * 0.05), c + Vector2(r * 0.9, r * 0.05)]), BRANCO_ICONE)
		_:
			# mão aberta
			_ci.draw_circle(c + Vector2(0, r * 0.2), r * 0.6, SOMBRA_ICONE)
			_ci.draw_circle(c + Vector2(0, r * 0.2), r * 0.52, BRANCO_ICONE)
			for k in 4:
				var x := (k - 1.5) * r * 0.28
				_linha_icone(c + Vector2(x, r * 0.05), c + Vector2(x, -r * (0.65 + (0.15 if k in [1, 2] else 0.0))), r * 0.2)
			_linha_icone(c + Vector2(-r * 0.4, r * 0.3), c + Vector2(-r * 0.85, -r * 0.05), r * 0.2)


func _ic_auto(c: Vector2, r: float) -> void:
	# duas setas (avançar sozinho)
	for k in 2:
		var o := c + Vector2((k - 0.5) * r * 0.75 - r * 0.15, 0)
		var pts := PackedVector2Array([o + Vector2(-r * 0.35, -r * 0.6), o + Vector2(r * 0.45, 0), o + Vector2(-r * 0.35, r * 0.6)])
		_ci.draw_colored_polygon(pts, BRANCO_ICONE)


## Habilidades: três barras subindo.
func _ic_habilidades(c: Vector2, r: float) -> void:
	for k in 3:
		var h := r * (0.6 + k * 0.45)
		var ret := Rect2(c + Vector2(-r * 0.85 + k * r * 0.62, r * 0.75 - h), Vector2(r * 0.44, h))
		_ci.draw_rect(ret.grow(1.5), SOMBRA_ICONE)
		_ci.draw_rect(ret, BRANCO_ICONE)


## Bot: cabeça de robô com antena.
func _ic_bot(c: Vector2, r: float) -> void:
	var cabeca := Rect2(c + Vector2(-r * 0.8, -r * 0.45), Vector2(r * 1.6, r * 1.2))
	_ci.draw_rect(cabeca.grow(2.0), SOMBRA_ICONE)
	_ci.draw_rect(cabeca, BRANCO_ICONE)
	_linha_icone(c + Vector2(0, -r * 0.45), c + Vector2(0, -r * 0.85), 2.5)
	_ci.draw_circle(c + Vector2(0, -r * 0.92), r * 0.14, BRANCO_ICONE)
	for k in [-1, 1]:
		_ci.draw_circle(c + Vector2(k * r * 0.38, r * 0.05), r * 0.17, Color(0.15, 0.4, 0.25))
	_ci.draw_rect(Rect2(c + Vector2(-r * 0.35, r * 0.4), Vector2(r * 0.7, r * 0.12)), Color(0.15, 0.4, 0.25))


## Bênção: auréola dourada sobre uma cruz.
func _ic_bencao(c: Vector2, r: float) -> void:
	var ouro := Color(1, 0.9, 0.5)
	_ci.draw_arc(c + Vector2(0, -r * 0.75), r * 0.55, 0, TAU, 20, SOMBRA_ICONE, 4.5, true)
	_ci.draw_arc(c + Vector2(0, -r * 0.75), r * 0.55, 0, TAU, 20, ouro, 2.5, true)
	_linha_icone(c + Vector2(0, -r * 0.25), c + Vector2(0, r * 0.95), 4.0)
	_linha_icone(c + Vector2(-r * 0.5, r * 0.15), c + Vector2(r * 0.5, r * 0.15), 4.0)


## Wiki: livro aberto.
func _ic_wiki(c: Vector2, r: float) -> void:
	for k in [-1, 1]:
		var pts := PackedVector2Array([c + Vector2(0, -r * 0.5), c + Vector2(k * r * 0.95, -r * 0.7), c + Vector2(k * r * 0.95, r * 0.6), c + Vector2(0, r * 0.8)])
		_ci.draw_colored_polygon(pts, BRANCO_ICONE)
		_ci.draw_polyline(pts, SOMBRA_ICONE, 1.5, true)
		for j in 3:
			var y := -r * 0.3 + j * r * 0.3
			_ci.draw_line(c + Vector2(k * r * 0.2, y), c + Vector2(k * r * 0.75, y - r * 0.08), Color(0.45, 0.35, 0.6), 1.5)


## Caveira com chifres (bosses).
func _ic_boss(c: Vector2, r: float) -> void:
	for k in [-1.0, 1.0]:
		var ch := PackedVector2Array([c + Vector2(k * r * 0.45, -r * 0.35), c + Vector2(k * r * 1.0, -r * 1.05), c + Vector2(k * r * 0.75, -r * 0.2)])
		_ci.draw_colored_polygon(ch, Color(0.95, 0.9, 0.8))
		_ci.draw_polyline(ch, SOMBRA_ICONE, 1.5, true)
	_ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.62, SOMBRA_ICONE)
	_ci.draw_circle(c + Vector2(0, -r * 0.1), r * 0.55, BRANCO_ICONE)
	_ci.draw_rect(Rect2(c + Vector2(-r * 0.3, r * 0.3), Vector2(r * 0.6, r * 0.4)), BRANCO_ICONE)
	for k in [-1.0, 1.0]:
		_ci.draw_circle(c + Vector2(k * r * 0.22, -r * 0.12), r * 0.15, Color(0.75, 0.15, 0.1))
	for k in 3:
		_ci.draw_line(c + Vector2(-r * 0.2 + k * r * 0.2, r * 0.32), c + Vector2(-r * 0.2 + k * r * 0.2, r * 0.68), SOMBRA_ICONE, 1.5)


func _ic_mochila(c: Vector2, r: float) -> void:
	var cor := Color(0.78, 0.6, 0.38)
	_ci.draw_arc(c + Vector2(0, -r * 0.55), r * 0.38, PI, TAU, 10, SOMBRA_ICONE, 5.0, true)
	_ci.draw_arc(c + Vector2(0, -r * 0.55), r * 0.38, PI, TAU, 10, cor.darkened(0.3), 3.0, true)
	var corpo := Rect2(c + Vector2(-r * 0.8, -r * 0.6), Vector2(r * 1.6, r * 1.5))
	_ci.draw_rect(corpo.grow(2.0), SOMBRA_ICONE)
	_ci.draw_rect(corpo, cor)
	_ci.draw_rect(Rect2(c + Vector2(-r * 0.8, -r * 0.6), Vector2(r * 1.6, r * 0.55)), cor.darkened(0.2))
	_ci.draw_rect(Rect2(c + Vector2(-r * 0.15, -r * 0.15), Vector2(r * 0.3, r * 0.25)), Color(0.9, 0.8, 0.4))


func _ic_barco(c: Vector2, r: float) -> void:
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.25), c + Vector2(r, r * 0.25), c + Vector2(r * 0.6, r * 0.75), c + Vector2(-r * 0.6, r * 0.75)]), Color(0.65, 0.45, 0.25))
	_linha_icone(c + Vector2(0, r * 0.25), c + Vector2(0, -r), 2.0)
	_ci.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.08, -r * 0.95), c + Vector2(r * 0.75, r * 0.05), c + Vector2(r * 0.08, r * 0.05)]), BRANCO_ICONE)


func _ic_mira(c: Vector2, r: float) -> void:
	_ci.draw_arc(c, r, 0, TAU, 24, SOMBRA_ICONE, 5.0, true)
	_ci.draw_arc(c, r, 0, TAU, 24, BRANCO_ICONE, 2.5, true)
	_ci.draw_circle(c, r * 0.25, Color(1, 0.35, 0.3))
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2.0)
		_linha_icone(c + d * r * 0.55, c + d * r * 1.3, 2.0)


func _ic_area(c: Vector2, r: float) -> void:
	_ci.draw_circle(c, r * 0.3, Color(1, 0.6, 0.3))
	for k in 2:
		_ci.draw_arc(c, r * (0.65 + k * 0.4), 0, TAU, 24, Color(1, 0.75, 0.45, 0.95 - k * 0.3), 2.5, true)


func _icone_microfone(c: Vector2) -> void:
	var branco := Color(1, 1, 1, 0.95)
	_ci.draw_rect(Rect2(c + Vector2(-5, -13), Vector2(10, 15)), branco)
	_ci.draw_circle(c + Vector2(0, -13), 5, branco)
	_ci.draw_circle(c + Vector2(0, 2), 5, branco)
	_ci.draw_arc(c + Vector2(0, 0), 9, 0.1, PI - 0.1, 12, branco, 2.2, true)
	_ci.draw_line(c + Vector2(0, 9), c + Vector2(0, 14), branco, 2.2)
	_ci.draw_line(c + Vector2(-5, 14), c + Vector2(5, 14), branco, 2.2)
	var pendentes: int = notas_dev.pendentes().size()
	if pendentes > 0:
		_ci.draw_circle(c + Vector2(17, -17), 9, Color(0.9, 0.25, 0.2))
		_texto_centro(c + Vector2(17, -17), str(pendentes), 12, Color.WHITE, 30)


# ---------- painel de moradores (loja, tarefas) e construção ----------

func _criar_painel_npc() -> void:
	painel_npc = PanelContainer.new()
	painel_npc.visible = false
	painel_npc.process_mode = Node.PROCESS_MODE_ALWAYS
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.1, 0.1, 0.12, 0.97)
	estilo.border_color = Color(0.75, 0.6, 0.3)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(16)
	painel_npc.add_theme_stylebox_override("panel", estilo)
	add_child(painel_npc)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	painel_npc.add_child(coluna)
	titulo_npc = Label.new()
	titulo_npc.add_theme_font_size_override("font_size", 26)
	titulo_npc.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	coluna.add_child(titulo_npc)
	info_npc = Label.new()
	info_npc.add_theme_font_size_override("font_size", 16)
	info_npc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(info_npc)
	rolagem_npc = ScrollContainer.new()
	rolagem_npc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem_npc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem_npc)
	lista_npc = VBoxContainer.new()
	lista_npc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_npc.add_theme_constant_override("separation", 6)
	rolagem_npc.add_child(lista_npc)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(0, 56)
	fechar.add_theme_font_size_override("font_size", 22)
	fechar.pressed.connect(fechar_painel_npc)
	coluna.add_child(fechar)


func _abrir_painel(modo: String) -> void:
	modo_painel = modo
	painel_npc.visible = true
	get_tree().paused = true
	toques.clear()
	dedo_joystick = -1
	main.player.entrada = Vector2.ZERO
	var largura := minf(860.0, size.x - 60.0)
	painel_npc.size = Vector2(largura, size.y - 40.0)
	painel_npc.position = (size - painel_npc.size) / 2.0
	_atualizar_painel_npc()


# ---------- forja ----------

func _painel_forja() -> void:
	var p: Node = main.player
	var minerio := int(p.mochila.get("minerio_ferro", 0))
	var moedas_f := int(p.mochila.get("moeda_forja", 0))
	titulo_npc.text = "Ferreiro  ·  %d minério  ·  %d moedas de forja" % [minerio, moedas_f]
	info_npc.text = "Forjar põe uma estrela no item: +10% em tudo por estrela. Branco vai até 1 estrela, verde 2, azul 3, roxo 4, laranja 5, dourado 6. Nunca falha. Minério de ferro cai de todos os monstros; moedas de forja vêm de desmanchar equipamento aqui."
	_seletor_qtd("QUANTIDADE POR TOQUE (estrelas, desmanche e troca)")
	_secao("FORJAR (vestido)")
	for slot in Data.SLOTS:
		var id: String = p.equip.get(slot, "")
		if id != "" and id != "punhos":
			_linha_forja(id, true, minerio, moedas_f)
	var ids: Array = p.mochila.keys().filter(func(x): return Data.equipavel(x) and x != "punhos")
	ids.sort_custom(func(a, b): return Data.raridade(a) > Data.raridade(b) or (Data.raridade(a) == Data.raridade(b) and a < b))
	if not ids.is_empty():
		_secao("FORJAR (mochila)")
		for id in ids:
			_linha_forja(id, false, minerio, moedas_f)
		_secao("DESMANCHAR (vira moedas de forja)")
		_desmanchar_por_cor(ids)
		for id in ids:
			var item_id: String = id
			var n_d := mini(qtd_toque(), int(p.mochila[id]))
			_linha(id, "%dx %s" % [p.mochila[id], Data.nome_item(id)], "Desmanchar %d\n+%d moedas de forja" % [n_d, Data.valor_desmanche(id) * n_d], func():
				var antes := int(main.player.mochila.get(item_id, 0))
				var ganho: int = main.desmanchar(item_id, qtd_toque())
				if ganho > 0:
					mensagem("Desmanchou %dx %s: +%d moedas de forja." % [antes - int(main.player.mochila.get(item_id, 0)), Data.nome_item(item_id), ganho], Color(1, 0.7, 0.4)))
	_secao_troca_dourada()
	_secao_troca_mitica()


## Desmanchar tudo de uma vez: botões de cor (liga/desliga) e uma linha que desmancha tudo das cores marcadas.
## Item forjado (com estrela) não entra; os sets travados e o que está vestido nunca estão na mochila.
var desmanche_cores: Array = [true, true, true, false, false, false, false]
const NOMES_COR := ["Branco", "Verde", "Azul", "Roxo", "Laranja", "Dourado", "Mítico"]


func _desmanchar_por_cor(ids: Array) -> void:
	var cores := HBoxContainer.new()
	cores.add_theme_constant_override("separation", 6)
	for r in Data.RARIDADES.size():
		var rar: int = r
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = desmanche_cores[r]
		b.text = ("✓ " if desmanche_cores[r] else "") + NOMES_COR[r]
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		var cor: Color = Data.RARIDADES[r]["cor"]
		b.add_theme_color_override("font_color", cor.darkened(0.45) if not desmanche_cores[r] else cor)
		b.add_theme_color_override("font_pressed_color", cor)
		b.add_theme_color_override("font_hover_pressed_color", cor)
		b.add_theme_color_override("font_hover_color", cor)
		b.pressed.connect(func():
			if arrastou:
				return
			desmanche_cores[rar] = not desmanche_cores[rar]
			_atualizar_painel_npc())
		cores.add_child(b)
	lista_npc.add_child(cores)
	var marcadas: Array = []
	for r in desmanche_cores.size():
		if desmanche_cores[r]:
			marcadas.append(r)
	var conta: Array = main.contar_desmanche(marcadas)
	var nomes: Array = marcadas.map(func(r): return NOMES_COR[r].to_lower())
	_linha("moeda_forja", "DESMANCHAR TUDO: %d ite%s (%s)" % [conta[0], "m" if conta[0] == 1 else "ns", ", ".join(nomes) if not nomes.is_empty() else "nenhuma cor"],
		"+%d moedas\nde forja" % conta[1], func():
			var feito: Array = main.desmanchar_tudo(marcadas)
			mensagem("Desmanchou %d ite%s: +%d moedas de forja." % [feito[0], "m" if feito[0] == 1 else "ns", feito[1]] if feito[0] > 0 else "Nada para desmanchar nessas cores.", Color(1, 0.7, 0.4)),
		conta[0] > 0)


## Fragmentos dourados (do Rei Dourado) viram uma peça dourada da sua vocação.
func _secao_troca_dourada() -> void:
	var p: Node = main.player
	var frag := int(p.mochila.get("fragmento_dourado", 0))
	var precisa := Data.FRAGMENTOS_POR_PECA
	_secao("TROCA DOURADA  ·  %d/%d fragmentos (o Dragão Dourado deixa 3 por dia)" % [frag, precisa])
	for id in Data.pecas_ouro(p.vocacao):
		var peca: String = id
		var n_t := maxi(1, mini(qtd_toque(), frag / precisa))
		_linha(peca, "%s\n%s" % [Data.nome_item(peca), Data.resumo_item(peca)], "%s%d fragmentos" % ["" if n_t == 1 else "%dx · " % n_t, precisa * n_t], func():
			var erro: String = main.trocar_fragmentos(peca, qtd_toque())
			mensagem(erro if erro != "" else "Trocou: %dx %s!" % [main.trocados, Data.nome_item(peca)], Color(1, 0.7, 0.4) if erro != "" else Color(1, 0.86, 0.2)), frag >= precisa)


## Fragmentos carmesim (só o Demônio das Cinzas, boss 500) viram uma peça mítica da sua vocação.
func _secao_troca_mitica() -> void:
	var p: Node = main.player
	var frag := int(p.mochila.get("fragmento_carmesim", 0))
	var precisa := Data.FRAGMENTOS_POR_PECA_MITICO
	_secao("TROCA MÍTICA  ·  %d/%d fragmentos carmesim (só o Demônio das Cinzas deixa)" % [frag, precisa])
	for id in Data.pecas_miticas(p.vocacao):
		var peca: String = id
		var n_t := maxi(1, mini(qtd_toque(), frag / precisa))
		_linha(peca, "%s\n%s" % [Data.nome_item(peca), Data.resumo_item(peca)], "%s%d fragmentos" % ["" if n_t == 1 else "%dx · " % n_t, precisa * n_t], func():
			var erro: String = main.trocar_fragmentos(peca, qtd_toque())
			mensagem(erro if erro != "" else "Trocou: %dx %s!" % [main.trocados, Data.nome_item(peca)], Color(1, 0.7, 0.4) if erro != "" else Data.RARIDADES[6]["cor"]), frag >= precisa)


func _linha_forja(id: String, vestido: bool, minerio: int, moedas_f: int) -> void:
	var novo := Data.proxima_forja(id)
	if novo == "":
		_linha(id, "%s\nNo máximo de estrelas." % Data.nome_item(id), "✓", func(): pass, false)
		return
	var custo := Data.custo_forja(id)
	var item_id := id
	var pode := minerio >= int(custo[0]) and moedas_f >= int(custo[1])
	# quantas estrelas o toque põe (até a quantidade escolhida, o material ou o máximo)
	var n_e := 0
	var min_t := 0
	var moe_t := 0
	var atual := id
	while n_e < qtd_toque() and Data.proxima_forja(atual) != "":
		var c := Data.custo_forja(atual)
		if minerio < min_t + int(c[0]) or moedas_f < moe_t + int(c[1]):
			break
		min_t += int(c[0])
		moe_t += int(c[1])
		atual = Data.proxima_forja(atual)
		n_e += 1
	if n_e <= 1:
		min_t = int(custo[0])
		moe_t = int(custo[1])
		atual = novo
	_linha(id, "%s → %d estrela%s\n%s" % [Data.nome_item(id), Data.estrelas(atual), "" if Data.estrelas(atual) == 1 else "s", Data.resumo_item(atual)],
		"%s%d minério\n%d moedas" % ["" if n_e <= 1 else "+%d ★ · " % n_e, min_t, moe_t], func():
			var fim: String = main.forjar_varias(item_id, vestido, qtd_toque())
			mensagem("Forjou: %s!" % Data.nome_item(fim) if fim != "" else "Precisa de %d minério de ferro e %d moedas de forja." % [custo[0], custo[1]],
				Color(1, 0.9, 0.4) if fim != "" else Color(1, 0.7, 0.4)), pode)


# ---------- vocação, tasks e wiki ----------

func _painel_vocacao() -> void:
	var p: Node = main.player
	titulo_npc.text = "Vocação  ·  agora: %s" % p.nome_vocacao()
	if voc_escolhendo == "":
		info_npc.text = "Escolha a classe. Depois escolha o modo: Single (muito dano em um alvo) ou Área (dano menor em todos em volta, para upar lurando). Dá para trocar quando quiser."
		for id in Data.ORDEM_VOCACOES:
			var v: Dictionary = Data.VOCACOES[id]
			var icone: String = {"guerreiro": "espada_ferro", "arqueiro": "arco_longo", "mago": "cajado_runico", "curandeiro": "cajado_druida"}[id]
			var id_v: String = id
			_linha(icone, "%s\n%s" % [v["nome"], v["resumo"]], "Escolher ›", func():
				voc_escolhendo = id_v)
		return
	var v: Dictionary = Data.VOCACOES[voc_escolhendo]
	info_npc.text = "%s: %s" % [v["nome"], v["resumo"]]
	for m in ["single", "area"]:
		var magias_m: Array = Data.MAGIAS_VOCACAO[voc_escolhendo][m]
		var nomes: Array = []
		for id_m in magias_m:
			nomes.append(Data.MAGIAS[id_m]["titulo"])
		var id_m2: String = m
		var id_v: String = voc_escolhendo
		_linha("", "%s %s\n%s\nMagias: %s" % [v["nome"], Data.MODOS[m]["nome"], Data.MODOS[m]["resumo"], ", ".join(nomes)], "Usar", func():
			p.trocar_vocacao(id_v, id_m2)
			main.vocacao_escolhida = true
			main.salvar()
			mensagem("Agora você é %s." % p.nome_vocacao(), Color(1, 0.85, 0.5))
			fechar_painel_npc())
	_linha("", "‹ Outras classes", "", func():
		voc_escolhendo = "")


func _painel_tasks() -> void:
	titulo_npc.text = "Tasks  ·  %d concluídas" % main.tasks_concluidas
	info_npc.text = "Toda caça conta, sem pegar com ninguém. Cada monstro começa em 25; ao completar você ganha XP (%d%% da XP do monstro por abate da task) e a meta sobe: 25, 50, 100, 250, 500, 1.000, 2.000, 5.000, 10.000... Nível da hunt: com 2.500 mortos o monstro sobe sozinho para o Médio e com 50.000 para o Difícil (monstro mais forte, mais monstros e mais XP)." % int(Data.PERCENTUAL_TASK * 100)
	var tipos: Array = main.tasks.keys()
	tipos.sort_custom(func(a, b): return int(Data.INIMIGOS[a]["xp"]) < int(Data.INIMIGOS[b]["xp"]))
	if tipos.is_empty():
		_secao("Mate qualquer monstro para começar.")
	for tipo_t in tipos:
		var t: Dictionary = main.tasks[tipo_t]
		var alvo := Data.etapa_task(int(t["etapa"]))
		var tipo_ir: String = tipo_t
		_linha_dupla("%s  %d/%d\nPrêmio: %s XP  ·  %s mortos" % [Data.INIMIGOS[tipo_t]["nome"], t["feitos"], alvo, _numero(Data.premio_task(tipo_t, int(t["etapa"]))), _numero(main.abates_total(tipo_t))],
			"Ir  ›" if main.spawn_mais_perto(tipo_t) != Vector2.INF else "", func():
				if main.spawn_mais_perto(tipo_ir) != Vector2.INF:
					_ir_caca(tipo_ir, false), func(): pass, tipo_t)


## Onde cada monstro nasce (nomes de região, a partir dos spawns).
func _regioes_do_monstro(tipo: String) -> Array:
	var regioes: Array = []
	for sp in main.spawns:
		if sp["tipo"] == tipo:
			var r: String = main.world.nome_regiao(sp["pos"])
			if not r in regioes:
				regioes.append(r)
	return regioes


func _quem_dropa(id: String) -> Array:
	var lista: Array = []
	for tipo in Data.INIMIGOS.keys():
		for linha in Data.INIMIGOS[tipo]["loot"]:
			if linha[0] == id:
				lista.append([tipo, "%s %s%%" % [Data.INIMIGOS[tipo]["nome"], _pct(float(linha[1]))]])
	return lista


## Linha com o texto (toque abre detalhes) e um botão à direita (ação principal).
func _linha_dupla(texto: String, acao: String, ao_acao: Callable, ao_texto: Callable, tipo_nivel := "") -> void:
	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override("separation", 6)
	var b_txt := Button.new()
	b_txt.text = texto
	b_txt.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b_txt.custom_minimum_size = Vector2(0, 60)
	b_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_txt.clip_text = true
	b_txt.add_theme_font_size_override("font_size", 17)
	b_txt.pressed.connect(func():
		if arrastou:
			return
		ao_texto.call()
		_atualizar_painel_npc())
	caixa.add_child(b_txt)
	var b_ir := Button.new()
	b_ir.text = acao
	b_ir.custom_minimum_size = Vector2(120, 60)
	b_ir.add_theme_font_size_override("font_size", 18)
	b_ir.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	b_ir.pressed.connect(func():
		if arrastou:
			return
		ao_acao.call()
		if painel_npc.visible:
			_atualizar_painel_npc())
	if tipo_nivel != "":
		caixa.add_child(_botao_nivel_hunt(tipo_nivel))
	caixa.add_child(b_ir)
	lista_npc.add_child(caixa)


## Nível da hunt (só informação): sobe sozinho com 2.500 e 50.000 abates.
func _botao_nivel_hunt(tipo: String) -> Button:
	var b := Button.new()
	var n: int = main.nivel_hunt_de(tipo)
	var cfg: Dictionary = Data.NIVEIS_HUNT[n]
	var prox := ""
	if n < Data.NIVEIS_HUNT.size() - 1:
		var falta: int = int(Data.NIVEIS_HUNT[n + 1]["abates"]) - main.abates_total(tipo)
		prox = "\n%s: faltam %s" % [Data.NIVEIS_HUNT[n + 1]["nome"], _numero(maxi(falta, 0))]
	else:
		prox = "\nXP ×%s" % str(cfg["xp"]).replace(".", ",")
	b.text = String(cfg["nome"]) + prox
	b.custom_minimum_size = Vector2(150, 60)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", cfg["cor"])
	b.add_theme_color_override("font_hover_color", cfg["cor"])
	b.add_theme_color_override("font_pressed_color", cfg["cor"])
	b.pressed.connect(func():
		if arrastou:
			return
		var c: Dictionary = Data.NIVEIS_HUNT[main.nivel_hunt_de(tipo)]
		var txt := "%s no %s (vida ×%s, dano ×%s, XP ×%s)." % [Data.INIMIGOS[tipo]["nome"], c["nome"], str(c["vida"]).replace(".", ","), str(c["dano"]).replace(".", ","), str(c["xp"]).replace(".", ",")]
		if main.nivel_hunt_de(tipo) < Data.NIVEIS_HUNT.size() - 1:
			txt += " Sobe sozinho com %s abates." % _numero(int(Data.NIVEIS_HUNT[main.nivel_hunt_de(tipo) + 1]["abates"]))
		mensagem(txt, c["cor"]))
	return b


## Nome do lugar da hunt para agrupar a lista (ilha, estado ou continente).
func _grupo_hunt(pos: Vector2) -> String:
	var w: Node = main.world
	if w.estado_em(pos) != "":
		return "Brasil · %s" % String(w.ESTADOS[w.estado_em(pos)]["nome"])
	if w.na_ilha3(pos):
		return "Ilha Gélida"
	if w.na_ilha(pos) or w.no_andar_cima(pos):
		return "Ilha Esquecida"
	return "Continente"


## Resultado de um "Ir": fecha o painel se deu certo, senão mostra o motivo.
func _resultado_ir(erro: String) -> void:
	if erro == "":
		fechar_painel_npc()
	else:
		mensagem(erro, Color(1, 0.8, 0.45))


func _ir_para_npc(tipo: String) -> void:
	_resultado_ir(main.ir_para_npc(tipo))


func _ir_caca(tipo: String, bot_junto: bool) -> void:
	_resultado_ir(main.ir_para_caca(tipo, bot_junto))


func _pct(chance: float) -> String:
	var v := chance * 100.0
	return str(int(round(v))) if v >= 1.0 else "%.1f" % v


func _painel_wiki() -> void:
	titulo_npc.text = "Wiki do Norte"
	if wiki_pagina != "":
		_linha("", "‹ Voltar", "", func():
			if wiki_detalhe != "":
				wiki_detalhe = ""
			else:
				wiki_pagina = "")
	match wiki_pagina:
		"":
			info_npc.text = "Tudo sobre o jogo. Toque num assunto."
			_linha("", "Caçar agora: escolha um monstro e toque em Ir", "Hunts  ›", func():
				wiki_pagina = "hunts")
			for par in [["hunts", "Hunts (ir direto para a caça)"], ["lugares", "Lugares e moradores (ir direto)"], ["classes", "Classes e modos"], ["monstros", "Monstros (XP, vida, onde, loot)"], ["itens", "Itens e sets"],
					["regioes", "Regiões e mapa"], ["sistemas", "Sistemas (tasks, skills, morte, pesca, construção)"], ["controles", "Controles"]]:
				var pg: String = par[0]
				_linha("", par[1], "›", func():
					wiki_pagina = pg)
		"classes":
			info_npc.text = "Todas as classes podem trocar de modo quando quiserem (4 botões de classe no topo da tela; ao tocar numa, ela veste o melhor set da mochila e aparecem Single e Área)."
			for id in Data.ORDEM_VOCACOES:
				var v: Dictionary = Data.VOCACOES[id]
				_secao(String(v["nome"]).to_upper())
				_linha("", "%s\nVida +%d e mana +%d por nível · redução de dano até %d%% · cura ×%.1f · dano ×%.2f\nArmas: %s" % [v["resumo"], v["vida_nivel"], v["mana_nivel"], int(float(v["reducao_max"]) * 100), v["cura"], v["dano"], ", ".join(v["armas"])], "", func(): pass)
				for m in ["single", "area"]:
					var nomes: Array = []
					for id_m in Data.MAGIAS_VOCACAO[id][m]:
						nomes.append("%s (%s)" % [Data.MAGIAS[id_m]["titulo"], Data.MAGIAS[id_m]["texto"]])
					_linha("", "%s: %s" % [Data.MODOS[m]["nome"], "; ".join(nomes)], "", func(): pass)
		"hunts":
			if wiki_detalhe != "":
				_wiki_monstro(wiki_detalhe)
				return
			info_npc.text = "Toque em Ir para ir direto à caça%s. Toque no nome para ver XP, loot e o botão Ir + bot." % ("" if main.premium else " (sem premium, marca a seta no caminho)")
			var por_lugar := {}
			var ordem: Array = []
			for sp in main.spawns:
				var tp_s: String = sp["tipo"]
				if not Data.INIMIGOS.has(tp_s) or sp.has("boss"):
					continue
				var lugar := _grupo_hunt(sp["pos"])
				if not por_lugar.has(lugar):
					por_lugar[lugar] = []
					ordem.append(lugar)
				if not tp_s in por_lugar[lugar]:
					por_lugar[lugar].append(tp_s)
			for lugar in ordem:
				_secao(String(lugar).to_upper())
				var tipos_l: Array = por_lugar[lugar]
				tipos_l.sort_custom(func(a, b): return int(Data.INIMIGOS[a]["xp"]) < int(Data.INIMIGOS[b]["xp"]))
				for tp in tipos_l:
					var tipo_h: String = tp
					var d_h: Dictionary = Data.INIMIGOS[tp]
					_linha_dupla("%s  ·  %s XP%s" % [d_h["nome"], _numero(int(round(float(d_h["xp"]) * float(main.mult_hunt(tipo_h)["xp"])))), "  ·  de longe" if d_h.get("distancia", false) else ""],
						"Ir  ›", func(): _ir_caca(tipo_h, false), func(): wiki_detalhe = tipo_h, tipo_h)
		"lugares":
			info_npc.text = "Toque para ir%s." % ("" if main.premium else " (sem premium, marca a seta no caminho)")
			_secao("MORADORES (o mais perto de você)")
			for par_n in [["treinador", "Treinador (skills por moedas)"], ["mercador", "Mercador (comprar e vender)"], ["ferreiro", "Ferreiro (forja e desmanche)"],
					["barqueiro", "Barqueiro (barco para as ilhas)"], ["pescador", "Pescador"]]:
				var tipo_n: String = par_n[0]
				_linha("", par_n[1], "Ir  ›", func(): _ir_para_npc(tipo_n))
			_secao("LUGARES")
			for d_t in main.DESTINOS_TELEPORTE:
				var id_t: String = d_t[0]
				_linha("", "%s\n%s" % [d_t[1], d_t[2]], "Ir  ›", func():
					_resultado_ir(main.ir_para(main.posicao_teleporte(id_t), String(d_t[1]).split(" (")[0])))
		"monstros":
			if wiki_detalhe != "":
				_wiki_monstro(wiki_detalhe)
				return
			info_npc.text = "Ordenados por XP. Toque para ver detalhes e loot."
			var tipos: Array = Data.INIMIGOS.keys()
			tipos.sort_custom(func(a, b): return int(Data.INIMIGOS[a]["xp"]) < int(Data.INIMIGOS[b]["xp"]))
			for tipo in tipos:
				var d: Dictionary = Data.INIMIGOS[tipo]
				if d.get("fora", false):
					continue
				var tp: String = tipo
				_linha("", "%s  ·  %d XP  ·  vida %d%s" % [d["nome"], d["xp"], d["vida"], ("  ·  BOSS nível %d" % d["nivel"]) if d.get("boss", false) else ""], "›", func():
					wiki_detalhe = tp)
		"itens":
			if wiki_detalhe != "":
				_wiki_item(wiki_detalhe)
				return
			info_npc.text = "Toque num item para ver quem dropa."
			for grupo in [["arma", "ARMAS"], ["elmo", "ELMOS"], ["armadura", "ARMADURAS"], ["calca", "CALÇAS"], ["botas", "BOTAS"],
					["escudo", "ESCUDOS"], ["capa", "CAPAS"], ["comida", "COMIDA"], ["pocao", "POÇÕES"], ["material", "MATERIAIS"], ["valor", "OBJETOS DE VALOR"], ["ferramenta", "FERRAMENTAS"]]:
				_secao(grupo[1])
				var ids_g: Array = Data.ITENS.keys().filter(func(x): return String(Data.ITENS[x]["tipo"]) == grupo[0] \
						and x != "punhos" and x != "moedas" and not Data.ITENS[x].get("guardado", false) and not Data.ITENS[x].get("forjado", false))
				ids_g.sort_custom(func(x, y): return Data.raridade(x) < Data.raridade(y))
				for id in ids_g:
					var it: String = id
					_linha(id, "%s\n%s" % [Data.nome_item(id), Data.resumo_item(id)], "%d $" % Data.preco(id), func():
						wiki_detalhe = it)
		"regioes":
			info_npc.text = "O mapa fica mais perigoso quanto mais longe e escuro."
			for linha in [
					["Vale e Vila Inicial", "Sul do continente. Monstros fracos (lobos, javalis, esqueletos). Mercador na vila."],
					["Norte Gelado", "Mais ao norte: neve, monstros médios. O Guardião das Cinzas guarda a passagem."],
					["Terras Sombrias", "Extremo norte, escuro (use a magia de luz). Monstros de 300 a 900 XP."],
					["Bosque Antigo e Vila do Bosque", "Leste do mapa. Árvores grandes, ents, ursos e aranhas."],
					["Costa e Porto", "Pescador, mercador e o Barqueiro (Ilha Esquecida por %d moedas, volta %d)." % [Data.PRECO_BARCO_IDA, Data.PRECO_BARCO_VOLTA]],
					["Ilha Esquecida — chão", "Hordas melee de 1800 a 3200 XP. Ao norte, infestações: o melhor lugar para o guerreiro em área."],
					["Ruínas Altas — andar de cima", "Monstros que atacam de longe, 3400 a 5000 XP. Bom para arqueiro e mago."],
					["Ilha Gélida (ilha 3)", "Barco por %d moedas. Planície de Neve no sul; Geleira das Hordas (oeste) para lurar, 5 a 10 mil XP; Bosque de Cristal (leste) e Trono do Inverno (norte), monstros de 12 a 20 mil XP para matar um por um. Só aqui cai item laranja." % Data.PRECO_BARCO_ILHA3],
					["Pernambuco (Brasil)", "Barco por %d moedas. Mangue. Cada parte tem um monstro só, com o chão do bioma dele (a Lagoa dos Jacarés é a mais verde). Hordas para lurar, de leste a oeste: Mangue do Capibaribe (caranguejo-uçá, 9 mil XP), Lamaçal do Beberibe (guaiamum, 11 mil), Lagoa dos Jacarés (13 mil) e Manguetown (homem-caranguejo, 15 mil). Mangue Profundo (oeste), um por um: Mata da Perna Cabeluda (25 mil) e Toca do Caranguejo-rei (35 mil). O Brasil vai ganhando estado por estado até ficar com o formato do país." % Data.PRECO_BARCO_PE],
					["Bahia (Brasil)", "Barco até Salvador por %d moedas, ou a pé pela divisa com Pernambuco (Juazeiro). Acampamentos em Salvador, Juazeiro e Barreiras. Hordas para lurar: Raso da Catarina (bode-do-sertão, 17 mil XP), Terra do Cangaço (cangaceiro assombrado, 19,5 mil), Chapadões do Oeste (lobo-guará, 22 mil) e Barrancas do São Francisco (carranca viva, 25 mil). Monstros de longe, um por um: Chapada Diamantina (garimpeiro maldito, 40 mil), Mata Atlântica (Curupira, 50 mil) e Costa do Descobrimento (Caipora, 60 mil)." % Data.PRECO_BARCO_BA],
					["Minas Gerais (Brasil) · nível 500", "Barco + carroça até Belo Horizonte por %d moedas, ou a pé pela divisa no sul da Bahia. Acampamentos em Belo Horizonte, Montes Claros e Uberlândia. Hordas para lurar: Triângulo Mineiro (tatu-de-ferro, 30 mil XP), Zona da Mata (onça-pintada, 34 mil), Quadrilátero Ferrífero (minerador assombrado, 38 mil) e Sul de Minas (mula sem cabeça, 42 mil). Monstros de longe, um por um: Serra do Espinhaço (Saci, 80 mil), Grande Sertão: Veredas (alma penada, 95 mil) e Vale do Jequitinhonha (Pisadeira, 110 mil)." % Data.PRECO_BARCO_MG],
					["Mapa", "Toque no minimapa para abrir. Arraste, use pinça ou +/− para zoom, toque num ícone para ver o nome e no chão para marcar um destino (aparece uma seta na tela)."]]:
				_linha("", "%s\n%s" % linha, "", func(): pass)
		"sistemas":
			info_npc.text = ""
			for linha in [
					["Tasks", "Automáticas e infinitas. Cada monstro: 25, 50, 100, 250, 500, 1.000, 2.000, 5.000, 10.000... Prêmio: %d%% da XP do monstro por abate da meta." % int(Data.PERCENTUAL_TASK * 100)],
					["Skills", "Espada, machado, clava, distância, magia, escudo e pesca sobem com o uso. Cada nível dá +3%."],
					["Treinador", "Em todas as vilas e acampamentos. Troque moedas por skill: marque 1 skill (tudo vai para ela) ou várias (as moedas são divididas). %d moedas por tentativa; skill alta custa mais." % int(Data.PRECO_TENTATIVA)],
					["Quantidade", "Loja, ferreiro e troca dourada têm 1 · 5 · 10 · 25 · 50 · 100 · Máx no alto do painel: vale para comprar, vender, desmanchar, forjar estrelas e trocar."],
					["Crítico, roubo e esquiva", "Só no set dourado, por enquanto. Crítico: chance de dano ×%.1f (número laranja com !). Roubo de vida/mana: parte do dano volta. Roubo de fôlego: um pouco de fôlego por acerto. Esquiva: chance de não levar o golpe. Guerreiro rouba vida e fôlego, arqueiro tem crítico e esquiva, mago rouba mana." % Data.DANO_CRITICO],
					["Wiki com Ir", "Na página Hunts, toque em Ir e o boneco vai direto para a caça (premium; sem premium marca a seta). No monstro tem Ir + bot. Lugares leva ao treinador, mercador, ferreiro e barqueiro mais perto."],
					["Morte", "Perde 10% da XP, a mochila, chance de perder cada item equipado e um pouco das skills. Renasce na última fogueira."],
					["Fogueiras", "Acenda e descanse: recupera e salva o ponto de renascer."],
					["Fome e sede", "Coma e beba (água ou poções). A sede cresce com o nível."],
					["Pesca", "Com vara de pesca, perto da água. Peixes melhores com skill de pesca alta."],
					["Raridade", "A cor do item mostra a força: branco < verde < azul < roxo. No continente caem até azul; na Ilha Esquecida, verde, azul e roxo. Laranja virá na ilha 3."],
					["Sets", "12 sets, 3 por cor (guerreiro, arqueiro, mago/curandeiro). Branco: ferro, couro, aprendiz. Verde: bárbaro, caçador, mago. Azul: sombrio, escamas, druida. Roxo: dracônico, vento, arcano."],
					["Item melhor", "Quando você pega um item melhor que o equipado, aparece um aviso no alto da tela: toque nele para equipar."],
					["Modo área", "Ao escolher Área, o personagem troca 1 ou 2 peças pelas que dão mais vida, para aguentar mais monstros."],
					["Teleporte premium", "Botão ILHA 2 (só premium): leva de graça para a Ilha Esquecida; na ilha vira PORTO. Não funciona em combate."],
					["Forja", "Todo monstro pode deixar minério de ferro. No ferreiro (Vila Inicial, Vila do Bosque e acampamento da ilha), desmanche equipamento para ganhar moedas de forja e forje estrelas: +10% por estrela. Branco até 1, verde 2, azul 3, roxo 4. Nunca falha."],
					["Bênção", "Protege a mochila e o equipamento na próxima morte. Até o nível %d é grátis e volta sozinha." % Data.BENCAO_GRATIS_ATE],
					["Construção", "Corte árvores com machado, junte madeira e construa casas, cercas e fogueiras."],
					["Bot (AUTO)", "Caça sozinho por perto, se cura e bebe poção. Pega o loot de perto. O guerreiro usa a arma da skill mais alta e não rola."],
					["Caça minimizada", "Com o bot ligado pode minimizar ou fechar: ele continua upando até 12 h com o ritmo medido do lugar (ou estimado, se acabou de ligar). Sem poção segue a 50%. A tela não apaga com o bot ligado."],
					["Premium", "Libera vender tudo direto da mochila."]]:
				_linha("", "%s\n%s" % linha, "", func(): pass)
		"controles":
			info_npc.text = ""
			for linha in [["Joystick", "Mover (lado esquerdo da tela)."], ["ATACAR", "Ataque básico da vocação: single acerta um alvo, área acerta todos em volta."],
					["Magias", "Dois botões acima do ataque: ataque e cura da vocação."], ["ROLAR", "Esquiva com invencibilidade curta (gasta stamina)."],
					["USAR", "Fala com moradores, acende fogueiras, corta árvores, pesca, sobe escadas."],
					["Vocação", "4 botões no topo: toque na classe (veste o melhor set da mochila) e depois em Single ou Área."], ["Microfone", "Notas do desenvolvedor."]]:
				_linha("", "%s\n%s" % linha, "", func(): pass)


func _wiki_monstro(tipo: String) -> void:
	var d: Dictionary = Data.INIMIGOS[tipo]
	var regioes := _regioes_do_monstro(tipo)
	var task: Dictionary = main.tasks.get(tipo, {"etapa": 0, "feitos": 0})
	info_npc.text = "%s\nXP %d · vida %d · dano %d · velocidade %d%s\nOnde: %s\nTask: %d/%d" % [d["nome"], d["xp"], d["vida"], d["dano"], int(preload("res://scripts/enemy.gd").vel_de(d)),
		(" · ataca de longe" if d.get("distancia", false) else ""), ", ".join(regioes) if not regioes.is_empty() else "chefe / evento",
		task["feitos"], Data.etapa_task(int(task["etapa"]))]
	if main.spawn_mais_perto(tipo) != Vector2.INF:
		var tp: String = tipo
		_linha("", "Ir para a hunt de %s\n%s" % [d["nome"], "teleporta para perto (premium)" if main.premium else "marca a seta no caminho"], "Ir  ›", func(): _ir_caca(tp, false))
		_linha("", "Ir e ligar o bot\n(caça sozinho com as suas opções do bot)", "Ir + bot  ›", func(): _ir_caca(tp, true))
	_secao("LOOT")
	for linha in d["loot"]:
		var qtd := str(linha[2]) if int(linha[2]) == int(linha[3]) else "%d-%d" % [linha[2], linha[3]]
		_linha(linha[0], "%s ×%s" % [Data.nome_item(linha[0]), qtd], "%s%%" % _pct(float(linha[1])), func(): pass)


func _wiki_item(id: String) -> void:
	var quem := _quem_dropa(id)
	var rar := (" · " + Data.nome_raridade(id)) if Data.equipavel(id) else ""
	info_npc.text = "%s%s\n%s\n%s" % [Data.nome_item(id), rar, Data.resumo_item(id), ("Vende por %d moedas." % Data.preco(id)) if Data.pode_vender(id) else "O mercador não compra."]
	_secao("QUEM DROPA (toque para ver e ir)")
	if quem.is_empty():
		var vende := ""
		for loja in Data.LOJA.keys():
			if id in Data.LOJA[loja]:
				vende = loja
		if vende != "":
			var tipo_l: String = vende
			_linha("", "Vende no %s" % ("mercador" if vende == "mercador" else "pescador"), "Ir  ›", func(): _ir_para_npc(tipo_l))
		else:
			_secao("Ninguém: faça ou troque no ferreiro.")
	for q in quem:
		var tipo_q: String = q[0]
		_linha("", q[1], "›", func():
			wiki_pagina = "monstros"
			wiki_detalhe = tipo_q)


func fechar_painel_npc() -> void:
	painel_npc.visible = false
	get_tree().paused = false
	npc_aberto = null


func abrir_npc(npc: Node) -> void:
	npc_aberto = npc
	var modo := "loja"
	if npc.tipo == "barqueiro":
		modo = "barco"
	elif npc.tipo == "ferreiro":
		modo = "forja"
	elif npc.tipo == "treinador":
		modo = "treino"
	_abrir_painel(modo)


func abrir_construir() -> void:
	npc_aberto = null
	_abrir_painel("construir")


## Quantidade de cada toque em compras, vendas, forja, desmanche e treino. 0 = "Máx" (tudo o que der).
const OPCOES_QTD := [1, 5, 10, 25, 50, 100, 0]
const QTD_MAX := 1000000
var qtd_compra := 1


## Quantidade de verdade de um toque (Máx vira um número grande; quem usa corta no que der).
func qtd_toque() -> int:
	return QTD_MAX if qtd_compra == 0 else qtd_compra


func _texto_qtd() -> String:
	return "Máx" if qtd_compra == 0 else str(qtd_compra)


## Linha de botões 1 · 5 · 10 · 25 · 50 · 100 · Máx (a escolhida fica marcada). Vale para todos os painéis.
func _seletor_qtd(titulo: String = "QUANTIDADE POR TOQUE") -> void:
	_secao(titulo)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 5)
	for q in OPCOES_QTD:
		var valor: int = q
		var b := Button.new()
		b.text = "Máx" if valor == 0 else str(valor)
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 17)
		var marcado := valor == qtd_compra
		var cor := Color(1, 0.85, 0.35) if marcado else Color(0.75, 0.75, 0.8)
		b.add_theme_color_override("font_color", cor)
		b.add_theme_color_override("font_hover_color", cor)
		if marcado:
			b.text = "▶" + b.text
		b.pressed.connect(func():
			if arrastou:
				return
			qtd_compra = valor
			_atualizar_painel_npc())
		linha.add_child(b)
	lista_npc.add_child(linha)


func _moedas() -> int:
	return int(main.player.mochila.get("moedas", 0))


## Uma linha com ícone, texto e um botão de ação.
func _linha(id_icone: String, texto: String, acao: String, ao_tocar: Callable, habilitado: bool = true) -> void:
	var botao := Button.new()
	# altura cresce com o texto (linhas longas quebram)
	var linhas_txt := 0
	var largura_txt := maxi(30, int((painel_npc.size.x - 260.0) / 9.0))
	for parte in texto.split("\n"):
		linhas_txt += maxi(1, int(ceil(float(parte.length()) / largura_txt)))
	botao.custom_minimum_size = Vector2(0, maxf(60.0, 23.0 * linhas_txt + 14.0))
	botao.disabled = not habilitado
	var caixa := HBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.offset_left = 6
	caixa.offset_right = -10
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_theme_constant_override("separation", 10)
	botao.add_child(caixa)
	if id_icone != "":
		var icone := IconItem.new()
		icone.id = id_icone
		icone.custom_minimum_size = Vector2(52, 52)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		caixa.add_child(icone)
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", 17)
	caixa.add_child(rotulo)
	var rotulo_acao := Label.new()
	rotulo_acao.text = acao
	rotulo_acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo_acao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo_acao.add_theme_font_size_override("font_size", 17)
	rotulo_acao.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	caixa.add_child(rotulo_acao)
	botao.pressed.connect(func():
		if arrastou:
			return
		ao_tocar.call()
		_atualizar_painel_npc())
	lista_npc.add_child(botao)


## Uma linha por cor (branco a roxo) com a regra do "vender tudo"; tocar troca a regra.
func _linhas_regras_venda() -> void:
	_secao("VENDER TUDO: O QUE VENDE")
	_linha("", "Todas as cores: só repetidos", "Aplicar  ›", func():
		main.regra_venda_todas("repetidos"))
	for r in 4:
		var rar: int = r
		var cor: Dictionary = Data.RARIDADES[r]
		var regra: String = main.venda_regras[r]
		_linha("", "Equipamentos %s (%s)" % [_nome_cor(r), cor["nome"]], Data.NOME_REGRA_VENDA[regra] + "  ›", func():
			main.trocar_regra_venda(rar))


func _nome_cor(r: int) -> String:
	return ["brancos", "verdes", "azuis", "roxos", "laranjas"][r]


func abrir_venda() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("venda")


func abrir_habilidades() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("habilidades")


func abrir_bot() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("bot")


## Texto simples dentro do painel (sem botão).
func _texto_painel(texto: String, tamanho: int = 17, cor: Color = Color(0.9, 0.9, 0.9)) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	lista_npc.add_child(rotulo)


## Treinador: troca moedas por progresso de skill. Uma skill anda inteira; com várias, as moedas são divididas.
var treino_escolhidas: Array = []
var treino_pacote := 10000


func _painel_treino() -> void:
	var p: Node = main.player
	if treino_escolhidas.is_empty():
		var melhor := "espada"
		for sk in ["espada", "machado", "clava", "distancia", "magia"]:
			if int(p.skills[sk]) > int(p.skills[melhor]):
				melhor = sk
		treino_escolhidas = [melhor]
	titulo_npc.text = "Treinador  ·  %s moedas" % _numero(_moedas())
	info_npc.text = "Toque nas skills para marcar. Com 1 skill marcada, todo o treino vai para ela; com várias, as moedas são divididas igualmente e cada uma sobe menos. Quanto mais alta a skill, mais caro o nível."
	_secao("SKILLS (toque para marcar)")
	for sk in Data.SKILLS:
		var skill: String = sk
		var marcada: bool = sk in treino_escolhidas
		var pct := int(100.0 * float(p.tentativas[sk]) / Data.tentativas_skill(sk, int(p.skills[sk])))
		_linha("", "%s %s  %d   (%d%%)\nPróximo nível: %s moedas" % ["☑" if marcada else "☐", Data.NOME_SKILL[sk], p.skills[sk], pct, _numero(main.custo_nivel_skill(sk))],
			"Marcada" if marcada else "Marcar", func():
				if skill in treino_escolhidas:
					treino_escolhidas.erase(skill)
				else:
					treino_escolhidas.append(skill))
	_secao("QUANTO INVESTIR")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 5)
	for q in Data.PACOTES_TREINO:
		var valor: int = q
		var b := Button.new()
		b.text = ("Tudo" if valor == 0 else ("%d mil" % (valor / 1000) if valor < 1000000 else "%d mi" % (valor / 1000000)))
		if valor == treino_pacote:
			b.text = "▶" + b.text
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		var cor := Color(1, 0.85, 0.35) if valor == treino_pacote else Color(0.75, 0.75, 0.8)
		b.add_theme_color_override("font_color", cor)
		b.add_theme_color_override("font_hover_color", cor)
		b.pressed.connect(func():
			if arrastou:
				return
			treino_pacote = valor
			_atualizar_painel_npc())
		linha.add_child(b)
	lista_npc.add_child(linha)
	var gasto := _moedas() if treino_pacote == 0 else mini(treino_pacote, _moedas())
	var n := treino_escolhidas.size()
	var previa: Array = []
	for sk in treino_escolhidas:
		previa.append("%s +%s" % [Data.NOME_SKILL[sk], _previa_treino(sk, float(gasto) / maxi(n, 1))])
	_linha("moedas", "TREINAR: %s moedas%s\n%s" % [_numero(gasto), (" (÷%d)" % n) if n > 1 else "", ", ".join(previa) if n > 0 else "marque uma skill"],
		"Treinar", func():
			var r: Dictionary = main.treinar_com_moedas(treino_escolhidas, QTD_MAX * 1000 if treino_pacote == 0 else treino_pacote)
			if r.has("erro"):
				mensagem(r["erro"], Color(1, 0.7, 0.4))
				return
			var partes: Array = []
			for sk in treino_escolhidas:
				partes.append("%s %d%s" % [Data.NOME_SKILL[sk], main.player.skills[sk], (" (+%d)" % r[sk]) if int(r.get(sk, 0)) > 0 else ""])
			mensagem("Treinou por %s moedas: %s." % [_numero(int(r["gasto"])), ", ".join(partes)], Color(0.6, 0.9, 1.0)), gasto >= maxi(n, 1) and n > 0)
	if n == 1:
		var sk1: String = treino_escolhidas[0]
		var custo1: int = main.custo_nivel_skill(sk1)
		_linha("", "Subir %s para %d (exato)" % [Data.NOME_SKILL[sk1], int(p.skills[sk1]) + 1], "%s moedas" % _numero(custo1), func():
			var r: Dictionary = main.treinar_com_moedas([sk1], custo1)
			mensagem(r["erro"] if r.has("erro") else "%s subiu para %d!" % [Data.NOME_SKILL[sk1], main.player.skills[sk1]], Color(0.6, 0.9, 1.0)), _moedas() >= custo1)


## Quanto a skill anda com `moedas`: "2 níveis e 30%" ou "45%".
func _previa_treino(sk: String, moedas: float) -> String:
	var p: Node = main.player
	var nivel: int = p.skills[sk]
	var tent: float = float(p.tentativas[sk]) + moedas / Data.preco_tentativa(sk)
	var subiu := 0
	while tent >= Data.tentativas_skill(sk, nivel) and subiu < 999:
		tent -= Data.tentativas_skill(sk, nivel)
		nivel += 1
		subiu += 1
	var pct := int(100.0 * tent / Data.tentativas_skill(sk, nivel))
	if subiu == 0:
		return "%d%%" % int(100.0 * moedas / Data.preco_tentativa(sk) / Data.tentativas_skill(sk, nivel))
	return "%d níve%s (vai a %d, %d%%)" % [subiu, "l" if subiu == 1 else "is", nivel, pct]


func _painel_habilidades() -> void:
	var p: Node = main.player
	titulo_npc.text = "Habilidades  ·  nível %d" % p.nivel
	info_npc.text = "%s. As skills sobem com o uso da arma; a vocação muda as magias." % p.nome_vocacao()
	_secao("ATRIBUTOS")
	_texto_painel("Vida %d    Mana %d\nAtaque %d    Defesa %d    Redução %d%%\nMagia %d    Velocidade +%d%%\nRegeneração %.1f/s    Mana %.1f/s" % [
		p.vida_max(), p.mana_max(), p.rolar_dano_medio(), p.defesa(), int(round(p.reducao_nivel() * 100)), p.poder_magico(),
		int(round(p.bonus_velocidade() * 100)), p._soma("regen") + float(p.voc()["regen_nivel"]) * p.nivel, p._soma("regen_mana")], 19)
	var esp: Array = []
	for par in Data.ATRIBUTOS_ESPECIAIS:
		var v: float = p._soma(par[0])
		if par[0] == "critico":
			v = p.chance_critico()
		elif par[0] == "esquiva":
			v = p.chance_esquiva()
		if v > 0.0:
			esp.append("%s %s%%" % [String(par[1]).capitalize(), str(snappedf(v * 100.0, 0.1)).trim_suffix(".0")])
	if not esp.is_empty():
		_texto_painel("  ·  ".join(esp), 17, Color(1, 0.85, 0.35))
	_secao("SKILLS")
	var linhas: Array = []
	for sk in Data.SKILLS:
		var nivel_sk: int = p.skills[sk]
		var pct := int(100.0 * float(p.tentativas[sk]) / Data.tentativas_skill(sk, nivel_sk))
		linhas.append("%s  %d   (%d%% para o próximo)" % [Data.NOME_SKILL[sk], nivel_sk, pct])
	_texto_painel("\n".join(linhas), 19, Color(0.65, 0.88, 1.0))
	_secao("VOCAÇÃO, TASKS E AJUSTES")
	_linha("", "Vocação: %s" % p.nome_vocacao(), "Trocar  ›", abrir_vocacao)
	_linha("", "Tasks de caça", "Ver  ›", abrir_tasks)
	_linha("", "Treinador: troque moedas por skill\n(fica em todas as vilas e acampamentos)", "Ir  ›", func():
		_ir_para_npc("treinador"))
	_linha("", "Câmera: %s" % ("inclinada" if main.camera_inclinada else "de cima"), "Trocar  ›", main.alternar_camera)
	_linha("", "Gráficos: %s" % ("rápido" if main.graficos_rapidos else "nítido"), "Trocar  ›", main.alternar_graficos)


func _painel_bot() -> void:
	var b: Node = main.bot
	var p: Node = main.player
	titulo_npc.text = "Bot (caça automática)"
	info_npc.text = "O botão AUTO da tela liga e desliga. O bot caça dentro do círculo em volta de onde foi ligado."
	_linha("", "Caça automática: %s" % ("LIGADA" if b.ativo else "desligada"), "Desligar" if b.ativo else "Ligar aqui", b.alternar)
	_secao("ONDE CAÇA")
	_linha("", "Tamanho do círculo de caça: %d m\n(menor = fica mais parado no lugar)" % int(b.raio_area / 10.0), "Trocar  ›", func():
		b.proxima_area()
		main.salvar())
	var reg: String = b.regiao if b.ativo and b.regiao != "" else main.world.nome_regiao(p.global_position)
	_linha("", "Ficar no mesmo bioma: %s\n(só caça em %s)" % ["SIM" if b.mesmo_bioma else "não", reg], "Trocar  ›", func():
		b.mesmo_bioma = not b.mesmo_bioma
		main.salvar())
	_secao("COMO CAÇA")
	_linha("", "Lurar (limite): %s" % ("não (mata um por um)" if b.lurar <= 1 else "junta até %d monstros" % b.lurar), "Trocar  ›", func():
		b.proximo_lurar()
		main.salvar())
	if b.lurar > 1:
		var txt_bater := "só quando juntar os %d" % b.lurar if b.limite_bater() >= b.lurar else "com %d no grupo" % b.limite_bater()
		var obs := "\n(arqueiro e mago continuam puxando até %d enquanto batem)" % b.lurar if b.limite_bater() < b.lurar else ""
		_linha("", "Começa a bater: %s%s" % [txt_bater, obs], "Trocar  ›", func():
			b.proximo_bater()
			main.salvar())
		var txt_voltar := "só quando o grupo morrer" if b.limite_voltar() == 0 else "quando sobrarem %d (puxa mais levando eles junto)" % b.limite_voltar()
		_linha("", "Volta a lurar: %s" % txt_voltar, "Trocar  ›", func():
			b.proximo_voltar()
			main.salvar())
	_linha("carne", "Comer sozinho: %s\n(come abaixo de 60 de fome ou com sede; avisa quando a comida acaba)" % ("SIM" if p.auto_comer else "não"), "Trocar  ›", func():
		p.auto_comer = not p.auto_comer
		main.salvar())
	_linha("pocao_mana", "Auto poção de mana: %s\n(bebe sozinho abaixo de 50%% de mana)" % ("SIM" if p.auto_mana else "não"), "Trocar  ›", _alternar_auto_mana)
	_secao("LOOT AUTOMÁTICO (PREMIUM)")
	if not main.premium:
		_linha("", "Só para premium: o loot vai direto para a mochila, sem voltar para pegar.", "", func(): pass, false)
	else:
		_linha("moedas", "Loot direto na mochila: %s\n(o que o monstro deixa entra na hora, sem saco no chão)" % ("SIM" if main.auto_loot else "não"), "Trocar  ›", func():
			main.auto_loot = not main.auto_loot
			main.salvar())
	_secao("COMPRA AUTOMÁTICA (PREMIUM)")
	if not main.premium:
		_linha("", "Só para premium: quando a poção ou a carne acaba, compra sozinho.", "", func(): pass, false)
	else:
		for id_a in main.auto_compra.keys():
			var id_c: String = id_a
			var alvo_a := int(main.auto_compra[id_c])
			_linha(id_c, "%s: %s" % [Data.nome_item(id_c), "não compra" if alvo_a <= 0 else "quando acabar, compra até %d (%d moedas cada)" % [alvo_a, Data.preco_compra(id_c)]], "Trocar  ›", func():
				main.proxima_auto_compra(id_c))
	_linha("", "Travar a tela (para o bolso)\nTela preta, o bot continua caçando. Destrava com 4 toques ou arrastando o cadeado.", "Travar  ›", func():
		fechar_painel_npc()
		tela_travada.travar())
	_secao("COM O JOGO MINIMIZADO")
	var cf: Node = main.caca_fora
	var txt_fora := ""
	if not b.ativo:
		txt_fora = "Ligue o bot e pode minimizar ou fechar o jogo: ele continua upando (até %d h). A tela fica sempre acesa com o bot ligado." % int(cf.LIMITE_HORAS)
	elif not cf.pronto():
		txt_fora = "Sem monstros perto do bot: minimizado não rende. Ligue o bot numa hunt."
	else:
		var origem := "estimado (ainda medindo, %d s)" % int(cf.t_caca) if cf.estimado else "medido"
		txt_fora = "Pronto: pode minimizar ou fechar.\nRitmo %s: %s XP/h. Poções e comida saem da mochila; se acabarem, segue caçando a %d%%." % [origem, _numero(cf.xp_por_hora()), int(cf.RITMO_SEM_POCAO * 100)]
	_linha("", txt_fora, "", func(): pass, false)


func abrir_painel_casa() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("casa")


## Casa de caça: recorde da hunt e quanto já rendeu.
func _painel_casa() -> void:
	var cf: Node = main.caca_fora
	titulo_npc.text = "Casa de caça"
	if not cf.tem_casa():
		info_npc.text = "Você ainda não tem casa de caça. Construa uma no meio da hunt (400 madeira)."
		return
	var c: Dictionary = cf.casa
	info_npc.text = "Cace com o bot aqui perto: a média de 10 minutos vira o recorde da casa e ela sobe sozinha quando você bate um valor maior. Com o jogo fechado (ou minimizado sem o bot), a casa rende esse ritmo: XP, loot e moedas, gastando poção e comida (sem elas rende a %d%%). Máximo de %d h por vez. Com o bot ligado vale o maior dos dois, nunca os dois juntos." % [int(cf.RITMO_SEM_POCAO * 100), int(cf.LIMITE_CASA_HORAS)]
	_linha("", "Hunt: %s" % String(c.get("regiao", "")), "", func(): pass, false)
	if not cf.casa_pronta():
		_linha("", "Sem recorde ainda.\nLigue o bot nesta hunt e deixe caçar 10 minutos.", "", func(): pass, false)
	else:
		var tx: Dictionary = c["taxas"]
		_linha("", "Recorde: %s XP/h\n%s moedas/h" % [_numero(int(c["xp_h"])), _numero(cf.moedas_hora_de(tx))], "", func(): pass, false)
		var gastos: Dictionary = tx.get("gastos", {})
		for id in gastos.keys():
			if Data.ITENS.has(id):
				_linha(id, "Gasta %d %s por hora" % [int(round(float(gastos[id]) * 3600.0)), Data.nome_item(id)], "", func(): pass, false)
	_linha("moedas", "Já rendeu: %s XP · %s moedas" % [_numero(int(c.get("rendeu_xp", 0))), _numero(int(c.get("rendeu_moedas", 0)))], "", func(): pass, false)
	if cf.na_hunt_da_casa() and main.bot.ativo:
		var medido: float = cf.t_caca
		_linha("", "Medindo agora: %s XP/h%s" % [_numero(cf.xp_por_hora()), "" if medido >= cf.JANELA_RECORDE_CASA else " (recorde vale com 10 min; faltam %s)" % cf.tempo_texto(cf.JANELA_RECORDE_CASA - medido)], "", func(): pass, false)


func abrir_caca_fora() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("fora")


## Resumo do que o bot fez enquanto o jogo estava minimizado ou fechado.
func _painel_caca_fora() -> void:
	var r: Dictionary = main.caca_fora.ultimo_resumo
	var CF = main.caca_fora
	titulo_npc.text = "Enquanto você estava fora"
	var info := "O bot caçou por %s%s." % [CF.tempo_texto(float(r.get("segundos", 0.0))), " (ritmo estimado: deixe caçar uns minutos com o jogo aberto para medir)" if r.get("estimado", false) else ""]
	if r.get("casa", false):
		info = "Sua casa de caça em %s rendeu %s." % [String(CF.casa.get("regiao", "")), CF.tempo_texto(float(r.get("segundos", 0.0)))]
	var motivo := String(r.get("motivo", ""))
	if motivo != "":
		info += " Parou: %s (ficou fora %s)." % [motivo, CF.tempo_texto(float(r.get("fora", 0.0)))]
	info_npc.text = info
	var nivel_a := int(r.get("nivel_antes", 0))
	var nivel_d := int(r.get("nivel", 0))
	var txt_nivel := "Nível %d" % nivel_d if nivel_a == nivel_d else "Nível %d → %d" % [nivel_a, nivel_d]
	_linha("", "%s\n+%s XP · %d monstros" % [txt_nivel, _numero(int(r.get("xp", 0))), int(r.get("mortos", 0))], "", func(): pass, false)
	var sks: Dictionary = r.get("skills", {})
	if not sks.is_empty():
		var partes: Array = []
		for sk in sks.keys():
			partes.append("%s %d (+%d)" % [Data.NOME_SKILL[sk], main.player.skills[sk], sks[sk]])
		_linha("", "Skills: " + ", ".join(partes), "", func(): pass, false)
	var itens: Dictionary = r.get("itens", {})
	if not itens.is_empty():
		_secao("LOOT")
		var ids: Array = itens.keys()
		ids.sort_custom(func(a, b): return Data.raridade(a) > Data.raridade(b) or (Data.raridade(a) == Data.raridade(b) and a < b))
		for id in ids:
			_linha(id, "+%d %s" % [itens[id], Data.nome_item(id)], "", func(): pass, false)
	var comprados: Dictionary = r.get("comprados", {})
	if not comprados.is_empty():
		_secao("COMPROU (PREMIUM)")
		for id in comprados.keys():
			if Data.ITENS.has(id):
				_linha(id, "+%d %s" % [comprados[id], Data.nome_item(id)], "", func(): pass, false)
	var usados: Dictionary = r.get("usados", {})
	if not usados.is_empty():
		_secao("GASTOU")
		for id in usados.keys():
			_linha(id, "-%d %s (sobrou %d)" % [usados[id], Data.nome_item(id), int(main.player.mochila.get(id, 0))], "", func(): pass, false)


static func _numero(n: int) -> String:
	# 1234567 -> "1.234.567"
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


func abrir_bencao() -> void:
	npc_aberto = null
	if painel_mochila.visible:
		alternar_mochila()
	_abrir_painel("bencao")


func _secao(texto: String) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", 18)
	rotulo.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
	lista_npc.add_child(rotulo)


func _atualizar_painel_npc() -> void:
	if not painel_npc.visible:
		return
	for filho in lista_npc.get_children():
		filho.queue_free()
	var p: Node = main.player
	match modo_painel:
		"loja":
			var tipo: String = npc_aberto.tipo if npc_aberto else "mercador"
			titulo_npc.text = "%s  ·  %d moedas" % [npc_aberto.nome() if npc_aberto else "Loja", _moedas()]
			var previa: int = main.valor_venda()
			info_npc.text = "Escolha a quantidade e toque num item para comprar ou vender. \"Vender tudo\" segue suas regras por cor (abaixo); comida, poções, ferramentas e madeira ficam."
			_linha("moedas", "Vender tudo", "+%d" % previa, func():
				var ganho: int = main.vender_loot()
				mensagem("Você vendeu o loot por %d moedas." % ganho, Color(1, 0.85, 0.4)), previa > 0)
			_seletor_qtd()
			_secao("COMPRAR")
			for id in Data.LOJA.get(tipo, []):
				var preco := Data.preco_compra(id)
				var item_id: String = id
				var n_c := mini(qtd_toque(), maxi(1, _moedas() / maxi(preco, 1))) if qtd_compra == 0 else qtd_compra
				var acao_c := "%d moedas" % preco if n_c == 1 else "%dx · %d moedas" % [n_c, preco * n_c]
				_linha(id, Data.nome_item(id) + ("\n" + Data.resumo_item(id) if Data.resumo_item(id) != "" else ""), acao_c, func():
					var erro: String = main.comprar(item_id, qtd_toque())
					if erro == "" and qtd_compra != 0 and main.comprados < qtd_compra:
						mensagem("Comprou %dx %s (as moedas só deram para isso)." % [main.comprados, Data.nome_item(item_id)], Color(1, 0.8, 0.4))
					else:
						mensagem(erro if erro != "" else "Comprou %dx %s." % [main.comprados, Data.nome_item(item_id)]), _moedas() >= preco)
			_linhas_regras_venda()
			_secao("VENDER")
			var ids: Array = p.mochila.keys()
			ids.sort()
			for id in ids:
				if not Data.pode_vender(id):
					continue
				var item_id: String = id
				var n_v := mini(qtd_toque(), int(p.mochila[id]))
				_linha(id, "%dx %s\n%d cada" % [p.mochila[id], Data.nome_item(id), Data.preco(id)], "Vender %d\n+%d" % [n_v, Data.preco(id) * n_v], func():
					var antes := int(main.player.mochila.get(item_id, 0))
					var ganho: int = main.vender(item_id, qtd_toque())
					if ganho > 0:
						mensagem("Vendeu %dx %s: +%d moedas." % [antes - int(main.player.mochila.get(item_id, 0)), Data.nome_item(item_id), ganho], Color(1, 0.85, 0.4)))
		"venda":
			titulo_npc.text = "O que vender  ·  %d moedas" % _moedas()
			info_npc.text = "Toque numa cor para trocar: vende todos → só repetidos (fica 1, contando o que está vestido) → não vende. Materiais sempre são vendidos."
			var previa_v: int = main.valor_venda()
			_linha("moedas", "Vender agora", "+%d" % previa_v, _vender_tudo_mochila, previa_v > 0)
			_linhas_regras_venda()
		"bencao":
			var preco_b := Data.preco_bencao(p.nivel)
			titulo_npc.text = "Bênção  ·  %d moedas" % _moedas()
			info_npc.text = "Com a bênção, na próxima morte você NÃO perde a mochila nem o equipamento. A XP e as skills caem normalmente. A bênção some depois dessa morte. Preço: %d moedas por nível. Até o nível %d é de graça e volta sozinha depois de cada morte." % [Data.PRECO_BENCAO_NIVEL, Data.BENCAO_GRATIS_ATE]
			if p.bencao:
				_linha("", "Você está abençoado.\nSua mochila e seu equipamento estão protegidos.", "✓", func(): pass, false)
			else:
				_linha("moedas", "Receber a bênção (nível %d)" % p.nivel, ("grátis" if preco_b == 0 else "%d moedas" % preco_b), func():
					var erro: String = main.comprar_bencao()
					mensagem(erro if erro != "" else "Você foi abençoado. Sua mochila e seu equipamento estão protegidos.", Color(1, 0.7, 0.4) if erro != "" else Color(1, 0.95, 0.6)), _moedas() >= preco_b)
		"forja":
			_painel_forja()
		"treino":
			_painel_treino()
		"habilidades":
			_painel_habilidades()
		"bot":
			_painel_bot()
		"fora":
			_painel_caca_fora()
		"casa":
			_painel_casa()
		"tasks":
			_painel_tasks()
		"bosses":
			_painel_bosses()
		"vocacao":
			_painel_vocacao()
		"wiki":
			_painel_wiki()
		"premium":
			titulo_npc.text = "Conta premium"
			info_npc.text = "Premium libera \"Vender tudo\" direto da mochila, sem voltar ao mercador. Ainda não há pagamento no jogo: por enquanto dá para ligar aqui para testar."
			_linha("", "Premium (teste): %s" % ("LIGADO" if main.premium else "desligado"), "Desligar" if main.premium else "Ligar", func():
				main.premium = not main.premium
				main.salvar())
		"teleporte":
			titulo_npc.text = "Teleport  ·  grátis (premium)"
			info_npc.text = "Escolha para onde ir. Não funciona em combate."
			var aqui_t: String = main.destino_teleporte_atual()
			for d in main.DESTINOS_TELEPORTE:
				var id_d: String = d[0]
				var nome_d: String = d[1]
				var e_aqui := id_d == aqui_t
				_linha("", "%s\n%s" % [nome_d, d[2]], "Você está aqui" if e_aqui else "Ir  ›", func():
					var erro: String = main.teleporte_premium(id_d)
					if erro != "":
						mensagem(erro, Color(1, 0.7, 0.4))
					else:
						fechar_painel_npc(), not e_aqui)
		"barco":
			titulo_npc.text = "Barqueiro  ·  %d moedas" % _moedas()
			var aqui: String = main.lugar_barco()
			match aqui:
				"porto":
					info_npc.text = "Ilha Esquecida: hordas de 1800 a 3200 XP no chão e atiradores de 3400 a 5000 XP nas ruínas. Ilha Gélida: hordas de 5 a 10 mil XP na geleira e monstros de 12 a 20 mil XP para matar um por um. Só lá cai item laranja."
				"ilha":
					info_npc.text = "Daqui dá para voltar ao Porto ou seguir para a Ilha Gélida (itens laranja) ou para Pernambuco, no Brasil (o mais difícil)."
				"ilha3":
					info_npc.text = "Pernambuco (Brasil): mangue com hordas de 9 a 15 mil XP e dois monstros de 25 e 35 mil para matar um por um. Laranja cai mais que aqui. Bahia (Salvador): o mais difícil, hordas de 17 a 25 mil e monstros de longe de 40 a 60 mil."
				"pe":
					info_npc.text = "Bahia (Salvador): sertão, cerrado, chapada e mata. Hordas de 17 a 25 mil XP e monstros de longe de 40 a 60 mil para matar um por um. Também dá para ir a pé: atravesse a divisa no sul de Pernambuco até Juazeiro."
				"ba":
					info_npc.text = "Minas Gerais (nível 500): barco até aqui e carroça até Belo Horizonte. Hordas de 30 a 42 mil XP e monstros de longe de 80 a 110 mil. A pé: siga para o sul, a divisa fica embaixo da Bahia."
				"mg":
					info_npc.text = "A carroça desce até Salvador e o barco segue. Para voltar, escolha o destino. A Bahia também fica a pé, ao norte."
				_:
					info_npc.text = "Para voltar, escolha o destino."
			for destino in ["porto", "ilha", "ilha3", "pe", "ba", "mg"]:
				if destino == aqui:
					continue
				var dest: String = destino
				var preco: int = main.preco_barco(dest)
				_linha("", "Ir para %s" % Data.DESTINOS_BARCO[dest], "%d moedas" % preco, func():
					var erro: String = main.viajar_para(dest)
					if erro != "":
						mensagem(erro, Color(1, 0.6, 0.4))
					else:
						fechar_painel_npc(), _moedas() >= preco)
		"construir":
			var madeira := int(p.mochila.get("madeira", 0))
			titulo_npc.text = "Construir  ·  %d madeira" % madeira
			info_npc.text = "Corte árvores com um machado (equipado ou na mochila) para ganhar madeira. A construção aparece na sua frente."
			var opcoes := [
				["casa_caca", "Casa de caça: construa no meio da hunt. Guarda o seu recorde de XP/h ali e rende sozinha com o jogo fechado (XP, loot e moedas, até 24 h). Só uma: construir outra muda ela de lugar."],
				["casa", "Casa de madeira: descanse e renasça nela, como numa fogueira."],
				["fogueira", "Fogueira: ponto de descanso em qualquer lugar."],
				["cerca", "Cerca: monte a sua vila."],
			]
			for o in opcoes:
				var tipo_c: String = o[0]
				var custo: int = main.Building.CUSTO[tipo_c]
				_linha("madeira", "%s\n%s" % [main.Building.NOMES[tipo_c], o[1]], "%d madeira" % custo, func():
					var erro: String = main.construir(tipo_c)
					if erro != "":
						mensagem(erro, Color(1, 0.6, 0.4))
					else:
						mensagem("%s construída!" % main.Building.NOMES[tipo_c], Color(0.85, 0.65, 0.4))
						fechar_painel_npc(), madeira >= custo)


# ---------- rolagem da mochila ----------

func _input_rolagem(event: InputEvent, rolagem: ScrollContainer) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			arrastou = false
			arrasto_total = 0.0
			arrastando_lista = rolagem.get_global_rect().has_point(event.position)
			rolagem_arrastada = rolagem
		else:
			arrastando_lista = false
	elif event is InputEventScreenDrag and arrastando_lista:
		rolagem.scroll_vertical -= int(event.relative.y)
		arrasto_total += absf(event.relative.y)
		if arrasto_total > 12.0:
			arrastou = true


# ---------- mapa ----------

func alternar_mapa() -> void:
	mapa_aberto = not mapa_aberto
	get_tree().paused = mapa_aberto
	if mapa_aberto:
		mapa_centro = main.player.global_position
		mapa_zoom = 7.0
		mapa_dedos.clear()
		mapa_info = ""
	toques.clear()
	dedo_joystick = -1
	main.player.entrada = Vector2.ZERO


## Desenha um pedaço do mapa (área do mundo) dentro de um retângulo da tela, com névoa e marcas.
func _desenhar_mapa(ci: CanvasItem, destino: Rect2, area: Rect2, marcas_inimigos: bool) -> void:
	var w: Node = main.world
	var escala: float = destino.size.x / area.size.x
	var visivel: Rect2 = area.intersection(Rect2(Vector2.ZERO, w.TAMANHO))
	ci.draw_rect(destino, Color(0.03, 0.03, 0.04, 0.92))
	if visivel.size.x > 0.0 and visivel.size.y > 0.0:
		var dest := Rect2(destino.position + (visivel.position - area.position) * escala, visivel.size * escala)
		var origem := Rect2(visivel.position / w.CELULA, visivel.size / w.CELULA)
		ci.draw_texture_rect_region(w.textura_chao, dest, Rect2(origem.position * w.SUB, origem.size * w.SUB))
		_desenhar_brasil_apagado(ci, destino, area, escala, visivel)
		ci.draw_texture_rect_region(main.textura_nevoa, dest, origem)
	var para_tela := func(p: Vector2) -> Vector2:
		return destino.position + (p - area.position) * escala
	if not marcas_inimigos and area.intersects(Rect2(w.BR_ORIGEM, Vector2(w.TAMANHO.x - w.BR_ORIGEM.x, w.TAMANHO.y))):
		_desenhar_contorno_brasil(ci, destino, area, escala)
	# estradas
	# só os trechos dentro da área (o minimapa não pode vazar para fora do quadro)
	var largura_estrada := maxf(1.5, 40.0 * escala)
	for rota in w.estradas:
		var pts := PackedVector2Array()
		for k in range(0, rota.size(), 2):
			if area.has_point(rota[k]):
				pts.append(para_tela.call(rota[k]))
			else:
				if pts.size() > 1:
					ci.draw_polyline(pts, Color(0.6, 0.48, 0.3, 0.85), largura_estrada)
				pts = PackedVector2Array()
		if pts.size() > 1:
			ci.draw_polyline(pts, Color(0.6, 0.48, 0.3, 0.85), largura_estrada)
	# ícones: vilas, NPCs, fogueiras, escadas, Guardiões (o minimapa mostra menos para não poluir)
	var tam_icone := 7.0 if marcas_inimigos else clampf(9.0 * 7.0 / maxf(1.0, 1.0 / escala), 6.0, 11.0)
	var detalhado := 1.0 / escala < 12.0  # NPCs e escadas só com zoom
	for m in _marcas_mapa():
		var pm: Vector2 = m[1]
		if not area.has_point(pm):
			continue
		var tipo_m: String = m[0]
		if tipo_m in ["mercador", "ferreiro", "barco", "escada"] and not detalhado:
			continue
		var pt: Vector2 = para_tela.call(pm)
		if tipo_m in ["mercador", "ferreiro", "barco"]:
			pt += Vector2(0, -10)  # não fica em cima da vila
		_icone_mapa(ci, tipo_m, pt, tam_icone * (1.3 if tipo_m == "vila" else 1.0))
		if tipo_m == "vila" and not marcas_inimigos:
			var nome_v: String = m[2]
			ci.draw_string_outline(fonte, pt + Vector2(-80, -14), nome_v, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.9))
			ci.draw_string(fonte, pt + Vector2(-80, -14), nome_v, HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(1, 0.9, 0.6))
	# destino marcado
	if destino_mapa != Vector2.INF and area.has_point(destino_mapa):
		_icone_mapa(ci, "destino", para_tela.call(destino_mapa), 8.0 if marcas_inimigos else 11.0)
	# monstros acordados por perto
	if marcas_inimigos:
		for e in get_tree().get_nodes_in_group("inimigos"):
			if e.visible and area.has_point(e.global_position):
				ci.draw_circle(para_tela.call(e.global_position), 2.6 if not e.eh_chefe else 4.0, Color(1, 0.25, 0.2))
	# jogador: seta na direção em que olha
	var pj: Vector2 = para_tela.call(main.player.global_position)
	var d: Vector2 = main.player.direcao
	var seta := PackedVector2Array([pj + d * 8.0, pj + d.rotated(2.5) * 6.0, pj + d.rotated(-2.5) * 6.0])
	ci.draw_colored_polygon(seta, Color(0, 0, 0, 0.8))
	ci.draw_colored_polygon(PackedVector2Array([pj + d * 6.5, pj + d.rotated(2.5) * 4.5, pj + d.rotated(-2.5) * 4.5]), Color.WHITE)
	ci.draw_rect(destino, Color(0.6, 0.45, 0.3, 0.9), false, 2.0)


## Terra do Brasil ainda não criada (não está na textura do chão): recortada na área visível do mapa.
func _desenhar_brasil_apagado(ci: CanvasItem, destino: Rect2, area: Rect2, escala: float, visivel: Rect2) -> void:
	var w: Node = main.world
	if visivel.end.x < w.BR_INICIO:
		return
	var janela := PackedVector2Array([visivel.position, Vector2(visivel.end.x, visivel.position.y), visivel.end, Vector2(visivel.position.x, visivel.end.y)])
	for pedaco in w.partes_apagadas():
		for recorte in Geometry2D.intersect_polygons(pedaco, janela):
			var tela := PackedVector2Array()
			for q in recorte:
				tela.append(destino.position + (q - area.position) * escala)
			ci.draw_colored_polygon(tela, w.COR_TERRA_APAGADA)


## Mapa aberto: contorno do Brasil por cima da névoa (o formato aparece mesmo sem explorar)
## e o nome dos estados já criados.
func _desenhar_contorno_brasil(ci: CanvasItem, destino: Rect2, area: Rect2, escala: float) -> void:
	var w: Node = main.world
	var pts := PackedVector2Array()
	for q in w.contorno_brasil:
		pts.append(destino.position + (q - area.position) * escala)
	pts.append(pts[0])
	var moldura := PackedVector2Array([destino.position, Vector2(destino.end.x, destino.position.y), destino.end, Vector2(destino.position.x, destino.end.y)])
	for trecho in Geometry2D.intersect_polyline_with_polygon(pts, moldura):
		ci.draw_polyline(trecho, Color(0.55, 0.85, 0.5, 0.55), 2.0, true)
	for id in w.poligonos_estado.keys():
		var est := PackedVector2Array()
		for q in w.poligonos_estado[id]:
			est.append(destino.position + (q - area.position) * escala)
		est.append(est[0])
		for trecho in Geometry2D.intersect_polyline_with_polygon(est, moldura):
			ci.draw_polyline(trecho, Color(1.0, 0.85, 0.4, 0.8), 2.0, true)
		var centro: Vector2 = destino.position + (w.caixas_estado[id].get_center() - area.position) * escala
		if not destino.has_point(centro):
			continue
		var nome: String = w.ESTADOS[id]["nome"]
		ci.draw_string_outline(fonte, centro + Vector2(-90, 6), nome, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, 4, Color(0, 0, 0, 0.85))
		ci.draw_string(fonte, centro + Vector2(-90, 6), nome, HORIZONTAL_ALIGNMENT_CENTER, 180, 15, Color(1, 0.9, 0.55))
	var rotulo: Vector2 = destino.position + (w.geo(-52.0, -12.0) - area.position) * escala
	if destino.has_point(rotulo):
		ci.draw_string_outline(fonte, rotulo + Vector2(-90, 0), "BRASIL", HORIZONTAL_ALIGNMENT_CENTER, 180, 22, 5, Color(0, 0, 0, 0.8))
		ci.draw_string(fonte, rotulo + Vector2(-90, 0), "BRASIL", HORIZONTAL_ALIGNMENT_CENTER, 180, 22, Color(0.6, 0.9, 0.55, 0.85))


func _minimapa(ci: CanvasItem) -> void:
	var centro: Vector2 = main.player.global_position
	var area := Rect2(centro - Vector2(RAIO_MINIMAPA, RAIO_MINIMAPA), Vector2(RAIO_MINIMAPA, RAIO_MINIMAPA) * 2.0)
	_desenhar_mapa(ci, rect_minimapa, area, true)
	# nome da região na faixa de baixo do minimapa
	var regiao: String = main.world.nome_regiao(centro)
	if main.world.na_ilha(centro):
		regiao += " · andar 0"
	elif main.world.no_andar_cima(centro):
		regiao += " · andar +1"
	var faixa := Rect2(rect_minimapa.position.x, rect_minimapa.end.y - 20, rect_minimapa.size.x, 20)
	ci.draw_rect(faixa, Color(0, 0, 0, 0.6))
	ci.draw_string(fonte, faixa.position + Vector2(6, 15), regiao, HORIZONTAL_ALIGNMENT_LEFT, faixa.size.x - 8, 13, Color(1, 1, 1, 0.85))


const REGIOES_MAPA := [["Vale", Vector2(2000, 8200)], ["Norte Gelado", Vector2(3000, 4700)], ["Terras Sombrias", Vector2(3000, 1500)],
	["Bosque Antigo", Vector2(7700, 5200)], ["Costa", Vector2(9700, 6000)], ["Montanhas", Vector2(8400, 1500)],
	["Ilha Esquecida", Vector2(13850, 7200)], ["Infestação", Vector2(13850, 4500)], ["Ruínas Altas", Vector2(13850, 1500)],
	["Planície de Neve", Vector2(19900, 7400)], ["Geleira das Hordas", Vector2(18600, 5200)], ["Bosque de Cristal", Vector2(21200, 5200)],
	["Trono do Inverno", Vector2(19900, 2300)],
	# Pernambuco (world.geo de cada parte, escala 2100 px por grau)
	["Mangue do Capibaribe", Vector2(103095, 29600)], ["Lamaçal do Beberibe", Vector2(100575, 29705)], ["Lagoa dos Jacarés", Vector2(98055, 29705)],
	["Manguetown", Vector2(95535, 29390)], ["Mata da Perna Cabeluda", Vector2(92805, 27710)], ["Toca do Caranguejo-rei", Vector2(92805, 29810)],
	# Bahia
	["Raso da Catarina", Vector2(97110, 32855)], ["Terra do Cangaço", Vector2(93540, 34010)], ["Barrancas do São Francisco", Vector2(88080, 36530)], ["Chapadões do Oeste", Vector2(83250, 37370)], ["Chapada Diamantina", Vector2(91650, 38210)], ["Mata Atlântica", Vector2(94800, 43460)], ["Costa do Descobrimento", Vector2(95325, 47450)],
	# Minas Gerais
	["Triângulo Mineiro", Vector2(74535, 51860)], ["Zona da Mata", Vector2(89602, 55063)], ["Quadrilátero Ferrífero", Vector2(86925, 55168)], ["Sul de Minas", Vector2(82830, 57478)], ["Serra do Espinhaço", Vector2(87240, 49760)], ["Grande Sertão: Veredas", Vector2(82305, 45665)], ["Vale do Jequitinhonha", Vector2(91335, 46925)]]


func _mapa_inteiro() -> void:
	var w: Node = main.world
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.95))
	rect_mapa = Rect2(Vector2(12, 52), Vector2(size.x - 24, size.y - 64))
	mapa_zoom = clampf(mapa_zoom, 1.2, w.TAMANHO.x / rect_mapa.size.x * 1.05)
	var meia: Vector2 = rect_mapa.size * mapa_zoom / 2.0
	mapa_centro = mapa_centro.clamp(Vector2.ZERO, w.TAMANHO)
	var area := Rect2(mapa_centro - meia, meia * 2.0)
	_desenhar_mapa(self, rect_mapa, area, false)
	var escala: float = 1.0 / mapa_zoom
	var para_tela := func(p: Vector2) -> Vector2:
		return rect_mapa.position + (p - area.position) * escala
	# nomes das regiões
	var tam_regiao := int(clampf(15.0 * 7.0 / mapa_zoom, 13.0, 26.0))
	for regiao in REGIOES_MAPA:
		if area.has_point(regiao[1]) and main.foi_explorado(regiao[1]):
			var pr: Vector2 = para_tela.call(regiao[1])
			draw_string_outline(fonte, pr - Vector2(110, 0), regiao[0], HORIZONTAL_ALIGNMENT_CENTER, 220, tam_regiao, 5, Color(0, 0, 0, 0.75))
			draw_string(fonte, pr - Vector2(110, 0), regiao[0], HORIZONTAL_ALIGNMENT_CENTER, 220, tam_regiao, Color(1, 1, 1, 0.7))
	# informação do que foi tocado
	if mapa_info != "":
		var largura := fonte.get_string_size(mapa_info, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20.0
		var caixa := Rect2(mapa_info_pos + Vector2(-largura / 2.0, -52), Vector2(largura, 30))
		draw_rect(caixa, Color(0.08, 0.08, 0.1, 0.92))
		draw_rect(caixa, Color(0.9, 0.7, 0.4), false, 2.0)
		draw_string(fonte, caixa.position + Vector2(10, 21), mapa_info, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.92, 0.75))
	# topo: título e ajuda
	draw_rect(Rect2(0, 0, size.x, 48), Color(0.06, 0.06, 0.08, 0.95))
	draw_string(fonte, Vector2(18, 32), "MAPA", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 0.8, 0.5))
	draw_string(fonte, Vector2(100, 31), "Arraste para andar · pinça ou +/− para zoom · toque num ícone para ver · toque no chão para marcar destino",
		HORIZONTAL_ALIGNMENT_LEFT, size.x - 560, 14, Color(1, 1, 1, 0.6))
	# botões
	mapa_botoes = []
	var x := size.x - 56.0
	for id in ["fechar", "mais", "menos", "eu", "limpar"]:
		if id == "limpar" and destino_mapa == Vector2.INF:
			continue
		var r := Rect2(Vector2(x, 4), Vector2(44, 40))
		mapa_botoes.append([id, r])
		draw_rect(r, Color(0.2, 0.2, 0.24, 0.95))
		draw_rect(r, Color(0.7, 0.55, 0.35), false, 2.0)
		var c := r.get_center()
		match id:
			"fechar":
				draw_line(c + Vector2(-9, -9), c + Vector2(9, 9), Color.WHITE, 3.0)
				draw_line(c + Vector2(9, -9), c + Vector2(-9, 9), Color.WHITE, 3.0)
			"mais":
				draw_line(c + Vector2(-10, 0), c + Vector2(10, 0), Color.WHITE, 3.0)
				draw_line(c + Vector2(0, -10), c + Vector2(0, 10), Color.WHITE, 3.0)
			"menos":
				draw_line(c + Vector2(-10, 0), c + Vector2(10, 0), Color.WHITE, 3.0)
			"eu":
				draw_arc(c, 9, 0, TAU, 20, Color.WHITE, 2.5, true)
				draw_circle(c, 3, Color.WHITE)
			"limpar":
				_icone_mapa(self, "destino", c, 9.0)
				draw_line(c + Vector2(-12, 10), c + Vector2(12, -10), Color(1, 0.4, 0.3), 2.5)
		x -= 50.0
	# legenda
	var leg := Vector2(18, size.y - 24)
	for item in [["fogueira", "Fogueira"], ["vila", "Vila"], ["mercador", "Mercador"], ["ferreiro", "Ferreiro"], ["barco", "Barco"],
			["escada", "Escada"], ["destino", "Destino"]]:
		draw_rect(Rect2(leg + Vector2(-8, -18), Vector2(118, 26)), Color(0, 0, 0, 0.55))
		_icone_mapa(self, item[0], leg + Vector2(4, -5), 7.0)
		draw_string(fonte, leg + Vector2(16, 0), item[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))
		leg.x += 124.0


func _input_mapa(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			mapa_zoom /= 1.2
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			mapa_zoom *= 1.2
		queue_redraw()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			for b in mapa_botoes:
				if (b[1] as Rect2).grow(6.0).has_point(event.position):
					_botao_mapa(b[0])
					return
			mapa_dedos[event.index] = event.position
			if mapa_dedos.size() == 1:
				mapa_arrastou = 0.0
		else:
			var era_toque := mapa_dedos.size() == 1 and mapa_arrastou < 14.0 and mapa_dedos.has(event.index)
			mapa_dedos.erase(event.index)
			if era_toque:
				_toque_no_mapa(event.position)
			if mapa_dedos.size() > 0:
				mapa_arrastou = 999.0  # soltou um dedo da pinça: não vale como toque
		queue_redraw()
	elif event is InputEventScreenDrag:
		if not mapa_dedos.has(event.index):
			return
		if mapa_dedos.size() == 1:
			mapa_centro -= event.relative * mapa_zoom
			mapa_arrastou += event.relative.length()
		elif mapa_dedos.size() >= 2:
			var outros: Array = mapa_dedos.keys().filter(func(k): return k != event.index)
			var outro: Vector2 = mapa_dedos[outros[0]]
			var antes: float = (mapa_dedos[event.index] as Vector2).distance_to(outro)
			var depois: float = event.position.distance_to(outro)
			if antes > 10.0 and depois > 10.0:
				mapa_zoom *= antes / depois
			mapa_arrastou = 999.0
		mapa_dedos[event.index] = event.position
		queue_redraw()


func _botao_mapa(id: String) -> void:
	match id:
		"fechar":
			alternar_mapa()
		"mais":
			mapa_zoom /= 1.5
		"menos":
			mapa_zoom *= 1.5
		"eu":
			mapa_centro = main.player.global_position
		"limpar":
			destino_mapa = Vector2.INF
			mapa_info = ""
	queue_redraw()


## Tocou no mapa: se for perto de um ícone, mostra o nome; se não, marca (ou tira) o destino.
func _toque_no_mapa(pos_tela: Vector2) -> void:
	if not rect_mapa.has_point(pos_tela):
		return
	var area_pos: Vector2 = mapa_centro - rect_mapa.size * mapa_zoom / 2.0
	var mundo: Vector2 = area_pos + (pos_tela - rect_mapa.position) * mapa_zoom
	var raio := 26.0 * mapa_zoom
	if destino_mapa != Vector2.INF and destino_mapa.distance_to(mundo) < raio:
		destino_mapa = Vector2.INF
		mapa_info = "Destino apagado"
		mapa_info_pos = pos_tela
		return
	var melhor := ""
	var melhor_d := raio
	for m in _marcas_mapa():
		var d: float = (m[1] as Vector2).distance_to(mundo)
		if d < melhor_d:
			melhor_d = d
			melhor = m[2]
	if melhor != "":
		mapa_info = melhor
		mapa_info_pos = pos_tela
		return
	if not main.foi_explorado(mundo):
		mapa_info = "Lugar ainda não explorado"
		mapa_info_pos = pos_tela
		return
	destino_mapa = mundo
	mapa_info = "Destino: %s" % main.world.nome_regiao(mundo)
	mapa_info_pos = pos_tela


## Tudo que tem ícone no mapa: [tipo, posição, nome]. Só o que já foi explorado.
func _marcas_mapa() -> Array:
	var w: Node = main.world
	var lista: Array = []
	for v in w.vilas:
		if main.foi_explorado(v["centro"]):
			lista.append(["vila", v["centro"], v["nome"]])
	for n in main.npcs:
		if main.foi_explorado(n.global_position) and n.tipo in ["mercador", "ferreiro", "barqueiro", "pescador", "treinador"]:
			var tipo_i: String = "barco" if n.tipo == "barqueiro" else ("mercador" if n.tipo == "pescador" else n.tipo)
			lista.append([tipo_i, n.global_position, n.nome()])
	for f in main.fogueiras:
		if main.foi_explorado(f.global_position):
			lista.append(["fogueira" if f.acesa else "fogueira_apagada", f.global_position, "Fogueira acesa" if f.acesa else "Fogueira (apagada)"])
	for par in w.ESCADAS:
		for k in 2:
			if main.foi_explorado(par[k]):
				lista.append(["escada", par[k], "Escada para %s" % ("cima" if k == 0 else "baixo")])
	return lista


## Ícones do mapa e do minimapa (r = tamanho).
func _icone_mapa(ci: CanvasItem, tipo: String, p: Vector2, r: float) -> void:
	var preto := Color(0, 0, 0, 0.8)
	match tipo:
		"fogueira", "fogueira_apagada":
			var acesa := tipo == "fogueira"
			ci.draw_circle(p, r * 1.05, preto)
			var cor := Color(1, 0.55, 0.15) if acesa else Color(0.55, 0.55, 0.55)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 0.95), p + Vector2(r * 0.6, r * 0.1), p + Vector2(r * 0.35, r * 0.7),
				p + Vector2(-r * 0.35, r * 0.7), p + Vector2(-r * 0.6, r * 0.1)]), cor)
			if acesa:
				ci.draw_circle(p + Vector2(0, r * 0.25), r * 0.3, Color(1, 0.9, 0.4))
		"vila":
			ci.draw_rect(Rect2(p + Vector2(-r, -r * 0.2), Vector2(r * 2.0, r * 1.2)).grow(1.5), preto)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 1.25, -r * 0.1), p + Vector2(0, -r * 1.2), p + Vector2(r * 1.25, -r * 0.1)]), preto)
			ci.draw_rect(Rect2(p + Vector2(-r * 0.8, -r * 0.1), Vector2(r * 1.6, r)), Color(0.9, 0.75, 0.5))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r, -r * 0.1), p + Vector2(0, -r * 0.95), p + Vector2(r, -r * 0.1)]), Color(0.75, 0.3, 0.2))
		"mercador":
			ci.draw_circle(p, r * 1.05, preto)
			ci.draw_circle(p, r * 0.85, Color(0.95, 0.78, 0.25))
			ci.draw_circle(p, r * 0.5, Color(0.8, 0.6, 0.15))
		"ferreiro":
			ci.draw_rect(Rect2(p + Vector2(-r, -r * 0.55), Vector2(r * 2.0, r * 1.35)), preto)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.9, -r * 0.45), p + Vector2(r * 0.9, -r * 0.45), p + Vector2(r * 0.5, 0),
				p + Vector2(r * 0.3, 0), p + Vector2(r * 0.5, r * 0.7), p + Vector2(-r * 0.5, r * 0.7), p + Vector2(-r * 0.3, 0), p + Vector2(-r * 0.5, 0)]), Color(0.75, 0.75, 0.8))
		"treinador":
			ci.draw_circle(p, r * 1.05, preto)
			ci.draw_circle(p, r * 0.85, Color(0.35, 0.6, 0.95))
			# alvo de treino
			ci.draw_circle(p, r * 0.55, Color(0.95, 0.95, 1))
			ci.draw_circle(p, r * 0.3, Color(0.85, 0.2, 0.2))
		"barco":
			ci.draw_circle(p, r * 1.1, preto)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.9, r * 0.2), p + Vector2(r * 0.9, r * 0.2), p + Vector2(r * 0.55, r * 0.7), p + Vector2(-r * 0.55, r * 0.7)]), Color(0.7, 0.5, 0.3))
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 0.9), p + Vector2(r * 0.7, r * 0.1), p + Vector2(0, r * 0.1)]), Color(0.95, 0.95, 1))
		"escada":
			ci.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), preto)
			for k in 3:
				ci.draw_rect(Rect2(p + Vector2(-r * 0.8 + k * r * 0.55, r * 0.4 - k * r * 0.55), Vector2(r * 1.6 - k * r * 0.55, r * 0.35)), Color(0.85, 0.82, 0.75))
		"guardiao", "guardiao_morto":
			var cor_g := Color(0.95, 0.25, 0.15) if tipo == "guardiao" else Color(0.45, 0.4, 0.4)
			ci.draw_circle(p, r * 1.05, preto)
			ci.draw_circle(p, r * 0.85, cor_g)
			ci.draw_line(p + Vector2(-r * 0.45, -r * 0.45), p + Vector2(r * 0.45, r * 0.45), preto, 2.0)
			ci.draw_line(p + Vector2(r * 0.45, -r * 0.45), p + Vector2(-r * 0.45, r * 0.45), preto, 2.0)
		"rei", "rei_morto":
			# coroa dourada (cinza enquanto o Rei não volta)
			var cor_r := Color(1.0, 0.84, 0.22) if tipo == "rei" else Color(0.5, 0.47, 0.4)
			ci.draw_circle(p, r * 1.15, preto)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.8, r * 0.5), p + Vector2(-r * 0.8, -r * 0.5), p + Vector2(-r * 0.4, 0),
				p + Vector2(0, -r * 0.75), p + Vector2(r * 0.4, 0), p + Vector2(r * 0.8, -r * 0.5), p + Vector2(r * 0.8, r * 0.5)]), cor_r)
		"destino":
			ci.draw_line(p + Vector2(-r * 0.4, r), p + Vector2(-r * 0.4, -r * 1.1), preto, 4.0)
			ci.draw_line(p + Vector2(-r * 0.4, r), p + Vector2(-r * 0.4, -r * 1.1), Color.WHITE, 2.0)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.4, -r * 1.1), p + Vector2(r * 0.9, -r * 0.7), p + Vector2(-r * 0.4, -r * 0.3)]), Color(1, 0.3, 0.3))


# ---------- morte ----------

func mostrar_morte(texto: String) -> void:
	morte_ativa = true
	texto_morte = texto
	t_morte = 0.0
	toques.clear()
	dedo_joystick = -1
	main.player.entrada = Vector2.ZERO


# ---------- mochila ----------

func _criar_mochila() -> void:
	painel_mochila = PanelContainer.new()
	painel_mochila.visible = false
	painel_mochila.process_mode = Node.PROCESS_MODE_ALWAYS
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.1, 0.1, 0.12, 0.97)
	estilo.border_color = Color(0.55, 0.4, 0.25)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(16)
	painel_mochila.add_theme_stylebox_override("panel", estilo)
	add_child(painel_mochila)

	# coluna geral: as duas colunas em cima e o Fechar sempre embaixo (nunca sai da tela)
	var geral := VBoxContainer.new()
	geral.add_theme_constant_override("separation", 8)
	painel_mochila.add_child(geral)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 18)
	linha.size_flags_vertical = Control.SIZE_EXPAND_FILL
	geral.add_child(linha)

	# coluna da esquerda: boneco e slots de equipamento (com rolagem própria: em tela baixa não empurra a janela)
	rolagem_equip = ScrollContainer.new()
	rolagem_equip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem_equip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem_equip.custom_minimum_size = Vector2(300, 0)
	linha.add_child(rolagem_equip)
	var esquerda := VBoxContainer.new()
	esquerda.add_theme_constant_override("separation", 8)
	esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem_equip.add_child(esquerda)
	var titulo := Label.new()
	titulo.text = "EQUIPAMENTO"
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	esquerda.add_child(titulo)
	grade_slots = GridContainer.new()
	grade_slots.columns = 3
	grade_slots.add_theme_constant_override("h_separation", 6)
	grade_slots.add_theme_constant_override("v_separation", 6)
	esquerda.add_child(grade_slots)
	rotulo_equip = Label.new()
	rotulo_equip.add_theme_font_size_override("font_size", 15)
	esquerda.add_child(rotulo_equip)
	# os 3 sets travados no boneco (um por vocação); só o da vocação escolhida fica vestido
	caixa_sets = VBoxContainer.new()
	caixa_sets.add_theme_constant_override("separation", 2)
	esquerda.add_child(caixa_sets)
	for par in [["Vender tudo ★", _vender_tudo_mochila], ["O que vender", abrir_venda], ["Construir", func():
			alternar_mochila()
			abrir_construir()]]:
		var b := Button.new()
		b.text = par[0]
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(par[1])
		esquerda.add_child(b)
	var dica := Label.new()
	dica.text = "Toque num slot para guardar.\nSkills, bot, bênção e wiki ficam\nnos ícones do alto da tela."
	dica.add_theme_font_size_override("font_size", 13)
	dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	esquerda.add_child(dica)

	# coluna da direita: itens da mochila
	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.add_theme_constant_override("separation", 8)
	linha.add_child(direita)
	var topo_mochila := HBoxContainer.new()
	topo_mochila.add_theme_constant_override("separation", 8)
	direita.add_child(topo_mochila)
	var titulo2 := Label.new()
	titulo2.text = "MOCHILA"
	titulo2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titulo2.add_theme_font_size_override("font_size", 22)
	titulo2.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	topo_mochila.add_child(titulo2)

	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	direita.add_child(rolagem)
	rolagem_itens = rolagem
	lista_itens = VBoxContainer.new()
	lista_itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_itens.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista_itens)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(0, 58)
	fechar.add_theme_font_size_override("font_size", 22)
	fechar.pressed.connect(alternar_mochila)
	geral.add_child(fechar)


func alternar_mochila() -> void:
	painel_mochila.visible = not painel_mochila.visible
	get_tree().paused = painel_mochila.visible
	toques.clear()
	dedo_joystick = -1
	main.player.entrada = Vector2.ZERO
	if painel_mochila.visible:
		var largura := minf(1000.0, size.x - 60.0)
		var altura := size.y - 40.0
		painel_mochila.size = Vector2(largura, altura)
		painel_mochila.position = (size - painel_mochila.size) / 2.0
		_atualizar_mochila()


## Vender tudo direto da mochila: só para conta premium.
func _vender_tudo_mochila() -> void:
	if not main.premium:
		alternar_mochila()
		npc_aberto = null
		_abrir_painel("premium")
		mensagem("Vender tudo pela mochila é só para conta premium.", Color(1, 0.8, 0.4))
		return
	var ganho: int = main.vender_loot()
	mensagem("Você vendeu tudo por %d moedas." % ganho if ganho > 0 else "Nada para vender.", Color(1, 0.85, 0.4))
	_atualizar_mochila()


func _alternar_auto_mana() -> void:
	main.player.auto_mana = not main.player.auto_mana
	main.salvar()
	mensagem("Auto poção de mana %s." % ("ligada (bebe abaixo de 50%)" if main.player.auto_mana else "desligada"), Color(0.55, 0.7, 1.0))


## Três linhas: Guerreiro, Arqueiro e Mago/Curandeiro, cada uma com as peças travadas (a ativa em destaque).
func _atualizar_sets_travados(p: Node) -> void:
	for filho in caixa_sets.get_children():
		filho.queue_free()
	var t := Label.new()
	t.text = "SETS TRAVADOS (sobem sozinhos)"
	t.add_theme_font_size_override("font_size", 14)
	t.add_theme_color_override("font_color", Color(1, 0.8, 0.5, 0.8))
	caixa_sets.add_child(t)
	var nomes := {"guerreiro": "Guerreiro", "arqueiro": "Arqueiro", "mago": "Mago"}
	for fam in p.FAMILIAS:
		var ativo: bool = fam == p.familia_atual()
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 2)
		var r := Label.new()
		r.text = ("▶ " if ativo else "   ") + nomes[fam]
		r.custom_minimum_size = Vector2(98, 0)
		r.add_theme_font_size_override("font_size", 13)
		r.add_theme_color_override("font_color", Color(0.6, 1, 0.6) if ativo else Color(1, 1, 1, 0.6))
		linha.add_child(r)
		var pecas: Dictionary = p.set_travado(fam)
		for slot in Data.SLOTS:
			var ic := IconItem.new()
			ic.custom_minimum_size = Vector2(26, 26)
			var id := String(pecas.get(slot, ""))
			ic.id = "" if id == "punhos" else id
			ic.modulate = Color(1, 1, 1, 1.0 if ativo else 0.75)
			linha.add_child(ic)
		caixa_sets.add_child(linha)


func _atualizar_mochila() -> void:
	var p: Node = main.player
	rotulo_equip.text = "%s\nVida %d   Ataque %d   Defesa %d" % [p.nome_vocacao(), p.vida_max(), p.rolar_dano_medio(), p.defesa()]
	# slots como no Tibia: elmo, armadura, calça e botas na coluna do meio;
	# arma à esquerda e escudo à direita da armadura; capa no canto de cima
	for filho in grade_slots.get_children():
		filho.queue_free()
	for slot in ["capa", "elmo", "", "arma", "armadura", "escudo", "", "calca", "", "", "botas", ""]:
		if slot == "":
			var vazio := Control.new()
			vazio.custom_minimum_size = Vector2(66, 66)
			grade_slots.add_child(vazio)
			continue
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(66, 66)
		botao.flat = true
		var icone := IconItem.new()
		icone.set_anchors_preset(Control.PRESET_FULL_RECT)
		var id: String = p.equip.get(slot, "")
		icone.id = "" if id == "punhos" else id
		icone.rotulo_vazio = Data.NOME_SLOT[slot]
		botao.add_child(icone)
		var s: String = slot
		botao.pressed.connect(func():
			if arrastou:
				return
			p.desequipar(s)
			_atualizar_mochila())
		grade_slots.add_child(botao)

	_atualizar_sets_travados(p)
	for filho in lista_itens.get_children():
		filho.queue_free()
	if p.mochila.is_empty():
		var vazio := Label.new()
		vazio.text = "Vazia. Cace monstros e colha frutas."
		vazio.add_theme_font_size_override("font_size", 20)
		lista_itens.add_child(vazio)
		return
	var ids: Array = p.mochila.keys()
	ids.sort_custom(func(a, b): return String(Data.ITENS[a]["tipo"]) + a < String(Data.ITENS[b]["tipo"]) + b)
	for id in ids:
		var item: Dictionary = Data.ITENS[id]
		var acao := ""
		match String(item["tipo"]):
			"comida":
				acao = "Comer"
			"pocao":
				acao = "Beber"
		if item.has("slot"):
			acao = "Equipar"
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(0, 66)
		botao.disabled = acao == ""
		var caixa := HBoxContainer.new()
		caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
		caixa.offset_left = 6
		caixa.offset_right = -10
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caixa.add_theme_constant_override("separation", 10)
		botao.add_child(caixa)
		var icone := IconItem.new()
		icone.id = id
		icone.custom_minimum_size = Vector2(58, 58)
		icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		caixa.add_child(icone)
		var texto := Label.new()
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texto.add_theme_font_size_override("font_size", 18)
		# texto longo (item dourado com muitos atributos) corta com "…" em vez de passar por cima do Equipar
		texto.clip_text = true
		texto.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var resumo := Data.resumo_item(id)
		texto.text = "%dx %s%s" % [p.mochila[id], item["nome"], ("\n" + resumo) if resumo != "" else ""]
		if item.has("slot"):
			texto.add_theme_color_override("font_color", Data.cor_raridade(id).lerp(Color.WHITE, 0.25))
		caixa.add_child(texto)
		var rotulo_acao := Label.new()
		rotulo_acao.text = acao
		rotulo_acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rotulo_acao.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotulo_acao.add_theme_font_size_override("font_size", 18)
		rotulo_acao.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
		caixa.add_child(rotulo_acao)
		var item_id: String = id
		botao.pressed.connect(func():
			if arrastou:
				return  # foi só para rolar a lista
			p.usar_item(item_id)
			_atualizar_mochila())
		lista_itens.add_child(botao)


# ---------- desenho ----------

func _barra(pos: Vector2, largura: float, valor: float, maximo: float, cor: Color, rotulo: String) -> void:
	var altura := 20.0
	draw_rect(Rect2(pos - Vector2(2, 2), Vector2(largura + 4, altura + 4)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(pos, Vector2(largura, altura)), Color(cor, 0.2))
	draw_rect(Rect2(pos, Vector2(largura * clampf(valor / maximo, 0.0, 1.0), altura)), cor)
	_so(pos + Vector2(8, 15), "%s  %d/%d" % [rotulo, int(ceil(valor)), int(maximo)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
	_ss(pos + Vector2(8, 15), "%s  %d/%d" % [rotulo, int(ceil(valor)), int(maximo)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))


func _texto_centro(centro: Vector2, texto: String, tamanho: int, cor: Color, largura: float = 600.0) -> void:
	var pos := Vector2(centro.x - largura / 2.0, centro.y + tamanho * 0.35)
	_so(pos, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, 6, Color(0, 0, 0, 0.85))
	_ss(pos, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, cor)



# ---------- textos do HUD em lote ----------
# Os textos usam a textura da fonte e as formas não: misturar os dois quebra o lote e cada troca vira uma
# chamada de desenho a mais (eram ~400 por quadro). No _draw os textos vão para uma fila e saem todos no fim,
# agrupados por tamanho (contornos antes, letras depois).
var _fila_txt: Array = []
var _adiando := false


func _so(pos: Vector2, texto: String, alinha: int, largura: float, tam: int, contorno: int, cor: Color) -> void:
	if _adiando:
		_fila_txt.append([0, tam, contorno, pos, texto, alinha, largura, cor])
	else:
		_ci.draw_string_outline(fonte, pos, texto, alinha, largura, tam, contorno, cor)


func _ss(pos: Vector2, texto: String, alinha: int, largura: float, tam: int, cor: Color) -> void:
	if _adiando:
		_fila_txt.append([1, tam, 0, pos, texto, alinha, largura, cor])
	else:
		_ci.draw_string(fonte, pos, texto, alinha, largura, tam, cor)


func _soltar_textos() -> void:
	_adiando = false
	var fila := _fila_txt
	_fila_txt = []
	for k in fila.size():
		fila[k].append(k)
	fila.sort_custom(func(a, b):
		if a[0] != b[0]: return a[0] < b[0]
		if a[1] != b[1]: return a[1] < b[1]
		if a[2] != b[2]: return a[2] < b[2]
		return a[8] < b[8])
	for t in fila:
		if t[0] == 0:
			_ci.draw_string_outline(fonte, t[3], t[4], t[5], t[6], t[1], t[2], t[7])
		else:
			_ci.draw_string(fonte, t[3], t[4], t[5], t[6], t[1], t[7])


# ---------- botões numa textura pronta ----------
# Cada botão são várias formas (círculo, contorno, ícone, nome) e cada forma é uma chamada de desenho no
# celular: ~280 por quadro só nos botões. Eles quase nunca mudam, então são desenhados numa textura
# (SubViewport) só quando algo muda (apertou, ficou sem fôlego/mana, trocou de arma...) e o HUD mostra
# a textura pronta. Sem tela (testes) desenha direto.
var _ci: CanvasItem = self
var camada_botoes: TextureRect
var vp_botoes: SubViewport
var pintor_botoes: Control
var chave_botoes := ""


class PintorBotoes extends Control:
	var hud: Control

	func _draw() -> void:
		hud._ci = self
		hud._adiando = true
		hud._fila_txt.clear()
		hud._desenhar_botoes()
		hud._soltar_textos()
		hud._ci = hud


func _criar_camada_botoes() -> void:
	if DisplayServer.get_name() == "headless":
		return
	vp_botoes = SubViewport.new()
	vp_botoes.transparent_bg = true
	vp_botoes.disable_3d = true
	vp_botoes.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pintor_botoes = PintorBotoes.new()
	pintor_botoes.hud = self
	pintor_botoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp_botoes.add_child(pintor_botoes)
	add_child(vp_botoes)
	camada_botoes = TextureRect.new()
	camada_botoes.texture = vp_botoes.get_texture()
	camada_botoes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	camada_botoes.stretch_mode = TextureRect.STRETCH_SCALE
	camada_botoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	camada_botoes.material = mat
	add_child(camada_botoes)
	move_child(camada_botoes, 0)   # embaixo dos painéis e do minimapa


## Cada botão visível com a transparência e se está marcado: [botão, alfa, ativo].
func _estado_botoes() -> Array:
	var p: Node = main.player
	var apertados: Array = toques.values()
	var lista := []
	for b in botoes:
		var apertado: bool = apertados.has(b["id"]) or (b["id"] == "auto" and main.bot.ativo)
		var desativado := false
		if b["id"] == "magia" or b["id"] == "magia2":
			var id_m := _id_magia(0 if b["id"] == "magia" else 1)
			if id_m == "":
				continue  # a classe não tem essa magia: botão some
			if p.mana < p.custo_magia(id_m):
				desativado = true
		if b["id"] == "luz":
			if b["texto"] == "":
				continue
			desativado = p.mana < p.custo_magia("luz") and p.luz_restante <= 0.0
		var ativo := false
		if String(b["id"]).begins_with("m_"):
			if b["texto"] == "":
				continue
			ativo = p.modo == String(b["id"]).substr(2)
		if String(b["id"]).begins_with("v_"):
			ativo = p.vocacao == String(b["id"]).substr(2)
		if (b["id"] == "atacar" and p.stamina < p.custo_ataque()) or (b["id"] == "esquivar" and p.stamina < p.CUSTO_ESQUIVA):
			desativado = true
		var alfa := 0.25 if desativado else (0.75 if apertado or ativo else 0.45)
		lista.append([b, alfa, ativo])
	return lista


func _desenhar_botoes() -> void:
	for e in _estado_botoes():
		var b: Dictionary = e[0]
		var alfa: float = e[1]
		var ativo: bool = e[2]
		var cor: Color = b["cor"]
		var raio: float = b["raio"]
		_ci.draw_circle(b["centro"], raio, Color(cor, alfa))
		_ci.draw_arc(b["centro"], raio, 0, TAU, 40, Color(cor.lightened(0.3), 0.9), 3.0, true)
		if ativo:
			_ci.draw_arc(b["centro"], raio + 4.0, 0, TAU, 40, Color(1, 0.95, 0.7, 0.95), 3.0, true)
		var tam_fonte := 18 if raio > 40 else 14
		if String(b["texto"]).length() > 7:
			tam_fonte -= 3
		if String(b["id"]).begins_with("v_"):
			tam_fonte = 12
		if b["id"] == "mic":
			_icone_microfone(b["centro"])
		elif _icone_botao(b):
			# ícone em cima, nome miúdo embaixo
			var tam_nome := 13 if raio >= 40 else 11
			if String(b["texto"]).length() > 8:
				tam_nome -= 1
			_texto_centro(b["centro"] + Vector2(0, raio * 0.56), String(b["texto"]).replace("\n", " "), tam_nome, Color(1, 1, 1, 0.95), raio * 2.6)
		elif "\n" in String(b["texto"]):
			var partes := String(b["texto"]).split("\n")
			for i in partes.size():
				_texto_centro(b["centro"] + Vector2(0, (i - (partes.size() - 1) / 2.0) * 15.0), partes[i], 13, Color(1, 1, 1, 0.95), raio * 2.4)
		else:
			_texto_centro(b["centro"], b["texto"], tam_fonte, Color(1, 1, 1, 0.95), raio * 2.4)


## No _draw do HUD: com tela, só redesenha a textura quando algo dos botões mudou.
func _botoes_no_quadro() -> void:
	if camada_botoes == null:
		_desenhar_botoes()
		return
	var p: Node = main.player
	var escala: Vector2 = get_viewport().get_final_transform().get_scale()
	var partes := [size, escala, p.arma_id(), p.classe_ataque(), p.modo, p.vocacao, _id_magia(0), _id_magia(1), notas_dev.pendentes().size()]
	for e in _estado_botoes():
		partes.append([e[0]["id"], e[0]["texto"], e[0]["centro"], e[0]["raio"], e[1], e[2]])
	var chave := str(partes)
	camada_botoes.position = Vector2.ZERO
	camada_botoes.size = size
	if chave != chave_botoes:
		chave_botoes = chave
		vp_botoes.size = Vector2i(ceili(size.x * escala.x), ceili(size.y * escala.y))
		vp_botoes.canvas_transform = Transform2D().scaled(escala)
		pintor_botoes.size = size
		pintor_botoes.queue_redraw()
		vp_botoes.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_desenhar_hud()
	var d = main.diag if main else null
	if d:
		d.medir("hud_desenho", Time.get_ticks_usec() - t0)


func _desenhar_hud() -> void:
	if main == null or main.player == null:
		return
	_adiando = true
	_fila_txt.clear()
	var p: Node = main.player
	# barras principais
	_barra(Vector2(20, 20), 320, p.vida, p.vida_max(), Color(0.8, 0.18, 0.2), "VIDA")
	_barra(Vector2(20, 48), 320, p.mana, p.mana_max(), Color(0.25, 0.4, 0.9), "MANA")
	if p.em_defesa:
		_barra(Vector2(20, 76), 320, p.stamina, p.stamina_max(), Color(0.35, 0.6, 1.0), "FÔLEGO · DEFESA -20%")
	else:
		_barra(Vector2(20, 76), 320, p.stamina, p.stamina_max(), Color(0.55, 0.75, 0.25), "FÔLEGO")
	_barra(Vector2(20, 112), 154, p.fome, 100, Color(0.85, 0.5, 0.2) if p.fome > 25 else Color(1, 0.25, 0.1), "FOME")
	_barra(Vector2(186, 112), 154, p.sede, p.sede_max(), Color(0.3, 0.7, 0.85) if p.sede > 25 else Color(1, 0.25, 0.1), "SEDE")
	# nível e XP
	var xp_atual: int = p.xp - Data.xp_para_nivel(p.nivel)
	var xp_prox: int = Data.xp_para_nivel(p.nivel + 1) - Data.xp_para_nivel(p.nivel)
	var px := 22.0
	var nivel_txt := "Nível %d" % p.nivel
	_so(Vector2(px, 186), nivel_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 7, Color(0, 0, 0, 0.85))
	_ss(Vector2(px, 186), nivel_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 0.85, 0.4))
	# % do nível ao lado
	var pct := "%d%%" % int(100.0 * clampf(float(xp_atual) / float(xp_prox), 0, 1))
	var x_pct := px + fonte.get_string_size(nivel_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x + 12.0
	_so(Vector2(x_pct, 186), pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 5, Color(0, 0, 0, 0.85))
	_ss(Vector2(x_pct, 186), pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.92, 0.65))
	draw_rect(Rect2(px, 194, 318, 9), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(px, 194, 318 * clampf(float(xp_atual) / float(xp_prox), 0, 1), 9), Color(1, 0.8, 0.3))
	# moedas à direita, na linha do nível
	var txt_moedas := "%s moedas" % _numero(_moedas())
	var w_moedas := fonte.get_string_size(txt_moedas, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	var y_moedas := 184.0
	var fim_pct := x_pct + fonte.get_string_size(pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 10.0
	if px + 318 - w_moedas < fim_pct:
		y_moedas = 252.0   # muitas moedas: vai para a linha de baixo, sem cobrir o nível
	_so(Vector2(px + 318 - w_moedas, y_moedas), txt_moedas, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, 0.85))
	_ss(Vector2(px + 318 - w_moedas, y_moedas), txt_moedas, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 0.82, 0.35))
	var linha_xp := "XP %s / %s" % [_numero(p.xp), _numero(Data.xp_para_nivel(p.nivel + 1))]
	_so(Vector2(px, 226), linha_xp, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color(0, 0, 0, 0.85))
	_ss(Vector2(px, 226), linha_xp, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.95, 0.95, 0.95))
	# tarefas ativas
	var y_tarefa := 256.0 if y_moedas < 200.0 else 282.0
	for tipo_t in main.tasks_recentes:
		var t: Dictionary = main.task_de(tipo_t)
		var texto_t := "Task %s %d/%d" % [Data.INIMIGOS[tipo_t]["nome"], t["feitos"], Data.etapa_task(int(t["etapa"]))]
		_so(Vector2(22, y_tarefa), texto_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.85))
		_ss(Vector2(22, y_tarefa), texto_t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.6, 1, 0.65))
		y_tarefa += 25.0
	# loot pego (pequeno, embaixo das tasks)
	_desenhar_loot(y_tarefa + 12.0)
	# contador de FPS (para medir no celular)
	_ss(Vector2(22, 152), "FPS %d" % Engine.get_frames_per_second(), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.45))
	# chefe
	var chefe: Node2D = main.chefe_em_combate()
	if chefe:
		var largura := minf(560.0, size.x - 760.0)
		var pos := Vector2((size.x - largura) / 2.0, size.y - 40)
		var cor_b: Color = chefe.def.get("cor", Color(0.8, 0.25, 0.15)) if chefe.def.get("boss", false) else Color(0.8, 0.25, 0.15)
		_texto_centro(Vector2(size.x / 2.0, pos.y - 16), "%s  ·  %s / %s" % [chefe.def["nome"], _numero(int(chefe.vida)), _numero(int(chefe.vida_max))], 22, cor_b.lightened(0.2))
		draw_rect(Rect2(pos - Vector2(2, 2), Vector2(largura + 4, 18)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(pos, Vector2(largura * chefe.vida / chefe.vida_max, 14)), cor_b)
	# aviso de item melhor (toque para equipar)
	_desenhar_aviso()
	# mensagens
	var y := maxf(170.0, size.y * 0.28)
	if rect_aviso.size.x > 0.0:
		y = maxf(y, rect_aviso.end.y + 26.0)
	for m in mensagens:
		var cor: Color = m[1]
		cor.a = clampf(m[2], 0.0, 1.0)
		_texto_centro(Vector2(size.x / 2.0, y), m[0], 20, cor, size.x - 200)
		y += 28
	# faixa com o nome da região
	if t_banner > 0.0 and not morte_ativa:
		var alfa := clampf(t_banner, 0.0, 1.0) * clampf((3.0 - t_banner) * 3.0, 0.0, 1.0)
		var yb := size.y * 0.2
		draw_rect(Rect2(size.x / 2.0 - 230, yb - 30, 460, 44), Color(0, 0, 0, 0.45 * alfa))
		_texto_centro(Vector2(size.x / 2.0, yb - 8), regiao_banner, 30, Color(1, 0.9, 0.7, alfa), 460)
	# seta até o destino marcado no mapa
	if destino_mapa != Vector2.INF and not morte_ativa:
		var tela_j: Vector2 = get_viewport().canvas_transform * main.player.global_position
		var dir_d: Vector2 = (destino_mapa - main.player.global_position).normalized()
		var ponta := tela_j + dir_d * 78.0
		var seta := PackedVector2Array([ponta + dir_d * 14.0, ponta + dir_d.rotated(2.4) * 12.0, ponta + dir_d.rotated(-2.4) * 12.0])
		draw_colored_polygon(seta, Color(0, 0, 0, 0.6))
		draw_colored_polygon(PackedVector2Array([ponta + dir_d * 11.0, ponta + dir_d.rotated(2.4) * 9.0, ponta + dir_d.rotated(-2.4) * 9.0]), Color(1, 0.35, 0.3))
		var metros := int(main.player.global_position.distance_to(destino_mapa) / 20.0)
		_texto_centro(ponta + dir_d * 30.0, "%d m" % metros, 14, Color(1, 0.85, 0.75), 120)
	# dica de interação
	var dica := texto_usar
	if dica != "USAR" and not morte_ativa:
		_texto_centro(Vector2(size.x / 2.0, size.y * 0.62), "Toque em %s" % dica, 20, Color(1, 0.9, 0.6))
	# joystick
	if dedo_joystick != -1:
		draw_circle(base_joystick, RAIO_JOYSTICK, Color(1, 1, 1, 0.08))
		draw_arc(base_joystick, RAIO_JOYSTICK, 0, TAU, 48, Color(1, 1, 1, 0.3), 3.0, true)
		draw_circle(base_joystick + p.entrada * RAIO_JOYSTICK, 32, Color(1, 1, 1, 0.35))
	else:
		var c := Vector2(170, size.y - 160)
		draw_arc(c, RAIO_JOYSTICK, 0, TAU, 48, Color(1, 1, 1, 0.12), 3.0, true)
		_texto_centro(c, "mover", 16, Color(1, 1, 1, 0.25), 200)
	# botões (numa textura pronta: eram ~280 chamadas de desenho por quadro)
	_botoes_no_quadro()
	_soltar_textos()
	if mapa_aberto:
		_mapa_inteiro()
		return
	# tela de morte
	if morte_ativa:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0, 0, minf(0.85, t_morte * 0.8)))
		_texto_centro(Vector2(size.x / 2.0, size.y * 0.3), "VOCÊ MORREU", 64, Color(0.85, 0.15, 0.1), size.x)
		var linhas := texto_morte.split("\n")
		for i in linhas.size():
			_texto_centro(Vector2(size.x / 2.0, size.y * 0.45 + i * 32), linhas[i], 22, Color(0.95, 0.85, 0.8), size.x)
		if t_morte > 1.5:
			_texto_centro(Vector2(size.x / 2.0, size.y * 0.8), "Toque para renascer na última fogueira", 22, Color(1, 1, 1, 0.7 + 0.3 * sin(t_morte * 4.0)), size.x)
