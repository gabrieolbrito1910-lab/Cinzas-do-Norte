extends Node2D
## Desenha uma página da vitrine (itens, sets ou monstros) para conferir os sprites.

const Visual = preload("res://scripts/visual.gd")

var pagina := "itens"
var tempo := 1.0


func _texto(pos: Vector2, texto: String, tam: int = 14, largura: float = 120.0, cor: Color = Color(0.9, 0.88, 0.82)) -> void:
	draw_string(ThemeDB.fallback_font, pos - Vector2(largura / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tam, cor)


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.12, 0.13, 0.13))
	match pagina:
		"itens":
			_itens()
		"sets":
			_sets()
		"monstros":
			_monstros()
		"dourados":
			_dourados()
		"mangue":
			_mangue()
		"bahia":
			_bahia()


func _itens() -> void:
	_texto(Vector2(640, 34), "ITENS", 26, 400, Color(1, 0.8, 0.5))
	var ids: Array = []
	for id in Data.ITENS.keys():
		if id != "punhos" and not Data.ITENS[id].get("forjado", false):
			ids.append(id)
	var colunas := 14
	for i in ids.size():
		var c := Vector2(46 + (i % colunas) * 91, 82 + (i / colunas) * 92)
		draw_rect(Rect2(c - Vector2(30, 30), Vector2(60, 60)), Color(0.18, 0.17, 0.19))
		draw_rect(Rect2(c - Vector2(30, 30), Vector2(60, 60)), Color(0.4, 0.35, 0.3), false, 2.0)
		Visual.icone(self, ids[i], c, 50.0, tempo)
		_texto(c + Vector2(0, 44), Data.nome_item(ids[i]), 10, 92)


func _sets() -> void:
	_texto(Vector2(640, 30), "SETS (vistos de cima)", 24, 800, Color(1, 0.8, 0.5))
	# os 12 sets por cor: branco e verde em cima, azul e roxo embaixo (guerreiro, arqueiro, mago/curandeiro)
	var sets := [
		["Ferro (branco)", {"arma": "maca_ferro", "escudo": "escudo_ferro", "elmo": "elmo_ferro", "armadura": "armadura_ferro", "calca": "calca_ferro", "botas": "botas_ferro", "capa": "capa_ferro"}],
		["Couro (branco)", {"arma": "arco_curto", "elmo": "capuz_couro", "armadura": "armadura_couro", "calca": "calca_couro", "botas": "botas_couro", "capa": "capa_viajante"}],
		["Aprendiz (branco)", {"arma": "cajado_aprendiz", "elmo": "chapeu_aprendiz", "armadura": "manto_aprendiz", "calca": "calca_aprendiz", "botas": "botas_aprendiz", "capa": "capa_aprendiz"}],
		["Bárbaro (verde)", {"arma": "machado_barbaro", "escudo": "escudo_barbaro", "elmo": "elmo_barbaro", "armadura": "armadura_barbaro", "calca": "calca_barbaro", "botas": "botas_barbaro", "capa": "capa_barbaro"}],
		["Caçador (verde)", {"arma": "arco_longo", "elmo": "capuz_cacador", "armadura": "gibao_cacador", "calca": "calca_cacador", "botas": "botas_cacador", "capa": "capa_cacador"}],
		["Mago (verde)", {"arma": "cajado_runico", "elmo": "chapeu_mago", "armadura": "manto_mago", "calca": "calca_mago", "botas": "botas_mago", "capa": "capa_mago"}],
		["Sombrio (azul)", {"arma": "espada_sombria", "escudo": "escudo_sombrio", "elmo": "capuz_sombrio", "armadura": "armadura_sombria", "calca": "calca_sombria", "botas": "botas_sombrias", "capa": "capa_sombria"}],
		["Escamas (azul)", {"arma": "arco_elfico", "elmo": "elmo_escamas", "armadura": "armadura_escamas", "calca": "calca_escamas", "botas": "botas_escamas", "capa": "capa_escamas"}],
		["Druida (azul)", {"arma": "cajado_druida", "elmo": "capuz_druida", "armadura": "manto_druida", "calca": "calca_druida", "botas": "botas_druida", "capa": "capa_druida"}],
		["Dracônico (roxo)", {"arma": "espada_draconica", "escudo": "escudo_draconico", "elmo": "elmo_draconico", "armadura": "armadura_draconica", "calca": "calca_draconica", "botas": "botas_draconicas", "capa": "capa_draconica"}],
		["Vento (roxo)", {"arma": "arco_vento", "elmo": "elmo_vento", "armadura": "armadura_vento", "calca": "calca_vento", "botas": "botas_vento", "capa": "capa_vento"}],
		["Arcano (roxo)", {"arma": "cajado_arcano", "elmo": "chapeu_arcano", "armadura": "manto_arcano", "calca": "calca_arcana", "botas": "botas_arcanas", "capa": "capa_arcana"}],
	]
	for i in sets.size():
		var c := Vector2(110 + (i % 6) * 212, 170 + (i / 6) * 300)
		var puxada := 0.8 if String(sets[i][1]["arma"]).begins_with("arco") else 0.0
		draw_set_transform(c, -PI / 2.0, Vector2(2.7, 2.7))
		Visual.personagem(self, sets[i][1], {"t": tempo, "passo": 0.6, "puxada": puxada})
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_texto(c + Vector2(0, 112), sets[i][0], 17, 210)


