extends CharacterBody2D
## Inimigo com IA simples: vagueia, persegue, avisa o golpe (dá para esquivar) e volta para casa.

const DISTANCIA_MAX_CASA := 950.0

var main: Node
var tipo := "lobo"
var def: Dictionary
var vida := 1.0
var vida_max := 1.0
var raio := 14.0
var casa := Vector2.ZERO
var eh_chefe := false

var estado := "parado"   # parado, perseguir, preparar, recuperar, voltar
var t := 0.0
var t_total := 1.0
var cd := 0.0
var alvo_vaguear := Vector2.ZERO
var dir_ataque := Vector2.DOWN
var olhar := Vector2.DOWN
var ataque_atual := "golpe"  # golpe ou pancada (só chefe)
var flash := 0.0
var empurrao := Vector2.ZERO
var furioso := false


func configurar(tipo_: String, posicao: Vector2) -> void:
	tipo = tipo_
	def = Data.INIMIGOS[tipo]
	vida_max = float(def["vida"])
	vida = vida_max
	raio = float(def["raio"])
	casa = posicao
	position = posicao
	alvo_vaguear = posicao
	eh_chefe = bool(def.get("chefe", false))


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = raio
	forma.shape = circulo
	add_child(forma)
	add_to_group("inimigos")


func reiniciar() -> void:
	vida = vida_max
	global_position = casa
	estado = "parado"
	furioso = false
	empurrao = Vector2.ZERO
	cd = 0.0


func _physics_process(delta: float) -> void:
	var jogador: Node2D = main.player
	var ate_jogador: Vector2 = jogador.global_position - global_position
	var dist := ate_jogador.length()
	var jogador_vivo: bool = jogador.estado != "morto"
	var vel: float = def["vel"] * (1.25 if furioso else 1.0)
	cd -= delta
	flash -= delta
	velocity = Vector2.ZERO

	match estado:
		"parado":
			t -= delta
			if t <= 0.0:
				alvo_vaguear = casa + Vector2(randf_range(-130, 130), randf_range(-130, 130))
				t = randf_range(2.0, 4.5)
			var ate_alvo := alvo_vaguear - global_position
			if ate_alvo.length() > 10.0:
				velocity = ate_alvo.normalized() * vel * 0.3
				olhar = ate_alvo.normalized()
			if jogador_vivo and dist < float(def["aggro"]):
				estado = "perseguir"
		"perseguir":
			if not jogador_vivo or (global_position.distance_to(casa) > DISTANCIA_MAX_CASA and dist > float(def["aggro"])):
				estado = "voltar"
			elif dist <= float(def["alcance"]) + raio + 6.0 and cd <= 0.0:
				_iniciar_ataque(ate_jogador)
			else:
				olhar = ate_jogador.normalized()
				if dist > float(def["alcance"]) + raio - 4.0:
					velocity = olhar * vel
		"preparar":
			t -= delta
			# na primeira metade do aviso ainda gira para o jogador
			if t > t_total * 0.5 and ataque_atual == "golpe":
				dir_ataque = dir_ataque.slerp(ate_jogador.normalized(), 6.0 * delta)
				olhar = dir_ataque
			if t <= 0.0:
				_executar_ataque(jogador)
		"recuperar":
			t -= delta
			if t <= 0.0:
				estado = "perseguir"
		"voltar":
			var ate_casa := casa - global_position
			vida = minf(vida_max, vida + vida_max * 0.25 * delta)
			if ate_casa.length() < 20.0:
				estado = "parado"
				furioso = false
			else:
				velocity = ate_casa.normalized() * vel * 1.3
				olhar = ate_casa.normalized()

	velocity += empurrao
	empurrao = empurrao.move_toward(Vector2.ZERO, 1100.0 * delta)
	move_and_slide()
	queue_redraw()


func _iniciar_ataque(ate_jogador: Vector2) -> void:
	estado = "preparar"
	dir_ataque = ate_jogador.normalized()
	olhar = dir_ataque
	if eh_chefe and randf() < 0.4:
		ataque_atual = "pancada"
		t = 0.85 if furioso else 1.15
	else:
		ataque_atual = "golpe"
		t = float(def["preparo"]) * (0.7 if furioso else 1.0)
	t_total = t


