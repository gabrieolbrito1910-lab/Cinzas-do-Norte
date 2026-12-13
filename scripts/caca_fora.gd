extends Node
## Caça com o jogo minimizado.
##
## No celular o Android congela o jogo quando ele vai para segundo plano: nada roda.
## Por isso este sistema mede o que o bot rende de verdade enquanto caça (monstros mortos
## por tipo, loot pego, poções e comida gastas, treino de skills) nos últimos 10 minutos
## e, quando o jogo volta (minimizado ou fechado com o bot ligado), credita o tempo fora
## com esse mesmo ritmo. As poções e a comida usadas são descontadas da mochila: se
## acabarem, ele continua caçando, mas mais devagar (RITMO_SEM_POCAO). Máximo de LIMITE_HORAS por vez.
##
## Garantias para a noite toda (dono, 10/12):
## - o ritmo de cada lugar fica guardado (`recordes`, no save): religar o bot ou trocar de lugar não zera;
## - sem medição nenhuma, usa uma estimativa pelos monstros em volta (`_estimar`), nunca "nada";
## - se o celular deixar o jogo rodando devagar em segundo plano (em vez de congelar), o tempo que
##   a física não andou é somado e creditado (`perdido`);
## - com o bot ligado a tela não apaga sozinha.

const INTERVALO_AMOSTRA := 15.0     # segundos de caça entre fotos dos contadores
const MAX_AMOSTRAS := 41            # 41 fotos de 15 s = janela de 10 minutos
const MINIMO_MEDIDO := 30.0         # meio minuto de caça já dá um ritmo medido
const MINIMO_RECORDE := 120.0       # medição boa para guardar como ritmo do lugar
const RITMO_SEM_POCAO := 0.5        # sem poção/comida ele segue caçando a 50%
const MORTES_ESTIMADAS := 2.0 / 60.0  # estimativa sem medição: 2 monstros por minuto
const LOTE_PERDIDO := 20.0          # credita o tempo "em câmera lenta" de 20 em 20 s
const LIMITE_HORAS := 12.0
const GAP_MINIMO := 5.0             # pausas menores que isso não contam (engasgos)
# Casa de caça (dono, 11/12): guarda o recorde de XP/h da hunt e rende sozinha com o jogo fechado.
const LIMITE_CASA_HORAS := 24.0     # máximo creditado por vez pela casa ("não deixar 1 semana sem entrar")
const JANELA_RECORDE_CASA := 590.0  # o recorde é a média dos últimos 10 min de caça (não um pico)
const RAIO_CASA := 6000.0           # o bot tem de caçar a até essa distância da casa (mesma hunt)
const GAP_CASA := 30.0              # sem o bot, só conta como "fora" a partir de 30 s

var main: Node

# contadores acumulados desde que o bot foi ligado
var t_caca := 0.0
var mortes := {}       # tipo do monstro -> quantos
var ganhos := {}       # id do item -> quantos pegou
var gastos := {}       # id do item -> quantos usou
var treinos := {}      # skill -> tentativas
var amostras: Array = []
var t_amostra := 0.0
var aplicando := false
var relogio := 0.0     # relógio real do último quadro (para achar o tempo minimizado)

# ritmo (por segundo) guardado no save para o caso do app ser fechado
var taxas := {}
var ultimo_resumo := {}
var recordes := {}     # nome da região -> taxas medidas lá (guardado no save)
var estimado := false  # as taxas atuais são estimativa (sem medir)
var perdido := 0.0     # tempo real que a física não andou com o bot ligado (jogo lento em 2º plano)
var fisica := 0.0      # tempo de física desde o último _process
var tela_ligada := false
## Casa de caça: {"x", "y", "regiao", "taxas" (ritmo do recorde), "xp_h", "rendeu_xp", "rendeu_moedas"}
var casa := {}


func _ready() -> void:
	# roda até com painel aberto, para o relógio não confundir painel com minimizado
	process_mode = Node.PROCESS_MODE_ALWAYS


## Ligar o bot zera os contadores, mas o ritmo não some: usa o guardado do lugar ou uma estimativa.
func zerar() -> void:
	t_caca = 0.0
	mortes = {}
	ganhos = {}
	gastos = {}
	treinos = {}
	amostras = []
	t_amostra = 0.0
	perdido = 0.0
	var reg: String = main.bot.regiao if main and main.bot else ""
	if recordes.has(reg):
		taxas = recordes[reg].duplicate(true)
		estimado = false
	else:
		taxas = _estimar()
		estimado = not taxas.is_empty()


