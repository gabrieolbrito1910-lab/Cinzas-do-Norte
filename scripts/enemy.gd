extends CharacterBody2D
## Inimigo com IA simples: vagueia, persegue, avisa o golpe (dá para esquivar) e volta para casa.

const Visual = preload("res://scripts/visual.gd")
const VisualChefes = preload("res://scripts/visual_chefes.gd")
const BossMagia = preload("res://scripts/boss_magia.gd")

const DISTANCIA_MAX_CASA := 950.0
const DISTANCIA_ACORDAR := 900.0
const DISTANCIA_DESENHO := 680.0

var main: Node
var tipo := "lobo"
var def: Dictionary
var vida := 1.0
var vida_max := 1.0
var dormindo := false   # física desligada até o jogador chegar perto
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
var t_magia := 3.0       # boss: tempo até a próxima magia grande
var passo := 0.0
var tempo := 0.0
var humanoide := false
var quadro := 0
var id_desenho := randi() % 3
var a_distancia := false
var investindo := false
var acertou_investida := false
var ultimo_elemento := ""   # elemento do último dano levado (cor do número)
var contorno := Vector2.ZERO   # lado para onde contorna uma árvore/pedra
## Travado na mesma árvore/pedra por TEMPO_QUEBRAR: o monstro quebra o obstáculo (cai madeira ou pedra).
## Travado = batendo em árvore/pedra e sem sair de um raio de 40 px (mesmo deslizando de um lado para o outro).
const TEMPO_QUEBRAR := 1.2
var vel_base := 100.0   # vel_de(def): corpo a corpo forte é mais rápido


## Velocidade do monstro (11/12, dono): corpo a corpo mais forte anda mais rápido, para acompanhar o guerreiro lurando.
## Mínimo = 95 + 24 × log10(XP / 100): 1 mil XP → 119, 9 mil → 142, 17 mil → 149, 25 mil → 153, 35 mil → 156.
## Os de longe e os chefes ficam com a velocidade da tabela (o kite do arqueiro/mago depende disso).
static func vel_de(d: Dictionary) -> float:
	var v := float(d["vel"])
	if bool(d.get("distancia", false)) or bool(d.get("chefe", false)):
		return v
	return maxf(v, 95.0 + 24.0 * log(maxf(float(d["xp"]), 100.0) / 100.0) / log(10.0))
var t_travado := 0.0
var t_bateu := 0.0
var t_janela := 0.0
var pos_janela := Vector2.ZERO
var corpo_travado: Object = null
var t_contorno := 0.0
var afastar := Vector2.ZERO    # empurrãozinho para não ficar todo mundo no mesmo ponto

# Monstros não se bloqueiam (atravessam uns aos outros), mas se espalham de leve.
# Grade de vizinhos: cada monstro acordado se anota na grade do quadro; a leitura usa a do quadro anterior.
const CELULA := 64.0
static var grade_lida := {}
static var grade_nova := {}
static var quadro_grade := -1


func configurar(tipo_: String, posicao: Vector2) -> void:
	tipo = tipo_
	def = Data.INIMIGOS[tipo]
	# nível da hunt (Médio/Difícil): monstro mais forte e com mais XP
	if main != null and not def.get("chefe", false) and main.has_method("nivel_hunt_de") and (main.nivel_hunt_de(tipo) > 0 or float(main.mult_hunt(tipo)["xp"]) != 1.0):
		var m: Dictionary = main.mult_hunt(tipo)
		def = def.duplicate()
		def["vida"] = int(round(float(def["vida"]) * float(m["vida"])))
		def["dano"] = float(def["dano"]) * float(m["dano"])
		if def.has("dano_longe"):
			def["dano_longe"] = float(def["dano_longe"]) * float(m["dano"])
		def["xp"] = int(round(float(def["xp"]) * float(m["xp"])))
		def["mult_raro"] = float(m["raro"])
	vida_max = float(def["vida"])
	vida = vida_max
	raio = float(def["raio"])
	casa = posicao
	position = posicao
	alvo_vaguear = posicao
	eh_chefe = bool(def.get("chefe", false))
	humanoide = bool(def.get("humanoide", false))
	a_distancia = bool(def.get("distancia", false))
	vel_base = vel_de(def)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 4
	collision_mask = 1 | 2   # não bate em outros monstros: agrupa sem travar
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
	var t0 := Time.get_ticks_usec()
	_fisica(delta)
	var d = main.diag if main else null
	if d:
		d.medir("inimigos", Time.get_ticks_usec() - t0)


