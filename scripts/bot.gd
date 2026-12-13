extends Node
## Caça automática (bot). Ligado pelo botão AUTO.
##
## O que ele faz, em ordem de prioridade:
##  1. Vida abaixo de 70%: magia de cura; abaixo de 40%: poção primeiro.
##  Magias vêm antes do ataque comum. O fôlego é gasto até acabar e depois
##  carrega até 100% antes de atacar de novo (enquanto isso, só magias).
##  2. Come quando tem fome; acende a luz no escuro.
##  3. De longe: só rola quando fica cercado (sem saída). No resto, anda em círculo (kite) em volta do grupo.
##  4. Escolhe o monstro mais perto dentro da área de caça (não puxa chefes).
##     Guerreiro encosta e bate; arqueiro e mago andam em círculo em volta dos monstros, atirando para dentro.
##  5. Sem monstros: pega o loot por perto e volta ao centro da área.
## Lurar: com `lurar` > 1, antes de bater o bot junta essa quantidade de monstros atrás dele
## (vai até o próximo monstro quieto da área sem atacar). Começa a lutar antes se a vida cair
## abaixo de 50%, se não houver mais monstros para puxar ou se passar 45 s juntando.
## Se o jogador mexer no joystick, o bot devolve o controle enquanto o dedo estiver lá.

const OPCOES_AREA := [500, 800, 1200, 1600, 2000, 3000, 4000, 5000, 6500, 8000]
var raio_area := 1200.0        # círculo de caça: não se afasta mais que isso de onde foi ligado
var mesmo_bioma := true        # só caça monstros da região (bioma) onde foi ligado
var regiao := ""               # nome da região onde foi ligado
const RAIO_BUSCA := 800.0      # ataca monstros até essa distância do jogador

# destravar: se o bot manda andar e o personagem não sai do lugar (monstro ou árvore na frente)
var t_checar_preso := 0.0
var pos_checada := Vector2.ZERO
var t_contorno := 0.0
var dir_contorno := Vector2.ZERO
var lado_contorno := 1.0
var vezes_preso := 0           # checagens seguidas sem sair do lugar
var ignorados := {}            # id do monstro -> segundos que o bot deixa de tentar puxá-lo
var puxando: Node2D = null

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

# De longe (arqueiro, mago, curandeiro): com monstros atrás, puxa em linha reta e atira andando; com o grupo
# completo, fica parado atirando e só se afasta quando chegam perto. Só rola quando fica cercado (sem saída).
const KITE_PERTO := 520.0      # monstros perseguindo até essa distância contam como "atrás"
var fugindo := false
var dir_suave := Vector2.ZERO
const RECARGA_LONGE := 0.5     # de longe volta a atirar com metade do fôlego (andando, não precisa esperar encher)
var rolagens := 0              # quantas vezes rolou para sair do cerco (teste)
# Bater a partir de: com o lurar ligado, começa a atacar quando o grupo chega nisso (0 = só quando juntar o limite).
# Quem luta de longe continua puxando até o limite do lurar enquanto ataca.
var bater := 0
# Volta a lurar: quando o grupo cai para isso (ou menos), volta a puxar levando os que sobraram (0 = só com o grupo morto).
var voltar := 0

const VIDA_CURA := 0.7         # magia de cura abaixo disso
const VIDA_POCAO := 0.4        # poção abaixo disso


func ligar() -> void:
	ativo = true
	centro = main.player.global_position
	regiao = main.world.nome_regiao(centro) if main.world else ""
	alvo = null
	ignorados.clear()
	vezes_preso = 0
	recarregando = false
	juntando = lurar > 1
	t_juntando = 0.0
	if main.caca_fora:
		main.caca_fora.zerar()
	main.player.usar_arma_da_melhor_skill()
	var extra := "" if lurar <= 1 else " Junta %d monstros antes de matar." % lurar
	var onde := " (só em %s)" % regiao if mesmo_bioma and regiao != "" else ""
	main.hud.mensagem("Caça automática ligada: círculo de %d m aqui%s.%s" % [int(raio_area / 10.0), onde, extra], Color(0.6, 1, 0.6))


## Troca o tamanho do círculo de caça (próxima opção, em ciclo).
func proxima_area() -> void:
	var i := OPCOES_AREA.find(int(raio_area))
	raio_area = float(OPCOES_AREA[(i + 1) % OPCOES_AREA.size()])


