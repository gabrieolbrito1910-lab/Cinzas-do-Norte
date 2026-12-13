extends Node
## Diagnóstico (12/12): mede o jogo enquanto o dono joga, para o Claude achar o lag e ver o XP/h de verdade.
##
## 1) FPS: de segundo em segundo conta os quadros. Quando cai abaixo de FPS_RUIM, guarda uma "foto" do momento
##    (lugar, monstros acordados e na tela, chamadas de desenho, tempo gasto por parte do código, memória...).
##    Segundos ruins seguidos viram um episódio só (com a foto do pior segundo).
## 2) FPS por lugar: média e % do tempo abaixo de FPS_RUIM em cada região.
## 3) Hunts: cada trecho de caça no mesmo lugar, vocação e modo vira uma sessão com XP/h, abates/min,
##    mortes, poções e tempo sem monstro perto.
##
## Nada sai do celular sozinho: o relatório vai junto com as notas do microfone (mesmo botão "Enviar ao GitHub")
## ou pelo botão "Enviar relatório" do painel do microfone.

const ARQUIVO := "user://diagnostico.json"
const FPS_RUIM := 25.0
const MAX_EPISODIOS := 40
const MAX_SESSOES := 40
const MAX_TAMANHO_TEXTO := 5200
const SEM_ABATE_FECHA := 90.0     # sem matar nada por 90 s: a sessão de caça termina
const MIN_SESSAO := 60.0          # menos de 1 min de caça não entra no relatório
const PERTO := 700.0              # "tem monstro perto" (o mesmo do teste de hunt)
const AQUECER := 15.0             # segundos depois de abrir/voltar ao jogo que não contam (carregando)
const EPISODIO_MAX := 60          # queda longa vira outra a cada 60 s (para ter foto de cada lugar)
const NOVA_HUNT_DIST := 4000.0    # abate longe do anterior = outra hunt
const Visual = preload("res://scripts/visual.gd")
const PARTES := ["inimigos", "bot", "jogador", "projeteis", "hud", "hud_desenho", "mundo", "main"]

var main: Node
var ligado := true

# segundo atual
var quadros := 0
var pior_quadro := 0.0
var t_ini_us := 0
var tempos := {}            # parte -> microssegundos gastos neste segundo
var fps_recentes: Array = []  # últimos 10 segundos (para a nota do microfone)

# acumulado (vai no relatório e é zerado depois de enviar)
var por_regiao := {}        # nome -> {s, soma, ruins, min}
var episodios: Array = []
var episodio := {}          # aberto agora
var segundos_bons := 0
var sessoes: Array = []
var sessao := {}            # aberta agora
var desde := ""             # data do começo da coleta
var t_salvar := 60.0
var aquecendo := AQUECER


func _ready() -> void:
	t_ini_us = Time.get_ticks_usec()
	carregar()
	if desde == "":
		desde = _agora()


func _agora() -> String:
	return Time.get_datetime_string_from_system(false, true).replace("T", " ").substr(0, 16)


## Chamado pelas partes do jogo com o tempo que gastaram (microssegundos).
func medir(parte: String, us: int) -> void:
	tempos[parte] = int(tempos.get(parte, 0)) + us


func _process(delta: float) -> void:
	if not ligado or main == null or main.player == null:
		return
	quadros += 1
	pior_quadro = maxf(pior_quadro, delta)
	var agora := Time.get_ticks_usec()
	var passou := float(agora - t_ini_us) / 1000000.0
	if passou >= 1.0:
		_fechar_segundo(passou)
		t_ini_us = agora
		quadros = 0
		pior_quadro = 0.0
		tempos.clear()
	t_salvar -= delta
	if t_salvar <= 0.0:
		t_salvar = 60.0
		salvar()


func _travada() -> bool:
	return main.hud != null and main.hud.get("tela_travada") != null and main.hud.tela_travada.visible