func _fisica(delta: float) -> void:
	var jogador: Node2D = main.player
	var ate_jogador: Vector2 = jogador.global_position - global_position
	var dist := ate_jogador.length()
	# longe do jogador e sem nada para fazer: dorme (não anda, não calcula física, não desenha)
	if dist > DISTANCIA_ACORDAR and (estado == "parado" or not jogador_vivo_rapido(jogador)):
		if visible:
			visible = false
		# dorme de verdade: para de rodar a física; o main acorda quando o jogador chega perto (main._acordar_inimigos)
		dormindo = true
		set_physics_process(false)
		return
	var na_tela := dist < DISTANCIA_DESENHO
	if visible != na_tela:
		visible = na_tela
	var jogador_vivo: bool = jogador.estado != "morto"
	var vel: float = vel_base * (1.25 if furioso else 1.0)
	cd -= delta
	flash -= delta
	velocity = Vector2.ZERO
	if def.has("magias") and jogador_vivo and estado != "parado" and estado != "voltar" and dist < 1100.0:
		t_magia -= delta
		if t_magia <= 0.0:
			_magia_boss(jogador)
			t_magia = float(def.get("intervalo_magia", 4.5)) * (0.7 if furioso else 1.0) * randf_range(0.85, 1.15)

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
			elif def.has("raios_longe") and cd <= 0.0 and dist > float(def["alcance"]) + raio + 110.0 and dist < float(def["raios_longe"]):
				# chefe corpo a corpo que também ataca de longe (Rei Dourado): não dá para só correr em volta
				_iniciar_ataque(ate_jogador, "raios")
			else:
				olhar = ate_jogador.normalized()
				if a_distancia:
					# mantém distância: foge se o jogador chega perto
					if dist < float(def["alcance"]) * 0.5:
						velocity = -olhar * vel
					elif dist > float(def["alcance"]) * 0.85:
						velocity = olhar * vel
				elif dist > float(def["alcance"]) + raio - 4.0:
					velocity = olhar * vel
		"preparar":
			t -= delta
			# na primeira metade do aviso ainda gira para o jogador
			if t > t_total * 0.5 and ataque_atual in ["golpe", "raios"]:
				dir_ataque = dir_ataque.slerp(ate_jogador.normalized(), 6.0 * delta)
				olhar = dir_ataque
			if t <= 0.0:
				_executar_ataque(jogador)
		"recuperar":
			t -= delta
			# investida do minotauro: acerta quem estiver no caminho
			if investindo and not acertou_investida and jogador_vivo and dist <= raio + 24.0:
				acertou_investida = true
				jogador.receber_dano(float(def["dano"]) * randf_range(0.9, 1.1), global_position, def.get("boss", false), float(def.get("perfura", 0.0)))
				main.tremer_camera(6.0)
			if t <= 0.0:
				estado = "perseguir"
				investindo = false
		"voltar":
			var ate_casa := casa - global_position
			vida = minf(vida_max, vida + vida_max * 0.25 * delta)
			if ate_casa.length() < 20.0:
				estado = "parado"
				furioso = false
			else:
				velocity = ate_casa.normalized() * vel * 1.3
				olhar = ate_casa.normalized()

	# contornar árvores e pedras: depois de bater, anda de lado por um tempinho
	var desejo := velocity
	if t_contorno > 0.0:
		t_contorno -= delta
		if desejo != Vector2.ZERO:
			velocity = (desejo.normalized() * 0.35 + contorno).normalized() * desejo.length()
	_espalhar(desejo)
	velocity += empurrao
	empurrao = empurrao.move_toward(Vector2.ZERO, 1100.0 * delta)
	if velocity == Vector2.ZERO and not na_tela:
		# parado e fora da tela: nem roda a física
		quadro += 1
		return
	move_and_slide()
	if desejo.length() > 20.0 and get_real_velocity().length() < desejo.length() * 0.5:
		_escolher_contorno(desejo)
	_checar_travado(desejo, delta)
	tempo += delta
	passo += get_real_velocity().length() * delta * 0.12
	# andar não precisa redesenhar (o nó só muda de lugar); a pose é atualizada ~20x por segundo,
	# mas o aviso de ataque e o clarão de dano são redesenhados todo quadro
	quadro += 1
	if na_tela and (estado == "preparar" or flash > -0.05 or (quadro + id_desenho) % 3 == 0):
		queue_redraw()


