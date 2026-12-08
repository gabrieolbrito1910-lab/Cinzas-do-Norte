extends CharacterBody2D
## O personagem: movimento, ataque, esquiva, magia, stamina e sobrevivência.

const VELOCIDADE := 190.0
const VEL_ESQUIVA := 540.0
const CUSTO_ATAQUE := 18.0
const CUSTO_ESQUIVA := 24.0
const CUSTO_MAGIA := 12.0
const FOME_POR_SEG := 0.22
const SEDE_POR_SEG := 0.32

var main: Node

var xp := 0
var nivel := 1
var vida := 100.0
var mana := 40.0
var stamina := 100.0
var fome := 100.0
var sede := 100.0
var mochila := {}            # id -> quantidade
var arma := "espada_curta"
var armadura := ""
var ponto_renascer := Vector2.ZERO

var entrada := Vector2.ZERO  # vem do joystick
var direcao := Vector2.DOWN
var estado := "normal"       # normal, ataque, esquiva, morto
var t_estado := 0.0
var cd_ataque := 0.0
var cd_magia := 0.0
var t_pausa_stamina := 0.0
var invulneravel := 0.0
var t_combate := 0.0
var flash := 0.0
var em_agua := false
var t_aviso := 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | 4
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 13
	forma.shape = circulo
	add_child(forma)
	add_to_group("jogador")


# ---------- atributos ----------

func vida_max() -> float:
	return 100.0 + 15.0 * (nivel - 1)


func mana_max() -> float:
	return 40.0 + 6.0 * (nivel - 1)


func stamina_max() -> float:
	return 100.0 + 2.0 * (nivel - 1)


func dano_arma() -> int:
	return int(Data.ITENS[arma]["dano"])


func defesa() -> int:
	if armadura == "":
		return 0
	return int(Data.ITENS[armadura]["defesa"])


func rolar_dano() -> int:
	var base := 6.0 + nivel + dano_arma()
	return int(round(base * randf_range(0.8, 1.2)))


# ---------- ciclo ----------

func _physics_process(delta: float) -> void:
	if estado == "morto":
		velocity = Vector2.ZERO
		queue_redraw()
		return
	cd_ataque -= delta
	cd_magia -= delta
	t_pausa_stamina -= delta
	invulneravel -= delta
	t_combate -= delta
	flash -= delta
	t_aviso -= delta

	var dir := entrada
	var teclado := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if teclado.length() > 0.1:
		dir = teclado
	dir = dir.limit_length(1.0)
	em_agua = main.world.is_agua(global_position)

	match estado:
		"normal":
			velocity = dir * VELOCIDADE * (0.55 if em_agua else 1.0)
			if dir.length() > 0.15:
				direcao = dir.normalized()
		"ataque":
			velocity = direcao * 40.0
			t_estado -= delta
			if t_estado <= 0.0:
				estado = "normal"
		"esquiva":
			velocity = direcao * VEL_ESQUIVA * (0.7 if em_agua else 1.0)
			t_estado -= delta
			if t_estado <= 0.0:
				estado = "normal"
				collision_mask = 1 | 4
	move_and_slide()
	_sobrevivencia(delta)
	_regenerar(delta)
	queue_redraw()


func _sobrevivencia(delta: float) -> void:
	fome = maxf(0.0, fome - FOME_POR_SEG * delta)
	if em_agua:
		sede = minf(100.0, sede + 25.0 * delta)
	else:
		sede = maxf(0.0, sede - SEDE_POR_SEG * delta)
	if fome <= 0.0 or sede <= 0.0:
		vida -= 2.0 * delta
		if t_aviso <= 0.0:
			main.hud.mensagem("Você está morrendo de %s!" % ("fome" if fome <= 0.0 else "sede"), Color(1, 0.5, 0.3))
			t_aviso = 8.0
		if vida <= 0.0:
			morrer()