## Ritmo estimado sem medir: os monstros que nascem em volta do bot, 2 por minuto, só XP e moedas.
func _estimar() -> Dictionary:
	if main == null or main.bot == null:
		return {}
	var centro: Vector2 = main.bot.centro
	var raio: float = maxf(900.0, float(main.bot.raio_area))
	var conta := {}
	var total := 0
	for sp in main.spawns:
		if Data.INIMIGOS.has(sp["tipo"]) and not sp.has("chefe") and not sp.get("diario", false) and not sp.has("boss") \
				and centro.distance_to(sp["pos"]) < raio:
			conta[sp["tipo"]] = int(conta.get(sp["tipo"], 0)) + 1
			total += 1
	if total == 0:
		return {}
	var m := {}
	var moedas := 0.0
	for tipo in conta.keys():
		var r := MORTES_ESTIMADAS * float(conta[tipo]) / total
		m[tipo] = r
		for linha in Data.INIMIGOS[tipo]["loot"]:
			if linha[0] == "moedas":
				moedas += r * float(linha[1]) * (float(linha[2]) + float(linha[3])) * 0.5
	return {"segundos": 0.0, "mortes": m, "ganhos": {"moedas": moedas} if moedas > 0.0 else {}, "gastos": {}, "treinos": {}}


func _contando() -> bool:
	return not aplicando and main != null and main.bot != null and main.bot.ativo


func matou(tipo: String) -> void:
	if _contando():
		mortes[tipo] = int(mortes.get(tipo, 0)) + 1


func pegou(id: String, qtd: int) -> void:
	if _contando():
		ganhos[id] = int(ganhos.get(id, 0)) + qtd


func gastou(id: String, qtd: int = 1) -> void:
	if main and main.diag:
		main.diag.gastou(id, qtd)
	if _contando():
		gastos[id] = int(gastos.get(id, 0)) + qtd


func treinou(sk: String, qtd: float) -> void:
	if _contando():
		treinos[sk] = float(treinos.get(sk, 0.0)) + qtd


func _foto() -> Dictionary:
	return {"t": t_caca, "mortes": mortes.duplicate(), "ganhos": ganhos.duplicate(),
		"gastos": gastos.duplicate(), "treinos": treinos.duplicate()}


func _physics_process(delta: float) -> void:
	if not get_tree().paused:
		fisica += delta


func _process(delta: float) -> void:
	var agora := Time.get_unix_time_from_system()
	var real := agora - relogio if relogio > 0.0 else 0.0
	relogio = agora
	var fis := fisica
	fisica = 0.0
	if main.bot.ativo != tela_ligada:
		tela_ligada = main.bot.ativo
		DisplayServer.screen_set_keep_on(tela_ligada)
	if real > 0.0 and not main.bot.ativo and casa_pronta() and main.player.estado != "morto":
		# sem o bot: a casa rende o tempo minimizado (buraco grande no relógio)
		var falta_c := real - (delta if get_tree().paused else fis)
		if falta_c > GAP_CASA:
			creditar(falta_c)
	if real > 0.0 and main.bot.ativo:
		if get_tree().paused:
			# painel aberto: o jogo está parado de propósito; só conta um buraco grande (minimizou)
			if real - delta > GAP_MINIMO:
				creditar(real - delta)
		else:
			# quanto tempo de verdade a física não simulou (congelado ou rodando devagar em 2º plano)
			var falta := real - fis
			if falta > GAP_MINIMO:
				creditar(falta)
			elif main.player.estado != "morto":
				perdido = maxf(0.0, perdido + falta)
				if perdido >= LOTE_PERDIDO:
					var lote := perdido
					perdido = 0.0
					creditar(lote, true)
	if not main.bot.ativo or get_tree().paused or main.player.estado == "morto":
		return
	t_caca += delta
	t_amostra -= delta
	if amostras.is_empty() or t_amostra <= 0.0:
		t_amostra = INTERVALO_AMOSTRA
		amostras.append(_foto())
		if amostras.size() > MAX_AMOSTRAS:
			amostras.pop_front()
		_calcular_taxas()


