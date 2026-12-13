extends PanelContainer
## Microfone do desenvolvedor: o dono dita (pelo microfone do teclado do celular) comentários e ideias
## enquanto joga. Cada nota guarda o contexto (onde estava, nível, arma, hora, versão).
## As notas ficam salvas no aparelho e podem ser enviadas como issue no GitHub
## (o navegador abre com tudo preenchido) ou copiadas para colar no chat.
##
## Não grava áudio: o áudio ficaria preso no celular. O ditado do teclado já vira texto.

const ARQUIVO := "user://notas_dev.json"
const REPOSITORIO := "https://github.com/gabrieolbrito1910-lab/Cinzas-do-Norte"
const ETIQUETA := "nota-dev"
const ETIQUETA_DIAG := "diagnostico"
const LIMITE_URL := 7000   # tamanho máximo do corpo já codificado no endereço

var main: Node
var notas: Array = []   # {texto, contexto, data, enviada}
var caixa: TextEdit
var lista: VBoxContainer
var rolagem: ScrollContainer
var aviso: Label
var arrastou := false
var arrasto := 0.0
var arrastando := false


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.08, 0.1, 0.12, 0.97)
	estilo.border_color = Color(0.4, 0.8, 1.0)
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(12)
	estilo.set_content_margin_all(14)
	add_theme_stylebox_override("panel", estilo)
	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	add_child(coluna)
	var titulo := Label.new()
	titulo.text = "MICROFONE DO DESENVOLVEDOR"
	titulo.add_theme_font_size_override("font_size", 22)
	titulo.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
	coluna.add_child(titulo)
	var dica := Label.new()
	dica.text = "Toque na caixa e use o microfone do teclado para falar. O lugar, o nível, a arma e o FPS vão junto com a nota. O relatório de lag e de XP/h das hunts vai junto ao enviar."
	dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dica.add_theme_font_size_override("font_size", 14)
	dica.add_theme_color_override("font_color", Color(1, 1, 1, 0.65))
	coluna.add_child(dica)
	caixa = TextEdit.new()
	caixa.custom_minimum_size = Vector2(0, 110)
	caixa.placeholder_text = "Ex.: o lobo está batendo forte demais no nível 3..."
	caixa.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	caixa.add_theme_font_size_override("font_size", 18)
	coluna.add_child(caixa)
	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 8)
	coluna.add_child(botoes)
	_botao(botoes, "Salvar nota", salvar_nota_da_caixa, Color(0.5, 1, 0.6))
	_botao(botoes, "Enviar ao GitHub", enviar_github, Color(0.5, 0.85, 1.0))
	_botao(botoes, "Copiar tudo", copiar_tudo, Color(1, 0.9, 0.6))
	_botao(botoes, "Fechar", fechar, Color(1, 1, 1))
	aviso = Label.new()
	aviso.add_theme_font_size_override("font_size", 14)
	aviso.add_theme_color_override("font_color", Color(1, 0.85, 0.5))
	coluna.add_child(aviso)
	rolagem = ScrollContainer.new()
	rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	lista = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 6)
	rolagem.add_child(lista)
	carregar()


func _botao(pai: Control, texto: String, acao: Callable, cor: Color) -> void:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", cor)
	b.pressed.connect(acao)
	pai.add_child(b)


# ---------- abrir e fechar ----------

func abrir() -> void:
	var tela: Vector2 = get_parent().size
	# fica na metade de cima: o teclado do celular ocupa a de baixo
	size = Vector2(minf(900.0, tela.x - 40.0), tela.y * 0.62)
	position = Vector2((tela.x - size.x) / 2.0, 12)
	visible = true
	get_tree().paused = true
	aviso.text = _texto_pendentes()
	_atualizar_lista()
	caixa.grab_focus()


func fechar() -> void:
	# não perde o que foi ditado sem salvar
	if caixa.text.strip_edges() != "":
		salvar_nota_da_caixa()
	caixa.release_focus()
	visible = false
	get_tree().paused = false


# ---------- notas ----------

func contexto() -> String:
	var p: Node = main.player
	var w: Node = main.world
	var pos: Vector2 = p.global_position
	var lugar: String = main.diag.lugar_de(pos) if main.diag else w.nome_regiao(pos)
	var fps: int = main.diag.fps_agora() if main.diag else int(Engine.get_frames_per_second())
	return "%s em (%d, %d) · nível %d · %s · vida %d/%d · %d FPS · versão %s" % [
		lugar, int(pos.x), int(pos.y), p.nivel, Data.nome_item(p.arma_id()),
		int(p.vida), int(p.vida_max()), fps, ProjectSettings.get_setting("application/config/version", "?")]


func adicionar_nota(texto: String) -> Dictionary:
	var nota := {
		"texto": texto.strip_edges(),
		"contexto": contexto(),
		"data": Time.get_datetime_string_from_system(false, true),
		"enviada": false,
	}
	notas.append(nota)
	salvar_arquivo()
	return nota


func salvar_nota_da_caixa() -> void:
	var texto := caixa.text.strip_edges()
	if texto == "":
		aviso.text = "A caixa está vazia. Toque nela e fale pelo microfone do teclado."
		return
	adicionar_nota(texto)
	caixa.text = ""
	aviso.text = "Nota salva. " + _texto_pendentes()
	_atualizar_lista()


func pendentes() -> Array:
	return notas.filter(func(n): return not n["enviada"])


func _texto_pendentes() -> String:
	var n := pendentes().size()
	var txt := "Nenhuma nota esperando envio." if n == 0 else "%d nota%s esperando envio." % [n, "" if n == 1 else "s"]
	if main and main.diag:
		txt += " " + main.diag.resumo()
	return txt


