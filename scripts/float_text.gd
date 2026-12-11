extends Node2D
## Números/textos que sobem e somem (dano, nível, etc.), todos desenhados por UM nó só.
## Antes cada número era um Label (nó novo, fonte com contorno, tween): numa onda grande
## eram 60–120 Labels vivos e dezenas criados por segundo, o que pesava no celular.
## Máximo de MAX_TEXTOS na tela: quando passa, os mais velhos somem primeiro.

const DURACAO := 0.8
const SUBIDA := 40.0
const MAX_TEXTOS := 40
const TAMANHO := 20
const CONTORNO_PX := 5

var main: Node
var textos: Array = []   # [texto, posição inicial, cor, tempo, deslocamento x]
var fonte: Font


func _ready() -> void:
	z_index = 50
	fonte = ThemeDB.fallback_font


func adicionar(texto: String, pos: Vector2, cor: Color) -> void:
	if textos.size() >= MAX_TEXTOS:
		textos.pop_front()
	textos.append([texto, pos, cor, 0.0, randf_range(-8.0, 8.0)])
	set_process(true)


func quantos() -> int:
	return textos.size()


func _process(delta: float) -> void:
	if textos.is_empty():
		set_process(false)
		queue_redraw()
		return
	for t in textos:
		t[3] += delta
	textos = textos.filter(func(t): return t[3] < DURACAO)
	queue_redraw()


func _draw() -> void:
	var achat: float = main.achatamento if main else 1.0
	var escala := Vector2(1.0, 1.0 / achat)
	for t in textos:
		var u: float = t[3] / DURACAO
		var alfa := 1.0 if t[3] < 0.3 else clampf(1.0 - (t[3] - 0.3) / (DURACAO - 0.3), 0.0, 1.0)
		var cor: Color = t[2]
		var largura := fonte.get_string_size(t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO).x
		draw_set_transform(t[1] + Vector2(t[4], -SUBIDA * u), 0.0, escala)
		var base := Vector2(-largura * 0.5, TAMANHO * 0.35)
		draw_string_outline(fonte, base, t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO, CONTORNO_PX, Color(0, 0, 0, alfa))
		draw_string(fonte, base, t[0], HORIZONTAL_ALIGNMENT_LEFT, -1, TAMANHO, Color(cor, cor.a * alfa))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