## Monstros se sobrepõem um pouco, mas quem anda se afasta dos vizinhos encostados.
## Barato: só a grade de 3x3 células em volta, e a conta é refeita a cada 2 quadros.
func _espalhar(desejo: Vector2) -> void:
	var q := Engine.get_physics_frames()
	if q != quadro_grade:
		quadro_grade = q
		grade_lida = grade_nova
		grade_nova = {}
	var cx := int(floor(global_position.x / CELULA))
	var cy := int(floor(global_position.y / CELULA))
	var chave := Vector2i(cx, cy)
	if grade_nova.has(chave):
		grade_nova[chave].append(self)
	else:
		grade_nova[chave] = [self]
	# parado batendo no jogador também se ajeita, devagar (forma uma roda em volta, não uma pilha)
	var forca := desejo.length() * 0.7
	if forca == 0.0 and estado == "perseguir":
		forca = vel_base * 0.3
	if forca == 0.0 or estado == "voltar":
		afastar = Vector2.ZERO
		return
	if (q + id_desenho) % 2 == 0:
		var soma := Vector2.ZERO
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var lista = grade_lida.get(Vector2i(cx + dx, cy + dy))
				if lista == null:
					continue
				for o in lista:
					if o == self or not is_instance_valid(o):
						continue
					var rel: Vector2 = global_position - o.global_position
					var junto: float = (raio + o.raio) * 0.85
					var d := rel.length()
					if d >= junto:
						continue
					if d < 0.5:
						rel = Vector2.RIGHT.rotated(float(get_instance_id() % 628) / 100.0)
						d = 1.0
					soma += rel / d * (1.0 - d / junto)
		afastar = soma.limit_length(1.0)
	if afastar != Vector2.ZERO:
		velocity += afastar * forca


## Bateu numa árvore/pedra/parede: escolhe o lado (o que menos volta para trás) e contorna.
func _escolher_contorno(desejo: Vector2) -> void:
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		if not col.get_collider() is StaticBody2D:
			continue
		var n := col.get_normal()
		var lado := n.orthogonal()
		var d := lado.dot(desejo.normalized())
		if absf(d) < 0.1:
			# de frente: passa pelo lado em que o centro do obstáculo não está
			var rel: Vector2 = (col.get_collider() as Node2D).global_position - global_position
			if lado.dot(rel) > 0.0:
				lado = -lado
		elif d < 0.0:
			lado = -lado
		if t_contorno <= 0.0 or contorno.dot(lado) < 0.0 and t_contorno < 0.2:
			contorno = lado
		t_contorno = 0.45
		return


## Conta o tempo batendo em árvore/pedra sem sair do lugar; passou de TEMPO_QUEBRAR, quebra a última em que bateu.
func _checar_travado(desejo: Vector2, delta: float) -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is StaticBody2D and (c.has_meta("arvore") or c.has_meta("rocha")):
			corpo_travado = c
			t_bateu = 0.4
			break
	t_bateu -= delta
	if t_bateu <= 0.0 or desejo.length() < 20.0 or estado == "parado":
		t_travado = 0.0
		t_janela = 0.0
		pos_janela = global_position
		return
	t_travado += delta
	t_janela += delta
	if t_janela >= 0.6:
		if global_position.distance_to(pos_janela) > 40.0:
			t_travado = 0.0   # está saindo do lugar: só contornando
		pos_janela = global_position
		t_janela = 0.0
	if t_travado >= TEMPO_QUEBRAR and corpo_travado != null and is_instance_valid(corpo_travado):
		var c2: Object = corpo_travado
		t_travado = 0.0
		corpo_travado = null
		main.monstro_quebrou(c2, self)


