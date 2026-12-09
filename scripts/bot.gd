extends Node
## Caça automática (bot). Ligado pelo botão AUTO.
##
## O que ele faz, em ordem de prioridade:
##  1. Se a vida está baixa: poção de vida ou magia de cura.
##  2. Come quando tem fome; acende a luz no escuro.
##  3. Rola para escapar quando um monstro perto termina o aviso de ataque.
##  4. Escolhe o monstro mais perto dentro da área de caça (não puxa chefes).
##     Guerreiro encosta e bate; arqueiro e mago mantêm distância.
##  5. Sem monstros: pega o loot por perto e volta ao centro da área.
## Se o jogador mexer no joystick, o bot devolve o controle enquanto o dedo estiver lá.

const RAIO_AREA := 2000.0      # não se afasta mais que isso de onde foi ligado
const RAIO_BUSCA := 800.0      # ataca monstros até essa distância do jogador

var main: Node
var ativo := false
var centro := Vector2.ZERO
var alvo: Node2D = null
var t_decisao := 0.0
var t_desvio := 0.0


func ligar() -> void:
	ativo = true
	centro = main.player.global_position
	alvo = null
	main.hud.mensagem("Caça automática ligada. A área de caça é aqui.", Color(0.6, 1, 0.6))


func desligar(motivo: String = "") -> void:
	if not ativo:
		return
	ativo = false
	alvo = null
	main.player.entrada = Vector2.ZERO
	main.hud.mensagem("Caça automática desligada%s." % ("" if motivo == "" else " (%s)" % motivo), Color(1, 0.8, 0.5))


func alternar() -> void:
	if ativo:
		desligar()
	else:
		ligar()


func _physics_process(delta: float) -> void:
	if not ativo:
		return
	var p: Node = main.player
	if p.estado == "morto":
		desligar("você morreu")
		return
	if p.estado == "pescando":
		return
	t_decisao -= delta
	t_desvio -= delta
	var dedo_no_joystick: bool = main.hud.dedo_joystick != -1

	# 1. sobreviver
	if p.vida < p.vida_max() * 0.4:
		if p.mochila.has("pocao_vida"):
			p.usar_item("pocao_vida")
		elif "cura" in p.magias() or "cura_leve" in p.magias():
			p.lancar_magia(p.magias().find("cura") if "cura" in p.magias() else p.magias().find("cura_leve"))
	# 2. necessidades
	if p.fome < 30.0 and t_decisao <= 0.0:
		p.comer()
		t_decisao = 2.0
	if main.nivel_escuro > 0.3 and p.luz_restante <= 0.0 and p.mana >= p.custo_magia("luz") + 10.0:
		p.lancar_luz()

	# 3. desviar de golpes que vão acertar
	if t_desvio <= 0.0 and p.estado == "normal":
		for e in get_tree().get_nodes_in_group("inimigos"):
			if not e.visible or e.estado != "preparar":
				continue
			var falta: float = e.t
			var ate: Vector2 = p.global_position - e.global_position
			var alcance: float = float(e.def["alcance"]) + e.raio + 30.0
			if e.ataque_atual == "pancada":
				alcance = e.raio_pancada() + 20.0
			if falta < 0.22 and ate.length() < alcance:
				var fuga := ate.normalized().orthogonal()
				if randf() < 0.5:
					fuga = -fuga
				p.entrada = (fuga + ate.normalized() * 0.6).normalized()
				p.esquivar()
				t_desvio = 0.5
				return

	# 4. escolher alvo
	if alvo == null or not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or alvo.global_position.distance_to(centro) > RAIO_AREA + 200.0:
		alvo = _escolher_alvo()
	var classe: String = p.classe_arma()
	var mover := Vector2.ZERO
	if alvo:
		var ate: Vector2 = alvo.global_position - p.global_position
		var dist := ate.length()
		var distante := classe == "arco" or classe == "cajado"
		if distante:
			if dist > 330.0:
				mover = ate.normalized()
			elif dist < 170.0:
				mover = -ate.normalized()
			p.atacar()
			if p.mana > p.mana_max() * 0.5 and p.magias()[0] in ["fogo", "sagrado"]:
				p.lancar_magia(0)
		else:
			if dist > alvo.raio + 38.0:
				mover = ate.normalized()
			if dist < alvo.raio + 60.0:
				p.atacar()
	else:
		# 5. loot e voltar ao centro
		var saco := _loot_proximo()
		if saco:
			mover = (saco.global_position - p.global_position).normalized()
		else:
			# patrulha: vai até o monstro mais perto que mora dentro da área
			var destino := _proximo_da_area()
			if destino != Vector2.INF:
				mover = (destino - p.global_position).normalized()
			elif p.global_position.distance_to(centro) > 120.0:
				mover = (centro - p.global_position).normalized()
	if not dedo_no_joystick:
		p.entrada = mover


func _escolher_alvo() -> Node2D:
	var p: Node = main.player
	var melhor: Node2D = null
	var melhor_d := RAIO_BUSCA
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.eh_chefe:
			continue
		if e.global_position.distance_to(centro) > RAIO_AREA:
			continue
		var d: float = e.global_position.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	return melhor


## Posição do monstro vivo mais perto do jogador cuja casa fica dentro da área de caça.
func _proximo_da_area() -> Vector2:
	var p: Node = main.player
	var melhor := Vector2.INF
	var melhor_d := INF
	for s in main.spawns:
		var no = s["no"]
		if no == null or not is_instance_valid(no) or no.eh_chefe:
			continue
		var casa: Vector2 = no.casa
		if casa.distance_to(centro) > RAIO_AREA:
			continue
		var d: float = casa.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = casa
	return melhor


func _loot_proximo() -> Node2D:
	var p: Node = main.player
	for filho in main.entidades.get_children():
		if "itens" in filho and filho.global_position.distance_to(p.global_position) < 400.0 and filho.global_position.distance_to(centro) < RAIO_AREA:
			return filho
	return null