func _executar_ataque(jogador: Node2D) -> void:
	var ate: Vector2 = jogador.global_position - global_position
	var dano := float(def["dano"]) * randf_range(0.85, 1.15)
	if ataque_atual == "pancada":
		if ate.length() <= 175.0:
			jogador.receber_dano(dano * 1.4, global_position)
		main.tremer_camera(10.0)
	else:
		var alcance := float(def["alcance"]) + raio + 16.0
		if ate.length() <= alcance and absf(dir_ataque.angle_to(ate)) < deg_to_rad(70):
			jogador.receber_dano(dano, global_position)
		empurrao = dir_ataque * 260.0  # investida curta
	estado = "recuperar"
	t = 0.5
	cd = float(def["recarga"]) * (0.75 if furioso else 1.0)


func receber_dano(qtd: int, origem: Vector2) -> void:
	if vida <= 0.0:
		return
	vida -= qtd
	flash = 0.12
	empurrao = (global_position - origem).normalized() * (40.0 if eh_chefe else 230.0)
	main.texto_flutuante(str(qtd), global_position + Vector2(0, -raio - 12), Color(1, 0.95, 0.8))
	if estado == "parado" or estado == "voltar":
		estado = "perseguir"
	if eh_chefe and not furioso and vida < vida_max * 0.5:
		furioso = true
		main.hud.mensagem("O Guardião das Cinzas se enfurece!", Color(1, 0.4, 0.2))
	if vida <= 0.0:
		main.inimigo_morreu(self)
		queue_free()


func _pontos_forma(r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var ang := olhar.angle()
	match String(def["forma"]):
		"triangulo":
			pts = PackedVector2Array([Vector2(r * 1.3, 0), Vector2(-r, r * 0.9), Vector2(-r * 0.6, 0), Vector2(-r, -r * 0.9)])
		"quadrado":
			pts = PackedVector2Array([Vector2(r, r), Vector2(-r, r), Vector2(-r, -r), Vector2(r, -r)])
			ang = 0.0
		"losango":
			pts = PackedVector2Array([Vector2(r * 1.3, 0), Vector2(0, r), Vector2(-r * 1.3, 0), Vector2(0, -r)])
		"hexagono":
			for i in 6:
				pts.append(Vector2.from_angle(TAU * i / 6.0) * r)
		_:
			for i in 20:
				pts.append(Vector2.from_angle(TAU * i / 20.0) * r)
	var girados := PackedVector2Array()
	for p in pts:
		girados.append(p.rotated(ang))
	return girados


func _draw() -> void:
	# aviso de ataque (o jogador deve esquivar quando ficar vermelho forte)
	if estado == "preparar":
		var progresso := 1.0 - t / t_total
		var cor := Color(1.0, 0.2, 0.1, 0.15 + 0.4 * progresso)
		if ataque_atual == "pancada":
			draw_circle(Vector2.ZERO, 175.0, Color(cor, cor.a * 0.6))
			draw_arc(Vector2.ZERO, 175.0 * progresso, 0, TAU, 48, Color(1, 0.3, 0.1, 0.9), 4.0, true)
		else:
			var alcance := float(def["alcance"]) + raio + 16.0
			var ang := dir_ataque.angle()
			var setor := PackedVector2Array([Vector2.ZERO])
			for i in 13:
				setor.append(Vector2.from_angle(ang - deg_to_rad(70) + deg_to_rad(140) * i / 12.0) * alcance)
			draw_colored_polygon(setor, cor)
	# sombra
	draw_set_transform(Vector2(0, raio * 0.75), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, raio * 1.05, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# corpo
	var cor_corpo: Color = def["cor"]
	if furioso:
		cor_corpo = cor_corpo.lerp(Color(1, 0.2, 0.1), 0.35)
	if flash > 0.0:
		cor_corpo = Color.WHITE
	if tipo == "espectro":
		cor_corpo.a = 0.75
	draw_colored_polygon(_pontos_forma(raio + 2.0), Color(0.08, 0.08, 0.1, cor_corpo.a))
	draw_colored_polygon(_pontos_forma(raio), cor_corpo)
	# olhos
	var lado := olhar.orthogonal() * raio * 0.35
	var frente := olhar * raio * 0.45
	var cor_olho := Color(1, 0.3, 0.2) if estado != "parado" else Color(0.15, 0.15, 0.15)
	draw_circle(frente + lado, maxf(2.0, raio * 0.13), cor_olho)
	draw_circle(frente - lado, maxf(2.0, raio * 0.13), cor_olho)
	# barra de vida (o chefe usa a barra do topo da tela)
	if not eh_chefe and vida < vida_max:
		var largura := raio * 2.4
		var p := Vector2(-largura / 2.0, -raio - 12.0)
		draw_rect(Rect2(p, Vector2(largura, 4)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(p, Vector2(largura * vida / vida_max, 4)), Color(0.85, 0.2, 0.2))