## O monstro (ou o ponto) está dentro do círculo e, se ligado, na mesma região de onde o bot começou.
func na_area(pos: Vector2) -> bool:
	if pos.distance_to(centro) > raio_area:
		return false
	if mesmo_bioma and regiao != "" and main.world and main.world.nome_regiao(pos) != regiao:
		return false
	return true


## A partir de quantos monstros no grupo o bot começa a bater (nunca mais que o limite do lurar).
func limite_bater() -> int:
	return lurar if bater <= 0 or bater >= lurar else bater


## Com quantos monstros no grupo o bot volta a puxar (0 = desligado; sempre menos que o "bater a partir de").
func limite_voltar() -> int:
	return voltar if voltar > 0 and voltar < limite_bater() else 0


func proximo_voltar() -> void:
	var opcoes: Array = [0]
	for n in range(1, mini(limite_bater(), 9)):
		opcoes.append(n)
	var i := opcoes.find(voltar)
	voltar = opcoes[(i + 1) % opcoes.size()]


## Troca o "bater a partir de" (opções até o limite do lurar; depois do limite volta para "só com todos").
func proximo_bater() -> void:
	var opcoes: Array = OPCOES_LURAR.filter(func(n): return n >= 2 and n < lurar)
	opcoes.append(0)
	var i := opcoes.find(bater)
	bater = opcoes[(i + 1) % opcoes.size()]


## Troca a quantidade de monstros para lurar (próxima opção da lista, em ciclo).
func proximo_lurar() -> void:
	var i := OPCOES_LURAR.find(lurar)
	lurar = OPCOES_LURAR[(i + 1) % OPCOES_LURAR.size()]
	if bater >= lurar:
		bater = 0
	juntando = ativo and lurar > 1
	t_juntando = 0.0


## Monstros perto do jogador (12/12 noite: o bot varria os ~2200 monstros do mapa 7 vezes por passo de física
## e gastava ~220 ms por segundo no PC, mesmo sem monstro perto). Agora uma varredura a cada 0,15 s guarda só
## os que estão a até RAIO_CANDIDATOS (todas as buscas do bot são a até 1400 px do jogador).
const RAIO_CANDIDATOS := 2200.0
var _candidatos: Array = []
var _t_candidatos := -1000000
var _pos_candidatos := Vector2.INF
var _n_grupo := -1


func _inimigos() -> Array:
	var p: Node = main.player
	var agora := Time.get_ticks_msec()
	var n_grupo := get_tree().get_node_count_in_group("inimigos")
	if agora - _t_candidatos > 150 or n_grupo != _n_grupo or p.global_position.distance_squared_to(_pos_candidatos) > 300.0 * 300.0:
		_t_candidatos = agora
		_n_grupo = n_grupo
		_pos_candidatos = p.global_position
		_candidatos.clear()
		var r2 := RAIO_CANDIDATOS * RAIO_CANDIDATOS
		for e in get_tree().get_nodes_in_group("inimigos"):
			if e.global_position.distance_squared_to(_pos_candidatos) < r2:
				_candidatos.append(e)
		return _candidatos
	# algum morreu/sumiu desde a varredura: tira da lista
	for e in _candidatos:
		if not is_instance_valid(e):
			_candidatos = _candidatos.filter(func(x): return is_instance_valid(x))
			break
	return _candidatos


## Quantos monstros estão atrás do jogador (perseguindo/atacando, perto).
func tamanho_grupo() -> int:
	var p: Node = main.player
	var n := 0
	for e in _inimigos():
		if not e.visible or (e.eh_chefe and not _boss_da_arena(e)) or e.estado in ["parado", "voltar"]:
			continue
		if e.global_position.distance_to(p.global_position) < RAIO_GRUPO:
			n += 99 if e.eh_chefe else 1   # boss da arena: já é o "grupo" inteiro (não fica esperando lurar)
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
	var t0 := Time.get_ticks_usec()
	_passo_bot(delta)
	var d = main.diag if main else null
	if d:
		d.medir("bot", Time.get_ticks_usec() - t0)