func _monstro(tipo: String, c: Vector2, escala: float, atacando: bool) -> void:
	var def: Dictionary = Data.INIMIGOS[tipo]
	draw_set_transform(c, -PI / 2.0, Vector2(escala, escala))
	if def.get("humanoide", false):
		var e: float = float(def["raio"]) / 13.0
		draw_set_transform(c, -PI / 2.0, Vector2(escala * e, escala * e))
		Visual.personagem(self, def["equip"], {"t": tempo, "passo": 0.8, "ataque": 0.0 if atacando else -1.0})
	else:
		var anim := {"t": tempo, "passo": 0.8, "raio": def["raio"], "estado": "preparar" if atacando else "parado",
			"progresso": 0.9, "ataque": "golpe", "furioso": atacando and tipo == "guardiao"}
		Visual.monstro(self, tipo, anim)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _monstros() -> void:
	_texto(Vector2(640, 22), "MONSTROS", 20, 800, Color(1, 0.8, 0.5))
	var lista := [
		["lobo", 1.6], ["esqueleto", 1.6], ["espectro", 1.5], ["troll", 1.1], ["javali", 1.5], ["urso", 1.1], ["bandido", 1.6],
		["bandido_arqueiro", 1.6], ["homem_peixe", 1.4], ["ent", 0.85], ["lobo_sombrio", 1.5], ["cavaleiro_negro", 1.2], ["necromante", 1.5], ["golem", 0.85],
		["aranha", 1.1], ["minotauro", 1.0], ["bruxa", 1.5], ["ceifador", 1.2], ["gargula", 1.1], ["guardiao", 0.65], ["lagarto_guerreiro", 1.4],
		["serpente", 1.2], ["draconato", 1.2], ["brutamontes", 0.85], ["xama_lagarto", 1.4], ["vigia_arcano", 1.1], ["dragao_jovem", 0.75], ["lich", 1.3],
	]
	draw_rect(Rect2(0, 548, 1280, 172), Color(0.2, 0.12, 0.08))
	for i in lista.size():
		var c := Vector2(92 + (i % 7) * 183, 92 + (i / 7) * 172)
		var xp: int = Data.INIMIGOS[lista[i][0]]["xp"]
		_monstro(lista[i][0], c, lista[i][1], i % 2 == 1)
		_texto(c + Vector2(0, 68), Data.INIMIGOS[lista[i][0]]["nome"], 13, 183)
		_texto(c + Vector2(0, 84), "%d XP" % xp, 12, 183, Color(1, 0.85, 0.4) if xp >= 1800 else Color(0.8, 0.8, 0.75))