func _regenerar(delta: float) -> void:
	if t_pausa_stamina <= 0.0 and estado != "esquiva":
		stamina = minf(stamina_max(), stamina + 38.0 * delta)
	var fora_combate := t_combate <= 0.0
	mana = minf(mana_max(), mana + (2.5 if fora_combate else 0.8) * delta)
	if fora_combate and fome > 40.0 and sede > 40.0:
		vida = minf(vida_max(), vida + (1.5 + nivel * 0.15) * delta)


# ---------- ações ----------

func atacar() -> void:
	if estado != "normal" or cd_ataque > 0.0:
		return
	if stamina < CUSTO_ATAQUE:
		_sem_stamina()
		return
	var alvo: Node2D = main.inimigo_mais_proximo(global_position, 110.0)
	if alvo:
		direcao = (alvo.global_position - global_position).normalized()
	stamina -= CUSTO_ATAQUE
	t_pausa_stamina = 0.7
	estado = "ataque"
	t_estado = 0.22
	cd_ataque = 0.42
	t_combate = 5.0
	for e in get_tree().get_nodes_in_group("inimigos"):
		var ate: Vector2 = e.global_position - global_position
		var distancia := ate.length()
		var no_arco := absf(direcao.angle_to(ate)) <= deg_to_rad(65)
		if (distancia <= 50.0 + e.raio and no_arco) or distancia <= e.raio + 18.0:
			e.receber_dano(rolar_dano(), global_position)


func esquivar() -> void:
	if estado != "normal":
		return
	if stamina < CUSTO_ESQUIVA:
		_sem_stamina()
		return
	var dir := entrada
	var teclado := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if teclado.length() > 0.1:
		dir = teclado
	if dir.length() > 0.2:
		direcao = dir.normalized()
	stamina -= CUSTO_ESQUIVA
	t_pausa_stamina = 0.6
	estado = "esquiva"
	t_estado = 0.28
	invulneravel = 0.34
	collision_mask = 1  # atravessa inimigos durante o rolamento


func magia() -> void:
	if estado != "normal" or cd_magia > 0.0:
		return
	if mana < CUSTO_MAGIA:
		main.hud.mensagem("Sem mana.", Color(0.5, 0.6, 1))
		return
	var alvo: Node2D = main.inimigo_mais_proximo(global_position, 520.0)
	var dir := direcao
	if alvo:
		dir = (alvo.global_position - global_position).normalized()
		direcao = dir
	mana -= CUSTO_MAGIA
	cd_magia = 0.6
	t_combate = 5.0
	var dano := int(round((14.0 + nivel * 2.5) * randf_range(0.9, 1.1)))
	main.criar_projetil(global_position + dir * 20.0, dir, dano)


func _sem_stamina() -> void:
	if t_aviso <= 0.0:
		main.hud.mensagem("Sem fôlego!", Color(0.8, 0.9, 0.4))
		t_aviso = 1.5


func receber_dano(quantidade: float, origem: Vector2) -> bool:
	if invulneravel > 0.0 or estado == "morto":
		return false
	var final := maxi(1, int(round(quantidade * (1.0 - defesa() * 0.04))))
	vida -= final
	flash = 0.15
	invulneravel = 0.2
	t_combate = 5.0
	main.texto_flutuante(str(final), global_position + Vector2(0, -26), Color(1, 0.35, 0.3))
	var empurrao := (global_position - origem).normalized() * 14.0
	move_and_collide(empurrao)
	if vida <= 0.0:
		morrer()
	return true


func morrer() -> void:
	if estado == "morto":
		return
	estado = "morto"
	vida = 0.0
	main.jogador_morreu()


func ganhar_xp(qtd: int) -> void:
	xp += qtd
	var novo := Data.nivel_para_xp(xp)
	if novo > nivel:
		nivel = novo
		vida = vida_max()
		mana = mana_max()
		main.hud.mensagem("Você subiu para o nível %d!" % nivel, Color(1, 0.85, 0.3))
		main.texto_flutuante("NÍVEL %d" % nivel, global_position + Vector2(0, -40), Color(1, 0.85, 0.3))