func _fechar_segundo(passou: float) -> void:
	# mais de 3 s num "segundo": o app estava minimizado ou carregando, não é lag de jogo
	if passou > 3.0:
		aquecendo = AQUECER   # voltou de minimizado: os primeiros segundos ainda carregam
	if passou > 3.0 or get_tree().paused or _travada():
		return
	if aquecendo > 0.0:
		aquecendo -= passou
		return
	var fps := quadros / passou
	fps_recentes.append(fps)
	if fps_recentes.size() > 10:
		fps_recentes.pop_front()
	var p: Node = main.player
	var lugar := lugar_de(p.global_position)
	var r: Dictionary = por_regiao.get(lugar, {"s": 0, "soma": 0.0, "ruins": 0, "min": 999.0})
	r["s"] = int(r["s"]) + 1
	r["soma"] = float(r["soma"]) + fps
	r["min"] = minf(float(r["min"]), fps)
	if fps < FPS_RUIM:
		r["ruins"] = int(r["ruins"]) + 1
	por_regiao[lugar] = r
	var contagem := _contar_monstros()
	_episodio(fps, lugar, contagem)
	_sessao(lugar, contagem)


# ---------- FPS ----------

func _episodio(fps: float, lugar: String, contagem: Dictionary) -> void:
	if fps < FPS_RUIM:
		segundos_bons = 0
		if not episodio.is_empty() and (int(episodio["segundos"]) >= EPISODIO_MAX or episodio["lugar"] != lugar):
			_fechar_episodio()
		if episodio.is_empty():
			episodio = {"data": _agora(), "segundos": 0, "soma": 0.0, "lugar": lugar, "foto": {}}
		episodio["segundos"] = int(episodio["segundos"]) + 1
		episodio["soma"] = float(episodio.get("soma", 0.0)) + fps
		if episodio["foto"].is_empty() or fps < float(episodio["foto"]["fps"]):
			episodio["foto"] = foto(fps, lugar, contagem)
	elif not episodio.is_empty():
		segundos_bons += 1
		if segundos_bons >= 3:
			_fechar_episodio()


func _fechar_episodio() -> void:
	if episodio.is_empty():
		return
	episodios.append(episodio)
	episodio = {}
	if episodios.size() > MAX_EPISODIOS:
		# guarda os piores
		episodios.sort_custom(func(a, b): return float(a["foto"]["fps"]) < float(b["foto"]["fps"]))
		episodios.resize(MAX_EPISODIOS)


func _contar_monstros() -> Dictionary:
	var acordados := 0
	var na_tela := 0
	var perto := 0
	var p: Vector2 = main.player.global_position
	var tipos := {}
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not e.dormindo:
			acordados += 1
		if e.visible:
			na_tela += 1
		if e.global_position.distance_squared_to(p) < PERTO * PERTO:
			perto += 1
			tipos[e.tipo] = int(tipos.get(e.tipo, 0)) + 1
	return {"acordados": acordados, "na_tela": na_tela, "perto": perto, "tipos": tipos}


## Foto do momento: tudo que pode explicar um quadro lento.
func foto(fps: float, lugar: String, contagem: Dictionary) -> Dictionary:
	var p: Node = main.player
	var projeteis := 0
	var efeitos := 0
	var sacos := 0
	for c in main.entidades.get_children():
		var s = c.get_script()
		if s == main.Projectile:
			projeteis += 1
		elif s == main.Efeito:
			efeitos += 1
		elif s == main.LootBag:
			sacos += 1
	var ms := {}
	var q := maxf(1.0, float(quadros))
	for parte in PARTES:
		ms[parte] = snappedf(float(tempos.get(parte, 0)) / 1000.0, 0.1)   # ms gastos nesse segundo
	var bot: Node = main.bot
	return {
		"fps": snappedf(fps, 0.1),
		"pior_ms": int(pior_quadro * 1000.0),
		"lugar": lugar,
		"pos": [int(p.global_position.x), int(p.global_position.y)],
		"nivel": int(p.nivel), "voc": String(p.vocacao), "modo": String(p.modo),
		"chamadas": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"primitivas": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		"objetos": int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		"nos": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"fis_ativos": int(Performance.get_monitor(Performance.PHYSICS_2D_ACTIVE_OBJECTS)),
		"fis_pares": int(Performance.get_monitor(Performance.PHYSICS_2D_COLLISION_PAIRS)),
		"ms_quadro": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
		"ms_fisica": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
		"mem_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0),
		"vram_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
		"acordados": int(contagem["acordados"]), "na_tela": int(contagem["na_tela"]), "perto": int(contagem["perto"]),
		"projeteis": projeteis, "efeitos": efeitos, "sacos": sacos,
		"textos": main.textos_flutuantes.textos.size() if main.textos_flutuantes else 0,
		"economico": bool(Visual.economico),
		"bot": bool(bot.ativo) if bot else false,
		"grupo": int(bot.tamanho_grupo()) if bot and bot.ativo else 0,
		"lurar": int(bot.lurar) if bot else 0,
		"graficos_rapidos": bool(main.graficos_rapidos),
		"ms_partes": ms,
		"quadros": int(q),
	}


