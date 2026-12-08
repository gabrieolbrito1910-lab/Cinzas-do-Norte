extends Node2D
## Bola de fogo do jogador.

var main: Node
var direcao := Vector2.RIGHT
var dano := 10
var velocidade := 470.0
var percorrido := 0.0
var alcance := 560.0
var rastro: Array = []


func _physics_process(delta: float) -> void:
	var passo := direcao * velocidade * delta
	position += passo
	percorrido += passo.length()
	rastro.push_front(global_position)
	if rastro.size() > 6:
		rastro.pop_back()
	for e in get_tree().get_nodes_in_group("inimigos"):
		if global_position.distance_to(e.global_position) <= e.raio + 8.0:
			e.receber_dano(dano, global_position - direcao * 30.0)
			queue_free()
			return
	if percorrido >= alcance:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for i in rastro.size():
		var p: Vector2 = rastro[i] - global_position
		draw_circle(p, 7.0 - i, Color(1, 0.45, 0.1, 0.5 - i * 0.07))
	draw_circle(Vector2.ZERO, 8, Color(1, 0.5, 0.15))
	draw_circle(Vector2.ZERO, 4, Color(1, 0.9, 0.5))
