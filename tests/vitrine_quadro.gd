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
	_texto(Vector2(640, 30), "MONSTROS (parado e preparando o golpe)", 24, 800, Color(1, 0.8, 0.5))
	var linha1 := ["lobo", "esqueleto", "espectro", "troll", "lobo_sombrio"]
	for i in linha1.size():
		var x := 128 + i * 256
		var esc := 2.2 if linha1[i] != "troll" else 1.6
		_monstro(linha1[i], Vector2(x - 55, 150), esc, false)
		_monstro(linha1[i], Vector2(x + 55, 150), esc, true)
		_texto(Vector2(x, 245), Data.INIMIGOS[linha1[i]]["nome"], 18, 250)
	draw_rect(Rect2(0, 270, 1280, 450), Color(0.13, 0.11, 0.16))
	_texto(Vector2(640, 296), "TERRAS SOMBRIAS", 20, 400, Color(0.75, 0.55, 1.0))
	var linha2 := [["cavaleiro_negro", 1.7], ["necromante", 2.0], ["golem", 1.5], ["guardiao", 1.15]]
	for i in linha2.size():
		var x := 160 + i * 320
		_monstro(linha2[i][0], Vector2(x - 70, 470), linha2[i][1], false)
		_monstro(linha2[i][0], Vector2(x + 70, 470), linha2[i][1], true)
		_texto(Vector2(x, 690), Data.INIMIGOS[linha2[i][0]]["nome"], 18, 300)