## Sets dourados do Rei Dourado (boss diário), os ícones e o próprio Rei.
func _dourados() -> void:
	_texto(Vector2(640, 30), "SETS DOURADOS (boss diário Rei Dourado)", 24, 900, Color(1, 0.86, 0.3))
	var sets := [
		["Rei Dourado (guerreiro)", {"arma": "espada_real", "escudo": "escudo_real", "elmo": "coroa_dourada", "armadura": "armadura_real", "calca": "calca_real", "botas": "botas_reais", "capa": "capa_real"}],
		["Falcão Dourado (arqueiro)", {"arma": "arco_falcao", "elmo": "capuz_falcao", "armadura": "gibao_falcao", "calca": "calca_falcao", "botas": "botas_falcao", "capa": "capa_falcao"}],
		["Sol Eterno (mago)", {"arma": "cajado_sol", "elmo": "aureola_sol", "armadura": "manto_sol", "calca": "calca_sol", "botas": "botas_sol", "capa": "capa_sol"}],
	]
	for i in sets.size():
		var c := Vector2(130 + i * 250, 200)
		draw_set_transform(c + Vector2(0, -12), 0.0, Vector2(2.7, 2.7))
		Visual.aura_dourada(self, tempo, 1.0)
		draw_set_transform(c, -PI / 2.0, Vector2(2.7, 2.7))
		Visual.personagem(self, sets[i][1], {"t": tempo, "passo": 0.6, "puxada": 0.8 if i == 1 else 0.0})
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_texto(c + Vector2(0, 112), sets[i][0], 17, 250)
	# o Rei
	var cr := Vector2(1060, 210)
	_monstro("rei_dourado", cr, 1.2, true)
	_texto(cr + Vector2(0, 118), "Rei Dourado (boss)", 17, 260, Color(1, 0.86, 0.3))
	# ícones
	var ids: Array = []
	for lista in Data.PECAS_OURO.values():
		ids.append_array(lista)
	ids.append("fragmento_dourado")
	for i in ids.size():
		var c := Vector2(70 + (i % 11) * 114, 410 + (i / 11) * 140)
		draw_rect(Rect2(c - Vector2(34, 34), Vector2(68, 68)), Color(0.18, 0.17, 0.19))
		draw_rect(Rect2(c - Vector2(34, 34), Vector2(68, 68)), Color(1, 0.86, 0.2), false, 2.0)
		Visual.icone(self, ids[i], c, 56.0, tempo)
		_texto(c + Vector2(0, 50), Data.nome_item(ids[i]), 11, 112)
## Monstros do mangue (Brasil · Pernambuco): parados em cima, atacando embaixo.
func _mangue() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.22, 0.2, 0.15))
	_texto(Vector2(640, 26), "PERNAMBUCO · MANGUE", 20, 800, Color(1, 0.8, 0.5))
	var lista := [["caranguejo_uca", 2.6], ["guaiamum", 2.4], ["jacare_papo", 1.8], ["homem_caranguejo", 2.4], ["perna_cabeluda", 2.3], ["caranguejo_rei", 1.7]]
	for i in lista.size():
		for linha in 2:
			var c := Vector2(110 + i * 212, 170 + linha * 290)
			_monstro(lista[i][0], c, lista[i][1], linha == 1)
			if linha == 0:
				_texto(c + Vector2(0, 112), Data.INIMIGOS[lista[i][0]]["nome"], 15, 210)
				_texto(c + Vector2(0, 132), "%d XP" % int(Data.INIMIGOS[lista[i][0]]["xp"]), 14, 210, Color(1, 0.85, 0.4))


## Monstros da Bahia: parados em cima, atacando embaixo.
func _bahia() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.4, 0.34, 0.24))
	_texto(Vector2(640, 26), "BAHIA · SERTÃO, CERRADO, CHAPADA E MATA", 20, 900, Color(1, 0.85, 0.5))
	var lista := [["bode_sertao", 2.4], ["cangaceiro", 2.4], ["lobo_guara", 2.3], ["carranca", 1.8], ["garimpeiro", 2.3], ["curupira", 2.5], ["caipora", 1.7]]
	for i in lista.size():
		for linha in 2:
			var c := Vector2(92 + i * 182, 170 + linha * 290)
			_monstro(lista[i][0], c, lista[i][1], linha == 1)
			if linha == 0:
				_texto(c + Vector2(0, 112), Data.INIMIGOS[lista[i][0]]["nome"], 15, 180)
				_texto(c + Vector2(0, 132), "%d XP" % int(Data.INIMIGOS[lista[i][0]]["xp"]), 14, 180, Color(1, 0.85, 0.4))