func _passo_bot(delta: float) -> void:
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
	elif recarregando and p.stamina >= (p.stamina_max() * RECARGA_LONGE if p.classe_ataque() in ["arco", "cajado"] else p.stamina_max() - 0.5):
		recarregando = false
	# 2. necessidades
	# comer: o auto comer do jogador cuida disso; se ele estiver desligado, o bot come mesmo assim
	if not p.auto_comer and p.fome < 30.0 and t_decisao <= 0.0 and p.melhor_comida() != "":
		p.usar_item(p.melhor_comida(), false)
		t_decisao = 2.0
	if main.nivel_escuro > 0.3 and p.luz_restante <= 0.0 and p.mana >= p.custo_magia("luz") + 10.0:
		p.lancar_luz()

	# 3. de longe (arqueiro, mago, curandeiro): não rola à toa; só rola para sair quando fica cercado (trapado)
	#    (o guerreiro aguenta o golpe e não rola: fica batendo)
	var corpo_a_corpo: bool = not p.classe_ataque() in ["arco", "cajado"]
	if not corpo_a_corpo and t_desvio <= 0.0 and p.estado == "normal" and not dedo_no_joystick:
		var fuga := _saida_do_cerco(p)
		if fuga != Vector2.ZERO:
			p.entrada = fuga
			p.direcao = fuga
			p.esquivar()
			if p.estado == "esquiva":
				rolagens += 1
			t_desvio = 1.0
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
			elif grupo >= limite_bater():
				motivo = ("Já são %d: atacando e puxando até %d." % [grupo, lurar]) if not corpo_a_corpo else ("Já são %d: atacando!" % grupo)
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
				var saco_j := _loot_proximo(700.0 if grupo == 0 else 200.0)
				puxando = null
				if saco_j:
					ir = (saco_j.global_position - p.global_position).normalized()
				elif puxar:
					puxando = puxar
					ir = (puxar.global_position - p.global_position).normalized()
				else:
					ir = _patrulha(p)
				if corpo_a_corpo and grupo > 0:
					ir *= _ritmo_do_grupo(p)   # não deixa os mais lentos para trás (longe do aggro eles desistem)
					_magia_andando(p)          # junta sem parar de soltar magia nos que estão perto
				_andar(p, ir, dedo_no_joystick, delta)
				# caminho bloqueado (monstro do grupo ou árvore na frente) e não sai do lugar: luta com o que juntou
				if vezes_preso >= 6 and grupo > 0:
					juntando = false
					ultimo_motivo = "Caminho bloqueado: atacando os %d." % grupo
					main.hud.mensagem(ultimo_motivo, Color(1, 0.75, 0.4))
					vezes_preso = 0
				return
		elif grupo == 0 and not _monstro_encostado(p, 300.0):
			# grupo morto: pega o loot e volta a juntar
			if _loot_proximo(700.0) == null:
				juntando = true
				t_juntando = 0.0
		elif grupo > 0 and grupo <= limite_voltar() and not (corpo_a_corpo and _morre_com_magia(p)):
			# sobraram poucos: volta a puxar levando esses junto (não perde tempo matando um só)
			# (guerreiro: se um deles morre com mais uma magia, solta antes de sair)
			juntando = true
			t_juntando = 0.0
			ultimo_motivo = "Sobraram %d: puxando mais." % grupo
			main.hud.mensagem(ultimo_motivo, Color(1, 0.75, 0.4))

	puxando = null
	# 5. escolher alvo
	if alvo == null or not is_instance_valid(alvo) or alvo.is_queued_for_deletion() or alvo.global_position.distance_to(centro) > raio_area + 200.0:
		alvo = _escolher_alvo()
	var classe: String = p.classe_ataque()
	var mover := Vector2.ZERO
	p.alvo_preferido = alvo
	# loot perto e nenhum monstro encostado: pega antes de seguir (não deixa item para trás)
	# (vai até 700 px mesmo com alvo, desde que nenhum monstro esteja atrás dele)
	var saco := _loot_proximo(700.0)
	if saco and alvo and _monstro_encostado(p, 150.0):
		saco = _loot_proximo(120.0)
	elif saco and (classe == "arco" or classe == "cajado") and _perseguidores(p, KITE_PERTO).size() > 0:
		saco = _loot_proximo(120.0)  # kitando: não sai do círculo para buscar loot longe
	if saco:
		mover = (saco.global_position - p.global_position).normalized()
	elif alvo:
		var ate: Vector2 = alvo.global_position - p.global_position
		var dist := ate.length() - float(alvo.raio)
		if classe == "arco" or classe == "cajado":
			# fica perto o bastante para o tiro chegar antes de o monstro sair do caminho
			var alcance: float = 380.0 if classe == "cajado" else p.alcance_arco()
			var longe := minf(alcance * 0.62, 300.0)
			# com monstros atrás, mira sempre no mais perto deles (o alvo antigo pode ter ficado para trás)
			var perto_mim := _perseguidores(p, KITE_PERTO)
			if not perto_mim.is_empty():
				var melhor_e: Node2D = null
				var melhor_d := INF
				for e in perto_mim:
					var d_e: float = e.global_position.distance_to(p.global_position)
					if d_e < melhor_d:
						melhor_d = d_e
						melhor_e = e
				alvo = melhor_e
				p.alvo_preferido = alvo
				ate = alvo.global_position - p.global_position
				dist = ate.length() - float(alvo.raio)
			# monstro que também atira de longe (hunt um por um): fugir dele não adianta (ele fica atirando
			# de 440 px e o orbe só chega a 380); vai para perto e bate (12/12: o mago parava de atacar)
			var de_longe: bool = alvo.def.get("distancia", false) and not alvo.eh_chefe
			var k := Vector2.INF if de_longe else _mover_de_longe(p, delta, alcance)
			if k != Vector2.INF:
				mover = k   # monstros atrás: puxa em linha reta / se afasta atirando
			elif dist > longe:
				mover = ate.normalized()
			if dist < alcance * 0.85 or (de_longe and dist < _alcance_magia(p) * 0.85):
				_atacar(p)
		else:
			if dist > 38.0:
				mover = ate.normalized()
			if dist < 60.0:
				_atacar(p)
	else:
		# 6. voltar ao centro
		# patrulha: vai até o monstro mais perto que mora dentro da área
		mover = _patrulha(p)
	# preso atrás de um monstro que bloqueia o caminho até o alvo: bate nele primeiro
	if vezes_preso >= 3 and alvo:
		var bloqueio: Node2D = main.inimigo_mais_proximo(p.global_position, 70.0)
		if bloqueio and bloqueio != alvo and not bloqueio.eh_chefe:
			alvo = bloqueio
			vezes_preso = 0
	_andar(p, mover, dedo_no_joystick, delta)


