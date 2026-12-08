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


func _itens() -> void:
	_texto(Vector2(640, 34), "ITENS", 26, 400, Color(1, 0.8, 0.5))
	var ids: Array = []
	for id in Data.ITENS.keys():
		if id != "punhos":
			ids.append(id)
	var colunas := 10
	for i in ids.size():
		var c := Vector2(70 + (i % colunas) * 127, 90 + (i / colunas) * 132)
		draw_rect(Rect2(c - Vector2(42, 42), Vector2(84, 84)), Color(0.18, 0.17, 0.19))
		draw_rect(Rect2(c - Vector2(42, 42), Vector2(84, 84)), Color(0.4, 0.35, 0.3), false, 2.0)
		Visual.icone(self, ids[i], c, 70.0, tempo)
		_texto(c + Vector2(0, 60), Data.nome_item(ids[i]), 12, 126)


func _sets() -> void:
	_texto(Vector2(640, 34), "SETS (vistos de cima, ampliados 3x)", 26, 800, Color(1, 0.8, 0.5))
	var sets := [
		["Sem equipamento", {"arma": "punhos"}],
		["Couro", {"arma": "espada_curta", "escudo": "escudo_madeira", "elmo": "capuz_couro", "armadura": "armadura_couro", "calca": "calca_couro", "botas": "botas_couro", "capa": "capa_viajante"}],
		["Ferro", {"arma": "espada_ferro", "escudo": "escudo_ferro", "elmo": "elmo_ferro", "armadura": "armadura_ferro", "calca": "calca_ferro", "botas": "botas_ferro"}],
		["Mago", {"arma": "cajado_runico", "elmo": "chapeu_mago", "armadura": "manto_mago", "calca": "calca_mago", "botas": "botas_mago", "capa": "capa_mago"}],
		["Caçador", {"arma": "arco_longo", "elmo": "capuz_cacador", "armadura": "gibao_cacador", "calca": "calca_cacador", "botas": "botas_cacador", "capa": "capa_cacador"}],
		["Cinzas", {"arma": "lamina_cinzas", "escudo": "escudo_cinzas", "elmo": "elmo_cinzas", "armadura": "armadura_cinzas", "calca": "calca_cinzas", "botas": "botas_cinzas", "capa": "capa_cinzas"}],
		["Machado", {"arma": "machado_troll", "escudo": "escudo_madeira", "elmo": "elmo_ferro", "armadura": "armadura_couro"}],
		["Cinzas (cajado)", {"arma": "cajado_cinzas", "elmo": "elmo_cinzas", "armadura": "armadura_cinzas", "capa": "capa_cinzas"}],
	]
	for i in sets.size():
		var c := Vector2(170 + (i % 4) * 315, 200 + (i / 4) * 300)
		var puxada := 0.8 if i == 4 else 0.0
		draw_set_transform(c, -PI / 2.0, Vector2(3, 3))
		Visual.personagem(self, sets[i][1], {"t": tempo, "passo": 0.6, "puxada": puxada})
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_texto(c + Vector2(0, 118), sets[i][0], 18, 300)


func _monstros() -> void:
	_texto(Vector2(640, 34), "MONSTROS (parado e no aviso de ataque)", 26, 800, Color(1, 0.8, 0.5))
	var tipos := ["lobo", "esqueleto", "espectro", "troll"]
	for i in tipos.size():
		var def: Dictionary = Data.INIMIGOS[tipos[i]]
		var escala := 2.6
		for j in 2:
			var c := Vector2(110 + i * 230 + j * 105, 170 + j * 150)
			var anim := {"t": tempo, "passo": 0.8, "raio": def["raio"], "estado": "parado" if j == 0 else "preparar", "progresso": 0.9}
			draw_set_transform(c, -PI / 2.0, Vector2(escala, escala))
			Visual.monstro(self, tipos[i], anim)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		_texto(Vector2(160 + i * 230, 450), def["nome"], 20, 220)
	var chefe: Dictionary = Data.INIMIGOS["guardiao"]
	for j in 2:
		var c := Vector2(1080, 210 + j * 300)
		var anim := {"t": tempo, "passo": 0.5, "raio": chefe["raio"], "estado": "parado" if j == 0 else "preparar", "progresso": 0.95, "ataque": "golpe", "furioso": j == 1}
		draw_set_transform(c, -PI / 2.0, Vector2(1.9, 1.9))
		Visual.monstro(self, "guardiao", anim)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_texto(Vector2(1080, 700), "Guardião das Cinzas", 20, 300)
