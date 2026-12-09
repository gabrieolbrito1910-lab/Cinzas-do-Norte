extends Node2D
## Brilho que se mexe na água (lagos, rios e mar), só nas células que estão na tela.
## Redesenha ~12 vezes por segundo: são poucos risquinhos, quase de graça.

var world: Node2D
var t := 0.0
var t_redesenho := 0.0


func _process(delta: float) -> void:
	t += delta
	t_redesenho -= delta
	if t_redesenho <= 0.0:
		t_redesenho = 0.08
		queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var inv := get_viewport().get_canvas_transform().affine_inverse()
	var tela := inv * get_viewport_rect()
	var cel: int = world.CELULA
	var x0 := maxi(0, int(tela.position.x / cel) - 1)
	var y0 := maxi(0, int(tela.position.y / cel) - 1)
	var x1 := mini(world.colunas - 1, int(tela.end.x / cel) + 1)
	var y1 := mini(world.linhas - 1, int(tela.end.y / cel) + 1)
	var pts := PackedVector2Array()
	var cores := PackedColorArray()
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var i: int = y * world.colunas + x
			if world.agua[i] != 1:
				continue
			var h := ((x * 73856093) ^ (y * 19349663)) & 0xFF
			if h % 3 != 0:
				continue
			var fase := t * 1.3 + h * 0.07
			var a := pow(maxf(0.0, sin(fase)), 2.0) * 0.45
			if a < 0.03:
				continue
			var p := Vector2(x * cel + 10 + (h % 40), y * cel + 20 + (h % 37)) + Vector2(sin(t * 0.7 + h) * 8.0, 0)
			var comp := 14.0 + (h % 12)
			pts.append(p)
			pts.append(p + Vector2(comp, 0))
			var cor := Color(0.75, 0.88, 1.0, a) if world.mar[i] == 1 else Color(0.7, 0.85, 0.95, a * 0.8)
			cores.append(cor)
	if pts.size() > 0:
		draw_multiline_colors(pts, cores, 2.0)