func raio_pancada() -> float:
	return float(def.get("raio_pancada", 175.0))


## Converte o estado do ataque para a animação do personagem (cavaleiro, necromante).
func _anim_humanoide() -> Dictionary:
	var ataque := -1.0
	if estado == "preparar":
		ataque = 0.0  # arma erguida esperando
	elif estado == "recuperar":
		ataque = clampf((0.5 - t) / 0.18, 0.0, 1.0)
	return {"t": tempo, "passo": passo, "ataque": ataque, "flash": flash > 0.0}


## Projéteis por ataque de longe: os comuns soltam um a menos que a tabela (mínimo 1); chefes soltam todos.
func rajada() -> int:
	var n := int(def.get("rajada", 1))
	return n if eh_chefe else maxi(1, n - 1)


func jogador_vivo_rapido(jogador: Node2D) -> bool:
	return jogador.estado != "morto"


func _iniciar_ataque(ate_jogador: Vector2, tipo_ataque := "") -> void:
	estado = "preparar"
	dir_ataque = ate_jogador.normalized()
	olhar = dir_ataque
	if tipo_ataque == "raios":
		ataque_atual = "raios"
		t = 0.9 if furioso else 1.1
	elif randf() < float(def.get("pancada", 0.0)) * (1.0 if eh_chefe else 0.5):   # 11/12: comuns usam a pancada metade das vezes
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
		if ate.length() <= raio_pancada():
			jogador.receber_dano(dano * 1.4, global_position, def.get("boss", false), float(def.get("perfura", 0.0)))
		main.tremer_camera(10.0)
	elif ataque_atual == "raios":
		var quantos_r := int(def.get("rajada", 3)) + (2 if furioso else 0)
		var dano_r := float(def.get("dano_longe", def["dano"])) * randf_range(0.85, 1.15)
		for k in quantos_r:
			var dir_r := dir_ataque.rotated((k - (quantos_r - 1) / 2.0) * 0.22)
			main.criar_projetil(global_position + dir_r * (raio + 8.0), dir_r, int(dano_r), String(def.get("projetil", "sagrado")), float(def["raios_longe"]) + 120.0, true)
	elif a_distancia:
		var quantos := rajada()
		# 11/12: menos projéteis na tela (um a menos nos comuns), cada um com mais dano: o total fica igual
		var dano_p := dano * float(def.get("rajada", 1)) / float(quantos)
		for k in quantos:
			var dir := dir_ataque.rotated((k - (quantos - 1) / 2.0) * 0.28)
			main.criar_projetil(global_position + dir * (raio + 8.0), dir, int(dano_p), String(def.get("projetil", "sombra")), float(def["alcance"]) + 120.0, true)
	elif def.has("investida"):
		investindo = true
		acertou_investida = false
		empurrao = dir_ataque * float(def["investida"])
	else:
		var alcance := float(def["alcance"]) + raio + 16.0
		if ate.length() <= alcance and absf(dir_ataque.angle_to(ate)) < deg_to_rad(70):
			jogador.receber_dano(dano, global_position, def.get("boss", false), float(def.get("perfura", 0.0)))
		empurrao = dir_ataque * 260.0  # investida curta
	estado = "recuperar"
	t = 0.5
	cd = float(def["recarga"]) * (0.75 if furioso else 1.0)