## Guerreiro juntando: anda no ritmo do monstro mais atrasado. Até RITMO_LIVRE de distância vai na velocidade toda
## (perseguindo, o monstro só desiste longe de casa E além do aggro, ~300);
## daí até RITMO_ESPERA vai diminuindo; mais longe que isso para e espera (passando do aggro, longe de casa, eles desistem).
const RITMO_LIVRE := 200.0    # 11/12: era 150/240 (a hunt ficou lenta); os monstros fortes agora são mais rápidos
const RITMO_ESPERA := 285.0
func _ritmo_do_grupo(p: Node) -> float:
	var mais_longe := 0.0
	for e in _perseguidores(p, 900.0):
		if e.estado != "perseguir":
			continue
		mais_longe = maxf(mais_longe, e.global_position.distance_to(p.global_position) - float(e.raio))
	if mais_longe <= RITMO_LIVRE:
		return 1.0
	return clampf(1.0 - (mais_longe - RITMO_LIVRE) / (RITMO_ESPERA - RITMO_LIVRE), 0.0, 1.0)


## Monstros acordados (perseguindo/atacando) até `raio` do jogador.
func _perseguidores(p: Node, raio: float) -> Array:
	var lista: Array = []
	for e in _inimigos():
		if not e.visible or (e.eh_chefe and not _boss_da_arena(e)) or e.is_queued_for_deletion() or e.estado in ["parado", "voltar"]:
			continue
		if e.global_position.distance_to(p.global_position) < raio:
			lista.append(e)
	return lista