# ---------- hunts ----------

func _chave_sessao() -> String:
	var p: Node = main.player
	var bot_on: bool = main.bot != null and main.bot.ativo
	return "%s|%s|%s" % [p.vocacao, p.modo, ("bot " + String(main.bot.regiao)) if bot_on else "mão"]


func _sessao(lugar: String, contagem: Dictionary) -> void:
	var chave := _chave_sessao()
	if not sessao.is_empty() and sessao["chave"] != chave:
		_fechar_sessao()
	if sessao.is_empty():
		return   # a sessão abre no primeiro abate (matou)
	sessao["segundos"] = float(sessao["segundos"]) + 1.0
	sessao["desde_abate"] = float(sessao["desde_abate"]) + 1.0
	if int(contagem["perto"]) == 0:
		sessao["sem_bicho"] = float(sessao["sem_bicho"]) + 1.0
	if float(sessao["desde_abate"]) >= SEM_ABATE_FECHA:
		_fechar_sessao()


func _abrir_sessao() -> void:
	var p: Node = main.player
	var lugar := lugar_de(p.global_position)
	sessao = {"chave": _chave_sessao(), "data": _agora(), "lugar": lugar, "lugares": {}, "ultimo": [p.global_position.x, p.global_position.y], "voc": String(p.vocacao), "modo": String(p.modo),
		"bot": bool(main.bot.ativo) if main.bot else false, "lurar": int(main.bot.lurar) if main.bot else 1,
		"nivel_ini": int(p.nivel), "nivel_fim": int(p.nivel), "segundos": 0.0, "desde_abate": 0.0, "sem_bicho": 0.0,
		"xp": 0, "abates": 0, "tipos": {}, "mortes": 0, "xp_perdido": 0, "gastos": {}, "arma": String(p.arma_id())}


func _fechar_sessao() -> void:
	if sessao.is_empty():
		return
	# o tempo parado depois do último abate não conta
	var parado := minf(float(sessao["desde_abate"]), float(sessao["segundos"]))
	sessao["segundos"] = float(sessao["segundos"]) - parado
	sessao["sem_bicho"] = maxf(0.0, float(sessao["sem_bicho"]) - parado)
	sessao["nivel_fim"] = int(main.player.nivel)
	sessao.erase("desde_abate")
	sessao.erase("chave")
	sessao.erase("ultimo")
	# o lugar da hunt é onde mais matou
	for l in sessao["lugares"]:
		if int(sessao["lugares"][l]) > int(sessao["lugares"].get(sessao["lugar"], 0)):
			sessao["lugar"] = l
	sessao.erase("lugares")
	if float(sessao["segundos"]) >= MIN_SESSAO:
		var tipo_mais := ""
		for t in sessao["tipos"]:
			if tipo_mais == "" or int(sessao["tipos"][t]) > int(sessao["tipos"][tipo_mais]):
				tipo_mais = t
		sessao["nivel_hunt"] = int(main.nivel_hunt.get(tipo_mais, 0)) if tipo_mais != "" else 0
		sessoes.append(sessao)
		while sessoes.size() > MAX_SESSOES:
			sessoes.pop_front()
	sessao = {}


func matou(tipo: String, xp: int) -> void:
	if not ligado or main == null or main.player == null:
		return
	var pos: Vector2 = main.player.global_position
	if not sessao.is_empty():
		var ult := Vector2(float(sessao["ultimo"][0]), float(sessao["ultimo"][1]))
		if sessao["chave"] != _chave_sessao() or ult.distance_to(pos) > NOVA_HUNT_DIST:
			_fechar_sessao()
	if sessao.is_empty():
		_abrir_sessao()
	sessao["ultimo"] = [pos.x, pos.y]
	var lugar := lugar_de(pos)
	sessao["lugares"][lugar] = int(sessao["lugares"].get(lugar, 0)) + 1
	sessao["xp"] = int(sessao["xp"]) + xp
	sessao["abates"] = int(sessao["abates"]) + 1
	sessao["tipos"][tipo] = int(sessao["tipos"].get(tipo, 0)) + 1
	sessao["desde_abate"] = 0.0


