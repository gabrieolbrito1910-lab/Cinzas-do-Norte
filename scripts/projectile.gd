extends Node2D
## Projéteis do jogador: bola de fogo (magia), flecha (arco) e orbe (cajado).

const Visual = preload("res://scripts/visual.gd")

const VELOCIDADES := {"fogo": 470.0, "flecha": 680.0, "orbe": 520.0}

var main: Node
var tipo := "fogo"
var direcao := Vector2.RIGHT
var dano := 10
var alcance := 560.0
var percorrido := 0.0
var rastro: Array = []
var tempo := 0.0


func _physics_process(delta: float) -> void:
	tempo += delta
	var passo := direcao * float(VELOCIDADES.get(tipo, 470.0)) * delta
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
	match tipo:
		"flecha":
			Visual.flecha(self, -direcao * 14.0, direcao, 1.0)
		"orbe":
			for i in rastro.size():
				var p: Vector2 = rastro[i] - global_position
				draw_circle(p, 5.0 - i * 0.7, Color(0.5, 0.75, 1.0, 0.4 - i * 0.06))
			draw_circle(Vector2.ZERO, 9, Color(0.5, 0.75, 1.0, 0.25))
			draw_circle(Vector2.ZERO, 5, Color(0.6, 0.85, 1.0))
			draw_circle(Vector2(-1.5, -1.5), 2, Color(1, 1, 1, 0.9))
		_:
			for i in rastro.size():
				var p: Vector2 = rastro[i] - global_position
				draw_circle(p, 7.0 - i, Color(1, 0.45, 0.1, 0.5 - i * 0.07))
			draw_circle(Vector2.ZERO, 8, Color(1, 0.5, 0.15))
			draw_circle(Vector2.ZERO, 4, Color(1, 0.9, 0.5))
