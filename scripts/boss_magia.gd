extends Node2D
## Magia grande de boss (11/12): o dono quer magias bonitas e chamativas nos bosses, sem a regra
## de discrição dos monstros comuns. Primeiro um aviso forte (círculo enchendo na cor do boss, runas girando),
## depois o impacto: o efeito do magia_fx bem grande, um clarão, anéis e faíscas. Quem estiver dentro leva o dano.

var main: Node
var raio := 150.0
var dano := 0.0
var perfura := 0.0    # fração mínima do dano que entra (def "perfura" do boss)
var cor := Color(1, 0.5, 0.2)
var fx := "explosao"
var variante := 1
var atraso := 1.1        # tempo de aviso antes de cair
var tempo := 0.0
var bateu := false
const DEPOIS := 0.55     # brilho que fica depois do impacto
var faiscas: Array = []  # [direção, velocidade, tamanho]


func _ready() -> void:
	z_index = 4
	for k in 18:
		faiscas.append([Vector2.from_angle(randf() * TAU), randf_range(0.6, 1.4), randf_range(3.0, 7.0)])


func _process(delta: float) -> void:
	tempo += delta
	if not bateu and tempo >= atraso:
		bateu = true
		_impacto()
	if tempo >= atraso + DEPOIS:
		queue_free()
		return
	queue_redraw()


func _impacto() -> void:
	if main == null:
		return
	main.efeito(global_position, raio, cor, fx, variante)
	main.tremer_camera(clampf(raio / 40.0, 3.0, 10.0))
	var p: Node2D = main.player
	if p != null and p.global_position.distance_to(global_position) <= raio + 14.0:
		p.receber_dano(dano * randf_range(0.9, 1.1), global_position, true, perfura)


func _draw() -> void:
	var ap: float = main.achatamento if main and "achatamento" in main else 0.72
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, ap))
	if not bateu:
		var k := clampf(tempo / atraso, 0.0, 1.0)
		var pisca := 0.75 + 0.25 * sin(tempo * 18.0)
		draw_circle(Vector2.ZERO, raio, Color(cor, 0.10 + 0.12 * k))
		draw_circle(Vector2.ZERO, raio * k, Color(cor, 0.22 * pisca))
		draw_arc(Vector2.ZERO, raio, 0, TAU, 64, Color(cor.lightened(0.3), 0.9 * pisca), 4.0, true)
		draw_arc(Vector2.ZERO, raio * k, 0, TAU, 64, Color(1, 1, 1, 0.7), 2.5, true)
		# runas girando na borda
		var n := 10
		for i in n:
			var a := tempo * 1.6 + i * TAU / n
			var q := Vector2.from_angle(a) * raio * 0.82
			draw_line(q + Vector2.from_angle(a + 1.3) * 9.0, q - Vector2.from_angle(a + 1.3) * 9.0, Color(cor.lightened(0.4), 0.8), 3.0)
			draw_circle(q, 3.0, Color(1, 1, 1, 0.8))
		# luz caindo no centro no fim do aviso
		if k > 0.6:
			var f := (k - 0.6) / 0.4
			draw_circle(Vector2.ZERO, raio * 0.25 * f, Color(1, 1, 1, 0.45 * f))
	else:
		var u := clampf((tempo - atraso) / DEPOIS, 0.0, 1.0)
		# clarão e anéis abrindo
		draw_circle(Vector2.ZERO, raio * (0.6 + 0.5 * u), Color(cor.lightened(0.35), 0.45 * (1.0 - u)))
		draw_circle(Vector2.ZERO, raio * 0.4 * (1.0 - u), Color(1, 1, 1, 0.7 * (1.0 - u)))
		for j in 3:
			var rr := raio * (0.5 + u * (0.9 + j * 0.35))
			draw_arc(Vector2.ZERO, rr, 0, TAU, 64, Color(cor.lightened(0.2 * j), 0.85 * (1.0 - u)), 6.0 - j * 1.5, true)
		for f in faiscas:
			var pos: Vector2 = f[0] * raio * (0.3 + u * f[1])
			draw_circle(pos, f[2] * (1.0 - u), Color(1, 0.95, 0.75, 1.0 - u))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
