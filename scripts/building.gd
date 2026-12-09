extends StaticBody2D
## Construções de madeira: casa (serve para descansar, como a fogueira) e cerca.
## Usado nas vilas prontas e no que o jogador constrói.

const TAMANHOS := {"casa": Vector2(150, 110), "cerca": Vector2(76, 14)}
const CUSTO := {"casa": 40, "cerca": 4, "fogueira": 12}
const NOMES := {"casa": "Casa de madeira", "cerca": "Cerca", "fogueira": "Fogueira"}

var tipo := "casa"
var angulo := 0.0          # cercas podem girar
var do_jogador := false
var semente := 0.0


func configurar(tipo_: String, pos: Vector2, ang: float = 0.0, do_jogador_: bool = false) -> void:
	tipo = tipo_
	position = pos
	angulo = ang
	do_jogador = do_jogador_
	semente = pos.x * 0.11 + pos.y * 0.07


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var forma := CollisionShape2D.new()
	var caixa := RectangleShape2D.new()
	caixa.size = TAMANHOS[tipo]
	forma.shape = caixa
	forma.rotation = angulo
	add_child(forma)
	add_to_group("construcoes")


## Onde o jogador fica para "entrar" (descansar) na casa.
func ponto_porta() -> Vector2:
	return global_position + Vector2(0, TAMANHOS["casa"].y / 2.0 + 24.0)


func _draw() -> void:
	match tipo:
		"casa":
			_casa()
		"cerca":
			_cerca()


func _casa() -> void:
	var t: Vector2 = TAMANHOS["casa"]
	var r := Rect2(-t / 2.0, t)
	var madeira := Color(0.46, 0.31, 0.18)
	var telhado_n := Color(0.5, 0.27, 0.18)
	var telhado_s := Color(0.4, 0.21, 0.14)
	if fmod(semente, 3.0) > 2.0:
		telhado_n = Color(0.38, 0.34, 0.3)
		telhado_s = Color(0.3, 0.27, 0.24)
	# sombra
	draw_rect(Rect2(r.position + Vector2(10, 12), r.size), Color(0, 0, 0, 0.3))
	# parede da frente (aparece embaixo do telhado) com porta e janelas
	var frente := Rect2(Vector2(r.position.x + 6, r.end.y - 6), Vector2(t.x - 12, 24))
	draw_rect(frente, madeira)
	for k in 6:
		var x := frente.position.x + k * frente.size.x / 6.0
		draw_line(Vector2(x, frente.position.y), Vector2(x, frente.end.y), madeira.darkened(0.25), 1.5)
	draw_rect(Rect2(Vector2(-12, frente.position.y + 2), Vector2(24, 22)), Color(0.22, 0.14, 0.08))
	draw_circle(Vector2(7, frente.position.y + 14), 1.8, Color(0.85, 0.75, 0.4))
	for lado: float in [-1.0, 1.0]:
		var jan := Rect2(Vector2(lado * 45 - 9, frente.position.y + 5), Vector2(18, 12))
		draw_rect(jan, Color(0.95, 0.8, 0.45))
		draw_rect(jan, Color(0.25, 0.16, 0.1), false, 2.0)
	# telhado de duas águas: metade norte mais clara, sul mais escura
	draw_rect(Rect2(r.position - Vector2(6, 6), Vector2(t.x + 12, t.y / 2.0 + 6)), telhado_n)
	draw_rect(Rect2(Vector2(r.position.x - 6, 0), Vector2(t.x + 12, t.y / 2.0 + 6)), telhado_s)
	for k in range(1, 6):
		var y := r.position.y - 6 + k * (t.y + 12) / 6.0
		draw_line(Vector2(r.position.x - 6, y), Vector2(r.end.x + 6, y), Color(0, 0, 0, 0.18), 2.0)
	draw_line(Vector2(r.position.x - 6, 0), Vector2(r.end.x + 6, 0), telhado_n.lightened(0.2), 4.0)
	draw_rect(Rect2(r.position - Vector2(6, 6), Vector2(t.x + 12, t.y + 12)), Color(0.15, 0.09, 0.06), false, 3.0)
	# chaminé
	var chamine := Rect2(Vector2(r.end.x - 40, r.position.y + 8), Vector2(18, 18))
	draw_rect(chamine, Color(0.45, 0.42, 0.42))
	draw_rect(chamine, Color(0.2, 0.18, 0.18), false, 2.0)
	draw_rect(chamine.grow(-5), Color(0.1, 0.08, 0.08))
	if do_jogador:
		draw_circle(Vector2(r.position.x + 14, r.position.y + 14), 5, Color(1, 0.8, 0.3, 0.9))


func _cerca() -> void:
	draw_set_transform(Vector2.ZERO, angulo, Vector2.ONE)
	var t: Vector2 = TAMANHOS["cerca"]
	var madeira := Color(0.5, 0.35, 0.2)
	draw_rect(Rect2(Vector2(-t.x / 2.0 + 3, 4), Vector2(t.x, 6)), Color(0, 0, 0, 0.25))
	draw_line(Vector2(-t.x / 2.0, -3), Vector2(t.x / 2.0, -3), madeira, 4.0)
	draw_line(Vector2(-t.x / 2.0, 3), Vector2(t.x / 2.0, 3), madeira, 4.0)
	for k in 4:
		var x := -t.x / 2.0 + 4 + k * (t.x - 8) / 3.0
		draw_circle(Vector2(x, 0), 5.0, madeira.darkened(0.3))
		draw_circle(Vector2(x, 0), 3.6, madeira.lightened(0.1))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
