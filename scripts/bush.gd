extends Node2D
## Arbusto com frutas. Colher dá comida; as frutas crescem de novo depois de um tempo.

const TEMPO_CRESCER := 90.0

var com_frutas := true
var t_crescer := 0.0


func _process(delta: float) -> void:
	if not com_frutas:
		t_crescer -= delta
		if t_crescer <= 0.0:
			com_frutas = true
			queue_redraw()


func colher() -> int:
	if not com_frutas:
		return 0
	com_frutas = false
	t_crescer = TEMPO_CRESCER
	queue_redraw()
	return randi_range(2, 3)


func _draw() -> void:
	draw_circle(Vector2(3, 5), 15, Color(0, 0, 0, 0.25))
	draw_circle(Vector2.ZERO, 15, Color(0.2, 0.33, 0.2))
	draw_circle(Vector2(-4, -4), 8, Color(0.25, 0.4, 0.24))
	if com_frutas:
		for p: Vector2 in [Vector2(-6, 2), Vector2(5, -5), Vector2(4, 6), Vector2(-2, -8)]:
			draw_circle(p, 3, Color(0.8, 0.2, 0.45))