func morreu(xp_perdido: int) -> void:
	if sessao.is_empty():
		return
	sessao["mortes"] = int(sessao["mortes"]) + 1
	sessao["xp_perdido"] = int(sessao["xp_perdido"]) + xp_perdido


func gastou(id: String, qtd: int = 1) -> void:
	if sessao.is_empty():
		return
	sessao["gastos"][id] = int(sessao["gastos"].get(id, 0)) + qtd


# ---------- lugar ----------

func lugar_de(pos: Vector2) -> String:
	var w: Node = main.world
	var nome: String = w.nome_regiao(pos)
	var est: String = w.estado_em(pos)
	if est != "":
		return "%s (%s)" % [nome, w.ESTADOS[est]["nome"]]
	if w.na_ilha3(pos):
		return nome + " (Ilha Gélida)"
	if w.na_ilha(pos):
		return nome + " (ilha, andar 0)"
	if w.no_andar_cima(pos):
		return nome + " (ilha, andar de cima)"
	return nome


## FPS médio dos últimos 10 s (vai na nota do microfone).
func fps_agora() -> int:
	if fps_recentes.is_empty():
		return int(Engine.get_frames_per_second())
	var soma := 0.0
	for f in fps_recentes:
		soma += f
	return int(round(soma / fps_recentes.size()))


# ---------- relatório ----------

func tem_dados() -> bool:
	return not episodios.is_empty() or not episodio.is_empty() or not sessoes.is_empty() or not por_regiao.is_empty()


## Uma linha para o painel do microfone.
func resumo() -> String:
	var n_ep := episodios.size() + (0 if episodio.is_empty() else 1)
	var n_s := sessoes.size()
	return "Relatório: %d queda%s de FPS e %d hunt%s guardada%s (FPS agora %d)." % [
		n_ep, "" if n_ep == 1 else "s", n_s, "" if n_s == 1 else "s", "" if n_s == 1 else "s", fps_agora()]


func aparelho() -> String:
	var tela := DisplayServer.screen_get_size()
	return "%s · %s · %d núcleos · tela %dx%d · sistema %s · versão %s · gráficos %s" % [
		OS.get_model_name(), RenderingServer.get_video_adapter_name(), OS.get_processor_count(), tela.x, tela.y,
		OS.get_version(), ProjectSettings.get_setting("application/config/version", "?"),
		"rápido" if main.graficos_rapidos else "bonito"]


func _num(v: float) -> String:
	if v >= 1000000.0:
		return "%.1f kk" % (v / 1000000.0)
	if v >= 1000.0:
		return "%.0f mil" % (v / 1000.0)
	return str(int(v))


