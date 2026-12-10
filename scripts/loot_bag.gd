extends Node2D
## Saco de loot deixado por um inimigo. É pego ao passar por cima.

const Visual = preload("res://scripts/visual.gd")

var main: Node
var itens := {}
var vida_util := 300.0
var tempo := 0.0


func _physics_process(delta: float) -> void:
	vida_util -= delta
	if vida_util <= 0.0:
		queue_free()
		return
	var jogador: Node2D = main.player
	# com a caça automática ligada o saco é puxado de mais longe (o bot não precisa pisar em cima)
	var raio_pegar := 130.0 if main.bot != null and main.bot.ativo else 28.0
	if jogador.estado != "morto" and global_position.distance_to(jogador.global_position) < raio_pegar:
		var partes: Array = []
		for id in itens.keys():
			jogador.adicionar_item(id, itens[id])
			main.caca_fora.pegou(id, int(itens[id]))
			partes.append("%dx %s" % [itens[id], Data.nome_item(id)])
		main.hud.mensagem("Você pegou: " + ", ".join(partes), Color(0.9, 0.85, 0.6))
		for id in itens.keys():
			jogador.checar_melhor_item(id)
		queue_free()


func _process(delta: float) -> void:
	tempo += delta
	if global_position.distance_squared_to(main.player.global_position) < 700.0 * 700.0:
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2(2, 4), 9, Color(0, 0, 0, 0.3))
	draw_rect(Rect2(-8, -7, 16, 14), Color(0.45, 0.32, 0.18))
	draw_rect(Rect2(-8, -7, 16, 4), Color(0.6, 0.45, 0.25))
	# mostra o melhor item flutuando em cima do saco
	var destaque := ""
	for id in itens.keys():
		if Data.equipavel(id):
			destaque = id
	if destaque != "":
		var y := -24.0 + sin(tempo * 3.0) * 3.0
		draw_circle(Vector2(0, y), 15, Color(1, 0.8, 0.3, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 1.0 / main.achatamento))
		Visual.icone(self, destaque, Vector2(0, y), 24.0, tempo)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