func _calcular_taxas() -> void:
	# só troca o ritmo quando já tem 1 minuto medido (o herdado do save vale até lá)
	if amostras.size() < 2:
		return
	var a: Dictionary = amostras[0]
	var b: Dictionary = amostras[-1]
	var dt := float(b["t"]) - float(a["t"])
	if dt < MINIMO_MEDIDO:
		return
	var novas := {"segundos": dt}
	for chave in ["mortes", "ganhos", "gastos", "treinos"]:
		var d := {}
		for k in b[chave].keys():
			var v := float(b[chave][k]) - float(a[chave].get(k, 0))
			if v > 0.0:
				d[k] = v / dt
		novas[chave] = d
	if novas["mortes"].is_empty() and not taxas.is_empty():
		return   # bot parado/preso nesse trecho: fica com o ritmo que já tinha
	taxas = novas
	estimado = false
	var reg: String = main.bot.regiao
	if dt >= JANELA_RECORDE_CASA:
		checar_recorde_casa(novas)
	if dt >= MINIMO_RECORDE and reg != "":
		recordes[reg] = taxas.duplicate(true)
		if recordes.size() > 30:
			recordes.erase(recordes.keys()[0])


## Já mediu o suficiente para caçar minimizado.
func pronto() -> bool:
	return not taxas.is_empty()


func xp_por_hora() -> int:
	return xp_hora_de(taxas)


func xp_hora_de(tx: Dictionary) -> int:
	var total := 0.0
	for tipo in tx.get("mortes", {}).keys():
		if Data.INIMIGOS.has(tipo):
			total += float(tx["mortes"][tipo]) * float(Data.INIMIGOS[tipo]["xp"]) * float(main.mult_hunt(tipo)["xp"])
	return int(total * 3600.0)


func moedas_hora_de(tx: Dictionary) -> int:
	return int(float(tx.get("ganhos", {}).get("moedas", 0.0)) * 3600.0)


# ---------------------------------------------------------------- casa de caça

func tem_casa() -> bool:
	return not casa.is_empty()


func casa_pronta() -> bool:
	return tem_casa() and not (casa.get("taxas", {}) as Dictionary).is_empty()


func pos_casa() -> Vector2:
	return Vector2(float(casa.get("x", 0.0)), float(casa.get("y", 0.0)))


## Casa construída (ou mudada de lugar). Na mesma hunt o recorde fica; em outra hunt começa do zero.
func instalar_casa(pos: Vector2, regiao: String) -> void:
	var manter := tem_casa() and String(casa.get("regiao", "")) == regiao
	var antiga := casa.duplicate(true)
	casa = {"x": pos.x, "y": pos.y, "regiao": regiao, "taxas": {}, "xp_h": 0, "rendeu_xp": 0, "rendeu_moedas": 0}
	if manter:
		casa["taxas"] = antiga.get("taxas", {})
		casa["xp_h"] = int(antiga.get("xp_h", 0))
		casa["rendeu_xp"] = int(antiga.get("rendeu_xp", 0))
		casa["rendeu_moedas"] = int(antiga.get("rendeu_moedas", 0))


## O bot está caçando na hunt da casa (mesmo nome de região e perto dela).
func na_hunt_da_casa() -> bool:
	if not tem_casa() or main.bot == null:
		return false
	return main.bot.regiao == String(casa.get("regiao", "")) and main.bot.centro.distance_to(pos_casa()) < RAIO_CASA


## 10 minutos de caça na hunt da casa com XP/h maior que o recorde: a casa passa a render esse ritmo.
func checar_recorde_casa(novas: Dictionary) -> bool:
	if not na_hunt_da_casa():
		return false
	var xp_h := xp_hora_de(novas)
	if xp_h <= int(casa.get("xp_h", 0)):
		return false
	var anterior := int(casa.get("xp_h", 0))
	casa["taxas"] = {"segundos": float(novas.get("segundos", 0.0)), "mortes": novas.get("mortes", {}).duplicate(),
		"ganhos": novas.get("ganhos", {}).duplicate(), "gastos": novas.get("gastos", {}).duplicate(), "treinos": {}}
	casa["xp_h"] = xp_h
	if main.hud:
		main.hud.mensagem("Novo recorde da casa de caça: %s XP/h%s." % [_kk(xp_h), "" if anterior == 0 else " (era %s)" % _kk(anterior)], Color(1, 0.85, 0.35))
	return true


static func _kk(v: int) -> String:
	if v >= 1000000:
		return ("%.1fkk" % (v / 1000000.0)).replace(".", ",")
	if v >= 1000:
		return "%dk" % (v / 1000)
	return str(v)


