extends Node2D
## Fogueira: descansar recupera tudo, salva o jogo, vira o ponto de renascer
## e faz os inimigos voltarem.

var acesa := false
var t := 0.0


func _process(delta: float) -> void:
	t += delta
	# só anima o fogo quando está perto da câmera
	var camera := get_viewport().get_camera_2d()
	if camera and camera.get_screen_center_position().distance_squared_to(global_position) < 700.0 * 700.0:
		queue_redraw()


func _draw() -> void:
	var brilho := 0.5 + 0.5 * sin(t * 6.0) * sin(t * 2.3)
	if acesa:
		draw_circle(Vector2.ZERO, 70 + brilho * 6, Color(1, 0.5, 0.15, 0.08))
		draw_circle(Vector2.ZERO, 40 + brilho * 4, Color(1, 0.55, 0.2, 0.12))
	# pedras em volta
	for i in 7:
		draw_circle(Vector2.from_angle(TAU * i / 7.0) * 16.0, 5, Color(0.35, 0.35, 0.37))
	# lenha
	draw_line(Vector2(-10, 6), Vector2(10, -4), Color(0.35, 0.22, 0.12), 4.0)
	draw_line(Vector2(-10, -4), Vector2(10, 6), Color(0.35, 0.22, 0.12), 4.0)
	if acesa:
		draw_circle(Vector2(0, -3), 9 + brilho * 2, Color(0.95, 0.4, 0.1))
		draw_circle(Vector2(0, -5), 5 + brilho * 1.5, Color(1, 0.8, 0.3))
	else:
		draw_circle(Vector2(0, -2), 4 + brilho, Color(0.8, 0.3, 0.1, 0.7))
