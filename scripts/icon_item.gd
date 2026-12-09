extends Control
## Quadradinho com o desenho de um item (mochila e slots de equipamento).

const Visual = preload("res://scripts/visual.gd")

var id := ""
var rotulo_vazio := ""
var tempo := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var t_redesenho := 0.0


func _process(delta: float) -> void:
	tempo += delta
	t_redesenho -= delta
	# o brilho dos itens só precisa de ~10 quadros por segundo
	if t_redesenho <= 0.0 and is_visible_in_tree():
		t_redesenho = 0.1
		queue_redraw()


func _draw() -> void:
	var lado := minf(size.x, size.y)
	var centro := size / 2.0
	var caixa := Rect2(centro - Vector2(lado, lado) / 2.0, Vector2(lado, lado))
	draw_rect(caixa, Color(0.16, 0.15, 0.17))
	var raro := id != "" and Data.ITENS.has(id) and (id.ends_with("cinzas") or id == "arco_espectral")
	draw_rect(caixa, Color(1, 0.6, 0.25, 0.9) if raro else Color(0.4, 0.35, 0.3), false, 2.0)
	if id == "":
		if rotulo_vazio != "":
			var fonte := ThemeDB.fallback_font
			draw_string(fonte, Vector2(caixa.position.x, centro.y + 5), rotulo_vazio, HORIZONTAL_ALIGNMENT_CENTER, lado, 13, Color(1, 1, 1, 0.3))
		return
	Visual.icone(self, id, centro, lado * 0.8, tempo)
