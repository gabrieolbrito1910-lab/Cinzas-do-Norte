extends Node2D
## Números/textos que sobem e somem (dano, nível, etc.), todos desenhados por UM nó só.
## Antes cada número era um Label (nó novo, fonte com contorno, tween): numa onda grande
## eram 60–120 Labels vivos e dezenas criados por segundo, o que pesava no celular.
## Máximo de MAX_TEXTOS na tela: quando passa, os mais velhos somem primeiro.
##
## Tipos com selo (11/12, dono: "todo benefício novo tem de ser sinalizado"):
##  critico     número grande dentro de uma estrela laranja, com "CRÍTICO" em cima, dá um pulo ao aparecer
##  roubo_vida  coração vermelho + "+N" verde        roubo_mana  gota azul + "+N" azul
##  folego      raio amarelo + "+N" amarelo          esquiva     risco de vento + "ESQUIVOU"
##  ouro        estrela dourada girando (fragmento dourado)

const DURACAO := 0.8
const SUBIDA := 40.0
const MAX_TEXTOS := 40
const TAMANHO := 20
const CONTORNO_PX := 5
const DURACAO_TIPO := {"critico": 1.1, "ouro": 1.8, "esquiva": 0.9}
const TAMANHO_TIPO := {"critico": 30, "ouro": 22, "roubo_vida": 17, "roubo_mana": 17, "folego": 17, "esquiva": 19}

var main: Node
var textos: Array = []   # [texto, posição inicial, cor, tempo, deslocamento x, tipo]
var fonte: Font


func _ready() -> void:
	z_index = 50
	fonte = ThemeDB.fallback_font


func adicionar(texto: String, pos: Vector2, cor: Color, tipo := "") -> void:
	if textos.size() >= MAX_TEXTOS:
		# tira o mais velho, mas um crítico/ouro só sai se não houver outro comum para tirar
		var i := 0
		for k in textos.size():
			if textos[k][5] == "":
				i = k
				break
		textos.remove_at(i)
	var dx := randf_range(-8.0, 8.0)
	if tipo in ["roubo_vida", "roubo_mana", "folego"]:
		dx = 26.0 if tipo == "roubo_vida" else (-26.0 if tipo == "roubo_mana" else 0.0)
	textos.append([texto, pos, cor, 0.0, dx, tipo])
	set_process(true)


func quantos() -> int:
	return textos.size()


func quantos_tipo(tipo: String) -> int:
	var n := 0
	for t in textos:
		if t[5] == tipo:
			n += 1
	return n


func _process(delta: float) -> void:
	if textos.is_empty():
		set_process(false)
		queue_redraw()
		return
	for t in textos:
		t[3] += delta
	textos = textos.filter(func(t): return t[3] < float(DURACAO_TIPO.get(t[5], DURACAO)))
	queue_redraw()


func _draw() -> void:
	var achat: float = main.achatamento if main else 1.0
	var escala := Vector2(1.0, 1.0 / achat)
	for t in textos:
		var tipo: String = t[5]
		var dur: float = DURACAO_TIPO.get(tipo, DURACAO)
		var u: float = t[3] / dur
		var alfa := 1.0 if t[3] < dur * 0.4 else clampf(1.0 - (t[3] - dur * 0.4) / (dur * 0.6), 0.0, 1.0)
		var cor: Color = t[2]
		var tam: int = TAMANHO_TIPO.get(tipo, TAMANHO)
		var pulo := 1.0
		if tipo == "critico":
			pulo = 1.0 + 0.6 * clampf(1.0 - t[3] / 0.14, 0.0, 1.0)   # aparece grande e encolhe
		var largura := fonte.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		draw_set_transform(t[1] + Vector2(t[4], -SUBIDA * u), 0.0, escala * pulo)
		var base := Vector2(-largura * 0.5, tam * 0.35)
		match tipo:
			"critico":
				_estrela(Vector2(0, -2), largura * 0.5 + 16.0, 12, Color(1.0, 0.45, 0.05, 0.85 * alfa), Color(1.0, 0.9, 0.3, alfa), t[3] * 2.0)
				var rot := "CRÍTICO"
				var lr := fonte.get_string_size(rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
				var pr := Vector2(-lr * 0.5, -tam * 0.75)
				draw_string_outline(fonte, pr, rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, alfa))
				draw_string(fonte, pr, rot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.95, 0.5, alfa))
			"ouro":
				_estrela(Vector2(-largura * 0.5 - 14.0, -2), 11.0, 5, Color(1.0, 0.84, 0.22, alfa), Color(1, 1, 0.8, alfa), t[3] * 4.0)
			"roubo_vida":
				_coracao(Vector2(-largura * 0.5 - 11.0, -1), 7.0, Color(0.95, 0.2, 0.25, alfa))
			"roubo_mana":
				_gota(Vector2(-largura * 0.5 - 10.0, -1), 7.0, Color(0.3, 0.55, 1.0, alfa))
			"folego":
				_raio(Vector2(-largura * 0.5 - 10.0, -1), 8.0, Color(1.0, 0.9, 0.2, alfa))
			"esquiva":
				for k in 3:
					var y := -6.0 + k * 6.0
					draw_line(Vector2(-largura * 0.5 - 26.0 + k * 4.0, y), Vector2(-largura * 0.5 - 6.0, y), Color(0.75, 0.95, 1.0, alfa * (0.9 - k * 0.2)), 2.5)
		draw_string_outline(fonte, base, t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, CONTORNO_PX, Color(0, 0, 0, alfa))
		draw_string(fonte, base, t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(cor, cor.a * alfa))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _estrela(c: Vector2, r: float, pontas: int, cor: Color, borda: Color, giro: float) -> void:
	var pts := PackedVector2Array()
	for k in pontas * 2:
		var rr := r if k % 2 == 0 else r * 0.62
		pts.append(c + Vector2.from_angle(giro + k * PI / pontas) * Vector2(rr, rr * 0.72))
	draw_colored_polygon(pts, cor)
	pts.append(pts[0])
	draw_polyline(pts, borda, 2.0)


func _coracao(c: Vector2, r: float, cor: Color) -> void:
	draw_circle(c + Vector2(-r * 0.45, -r * 0.25), r * 0.55, cor)
	draw_circle(c + Vector2(r * 0.45, -r * 0.25), r * 0.55, cor)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.98, -r * 0.05), c + Vector2(r * 0.98, -r * 0.05), c + Vector2(0, r * 0.95)]), cor)


func _gota(c: Vector2, r: float, cor: Color) -> void:
	draw_circle(c + Vector2(0, r * 0.25), r * 0.62, cor)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(-r * 0.6, r * 0.15), c + Vector2(r * 0.6, r * 0.15)]), cor)


func _raio(c: Vector2, r: float, cor: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.25, -r), c + Vector2(-r * 0.5, r * 0.15), c + Vector2(0, r * 0.15),
		c + Vector2(-r * 0.25, r), c + Vector2(r * 0.5, -r * 0.15), c + Vector2(0, -r * 0.15)]), cor)