func _sortear(v: float) -> int:
	# 2,4 vira 2 (60%) ou 3 (40%)
	var n := int(floor(v))
	if randf() < v - n:
		n += 1
	return n


## Credita `segundos` de caça com o ritmo medido. Devolve o resumo (vazio se não creditou).
## `quieto`: crédito pequeno do jogo lento em 2º plano (soma no resumo sem abrir o painel).
## Com a casa de caça, usa o MAIOR ritmo entre o bot e a casa (nunca soma os dois).
func creditar(segundos: float, quieto: bool = false) -> Dictionary:
	if segundos < GAP_MINIMO:
		return {}
	var com_bot: bool = main.bot.ativo
	if com_bot and not pronto():
		taxas = _estimar()
		estimado = not taxas.is_empty()
	var da_casa := false
	var tx: Dictionary = taxas if com_bot else {}
	if casa_pronta() and (tx.is_empty() or int(casa["xp_h"]) > xp_hora_de(tx)):
		tx = casa["taxas"]
		da_casa = true
	if tx.is_empty():
		if com_bot:
			main.hud.mensagem("Minimizado sem contar: não há monstros perto do bot.", Color(1, 0.8, 0.5))
		return {}
	var p: Node = main.player
	var limite: float = LIMITE_CASA_HORAS if da_casa else LIMITE_HORAS
	var t_total := minf(segundos, limite * 3600.0)
	var t := t_total
	var motivo := ""
	if segundos > t_total:
		motivo = "limite de %d horas" % int(limite)
	# premium: compra sozinho a poção e a comida que vão faltar (com as moedas que tem e as que vai ganhar)
	var comprados: Dictionary = main.comprar_para_fora(tx.get("gastos", {}), t_total, float(tx.get("ganhos", {}).get("moedas", 0.0)) * t_total, tx.get("ganhos", {}))
	# o que ele gasta (poção, comida) acaba antes? depois disso segue caçando mais devagar
	for id in tx.get("gastos", {}).keys():
		var r := float(tx["gastos"][id]) - float(tx.get("ganhos", {}).get(id, 0.0))   # o que cai da caça repõe
		var tem := float(p.mochila.get(id, 0))
		if r > 0.0 and r * t > tem:
			t = tem / r
			motivo = "acabou %s: depois disso caçou a %d%%" % [Data.nome_item(id), int(RITMO_SEM_POCAO * 100)]
	# tempo equivalente de caça: o que teve poção vale inteiro, o resto vale RITMO_SEM_POCAO
	var t_gasto := t
	t = t + (t_total - t) * RITMO_SEM_POCAO
	aplicando = true
	var nivel_antes: int = p.nivel
	var xp_antes: int = p.xp
	var moedas_antes := int(p.mochila.get("moedas", 0))
	var skills_antes: Dictionary = p.skills.duplicate()
	var mortos := 0
	for tipo in tx.get("mortes", {}).keys():
		var n := _sortear(float(tx["mortes"][tipo]) * t)
		if n <= 0 or not Data.INIMIGOS.has(tipo):
			continue
		mortos += n
		p.ganhar_xp(int(n * float(Data.INIMIGOS[tipo]["xp"]) * float(main.mult_hunt(tipo)["xp"])))
		for i in n:
			main._contar_task(tipo)
	var itens := {}
	for id in tx.get("ganhos", {}).keys():
		var n := _sortear(float(tx["ganhos"][id]) * t)
		if n > 0 and Data.ITENS.has(id):
			p.adicionar_item(id, n)
			itens[id] = n
	var custo_compra := int(comprados.get("_custo", 0))
	if custo_compra > 0:
		p.remover_item("moedas", mini(custo_compra, int(p.mochila.get("moedas", 0))))
	comprados.erase("_custo")
	var usados := {}
	for id in tx.get("gastos", {}).keys():
		var n := mini(int(p.mochila.get(id, 0)), int(round(float(tx["gastos"][id]) * t_gasto)))
		if n > 0:
			p.remover_item(id, n)
			usados[id] = n
	for sk in tx.get("treinos", {}).keys():
		var resta := float(tx["treinos"][sk]) * t
		var voltas := 0
		while resta > 0.0 and voltas < 500 and p.skills.has(sk):
			var falta: float = Data.tentativas_skill(sk, int(p.skills[sk])) - float(p.tentativas.get(sk, 0.0))
			var parte := minf(resta, maxf(falta, 0.01))
			p.treinar(sk, parte)
			resta -= parte
			voltas += 1
	for id in itens.keys():
		p.checar_melhor_item(id)
	aplicando = false
	var subiram := {}
	for sk in p.skills.keys():
		if int(p.skills[sk]) > int(skills_antes.get(sk, 0)):
			subiram[sk] = int(p.skills[sk]) - int(skills_antes[sk])
	var resumo := {"segundos": t_total, "fora": segundos, "motivo": motivo, "mortos": mortos,
		"xp": p.xp - xp_antes, "nivel_antes": nivel_antes, "nivel": p.nivel,
		"itens": itens, "usados": usados, "skills": subiram, "estimado": estimado and not da_casa,
		"casa": da_casa, "comprados": comprados}
	if da_casa:
		casa["rendeu_xp"] = int(casa.get("rendeu_xp", 0)) + int(resumo["xp"])
		casa["rendeu_moedas"] = int(casa.get("rendeu_moedas", 0)) + maxi(0, int(p.mochila.get("moedas", 0)) - moedas_antes)
	if quieto:
		# jogo lento em 2º plano: só avisa com uma linha, sem abrir o painel
		main.hud.mensagem("Caça em 2º plano: +%d XP, %d monstros." % [resumo["xp"], mortos], Color(0.7, 0.9, 0.7))
		return resumo
	ultimo_resumo = resumo
	main.salvar()
	main.hud.abrir_caca_fora()
	return ultimo_resumo