## critico_golpe: -1 = sorteia aqui (golpe num alvo só); 0/1 = o golpe em área já sorteou uma vez para todos
## (main.dano_area: dono 11/12, "quando a magia sai com crítico, todos tomam crítico ao mesmo tempo").
## Magia grande do boss (boss_magia.gd): aviso forte na cor do boss e impacto com o efeito grande.
func _magia_boss(jogador: Node2D) -> void:
	var lista: Array = def["magias"]
	var m: Dictionary = lista[randi() % lista.size()]
	var dano_m := float(def["dano"]) * float(m.get("dano", 1.0))
	var r := float(m.get("raio", 150.0))
	var alvo: Vector2 = jogador.global_position + jogador.velocity * 0.4
	var pontos: Array = []   # [posição, atraso]
	match String(m["padrao"]):
		"circulo":
			pontos.append([alvo, 1.2])
		"anel":
			pontos.append([global_position, 1.3])
		"chuva":
			var n := int(m.get("n", 5))
			pontos.append([alvo, 1.1])
			for i in n - 1:
				pontos.append([alvo + Vector2.from_angle(randf() * TAU) * randf_range(r * 1.2, r * 3.2), 1.0 + i * 0.12])
		"linha":
			var n := int(m.get("n", 5))
			var dir := (alvo - global_position).normalized()
			for i in n:
				pontos.append([global_position + dir * (raio + r * 0.6 + i * r * 1.5), 0.8 + i * 0.13])
	for pt in pontos:
		var mg := BossMagia.new()
		mg.main = main
		mg.position = pt[0]
		mg.raio = r
		mg.dano = dano_m
		mg.perfura = float(def.get("perfura", 0.0))
		mg.cor = m.get("cor", Color(1, 0.5, 0.2))
		mg.fx = String(m.get("fx", "explosao"))
		mg.variante = int(m.get("variante", 1))
		mg.atraso = float(pt[1])
		main.entidades.add_child(mg)
	main.texto_flutuante(String(m.get("nome", "")).to_upper() + "!", global_position + Vector2(0, -raio - 60), m.get("cor", Color(1, 0.5, 0.2)), "critico_area")


func receber_dano(qtd: int, origem: Vector2, forca_empurrao := 1.0, critico_golpe := -1, elemento := "fisico") -> void:
	if vida <= 0.0:
		return
	# todo dano em monstro vem do jogador: crítico e roubo (set dourado)
	var jog: Node = main.player
	var critico := false
	if critico_golpe == 1 or (critico_golpe == -1 and jog != null and randf() < jog.chance_critico()):
		qtd = int(round(qtd * Data.DANO_CRITICO))
		critico = critico_golpe == -1   # em área o aviso "CRÍTICO" sai uma vez só, no centro
	if jog != null:
		jog.ao_acertar(mini(qtd, int(ceil(vida))))
	vida -= qtd
	flash = 0.12
	empurrao = (global_position - origem).normalized() * (40.0 if eh_chefe else 230.0) * forca_empurrao
	ultimo_elemento = elemento
	var cor_num: Color = main.cor_dano(elemento)   # cor do elemento (vermelho é dano levado); só "CRÍTICO" em vermelho
	if critico:
		main.texto_flutuante(str(qtd), global_position + Vector2(0, -raio - 14), cor_num, "critico")
	else:
		main.texto_flutuante(str(qtd), global_position + Vector2(0, -raio - 12), cor_num)
	if estado == "parado" or estado == "voltar":
		estado = "perseguir"
	if eh_chefe and not furioso and vida < vida_max * 0.5:
		furioso = true
		main.hud.mensagem("O %s se enfurece!" % def["nome"], Color(1, 0.4, 0.2))
	if vida <= 0.0:
		main.inimigo_morreu(self)
		queue_free()


