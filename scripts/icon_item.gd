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
	# moldura na cor da raridade (branco, verde, azul, roxo; laranja só na ilha 3)
	var nivel_rar := Data.raridade(id) if id != "" and Data.ITENS.has(id) and Data.ITENS[id].has("slot") else -1
	if nivel_rar >= 1:
		var cor_r: Color = Data.RARIDADES[nivel_rar]["cor"]
		draw_rect(caixa, Color(cor_r, 0.12), true)
		draw_rect(caixa, Color(cor_r, 0.95), false, 2.5)
	elif nivel_rar == 0:
		draw_rect(caixa, Color(0.75, 0.75, 0.75, 0.6), false, 2.0)
	else:
		draw_rect(caixa, Color(0.4, 0.35, 0.3), false, 2.0)
	if id == "":
		if rotulo_vazio != "":
			var fonte := ThemeDB.fallback_font
			draw_string(fonte, Vector2(caixa.position.x, centro.y + 5), rotulo_vazio, HORIZONTAL_ALIGNMENT_CENTER, lado, 13, Color(1, 1, 1, 0.3))
		return
	Visual.icone(self, id, centro, lado * 0.8, tempo)
	# estrelas da forja no canto de baixo
	var n := Data.estrelas(id)
	if n > 0:
		var r := lado * 0.085
		var y := caixa.end.y - r * 1.6
		var x0 := centro.x - (n - 1) * r * 1.1
		for k in n:
			Visual.estrela(self, Vector2(x0 + k * r * 2.2, y), r, Color(1, 0.85, 0.25))