## Movimento de quem luta de longe com monstros atrás (ou Vector2.INF se não há nenhum).
##  - ainda não juntou o limite do lurar: segue em linha reta até o próximo monstro quieto, atirando para trás
##    (se já passou do "bater a partir de");
##  - juntou tudo (ou não há mais monstro para puxar): fica parado atirando enquanto o mais perto está longe
##    (PARAR); quando ele chega perto (ANDAR), anda para longe do grupo, atirando. Perto da borda do círculo de
##    caça faz uma curva larga para dentro. A direção muda devagar (sem ficar virando de um lado para o outro).
func _mover_de_longe(p: Node, delta: float, alcance: float) -> Vector2:
	var grupo := _perseguidores(p, 900.0)   # inclui os que ficaram para trás (para esperar por eles)
	if grupo.is_empty() or _perseguidores(p, KITE_PERTO).is_empty():
		fugindo = false
		return Vector2.INF
	var pos: Vector2 = p.global_position
	var meio := Vector2.ZERO
	var ancora := Vector2.ZERO   # meio das casas do grupo: longe delas (~950 px) eles desistem
	var mais_perto := INF
	var mais_longe := 0.0
	for e in grupo:
		meio += e.global_position
		ancora += e.casa
		var d_e: float = e.global_position.distance_to(pos) - float(e.raio)
		mais_perto = minf(mais_perto, d_e)
		mais_longe = maxf(mais_longe, d_e)
	meio /= grupo.size()
	ancora /= grupo.size()
	var desejo := Vector2.ZERO
	var puxar: Node2D = null
	if lurar > 1 and grupo.size() < lurar:
		puxar = _proximo_quieto(650.0)   # só puxa o que está perto (longe, o grupo desiste e volta para casa)
	if puxar:
		puxando = puxar
		desejo = (puxar.global_position - pos).normalized()
		fugindo = true
	else:
		puxando = null
		# fica numa faixa de distância: perto o bastante para eles não desistirem (aggro ~300), longe dos golpes
		var parar := minf(alcance * 0.55, 230.0)
		if mais_perto > parar:
			fugindo = false
		elif mais_perto < parar * 0.65:
			fugindo = true
		if not fugindo:
			dir_suave = Vector2.ZERO
			return Vector2.ZERO   # longe o bastante: fica parado atirando
		desejo = (pos - meio).normalized() if pos.distance_to(meio) > 1.0 else Vector2.RIGHT
		# longe das casas do grupo (ou da borda do círculo de caça): curva larga para dentro, sempre para o
		# mesmo lado em que já está andando (não fica virando de um lado para o outro)
		var ref := ancora if ancora.distance_to(centro) < raio_area else centro
		var rel := pos - ref
		var limite := minf(420.0, raio_area * 0.5)
		if rel.length() > limite:
			var tang := rel.normalized().orthogonal()
			var base := dir_suave if dir_suave != Vector2.ZERO else desejo
			if tang.dot(base) < 0.0:
				tang = -tang
			var peso := clampf((rel.length() - limite) / 200.0, 0.0, 1.0)
			desejo = (desejo * (1.0 - peso) + (tang - rel.normalized() * 0.7) * peso).normalized()
	# não entra no meio do grupo: se o caminho passa por um monstro perto, desvia pelo lado
	for e in grupo:
		var ate: Vector2 = e.global_position - pos
		if ate.length() < 110.0 + float(e.raio) and ate.normalized().dot(desejo) > 0.6:
			desejo = (desejo - ate.normalized() * 1.2).normalized()
	if dir_suave == Vector2.ZERO:
		dir_suave = desejo
	else:
		dir_suave = dir_suave.lerp(desejo, minf(1.0, 4.0 * delta)).normalized()
	# não deixa o grupo para trás (longe demais eles desistem e voltam para casa): anda mais devagar
	var ritmo := 1.0
	if mais_longe > 260.0:
		ritmo = clampf(1.0 - (mais_longe - 260.0) / 120.0, 0.35, 1.0)
	if mais_perto < 90.0:
		ritmo = 1.0   # encostando: sai na velocidade toda
	return dir_suave * ritmo