## Texto em Markdown para o Claude ler (cabe numa issue do GitHub).
func relatorio(max_ep := 8, max_sess := 15, max_lug := 12) -> String:
	var linhas: Array = []
	linhas.append("## Diagnóstico do jogo (%s → %s)" % [desde, _agora()])
	linhas.append(aparelho())
	# FPS por lugar
	var lugares := por_regiao.keys()
	lugares.sort_custom(func(a, b): return int(por_regiao[a]["s"]) > int(por_regiao[b]["s"]))
	if not lugares.is_empty():
		linhas.append("\n### FPS por lugar")
		linhas.append("| Lugar | min | FPS médio | abaixo de %d | pior |" % int(FPS_RUIM))
		linhas.append("|---|---|---|---|---|")
		for l in lugares.slice(0, max_lug):
			var r: Dictionary = por_regiao[l]
			var s := maxf(1.0, float(r["s"]))
			linhas.append("| %s | %.0f | %.0f | %.0f%% | %.0f |" % [l, s / 60.0, float(r["soma"]) / s, float(r["ruins"]) / s * 100.0, float(r["min"])])
	# quedas
	var eps := episodios.duplicate()
	if not episodio.is_empty():
		eps.append(episodio)
	eps.sort_custom(func(a, b): return float(a["foto"]["fps"]) < float(b["foto"]["fps"]))
	if not eps.is_empty():
		linhas.append("\n### Quedas de FPS (%d; as piores primeiro)" % eps.size())
		for e in eps.slice(0, max_ep):
			var f: Dictionary = e["foto"]
			var partes: Array = []
			for k in PARTES:
				var v := float(f["ms_partes"].get(k, 0.0))
				if v >= 1.0:
					partes.append("%s %.0f" % [k, v])
			linhas.append("- **%s** · %s · %d s · **%.0f FPS** (média %.0f, pior quadro %d ms) · %s %s nv %d %s · monstros acordados %d / tela %d / perto %d · proj %d · efeitos %d · textos %d · sacos %d · chamadas %d · prim %d · nós %d · física %d ativos %d pares · ms/quadro %.1f · física %.1f ms · mem %d MB · vídeo %d MB · econ %s · bot %s grupo %d · ms/s: %s · (%d, %d)" % [
				e["data"], f["lugar"], int(e["segundos"]), float(f["fps"]), float(e.get("soma", f["fps"])) / maxf(1.0, float(e["segundos"])), int(f["pior_ms"]), f["voc"], f["modo"], int(f["nivel"]),
				"" if bool(f.get("graficos_rapidos", true)) else "(bonito)",
				int(f["acordados"]), int(f["na_tela"]), int(f["perto"]), int(f["projeteis"]), int(f["efeitos"]), int(f["textos"]), int(f["sacos"]),
				int(f["chamadas"]), int(f["primitivas"]), int(f["nos"]), int(f["fis_ativos"]), int(f["fis_pares"]),
				float(f["ms_quadro"]), float(f["ms_fisica"]), int(f["mem_mb"]), int(f["vram_mb"]),
				"sim" if bool(f["economico"]) else "não", "sim" if bool(f["bot"]) else "não", int(f["grupo"]),
				", ".join(partes) if not partes.is_empty() else "-", int(f["pos"][0]), int(f["pos"][1])])
	# hunts
	var todas := sessoes.duplicate()
	if not sessao.is_empty() and float(sessao["segundos"]) >= MIN_SESSAO:
		var aberta: Dictionary = sessao.duplicate(true)
		aberta["nivel_fim"] = int(main.player.nivel)
		aberta["nivel_hunt"] = 0
		todas.append(aberta)
	if not todas.is_empty():
		linhas.append("\n### Hunts")
		linhas.append("| Início | Lugar | Voc/modo | Nível | min | XP/h | abates/min | sem bicho | mortes | poções/h | monstros |")
		linhas.append("|---|---|---|---|---|---|---|---|---|---|---|")
		for s in todas.slice(maxi(0, todas.size() - max_sess)):
			var seg := maxf(1.0, float(s["segundos"]))
			var horas := seg / 3600.0
			var pocoes := 0
			for id in s["gastos"]:
				if String(id).begins_with("pocao"):
					pocoes += int(s["gastos"][id])
			var tipos: Array = []
			for t in s["tipos"]:
				tipos.append("%s %d" % [t, int(s["tipos"][t])])
			linhas.append("| %s | %s | %s %s%s | %d→%d | %.0f | **%s** | %.1f | %.0f%% | %d | %.0f | %s |" % [
				s["data"], s["lugar"], s["voc"], s["modo"],
				(" bot lurar %d" % int(s["lurar"])) if bool(s["bot"]) else " mão",
				int(s["nivel_ini"]), int(s["nivel_fim"]), seg / 60.0, _num(float(s["xp"]) / horas),
				float(s["abates"]) / seg * 60.0, float(s["sem_bicho"]) / seg * 100.0, int(s["mortes"]), pocoes / horas,
				", ".join(tipos)])
	var texto := "\n".join(linhas)
	if texto.length() > MAX_TAMANHO_TEXTO:
		texto = texto.substr(0, MAX_TAMANHO_TEXTO) + "\n(cortado)"
	return texto


## Depois de enviar: começa uma coleta nova.
func zerar() -> void:
	_fechar_episodio()
	por_regiao.clear()
	episodios.clear()
	sessoes.clear()
	desde = _agora()
	salvar()


# ---------- arquivo ----------

func salvar() -> void:
	var arq := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify({"desde": desde, "por_regiao": por_regiao, "episodios": episodios, "sessoes": sessoes}))


func carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	if typeof(d) != TYPE_DICTIONARY:
		return
	desde = String(d.get("desde", ""))
	if typeof(d.get("por_regiao")) == TYPE_DICTIONARY:
		por_regiao = d["por_regiao"]
	if typeof(d.get("episodios")) == TYPE_ARRAY:
		episodios = d["episodios"]
	if typeof(d.get("sessoes")) == TYPE_ARRAY:
		sessoes = d["sessoes"]
