extends Control
## Interface de toque: joystick flutuante (esquerda), botões de ação (direita),
## barras, mensagens, mochila e tela de morte. Aceita vários dedos ao mesmo tempo.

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


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fonte = ThemeDB.fallback_font
	_criar_mochila()


func _layout() -> void:
	var t := size
	botoes = [
		{"id": "atacar", "texto": "ATACAR", "centro": Vector2(t.x - 135, t.y - 135), "raio": 72.0, "cor": Color(0.85, 0.35, 0.25)},
		{"id": "esquivar", "texto": "ROLAR", "centro": Vector2(t.x - 285, t.y - 85), "raio": 48.0, "cor": Color(0.35, 0.6, 0.85)},
		{"id": "magia", "texto": "FOGO", "centro": Vector2(t.x - 105, t.y - 285), "raio": 44.0, "cor": Color(0.95, 0.55, 0.2)},
		{"id": "usar", "texto": _texto_usar(), "centro": Vector2(t.x - 250, t.y - 235), "raio": 42.0, "cor": Color(0.75, 0.75, 0.7)},
		{"id": "comer", "texto": "COMER", "centro": Vector2(t.x - 410, t.y - 70), "raio": 34.0, "cor": Color(0.85, 0.55, 0.3)},
		{"id": "pocao", "texto": "POÇÃO", "centro": Vector2(t.x - 400, t.y - 165), "raio": 34.0, "cor": Color(0.85, 0.25, 0.3)},
		{"id": "mochila", "texto": "MOCHILA", "centro": Vector2(t.x - 70, 70), "raio": 40.0, "cor": Color(0.65, 0.5, 0.35)},
	]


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
	return "USAR"


func mensagem(texto: String, cor: Color = Color(0.92, 0.92, 0.9)) -> void:
	mensagens.append([texto, cor, 6.0])
	if mensagens.size() > 5:
		mensagens.pop_front()


func _process(delta: float) -> void:
	var tela := get_viewport_rect().size
	if size != tela:
		position = Vector2.ZERO
		size = tela
	for m in mensagens:
		m[2] -= delta
	mensagens = mensagens.filter(func(m): return m[2] > 0.0)
	if morte_ativa:
		t_morte += delta
	elif not painel_mochila.visible:
		if toques.values().has("atacar"):
			main.player.atacar()
	_layout()
	queue_redraw()


# ---------- toque ----------

func _input(event: InputEvent) -> void:
	if morte_ativa:
		if event is InputEventScreenTouch and event.pressed and t_morte > 1.5:
			morte_ativa = false
			main.renascer()
			get_viewport().set_input_as_handled()
		return
	if painel_mochila.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_toque_inicio(event.index, event.position)
		else:
			_toque_fim(event.index)
	elif event is InputEventScreenDrag:
		if event.index == dedo_joystick:
			pos_joystick = event.position
			_atualizar_joystick()


func _toque_inicio(indice: int, pos: Vector2) -> void:
	for b in botoes:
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
			p.magia()
		"usar":
			main.interagir()
		"comer":
			p.comer()
		"pocao":
			p.usar_pocao()
		"mochila":
			alternar_mochila()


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
	estilo.bg_color = Color(0.1, 0.1, 0.12, 0.96)
	estilo.border_color = Color(0.55, 0.4, 0.25)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(18)
	painel_mochila.add_theme_stylebox_override("panel", estilo)
	add_child(painel_mochila)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	painel_mochila.add_child(coluna)
	var titulo := Label.new()
	titulo.text = "MOCHILA"
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", Color(1, 0.8, 0.5))
	coluna.add_child(titulo)
	rotulo_equip = Label.new()
	rotulo_equip.add_theme_font_size_override("font_size", 20)
	coluna.add_child(rotulo_equip)
	var rolagem := ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	lista_itens = VBoxContainer.new()
	lista_itens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista_itens.add_theme_constant_override("separation", 8)
	rolagem.add_child(lista_itens)
	var fechar := Button.new()
	fechar.text = "Fechar"
	fechar.custom_minimum_size = Vector2(0, 64)
	fechar.add_theme_font_size_override("font_size", 24)
	fechar.pressed.connect(alternar_mochila)
	coluna.add_child(fechar)