## Cercado: monstros encostados de quase todos os lados, ou preso com monstro encostado.
## Devolve a direção para rolar (o rolamento atravessa os monstros) ou ZERO.
func _saida_do_cerco(p: Node) -> Vector2:
	var angulos: Array = []
	var soma := Vector2.ZERO
	for e in _inimigos():
		if not e.visible or e.estado in ["parado", "voltar"]:
			continue
		var ate: Vector2 = e.global_position - p.global_position
		if ate.length() < float(e.raio) + 13.0 + 26.0:
			angulos.append(ate.angle())
			soma += ate.normalized()
	if angulos.is_empty():
		return Vector2.ZERO
	angulos.sort()
	var maior := 0.0
	var meio_vao := 0.0
	for i in angulos.size():
		var a: float = angulos[i]
		var b: float = angulos[(i + 1) % angulos.size()] + (TAU if i == angulos.size() - 1 else 0.0)
		if b - a > maior:
			maior = b - a
			meio_vao = a + (b - a) / 2.0
	var cercado := angulos.size() >= 3 and maior < deg_to_rad(150.0)
	var preso := vezes_preso >= 2 and angulos.size() >= 1
	if not cercado and not preso:
		return Vector2.ZERO
	if angulos.size() == 1 or maior >= deg_to_rad(90.0):
		return Vector2.from_angle(meio_vao)
	return -soma.normalized() if soma.length() > 0.1 else Vector2.from_angle(meio_vao)


## Sem monstro à vista: vai até o monstro vivo mais perto da área; se não houver, anda em volta do círculo.
func _patrulha(p: Node) -> Vector2:
	var destino := _proximo_da_area()
	if destino != Vector2.INF:
		return (destino - p.global_position).normalized()
	var rel: Vector2 = p.global_position - centro
	var r_ronda := minf(raio_area * 0.5, 600.0)
	if rel.length() > r_ronda + 150.0:
		return -rel.normalized()
	if rel.length() < 1.0:
		rel = Vector2.RIGHT
	# gira em volta do centro, puxando de leve para o raio da ronda
	return (rel.normalized().orthogonal() + rel.normalized() * (r_ronda - rel.length()) / 300.0).normalized()


## Põe a direção no personagem, mas se ele não sair do lugar (monstro ou obstáculo na frente)
## contorna pelo lado por um tempo; preso de novo, troca de lado. Quem não sai do lugar
## tentando puxar um monstro deixa esse monstro de lado por 20 s.
func _andar(p: Node, dir: Vector2, dedo: bool, delta: float) -> void:
	for id in ignorados.keys():
		ignorados[id] -= delta
		if ignorados[id] <= 0.0:
			ignorados.erase(id)
	if dedo:
		vezes_preso = 0
		return
	t_checar_preso -= delta
	t_contorno -= delta
	if dir == Vector2.ZERO:
		vezes_preso = 0
		t_checar_preso = 0.4
		pos_checada = p.global_position
		p.entrada = Vector2.ZERO
		return
	if t_checar_preso <= 0.0:
		var andou: float = p.global_position.distance_to(pos_checada)
		# andando devagar de propósito (esperando o grupo): o limite de "preso" acompanha a velocidade pedida
		if dir.length() < 0.3:
			vezes_preso = 0
		elif andou < 14.0 * minf(dir.length(), 1.0) and p.estado == "normal":
			vezes_preso += 1
			lado_contorno = -lado_contorno if vezes_preso % 2 == 0 else lado_contorno
			dir_contorno = (dir.orthogonal() * lado_contorno + dir * 0.25).normalized()
			t_contorno = 0.55
			if vezes_preso >= 4 and puxando and is_instance_valid(puxando):
				ignorados[puxando.get_instance_id()] = 20.0
		elif andou > 40.0:
			vezes_preso = 0
		pos_checada = p.global_position
		t_checar_preso = 0.4
	p.entrada = dir_contorno if t_contorno > 0.0 else dir


## Até onde vai a magia de ataque (0 se não há magia de alvo).
func _alcance_magia(p: Node) -> float:
	var lista: Array = p.magias()
	if lista.is_empty():
		return 0.0
	return float(p.MAGIAS[lista[0]].get("alcance", 0.0))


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


## Guerreiro lurando (dono, 11/12): "nunca parar de usar habilidade andando com monstros perto".
## Solta a magia de ataque sem parar de andar quando há monstro no alcance dela. Só gasta mana
## (o fôlego fica para correr) e guarda o bastante para uma cura.
func _magia_andando(p: Node) -> bool:
	var lista: Array = p.magias()
	if lista.is_empty() or p.cd_magia > 0.0 or p.estado != "normal":
		return false
	var cfg: Dictionary = p.MAGIAS[lista[0]]
	var raio := float(cfg.get("area", cfg.get("alcance", 90.0))) * 0.9
	if main.inimigo_mais_proximo(p.global_position, raio) == null:
		return false
	return _tentar_magia(p, 0, _custo_cura(p))