## Texto em Markdown com as notas (todas ou só as não enviadas).
func texto_markdown(so_pendentes: bool) -> String:
	var linhas: Array = []
	for n in (pendentes() if so_pendentes else notas):
		linhas.append("### %s\n%s\n\n_%s_\n" % [String(n["data"]).replace("T", " "), n["texto"], n["contexto"]])
	return "\n".join(linhas)


## Endereço do GitHub para abrir uma issue já preenchida com as notas pendentes.
## Junta as notas pendentes e o relatório do diagnóstico (encolhe o relatório até caber no endereço).
func url_github() -> String:
	var lista_p := pendentes()
	var data := Time.get_datetime_string_from_system(false, true).replace("T", " ").substr(0, 16)
	var titulo := ("Notas do desenvolvedor — %s (%d)" % [data, lista_p.size()]) if not lista_p.is_empty() else "Diagnóstico — " + data
	var notas_txt := ""
	if not lista_p.is_empty():
		notas_txt = "Notas ditadas no jogo pelo microfone do desenvolvedor.\n\n" + texto_markdown(true)
		if notas_txt.length() > 4000:
			notas_txt = notas_txt.substr(0, 4000) + "\n\n(continua: use \"Copiar tudo\" para o resto)"
	var corpo := notas_txt
	var etiquetas := ETIQUETA
	if main and main.diag and main.diag.tem_dados():
		etiquetas += "," + ETIQUETA_DIAG
		for nivel in [[8, 15, 12], [5, 10, 8], [3, 8, 6], [2, 5, 4], [1, 3, 3], [0, 2, 2]]:
			corpo = notas_txt + "\n\n" + main.diag.relatorio(nivel[0], nivel[1], nivel[2])
			if corpo.uri_encode().length() <= LIMITE_URL:
				break
		if corpo.uri_encode().length() > LIMITE_URL:
			corpo = notas_txt + "\n\n(relatório grande demais: use \"Copiar tudo\")"
	return "%s/issues/new?labels=%s&title=%s&body=%s" % [REPOSITORIO, etiquetas, titulo.uri_encode(), corpo.uri_encode()]


func enviar_github() -> void:
	if caixa.text.strip_edges() != "":
		salvar_nota_da_caixa()
	var tem_diag: bool = main != null and main.diag != null and main.diag.tem_dados()
	if pendentes().is_empty() and not tem_diag:
		aviso.text = "Não há notas novas nem relatório para enviar."
		return
	var erro := OS.shell_open(url_github())
	if erro != OK:
		aviso.text = "Não consegui abrir o navegador. Use \"Copiar tudo\" e cole no chat."
		return
	for n in notas:
		n["enviada"] = true
	salvar_arquivo()
	if tem_diag:
		main.diag.zerar()
	aviso.text = "O GitHub abriu com as notas e o relatório: confira e toque em \"Submit new issue\"."
	_atualizar_lista()


func copiar_tudo() -> void:
	if caixa.text.strip_edges() != "":
		salvar_nota_da_caixa()
	var texto := texto_markdown(false)
	if main and main.diag and main.diag.tem_dados():
		texto += "\n\n" + main.diag.relatorio(40, 40, 30)
	DisplayServer.clipboard_set(texto)
	aviso.text = "Copiei %d nota%s. É só colar no chat." % [notas.size(), "" if notas.size() == 1 else "s"]


func apagar(nota: Dictionary) -> void:
	notas.erase(nota)
	salvar_arquivo()
	_atualizar_lista()


# ---------- arquivo ----------

func salvar_arquivo() -> void:
	var arq := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify(notas, "\t"))


func carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO):
		return
	var dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(dados) == TYPE_ARRAY:
		notas = []
		for n in dados:
			if typeof(n) == TYPE_DICTIONARY and n.has("texto"):
				notas.append({"texto": String(n["texto"]), "contexto": String(n.get("contexto", "")),
					"data": String(n.get("data", "")), "enviada": bool(n.get("enviada", false))})


# ---------- lista na tela ----------

func _atualizar_lista() -> void:
	for filho in lista.get_children():
		filho.queue_free()
	if notas.is_empty():
		var vazio := Label.new()
		vazio.text = "Nenhuma nota ainda."
		vazio.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		lista.add_child(vazio)
		return
	for i in range(notas.size() - 1, -1, -1):
		var n: Dictionary = notas[i]
		var linha := HBoxContainer.new()
		var texto := Label.new()
		texto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texto.add_theme_font_size_override("font_size", 15)
		texto.text = "%s%s\n%s" % ["" if n["enviada"] else "● ", n["texto"], n["contexto"]]
		texto.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75) if n["enviada"] else Color(1, 1, 1))
		linha.add_child(texto)
		var apagar_b := Button.new()
		apagar_b.text = "Apagar"
		apagar_b.custom_minimum_size = Vector2(90, 44)
		var esta: Dictionary = n
		apagar_b.pressed.connect(func():
			if not arrastou:
				apagar(esta))
		linha.add_child(apagar_b)
		lista.add_child(linha)


## Rolar a lista arrastando em qualquer parte (chamado pelo HUD).
func input_rolagem(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			arrastou = false
			arrasto = 0.0
			arrastando = rolagem.get_global_rect().has_point(event.position)
		else:
			arrastando = false
	elif event is InputEventScreenDrag and arrastando:
		rolagem.scroll_vertical -= int(event.relative.y)
		arrasto += absf(event.relative.y)
		if arrasto > 12.0:
			arrastou = true