func alternar_mochila() -> void:
	painel_mochila.visible = not painel_mochila.visible
	get_tree().paused = painel_mochila.visible
	toques.clear()
	dedo_joystick = -1
	main.player.entrada = Vector2.ZERO
	if painel_mochila.visible:
		var largura := minf(720.0, size.x - 80.0)
		var altura := size.y - 60.0
		painel_mochila.size = Vector2(largura, altura)
		painel_mochila.position = (size - painel_mochila.size) / 2.0
		_atualizar_mochila()


func _atualizar_mochila() -> void:
	var p: Node = main.player
	var nome_armadura := "nenhuma" if p.armadura == "" else Data.nome_item(p.armadura)
	rotulo_equip.text = "Arma: %s (+%d)   ·   Armadura: %s (%d)" % [Data.nome_item(p.arma), p.dano_arma(), nome_armadura, p.defesa()]
	for filho in lista_itens.get_children():
		filho.queue_free()
	if p.mochila.is_empty():
		var vazio := Label.new()
		vazio.text = "Vazia. Cace monstros e colha frutas."
		vazio.add_theme_font_size_override("font_size", 22)
		lista_itens.add_child(vazio)
		return
	var ids: Array = p.mochila.keys()
	ids.sort()
	for id in ids:
		var item: Dictionary = Data.ITENS[id]
		var acao := ""
		match String(item["tipo"]):
			"comida":
				acao = "Comer"
			"pocao":
				acao = "Beber"
			"arma":
				acao = "Equipar (+%d)" % int(item["dano"])
			"armadura":
				acao = "Vestir (%d def)" % int(item["defesa"])
		var botao := Button.new()
		botao.custom_minimum_size = Vector2(0, 60)
		botao.add_theme_font_size_override("font_size", 22)
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.text = "  %dx %s%s" % [p.mochila[id], item["nome"], ("   →  " + acao) if acao != "" else ""]
		botao.add_theme_color_override("font_color", item["cor"])
		botao.disabled = acao == ""
		botao.pressed.connect(func():
			p.usar_item(id)
			_atualizar_mochila())
		lista_itens.add_child(botao)


# ---------- desenho ----------

