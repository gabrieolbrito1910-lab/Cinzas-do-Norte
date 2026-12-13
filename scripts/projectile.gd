extends Node2D
## Projéteis do jogador: bola de fogo (magia), flecha (arco) e orbe (cajado).

const Visual = preload("res://scripts/visual.gd")
const MagiaFx = preload("res://scripts/magia_fx.gd")

const VELOCIDADES := {"fogo": 470.0, "flecha": 680.0, "orbe": 520.0, "sombra": 300.0, "sagrado": 640.0, "gelo": 500.0}
const CORES_AREA := {"fogo": Color(1, 0.55, 0.2), "gelo": Color(0.6, 0.85, 1.0), "flecha": Color(1, 0.9, 0.6), "orbe": Color(0.55, 0.75, 1.0)}

var main: Node
var tipo := "fogo"
var direcao := Vector2.RIGHT
var dano := 10
var alcance := 560.0
var percorrido := 0.0
var rastro: Array = []
var tempo := 0.0
var hostil := false  # true = feitiço de inimigo, acerta o jogador
var area := 0.0      # > 0: explode e acerta todos os monstros nesse raio
## Elemento do desenho (magia_fx.gd) nos projéteis do jogador: energia, gelo, flecha, fogo, sagrado, terra. Vazio = desenho antigo.
var elemento := ""
var variante := 1
const CORES_IMPACTO := {"energia": "impacto_energia", "gelo": "impacto_gelo", "fogo": "impacto_fogo", "sagrado": "impacto_sagrado", "terra": "impacto_terra"}


func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_fisica(delta)
	var d = main.diag if main else null
	if d:
		d.medir("projeteis", Time.get_ticks_usec() - t0)


func _fisica(delta: float) -> void:
	tempo += delta
	var vel := float(VELOCIDADES.get(tipo, 470.0))
	if hostil:
		# projéteis de monstros são mais lentos para dar tempo de desviar
		vel = {"flecha": 460.0, "fogo": 380.0, "orbe": 360.0, "sombra": 300.0}.get(tipo, 340.0)
	var passo := direcao * vel * delta
	position += passo
	percorrido += passo.length()
	rastro.push_front(global_position)
	if rastro.size() > (3 if hostil else 6):   # feitiço de monstro com rastro curto (menos poluição na tela)
		rastro.pop_back()
	if hostil:
		var jogador: Node2D = main.player
		if jogador.estado != "morto" and global_position.distance_to(jogador.global_position) <= 20.0:
			if jogador.receber_dano(dano, global_position - direcao * 30.0):
				queue_free()
				return
		if percorrido >= alcance:
			queue_free()
		queue_redraw()
		return
	for e in get_tree().get_nodes_in_group("inimigos"):
		if global_position.distance_to(e.global_position) <= e.raio + 8.0:
			if area > 0.0:
				_explodir()
			else:
				e.receber_dano(dano, global_position - direcao * 30.0, 1.0, -1, _elemento_dano())
				if CORES_IMPACTO.has(elemento):
					main.efeito(global_position, 22.0, Color.WHITE, CORES_IMPACTO[elemento])
			if tipo == "flecha":
				main.player.treinar("distancia")
			queue_free()
			return
	if percorrido >= alcance:
		if area > 0.0 and tipo != "flecha" and tipo != "orbe":
			_explodir()
		queue_free()
	queue_redraw()


func _elemento_dano() -> String:
	return Data.elemento_dano(elemento if elemento != "" else tipo)


func _explodir() -> void:
	main.dano_area(global_position, area, dano, global_position, true, _elemento_dano())
	if elemento == "fogo":
		main.efeito(global_position, area, Color(1, 0.55, 0.2), "explosao", 1)
	elif CORES_IMPACTO.has(elemento):
		# respingo do modo área (orbe de energia/gelo): impacto um pouco maior
		main.efeito(global_position, area * 0.5, Color.WHITE, CORES_IMPACTO[elemento])
	else:
		main.efeito(global_position, area, CORES_AREA.get(tipo, Color.WHITE), "anel")


func _draw() -> void:
	if elemento != "" and not hostil:
		var local: Array = []
		for p in rastro:
			local.append(p - global_position)
		MagiaFx.projetil(self, elemento, variante, tempo, direcao, local)
		return
	match tipo:
		"gelo":
			for i in rastro.size():
				var p: Vector2 = rastro[i] - global_position
				draw_circle(p, 6.0 - i * 0.8, Color(0.6, 0.9, 1.0, 0.45 - i * 0.07))
			var cristal := PackedVector2Array([direcao * 10.0, direcao.orthogonal() * 5.0, -direcao * 6.0, -direcao.orthogonal() * 5.0])
			draw_colored_polygon(cristal, Color(0.75, 0.95, 1.0))
			draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
		"diamante":
			# lasca de diamante do garimpeiro: losango branco-azulado girando, com brilho
			for i in rastro.size():
				var p: Vector2 = rastro[i] - global_position
				draw_circle(p, 4.5 - i * 0.6, Color(0.8, 0.95, 1.0, 0.35 - i * 0.05))
			var gira := Vector2.from_angle(tempo * 14.0)
			var pedra := PackedVector2Array([gira * 8.0, gira.orthogonal() * 5.0, -gira * 8.0, -gira.orthogonal() * 5.0])
			draw_colored_polygon(pedra, Color(0.75, 0.92, 1.0))
			draw_colored_polygon(PackedVector2Array([gira * 8.0, gira.orthogonal() * 5.0, Vector2.ZERO]), Color(1, 1, 1))
			draw_polyline(PackedVector2Array([gira * 8.0, gira.orthogonal() * 5.0, -gira * 8.0, -gira.orthogonal() * 5.0, gira * 8.0]), Color(0.35, 0.55, 0.75), 1.2)
		"flecha":
			Visual.flecha(self, -direcao * 14.0, direcao, 1.0)
		"sagrado":
			for i in rastro.size():
				var p: Vector2 = rastro[i] - global_position
				draw_circle(p, 5.0 - i * 0.6, Color(1, 0.9, 0.5, 0.4 - i * 0.06))
			draw_circle(Vector2.ZERO, 11, Color(1, 0.95, 0.6, 0.25))
			var raio := 7.0
			var estrela := PackedVector2Array()
			for k in 8:
				estrela.append(Vector2.from_angle(k * TAU / 8.0 + tempo * 6.0) * (raio if k % 2 == 0 else raio * 0.45))
			draw_colored_polygon(estrela, Color(1, 0.92, 0.55))
			draw_circle(Vector2.ZERO, 2.5, Color.WHITE)
		"sombra":
			for i in rastro.size():
				var p: Vector2 = rastro[i] - global_position
				draw_circle(p, 8.0 - i, Color(0.3, 0.9, 0.45, 0.35 - i * 0.05))
			draw_circle(Vector2.ZERO, 13, Color(0.2, 0.8, 0.4, 0.2 + 0.1 * sin(tempo * 20.0)))
			draw_circle(Vector2.ZERO, 7, Color(0.1, 0.25, 0.12))
			draw_arc(Vector2.ZERO, 7, 0, TAU, 16, Color(0.5, 1.0, 0.6), 2.0, true)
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