## Algum monstro perto morre com mais uma magia de ataque (para não sair lurando e deixá-lo para trás).
func _morre_com_magia(p: Node) -> bool:
	var lista: Array = p.magias()
	if lista.is_empty() or p.mana < p.custo_magia(lista[0]) + _custo_cura(p):
		return false
	var cfg: Dictionary = p.MAGIAS[lista[0]]
	var raio := float(cfg.get("area", cfg.get("alcance", 90.0)))
	var estimado := float(p.rolar_dano_medio()) * float(cfg.get("mult", 1.0)) * 0.8
	for e in _inimigos():
		if e.visible and not e.eh_chefe and e.vida > 0.0 and e.vida <= estimado and e.global_position.distance_to(p.global_position) < raio:
			return true
	return false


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


## Boss na arena onde o jogador está: o bot luta com ele (os chefes do mapa ele continua evitando).
func _boss_da_arena(e: Node) -> bool:
	return e.def.get("boss", false) and main.world.arena_boss_em(main.player.global_position) == e.tipo


func _escolher_alvo() -> Node2D:
	var p: Node = main.player
	var melhor: Node2D = null
	var melhor_d := RAIO_BUSCA
	for e in _inimigos():
		if (e.eh_chefe and not _boss_da_arena(e)) or e.is_queued_for_deletion():
			continue
		if _boss_da_arena(e):
			return e
		# monstro já atrás do jogador sempre conta (defende-se); os outros só dentro da área
		if e.estado == "parado" and not na_area(e.global_position):
			continue
		if e.estado != "parado" and e.global_position.distance_to(centro) > raio_area + 200.0:
			continue
		var d: float = e.global_position.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	return melhor


## Spawns com a casa dentro da área de caça (12/12 noite: varrer os ~2200 spawns com nome_regiao a cada
## passo pesava ~125 ms por segundo com o bot sem monstro perto). Refaz quando a área muda ou a cada 5 s.
var _spawns_area: Array = []
var _chave_spawns := ""
var _t_spawns := -1000000


func _spawns_da_area() -> Array:
	var chave := "%s|%s|%s|%s|%d" % [centro, raio_area, regiao, mesmo_bioma, main.spawns.size()]
	var agora := Time.get_ticks_msec()
	if chave != _chave_spawns or agora - _t_spawns > 5000:
		_chave_spawns = chave
		_t_spawns = agora
		_spawns_area.clear()
		for s in main.spawns:
			var no = s["no"]
			var casa: Vector2 = no.casa if no != null and is_instance_valid(no) else s["pos"]
			if na_area(casa):
				_spawns_area.append(s)
	return _spawns_area


## Posição do monstro vivo mais perto do jogador cuja casa fica dentro da área de caça.
func _proximo_da_area() -> Vector2:
	var p: Node = main.player
	var melhor := Vector2.INF
	var melhor_d := INF
	for s in _spawns_da_area():
		var no = s["no"]
		if no == null or not is_instance_valid(no) or no.eh_chefe:
			continue
		var casa: Vector2 = no.casa
		if ignorados.has(no.get_instance_id()):
			continue
		var d: float = casa.distance_to(p.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = casa
	return melhor


## Monstro mais perto do jogador, dentro da área, que ainda não está atrás dele (para puxar).
func _proximo_quieto(max_d: float = 1400.0) -> Node2D:
	var p: Node = main.player
	var melhor: Node2D = null
	var melhor_d := max_d
	for e in _inimigos():
		if e.eh_chefe or e.is_queued_for_deletion() or e.estado != "parado":
			continue
		if not na_area(e.global_position) or ignorados.has(e.get_instance_id()):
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
		if d < melhor_d and filho.global_position.distance_to(centro) < raio_area + 400.0:
			melhor_d = d
			melhor = filho
	return melhor


func _monstro_encostado(p: Node, raio: float) -> bool:
	for e in _inimigos():
		if e.visible and e.estado != "parado" and e.global_position.distance_to(p.global_position) < raio + float(e.raio):
			return true
	return false
