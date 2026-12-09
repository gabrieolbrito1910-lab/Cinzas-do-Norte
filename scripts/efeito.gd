extends Node2D
## Efeito rápido de magia em área: anel que se expande e some (giro, explosão, chuva, golpe).

var raio := 100.0
var cor := Color.WHITE
var tipo := "giro"
var tempo := 0.0
const DURACAO := 0.35


func _process(delta: float) -> void:
	tempo += delta
	if tempo >= DURACAO:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var k := tempo / DURACAO
	var r := raio * (0.35 + 0.65 * k)
	var a := 1.0 - k
	match tipo:
		"giro":
			draw_circle(Vector2.ZERO, r, Color(cor, 0.12 * a))
			for i in 3:
				var ini := k * TAU * 1.5 + i * TAU / 3.0
				draw_arc(Vector2.ZERO, r * (0.8 + i * 0.08), ini, ini + 1.6, 14, Color(cor, 0.8 * a), 4.0)
		"chuva":
			draw_circle(Vector2.ZERO, raio, Color(cor, 0.15 * a))
			draw_arc(Vector2.ZERO, raio, 0, TAU, 28, Color(cor, 0.7 * a), 2.0)
			for i in 9:
				var p := Vector2.from_angle(i * 2.4) * raio * fmod(i * 0.37, 1.0)
				draw_line(p + Vector2(-6, -30) * (1.0 - k), p, Color(cor, 0.9 * a), 2.0)
		_:
			draw_circle(Vector2.ZERO, r, Color(cor, 0.22 * a))
			draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(cor, 0.9 * a), 3.0)