func _draw() -> void:
	# aviso de ataque, discreto (11/12, dono: "vermelhidão para todo lado"): só contorno fino que acende no fim,
	# fundo bem leve; com horda na tela (modo econômico) só a pancada mostra aviso.
	if estado == "preparar":
		var progresso := 1.0 - t / t_total
		var cor := Color(1.0, 0.3, 0.15, 0.05 + 0.1 * progresso)
		var borda := Color(1.0, 0.35, 0.2, 0.15 + 0.45 * progresso * progresso)
		if ataque_atual == "pancada":
			draw_arc(Vector2.ZERO, raio_pancada(), 0, TAU, 40, Color(borda, borda.a * 0.6), 1.5)
			draw_arc(Vector2.ZERO, raio_pancada() * progresso, 0, TAU, 40, borda, 2.5)
		elif Visual.economico:
			pass
		elif a_distancia or ataque_atual == "raios":
			# linha de mira fina (uma por projétil)
			var quantos := (int(def.get("rajada", 3)) + (2 if furioso else 0)) if ataque_atual == "raios" else rajada()
			var abre := 0.22 if ataque_atual == "raios" else 0.28
			var longe := float(def.get("raios_longe", def["alcance"]))
			for k in quantos:
				var dir := dir_ataque.rotated((k - (quantos - 1) / 2.0) * abre)
				var cor_mira := Color(1.0, 0.85, 0.3) if ataque_atual == "raios" else Color(0.5, 1.0, 0.6)
				draw_line(dir * raio, dir * (raio + (longe + 60.0) * (0.35 + 0.65 * progresso)), Color(cor_mira, 0.1 + 0.3 * progresso), 1.5 + progresso)
		elif def.has("investida"):
			var comp := float(def["investida"]) * float(def["investida"]) / 2200.0 + raio + 20.0
			var lado := dir_ataque.orthogonal() * (raio + 6.0)
			var faixa := PackedVector2Array([lado, dir_ataque * comp + lado, dir_ataque * comp - lado, -lado])
			draw_colored_polygon(faixa, cor)
			faixa.append(faixa[0])
			draw_polyline(faixa, borda, 1.5)
		else:
			var alcance := float(def["alcance"]) + raio + 16.0
			var ang := dir_ataque.angle()
			draw_arc(Vector2.ZERO, alcance, ang - deg_to_rad(60), ang + deg_to_rad(60), 10, borda, 2.0)
	# sombra
	draw_colored_polygon(Visual.elipse(Vector2(0, raio * 0.75), Vector2(raio * 1.15, 0), Vector2(0, raio * 0.5)), Color(0, 0, 0, 0.3))
	# corpo, roupa e arma
	var anim := {
		"t": tempo, "passo": passo, "estado": estado, "raio": raio,
		"progresso": clampf(1.0 - t / t_total, 0.0, 1.0) if estado == "preparar" else 0.0,
		"ataque": ataque_atual, "furioso": furioso, "flash": flash > 0.0,
	}
	# muitos monstros na tela: usa o desenho pronto (1 textura em vez de dezenas de formas)
	if Visual.economico and not eh_chefe and not furioso and flash <= 0.0 and estado in ["parado", "perseguir", "voltar"] and main.cache_monstros != null:
		var pronto: Dictionary = main.cache_monstros.textura(tipo)
		if not pronto.is_empty():
			var cel: float = pronto["celula"]
			var k: int = main.cache_monstros.quadro(passo, tempo, velocity.length_squared() > 25.0)
			var linha := 0 if estado == "parado" else 1
			draw_set_transform_matrix(main.matriz_em_pe(olhar, 1.0 / main.cache_monstros.ESCALA))
			draw_texture_rect_region(pronto["tex"], Rect2(-cel / 2.0, -cel / 2.0, cel, cel), Rect2(cel * k, cel * linha, cel, cel))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			_barra_vida()
			return
	if def.has("desenho"):
		# boss: desenho grande e trabalhado (visual_chefes.gd), feito para uns 50 de raio
		draw_set_transform_matrix(main.matriz_em_pe(olhar, raio / 50.0))
		VisualChefes.desenhar(self, String(def["desenho"]), tempo * (1.5 if furioso else 1.0))
		if flash > 0.0:
			draw_circle(Vector2.ZERO, 50.0, Color(1, 1, 1, 0.25))
	elif humanoide:
		draw_set_transform_matrix(main.matriz_em_pe(olhar, raio / 13.0))
		Visual.personagem(self, def["equip"], _anim_humanoide())
	else:
		draw_set_transform_matrix(main.matriz_em_pe(olhar, 1.0))
		Visual.monstro(self, tipo, anim)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_barra_vida()


func _barra_vida() -> void:
	# barra de vida (o chefe usa a barra do topo da tela)
	if not eh_chefe and vida < vida_max:
		var largura := raio * 2.4
		var p := Vector2(-largura / 2.0, -raio - 12.0)
		draw_rect(Rect2(p, Vector2(largura, 4)), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(p, Vector2(largura * vida / vida_max, 4)), Color(0.85, 0.2, 0.2))
