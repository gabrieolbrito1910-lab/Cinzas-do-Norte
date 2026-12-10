extends Node
## Caça automática (bot). Ligado pelo botão AUTO.
##
## O que ele faz, em ordem de prioridade:
##  1. Vida abaixo de 70%: magia de cura; abaixo de 40%: poção primeiro.
##  Magias vêm antes do ataque comum. O fôlego é gasto até acabar e depois
##  carrega até 100% antes de atacar de novo (enquanto isso, só magias).
##  2. Come quando tem fome; acende a luz no escuro.
##  3. Rola para escapar quando um monstro perto termina o aviso de ataque.
##  4. Escolhe o monstro mais perto dentro da área de caça (não puxa chefes).
##     Guerreiro encosta e bate; arqueiro e mago mantêm distância.
##  5. Sem monstros: pega o loot por perto e volta ao centro da área.
## Lurar: com `lurar` > 1, antes de bater o bot junta essa quantidade de monstros atrás dele
## (vai até o próximo monstro quieto da área sem atacar). Começa a lutar antes se a vida cair
## abaixo de 50%, se não houver mais monstros para puxar ou se passar 45 s juntando.
## Se o jogador mexer no joystick, o bot devolve o controle enquanto o dedo estiver lá.

const RAIO_AREA := 2000.0      # não se afasta mais que isso de onde foi ligado
const RAIO_BUSCA := 800.0      # ataca monstros até essa distância do jogador

var main: Node
var ativo := false
var centro := Vector2.ZERO
var alvo: Node2D = null
var t_decisao := 0.0
var t_desvio := 0.0
var recarregando := false     # fôlego acabou: espera encher até 100% para atacar de novo

const OPCOES_LURAR := [1, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20]
const RAIO_GRUPO := 450.0      # monstros atrás do jogador até essa distância contam no grupo
const TEMPO_MAX_JUNTAR := 45.0
const VIDA_PARAR_JUNTAR := 0.5
var lurar := 1                 # quantos monstros juntar antes de matar (1 = mata um por um)
var juntando := false
var t_juntando := 0.0
var ultimo_motivo := ""

const VIDA_CURA := 0.7         # magia de cura abaixo disso
const VIDA_POCAO := 0.4        # poção abaixo disso


func ligar() -> void:
	ativo = true
	centro = main.player.global_position
	alvo = null
	recarregando = false
	juntando = lurar > 1
	t_juntando = 0.0
	main.player.usar_arma_da_melhor_skill()
	var extra := "" if lurar <= 1 else " Junta %d monstros antes de matar." % lurar
	main.hud.mensagem("Caça automática ligada. A área de caça é aqui.%s" % extra, Color(0.6, 1, 0.6))


## Troca a quantidade de monstros para lurar (próxima opção da lista, em ciclo).
func proximo_lurar() -> void:
	var i := OPCOES_LURAR.find(lurar)
	lurar = OPCOES_LURAR[(i + 1) % OPCOES_LURAR.size()]
	juntando = ativo and lurar > 1
	t_juntando = 0.0


## Quantos monstros estão atrás do jogador (perseguindo/atacando, perto).
func tamanho_grupo() -> int:
	var p: Node = main.player
	var n := 0
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not e.visible or e.eh_chefe or e.estado in ["parado", "voltar"]:
			continue
		if e.global_position.distance_to(p.global_position) < RAIO_GRUPO:
			n += 1
	return n