## Texto curto do tempo: "2 h 15 min", "40 min", "30 s".
static func tempo_texto(s: float) -> String:
	var total := int(s)
	if total < 60:
		return "%d s" % total
	var h := total / 3600
	var m := (total % 3600) / 60
	if h == 0:
		return "%d min" % m
	return "%d h %02d min" % [h, m]


func para_salvar() -> Dictionary:
	return {"ativo": main.bot.ativo, "taxas": taxas, "centro": [main.bot.centro.x, main.bot.centro.y], "regiao": main.bot.regiao,
		"recordes": recordes, "estimado": estimado, "casa": casa}


static func _limpar_taxas(tx) -> Dictionary:
	var limpo := {}
	if typeof(tx) != TYPE_DICTIONARY:
		return limpo
	for chave in tx.keys():
		if tx[chave] is Dictionary:
			var d := {}
			for k in tx[chave].keys():
				d[String(k)] = float(tx[chave][k])
			limpo[String(chave)] = d
		else:
			limpo[String(chave)] = float(tx[chave])
	return limpo


## No carregar: se o app foi fechado com o bot caçando, volta a caçar e credita o tempo fechado.
func ao_carregar(dados, fechado: float) -> void:
	if typeof(dados) != TYPE_DICTIONARY:
		return
	var rec = dados.get("recordes", {})
	if typeof(rec) == TYPE_DICTIONARY:
		recordes = {}
		for reg in rec.keys():
			recordes[String(reg)] = _limpar_taxas(rec[reg])
	casa = {}
	var c_casa = dados.get("casa", {})
	if typeof(c_casa) == TYPE_DICTIONARY and c_casa.has("x"):
		casa = {"x": float(c_casa["x"]), "y": float(c_casa["y"]), "regiao": String(c_casa.get("regiao", "")),
			"taxas": _limpar_taxas(c_casa.get("taxas", {})), "xp_h": int(c_casa.get("xp_h", 0)),
			"rendeu_xp": int(c_casa.get("rendeu_xp", 0)), "rendeu_moedas": int(c_casa.get("rendeu_moedas", 0))}
	if not bool(dados.get("ativo", false)):
		# bot desligado: a casa de caça rende o tempo que o jogo ficou fechado
		if casa_pronta() and fechado >= GAP_CASA:
			creditar.call_deferred(fechado)
		return
	var limpo := _limpar_taxas(dados.get("taxas", {}))
	main.bot.ligar()
	var c = dados.get("centro", [])
	if c is Array and c.size() == 2:
		main.bot.centro = Vector2(float(c[0]), float(c[1]))
		main.bot.regiao = String(dados.get("regiao", main.bot.regiao))
	# o ritmo medido antes de fechar continua valendo até o bot medir de novo
	if not limpo.is_empty():
		taxas = limpo
		estimado = bool(dados.get("estimado", false))
	creditar.call_deferred(fechado)