# ---------- mochila ----------

func adicionar_item(id: String, qtd: int = 1) -> void:
	mochila[id] = int(mochila.get(id, 0)) + qtd


func remover_item(id: String, qtd: int = 1) -> void:
	var resto := int(mochila.get(id, 0)) - qtd
	if resto <= 0:
		mochila.erase(id)
	else:
		mochila[id] = resto


func usar_item(id: String) -> void:
	if not mochila.has(id):
		return
	var item: Dictionary = Data.ITENS[id]
	match String(item["tipo"]):
		"comida":
			fome = minf(100.0, fome + float(item["fome"]))
			sede = minf(100.0, sede + float(item["sede"]))
			remover_item(id)
			main.hud.mensagem("Você comeu: %s." % item["nome"])
		"pocao":
			vida = minf(vida_max(), vida + float(item.get("vida", 0)))
			mana = minf(mana_max(), mana + float(item.get("mana", 0)))
			remover_item(id)
			main.hud.mensagem("Você bebeu: %s." % item["nome"])
		"arma":
			remover_item(id)
			if arma != "punhos":
				adicionar_item(arma)
			arma = id
			main.hud.mensagem("Equipou: %s." % item["nome"])
		"armadura":
			remover_item(id)
			if armadura != "":
				adicionar_item(armadura)
			armadura = id
			main.hud.mensagem("Vestiu: %s." % item["nome"])
		_:
			main.hud.mensagem("%s não tem uso ainda." % item["nome"])


func comer() -> void:
	var melhor := ""
	var valor := 0.0
	for id in mochila.keys():
		var item: Dictionary = Data.ITENS[id]
		if item["tipo"] == "comida" and float(item["fome"]) > valor:
			melhor = id
			valor = float(item["fome"])
	if melhor == "":
		main.hud.mensagem("Você não tem comida. Colha frutas ou cace.", Color(1, 0.7, 0.4))
		return
	usar_item(melhor)


func usar_pocao() -> void:
	if mochila.has("pocao_vida"):
		usar_item("pocao_vida")
	else:
		main.hud.mensagem("Sem poções de vida.", Color(1, 0.6, 0.6))


# ---------- desenho minimalista ----------

func _draw() -> void:
	if estado == "morto":
		draw_circle(Vector2.ZERO, 13, Color(0.3, 0.3, 0.3, 0.6))
		return
	var alfa := 0.55 if estado == "esquiva" else 1.0
	draw_set_transform(Vector2(0, 10), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 14, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var corpo := Color(0.92, 0.86, 0.72, alfa)
	if flash > 0.0:
		corpo = Color(1, 1, 1, alfa)
	draw_circle(Vector2.ZERO, 13, Color(0.2, 0.18, 0.15, alfa))
	draw_circle(Vector2.ZERO, 11, corpo)
	if armadura != "":
		draw_arc(Vector2.ZERO, 11, 0, TAU, 24, Data.ITENS[armadura]["cor"], 3.0, true)
	# ponta indicando direção
	var ponta := direcao * 19.0
	var lado := direcao.orthogonal() * 6.0
	draw_colored_polygon(PackedVector2Array([ponta, direcao * 11.0 + lado, direcao * 11.0 - lado]), Color(0.95, 0.55, 0.25, alfa))
	if estado == "ataque":
		var progresso := 1.0 - t_estado / 0.22
		var ang := direcao.angle()
		var cor_arma: Color = Data.ITENS[arma]["cor"]
		draw_arc(Vector2.ZERO, 44, ang - 1.1, ang - 1.1 + 2.2 * progresso, 16, Color(cor_arma, 0.9), 5.0, true)
	if mana < mana_max() and cd_magia > 0.3:
		draw_circle(direcao * 22.0, 4, Color(1, 0.6, 0.2, 0.8))