func desligar(motivo: String = "") -> void:
	if not ativo:
		return
	ativo = false
	alvo = null
	main.player.alvo_preferido = null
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

	# 1. sobreviver (a 2ª magia de toda vocação é a cura)
	if p.vida < p.vida_max() * VIDA_POCAO and p.mochila.has("pocao_vida") and t_decisao <= 0.0:
		p.usar_item("pocao_vida")
		t_decisao = 1.0
	elif p.vida < p.vida_max() * VIDA_CURA:
		_tentar_magia(p, 1)
	# fôlego: gasta tudo, depois carrega até o fim
	if p.stamina < p.custo_ataque():
		recarregando = true
	elif recarregando and p.stamina >= p.stamina_max() - 0.5:
		recarregando = false
	# 2. necessidades
	if p.fome < 30.0 and t_decisao <= 0.0:
		p.comer()
		t_decisao = 2.0
	if main.nivel_escuro > 0.3 and p.luz_restante <= 0.0 and p.mana >= p.custo_magia("luz") + 10.0:
		p.lancar_luz()

	# 3. desviar de golpes que vão acertar (o guerreiro aguenta o golpe e não rola: fica batendo)
	var corpo_a_corpo: bool = not p.classe_ataque() in ["arco", "cajado"]
	if t_desvio <= 0.0 and p.estado == "normal" and not corpo_a_corpo:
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

	# 4. lurar: junta o grupo antes de bater
	if lurar > 1:
		var grupo := tamanho_grupo()
		if juntando:
			t_juntando += delta
			var puxar: Node2D = null
			if grupo < lurar:
				puxar = _proximo_quieto()
			var motivo := ""
			if grupo >= lurar:
				motivo = "Juntou %d monstros: atacando!" % grupo
			elif p.vida < p.vida_max() * VIDA_PARAR_JUNTAR:
				motivo = "Vida baixa: atacando os %d que juntou." % grupo
			elif puxar == null and grupo > 0:
				motivo = "Sem mais monstros por perto: atacando os %d." % grupo
			elif t_juntando > TEMPO_MAX_JUNTAR and grupo > 0:
				motivo = "Demorou para juntar: atacando os %d." % grupo
			if motivo != "":
				juntando = false
				ultimo_motivo = motivo
				main.hud.mensagem(motivo, Color(1, 0.75, 0.4))
			else:
				p.alvo_preferido = null
				var ir := Vector2.ZERO
				var saco_j := _loot_proximo(260.0)
				if saco_j and grupo == 0:
					ir = (saco_j.global_position - p.global_position).normalized()
				elif puxar:
					ir = (puxar.global_position - p.global_position).normalized()
				else:
					var destino_j := _proximo_da_area()
					if destino_j != Vector2.INF:
						ir = (destino_j - p.global_position).normalized()
					elif p.global_position.distance_to(centro) > 120.0:
						ir = (centro - p.global_position).normalized()
				if not dedo_no_joystick:
					p.entrada = ir
				return
		elif grupo == 0 and not _monstro_encostado(p, 300.0):
			# grupo morto: pega o loot e volta a juntar
			if _loot_proximo(700.0) == null:
				juntando = true
				t_juntando = 0.0

	# 5. escolher alvo
	if alvo == null or not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or alvo.global_position.distance_to(centro) > RAIO_AREA + 200.0:
		alvo = _escolher_alvo()
	var classe: String = p.classe_ataque()
	var mover := Vector2.ZERO
	p.alvo_preferido = alvo
	# loot perto e nenhum monstro encostado: pega antes de seguir (não deixa item para trás)
	var saco := _loot_proximo(260.0 if alvo else 700.0)
	if saco and alvo and _monstro_encostado(p, 150.0):
		saco = null
	if saco:
		mover = (saco.global_position - p.global_position).normalized()
	elif alvo:
		var ate: Vector2 = alvo.global_position - p.global_position
		var dist := ate.length() - float(alvo.raio)
		if classe == "arco" or classe == "cajado":
			# fica perto o bastante para o tiro chegar antes de o monstro sair do caminho
			var alcance: float = 380.0 if classe == "cajado" else p.alcance_arco()
			var longe := minf(alcance * 0.62, 300.0)
			var perto := longe * 0.55
			if dist > longe:
				mover = ate.normalized()
			elif dist < perto:
				mover = -ate.normalized()
			if dist < alcance * 0.85:
				_atacar(p)
		else:
			if dist > 38.0:
				mover = ate.normalized()
			if dist < 60.0:
				_atacar(p)
	else:
		# 6. voltar ao centro
		# patrulha: vai até o monstro mais perto que mora dentro da área
		var destino := _proximo_da_area()
		if destino != Vector2.INF:
			mover = (destino - p.global_position).normalized()
		elif p.global_position.distance_to(centro) > 120.0:
			mover = (centro - p.global_position).normalized()
	if not dedo_no_joystick:
		p.entrada = mover


## Magia de ataque primeiro; o ataque comum só se a magia não saiu e o fôlego não está carregando.
func _atacar(p: Node) -> void:
	if _tentar_magia(p, 0, _custo_cura(p)):
		return
	if recarregando:
		return
	# mago/curandeiro: o orbe gasta mana; guarda sempre o bastante para uma cura
	if p.vocacao in ["mago", "curandeiro"] and p.mana >= p.CUSTO_ORBE and p.mana < p.CUSTO_ORBE + _custo_cura(p):
		return
	p.atacar()


## Lança a magia só se ela pode sair agora (sem mensagens de "sem mana" ou "vida cheia").
## reserva: mana que precisa sobrar depois (para a cura).
func _tentar_magia(p: Node, indice: int, reserva: float = 0.0) -> bool:
	var lista: Array = p.magias()
	if indice >= lista.size() or p.estado != "normal" or p.cd_magia > 0.0:
		return false
	var id: String = lista[indice]
	if p.mana < p.custo_magia(id) + reserva:
		return false
	if indice == 1 and p.vida >= p.vida_max():
		return false
	if id == "golpe" and main.inimigo_mais_proximo(p.global_position, float(p.MAGIAS[id]["alcance"])) == null:
		return false
	p.lancar_magia(indice)
	return p.cd_magia > 0.0


func _custo_cura(p: Node) -> float:
	var lista: Array = p.magias()
	return p.custo_magia(lista[1]) if lista.size() > 1 else 0.0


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


## Monstro mais perto do jogador, dentro da área, que ainda não está atrás dele (para puxar).
func _proximo_quieto() -> Node2D:
	var p: Node = main.player
	var melhor: Node2D = null
	var melhor_d := 1400.0
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.eh_chefe or e.is_queued_for_deletion() or e.estado != "parado":
			continue
		if e.global_position.distance_to(centro) > RAIO_AREA:
			continue
		var d: float = e.global_position.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	return melhor


## Saco de loot mais perto dentro do raio (e da área de caça).
func _loot_proximo(raio: float) -> Node2D:
	var p: Node = main.player
	var melhor: Node2D = null
	var melhor_d := raio
	for filho in main.entidades.get_children():
		if not "itens" in filho or filho.is_queued_for_deletion():
			continue
		var d: float = filho.global_position.distance_to(p.global_position)
		if d < melhor_d and filho.global_position.distance_to(centro) < RAIO_AREA + 300.0:
			melhor_d = d
			melhor = filho
	return melhor


func _monstro_encostado(p: Node, raio: float) -> bool:
	for e in get_tree().get_nodes_in_group("inimigos"):
		if e.visible and e.estado != "parado" and e.global_position.distance_to(p.global_position) < raio + float(e.raio):
			return true
	return false
