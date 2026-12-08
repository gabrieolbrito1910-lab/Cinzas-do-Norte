extends Node2D
## Saco de loot deixado por um inimigo. É pego ao passar por cima.

var main: Node
var itens := {}
var vida_util := 150.0


func _physics_process(delta: float) -> void:
	vida_util -= delta
	if vida_util <= 0.0:
		queue_free()
		return
	var jogador: Node2D = main.player
	if jogador.estado != "morto" and global_position.distance_to(jogador.global_position) < 28.0:
		var partes: Array = []
		for id in itens.keys():
			jogador.adicionar_item(id, itens[id])
			partes.append("%dx %s" % [itens[id], Data.nome_item(id)])
		main.hud.mensagem("Você pegou: " + ", ".join(partes), Color(0.9, 0.85, 0.6))
		queue_free()


func _draw() -> void:
	draw_circle(Vector2(2, 4), 9, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-8, -7, 16, 14), Color(0.45, 0.32, 0.18))
	draw_rect(Rect2(-8, -7, 16, 4), Color(0.6, 0.45, 0.25))
	var raro := false
	for id in itens.keys():
		var tipo: String = Data.ITENS[id]["tipo"]
		if tipo == "arma" or tipo == "armadura":
			raro = true
	if raro:
		draw_arc(Vector2.ZERO, 14, 0, TAU, 24, Color(1, 0.8, 0.3, 0.9), 2.0, true)