func _barra(pos: Vector2, largura: float, valor: float, maximo: float, cor: Color, rotulo: String) -> void:
	var altura := 20.0
	draw_rect(Rect2(pos - Vector2(2, 2), Vector2(largura + 4, altura + 4)), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(pos, Vector2(largura, altura)), Color(cor, 0.2))
	draw_rect(Rect2(pos, Vector2(largura * clampf(valor / maximo, 0.0, 1.0), altura)), cor)
	draw_string_outline(fonte, pos + Vector2(8, 15), "%s  %d/%d" % [rotulo, int(ceil(valor)), int(maximo)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 4, Color(0, 0, 0, 0.8))
	draw_string(fonte, pos + Vector2(8, 15), "%s  %d/%d" % [rotulo, int(ceil(valor)), int(maximo)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1))


func _texto_centro(centro: Vector2, texto: String, tamanho: int, cor: Color, largura: float = 600.0) -> void:
	var pos := Vector2(centro.x - largura / 2.0, centro.y + tamanho * 0.35)
	draw_string_outline(fonte, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, 6, Color(0, 0, 0, 0.85))
	draw_string(fonte, pos, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, cor)


func _draw() -> void:
	if main == null or main.player == null:
		return
	var p: Node = main.player
	# barras principais
	_barra(Vector2(20, 20), 320, p.vida, p.vida_max(), Color(0.8, 0.18, 0.2), "VIDA")
	_barra(Vector2(20, 48), 320, p.mana, p.mana_max(), Color(0.25, 0.4, 0.9), "MANA")
	_barra(Vector2(20, 76), 320, p.stamina, p.stamina_max(), Color(0.55, 0.75, 0.25), "FÔLEGO")
	_barra(Vector2(20, 112), 154, p.fome, 100, Color(0.85, 0.5, 0.2) if p.fome > 25 else Color(1, 0.25, 0.1), "FOME")
	_barra(Vector2(186, 112), 154, p.sede, 100, Color(0.3, 0.7, 0.85) if p.sede > 25 else Color(1, 0.25, 0.1), "SEDE")
	# nível e XP
	var xp_atual: int = p.xp - Data.xp_para_nivel(p.nivel)
	var xp_prox: int = Data.xp_para_nivel(p.nivel + 1) - Data.xp_para_nivel(p.nivel)
	var px := size.x - 400
	draw_string_outline(fonte, Vector2(px, 52), "Nível %d" % p.nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 6, Color(0, 0, 0, 0.8))
	draw_string(fonte, Vector2(px, 52), "Nível %d" % p.nivel, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.85, 0.4))
	draw_rect(Rect2(px, 64, 250, 8), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(px, 64, 250 * clampf(float(xp_atual) / float(xp_prox), 0, 1), 8), Color(1, 0.8, 0.3))
	draw_string(fonte, Vector2(px, 92), "XP %d / %d" % [p.xp, Data.xp_para_nivel(p.nivel + 1)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.85, 0.85, 0.8))
	# chefe
	var chefe: Node2D = main.chefe_em_combate()
	if chefe:
		var largura := minf(560.0, size.x - 760.0)
		var pos := Vector2((size.x - largura) / 2.0, size.y - 40)
		_texto_centro(Vector2(size.x / 2.0, pos.y - 16), "Guardião das Cinzas", 22, Color(1, 0.7, 0.5))
		draw_rect(Rect2(pos - Vector2(2, 2), Vector2(largura + 4, 18)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(pos, Vector2(largura * chefe.vida / chefe.vida_max, 14)), Color(0.8, 0.25, 0.15))
	# mensagens
	var y := maxf(170.0, size.y * 0.28)
	for m in mensagens:
		var cor: Color = m[1]
		cor.a = clampf(m[2], 0.0, 1.0)
		_texto_centro(Vector2(size.x / 2.0, y), m[0], 20, cor, size.x - 200)
		y += 28
	# dica de interação
	var dica := _texto_usar()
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
	# botões
	var apertados: Array = toques.values()
	for b in botoes:
		var cor: Color = b["cor"]
		var raio: float = b["raio"]
		var apertado: bool = apertados.has(b["id"])
		var desativado := false
		if b["id"] == "magia" and p.mana < p.CUSTO_MAGIA:
			desativado = true
		if (b["id"] == "atacar" and p.stamina < p.CUSTO_ATAQUE) or (b["id"] == "esquivar" and p.stamina < p.CUSTO_ESQUIVA):
			desativado = true
		var alfa := 0.25 if desativado else (0.75 if apertado else 0.45)
		draw_circle(b["centro"], raio, Color(cor, alfa))
		draw_arc(b["centro"], raio, 0, TAU, 40, Color(cor.lightened(0.3), 0.9), 3.0, true)
		_texto_centro(b["centro"], b["texto"], 18 if raio > 40 else 14, Color(1, 1, 1, 0.95), raio * 2.4)
	# tela de morte
	if morte_ativa:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0, 0, minf(0.85, t_morte * 0.8)))
		_texto_centro(Vector2(size.x / 2.0, size.y * 0.3), "VOCÊ MORREU", 64, Color(0.85, 0.15, 0.1), size.x)
		var linhas := texto_morte.split("\n")
		for i in linhas.size():
			_texto_centro(Vector2(size.x / 2.0, size.y * 0.45 + i * 32), linhas[i], 22, Color(0.95, 0.85, 0.8), size.x)
		if t_morte > 1.5:
			_texto_centro(Vector2(size.x / 2.0, size.y * 0.8), "Toque para renascer na última fogueira", 22, Color(1, 1, 1, 0.7 + 0.3 * sin(t_morte * 4.0)), size.x)
