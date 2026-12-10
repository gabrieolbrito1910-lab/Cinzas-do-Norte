extends Node
## Caça com o jogo minimizado.
##
## No celular o Android congela o jogo quando ele vai para segundo plano: nada roda.
## Por isso este sistema mede o que o bot rende de verdade enquanto caça (monstros mortos
## por tipo, loot pego, poções e comida gastas, treino de skills) nos últimos 10 minutos
## e, quando o jogo volta (minimizado ou fechado com o bot ligado), credita o tempo fora
## com esse mesmo ritmo. As poções e a comida usadas são descontadas da mochila: se
## acabarem, a caça fora para ali. Máximo de LIMITE_HORAS por vez.

const INTERVALO_AMOSTRA := 15.0     # segundos de caça entre fotos dos contadores
const MAX_AMOSTRAS := 41            # 41 fotos de 15 s = janela de 10 minutos
const MINIMO_MEDIDO := 60.0         # o bot precisa caçar 1 minuto antes de valer
const LIMITE_HORAS := 12.0
const GAP_MINIMO := 5.0             # pausas menores que isso não contam (engasgos)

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


func _ready() -> void:
	# roda até com painel aberto, para o relógio não confundir painel com minimizado
	process_mode = Node.PROCESS_MODE_ALWAYS


func zerar() -> void:
	t_caca = 0.0
	mortes = {}
	ganhos = {}
	gastos = {}
	treinos = {}
	amostras = []
	t_amostra = 0.0
	taxas = {}


func _contando() -> bool:
	return not aplicando and main != null and main.bot != null and main.bot.ativo


func matou(tipo: String) -> void:
	if _contando():
		mortes[tipo] = int(mortes.get(tipo, 0)) + 1


func pegou(id: String, qtd: int) -> void:
	if _contando():
		ganhos[id] = int(ganhos.get(id, 0)) + qtd


func gastou(id: String, qtd: int = 1) -> void:
	if _contando():
		gastos[id] = int(gastos.get(id, 0)) + qtd


func treinou(sk: String, qtd: float) -> void:
	if _contando():
		treinos[sk] = float(treinos.get(sk, 0.0)) + qtd


func _foto() -> Dictionary:
	return {"t": t_caca, "mortes": mortes.duplicate(), "ganhos": ganhos.duplicate(),
		"gastos": gastos.duplicate(), "treinos": treinos.duplicate()}


func _process(delta: float) -> void:
	var agora := Time.get_unix_time_from_system()
	var parado := agora - relogio - delta if relogio > 0.0 else 0.0
	relogio = agora
	if parado > GAP_MINIMO and main.bot.ativo:
		creditar(parado)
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
	taxas = {"segundos": dt}
	for chave in ["mortes", "ganhos", "gastos", "treinos"]:
		var d := {}
		for k in b[chave].keys():
			var v := float(b[chave][k]) - float(a[chave].get(k, 0))
			if v > 0.0:
				d[k] = v / dt
		taxas[chave] = d


## Já mediu o suficiente para caçar minimizado.
func pronto() -> bool:
	return not taxas.is_empty()


func xp_por_hora() -> int:
	var total := 0.0
	for tipo in taxas.get("mortes", {}).keys():
		total += float(taxas["mortes"][tipo]) * float(Data.INIMIGOS[tipo]["xp"])
	return int(total * 3600.0)


func _sortear(v: float) -> int:
	# 2,4 vira 2 (60%) ou 3 (40%)
	var n := int(floor(v))
	if randf() < v - n:
		n += 1
	return n


## Credita `segundos` de caça com o ritmo medido. Devolve o resumo (vazio se não creditou).
func creditar(segundos: float) -> Dictionary:
	if segundos < GAP_MINIMO:
		return {}
	if not pronto():
		main.hud.mensagem("Minimizado sem contar: o bot precisa caçar 1 minuto antes para medir o ritmo.", Color(1, 0.8, 0.5))
		return {}
	var p: Node = main.player
	var t := minf(segundos, LIMITE_HORAS * 3600.0)
	var motivo := ""
	if segundos > t:
		motivo = "limite de %d horas" % int(LIMITE_HORAS)
	# o que ele gasta (poção, comida) acaba antes?
	for id in taxas.get("gastos", {}).keys():
		var r := float(taxas["gastos"][id])
		var tem := float(p.mochila.get(id, 0))
		if r * t > tem:
			t = tem / r
			motivo = "acabou %s" % Data.nome_item(id)
	aplicando = true
	var nivel_antes: int = p.nivel
	var xp_antes: int = p.xp
	var skills_antes: Dictionary = p.skills.duplicate()
	var mortos := 0
	for tipo in taxas.get("mortes", {}).keys():
		var n := _sortear(float(taxas["mortes"][tipo]) * t)
		if n <= 0 or not Data.INIMIGOS.has(tipo):
			continue
		mortos += n
		p.ganhar_xp(n * int(Data.INIMIGOS[tipo]["xp"]))
		for i in n:
			main._contar_task(tipo)
	var itens := {}
	for id in taxas.get("ganhos", {}).keys():
		var n := _sortear(float(taxas["ganhos"][id]) * t)
		if n > 0 and Data.ITENS.has(id):
			p.adicionar_item(id, n)
			itens[id] = n
	var usados := {}
	for id in taxas.get("gastos", {}).keys():
		var n := mini(int(p.mochila.get(id, 0)), int(round(float(taxas["gastos"][id]) * t)))
		if n > 0:
			p.remover_item(id, n)
			usados[id] = n
	for sk in taxas.get("treinos", {}).keys():
		var resta := float(taxas["treinos"][sk]) * t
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
	ultimo_resumo = {"segundos": t, "fora": segundos, "motivo": motivo, "mortos": mortos,
		"xp": p.xp - xp_antes, "nivel_antes": nivel_antes, "nivel": p.nivel,
		"itens": itens, "usados": usados, "skills": subiram}
	if motivo.begins_with("acabou"):
		main.bot.desligar(motivo)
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
	return {"ativo": main.bot.ativo, "taxas": taxas, "centro": [main.bot.centro.x, main.bot.centro.y], "regiao": main.bot.regiao}


## No carregar: se o app foi fechado com o bot caçando, volta a caçar e credita o tempo fechado.
func ao_carregar(dados, fechado: float) -> void:
	if typeof(dados) != TYPE_DICTIONARY or not bool(dados.get("ativo", false)):
		return
	var tx = dados.get("taxas", {})
	if typeof(tx) != TYPE_DICTIONARY:
		return
	var limpo := {}
	for chave in tx.keys():
		if tx[chave] is Dictionary:
			var d := {}
			for k in tx[chave].keys():
				d[String(k)] = float(tx[chave][k])
			limpo[chave] = d
		else:
			limpo[chave] = float(tx[chave])
	main.bot.ligar()
	var c = dados.get("centro", [])
	if c is Array and c.size() == 2:
		main.bot.centro = Vector2(float(c[0]), float(c[1]))
		main.bot.regiao = String(dados.get("regiao", main.bot.regiao))
	# o ritmo medido antes de fechar continua valendo até o bot medir de novo
	taxas = limpo
	if not taxas.is_empty():
		creditar.call_deferred(fechado)
