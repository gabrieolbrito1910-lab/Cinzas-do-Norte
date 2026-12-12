extends RefCounted
## Todos os "sprites" do jogo, desenhados com formas em código.
## - personagem(): o jogador com cada peça do equipamento visível e animada
## - arma(), escudo(): usados no personagem e nos ícones
## - icone(): ícone de qualquer item (mochila, loot, vitrine)
## - monstro(): lobos, esqueletos, espectros, trolls e o Guardião
##
## Convenção do personagem e dos monstros: desenhados virados para +X (direita),
## o lado direito do corpo é +Y. Quem chama gira o desenho com draw_set_transform.

const ITENS: Dictionary = preload("res://scripts/data.gd").ITENS_BASE

const PELE := Color(0.92, 0.76, 0.6)
const CABELO := Color(0.3, 0.2, 0.12)
const CONTORNO := Color(0.08, 0.07, 0.08)
const MADEIRA := Color(0.45, 0.3, 0.17)
## Sets dourados (Rei Dourado, Falcão Dourado, Sol Eterno): gema e brilho.
const SAFIRA := Color(0.25, 0.6, 1.0)
const LUZ_OURO := Color(1.0, 0.97, 0.72)
const OURO := Color(1.0, 0.84, 0.22)
const OURO_ESCURO := Color(0.74, 0.55, 0.1)

## Muitos monstros na tela: pula os contornos para desenhar bem menos (ligado pelo main).
static var economico := false


# =====================================================================
# utilidades
# =====================================================================

## Elipse com eixos orientados (a e b são os vetores dos dois raios).
static func elipse(c: Vector2, a: Vector2, b: Vector2, n: int = 20) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var ang := TAU * i / n
		pts.append(c + a * cos(ang) + b * sin(ang))
	return pts


static func oval(ci: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color, contorno: bool = true) -> void:
	if contorno and not economico:
		ci.draw_colored_polygon(elipse(c, Vector2(rx + 1.2, 0), Vector2(0, ry + 1.2)), Color(CONTORNO, cor.a * 0.8))
	ci.draw_colored_polygon(elipse(c, Vector2(rx, 0), Vector2(0, ry)), cor)


static func circulo(ci: CanvasItem, c: Vector2, r: float, cor: Color, contorno: bool = true) -> void:
	if contorno and not economico:
		ci.draw_circle(c, r + 1.2, Color(CONTORNO, cor.a * 0.8))
	ci.draw_circle(c, r, cor)


static func poligono(ci: CanvasItem, pts: PackedVector2Array, cor: Color, contorno: bool = true) -> void:
	if contorno and not economico:
		var fechado := pts.duplicate()
		fechado.append(pts[0])
		ci.draw_polyline(fechado, Color(CONTORNO, cor.a * 0.8), 2.2, false)
	ci.draw_colored_polygon(pts, cor)


## Dados de desenho do item (a versão forjada usa o desenho do item base).
static func item(id: String) -> Dictionary:
	var base := id.get_slice("#", 0)
	if ITENS.has(base):
		return ITENS[base]
	return {}


## Estrela de 5 pontas (forja).
static func estrela(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var raio := r if k % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * raio)
	var fechado := pts.duplicate()
	fechado.append(pts[0])
	ci.draw_polyline(fechado, Color(0.15, 0.1, 0.05, 0.9), maxf(1.5, r * 0.35), true)
	ci.draw_colored_polygon(pts, cor)


static func pulso(t: float, vel: float = 4.0) -> float:
	return 0.5 + 0.5 * sin(t * vel)


# =====================================================================
# armas
# =====================================================================

## Comprimento aproximado da arma (para caber nos ícones).
static func comprimento_arma(id: String) -> float:
	var it := item(id)
	match String(it.get("classe", "")):
		"espada":
			return float(it.get("lamina", 18.0)) + 9.0
		"machado":
			return 30.0 * float(it.get("tam", 1.0))
		"cajado":
			return 44.0
		"clava":
			return 32.0
		"arco":
			return 30.0 * float(it.get("tam", 1.0))
	return 10.0


## Desenha uma arma de corpo a corpo ou cajado a partir da mão (base) na direção dir.
static func arma(ci: CanvasItem, id: String, base: Vector2, dir: Vector2, e: float, t: float) -> void:
	var it := item(id)
	var cor: Color = it.get("cor", Color.WHITE)
	var cor2: Color = it.get("cor2", MADEIRA)
	var perp := dir.orthogonal()
	match String(it.get("classe", "")):
		"espada":
			espada(ci, base, dir, float(it.get("lamina", 18.0)) * e, e, cor, cor2, bool(it.get("brilho", false)), t)
		"machado":
			var tam: float = float(it.get("tam", 1.0)) * e
			ci.draw_line(base - dir * 6 * tam, base + dir * 24 * tam, CONTORNO, 4.4 * tam)
			ci.draw_line(base - dir * 6 * tam, base + dir * 24 * tam, cor2, 3.0 * tam)
			var h := base + dir * 18 * tam
			var lamina := PackedVector2Array([
				h - dir * 4 * tam + perp * 1.5 * tam, h + dir * 4 * tam + perp * 1.5 * tam,
				h + dir * 8 * tam + perp * 8 * tam, h + dir * 3 * tam + perp * 11 * tam,
				h - dir * 3 * tam + perp * 11 * tam, h - dir * 8 * tam + perp * 8 * tam])
			poligono(ci, lamina, cor)
			ci.draw_line(h + dir * 7 * tam + perp * 9 * tam, h - dir * 7 * tam + perp * 9 * tam, cor.lightened(0.35), 1.6 * tam)
			# contrapeso do outro lado
			poligono(ci, PackedVector2Array([h - dir * 2 * tam - perp * 1.5 * tam, h + dir * 2 * tam - perp * 1.5 * tam, h - perp * 5 * tam]), cor.darkened(0.2))
		"cajado":
			ci.draw_line(base - dir * 14 * e, base + dir * 24 * e, CONTORNO, 4.6 * e)
			ci.draw_line(base - dir * 14 * e, base + dir * 24 * e, cor2, 3.2 * e)
			var ponta := base + dir * 27 * e
			match String(it.get("estilo", "aprendiz")):
				"druida":
					# galhos enrolados segurando uma semente brilhante, com folhas
					ci.draw_arc(ponta, 5 * e, dir.angle() + 1.0, dir.angle() + 5.3, 12, cor2, 2.2 * e, true)
					ci.draw_circle(ponta, 8 * e * (0.8 + 0.2 * pulso(t, 2.5)), Color(cor, 0.25))
					circulo(ci, ponta, 3.4 * e, cor)
					for k in 3:
						var folha := base + dir * (8 + k * 7) * e + perp * (3 if k % 2 == 0 else -3) * e
						ci.draw_colored_polygon(elipse(folha, dir * 2.6 * e, perp * 1.4 * e, 8), Color(0.35, 0.7, 0.3))
				"aprendiz":
					ci.draw_circle(ponta, 7 * e * (0.8 + 0.2 * pulso(t)), Color(cor, 0.25))
					circulo(ci, ponta, 4 * e, cor)
					ci.draw_circle(ponta - perp * 1.2 * e - dir * 1.2 * e, 1.4 * e, Color(1, 1, 1, 0.8))
				"runico":
					# garras em meia-lua segurando a gema
					ci.draw_arc(ponta - dir * 1 * e, 6 * e, dir.angle() - 2.2, dir.angle() + 2.2, 14, CONTORNO, 3.4 * e, true)
					ci.draw_arc(ponta - dir * 1 * e, 6 * e, dir.angle() - 2.2, dir.angle() + 2.2, 14, Color(0.55, 0.55, 0.62), 2.2 * e, true)
					ci.draw_circle(ponta, 9 * e * (0.7 + 0.3 * pulso(t, 3.0)), Color(cor, 0.25))
					poligono(ci, PackedVector2Array([ponta + dir * 4.5 * e, ponta + perp * 3 * e, ponta - dir * 4.5 * e, ponta - perp * 3 * e]), cor)
					for k in 3:
						var p := base + dir * (6 + k * 6) * e
						ci.draw_circle(p, 1.3 * e, Color(cor, 0.5 + 0.5 * pulso(t + k, 5.0)))
				"sol":
					# sol na ponta com raios girando
					for k in 8:
						var a := k * TAU / 8.0 + t * 1.5
						ci.draw_line(ponta + Vector2.from_angle(a) * 5 * e, ponta + Vector2.from_angle(a) * 9 * e, cor, 1.6 * e)
					ci.draw_circle(ponta, 8 * e * (0.85 + 0.15 * pulso(t, 3.0)), Color(LUZ_OURO, 0.25))
					circulo(ci, ponta, 4.6 * e, cor)
					ci.draw_circle(ponta, 2.2 * e, LUZ_OURO)
				"cinzas":
					var chama := 0.8 + 0.2 * sin(t * 13.0)
					ci.draw_line(ponta - dir * 4 * e - perp * 5 * e, ponta + dir * 3 * e - perp * 6 * e, cor2.lightened(0.2), 2 * e)
					ci.draw_line(ponta - dir * 4 * e + perp * 5 * e, ponta + dir * 3 * e + perp * 6 * e, cor2.lightened(0.2), 2 * e)
					ci.draw_circle(ponta, 11 * e * chama, Color(1, 0.4, 0.1, 0.2))
					circulo(ci, ponta, 5 * e * chama, Color(1, 0.45, 0.12))
					ci.draw_circle(ponta + dir * 1 * e, 2.8 * e * chama, Color(1, 0.85, 0.4))
		"clava":
			_clava(ci, it, base, dir, e, t)
		"punho":
			pass


static func _clava(ci: CanvasItem, it: Dictionary, base: Vector2, dir: Vector2, e: float, t: float) -> void:
	var cor: Color = it.get("cor", MADEIRA)
	var cor2: Color = it.get("cor2", MADEIRA)
	var perp := dir.orthogonal()
	var estilo: String = it.get("estilo", "madeira")
	if estilo == "madeira":
		# clava de madeira: grossa na ponta, com nós
		poligono(ci, PackedVector2Array([base - dir * 5 * e + perp * 2 * e, base + dir * 26 * e + perp * 5.5 * e,
			base + dir * 30 * e, base + dir * 26 * e - perp * 5.5 * e, base - dir * 5 * e - perp * 2 * e]), cor)
		for k: float in [0.5, 0.75, 0.9]:
			ci.draw_circle(base + dir * 26 * k * e + perp * 2.5 * e, 1.6 * e, cor.darkened(0.35))
		return
	ci.draw_line(base - dir * 6 * e, base + dir * 22 * e, CONTORNO, 4.4 * e)
	ci.draw_line(base - dir * 6 * e, base + dir * 22 * e, cor2, 3 * e)
	var cab := base + dir * 25 * e
	if bool(it.get("brilho", false)):
		ci.draw_circle(cab, 13 * e, Color(cor2, 0.15 + 0.15 * pulso(t)))
	if estilo == "maca":
		# maça: bola com cravos
		for k in 8:
			var a := k * TAU / 8.0
			poligono(ci, PackedVector2Array([cab + Vector2.from_angle(a + 0.35) * 5 * e, cab + Vector2.from_angle(a) * 10 * e, cab + Vector2.from_angle(a - 0.35) * 5 * e]), cor.darkened(0.15), false)
		circulo(ci, cab, 6.5 * e, cor)
		ci.draw_circle(cab - perp * 2 * e - dir * 2 * e, 2 * e, cor.lightened(0.3))
	else:
		# martelo: bloco atravessado
		var bloco := PackedVector2Array([cab - perp * 10 * e - dir * 5 * e, cab + perp * 10 * e - dir * 5 * e,
			cab + perp * 10 * e + dir * 6 * e, cab - perp * 10 * e + dir * 6 * e])
		poligono(ci, bloco, cor)
		ci.draw_line(cab - perp * 8 * e + dir * 0.5 * e, cab + perp * 8 * e + dir * 0.5 * e, cor2 if bool(it.get("brilho", false)) else cor.lightened(0.25), 2 * e)


static func espada(ci: CanvasItem, base: Vector2, dir: Vector2, comp: float, e: float, cor: Color, cor2: Color, brilho: bool, t: float) -> void:
	var perp := dir.orthogonal()
	# cabo e pomo
	ci.draw_line(base - dir * 5 * e, base + dir * 2 * e, CONTORNO, 4.4 * e)
	ci.draw_line(base - dir * 5 * e, base + dir * 2 * e, Color(0.32, 0.2, 0.12), 3 * e)
	ci.draw_circle(base - dir * 6 * e, 2 * e, cor2)
	# lâmina
	var largura := 2.3 * e
	var inicio := base + dir * 3 * e
	var pts := PackedVector2Array([inicio + perp * largura, inicio + dir * (comp - 4 * e) + perp * largura,
		inicio + dir * comp, inicio + dir * (comp - 4 * e) - perp * largura, inicio - perp * largura])
	if brilho:
		ci.draw_colored_polygon(elipse(inicio + dir * comp * 0.5, dir * comp * 0.6, perp * 6 * e), Color(cor2, 0.12 + 0.1 * pulso(t)))
	poligono(ci, pts, cor)
	ci.draw_line(inicio, inicio + dir * (comp - 3 * e), cor2.lightened(0.2) if brilho else cor.lightened(0.4), 1.0 * e)
	# guarda
	ci.draw_line(base + dir * 2.5 * e - perp * 5.5 * e, base + dir * 2.5 * e + perp * 5.5 * e, CONTORNO, 4.2 * e)
	ci.draw_line(base + dir * 2.5 * e - perp * 5 * e, base + dir * 2.5 * e + perp * 5 * e, cor2, 2.6 * e)


## Arco: grip é o ponto onde a mão segura, dir aponta para onde a flecha vai.
## puxada vai de 0 (solto) a 1 (corda puxada, flecha pronta).
static func arco(ci: CanvasItem, id: String, grip: Vector2, dir: Vector2, e: float, puxada: float, t: float) -> Vector2:
	var it := item(id)
	var cor: Color = it.get("cor", MADEIRA)
	var cor2: Color = it.get("cor2", Color.WHITE)
	var r: float = 15.0 * float(it.get("tam", 1.0)) * e
	var centro := grip - dir * r
	var ang := dir.angle()
	var abertura := deg_to_rad(62)
	var p1 := centro + Vector2.from_angle(ang - abertura) * r
	var p2 := centro + Vector2.from_angle(ang + abertura) * r
	var corda := centro + dir * r * cos(abertura) - dir * puxada * 11 * e
	if bool(it.get("brilho", false)):
		ci.draw_arc(centro, r, ang - abertura, ang + abertura, 18, Color(cor2, 0.2 + 0.15 * pulso(t)), 7 * e, true)
	ci.draw_line(p1, corda, Color(0.95, 0.93, 0.85, 0.9), 1.0 * e, true)
	ci.draw_line(p2, corda, Color(0.95, 0.93, 0.85, 0.9), 1.0 * e, true)
	ci.draw_arc(centro, r, ang - abertura, ang + abertura, 18, CONTORNO, 4.6 * e, true)
	ci.draw_arc(centro, r, ang - abertura, ang + abertura, 18, cor, 3.0 * e, true)
	ci.draw_circle(p1, 1.6 * e, cor2)
	ci.draw_circle(p2, 1.6 * e, cor2)
	if String(it.get("estilo", "")) == "falcao":
		# penas douradas nas pontas do arco
		for q: Vector2 in [p1, p2]:
			var lado := (q - centro).normalized()
			for k in 3:
				poligono(ci, PackedVector2Array([q, q + (-dir * (3 + k * 1.5) + lado * (2 + k)) * e, q + (-dir * (1 + k) + lado * (1 + k * 0.6)) * e]), LUZ_OURO if k == 1 else cor, false)
	ci.draw_line(grip - dir.orthogonal() * 2.5 * e, grip + dir.orthogonal() * 2.5 * e, cor2, 3 * e)
	if puxada > 0.25:
		flecha(ci, corda, dir, e)
	return corda


static func flecha(ci: CanvasItem, cauda: Vector2, dir: Vector2, e: float) -> void:
	var perp := dir.orthogonal()
	var ponta := cauda + dir * 24 * e
	ci.draw_line(cauda, ponta, Color(0.6, 0.45, 0.28), 1.6 * e)
	ci.draw_colored_polygon(PackedVector2Array([ponta + dir * 4 * e, ponta + perp * 2.2 * e, ponta - perp * 2.2 * e]), Color(0.75, 0.76, 0.8))
	ci.draw_colored_polygon(PackedVector2Array([cauda + dir * 5 * e, cauda - dir * 1 * e + perp * 3 * e, cauda])
		, Color(0.9, 0.9, 0.88))
	ci.draw_colored_polygon(PackedVector2Array([cauda + dir * 5 * e, cauda - dir * 1 * e - perp * 3 * e, cauda])
		, Color(0.8, 0.25, 0.2))


## Escudo visto de cima, preso no braço esquerdo (frente = dir).
static func escudo(ci: CanvasItem, id: String, c: Vector2, dir: Vector2, e: float, t: float) -> void:
	var it := item(id)
	var cor: Color = it.get("cor", MADEIRA)
	var cor2: Color = it.get("cor2", Color.GRAY)
	var perp := dir.orthogonal()
	var largura := 11.0 * e
	if String(it.get("estilo", "")) in ["cinzas", "sombrio", "real"]:
		largura = 13.0 * e
	poligono(ci, elipse(c, dir * 4.2 * e, perp * largura), cor)
	ci.draw_line(c - perp * (largura - 1.5 * e) + dir * 1.5 * e, c + perp * (largura - 1.5 * e) + dir * 1.5 * e, cor2, 2.0 * e)
	match String(it.get("estilo", "")):
		"madeira":
			circulo(ci, c + dir * 1.5 * e, 2.4 * e, cor2)
		"ferro":
			ci.draw_line(c + dir * 3 * e - perp * 3 * e, c + dir * 3 * e + perp * 3 * e, cor2, 2.5 * e)
		"cinzas", "sombrio":
			ci.draw_circle(c + dir * 2 * e, 3 * e, Color(cor2, 0.6 + 0.4 * pulso(t, 3.0)))
			for s: float in [-1.0, 1.0]:
				poligono(ci, PackedVector2Array([c + perp * s * largura, c + perp * s * (largura + 5 * e) - dir * 2 * e, c + perp * s * (largura - 3 * e) - dir * 3 * e]), cor.darkened(0.35))
		"real":
			# raios de sol na borda e gema no meio
			for k in 7:
				var q := c + dir * 2 * e + perp * (k - 3) * 3.4 * e
				ci.draw_line(q + dir * 2 * e, q + dir * 6 * e, cor, 1.6 * e)
			circulo(ci, c + dir * 2 * e, 2.6 * e, SAFIRA)


# =====================================================================
# personagem
# =====================================================================

## eq: slot -> id ("" = vazio). anim: passo, t, ataque (-1 parado, 0..1 golpe),
## puxada (arco), flash (bool).
static func personagem(ci: CanvasItem, eq: Dictionary, anim: Dictionary) -> void:
	var t: float = anim.get("t", 0.0)
	var passo: float = anim.get("passo", 0.0)
	var ataque: float = anim.get("ataque", -1.0)
	var id_arma: String = eq.get("arma", "punhos")
	if id_arma == "":
		id_arma = "punhos"
	var classe: String = item(id_arma).get("classe", "punho")
	var armadura := item(eq.get("armadura", ""))
	var estilo_armadura: String = armadura.get("estilo", "")
	var maos := PELE
	if estilo_armadura == "ferro":
		maos = _cor(armadura, "cor2")
	elif estilo_armadura == "cinzas" or estilo_armadura == "sombrio":
		maos = _cor(armadura, "cor").darkened(0.35)
	elif estilo_armadura == "couro" or estilo_armadura == "cacador":
		maos = Color(0.45, 0.32, 0.2)
	elif estilo_armadura == "real" or estilo_armadura == "falcao":
		maos = OURO_ESCURO

	# ---- capa (atrás de tudo) ----
	var capa := item(eq.get("capa", ""))
	if not capa.is_empty():
		var onda := sin(t * 5.0 + passo * 0.6) * 3.0
		var cor_capa: Color = capa["cor"]
		var estilo_capa := String(capa.get("estilo", ""))
		if estilo_capa == "falcao":
			_asas_falcao(ci, capa, onda)
		else:
			var pts := PackedVector2Array([Vector2(-2, -12.5), Vector2(-2, 12.5), Vector2(-21, 14 + onda),
				Vector2(-25, 5), Vector2(-26 + onda * 0.5, -2), Vector2(-21, -14 - onda)])
			poligono(ci, pts, cor_capa)
			ci.draw_polyline(PackedVector2Array([Vector2(-21, 14 + onda), Vector2(-25, 5), Vector2(-26 + onda * 0.5, -2), Vector2(-21, -14 - onda)]), capa["cor2"], 2.4 if estilo_capa in ["real", "sol"] else 2.0, true)
		if estilo_capa == "real":
			estrela(ci, Vector2(-16, 0), 3.6, capa["cor2"])
		elif estilo_capa == "sol":
			for k in 3:
				ci.draw_line(Vector2(-6, 0), Vector2(-21, -8 + k * 8), Color(capa["cor2"], 0.75), 1.0)
			ci.draw_circle(Vector2(-7, 0), 2.0, capa["cor2"])
		if estilo_capa in ["cinzas", "sombrio"]:
			var cor_brasa: Color = capa["cor2"]
			for k in 4:
				var fase := fmod(t * 0.7 + k * 0.25, 1.0)
				ci.draw_circle(Vector2(-14 - fase * 18, -8 + k * 5), 1.6 * (1.0 - fase), Color(cor_brasa, 1.0 - fase))
		elif String(capa.get("estilo", "")) == "mago":
			for p: Vector2 in [Vector2(-12, -6), Vector2(-18, 5), Vector2(-20, -3)]:
				ci.draw_circle(p, 1.2, Color(capa["cor2"], 0.6 + 0.4 * pulso(t + p.x, 3.0)))

	# ---- botas / pés ----
	var botas := item(eq.get("botas", ""))
	var cor_bota: Color = botas.get("cor", Color(0.33, 0.24, 0.16))
	var passada := sin(passo) * 5.0
	oval(ci, Vector2(passada + 1, 6.5), 5.2, 3.4, cor_bota)
	oval(ci, Vector2(-passada + 1, -6.5), 5.2, 3.4, cor_bota)
	if String(botas.get("estilo", "")) in ["ferro", "cinzas", "sombrio", "escamas", "barbaro", "real", "falcao", "sol"]:
		ci.draw_line(Vector2(passada + 4, 4.5), Vector2(passada + 4, 8.5), botas["cor2"], 1.5)
		ci.draw_line(Vector2(-passada + 4, -4.5), Vector2(-passada + 4, -8.5), botas["cor2"], 1.5)

	# ---- calça ----
	var calca := item(eq.get("calca", ""))
	var cor_calca: Color = calca.get("cor", Color(0.34, 0.29, 0.23))
	oval(ci, Vector2(-1, 0), 7.0, 10.0, cor_calca)
	if String(calca.get("estilo", "")) in ["ferro", "cinzas", "sombrio", "escamas", "barbaro", "real", "falcao", "sol"]:
		ci.draw_line(Vector2(-6, -5), Vector2(4, -5), calca["cor2"], 1.5)
		ci.draw_line(Vector2(-6, 5), Vector2(4, 5), calca["cor2"], 1.5)

	# ---- tronco / armadura ----
	_tronco(ci, armadura, t)

	# ---- braços, arma e escudo ----
	var escudo_id: String = eq.get("escudo", "")
	if id_arma == "vara_pesca":
		classe = "vara"
	match classe:
		"vara":
			var mao := Vector2(6, 11)
			var ponta := Vector2(46, -4)
			ci.draw_line(mao - Vector2(6, 1), ponta, CONTORNO, 3.2)
			ci.draw_line(mao - Vector2(6, 1), ponta, Color(0.62, 0.46, 0.26), 2.0)
			ci.draw_circle(mao + Vector2(2, 0), 2.6, Color(0.3, 0.3, 0.32))
			if anim.has("boia"):
				ci.draw_line(ponta, anim["boia"], Color(0.95, 0.95, 0.95, 0.7), 1.0)
			circulo(ci, mao, 3.6, maos)
			circulo(ci, Vector2(4, -13), 3.6, maos)
		"arco":
			var puxada: float = anim.get("puxada", 0.0)
			var grip := Vector2(19, -1)
			var corda := arco(ci, id_arma, grip, Vector2.RIGHT, 1.0, puxada, t)
			circulo(ci, grip + Vector2(-1, -1), 3.6, maos)
			circulo(ci, corda + Vector2(-1, 1.5), 3.6, maos)
		"cajado":
			var avanco := 0.0
			if ataque >= 0.0:
				avanco = sin(ataque * PI) * 9.0
			var mao := Vector2(5 + avanco, 12)
			var dir := Vector2.from_angle(-0.22)
			arma(ci, id_arma, mao, dir, 1.0, t)
			circulo(ci, mao, 3.6, maos)
			circulo(ci, Vector2(6 + avanco * 0.5, -11), 3.6, maos)
		_:
			var ang := deg_to_rad(72)
			var dir_arma := Vector2.from_angle(deg_to_rad(8))
			var mao := Vector2.from_angle(ang) * 14.0
			if ataque >= 0.0:
				if classe == "punho":
					mao = Vector2(5 + sin(ataque * PI) * 11.0, 9)
				else:
					var curva := ease(ataque, 0.5)
					var a := lerpf(deg_to_rad(115), deg_to_rad(-75), curva)
					mao = Vector2.from_angle(a) * 15.0
					dir_arma = Vector2.from_angle(a - deg_to_rad(10))
			if classe != "punho":
				arma(ci, id_arma, mao, dir_arma, 1.0, t)
			circulo(ci, mao, 3.6, maos)
			if escudo_id != "":
				escudo(ci, escudo_id, Vector2(9, -12), Vector2.from_angle(-0.35), 1.0, t)
			else:
				circulo(ci, Vector2(4, -13), 3.6, maos)

	# ---- cabeça / elmo ----
	_cabeca(ci, item(eq.get("elmo", "")), t)

	if anim.get("flash", false):
		ci.draw_circle(Vector2.ZERO, 16, Color(1, 1, 1, 0.55))


## Brilho em cruz piscando (peças douradas).
static func _cintilar(ci: CanvasItem, c: Vector2, r: float, t: float, fase: float) -> void:
	var a := 0.5 + 0.5 * sin(t * 4.0 + fase)
	ci.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), Color(LUZ_OURO, a), 1.0)
	ci.draw_line(c - Vector2(0, r), c + Vector2(0, r), Color(LUZ_OURO, a), 1.0)


## Capa do Falcão Dourado: duas asas de penas nas costas.
static func _asas_falcao(ci: CanvasItem, capa: Dictionary, onda: float) -> void:
	var cor: Color = capa["cor"]
	var cor2: Color = capa["cor2"]
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var base := Vector2(-3 - k * 3.0, 6.0 * s + k * 1.6 * s)
			var ponta := base + Vector2(-7 - k * 0.8 + onda * 0.3, (3.0 + k * 0.8) * s)
			poligono(ci, PackedVector2Array([base + Vector2(0, -2.2 * s), ponta, base + Vector2(2.5, 2.2 * s)]), cor if k % 2 == 0 else cor2)


## Círculo dourado no chão de quem veste o set dourado completo (elmo, armadura, calça, botas e capa).
static func aura_dourada(ci: CanvasItem, t: float, achatar: float) -> void:
	var p := 0.5 + 0.5 * sin(t * 2.5)
	for k in 3:
		var r := 22.0 + k * 6.0 + p * 2.0
		ci.draw_polyline(elipse(Vector2(0, 11), Vector2(r, 0), Vector2(0, r * 0.42 * achatar / 0.72), 32), Color(1.0, 0.84, 0.22, 0.45 - k * 0.13), 2.0, true)
	for k in 4:
		var fase := fmod(t * 0.6 + k * 0.25, 1.0)
		var x := sin(k * 2.3 + t) * 16.0
		ci.draw_circle(Vector2(x, 10.0 - fase * 34.0), 1.6 * (1.0 - fase), Color(LUZ_OURO, 1.0 - fase))


static func _cor(it: Dictionary, chave: String) -> Color:
	return it.get(chave, Color.GRAY)


static func _tronco(ci: CanvasItem, armadura: Dictionary, t: float) -> void:
	var estilo: String = armadura.get("estilo", "")
	var cor: Color = armadura.get("cor", Color(0.56, 0.44, 0.31))
	var cor2: Color = armadura.get("cor2", Color(0.4, 0.3, 0.2))
	match estilo:
		"real":
			# Rei Dourado: peitoral de ouro com gema e ombreiras de sol
			oval(ci, Vector2.ZERO, 9.5, 14.0, cor)
			ci.draw_arc(Vector2(-1, 0), 7.5, -1.2, 1.2, 12, cor2, 1.4, true)
			ci.draw_line(Vector2(-8, 0), Vector2(6, 0), cor2, 1.4)
			circulo(ci, Vector2(2, 0), 2.6, SAFIRA)
			ci.draw_circle(Vector2(2.8, -0.8), 0.8, Color(1, 1, 1, 0.8))
			for s: float in [-1.0, 1.0]:
				for k in 5:
					var a := PI / 2.0 * s + (k - 2) * 0.45
					var o := Vector2(0, 12.5 * s)
					poligono(ci, PackedVector2Array([o + Vector2.from_angle(a - 0.2) * 5, o + Vector2.from_angle(a) * 10, o + Vector2.from_angle(a + 0.2) * 5]), cor2)
				circulo(ci, Vector2(0, 12.5 * s), 5.8, cor)
				ci.draw_arc(Vector2(0, 12.5 * s), 3.4, 0, TAU, 12, cor2, 1.2, true)
			_cintilar(ci, Vector2(-4, 6), 2.0, t, 2.0)
		"falcao":
			# Falcão Dourado: gibão claro coberto de penas douradas
			oval(ci, Vector2.ZERO, 8.6, 13.6, cor)
			for fila in 3:
				for k in 4:
					ci.draw_arc(Vector2(-5 + fila * 4.0, -8 + k * 5.3 + (fila % 2) * 2.6), 2.6, -PI / 2.0, PI / 2.0, 8, cor2, 1.3)
			ci.draw_line(Vector2(-6, -10), Vector2(6, 10), cor2, 2.4)
			circulo(ci, Vector2.ZERO, 2.0, SAFIRA)
			for s: float in [-1.0, 1.0]:
				circulo(ci, Vector2(0, 12 * s), 4.4, cor2)
		"sol":
			# Sol Eterno: manto longo claro com barra e bordado dourados
			oval(ci, Vector2(-1, 0), 11.5, 14.0, cor)
			ci.draw_arc(Vector2(-1, 0), 11.5, -1.3, 1.3, 16, cor2, 2.4, true)
			ci.draw_line(Vector2(-11, 0), Vector2(6, 0), cor2, 2.0)
			circulo(ci, Vector2(7, 0), 2.4, SAFIRA)
			for s: float in [-1.0, 1.0]:
				ci.draw_arc(Vector2(-1, 0), 9.0, PI / 2.0 * s - 0.5, PI / 2.0 * s + 0.5, 8, cor2.darkened(0.25), 1.2, true)
			_cintilar(ci, Vector2(-5, -7), 2.5, t, 0.5)
		"mago":
			# manto longo cobre as pernas
			oval(ci, Vector2(-1, 0), 11.5, 14.0, cor)
			ci.draw_arc(Vector2(-1, 0), 11.5, -1.3, 1.3, 16, cor2, 2.0, true)
			ci.draw_line(Vector2(-11, 0), Vector2(6, 0), Color(cor2, 0.7), 1.5)
			ci.draw_circle(Vector2(7, 0), 2.0, cor2)
		"ferro":
			oval(ci, Vector2.ZERO, 8.5, 13.5, cor)
			ci.draw_line(Vector2(-7, 0), Vector2(7, 0), cor2, 1.6)
			ci.draw_arc(Vector2(-2, 0), 7, -1.0, 1.0, 10, cor2, 1.4, true)
			circulo(ci, Vector2(0, -12), 5.2, cor.lightened(0.1))
			circulo(ci, Vector2(0, 12), 5.2, cor.lightened(0.1))
			ci.draw_arc(Vector2(0, -12), 3.2, 0, TAU, 12, cor2, 1.2, true)
			ci.draw_arc(Vector2(0, 12), 3.2, 0, TAU, 12, cor2, 1.2, true)
		"cinzas", "sombrio":
			oval(ci, Vector2.ZERO, 9.0, 14.0, cor)
			var brasa := Color(cor2, 0.55 + 0.45 * pulso(t, 3.0))
			ci.draw_polyline(PackedVector2Array([Vector2(-6, -8), Vector2(-1, -4), Vector2(-3, 2), Vector2(3, 6), Vector2(1, 10)]), brasa, 1.5, true)
			ci.draw_polyline(PackedVector2Array([Vector2(5, -9), Vector2(2, -3), Vector2(6, 1)]), brasa, 1.2, true)
			for s: float in [-1.0, 1.0]:
				circulo(ci, Vector2(0, 12.5 * s), 5.5, cor.darkened(0.3))
				poligono(ci, PackedVector2Array([Vector2(-3, 15 * s), Vector2(3, 15 * s), Vector2(-1, 22 * s)]), cor2.lightened(0.1))
		"druida":
			# manto de folhas sobrepostas
			oval(ci, Vector2(-1, 0), 11.5, 14.0, cor)
			for k in 7:
				var a := -1.4 + k * 0.47
				var f := Vector2(-1, 0) + Vector2.from_angle(a) * 9.5
				ci.draw_colored_polygon(elipse(f, Vector2.from_angle(a) * 3.5, Vector2.from_angle(a).orthogonal() * 2.0, 8), cor.lightened(0.18))
			ci.draw_line(Vector2(-11, 0), Vector2(5, 0), cor2, 2.0)
			ci.draw_circle(Vector2(6, 0), 2.2, cor2.lightened(0.3))
		"barbaro":
			oval(ci, Vector2.ZERO, 9.0, 14.0, cor)
			# gola de pelo grossa nos ombros
			for k in 9:
				var a := PI / 2.0 + (k - 4) * 0.33
				ci.draw_circle(Vector2(-2, 0) + Vector2.from_angle(a + PI / 2.0) * 11.0 + Vector2(0, 0), 3.6, cor2.darkened(0.15))
			ci.draw_line(Vector2(-6, -10), Vector2(6, 10), Color(0.3, 0.2, 0.12), 2.6)
			ci.draw_circle(Vector2(0, 0), 2.4, Color(0.75, 0.7, 0.6))
		"escamas":
			oval(ci, Vector2.ZERO, 8.6, 13.6, cor)
			for fila in 4:
				for k in 5:
					var p := Vector2(-6 + fila * 3.5, -10 + k * 5 + (fila % 2) * 2.5)
					ci.draw_arc(p, 2.4, -PI / 2.0, PI / 2.0, 6, cor2, 1.0)
			circulo(ci, Vector2(0, -12), 4.4, cor.lightened(0.15))
			circulo(ci, Vector2(0, 12), 4.4, cor.lightened(0.15))
		"couro", "cacador":
			oval(ci, Vector2.ZERO, 8.5, 13.5, cor)
			ci.draw_line(Vector2(-6, -10), Vector2(6, 10), cor2, 2.4)
			ci.draw_line(Vector2(-7, -3), Vector2(-7, 3), cor2, 1.2)
			if estilo == "cacador":
				# aljava nas costas
				ci.draw_line(Vector2(-9, -6), Vector2(-15, 5), CONTORNO, 5.5)
				ci.draw_line(Vector2(-9, -6), Vector2(-15, 5), Color(0.45, 0.3, 0.17), 4.0)
				for k in 3:
					ci.draw_line(Vector2(-9 + k * 1.2, -7 + k), Vector2(-6 + k * 1.2, -11 + k), Color(0.9, 0.9, 0.88), 1.4)
			else:
				for y: float in [-9.0, -4.0, 4.0, 9.0]:
					ci.draw_line(Vector2(2, y - 1), Vector2(2, y + 1), Color(cor2, 0.8), 1.0)
		_:
			# túnica simples de pano
			oval(ci, Vector2.ZERO, 8.5, 13.0, cor)
			ci.draw_line(Vector2(-7, 0), Vector2(7, 0), Color(cor2, 0.6), 2.0)


static func _cabeca(ci: CanvasItem, elmo: Dictionary, t: float) -> void:
	var h := Vector2(1, 0)
	var estilo: String = elmo.get("estilo", "")
	var cor: Color = elmo.get("cor", CABELO)
	var cor2: Color = elmo.get("cor2", CABELO)
	match estilo:
		"real":
			# elmo-coroa: pontas em volta de trás, viseira e gema
			for k in 7:
				var a := PI + (k - 3) * 0.42
				var b := h + Vector2.from_angle(a) * 8.0
				poligono(ci, PackedVector2Array([b + Vector2.from_angle(a + 1.4) * 2.4, b + Vector2.from_angle(a) * 5.5, b + Vector2.from_angle(a - 1.4) * 2.4]), cor)
			circulo(ci, h, 9.0, cor)
			ci.draw_arc(h, 6.0, PI - 1.6, PI + 1.6, 14, cor2, 1.6, true)
			ci.draw_circle(h + Vector2(-5, 0), 1.8, SAFIRA)
			ci.draw_line(h + Vector2(7.5, -4), h + Vector2(7.5, 4), CONTORNO, 2.0)
			_cintilar(ci, h + Vector2(-3, -5), 2.5, t, 0.0)
		"falcao":
			# capuz de falcão: penas dos lados e viseira em bico
			for s: float in [-1.0, 1.0]:
				for k in 3:
					poligono(ci, PackedVector2Array([h + Vector2(-2, 6 * s), h + Vector2(-12 - k * 2, (8 + k * 3.5) * s), h + Vector2(-5, (4 + k) * s)]), LUZ_OURO if k == 1 else cor)
			circulo(ci, h, 8.8, cor)
			poligono(ci, PackedVector2Array([h + Vector2(-2, -5), h + Vector2(11, 0), h + Vector2(-2, 5)]), cor2)
			ci.draw_circle(h + Vector2(4.2, 0), 4.6, PELE)
			ci.draw_circle(h + Vector2(7.0, -2.0), 1.1, CONTORNO)
			ci.draw_circle(h + Vector2(7.0, 2.0), 1.1, CONTORNO)
			ci.draw_circle(h + Vector2(-5, 0), 1.6, SAFIRA)
		"sol":
			# capuz claro e auréola com luzes girando
			circulo(ci, h + Vector2(-1, 0), 9.0, cor)
			ci.draw_arc(h + Vector2(-1, 0), 9.0, -2.6, 2.6, 16, cor2, 1.6, true)
			ci.draw_circle(h + Vector2(3.5, 0), 5.2, PELE.darkened(0.1))
			ci.draw_circle(h + Vector2(6.6, -2.0), 1.1, LUZ_OURO)
			ci.draw_circle(h + Vector2(6.6, 2.0), 1.1, LUZ_OURO)
			ci.draw_arc(h + Vector2(-2, 0), 13.0, 0, TAU, 32, Color(LUZ_OURO, 0.3 + 0.1 * pulso(t, 3.0)), 4.0, true)
			ci.draw_arc(h + Vector2(-2, 0), 13.0, 0, TAU, 32, cor2, 1.4, true)
			for k in 4:
				ci.draw_circle(h + Vector2(-2, 0) + Vector2.from_angle(k * TAU / 4.0 + t * 2.0) * 13.0, 1.8, LUZ_OURO)
		"barbaro":
			for s: float in [-1.0, 1.0]:
				poligono(ci, PackedVector2Array([h + Vector2(-2, 6 * s), h + Vector2(4, 8.5 * s), h + Vector2(-4, 17 * s), h + Vector2(-8, 14 * s)]), cor2)
			circulo(ci, h, 8.8, cor.darkened(0.2))
			ci.draw_arc(h, 8.8, -1.2, 1.2, 10, cor, 3.0, true)
			ci.draw_line(h + Vector2(-8, 0), h + Vector2(6, 0), cor, 2.0)
			ci.draw_line(h + Vector2(7.4, -3), h + Vector2(7.4, 3), CONTORNO, 2.0)
		"druida":
			# capuz com galhada
			for s: float in [-1.0, 1.0]:
				var base := h + Vector2(-2, 5 * s)
				ci.draw_line(base, base + Vector2(-9, 9 * s), cor2, 2.2)
				ci.draw_line(base + Vector2(-5, 5 * s), base + Vector2(-3, 12 * s), cor2, 1.8)
				ci.draw_line(base + Vector2(-8, 8 * s), base + Vector2(-14, 9 * s), cor2, 1.6)
			circulo(ci, h, 8.6, cor)
			ci.draw_circle(h + Vector2(4.2, 0), 5.0, PELE)
			ci.draw_circle(h + Vector2(7.0, -2.0), 1.1, CONTORNO)
			ci.draw_circle(h + Vector2(7.0, 2.0), 1.1, CONTORNO)
			ci.draw_circle(h + Vector2(-5, 0), 1.6, cor2.lightened(0.3))
		"escamas":
			circulo(ci, h, 8.8, cor)
			# crista de barbatana
			poligono(ci, PackedVector2Array([h + Vector2(-10, 0), h + Vector2(-2, -2.5), h + Vector2(6, 0), h + Vector2(-2, 2.5)]), cor2)
			ci.draw_line(h + Vector2(7.2, -4), h + Vector2(7.2, 4), CONTORNO, 2.0)
			ci.draw_circle(h + Vector2(7.4, -2), 1.0, Color(0.6, 1.0, 0.9))
			ci.draw_circle(h + Vector2(7.4, 2), 1.0, Color(0.6, 1.0, 0.9))
		"couro", "cacador":
			circulo(ci, h, 8.6, cor)
			ci.draw_circle(h + Vector2(4.2, 0), 5.0, PELE)
			ci.draw_circle(h + Vector2(7.0, -2.0), 1.1, CONTORNO)
			ci.draw_circle(h + Vector2(7.0, 2.0), 1.1, CONTORNO)
			ci.draw_arc(h, 8.6, -2.4, 2.4, 14, cor2 if estilo == "couro" else cor.darkened(0.2), 1.4, true)
			if estilo == "cacador":
				ci.draw_line(h + Vector2(-4, 6), h + Vector2(-14, 10), cor2, 2.2)
				ci.draw_line(h + Vector2(-8, 8), h + Vector2(-12, 7), cor2.lightened(0.3), 1.0)
		"ferro":
			circulo(ci, h, 8.8, cor)
			ci.draw_line(h + Vector2(-8.5, 0), h + Vector2(5, 0), cor2, 2.2)
			ci.draw_line(h + Vector2(7.2, -4.5), h + Vector2(7.2, 4.5), CONTORNO, 2.2)
			ci.draw_circle(h + Vector2(-3, -5), 1.0, cor2)
			ci.draw_circle(h + Vector2(-3, 5), 1.0, cor2)
		"mago":
			# chapéu pontudo visto de cima: aba larga e cone em anéis
			poligono(ci, elipse(h + Vector2(-1, 0), Vector2(12.5, 0), Vector2(0, 12.5), 24), cor.darkened(0.1))
			ci.draw_circle(h + Vector2(-2, 0), 8.0, cor)
			ci.draw_arc(h + Vector2(-2, 0), 8.0, 0, TAU, 20, cor2, 1.6, true)
			ci.draw_circle(h + Vector2(-4, 0), 5.0, cor.lightened(0.08))
			ci.draw_circle(h + Vector2(-6, 0), 2.4, cor.lightened(0.15))
			ci.draw_circle(h + Vector2(-6, 0), 1.2, Color(cor2, 0.6 + 0.4 * pulso(t, 3.0)))
			ci.draw_circle(h + Vector2(9.5, -3), 1.0, CONTORNO)
			ci.draw_circle(h + Vector2(9.5, 3), 1.0, CONTORNO)
		"sombrio":
			circulo(ci, h + Vector2(-1, 0), 9.2, cor)
			ci.draw_arc(h + Vector2(-1, 0), 9.2, -2.6, 2.6, 16, cor.lightened(0.12), 1.6, true)
			ci.draw_circle(h + Vector2(3.5, 0), 5.5, Color(0.02, 0.02, 0.04))
			var olho_s := Color(cor2, 0.65 + 0.35 * pulso(t, 4.0))
			for s: float in [-1.0, 1.0]:
				ci.draw_circle(h + Vector2(6.0, 2.2 * s), 2.6, Color(olho_s, 0.3))
				ci.draw_circle(h + Vector2(6.0, 2.2 * s), 1.2, olho_s)
		"cinzas":
			for s: float in [-1.0, 1.0]:
				poligono(ci, PackedVector2Array([h + Vector2(-3, 5.5 * s), h + Vector2(4, 7.5 * s), h + Vector2(-13, 16 * s)]), cor.lightened(0.35))
			circulo(ci, h, 9.0, cor)
			ci.draw_line(h + Vector2(-8, 0), h + Vector2(4, 0), cor.darkened(0.4), 2.4)
			var olho := Color(cor2, 0.6 + 0.4 * pulso(t, 5.0))
			ci.draw_line(h + Vector2(7.5, -4), h + Vector2(7.5, 4), olho, 2.0)
		_:
			# cabeça sem elmo: cabelo atrás, rosto na frente
			circulo(ci, h, 7.6, CABELO)
			ci.draw_circle(h + Vector2(2.2, 0), 6.0, PELE)
			ci.draw_circle(h + Vector2(6.0, -2.4), 1.1, CONTORNO)
			ci.draw_circle(h + Vector2(6.0, 2.4), 1.1, CONTORNO)


# =====================================================================
# ícones (vista de frente, para mochila e vitrine)
# =====================================================================

static func icone(ci: CanvasItem, id: String, c: Vector2, tam: float, t: float = 0.0) -> void:
	var it := item(id)
	if it.is_empty():
		return
	var s := tam / 40.0
	var cor: Color = it.get("cor", Color.WHITE)
	var cor2: Color = it.get("cor2", Color.GRAY)
	var estilo: String = it.get("estilo", "")
	var diag := Vector2(1, -1).normalized()
	match String(it.get("tipo", "")):
		"arma":
			var classe: String = it.get("classe", "")
			if classe == "arco":
				var e := tam / 36.0 / float(it.get("tam", 1.0))
				arco(ci, id, c + diag * 6 * e, diag, e, 0.0, t)
				flecha(ci, c - diag * 13 * e, diag, e * 0.9)
			elif classe == "punho":
				circulo(ci, c, 8 * s, PELE)
			else:
				var comp := comprimento_arma(id)
				var e := tam * 1.12 / comp
				var base := c - diag * comp * e * 0.5
				if classe == "espada":
					base += diag * 6 * e
				elif classe == "machado":
					base += diag * 6 * e * float(it.get("tam", 1.0))
					base -= diag.orthogonal() * 4 * e
				elif classe == "cajado":
					base += diag * 14 * e
				elif classe == "clava":
					base += diag * 5 * e
				arma(ci, id, base, diag, e, t)
		"escudo":
			match estilo:
				"madeira":
					circulo(ci, c, 15 * s, cor)
					for k: float in [-6.0, 0.0, 6.0]:
						ci.draw_line(c + Vector2(k * s, -14 * s), c + Vector2(k * s, 14 * s), cor.darkened(0.25), 1.2 * s)
					ci.draw_arc(c, 15 * s, 0, TAU, 28, cor2, 2.5 * s, true)
					circulo(ci, c, 4 * s, cor2)
				"ferro":
					var pts := PackedVector2Array([c + Vector2(-13, -14) * s, c + Vector2(13, -14) * s, c + Vector2(12, 2) * s, c + Vector2(0, 17) * s, c + Vector2(-12, 2) * s])
					poligono(ci, pts, cor)
					ci.draw_line(c + Vector2(0, -11) * s, c + Vector2(0, 12) * s, cor2, 4 * s)
					ci.draw_line(c + Vector2(-9, -4) * s, c + Vector2(9, -4) * s, cor2, 4 * s)
				"real":
					for k in 12:
						var a := k * TAU / 12.0
						ci.draw_line(c + Vector2.from_angle(a) * 12 * s, c + Vector2.from_angle(a) * 18 * s, cor, 2.6 * s)
					circulo(ci, c, 13 * s, cor)
					ci.draw_arc(c, 9.5 * s, 0, TAU, 20, cor2, 2 * s)
					circulo(ci, c, 4 * s, SAFIRA)
					ci.draw_circle(c + Vector2(-1.2, -1.2) * s, 1.2 * s, Color(1, 1, 1, 0.8))
				"cinzas", "sombrio":
					var pts := PackedVector2Array([c + Vector2(-15, -12) * s, c + Vector2(0, -17) * s, c + Vector2(15, -12) * s, c + Vector2(13, 6) * s, c + Vector2(0, 18) * s, c + Vector2(-13, 6) * s])
					poligono(ci, pts, cor)
					ci.draw_circle(c, 7 * s, Color(cor2, 0.25))
					poligono(ci, PackedVector2Array([c + Vector2(0, -8) * s, c + Vector2(5, 2) * s, c + Vector2(0, 8) * s, c + Vector2(-5, 2) * s]), Color(cor2, 0.7 + 0.3 * pulso(t)), false)
		"elmo":
			match estilo:
				"real":
					# coroa
					poligono(ci, PackedVector2Array([c + Vector2(-14, 12) * s, c + Vector2(-15, -10) * s, c + Vector2(-8, -1) * s, c + Vector2(-4, -15) * s,
						c + Vector2(0, -4) * s, c + Vector2(4, -15) * s, c + Vector2(8, -1) * s, c + Vector2(15, -10) * s, c + Vector2(14, 12) * s]), cor)
					ci.draw_line(c + Vector2(-13, 7) * s, c + Vector2(13, 7) * s, cor2, 3 * s)
					circulo(ci, c + Vector2(0, 2) * s, 3.2 * s, SAFIRA)
					for x: float in [-15.0, -4.0, 4.0, 15.0]:
						ci.draw_circle(c + Vector2(x, -12) * s, 1.8 * s, LUZ_OURO)
				"falcao":
					for sx: float in [-1.0, 1.0]:
						for k in 3:
							poligono(ci, PackedVector2Array([c + Vector2(9 * sx, -2) * s, c + Vector2((15 + k * 2) * sx, (-16 + k * 7)) * s, c + Vector2(12 * sx, (2 + k * 3)) * s]), LUZ_OURO if k == 1 else cor)
					poligono(ci, PackedVector2Array([c + Vector2(-12, 14) * s, c + Vector2(-12, -4) * s, c + Vector2(0, -14) * s, c + Vector2(12, -4) * s, c + Vector2(12, 14) * s]), cor)
					ci.draw_circle(c + Vector2(0, 4) * s, 6.5 * s, Color(0.12, 0.1, 0.1))
					poligono(ci, PackedVector2Array([c + Vector2(-5, -6) * s, c + Vector2(5, -6) * s, c + Vector2(0, 5) * s]), cor2)
					circulo(ci, c + Vector2(0, -9) * s, 2 * s, SAFIRA)
				"sol":
					ci.draw_arc(c + Vector2(0, -2) * s, 15 * s, 0, TAU, 32, Color(LUZ_OURO, 0.35 + 0.15 * pulso(t, 3.0)), 6 * s, true)
					ci.draw_arc(c + Vector2(0, -2) * s, 15 * s, 0, TAU, 32, cor2, 2.5 * s, true)
					for k in 4:
						ci.draw_circle(c + Vector2(0, -2) * s + Vector2.from_angle(k * TAU / 4.0 + t * 2.0) * 15 * s, 2.4 * s, LUZ_OURO)
					circulo(ci, c + Vector2(0, -2) * s, 4 * s, SAFIRA)
				"mago":
					poligono(ci, elipse(c + Vector2(0, 10) * s, Vector2(17, 0) * s, Vector2(0, 4) * s), cor.darkened(0.1))
					poligono(ci, PackedVector2Array([c + Vector2(-10, 9) * s, c + Vector2(10, 9) * s, c + Vector2(4, -8) * s, c + Vector2(12, -16) * s, c + Vector2(-1, -10) * s]), cor)
					ci.draw_line(c + Vector2(-9, 6) * s, c + Vector2(9, 6) * s, cor2, 2.5 * s)
					ci.draw_circle(c + Vector2(1, -2) * s, 1.8 * s, cor2)
				"ferro":
					poligono(ci, PackedVector2Array([c + Vector2(-12, 14) * s, c + Vector2(-13, -2) * s, c + Vector2(-8, -12) * s, c + Vector2(8, -12) * s, c + Vector2(13, -2) * s, c + Vector2(12, 14) * s]), cor)
					ci.draw_line(c + Vector2(-10, 0) * s, c + Vector2(10, 0) * s, CONTORNO, 3 * s)
					ci.draw_line(c + Vector2(0, 0) * s, c + Vector2(0, 12) * s, cor2, 3 * s)
					ci.draw_line(c + Vector2(0, -16) * s, c + Vector2(0, -6) * s, cor2, 3 * s)
				"cinzas":
					for sx: float in [-1.0, 1.0]:
						poligono(ci, PackedVector2Array([c + Vector2(9 * sx, -4) * s, c + Vector2(19 * sx, -15) * s, c + Vector2(12 * sx, 2) * s]), cor.lightened(0.35))
					poligono(ci, PackedVector2Array([c + Vector2(-11, 14) * s, c + Vector2(-12, -4) * s, c + Vector2(0, -13) * s, c + Vector2(12, -4) * s, c + Vector2(11, 14) * s]), cor)
					ci.draw_line(c + Vector2(-8, 1) * s, c + Vector2(8, 1) * s, Color(cor2, 0.7 + 0.3 * pulso(t, 5.0)), 3 * s)
				"barbaro":
					for sx: float in [-1.0, 1.0]:
						poligono(ci, PackedVector2Array([c + Vector2(9 * sx, -3) * s, c + Vector2(19 * sx, -17) * s, c + Vector2(13 * sx, 3) * s]), cor2)
					poligono(ci, PackedVector2Array([c + Vector2(-11, 14) * s, c + Vector2(-12, -3) * s, c + Vector2(0, -13) * s, c + Vector2(12, -3) * s, c + Vector2(11, 14) * s]), cor.darkened(0.2))
					ci.draw_line(c + Vector2(-11, 8) * s, c + Vector2(11, 8) * s, cor, 4 * s)
					ci.draw_line(c + Vector2(0, -2) * s, c + Vector2(0, 12) * s, CONTORNO, 2.5 * s)
				"druida":
					for sx: float in [-1.0, 1.0]:
						ci.draw_line(c + Vector2(6 * sx, -6) * s, c + Vector2(15 * sx, -17) * s, cor2, 2.5 * s)
						ci.draw_line(c + Vector2(11 * sx, -11) * s, c + Vector2(17 * sx, -9) * s, cor2, 2 * s)
					poligono(ci, PackedVector2Array([c + Vector2(-13, 15) * s, c + Vector2(-12, -4) * s, c + Vector2(0, -13) * s, c + Vector2(12, -4) * s, c + Vector2(13, 15) * s]), cor)
					ci.draw_circle(c + Vector2(0, 4) * s, 6.5 * s, Color(0.12, 0.1, 0.08))
				"escamas":
					poligono(ci, PackedVector2Array([c + Vector2(-12, 14) * s, c + Vector2(-13, -2) * s, c + Vector2(0, -13) * s, c + Vector2(13, -2) * s, c + Vector2(12, 14) * s]), cor)
					poligono(ci, PackedVector2Array([c + Vector2(-2, -12) * s, c + Vector2(0, -20) * s, c + Vector2(2, -12) * s]), cor2)
					for k in 3:
						ci.draw_arc(c + Vector2(-6 + k * 6, 4) * s, 3 * s, 0, PI, 6, cor2, 1.2 * s)
					ci.draw_line(c + Vector2(-9, -2) * s, c + Vector2(9, -2) * s, CONTORNO, 3 * s)
				"sombrio":
					poligono(ci, PackedVector2Array([c + Vector2(-13, 15) * s, c + Vector2(-12, -4) * s, c + Vector2(0, -16) * s, c + Vector2(12, -4) * s, c + Vector2(13, 15) * s]), cor)
					ci.draw_circle(c + Vector2(0, 3) * s, 8 * s, Color(0.02, 0.02, 0.04))
					for sx: float in [-1.0, 1.0]:
						ci.draw_circle(c + Vector2(3.5 * sx, 2) * s, 3 * s, Color(cor2, 0.3))
						ci.draw_circle(c + Vector2(3.5 * sx, 2) * s, 1.5 * s, cor2)
				_:
					# capuz (couro ou caçador)
					poligono(ci, PackedVector2Array([c + Vector2(-13, 15) * s, c + Vector2(-12, -4) * s, c + Vector2(0, -15) * s, c + Vector2(12, -4) * s, c + Vector2(13, 15) * s]), cor)
					ci.draw_circle(c + Vector2(0, 3) * s, 7 * s, Color(0.12, 0.1, 0.1))
					if estilo == "cacador":
						ci.draw_line(c + Vector2(8, -6) * s, c + Vector2(17, -17) * s, cor2, 2.5 * s)
		"armadura":
			var cinto := c + Vector2(0, 6) * s
			if estilo == "mago" or estilo == "druida" or estilo == "sol":
				poligono(ci, PackedVector2Array([c + Vector2(-8, -14) * s, c + Vector2(8, -14) * s, c + Vector2(14, -10) * s, c + Vector2(12, 17) * s, c + Vector2(-12, 17) * s, c + Vector2(-14, -10) * s]), cor)
				ci.draw_line(c + Vector2(0, -14) * s, c + Vector2(0, 17) * s, cor2, 2 * s)
				ci.draw_line(c + Vector2(-11, 0) * s, c + Vector2(11, 0) * s, cor2, 2 * s)
				if estilo == "sol":
					ci.draw_polyline(PackedVector2Array([c + Vector2(-12, 17) * s, c + Vector2(12, 17) * s]), cor2, 3 * s)
					circulo(ci, c + Vector2(0, -6) * s, 3 * s, SAFIRA)
			else:
				poligono(ci, PackedVector2Array([c + Vector2(-7, -14) * s, c + Vector2(7, -14) * s, c + Vector2(16, -9) * s, c + Vector2(12, 0) * s, c + Vector2(10, 15) * s, c + Vector2(-10, 15) * s, c + Vector2(-12, 0) * s, c + Vector2(-16, -9) * s]), cor)
				ci.draw_arc(c + Vector2(0, -14) * s, 5 * s, 0, PI, 10, CONTORNO, 2 * s, true)
				match estilo:
					"real":
						for sx: float in [-1.0, 1.0]:
							for k in 3:
								var o := c + Vector2(13 * sx, -10) * s
								var a := -PI / 2.0 + sx * (0.6 + k * 0.5)
								poligono(ci, PackedVector2Array([o + Vector2.from_angle(a - 0.25) * 4 * s, o + Vector2.from_angle(a) * 9 * s, o + Vector2.from_angle(a + 0.25) * 4 * s]), cor2, false)
							circulo(ci, c + Vector2(13 * sx, -10) * s, 4.5 * s, cor.lightened(0.1))
						ci.draw_arc(c + Vector2(0, -2) * s, 7 * s, 0.3, PI - 0.3, 12, cor2, 2 * s)
						circulo(ci, c + Vector2(0, -2) * s, 3.4 * s, SAFIRA)
					"falcao":
						for fila in 3:
							for k in 4:
								ci.draw_arc(c + Vector2(-7 + k * 5 + (fila % 2) * 2.5, -6 + fila * 5) * s, 2.8 * s, 0, PI, 6, cor2, 1.5 * s)
						ci.draw_line(c + Vector2(-9, -12) * s, c + Vector2(9, 12) * s, cor2, 3 * s)
						circulo(ci, c, 2.6 * s, SAFIRA)
					"ferro":
						for y: float in [-5.0, 1.0, 7.0]:
							ci.draw_line(c + Vector2(-9, y) * s, c + Vector2(9, y) * s, cor2, 1.6 * s)
						circulo(ci, c + Vector2(-13, -9) * s, 4 * s, cor.lightened(0.1))
						circulo(ci, c + Vector2(13, -9) * s, 4 * s, cor.lightened(0.1))
					"barbaro":
						for k in 7:
							circulo(ci, c + Vector2(-12 + k * 4, -12) * s, 3.2 * s, cor2.darkened(0.1), false)
						ci.draw_line(c + Vector2(-9, -8) * s, c + Vector2(9, 12) * s, Color(0.3, 0.2, 0.12), 3 * s)
					"escamas":
						for fila in 4:
							for k in 4:
								ci.draw_arc(c + Vector2(-7 + k * 5 + (fila % 2) * 2.5, -6 + fila * 5) * s, 2.6 * s, 0, PI, 6, cor2, 1.2 * s)
					"druida":
						for k in 5:
							ci.draw_colored_polygon(elipse(c + Vector2(-8 + k * 4, -4 + (k % 2) * 6) * s, Vector2(3, -2) * s, Vector2(1.5, 2) * s, 8), cor.lightened(0.2))
					"cinzas", "sombrio":
						var brasa := Color(cor2, 0.6 + 0.4 * pulso(t, 3.0))
						ci.draw_polyline(PackedVector2Array([c + Vector2(-5, -10) * s, c + Vector2(0, -3) * s, c + Vector2(-3, 4) * s, c + Vector2(3, 12) * s]), brasa, 2 * s, true)
						for sx: float in [-1.0, 1.0]:
							poligono(ci, PackedVector2Array([c + Vector2(12 * sx, -12) * s, c + Vector2(20 * sx, -17) * s, c + Vector2(16 * sx, -6) * s]), cor.darkened(0.3))
					_:
						ci.draw_line(c + Vector2(-9, -12) * s, c + Vector2(9, 12) * s, cor2, 3 * s)
				ci.draw_line(cinto + Vector2(-10, 3) * s, cinto + Vector2(10, 3) * s, cor2.darkened(0.2), 2.5 * s)
		"calca":
			poligono(ci, PackedVector2Array([c + Vector2(-10, -14) * s, c + Vector2(10, -14) * s, c + Vector2(11, 16) * s, c + Vector2(3, 16) * s, c + Vector2(0, -2) * s, c + Vector2(-3, 16) * s, c + Vector2(-11, 16) * s]), cor)
			ci.draw_line(c + Vector2(-10, -11) * s, c + Vector2(10, -11) * s, cor2, 3 * s)
			if estilo in ["ferro", "cinzas", "sombrio", "escamas", "barbaro", "real", "falcao", "sol"]:
				ci.draw_line(c + Vector2(-9, 4) * s, c + Vector2(-4, 4) * s, cor2, 2 * s)
				ci.draw_line(c + Vector2(4, 4) * s, c + Vector2(9, 4) * s, cor2, 2 * s)
		"botas":
			for sx: float in [-1.0, 1.0]:
				var b := c + Vector2(8 * sx, 0) * s
				var pts := PackedVector2Array([b + Vector2(-4, -13) * s, b + Vector2(4, -13) * s, b + Vector2(4, 7) * s, b + Vector2(4 + 6 * sx, 9) * s, b + Vector2(4 + 6 * sx, 14) * s, b + Vector2(-5, 14) * s])
				if sx < 0:
					pts = PackedVector2Array([b + Vector2(-4, -13) * s, b + Vector2(4, -13) * s, b + Vector2(5, 14) * s, b + Vector2(-4 - 6, 14) * s, b + Vector2(-4 - 6, 9) * s, b + Vector2(-4, 7) * s])
				poligono(ci, pts, cor)
				ci.draw_line(b + Vector2(-4, -9) * s, b + Vector2(4, -9) * s, cor2, 2 * s)
		"capa":
			if estilo == "falcao":
				# duas asas
				for sx: float in [-1.0, 1.0]:
					for k in 4:
						poligono(ci, PackedVector2Array([c + Vector2(2 * sx, -12 + k * 3) * s, c + Vector2((16 - k) * sx, (-14 + k * 9)) * s, c + Vector2(3 * sx, -6 + k * 5) * s]), cor if k % 2 == 0 else cor2)
				circulo(ci, c + Vector2(0, -12) * s, 3 * s, SAFIRA)
				return
			poligono(ci, PackedVector2Array([c + Vector2(-7, -15) * s, c + Vector2(7, -15) * s, c + Vector2(15, 15) * s, c + Vector2(5, 12) * s, c + Vector2(0, 16) * s, c + Vector2(-5, 12) * s, c + Vector2(-15, 15) * s]), cor)
			ci.draw_line(c + Vector2(-7, -14) * s, c + Vector2(7, -14) * s, cor2, 3 * s)
			circulo(ci, c + Vector2(0, -13) * s, 2.5 * s, cor2)
			if estilo == "real":
				ci.draw_polyline(PackedVector2Array([c + Vector2(-15, 15) * s, c + Vector2(-5, 12) * s, c + Vector2(0, 16) * s, c + Vector2(5, 12) * s, c + Vector2(15, 15) * s]), cor2, 2.5 * s)
				estrela(ci, c + Vector2(0, 2) * s, 5 * s, cor2)
			elif estilo == "sol":
				for k in 3:
					ci.draw_line(c + Vector2(0, -10) * s, c + Vector2(-8 + k * 8, 12) * s, Color(cor2, 0.8), 1.5 * s)
		"comida":
			if id in ["peixe", "truta", "salmao"]:
				_peixe(ci, c, s, cor)
			elif id == "carne":
				ci.draw_line(c + Vector2(4, 4) * s, c + Vector2(13, 13) * s, Color(0.95, 0.92, 0.85), 3.5 * s)
				circulo(ci, c + Vector2(13, 13) * s, 3 * s, Color(0.95, 0.92, 0.85))
				poligono(ci, elipse(c + Vector2(-3, -3) * s, Vector2(10, -6) * s, Vector2(6, 9) * s), cor)
				ci.draw_circle(c + Vector2(-6, -6) * s, 3 * s, cor.lightened(0.25))
			else:
				for p: Vector2 in [Vector2(-6, 3), Vector2(5, 4), Vector2(0, -5), Vector2(-1, 9)]:
					circulo(ci, c + p * s, 6 * s, cor)
					ci.draw_circle(c + (p + Vector2(-2, -2)) * s, 1.8 * s, Color(1, 1, 1, 0.5))
				poligono(ci, PackedVector2Array([c + Vector2(0, -11) * s, c + Vector2(10, -16) * s, c + Vector2(6, -9) * s]), Color(0.3, 0.6, 0.3))
		"pocao":
			circulo(ci, c + Vector2(0, 5) * s, 11 * s, Color(0.85, 0.9, 0.95, 0.5))
			ci.draw_circle(c + Vector2(0, 7) * s, 8.5 * s, cor)
			ci.draw_rect(Rect2(c + Vector2(-3.5, -14) * s, Vector2(7, 9) * s), Color(0.85, 0.9, 0.95, 0.7))
			ci.draw_rect(Rect2(c + Vector2(-4.5, -17) * s, Vector2(9, 4) * s), MADEIRA)
			ci.draw_circle(c + Vector2(-4, 3) * s, 2.2 * s, Color(1, 1, 1, 0.6))
		"ferramenta":
			ci.draw_line(c + Vector2(-14, 14) * s, c + Vector2(14, -16) * s, Color(0.62, 0.46, 0.26), 2.5 * s)
			ci.draw_circle(c + Vector2(-9, 9) * s, 3.5 * s, Color(0.35, 0.35, 0.38))
			ci.draw_line(c + Vector2(14, -16) * s, c + Vector2(14, 6) * s, Color(0.9, 0.9, 0.9, 0.7), 1.0 * s)
			circulo(ci, c + Vector2(14, 8) * s, 2.6 * s, Color(0.95, 0.3, 0.25))
		"valor":
			if id == "peixe_dourado":
				ci.draw_circle(c, 15 * s, Color(1, 0.8, 0.3, 0.2 + 0.1 * pulso(t)))
				_peixe(ci, c, s, cor)
				return
			if id == "perola":
				ci.draw_circle(c, 13 * s, Color(1, 1, 1, 0.15 + 0.1 * pulso(t)))
				poligono(ci, elipse(c + Vector2(0, 6) * s, Vector2(14, 0) * s, Vector2(0, 7) * s), Color(0.55, 0.5, 0.5))
				circulo(ci, c, 7 * s, cor)
				ci.draw_circle(c + Vector2(-2.5, -2.5) * s, 2.2 * s, Color.WHITE)
				return
			for k in 3:
				var p := c + Vector2(-4 + k * 4, 10 - k * 7) * s
				poligono(ci, elipse(p, Vector2(10, 0) * s, Vector2(0, 4) * s), cor)
				ci.draw_arc(p, 6 * s, 0, TAU, 12, cor.darkened(0.25), 1 * s)
		"forja":
			if id == "fragmento_carmesim":
				# lasca carmesim com brasa por dentro
				var brasa := Color(1.0, 0.5, 0.35)
				ci.draw_circle(c, 15 * s * (0.8 + 0.2 * pulso(t)), Color(0.95, 0.15, 0.25, 0.25))
				poligono(ci, PackedVector2Array([c + Vector2(-3, -15) * s, c + Vector2(9, -4) * s, c + Vector2(4, 14) * s, c + Vector2(-8, 6) * s, c + Vector2(-10, -6) * s]), cor)
				poligono(ci, PackedVector2Array([c + Vector2(-3, -15) * s, c + Vector2(9, -4) * s, c + Vector2(0, -2) * s]), brasa, false)
				ci.draw_line(c + Vector2(0, -2) * s, c + Vector2(4, 14) * s, Color(0.3, 0.03, 0.06), 1.2 * s)
				_cintilar(ci, c + Vector2(8, -10) * s, 4 * s, t, 0.0)
				return
			if id == "fragmento_dourado":
				# lasca de ouro brilhando
				ci.draw_circle(c, 15 * s * (0.8 + 0.2 * pulso(t)), Color(LUZ_OURO, 0.22))
				poligono(ci, PackedVector2Array([c + Vector2(-3, -15) * s, c + Vector2(9, -4) * s, c + Vector2(4, 14) * s, c + Vector2(-8, 6) * s, c + Vector2(-10, -6) * s]), cor)
				poligono(ci, PackedVector2Array([c + Vector2(-3, -15) * s, c + Vector2(9, -4) * s, c + Vector2(0, -2) * s]), LUZ_OURO, false)
				ci.draw_line(c + Vector2(0, -2) * s, c + Vector2(4, 14) * s, OURO_ESCURO, 1.2 * s)
				_cintilar(ci, c + Vector2(8, -10) * s, 4 * s, t, 0.0)
				return
			if id == "minerio_ferro":
				# pedra cinza com veios de ferro
				poligono(ci, PackedVector2Array([c + Vector2(-14, 4) * s, c + Vector2(-9, -9) * s, c + Vector2(2, -13) * s, c + Vector2(13, -6) * s, c + Vector2(15, 6) * s, c + Vector2(5, 13) * s, c + Vector2(-8, 12) * s]), cor)
				poligono(ci, PackedVector2Array([c + Vector2(-9, -9) * s, c + Vector2(2, -13) * s, c + Vector2(13, -6) * s, c + Vector2(2, -3) * s]), cor.lightened(0.2), false)
				for p: Vector2 in [Vector2(-5, 2), Vector2(4, 5), Vector2(7, -3), Vector2(-2, -6)]:
					ci.draw_circle(c + p * s, 2.2 * s, Color(0.78, 0.45, 0.3))
					ci.draw_circle(c + (p + Vector2(-0.6, -0.6)) * s, 0.9 * s, Color(1, 0.8, 0.6))
			else:
				# moeda de cobre com uma bigorna
				ci.draw_circle(c, 15 * s * (0.85 + 0.15 * pulso(t)), Color(cor, 0.2))
				circulo(ci, c, 12 * s, cor)
				ci.draw_arc(c, 9.5 * s, 0, TAU, 20, cor.darkened(0.3), 1.5 * s)
				var b := cor.darkened(0.45)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, -3) * s, c + Vector2(6, -3) * s, c + Vector2(4, 0) * s, c + Vector2(2, 0) * s, c + Vector2(3, 5) * s, c + Vector2(-4, 5) * s, c + Vector2(-3, 0) * s, c + Vector2(-5, 0) * s]), b)
		"material":
			if id == "madeira":
				for k in 3:
					var o := c + Vector2(-4 + k * 4, 8 - k * 7) * s
					poligono(ci, PackedVector2Array([o + Vector2(-13, -4) * s, o + Vector2(13, -4) * s, o + Vector2(13, 4) * s, o + Vector2(-13, 4) * s]), cor)
					circulo(ci, o + Vector2(13, 0) * s, 4 * s, Color(0.78, 0.62, 0.4), false)
					ci.draw_arc(o + Vector2(13, 0) * s, 2 * s, 0, TAU, 8, cor.darkened(0.3), 1 * s)
				return
			if id == "pele_urso":
				poligono(ci, PackedVector2Array([c + Vector2(-14, -10) * s, c + Vector2(-6, -15) * s, c + Vector2(6, -15) * s, c + Vector2(14, -10) * s, c + Vector2(12, 4) * s, c + Vector2(16, 14) * s, c + Vector2(4, 10) * s, c + Vector2(-4, 10) * s, c + Vector2(-16, 14) * s, c + Vector2(-12, 4) * s]), cor)
				ci.draw_circle(c + Vector2(0, -5) * s, 4 * s, cor.lightened(0.15))
				return
			if id == "pedra":
				for k in 3:
					var o := c + Vector2(-7 + k * 7, 4 - (k % 2) * 9) * s
					circulo(ci, o, 7 * s, cor.darkened(0.15 * k))
					ci.draw_circle(o + Vector2(-2, -2) * s, 2.5 * s, cor.lightened(0.25))
				return
			if id == "escama":
				for k in 3:
					var o := c + Vector2(-6 + k * 6, -2 + (k % 2) * 6) * s
					poligono(ci, PackedVector2Array([o + Vector2(0, -8) * s, o + Vector2(7, 0) * s, o + Vector2(0, 8) * s, o + Vector2(-7, 0) * s]), cor)
					ci.draw_line(o + Vector2(0, -6) * s, o + Vector2(0, 6) * s, Color(1, 1, 1, 0.5), 1.0 * s)
				return
			if id == "osso":
				ci.draw_line(c + Vector2(-10, 10) * s, c + Vector2(10, -10) * s, cor, 5 * s)
				for p: Vector2 in [Vector2(-12, 8), Vector2(-8, 12), Vector2(12, -8), Vector2(8, -12)]:
					circulo(ci, c + p * s, 4 * s, cor)
			else:
				ci.draw_circle(c, 15 * s * (0.8 + 0.2 * pulso(t)), Color(cor, 0.25))
				circulo(ci, c, 8 * s, Color(1, 0.45, 0.12))
				ci.draw_circle(c, 4 * s, Color(1, 0.9, 0.5))


# =====================================================================
# monstros
# =====================================================================

## anim: t, passo, estado, progresso (0..1 do aviso de ataque), furioso, flash, raio
## Versão de gelo dos desenhos (monstros da Ilha Gélida): troca as cores principais.
static var gelo := false

static func monstro(ci: CanvasItem, tipo: String, anim: Dictionary) -> void:
	gelo = tipo in ["lobo_glacial", "yeti", "minotauro_gelo", "golem_cristal", "gargula_gelo", "lich_gelo", "dragao_gelo"]
	if gelo:
		# aura fria em volta
		var rr := float(anim.get("raio", 20.0))
		ci.draw_circle(Vector2.ZERO, rr * 1.35, Color(0.6, 0.85, 1.0, 0.07 + 0.04 * pulso(float(anim.get("t", 0.0)), 2.0)))
	match tipo:
		"lobo_glacial":
			_lobo(ci, anim)
		"yeti":
			_urso(ci, anim)
		"minotauro_gelo":
			_minotauro(ci, anim)
		"golem_cristal":
			_golem(ci, anim)
		"gargula_gelo":
			_gargula(ci, anim)
		"lich_gelo":
			_lich(ci, anim)
		"dragao_gelo":
			_dragao(ci, anim)
		"caranguejo_uca":
			_caranguejo(ci, anim, "uca")
		"guaiamum":
			_caranguejo(ci, anim, "guaiamum")
		"caranguejo_rei":
			_caranguejo(ci, anim, "rei")
		"jacare_papo":
			_jacare(ci, anim)
		"homem_caranguejo":
			_homem_caranguejo(ci, anim)
		"perna_cabeluda":
			_perna_cabeluda(ci, anim)
		"bode_sertao":
			_bode(ci, anim)
		"cangaceiro":
			_cangaceiro(ci, anim)
		"lobo_guara":
			var a2 := anim.duplicate()
			a2["raio"] = float(anim.get("raio", 19.0)) * 0.72   # o desenho do lobo é maior que o raio
			_lobo(ci, a2, false, true)
		"carranca":
			_carranca(ci, anim)
		"tatu_ferro":
			_tatu_ferro(ci, anim)
		"onca_pintada":
			_onca(ci, anim)
		"minerador":
			_minerador(ci, anim)
		"mula_sem_cabeca":
			_mula(ci, anim)
		"saci":
			_saci(ci, anim)
		"alma_penada":
			_alma_penada(ci, anim)
		"pisadeira":
			_pisadeira(ci, anim)
		"garimpeiro":
			_garimpeiro(ci, anim)
		"curupira":
			_curupira(ci, anim)
		"caipora":
			_caipora(ci, anim)
		"lobo", "lobo_sombrio":
			_lobo(ci, anim, tipo == "lobo_sombrio")
		"golem":
			_golem(ci, anim)
		"brutamontes":
			_golem(ci, anim, true)
		"lagarto_guerreiro":
			_lagarto(ci, anim, false)
		"xama_lagarto":
			_lagarto(ci, anim, true)
		"serpente":
			_serpente(ci, anim)
		"vigia_arcano":
			_vigia(ci, anim)
		"dragao_jovem":
			_dragao(ci, anim)
		"lich":
			_lich(ci, anim)
		"aranha":
			_aranha(ci, anim)
		"javali":
			_javali(ci, anim)
		"urso":
			_urso(ci, anim)
		"homem_peixe":
			_homem_peixe(ci, anim)
		"ent":
			_ent(ci, anim)
		"minotauro":
			_minotauro(ci, anim)
		"gargula":
			_gargula(ci, anim)
		"ceifador":
			_espectro(ci, anim, true)
		"esqueleto":
			_esqueleto(ci, anim)
		"espectro":
			_espectro(ci, anim, false)
		"troll":
			_troll(ci, anim)
		"guardiao":
			_guardiao(ci, anim)
	if anim.get("flash", false):
		ci.draw_circle(Vector2.ZERO, float(anim.get("raio", 14.0)) * 1.2, Color(1, 1, 1, 0.6))


## Ângulo da arma do monstro: levanta durante o aviso e golpeia depois.
static func _angulo_golpe(anim: Dictionary, repouso: float, erguido: float, golpe: float) -> float:
	match String(anim.get("estado", "")):
		"preparar":
			return lerpf(repouso, erguido, ease(float(anim.get("progresso", 0.0)), 0.4))
		"recuperar":
			return golpe
	return repouso


static func _olho_aceso(anim: Dictionary) -> bool:
	return String(anim.get("estado", "parado")) != "parado"


static func _lobo(ci: CanvasItem, anim: Dictionary, sombrio: bool = false, guara: bool = false) -> void:
	# Visto de cima, virado para +X. Silhueta de lobo: patas para fora do corpo, peito largo e cintura fina,
	# juba no pescoço, cabeça em cunha com focinho comprido, orelhas pequenas em pé e rabo peludo que abana.
	var e: float = float(anim.get("raio", 13.0)) / 13.0
	var t: float = anim.get("t", 0.0)
	var passo: float = anim.get("passo", 0.0)
	var estado := String(anim.get("estado", ""))
	var cor := Color(0.55, 0.55, 0.58) if not sombrio else Color(0.22, 0.18, 0.29)
	if gelo:
		cor = Color(0.8, 0.88, 0.96)
	if guara:
		cor = Color(0.82, 0.42, 0.16)   # lobo-guará: ruivo, com "meias" pretas e crina preta
	var escura := cor.darkened(0.38)
	var clara := cor.lightened(0.28)
	var pernas := Color(0.1, 0.08, 0.07) if guara else escura
	if sombrio:
		# fumaça escura saindo do corpo
		for k in 4:
			var fase := fmod(t * 0.8 + k * 0.25, 1.0)
			ci.draw_circle(Vector2(-12 - fase * 16, (k - 1.5) * 4) * e, 4.5 * e * (1.0 - fase), Color(0.35, 0.2, 0.5, 0.4 * (1.0 - fase)))
	# patas: só a ponta aparece para fora do corpo (passada alternada)
	var p := sin(passo) * 3.5
	for pata: Vector2 in [Vector2(6 + p, 8.4), Vector2(6 - p, -8.4), Vector2(-8 - p, 7.6), Vector2(-8 + p, -7.6)]:
		var base := Vector2(pata.x, pata.y * 0.45) * e
		var ponta_pata := pata * e * (1.25 if guara else 1.0)   # o guará tem pernas compridas
		if not economico:
			ci.draw_line(base, ponta_pata, CONTORNO, 4.6 * e)
		ci.draw_line(base, ponta_pata, pernas, 3.0 * e)
		oval(ci, ponta_pata + Vector2(1.0, 0) * e, (1.7 if guara else 2.5) * e, (1.4 if guara else 1.9) * e, pernas)
	# rabo peludo: bolinhas ao longo de uma curva que abana (grosso no meio), ponta clara
	var abana := sin(t * 8.0) * 5.5
	var pontos_rabo: Array = []
	for i in 8:
		var u := i / 7.0
		pontos_rabo.append([Vector2(-10.5 - u * 11.5, abana * u * u) * e, (2.0 + 2.6 * sin(PI * (0.25 + u * 0.75))) * e])
	if not economico:
		for pr in pontos_rabo:
			ci.draw_circle(pr[0], pr[1] + 1.2 * e, CONTORNO)
	for pr in pontos_rabo:
		ci.draw_circle(pr[0], pr[1], escura)
	var ponta_rabo := Color(0.95, 0.93, 0.88) if guara else clara
	ci.draw_circle(pontos_rabo[6][0], pontos_rabo[6][1] * 0.8, ponta_rabo)
	ci.draw_circle(pontos_rabo[7][0], pontos_rabo[7][1] * 0.9, ponta_rabo)
	# corpo comprido: quadril atrás, peito na frente
	oval(ci, Vector2(-5, 0) * e, 6.8 * e, 5.4 * e, cor)
	oval(ci, Vector2(3, 0) * e, 7.2 * e, 6.4 * e, cor)
	if not economico:
		ci.draw_colored_polygon(elipse(Vector2(-5, 0) * e, Vector2(6.6, 0) * e, Vector2(0, 5.2) * e), cor)
	# sela escura no lombo e listra da espinha
	ci.draw_colored_polygon(elipse(Vector2(-2, 0) * e, Vector2(7.5, 0) * e, Vector2(0, 3.0) * e), escura)
	ci.draw_line(Vector2(-11, 0) * e, Vector2(5, 0) * e, escura.darkened(0.25), 1.3 * e)
	# juba do pescoço: tufos claros mais largos que o corpo
	var juba := PackedVector2Array()
	for k in 15:
		var ang := -PI * 0.5 + k * PI / 14.0
		var r := (7.8 if k % 2 == 0 else 6.8) * e
		juba.append(Vector2(8.0, 0) * e + Vector2(-cos(ang) * 0.6, sin(ang)) * r)
	if not economico:
		ci.draw_polyline(juba, CONTORNO, 2.0 * e)
	juba.append(Vector2(10.0, 0) * e)
	ci.draw_colored_polygon(juba, Color(0.12, 0.09, 0.07) if guara else clara.darkened(0.12))
	# cabeça em cunha
	var bote := 0.0
	if estado == "preparar":
		bote = -2.0 * float(anim.get("progresso", 0.0))
	var cab := Vector2(12.0 + bote, 0) * e
	var boca_aberta := estado == "recuperar" or (estado == "preparar" and float(anim.get("progresso", 0.0)) > 0.6)
	circulo(ci, cab, 5.8 * e, cor)
	# orelhas pontudas em pé no alto da cabeça (por cima do crânio, pontas para fora)
	var orelha := 1.45 if guara else 1.0   # orelhas grandes do guará
	for s: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([cab + Vector2(-2.8, 0.8 * s) * e, cab + Vector2(-2.2 * orelha, 6.4 * s * orelha) * e, cab + Vector2(1.4, 2.6 * s) * e]), escura)
		ci.draw_colored_polygon(PackedVector2Array([cab + Vector2(-1.9, 1.7 * s) * e, cab + Vector2(-1.7, 4.9 * s) * e, cab + Vector2(0.4, 2.6 * s) * e]), Color(0.78, 0.58, 0.58) if not sombrio else Color(0.5, 0.3, 0.6))
	if boca_aberta:
		# mandíbulas abertas com dentes
		for s: float in [-1.0, 1.0]:
			poligono(ci, PackedVector2Array([cab + Vector2(2.5, 1.0 * s) * e, cab + Vector2(11.5, 4.2 * s) * e, cab + Vector2(11, 2.4 * s) * e, cab + Vector2(3.5, -1.5 * s) * e]), cor)
			ci.draw_line(cab + Vector2(6, 1.6 * s) * e, cab + Vector2(10, 2.8 * s) * e, Color(0.95, 0.93, 0.85), 1.1 * e)
		ci.draw_circle(cab + Vector2(6.5, 0) * e, 1.8 * e, Color(0.6, 0.1, 0.1))
	else:
		# focinho comprido e mais claro, com o nariz na ponta
		var focinho := PackedVector2Array([cab + Vector2(1.5, -3.6) * e, cab + Vector2(8.5, -2.0) * e, cab + Vector2(10.5, -0.9) * e,
			cab + Vector2(10.5, 0.9) * e, cab + Vector2(8.5, 2.0) * e, cab + Vector2(1.5, 3.6) * e])
		poligono(ci, focinho, cor)
		ci.draw_colored_polygon(PackedVector2Array([cab + Vector2(3, -1.6) * e, cab + Vector2(9.5, -0.8) * e, cab + Vector2(9.5, 0.8) * e, cab + Vector2(3, 1.6) * e]), clara)
		oval(ci, cab + Vector2(10.4, 0) * e, 1.5 * e, 1.7 * e, CONTORNO, false)
	# olhos (amarelos; vermelhos quando ataca; roxos no sombrio)
	var olho := Color(1, 0.25, 0.15) if _olho_aceso(anim) else Color(0.95, 0.8, 0.25)
	if sombrio:
		olho = Color(0.8, 0.45, 1.0)
		ci.draw_circle(cab + Vector2(2.6, -2.3) * e, 2.8 * e, Color(olho, 0.3))
		ci.draw_circle(cab + Vector2(2.6, 2.3) * e, 2.8 * e, Color(olho, 0.3))
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(cab + Vector2(2.6, 2.3 * s) * e, 1.25 * e, olho)
		ci.draw_circle(cab + Vector2(3.0, 2.3 * s) * e, 0.55 * e, CONTORNO)


static func _esqueleto(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 14.0)) / 14.0
	var t: float = anim.get("t", 0.0)
	var osso := Color(0.88, 0.86, 0.78)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	oval(ci, Vector2(p + 1, 5.5) * e, 4 * e, 2.6 * e, osso.darkened(0.15))
	oval(ci, Vector2(-p + 1, -5.5) * e, 4 * e, 2.6 * e, osso.darkened(0.15))
	# tanga rasgada
	poligono(ci, PackedVector2Array([Vector2(3, -8) * e, Vector2(3, 8) * e, Vector2(-6, 9) * e, Vector2(-9, 5) * e, Vector2(-7, 1) * e, Vector2(-10, -3) * e, Vector2(-6, -9) * e]), Color(0.32, 0.22, 0.15))
	# costelas
	oval(ci, Vector2(-1, 0) * e, 7 * e, 10.5 * e, osso)
	ci.draw_line(Vector2(-8, 0) * e, Vector2(5, 0) * e, osso.darkened(0.35), 2 * e)
	for x: float in [-4.0, -0.5, 3.0]:
		ci.draw_line(Vector2(x, -8) * e, Vector2(x, 8) * e, osso.darkened(0.4), 1.2 * e)
	# espada enferrujada (direita) e escudo de madeira (esquerda)
	var a := _angulo_golpe(anim, deg_to_rad(70), deg_to_rad(135), deg_to_rad(-60))
	var mao := Vector2.from_angle(a) * 13.0 * e
	ci.draw_line(Vector2(0, 9) * e, mao, osso, 1.6 * e)
	espada(ci, mao, Vector2.from_angle(a - deg_to_rad(65) if String(anim.get("estado", "")) != "recuperar" else a), 17.0 * e, e, Color(0.6, 0.45, 0.35), Color(0.35, 0.25, 0.18), false, t)
	circulo(ci, mao, 2.6 * e, osso)
	ci.draw_line(Vector2(0, -9) * e, Vector2(7, -11) * e, osso, 1.6 * e)
	poligono(ci, elipse(Vector2(9, -12) * e, Vector2.from_angle(-0.35) * 3.8 * e, Vector2.from_angle(-0.35).orthogonal() * 9 * e), Color(0.45, 0.3, 0.18))
	ci.draw_circle(Vector2(10, -12.5) * e, 2 * e, Color(0.5, 0.5, 0.55))
	# crânio
	circulo(ci, Vector2(4, 0) * e, 7 * e, osso)
	ci.draw_circle(Vector2(7, -2.8) * e, 2.1 * e, CONTORNO)
	ci.draw_circle(Vector2(7, 2.8) * e, 2.1 * e, CONTORNO)
	if _olho_aceso(anim):
		ci.draw_circle(Vector2(7.3, -2.8) * e, 1.0 * e, Color(1, 0.3, 0.2))
		ci.draw_circle(Vector2(7.3, 2.8) * e, 1.0 * e, Color(1, 0.3, 0.2))
	ci.draw_line(Vector2(10.5, -2) * e, Vector2(10.5, 2) * e, CONTORNO, 1.2 * e)


static func _espectro(ci: CanvasItem, anim: Dictionary, ceifador: bool = false) -> void:
	var e: float = float(anim.get("raio", 15.0)) / 15.0
	var t: float = anim.get("t", 0.0)
	var cor := Color(0.5, 0.62, 0.82, 0.78) if not ceifador else Color(0.22, 0.08, 0.12, 0.92)
	# manto que se desfaz em fumaça
	var cima := PackedVector2Array()
	var baixo := PackedVector2Array()
	var n := 10
	for i in n + 1:
		var u := float(i) / n
		var x := (4.0 - u * 28.0) * e
		var w := (11.0 * (1.0 - u * 0.75) + sin(t * 6.0 + u * 9.0) * 1.6) * e
		cima.append(Vector2(x, -w))
		baixo.append(Vector2(x, w))
	var corpo := PackedVector2Array()
	for i in 9:
		corpo.append(Vector2(4, 0) * e + Vector2.from_angle(-PI / 2 + PI * i / 8.0) * 11.0 * e)
	cima.reverse()
	corpo.append_array(baixo)
	corpo.append_array(cima)
	poligono(ci, corpo, cor)
	for k in 3:
		var fase := fmod(t * 0.5 + k / 3.0, 1.0)
		ci.draw_circle(Vector2(-24 - fase * 12, (k - 1) * 5) * e, 3 * e * (1.0 - fase), Color(cor, 0.5 * (1.0 - fase)))
	# foice
	var a := _angulo_golpe(anim, deg_to_rad(40), deg_to_rad(120), deg_to_rad(-70))
	var mao := Vector2(3, 11) * e
	var dir := Vector2.from_angle(a)
	var ponta := mao + dir * 24 * e
	ci.draw_line(mao - dir * 8 * e, ponta, CONTORNO, 3.4 * e)
	ci.draw_line(mao - dir * 8 * e, ponta, Color(0.28, 0.25, 0.3), 2.2 * e)
	var lamina := PackedVector2Array()
	var perp := -dir.orthogonal()
	for i in 7:
		var u := i / 6.0
		lamina.append(ponta + perp * u * 22 * e - dir * sin(u * PI * 0.9) * 9 * e)
	for i in range(6, -1, -1):
		var u := i / 6.0
		lamina.append(ponta + perp * u * 19 * e - dir * sin(u * PI * 0.9) * 4 * e)
	poligono(ci, lamina, Color(0.75, 0.82, 0.92) if not ceifador else Color(0.85, 0.3, 0.3))
	circulo(ci, mao, 2.8 * e, Color(0.8, 0.88, 1.0, 0.8))
	circulo(ci, Vector2(6, -10) * e, 2.8 * e, Color(0.8, 0.88, 1.0, 0.8))
	# capuz e olhos
	ci.draw_circle(Vector2(7, 0) * e, 6 * e, Color(0.03, 0.03, 0.08, 0.95))
	var brilho := 0.7 + 0.3 * pulso(t, 6.0)
	var cor_olho := Color(0.5, 0.95, 1.0, brilho) if _olho_aceso(anim) else Color(0.5, 0.7, 0.9, 0.6)
	if ceifador:
		cor_olho = Color(1.0, 0.2, 0.15, brilho)
		# coroa de ossos no capuz
		for k in 5:
			var ang_osso := PI * 0.6 + k * PI * 0.2
			ci.draw_circle(Vector2(4, 0) * e + Vector2.from_angle(ang_osso) * 10.5 * e, 1.8 * e, Color(0.9, 0.86, 0.75))
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(Vector2(9, 2.5 * s) * e, 3.5 * e, Color(cor_olho, 0.25))
		ci.draw_circle(Vector2(9, 2.5 * s) * e, 1.6 * e, cor_olho)


static func _troll(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 23.0)) / 23.0
	var t: float = anim.get("t", 0.0)
	var cor := Color(0.42, 0.5, 0.36)
	var p := sin(float(anim.get("passo", 0.0))) * 5.0
	oval(ci, Vector2(p + 2, 12) * e, 7 * e, 5 * e, cor.darkened(0.3))
	oval(ci, Vector2(-p + 2, -12) * e, 7 * e, 5 * e, cor.darkened(0.3))
	circulo(ci, Vector2.ZERO, 17 * e, cor)
	ci.draw_colored_polygon(elipse(Vector2(5, 0) * e, Vector2(7, 0) * e, Vector2(0, 11) * e), cor.lightened(0.12))
	# tanga e cinto de couro
	ci.draw_arc(Vector2.ZERO, 14.5 * e, deg_to_rad(100), deg_to_rad(260), 16, Color(0.35, 0.24, 0.14), 5 * e, true)
	ci.draw_circle(Vector2(-14.5, 0) * e, 2.4 * e, Color(0.7, 0.65, 0.5))
	# porrete
	var a := _angulo_golpe(anim, deg_to_rad(35), deg_to_rad(165), deg_to_rad(-25))
	var mao := Vector2(4, 17) * e + Vector2.from_angle(a) * 3 * e
	var dir := Vector2.from_angle(a)
	var perp := dir.orthogonal()
	var fim := mao + dir * 32 * e
	poligono(ci, PackedVector2Array([mao + perp * 2.5 * e, fim + perp * 7 * e, fim + dir * 3 * e, fim - perp * 7 * e, mao - perp * 2.5 * e]), Color(0.45, 0.3, 0.17))
	for k: float in [0.55, 0.8]:
		ci.draw_circle(mao + dir * 32 * k * e + perp * 4 * e, 1.8 * e, Color(0.3, 0.2, 0.1))
		ci.draw_circle(mao + dir * 32 * k * e - perp * 3 * e, 1.5 * e, Color(0.3, 0.2, 0.1))
	circulo(ci, mao, 6 * e, cor)
	circulo(ci, Vector2(8, -17) * e, 6 * e, cor)
	# cabeça com presas
	var cab := Vector2(15, 0) * e
	circulo(ci, cab, 9 * e, cor.darkened(0.08))
	ci.draw_arc(cab + Vector2(2, 0) * e, 6 * e, -1.0, 1.0, 10, cor.darkened(0.35), 2.4 * e, true)
	for s: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([cab + Vector2(6, 2 * s) * e, cab + Vector2(6, 5 * s) * e, cab + Vector2(12, 4.5 * s) * e]), Color(0.92, 0.88, 0.75))
		ci.draw_circle(cab + Vector2(5, 3.2 * s) * e, 1.5 * e, Color(1, 0.75, 0.2) if _olho_aceso(anim) else CONTORNO)


static func _guardiao(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 40.0)) / 40.0
	var t: float = anim.get("t", 0.0)
	var furioso: bool = anim.get("furioso", false)
	var ferro := Color(0.24, 0.22, 0.25)
	var brasa := Color(1.0, 0.45, 0.15, 0.55 + 0.45 * pulso(t, 7.0 if furioso else 3.0))
	# manto de brasas
	var onda := sin(t * 3.0) * 4.0
	poligono(ci, PackedVector2Array([Vector2(-4, -27) * e, Vector2(-4, 27) * e, Vector2(-44, 32 + onda) * e, Vector2(-54, 10) * e, Vector2(-56 - onda, -6) * e, Vector2(-44, -32 - onda) * e]), Color(0.35, 0.08, 0.06))
	for k in 6:
		var fase := fmod(t * 0.6 + k / 6.0, 1.0)
		ci.draw_circle(Vector2(-30 - fase * 34, -22 + k * 9) * e, 2.6 * e * (1.0 - fase), Color(1, 0.5, 0.15, 1.0 - fase))
	# pés
	var p := sin(float(anim.get("passo", 0.0))) * 6.0
	oval(ci, Vector2(p + 4, 16) * e, 10 * e, 7 * e, ferro.darkened(0.2))
	oval(ci, Vector2(-p + 4, -16) * e, 10 * e, 7 * e, ferro.darkened(0.2))
	# corpo com rachaduras de fogo
	oval(ci, Vector2.ZERO, 20 * e, 29 * e, ferro)
	ci.draw_polyline(PackedVector2Array([Vector2(-12, -18) * e, Vector2(-3, -8) * e, Vector2(-8, 3) * e, Vector2(2, 12) * e, Vector2(-3, 22) * e]), brasa, 3 * e, true)
	ci.draw_polyline(PackedVector2Array([Vector2(10, -20) * e, Vector2(4, -10) * e, Vector2(12, -2) * e]), brasa, 2.4 * e, true)
	# ombreiras com espinhos
	for s: float in [-1.0, 1.0]:
		circulo(ci, Vector2(0, 28 * s) * e, 12 * e, ferro.lightened(0.08))
		ci.draw_arc(Vector2(0, 28 * s) * e, 8 * e, 0, TAU, 16, ferro.darkened(0.3), 2 * e, true)
		for k in 3:
			var ang := (-0.6 + k * 0.6) * s + PI / 2 * s
			var base := Vector2(0, 28 * s) * e + Vector2.from_angle(ang) * 11 * e
			poligono(ci, PackedVector2Array([base + Vector2.from_angle(ang + 1.4) * 3.5 * e, base + Vector2.from_angle(ang) * 10 * e, base + Vector2.from_angle(ang - 1.4) * 3.5 * e]), Color(0.42, 0.4, 0.43))
	# martelo de duas mãos
	var pancada := String(anim.get("ataque", "")) == "pancada"
	var a := _angulo_golpe(anim, deg_to_rad(25), deg_to_rad(170) if not pancada else deg_to_rad(180), deg_to_rad(-15))
	var comp := 62.0
	if pancada and String(anim.get("estado", "")) == "preparar":
		comp *= 1.0 - 0.45 * float(anim.get("progresso", 0.0))  # erguido acima da cabeça
	var dir := Vector2.from_angle(a)
	var perp := dir.orthogonal()
	var mao := Vector2(14, 14) * e
	var cabo_fim := mao + dir * comp * e
	ci.draw_line(mao - dir * 10 * e, cabo_fim, CONTORNO, 7 * e)
	ci.draw_line(mao - dir * 10 * e, cabo_fim, Color(0.3, 0.22, 0.16), 5 * e)
	var cab := PackedVector2Array([cabo_fim - perp * 17 * e - dir * 7 * e, cabo_fim + perp * 17 * e - dir * 7 * e, cabo_fim + perp * 17 * e + dir * 9 * e, cabo_fim - perp * 17 * e + dir * 9 * e])
	poligono(ci, cab, ferro.lightened(0.12))
	ci.draw_line(cabo_fim - perp * 12 * e + dir, cabo_fim + perp * 12 * e + dir, brasa, 3.5 * e)
	if pancada and String(anim.get("estado", "")) == "preparar":
		ci.draw_circle(cabo_fim, 18 * e * float(anim.get("progresso", 0.0)), Color(1, 0.5, 0.15, 0.35))
	circulo(ci, mao, 7 * e, ferro.lightened(0.15))
	circulo(ci, mao + dir * 14 * e, 7 * e, ferro.lightened(0.15))
	# cabeça com coroa de chifres
	var h := Vector2(10, 0) * e
	for k in 7:
		var ang := PI * 0.55 + k * (PI * 0.9 / 6.0)
		var base := h + Vector2.from_angle(ang) * 12 * e
		poligono(ci, PackedVector2Array([base + Vector2.from_angle(ang + 1.3) * 3 * e, base + Vector2.from_angle(ang) * 9 * e, base + Vector2.from_angle(ang - 1.3) * 3 * e]), Color(0.75, 0.7, 0.62))
		ci.draw_circle(base + Vector2.from_angle(ang) * 8 * e, 1.5 * e, brasa)
	circulo(ci, h, 14 * e, ferro.lightened(0.05))
	ci.draw_line(h + Vector2(-12, 0) * e, h + Vector2(6, 0) * e, ferro.darkened(0.3), 3 * e)
	var olho := Color(1, 0.75, 0.3) if not furioso else Color(1, 0.3, 0.1)
	ci.draw_line(h + Vector2(11, -6) * e, h + Vector2(11, 6) * e, Color(olho, 0.4), 7 * e)
	ci.draw_line(h + Vector2(11, -6) * e, h + Vector2(11, 6) * e, olho, 3 * e)


static func _golem(ci: CanvasItem, anim: Dictionary, lava: bool = false) -> void:
	var e: float = float(anim.get("raio", 30.0)) / 30.0
	var t: float = anim.get("t", 0.0)
	var pedra := Color(0.3, 0.27, 0.27) if not lava else Color(0.22, 0.14, 0.12)
	var brasa := Color(1.0, 0.45, 0.15, 0.6 + 0.4 * pulso(t, 2.5))
	if gelo:
		pedra = Color(0.42, 0.52, 0.78)
		brasa = Color(0.7, 0.95, 1.0, 0.7 + 0.3 * pulso(t, 2.5))
	if lava:
		# calor saindo do corpo
		ci.draw_circle(Vector2.ZERO, 30 * e, Color(1, 0.35, 0.1, 0.08 + 0.05 * pulso(t, 3.0)))
		brasa = Color(1.0, 0.6, 0.15, 0.85 + 0.15 * pulso(t, 4.0))
	var p := sin(float(anim.get("passo", 0.0))) * 5.0
	# pés de pedra
	for s: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([Vector2(p * s - 6, 13 * s) * e, Vector2(p * s + 8, 11 * s) * e, Vector2(p * s + 9, 19 * s) * e, Vector2(p * s - 5, 21 * s) * e]), pedra.darkened(0.25))
	# corpo: blocos de pedra empilhados
	var corpo := PackedVector2Array([Vector2(-16, -14), Vector2(-6, -21), Vector2(10, -19), Vector2(18, -8), Vector2(17, 9), Vector2(8, 20), Vector2(-8, 21), Vector2(-17, 10)])
	for i in corpo.size():
		corpo[i] *= e
	poligono(ci, corpo, pedra)
	ci.draw_polyline(PackedVector2Array([Vector2(-12, -10) * e, Vector2(-3, -3) * e, Vector2(-8, 6) * e, Vector2(2, 14) * e]), brasa, 2.6 * e, true)
	ci.draw_polyline(PackedVector2Array([Vector2(6, -14) * e, Vector2(2, -6) * e, Vector2(9, 2) * e]), brasa, 2.0 * e, true)
	ci.draw_circle(Vector2(-2, 0) * e, 5 * e, Color(brasa, 0.25))
	ci.draw_circle(Vector2(-2, 0) * e, 2.5 * e, brasa)
	# braços: o direito vira o punho que bate
	var a := _angulo_golpe(anim, deg_to_rad(55), deg_to_rad(130), deg_to_rad(5))
	var pancada := String(anim.get("ataque", "")) == "pancada" and String(anim.get("estado", "")) == "preparar"
	var punho_d := Vector2.from_angle(a) * 24.0 * e
	if pancada:
		punho_d = Vector2(-4, 12) * e  # ergue os dois punhos acima da cabeça
	var punho_e := Vector2(10, -24) * e if not pancada else Vector2(-4, -12) * e
	for punho: Vector2 in [punho_d, punho_e]:
		poligono(ci, elipse(punho, Vector2(9, 0) * e, Vector2(0, 8) * e, 7), pedra.lightened(0.08))
		ci.draw_line(punho + Vector2(-3, -3) * e, punho + Vector2(3, 2) * e, brasa, 1.5 * e)
	if pancada:
		ci.draw_circle(Vector2(-4, 0) * e, 22 * e * float(anim.get("progresso", 0.0)), Color(1, 0.5, 0.15, 0.3))
	# cabeça pequena afundada nos ombros
	var h := Vector2(12, 0) * e
	poligono(ci, PackedVector2Array([h + Vector2(-6, -7) * e, h + Vector2(5, -6) * e, h + Vector2(7, 0) * e, h + Vector2(5, 6) * e, h + Vector2(-6, 7) * e]), pedra.lightened(0.05))
	var olho := Color(1, 0.65, 0.2) if _olho_aceso(anim) else Color(0.6, 0.35, 0.15)
	ci.draw_line(h + Vector2(4, -4) * e, h + Vector2(4, -1) * e, olho, 2.5 * e)
	ci.draw_line(h + Vector2(4, 1) * e, h + Vector2(4, 4) * e, olho, 2.5 * e)


static func _aranha(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 20.0)) / 20.0
	var t: float = anim.get("t", 0.0)
	var corpo := Color(0.3, 0.2, 0.16)
	var passo: float = anim.get("passo", 0.0)
	# 8 patas articuladas
	for lado: float in [-1.0, 1.0]:
		for k in 4:
			var fase := sin(passo * 1.6 + k * 1.3 + (0.0 if lado > 0 else PI)) * 0.18
			var raiz := Vector2(3 - k * 3, 4 * lado) * e
			# patas abertas para o lado: a da frente aponta para frente, a de trás para trás
			var a := (deg_to_rad(40.0 + k * 33.0) + fase) * lado
			var joelho := raiz + Vector2.from_angle(a) * 13 * e
			var pe := joelho + Vector2.from_angle(a + 0.55 * lado) * 12 * e
			ci.draw_polyline(PackedVector2Array([raiz, joelho, pe]), CONTORNO, 4.2 * e, true)
			ci.draw_polyline(PackedVector2Array([raiz, joelho, pe]), corpo.lightened(0.1), 2.6 * e, true)
	# abdômen com marca de brasa
	oval(ci, Vector2(-12, 0) * e, 12 * e, 10 * e, corpo)
	var brasa := Color(1, 0.5, 0.15, 0.6 + 0.4 * pulso(t, 3.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-17, 0) * e, Vector2(-12, -4) * e, Vector2(-7, 0) * e, Vector2(-12, 4) * e]), brasa)
	# cabeça e presas
	oval(ci, Vector2(4, 0) * e, 7 * e, 6.5 * e, corpo.lightened(0.08))
	var mordida := 0.0
	if String(anim.get("estado", "")) == "preparar":
		mordida = float(anim.get("progresso", 0.0)) * 2.0
	for lado: float in [-1.0, 1.0]:
		ci.draw_line(Vector2(9, 2.5 * lado) * e, Vector2(14, (3 + mordida) * lado) * e, Color(0.9, 0.85, 0.7), 2.2 * e)
	# vários olhos
	var olho := Color(1, 0.3, 0.15) if _olho_aceso(anim) else Color(0.7, 0.4, 0.2)
	for p: Vector2 in [Vector2(8, -2), Vector2(8, 2), Vector2(6.5, -3.5), Vector2(6.5, 3.5), Vector2(9.5, 0)]:
		ci.draw_circle(p * e, 1.1 * e, olho)


static func _minotauro(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 22.0)) / 22.0
	var t: float = anim.get("t", 0.0)
	var pelo := Color(0.28, 0.2, 0.16) if not gelo else Color(0.45, 0.58, 0.75)
	var p := sin(float(anim.get("passo", 0.0))) * 5.0
	# cascos
	oval(ci, Vector2(p + 2, 10) * e, 6 * e, 4.5 * e, Color(0.12, 0.1, 0.1))
	oval(ci, Vector2(-p + 2, -10) * e, 6 * e, 4.5 * e, Color(0.12, 0.1, 0.1))
	# corpo musculoso com tanga
	oval(ci, Vector2.ZERO, 14 * e, 19 * e, pelo)
	ci.draw_arc(Vector2.ZERO, 12 * e, deg_to_rad(110), deg_to_rad(250), 12, Color(0.45, 0.12, 0.1), 5 * e, true)
	ci.draw_colored_polygon(elipse(Vector2(4, 0) * e, Vector2(6, 0) * e, Vector2(0, 10) * e), pelo.lightened(0.1))
	# braços; durante a investida abaixa a cabeça
	var investindo := String(anim.get("estado", "")) == "preparar"
	circulo(ci, Vector2(6, 18) * e, 5.5 * e, pelo)
	circulo(ci, Vector2(6, -18) * e, 5.5 * e, pelo)
	var h := Vector2(16 + (4.0 * float(anim.get("progresso", 0.0)) if investindo else 0.0), 0) * e
	# chifres grandes
	for lado: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([h + Vector2(-2, 5 * lado) * e, h + Vector2(2, 15 * lado) * e, h + Vector2(10, 18 * lado) * e, h + Vector2(4, 12 * lado) * e, h + Vector2(3, 4 * lado) * e]), Color(0.88, 0.84, 0.72))
	circulo(ci, h, 9 * e, pelo.darkened(0.1))
	oval(ci, h + Vector2(7, 0) * e, 4.5 * e, 5 * e, pelo.lightened(0.15))
	ci.draw_arc(h + Vector2(10, 0) * e, 3 * e, -1.2, 1.2, 8, Color(0.85, 0.75, 0.3), 1.6 * e, true)  # argola no focinho
	var olho := Color(1, 0.25, 0.15) if _olho_aceso(anim) else CONTORNO
	ci.draw_circle(h + Vector2(3, -4) * e, 1.5 * e, olho)
	ci.draw_circle(h + Vector2(3, 4) * e, 1.5 * e, olho)
	if investindo:
		for k in 3:
			var fase := fmod(t * 3.0 + k * 0.33, 1.0)
			ci.draw_circle(Vector2(-18 - fase * 14, (k - 1) * 9) * e, 4 * e * (1.0 - fase), Color(0.6, 0.55, 0.5, 0.5 * (1.0 - fase)))


static func _gargula(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 22.0)) / 22.0
	var t: float = anim.get("t", 0.0)
	var pedra := Color(0.42, 0.42, 0.45) if not gelo else Color(0.55, 0.66, 0.8)
	# asas de pedra que batem devagar
	var bate := sin(t * 4.0) * 0.15
	for lado: float in [-1.0, 1.0]:
		var raiz := Vector2(-2, 9 * lado) * e
		var pts := PackedVector2Array([raiz])
		for k in 5:
			# asa aberta para trás e para o lado
			var ang_asa := PI - (0.35 + bate + k * 0.32) * lado
			pts.append(raiz + Vector2.from_angle(ang_asa) * (26 - absf(k - 2) * 4) * e)
		poligono(ci, pts, pedra.darkened(0.2))
		for k in 3:
			ci.draw_line(raiz, pts[k + 1], pedra.darkened(0.4), 1.2 * e)
	# corpo agachado
	oval(ci, Vector2.ZERO, 12 * e, 13 * e, pedra)
	ci.draw_line(Vector2(-10, -4) * e, Vector2(-4, 3) * e, pedra.darkened(0.3), 1.4 * e)
	# garras
	var a := _angulo_golpe(anim, deg_to_rad(50), deg_to_rad(120), deg_to_rad(-20))
	var garra := Vector2.from_angle(a) * 16 * e
	circulo(ci, garra, 4.5 * e, pedra.lightened(0.08))
	for k in 3:
		ci.draw_line(garra, garra + Vector2.from_angle(a + (k - 1) * 0.4) * 7 * e, Color(0.85, 0.85, 0.8), 1.5 * e)
	circulo(ci, Vector2(8, -13) * e, 4.5 * e, pedra.lightened(0.08))
	# cabeça com chifres curtos e boca aberta
	var h := Vector2(11, 0) * e
	for lado: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([h + Vector2(-3, 4 * lado) * e, h + Vector2(-10, 9 * lado) * e, h + Vector2(-1, 7 * lado) * e]), pedra.darkened(0.15))
	circulo(ci, h, 7.5 * e, pedra.lightened(0.05))
	ci.draw_line(h + Vector2(5, -3) * e, h + Vector2(7, 0) * e, CONTORNO, 1.5 * e)
	ci.draw_line(h + Vector2(7, 0) * e, h + Vector2(5, 3) * e, CONTORNO, 1.5 * e)
	var olho := Color(1, 0.7, 0.2) if _olho_aceso(anim) else Color(0.3, 0.3, 0.32)
	ci.draw_circle(h + Vector2(2, -3) * e, 1.5 * e, olho)
	ci.draw_circle(h + Vector2(2, 3) * e, 1.5 * e, olho)


static func _peixe(ci: CanvasItem, c: Vector2, s: float, cor: Color) -> void:
	poligono(ci, PackedVector2Array([c + Vector2(8, 0) * s, c + Vector2(17, -8) * s, c + Vector2(15, 0) * s, c + Vector2(17, 8) * s]), cor.darkened(0.2))
	poligono(ci, elipse(c + Vector2(-3, 0) * s, Vector2(12, 0) * s, Vector2(0, 7) * s), cor)
	ci.draw_arc(c + Vector2(-1, 0) * s, 5 * s, -1.2, 1.2, 6, cor.darkened(0.3), 1.2 * s)
	ci.draw_circle(c + Vector2(-10, -2) * s, 1.6 * s, CONTORNO)
	poligono(ci, PackedVector2Array([c + Vector2(-4, -6) * s, c + Vector2(2, -11) * s, c + Vector2(4, -6) * s]), cor.darkened(0.15), false)


# ---------------- monstros do leste ----------------

static func _javali(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 15.0)) / 15.0
	var cor := Color(0.38, 0.28, 0.22)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	for pata: Vector2 in [Vector2(8 + p, 7), Vector2(8 - p, -7), Vector2(-8 - p, 7), Vector2(-8 + p, -7)]:
		oval(ci, pata * e, 3.2 * e, 2.6 * e, Color(0.15, 0.12, 0.1))
	oval(ci, Vector2.ZERO, 15 * e, 10 * e, cor)
	# crina eriçada
	for k in 6:
		ci.draw_line(Vector2(-10 + k * 4, 0) * e, Vector2(-12 + k * 4, 0) * e + Vector2(0, -3) * e, cor.darkened(0.4), 2.2 * e)
	var h := Vector2(14, 0) * e
	oval(ci, h, 7 * e, 7 * e, cor.darkened(0.08))
	oval(ci, h + Vector2(6, 0) * e, 3.5 * e, 4 * e, Color(0.6, 0.45, 0.4))
	ci.draw_circle(h + Vector2(8, -1.2) * e, 0.8 * e, CONTORNO)
	ci.draw_circle(h + Vector2(8, 1.2) * e, 0.8 * e, CONTORNO)
	for lado: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([h + Vector2(4, 3.5 * lado) * e, h + Vector2(4, 5.5 * lado) * e, h + Vector2(11, 7 * lado) * e]), Color(0.95, 0.92, 0.82))
		poligono(ci, PackedVector2Array([h + Vector2(-3, 4 * lado) * e, h + Vector2(-6, 8 * lado) * e, h + Vector2(0, 6 * lado) * e]), cor.darkened(0.2))
	var olho := Color(1, 0.3, 0.15) if _olho_aceso(anim) else CONTORNO
	ci.draw_circle(h + Vector2(2, -3) * e, 1.2 * e, olho)
	ci.draw_circle(h + Vector2(2, 3) * e, 1.2 * e, olho)


static func _urso(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 22.0)) / 22.0
	var cor := Color(0.32, 0.22, 0.15) if not gelo else Color(0.86, 0.88, 0.93)  # gelo = yeti
	var p := sin(float(anim.get("passo", 0.0))) * 5.0
	for pata: Vector2 in [Vector2(10 + p, 12), Vector2(10 - p, -12), Vector2(-10 - p, 12), Vector2(-10 + p, -12)]:
		oval(ci, pata * e, 6 * e, 5 * e, cor.darkened(0.2))
	# patada: a pata da frente direita levanta no aviso
	var a := _angulo_golpe(anim, deg_to_rad(40), deg_to_rad(95), deg_to_rad(-10))
	var garra := Vector2.from_angle(a) * 20 * e
	oval(ci, Vector2(-2, 0), 17 * e, 15 * e, cor)
	ci.draw_colored_polygon(elipse(Vector2(-4, 0) * e, Vector2(10, 0) * e, Vector2(0, 8) * e), cor.lightened(0.07))
	circulo(ci, garra, 6 * e, cor.darkened(0.1))
	for k in 3:
		ci.draw_line(garra, garra + Vector2.from_angle(a + (k - 1) * 0.35) * 7 * e, Color(0.9, 0.88, 0.8), 1.6 * e)
	var h := Vector2(16, 0) * e
	circulo(ci, h + Vector2(-3, -7) * e, 3.6 * e, cor.darkened(0.1))
	circulo(ci, h + Vector2(-3, 7) * e, 3.6 * e, cor.darkened(0.1))
	circulo(ci, h, 8.5 * e, cor)
	oval(ci, h + Vector2(6, 0) * e, 4 * e, 4 * e, Color(0.5, 0.38, 0.28))
	ci.draw_circle(h + Vector2(9, 0) * e, 1.8 * e, CONTORNO)
	var olho := Color(1, 0.4, 0.15) if _olho_aceso(anim) else CONTORNO
	ci.draw_circle(h + Vector2(2, -3.4) * e, 1.3 * e, olho)
	ci.draw_circle(h + Vector2(2, 3.4) * e, 1.3 * e, olho)


static func _homem_peixe(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 16.0)) / 16.0
	var t: float = anim.get("t", 0.0)
	var cor := Color(0.25, 0.5, 0.5)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	oval(ci, Vector2(p + 1, 6) * e, 5 * e, 3 * e, cor.darkened(0.3))
	oval(ci, Vector2(-p + 1, -6) * e, 5 * e, 3 * e, cor.darkened(0.3))
	# cauda/barbatana nas costas
	var onda := sin(t * 6.0) * 2.0
	poligono(ci, PackedVector2Array([Vector2(-8, -3) * e, Vector2(-19, -8 + onda) * e, Vector2(-16, 0) * e, Vector2(-19, 8 + onda) * e, Vector2(-8, 3) * e]), Color(0.4, 0.75, 0.7))
	oval(ci, Vector2.ZERO, 9 * e, 13 * e, cor)
	for fila in 3:
		for k in 4:
			ci.draw_arc(Vector2(-5 + fila * 4, -7 + k * 4.5 + (fila % 2) * 2) * e, 2 * e, -PI / 2, PI / 2, 5, Color(0.55, 0.85, 0.8), 1.0 * e)
	# tridente
	var a := _angulo_golpe(anim, deg_to_rad(30), deg_to_rad(110), deg_to_rad(-40))
	var mao := Vector2(4, 12) * e
	var dir := Vector2.from_angle(a)
	var perp := dir.orthogonal()
	var ponta := mao + dir * 28 * e
	ci.draw_line(mao - dir * 10 * e, ponta, CONTORNO, 3.2 * e)
	ci.draw_line(mao - dir * 10 * e, ponta, Color(0.6, 0.5, 0.3), 2 * e)
	ci.draw_line(ponta - perp * 5 * e, ponta + perp * 5 * e, Color(0.8, 0.82, 0.86), 2.2 * e)
	for k: float in [-1.0, 0.0, 1.0]:
		ci.draw_line(ponta + perp * 5 * k * e, ponta + perp * 5 * k * e + dir * 8 * e, Color(0.85, 0.87, 0.9), 2 * e)
	circulo(ci, mao, 3 * e, cor.lightened(0.1))
	circulo(ci, Vector2(6, -11) * e, 3 * e, cor.lightened(0.1))
	# cabeça de peixe
	var h := Vector2(6, 0) * e
	poligono(ci, PackedVector2Array([h + Vector2(-4, -2) * e, h + Vector2(-12, 0) * e, h + Vector2(-4, 2) * e]), Color(0.4, 0.75, 0.7))
	circulo(ci, h, 7 * e, cor.lightened(0.08))
	var olho := Color(1, 0.9, 0.3) if _olho_aceso(anim) else Color(0.9, 0.95, 0.9)
	for lado: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(3, 4.5 * lado) * e, 2.2 * e, olho)
		ci.draw_circle(h + Vector2(3.6, 4.5 * lado) * e, 1 * e, CONTORNO)
	ci.draw_line(h + Vector2(6.5, -2) * e, h + Vector2(6.5, 2) * e, CONTORNO, 1.2 * e)


static func _ent(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 30.0)) / 30.0
	var t: float = anim.get("t", 0.0)
	var casca := Color(0.35, 0.26, 0.17)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	# raízes que andam
	for lado: float in [-1.0, 1.0]:
		for k in 3:
			var raiz := Vector2(p * lado - 4 + k * 4, 14 * lado) * e
			ci.draw_line(raiz, raiz + Vector2(-6 + k * 6, 9 * lado) * e, casca.darkened(0.3), 3 * e)
	# galhos-braços: o golpe levanta os dois
	var pancada := String(anim.get("ataque", "")) == "pancada" and String(anim.get("estado", "")) == "preparar"
	var a := _angulo_golpe(anim, deg_to_rad(50), deg_to_rad(120), deg_to_rad(0))
	for lado: float in [-1.0, 1.0]:
		var ang := a * lado if not pancada else PI * 0.85 * lado
		var ombro := Vector2(0, 16 * lado) * e
		var mao := ombro + Vector2.from_angle(ang) * 22 * e
		ci.draw_line(ombro, mao, CONTORNO, 7 * e)
		ci.draw_line(ombro, mao, casca, 5 * e)
		for k in 3:
			ci.draw_line(mao, mao + Vector2.from_angle(ang + (k - 1) * 0.5) * 8 * e, casca.darkened(0.1), 2.4 * e)
		ci.draw_circle(mao, 5 * e, Color(0.2, 0.42, 0.2))
	# tronco com copa nas costas
	circulo(ci, Vector2(-8, 0) * e, 20 * e, Color(0.14, 0.32, 0.16))
	for k in 5:
		ci.draw_circle(Vector2(-8, 0) * e + Vector2.from_angle(k * TAU / 5.0 + 0.4) * 13 * e, 9 * e, Color(0.18, 0.38, 0.2))
	circulo(ci, Vector2(4, 0) * e, 13 * e, casca)
	ci.draw_arc(Vector2(4, 0) * e, 8 * e, 0, TAU, 14, casca.darkened(0.25), 1.6 * e)
	ci.draw_arc(Vector2(4, 0) * e, 4 * e, 0, TAU, 10, casca.darkened(0.25), 1.4 * e)
	# rosto entalhado
	var olho := Color(0.75, 1.0, 0.4, 0.7 + 0.3 * pulso(t, 2.0)) if _olho_aceso(anim) else Color(0.4, 0.55, 0.25)
	ci.draw_circle(Vector2(12, -4) * e, 2 * e, olho)
	ci.draw_circle(Vector2(12, 4) * e, 2 * e, olho)
	ci.draw_line(Vector2(15, -2) * e, Vector2(15, 2) * e, CONTORNO, 2 * e)
	if pancada:
		ci.draw_circle(Vector2(-4, 0) * e, 26 * e * float(anim.get("progresso", 0.0)), Color(0.5, 0.9, 0.3, 0.25))



# ---------------- Ilha Esquecida ----------------

static func _lagarto(ci: CanvasItem, anim: Dictionary, xama: bool) -> void:
	var e: float = float(anim.get("raio", 16.0)) / 16.0
	var t: float = anim.get("t", 0.0)
	var pele := Color(0.3, 0.45, 0.25) if not xama else Color(0.35, 0.42, 0.3)
	var barriga := Color(0.75, 0.7, 0.45)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	oval(ci, Vector2(p + 1, 6.5) * e, 5 * e, 3 * e, pele.darkened(0.3))
	oval(ci, Vector2(-p + 1, -6.5) * e, 5 * e, 3 * e, pele.darkened(0.3))
	# cauda grossa balançando
	var onda := sin(t * 5.0 + float(anim.get("passo", 0.0))) * 5.0
	poligono(ci, PackedVector2Array([Vector2(-6, -5) * e, Vector2(-18, -3 + onda * 0.5) * e, Vector2(-28, onda) * e, Vector2(-18, 3 + onda * 0.5) * e, Vector2(-6, 5) * e]), pele.darkened(0.1))
	if xama:
		# manto de penas e osso
		oval(ci, Vector2(-1, 0), 11 * e, 13 * e, Color(0.45, 0.2, 0.2))
		for k in 5:
			ci.draw_line(Vector2(-9, -10 + k * 5) * e, Vector2(-14, -12 + k * 6) * e, Color(0.9, 0.7, 0.2), 2 * e)
	oval(ci, Vector2.ZERO, 8.5 * e, 12 * e, pele)
	ci.draw_colored_polygon(elipse(Vector2(3, 0) * e, Vector2(4, 0) * e, Vector2(0, 7) * e), barriga)
	for k in 4:
		ci.draw_line(Vector2(-6 + k * 2.5, -6) * e, Vector2(-6 + k * 2.5, 6) * e, pele.darkened(0.25), 1.2 * e)
	if xama:
		# cajado com crânio e fogo
		var mao := Vector2(4, 11) * e
		var dir := Vector2.from_angle(-0.3)
		ci.draw_line(mao - dir * 12 * e, mao + dir * 22 * e, CONTORNO, 3.4 * e)
		ci.draw_line(mao - dir * 12 * e, mao + dir * 22 * e, Color(0.45, 0.3, 0.18), 2.2 * e)
		var ponta := mao + dir * 25 * e
		circulo(ci, ponta, 3.6 * e, Color(0.9, 0.88, 0.8))
		ci.draw_circle(ponta + dir * 4 * e, 5 * e * (0.8 + 0.2 * pulso(t, 6.0)), Color(1, 0.5, 0.15, 0.6))
		circulo(ci, mao, 2.8 * e, pele)
	else:
		# cimitarra e escudo redondo
		var a := _angulo_golpe(anim, deg_to_rad(70), deg_to_rad(135), deg_to_rad(-60))
		var mao := Vector2.from_angle(a) * 13.0 * e
		espada(ci, mao, Vector2.from_angle(a - deg_to_rad(65) if String(anim.get("estado", "")) != "recuperar" else a), 18.0 * e, e, Color(0.8, 0.78, 0.7), Color(0.6, 0.45, 0.2), false, t)
		circulo(ci, mao, 2.8 * e, pele)
		poligono(ci, elipse(Vector2(9, -12) * e, Vector2.from_angle(-0.35) * 4 * e, Vector2.from_angle(-0.35).orthogonal() * 10 * e), Color(0.5, 0.35, 0.2))
		ci.draw_circle(Vector2(10, -12.5) * e, 2.2 * e, Color(0.8, 0.7, 0.3))
	# cabeça de lagarto
	var h := Vector2(8, 0) * e
	poligono(ci, PackedVector2Array([h + Vector2(-4, -5) * e, h + Vector2(8, -3.5) * e, h + Vector2(11, 0) * e, h + Vector2(8, 3.5) * e, h + Vector2(-4, 5) * e]), pele.lightened(0.08))
	if xama:
		for k in 3:
			ci.draw_line(h + Vector2(-3, -3 + k * 3) * e, h + Vector2(-10, -6 + k * 6) * e, Color(0.9, 0.3, 0.2), 1.8 * e)
	var olho := Color(1, 0.85, 0.2) if _olho_aceso(anim) else Color(0.7, 0.6, 0.2)
	ci.draw_circle(h + Vector2(3, -3.2) * e, 1.5 * e, olho)
	ci.draw_circle(h + Vector2(3, 3.2) * e, 1.5 * e, olho)
	ci.draw_line(h + Vector2(3, -3.2) * e, h + Vector2(3, -2) * e, CONTORNO, 0.8 * e)
	ci.draw_line(h + Vector2(3, 3.2) * e, h + Vector2(3, 2) * e, CONTORNO, 0.8 * e)


static func _serpente(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 18.0)) / 18.0
	var t: float = anim.get("t", 0.0)
	var passo: float = anim.get("passo", 0.0)
	var cor := Color(0.6, 0.25, 0.12)
	var anel := Color(1.0, 0.7, 0.2)
	# corpo em segmentos ondulando para trás
	var n := 9
	for i in range(n - 1, -1, -1):
		var u := float(i) / n
		var x := (6.0 - i * 6.0) * e
		var y := sin(passo * 1.5 + t * 3.0 - i * 0.8) * 6.0 * e * u
		var r := (10.0 - i * 0.8) * e
		circulo(ci, Vector2(x, y), r, cor if i % 2 == 0 else cor.darkened(0.15))
		if i % 2 == 1:
			ci.draw_arc(Vector2(x, y), r * 0.7, -PI / 2, PI / 2, 8, anel, 1.6 * e, true)
	# cabeça com capuz de naja e presas
	var bote := 0.0
	if String(anim.get("estado", "")) == "preparar":
		bote = -3.0 * float(anim.get("progresso", 0.0))
	var h := Vector2(12 + bote, 0) * e
	poligono(ci, elipse(h + Vector2(-3, 0) * e, Vector2(5, 0) * e, Vector2(0, 11) * e, 12), cor.darkened(0.2))
	ci.draw_arc(h + Vector2(-3, 0) * e, 8 * e, -1.2, 1.2, 10, anel, 2 * e, true)
	poligono(ci, PackedVector2Array([h + Vector2(-2, -5) * e, h + Vector2(9, -3) * e, h + Vector2(11, 0) * e, h + Vector2(9, 3) * e, h + Vector2(-2, 5) * e]), cor.lightened(0.1))
	ci.draw_line(h + Vector2(9, -1.5) * e, h + Vector2(13, -2.5) * e, Color(0.95, 0.95, 0.9), 1.4 * e)
	ci.draw_line(h + Vector2(9, 1.5) * e, h + Vector2(13, 2.5) * e, Color(0.95, 0.95, 0.9), 1.4 * e)
	var olho := Color(1, 0.9, 0.2) if _olho_aceso(anim) else Color(0.8, 0.6, 0.1)
	ci.draw_circle(h + Vector2(4, -3) * e, 1.5 * e, olho)
	ci.draw_circle(h + Vector2(4, 3) * e, 1.5 * e, olho)


static func _vigia(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 20.0)) / 20.0
	var t: float = anim.get("t", 0.0)
	var pedra := Color(0.4, 0.35, 0.6)
	var luz := Color(0.6, 0.95, 1.0)
	var carga := 0.0
	if String(anim.get("estado", "")) == "preparar":
		carga = float(anim.get("progresso", 0.0))
	# anéis de runas girando
	for k in 2:
		var r := (22.0 + k * 6.0) * e
		var giro := t * (1.5 if k == 0 else -1.0)
		for j in 6:
			var a := giro + j * TAU / 6.0
			ci.draw_arc(Vector2.ZERO, r, a, a + 0.5, 6, Color(luz, 0.5 + 0.4 * carga), 2.2 * e, true)
	# corpo de pedra flutuante (losango) com olho
	poligono(ci, PackedVector2Array([Vector2(16, 0) * e, Vector2(0, 14) * e, Vector2(-14, 0) * e, Vector2(0, -14) * e]), pedra)
	ci.draw_line(Vector2(-10, -4) * e, Vector2(-3, 3) * e, pedra.darkened(0.3), 1.5 * e)
	circulo(ci, Vector2(4, 0) * e, 7 * e, Color(0.95, 0.95, 0.98))
	var olhar := Vector2(6, 0) * e
	ci.draw_circle(olhar, 4 * e, luz.lerp(Color(1, 0.3, 0.6), carga))
	ci.draw_circle(olhar, 1.8 * e, CONTORNO)
	if carga > 0.0:
		ci.draw_circle(olhar, 12 * e * carga, Color(luz, 0.25))


static func _dragao(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 30.0)) / 30.0
	var t: float = anim.get("t", 0.0)
	var cor := Color(0.6, 0.18, 0.12) if not gelo else Color(0.3, 0.5, 0.78)
	var barriga := Color(0.95, 0.7, 0.35) if not gelo else Color(0.85, 0.95, 1.0)
	# asas grandes batendo
	var bate := sin(t * 3.0) * 0.18
	for lado: float in [-1.0, 1.0]:
		var raiz := Vector2(2, 8 * lado) * e
		var pts := PackedVector2Array([raiz])
		for k in 5:
			var ang := PI - (0.4 + bate + k * 0.34) * lado
			pts.append(raiz + Vector2.from_angle(ang) * (42 - absf(k - 2) * 7) * e)
		poligono(ci, pts, cor.darkened(0.25))
		for k in range(1, 6):
			ci.draw_line(raiz, pts[k], cor.darkened(0.5), 1.6 * e)
	# cauda com ponta
	var onda := sin(t * 2.0) * 6.0
	poligono(ci, PackedVector2Array([Vector2(-12, -6) * e, Vector2(-32, onda * 0.6) * e, Vector2(-46, onda) * e, Vector2(-32, 4 + onda * 0.6) * e, Vector2(-12, 6) * e]), cor)
	poligono(ci, PackedVector2Array([Vector2(-44, onda - 5) * e, Vector2(-54, onda) * e, Vector2(-44, onda + 5) * e]), cor.darkened(0.3))
	# corpo
	oval(ci, Vector2.ZERO, 16 * e, 12 * e, cor)
	ci.draw_colored_polygon(elipse(Vector2(3, 0) * e, Vector2(9, 0) * e, Vector2(0, 6) * e), barriga)
	for k in 4:
		poligono(ci, PackedVector2Array([Vector2(-10 + k * 5, -1.5) * e, Vector2(-8 + k * 5, 0) * e, Vector2(-10 + k * 5, 1.5) * e]), cor.darkened(0.35), false)
	# pescoço e cabeça
	var carga := float(anim.get("progresso", 0.0)) if String(anim.get("estado", "")) == "preparar" else 0.0
	var h := Vector2(22, 0) * e
	ci.draw_line(Vector2(12, 0) * e, h, CONTORNO, 11 * e)
	ci.draw_line(Vector2(12, 0) * e, h, cor, 9 * e)
	for lado: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([h + Vector2(-4, 4 * lado) * e, h + Vector2(-12, 9 * lado) * e, h + Vector2(-2, 6 * lado) * e]), Color(0.9, 0.85, 0.7))
	poligono(ci, PackedVector2Array([h + Vector2(-5, -6) * e, h + Vector2(8, -4) * e, h + Vector2(13, 0) * e, h + Vector2(8, 4) * e, h + Vector2(-5, 6) * e]), cor.lightened(0.08))
	var olho := Color(1, 0.85, 0.2) if _olho_aceso(anim) else Color(0.8, 0.6, 0.2)
	ci.draw_circle(h + Vector2(3, -3.5) * e, 1.8 * e, olho)
	ci.draw_circle(h + Vector2(3, 3.5) * e, 1.8 * e, olho)
	if carga > 0.0:
		# fogo juntando na boca
		ci.draw_circle(h + Vector2(14, 0) * e, 9 * e * carga, Color(1, 0.5, 0.1, 0.4))
		ci.draw_circle(h + Vector2(14, 0) * e, 4 * e * carga, Color(1, 0.9, 0.4, 0.8))


static func _lich(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 18.0)) / 18.0
	var t: float = anim.get("t", 0.0)
	var manto := Color(0.25, 0.15, 0.38) if not gelo else Color(0.16, 0.28, 0.48)
	var osso := Color(0.88, 0.86, 0.78) if not gelo else Color(0.85, 0.93, 1.0)
	var magia := Color(0.75, 0.45, 1.0) if not gelo else Color(0.55, 0.9, 1.0)
	# manto rasgado flutuando
	var pts := PackedVector2Array()
	for k in 14:
		var a := PI * 0.5 + k * PI / 13.0
		var r := (15.0 + (3.0 if k % 2 == 0 else -1.0) + sin(t * 4.0 + k) * 1.5) * e
		pts.append(Vector2(-2, 0) * e + Vector2(cos(a) * r * 1.4, sin(a) * r))
	pts.append(Vector2(6, -10) * e)
	pts.append(Vector2(6, 10) * e)
	poligono(ci, pts, manto)
	ci.draw_arc(Vector2(-2, 0) * e, 13 * e, PI * 0.55, PI * 1.45, 12, magia.darkened(0.3), 1.5 * e, true)
	# orbes girando em volta
	for k in 3:
		var a := t * 2.0 + k * TAU / 3.0
		ci.draw_circle(Vector2.from_angle(a) * 24 * e, 2.6 * e, Color(magia, 0.8))
	# cajado com caveira
	var carga := float(anim.get("progresso", 0.0)) if String(anim.get("estado", "")) == "preparar" else 0.0
	var mao := Vector2(5, 12) * e
	var dir := Vector2.from_angle(-0.25 - carga * 0.6)
	ci.draw_line(mao - dir * 12 * e, mao + dir * 24 * e, CONTORNO, 3.2 * e)
	ci.draw_line(mao - dir * 12 * e, mao + dir * 24 * e, Color(0.3, 0.25, 0.3), 2.0 * e)
	var ponta := mao + dir * 27 * e
	ci.draw_circle(ponta, (6 + 6 * carga) * e, Color(magia, 0.3))
	circulo(ci, ponta, 3.5 * e, osso)
	circulo(ci, mao, 2.6 * e, osso)
	circulo(ci, Vector2(6, -11) * e, 2.6 * e, osso)
	# crânio com coroa
	var h := Vector2(4, 0) * e
	for k in 5:
		var a := PI * 0.65 + k * PI * 0.175
		poligono(ci, PackedVector2Array([h + Vector2.from_angle(a - 0.2) * 7 * e, h + Vector2.from_angle(a) * 12 * e, h + Vector2.from_angle(a + 0.2) * 7 * e]), Color(0.85, 0.7, 0.3))
	circulo(ci, h, 7.5 * e, osso)
	var brilho := Color(magia, 0.7 + 0.3 * pulso(t, 5.0))
	ci.draw_circle(h + Vector2(3, -2.8) * e, 2.2 * e, CONTORNO)
	ci.draw_circle(h + Vector2(3, 2.8) * e, 2.2 * e, CONTORNO)
	ci.draw_circle(h + Vector2(3.3, -2.8) * e, 1.2 * e, brilho)
	ci.draw_circle(h + Vector2(3.3, 2.8) * e, 1.2 * e, brilho)


# ---------------- mangue (Brasil · Pernambuco) ----------------

## Caranguejo visto de cima, de frente para +X: carapaça larga, olhos em haste, duas garras na frente
## e quatro patas de cada lado. Variantes: "uca" (marrom-alaranjado, patas peludas), "guaiamum"
## (azul, uma garra enorme) e "rei" (vermelho, grande, coroa de cracas).
static func _caranguejo(ci: CanvasItem, anim: Dictionary, variante: String) -> void:
	var e: float = float(anim.get("raio", 18.0)) / 18.0
	var t: float = anim.get("t", 0.0)
	var passo: float = anim.get("passo", 0.0)
	var casco := Color(0.62, 0.36, 0.2)
	var claro := Color(0.85, 0.55, 0.3)
	match variante:
		"guaiamum":
			casco = Color(0.26, 0.38, 0.72)
			claro = Color(0.5, 0.62, 0.9)
		"rei":
			casco = Color(0.72, 0.18, 0.12)
			claro = Color(0.95, 0.45, 0.3)
	var pata := casco.darkened(0.25)
	# patas: 4 de cada lado, mexendo em pares alternados
	for lado: float in [-1.0, 1.0]:
		for k in 4:
			var fase := sin(passo * 1.5 + k * 1.6 + (0.0 if lado > 0 else PI)) * 2.5
			var raiz := Vector2(4 - k * 4.5, 9 * lado) * e
			var joelho := raiz + Vector2(-2 + fase, 7 * lado) * e
			var ponta := joelho + Vector2(-4 + fase * 0.5, 6 * lado) * e
			ci.draw_polyline(PackedVector2Array([raiz, joelho, ponta]), pata, 2.6 * e)
			if variante == "uca":
				for q in 2:
					var b := raiz.lerp(joelho, 0.4 + q * 0.4)
					ci.draw_line(b, b + Vector2(-1.5, 2.2 * lado) * e, pata.darkened(0.3), 1.0 * e)
	# garras: abrem no aviso e fecham no golpe
	var abre := 0.0
	match String(anim.get("estado", "")):
		"preparar":
			abre = float(anim.get("progresso", 0.0))
		"recuperar":
			abre = 0.1
	for lado: float in [-1.0, 1.0]:
		var grande := variante == "guaiamum" and lado > 0
		var tam := (1.6 if grande else 1.0) * (1.25 if variante == "rei" else 1.0)
		var braco := Vector2(9, 8 * lado) * e
		var mao := braco + Vector2(8, 3 * lado) * e * tam
		ci.draw_line(braco, mao, casco, 4 * e)
		oval(ci, mao, 6.5 * e * tam, 4.5 * e * tam, claro)
		var dedo_a := Vector2.from_angle(-0.3 * lado - abre * 0.5 * lado)
		var dedo_b := Vector2.from_angle(0.3 * lado + abre * 0.5 * lado)
		poligono(ci, PackedVector2Array([mao + Vector2(3, -1.5 * lado) * e * tam, mao + (Vector2(3, 0) + dedo_a * 9) * e * tam, mao + Vector2(5, 0) * e * tam]), claro.lightened(0.15))
		poligono(ci, PackedVector2Array([mao + Vector2(3, 1.5 * lado) * e * tam, mao + (Vector2(3, 0) + dedo_b * 7) * e * tam, mao + Vector2(5, 0) * e * tam]), claro.darkened(0.1))
	# carapaça
	oval(ci, Vector2.ZERO, 12 * e, 15 * e, casco)
	ci.draw_colored_polygon(elipse(Vector2(1.5, 0) * e, Vector2(7, 0) * e, Vector2(0, 10) * e), claro.darkened(0.1))
	ci.draw_arc(Vector2(-1, 0) * e, 8 * e, deg_to_rad(120), deg_to_rad(240), 10, casco.darkened(0.3), 1.4 * e, true)
	ci.draw_line(Vector2(-6, 0) * e, Vector2(6, 0) * e, casco.darkened(0.3), 1.2 * e)
	if variante == "rei":
		# cracas e coroa
		for k in 5:
			var q := Vector2.from_angle(k * 1.3 + 0.4) * 8 * e
			ci.draw_circle(q, 1.8 * e, Color(0.85, 0.82, 0.72))
		var cc := Vector2(1, 0) * e
		poligono(ci, PackedVector2Array([cc + Vector2(-3, -5) * e, cc + Vector2(4, -6) * e, cc + Vector2(1, -2.5) * e, cc + Vector2(5, 0) * e,
			cc + Vector2(1, 2.5) * e, cc + Vector2(4, 6) * e, cc + Vector2(-3, 5) * e]), Color(1.0, 0.82, 0.25))
		ci.draw_circle(cc + Vector2(-0.5, 0) * e, 1.5 * e, Color(0.3, 0.8, 0.5))
	# olhos em haste
	var olho := Color(1, 0.3, 0.15) if _olho_aceso(anim) else CONTORNO
	for lado: float in [-1.0, 1.0]:
		var base_o := Vector2(10, 3.5 * lado) * e
		var topo := base_o + Vector2(4, 1.5 * lado + sin(t * 4.0 + lado) * 0.6) * e
		ci.draw_line(base_o, topo, casco.darkened(0.2), 1.6 * e)
		ci.draw_circle(topo, 2.1 * e, Color(0.9, 0.88, 0.8))
		ci.draw_circle(topo + Vector2(0.6, 0) * e, 1.2 * e, olho)


## Jacaré-de-papo-amarelo visto de cima: corpo comprido com escamas, cauda que balança,
## focinho largo que abre no ataque e o papo amarelo aparecendo dos lados da boca.
static func _jacare(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 24.0)) / 24.0
	var t: float = anim.get("t", 0.0)
	var passo: float = anim.get("passo", 0.0)
	var pele := Color(0.3, 0.36, 0.22)
	var escura := pele.darkened(0.35)
	var amarelo := Color(0.92, 0.82, 0.35)
	var p := sin(passo) * 4.0
	for pata: Vector2 in [Vector2(8 + p, 14), Vector2(8 - p, -14), Vector2(-9 - p, 14), Vector2(-9 + p, -14)]:
		oval(ci, pata * e, 5 * e, 3.6 * e, escura)
	# cauda
	var onda := sin(t * 4.0 + passo) * 6.0
	poligono(ci, PackedVector2Array([Vector2(-12, -10) * e, Vector2(-26, -6 + onda * 0.4) * e, Vector2(-44, onda) * e,
		Vector2(-26, 6 + onda * 0.4) * e, Vector2(-12, 10) * e]), pele.darkened(0.08))
	for k in 4:
		var x := -16.0 - k * 6.0
		ci.draw_line(Vector2(x, -3 + onda * (0.3 + k * 0.15)) * e, Vector2(x, 3 + onda * (0.3 + k * 0.15)) * e, escura, 1.4 * e)
	# corpo
	oval(ci, Vector2(-2, 0) * e, 17 * e, 13 * e, pele)
	for k in 5:
		for lado: float in [-1.0, 1.0]:
			ci.draw_circle(Vector2(-12 + k * 5, 4.5 * lado) * e, 1.9 * e, escura)
	# cabeça: abre a boca no aviso
	var abre := 0.0
	match String(anim.get("estado", "")):
		"preparar":
			abre = float(anim.get("progresso", 0.0))
		"recuperar":
			abre = 0.3
	var h := Vector2(13, 0) * e
	# papo amarelo (embaixo da boca, aparece dos lados)
	oval(ci, h + Vector2(3, 0) * e, 8 * e, 10 * e, amarelo)
	var ang := 0.12 + abre * 0.35
	for lado: float in [-1.0, 1.0]:
		var maxila := PackedVector2Array([h + Vector2(0, 5.5 * lado) * e, h + (Vector2(0, 5.5 * lado) + Vector2.from_angle(ang * lado) * 20) * e,
			h + (Vector2(0, 1.5 * lado) + Vector2.from_angle(ang * lado * 0.6) * 21) * e, h + Vector2(0, 0.5 * lado) * e])
		poligono(ci, maxila, pele.lightened(0.06))
		if abre > 0.15:
			for k in 4:
				var q := h + (Vector2(0, 1.5 * lado) + Vector2.from_angle(ang * lado * 0.6) * (6 + k * 4)) * e
				ci.draw_circle(q, 0.9 * e, Color(0.95, 0.93, 0.85))
	if abre > 0.15:
		ci.draw_colored_polygon(PackedVector2Array([h + Vector2(2, 0) * e, h + (Vector2.from_angle(ang) * 18) * e, h + (Vector2.from_angle(-ang) * 18) * e]), Color(0.65, 0.2, 0.2))
	var olho := Color(1, 0.75, 0.15) if _olho_aceso(anim) else Color(0.75, 0.65, 0.25)
	for lado: float in [-1.0, 1.0]:
		circulo(ci, h + Vector2(1, 5 * lado) * e, 2.6 * e, pele.darkened(0.05))
		ci.draw_circle(h + Vector2(1.5, 5 * lado) * e, 1.4 * e, olho)
		ci.draw_line(h + Vector2(1.5, 5 * lado - 1.0) * e, h + Vector2(1.5, 5 * lado + 1.0) * e, CONTORNO, 0.7 * e)
	ci.draw_circle(h + Vector2.from_angle(0.0) * 19 * e + Vector2(0, -1.5) * e, 0.9 * e, CONTORNO)
	ci.draw_circle(h + Vector2.from_angle(0.0) * 19 * e + Vector2(0, 1.5) * e, 0.9 * e, CONTORNO)


## Homem-caranguejo (o mangue de Chico Science): corpo de homem com carapaça, garras no lugar das mãos,
## cabeça de caranguejo com olhos em haste e um chapéu de palha.
static func _homem_caranguejo(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 21.0)) / 21.0
	var t: float = anim.get("t", 0.0)
	var casco := Color(0.7, 0.3, 0.22)
	var claro := Color(0.92, 0.55, 0.35)
	var p := sin(float(anim.get("passo", 0.0))) * 4.5
	# pés com bota de lama
	oval(ci, Vector2(p + 2, 7) * e, 5 * e, 3.4 * e, Color(0.25, 0.2, 0.14))
	oval(ci, Vector2(-p + 2, -7) * e, 5 * e, 3.4 * e, Color(0.25, 0.2, 0.14))
	# tronco com camisa e carapaça nas costas
	oval(ci, Vector2(-1, 0), 10 * e, 14 * e, Color(0.25, 0.4, 0.55))
	oval(ci, Vector2(-4, 0) * e, 8 * e, 12 * e, casco)
	for k in 3:
		ci.draw_arc(Vector2(-4, 0) * e, (3 + k * 3) * e, deg_to_rad(110), deg_to_rad(250), 8, casco.darkened(0.3), 1.1 * e, true)
	# garras: a direita golpeia, a esquerda fica de guarda
	var a := _angulo_golpe(anim, deg_to_rad(55), deg_to_rad(120), deg_to_rad(-25))
	var mao := Vector2.from_angle(a) * 17.0 * e
	ci.draw_line(Vector2(0, 12) * e, mao, claro.darkened(0.15), 4 * e)
	var abre := 0.6 if String(anim.get("estado", "")) == "preparar" else 0.15
	var dir := Vector2.from_angle(a - 0.8)
	oval(ci, mao, 6 * e, 4.5 * e, claro)
	poligono(ci, PackedVector2Array([mao, mao + dir.rotated(-abre) * 11 * e, mao + dir * 6 * e]), claro.lightened(0.15))
	poligono(ci, PackedVector2Array([mao, mao + dir.rotated(abre) * 9 * e, mao + dir * 6 * e]), claro.darkened(0.1))
	var guarda := Vector2(9, -15) * e
	ci.draw_line(Vector2(0, -12) * e, guarda, claro.darkened(0.15), 4 * e)
	oval(ci, guarda, 5.5 * e, 4 * e, claro)
	# cabeça de caranguejo com olhos em haste
	var h := Vector2(5, 0) * e
	oval(ci, h, 6.5 * e, 7.5 * e, casco.lightened(0.05))
	var olho := Color(1, 0.3, 0.15) if _olho_aceso(anim) else CONTORNO
	for lado: float in [-1.0, 1.0]:
		var topo := h + Vector2(8, 3 * lado + sin(t * 5.0 + lado) * 0.7) * e
		ci.draw_line(h + Vector2(4, 2 * lado) * e, topo, casco.darkened(0.2), 1.6 * e)
		ci.draw_circle(topo, 2.2 * e, Color(0.9, 0.88, 0.8))
		ci.draw_circle(topo + Vector2(0.7, 0) * e, 1.2 * e, olho)
	# chapéu de palha (aba larga, um pouco para trás)
	var c := h + Vector2(-2, 0) * e
	ci.draw_circle(c, 9.5 * e, Color(0.85, 0.72, 0.4, 0.92))
	ci.draw_arc(c, 9.5 * e, 0, TAU, 20, Color(0.55, 0.42, 0.2), 1.2 * e, true)
	ci.draw_circle(c, 5 * e, Color(0.78, 0.63, 0.32))
	ci.draw_arc(c, 5.2 * e, 0, TAU, 16, Color(0.6, 0.2, 0.15), 1.4 * e, true)


## Perna Cabeluda (lenda do Recife): uma perna gigante e peluda que anda sozinha e dá chutes.
## Vista de cima: o pé grande na frente (+X), a perna (canela) subindo, coberta de pelo.
static func _perna_cabeluda(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 22.0)) / 22.0
	var t: float = anim.get("t", 0.0)
	var pele := Color(0.78, 0.6, 0.45)
	var pelo := Color(0.18, 0.12, 0.08)
	var pulo := absf(sin(float(anim.get("passo", 0.0)))) * 3.0
	var chute := 0.0
	match String(anim.get("estado", "")):
		"preparar":
			chute = -6.0 * float(anim.get("progresso", 0.0))  # puxa o pé para trás
		"recuperar":
			chute = 8.0
	# sombra extra (ela pula)
	ci.draw_circle(Vector2(2, 0), 16 * e, Color(0, 0, 0, 0.15))
	# pé: sola grande com cinco dedos
	var pe := Vector2(10 + chute + pulo, 0) * e
	oval(ci, pe, 13 * e, 9 * e, pele)
	for k in 5:
		var q := pe + Vector2(11 - absf(k - 2) * 1.5, (k - 2) * 3.6) * e
		circulo(ci, q, (2.6 if k != 0 else 3.4) * e, pele.lightened(0.05))
		ci.draw_circle(q + Vector2(1.0, 0) * e, 1.0 * e, Color(0.95, 0.9, 0.82))
	# pelos no peito do pé
	for k in 9:
		var q := pe + Vector2(-6 + (k % 3) * 4, -5 + int(k / 3) * 5) * e
		ci.draw_line(q, q + Vector2(2.5, 1.2 * sin(k + t * 3.0)) * e, pelo, 1.1 * e)
	# canela subindo (círculos empilhados vistos de cima), toda peluda
	circulo(ci, Vector2(-2, 0) * e, 11 * e, pele.darkened(0.05))
	for k in 26:
		var ang := k * TAU / 26.0 + sin(t * 2.0) * 0.05
		var r0 := 5.0 + float(k % 3) * 2.0
		ci.draw_line(Vector2(-2, 0) * e + Vector2.from_angle(ang) * r0 * e, Vector2(-2, 0) * e + Vector2.from_angle(ang + 0.25) * (r0 + 6.5) * e, pelo, 1.4 * e)
	# joelho no topo (o mais perto da câmera), com a bermuda rasgada
	circulo(ci, Vector2(-4, 0) * e, 7.5 * e, Color(0.3, 0.42, 0.62))
	for k in 6:
		var ang := k * TAU / 6.0 + 0.3
		ci.draw_line(Vector2(-4, 0) * e + Vector2.from_angle(ang) * 6.5 * e, Vector2(-4, 0) * e + Vector2.from_angle(ang + 0.15) * 9.5 * e, Color(0.3, 0.42, 0.62), 1.6 * e)
	if _olho_aceso(anim):
		# raiva: vapor saindo
		for k in 3:
			var fase := fmod(t * 1.5 + k * 0.33, 1.0)
			ci.draw_circle(Vector2(-4 - fase * 10, (k - 1) * 6) * e, 3 * e * (1.0 - fase), Color(1, 1, 1, 0.3 * (1.0 - fase)))


# ---------------- Brasil · Bahia ----------------

## Bode-do-sertão visto de cima: corpo malhado (branco e marrom), chifres grossos curvados para trás,
## barbicha, orelhas caídas e rabinho em pé. Na investida abaixa a cabeça.
static func _bode(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 18.0)) / 18.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 3.5
	var pelo := Color(0.86, 0.82, 0.72)
	var malha := Color(0.45, 0.3, 0.18)
	var casco := Color(0.2, 0.16, 0.12)
	for pata: Vector2 in [Vector2(7 + p, 8), Vector2(7 - p, -8), Vector2(-8 - p, 7.5), Vector2(-8 + p, -7.5)]:
		ci.draw_line(Vector2(pata.x, pata.y * 0.4) * e, pata * e, pelo.darkened(0.25), 3.2 * e)
		oval(ci, pata * e, 2.2 * e, 1.8 * e, casco)
	# rabinho em pé, abanando
	var rabo := Vector2(-14, sin(t * 10.0) * 1.5) * e
	ci.draw_line(Vector2(-11, 0) * e, rabo, malha, 2.6 * e)
	# corpo
	oval(ci, Vector2(-1, 0) * e, 12 * e, 7.5 * e, pelo)
	oval(ci, Vector2(-5, -2) * e, 4.5 * e, 3.2 * e, malha, false)
	oval(ci, Vector2(3, 3) * e, 3.5 * e, 2.6 * e, malha, false)
	ci.draw_line(Vector2(-9, 0) * e, Vector2(6, 0) * e, pelo.darkened(0.18), 1.4 * e)   # espinha
	# cabeça (abaixa na investida)
	var baixa := 0.0
	if String(anim.get("estado", "")) == "preparar":
		baixa = 2.5 * float(anim.get("progresso", 0.0))
	var h := Vector2(13 + baixa, 0) * e
	# orelhas caídas para os lados
	for s: float in [-1.0, 1.0]:
		poligono(ci, PackedVector2Array([h + Vector2(-1, 3 * s) * e, h + Vector2(-3, 8.5 * s) * e, h + Vector2(1.5, 7 * s) * e, h + Vector2(2, 3.5 * s) * e]), pelo.darkened(0.12))
	oval(ci, h, 6 * e, 4.8 * e, pelo)
	oval(ci, h + Vector2(5, 0) * e, 3.2 * e, 3 * e, pelo.darkened(0.08))
	ci.draw_circle(h + Vector2(7.2, -1) * e, 0.7 * e, CONTORNO)
	ci.draw_circle(h + Vector2(7.2, 1) * e, 0.7 * e, CONTORNO)
	# barbicha
	ci.draw_line(h + Vector2(6, 0) * e, h + Vector2(9.5, 0.6 * sin(t * 3.0)) * e, malha.darkened(0.2), 2 * e)
	# chifres grossos, em arco para trás
	for s: float in [-1.0, 1.0]:
		var chifre := PackedVector2Array()
		for k in 7:
			var u := k / 6.0
			chifre.append(h + (Vector2(-1, 2.2 * s) + Vector2(-9 * u, (3.5 * sin(u * PI * 0.9)) * s)) * e)
		if not economico:
			ci.draw_polyline(chifre, CONTORNO, 4.4 * e)
		ci.draw_polyline(chifre, Color(0.62, 0.56, 0.44), 3.0 * e)
		for k in 3:
			var q := chifre[k * 2 + 1]
			ci.draw_line(q + Vector2(0, -1.2) * e, q + Vector2(0, 1.2) * e, Color(0.4, 0.36, 0.28), 0.9 * e)
	var olho := Color(1, 0.3, 0.15) if _olho_aceso(anim) else Color(0.9, 0.75, 0.2)
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(1.5, 3 * s) * e, 1.2 * e, olho)
		ci.draw_line(h + Vector2(1.0, 3 * s) * e, h + Vector2(2.0, 3 * s) * e, CONTORNO, 0.6 * e)


## Cangaceiro assombrado visto de cima: chapéu de couro em meia-lua com estrelas, gibão de couro,
## cartucheiras cruzadas, lenço vermelho e a peixeira na mão direita. Uma névoa verde sai das costas.
static func _cangaceiro(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 18.0)) / 18.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	var couro := Color(0.55, 0.4, 0.25)
	# névoa de assombração
	for k in 4:
		var fase := fmod(t * 0.7 + k * 0.25, 1.0)
		ci.draw_circle(Vector2(-10 - fase * 14, (k - 1.5) * 4) * e, 5 * e * (1.0 - fase), Color(0.45, 0.9, 0.6, 0.3 * (1.0 - fase)))
	# pés (alpercatas)
	oval(ci, Vector2(p + 1, 6.5) * e, 4.5 * e, 2.8 * e, Color(0.35, 0.24, 0.15))
	oval(ci, Vector2(-p + 1, -6.5) * e, 4.5 * e, 2.8 * e, Color(0.35, 0.24, 0.15))
	# corpo: gibão de couro
	oval(ci, Vector2.ZERO, 8 * e, 12 * e, couro)
	# cartucheiras em X
	for s: float in [-1.0, 1.0]:
		ci.draw_line(Vector2(-6, -9 * s) * e, Vector2(5, 9 * s) * e, Color(0.3, 0.22, 0.14), 3 * e)
		for k in 4:
			var q := Vector2(-6, -9 * s).lerp(Vector2(5, 9 * s), 0.15 + k * 0.23) * e
			ci.draw_circle(q, 0.9 * e, Color(0.95, 0.8, 0.35))
	# braço esquerdo de guarda e braço direito com a peixeira
	oval(ci, Vector2(5, -11) * e, 3 * e, 3 * e, couro.darkened(0.1))
	var a := _angulo_golpe(anim, deg_to_rad(40), deg_to_rad(115), deg_to_rad(-30))
	var mao := Vector2.from_angle(a) * 15.0 * e
	ci.draw_line(Vector2(0, 10) * e, mao, couro.darkened(0.1), 4 * e)
	circulo(ci, mao, 2.6 * e, PELE.darkened(0.35))
	var lamina := Vector2.from_angle(a - 1.2)
	ci.draw_line(mao, mao + lamina * 4 * e, MADEIRA, 2.4 * e)
	poligono(ci, PackedVector2Array([mao + lamina * 4 * e + lamina.orthogonal() * 1.3 * e, mao + lamina * 15 * e, mao + lamina * 4 * e - lamina.orthogonal() * 1.3 * e]), Color(0.85, 0.87, 0.9))
	# lenço vermelho no pescoço
	oval(ci, Vector2(4, 0) * e, 3.6 * e, 5.5 * e, Color(0.75, 0.15, 0.12))
	# chapéu de couro em meia-lua (aba levantada na frente e atrás, de lado a lado), com estrelas
	var h := Vector2(4, 0) * e
	var aba := PackedVector2Array()
	for k in 13:
		var ang := -PI * 0.5 + k * PI / 12.0
		aba.append(h + Vector2(cos(ang) * 7.0, sin(ang) * 13.0) * e)
	for k in 13:
		var ang := PI * 0.5 - k * PI / 12.0
		aba.append(h + Vector2(cos(ang) * 2.5 - 1.0, sin(ang) * 10.0) * e)
	poligono(ci, aba, Color(0.62, 0.45, 0.26))
	circulo(ci, h + Vector2(-1, 0) * e, 5.2 * e, Color(0.5, 0.35, 0.2))
	estrela(ci, h + Vector2(4.5, 0) * e, 2.4 * e, Color(1.0, 0.85, 0.3))
	for s: float in [-1.0, 1.0]:
		estrela(ci, h + Vector2(2.6, 7 * s) * e, 1.6 * e, Color(1.0, 0.85, 0.3))
	# olhos verdes brilhando debaixo da aba
	var olho := Color(0.6, 1.0, 0.6) if _olho_aceso(anim) else Color(0.4, 0.8, 0.5)
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(5.8, 2.2 * s) * e, 1.0 * e, olho)


## Carranca viva: a figura de proa das barcas do Velho Chico que ganhou vida. Vista de cima: o casco de
## madeira em ponta (a proa) e, na frente, a cabeça entalhada de leão com juba, olhos arregalados e boca de dentes.
static func _carranca(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 24.0)) / 24.0
	var t: float = anim.get("t", 0.0)
	var madeira := Color(0.5, 0.32, 0.18)
	var clara := Color(0.68, 0.46, 0.26)
	# respingos de água em volta (ela "nada" pela terra)
	for k in 5:
		var fase := fmod(t * 0.9 + k * 0.2, 1.0)
		ci.draw_arc(Vector2(-6, 0) * e, (10 + fase * 16) * e, deg_to_rad(100 + k * 30), deg_to_rad(130 + k * 30), 6, Color(0.6, 0.8, 0.95, 0.4 * (1.0 - fase)), 1.4 * e)
	# casco da proa: tábuas em ponta
	var balanco := sin(t * 2.0) * 0.06
	var casco := PackedVector2Array([Vector2(-22, -10) * e, Vector2(-4, -12.5) * e, Vector2(8, -8) * e, Vector2(16, 0) * e,
		Vector2(8, 8) * e, Vector2(-4, 12.5) * e, Vector2(-22, 10) * e])
	for i in casco.size():
		casco[i] = casco[i].rotated(balanco)
	poligono(ci, casco, madeira)
	for k in 3:
		var y := -6.0 + k * 6.0
		ci.draw_line(Vector2(-21, y).rotated(balanco) * e, Vector2(6, y * 0.6).rotated(balanco) * e, madeira.darkened(0.3), 1.2 * e)
	# faixa pintada (azul e vermelha, como nas barcas)
	ci.draw_line(Vector2(-20, -10).rotated(balanco) * e, Vector2(-4, -11).rotated(balanco) * e, Color(0.2, 0.4, 0.75), 2.0 * e)
	ci.draw_line(Vector2(-20, 10).rotated(balanco) * e, Vector2(-4, 11).rotated(balanco) * e, Color(0.75, 0.2, 0.15), 2.0 * e)
	# cabeça: avança no golpe
	var avanco := 0.0
	match String(anim.get("estado", "")):
		"preparar":
			avanco = -3.0 * float(anim.get("progresso", 0.0))
		"recuperar":
			avanco = 4.0
	var h := Vector2(12 + avanco, 0) * e
	# juba entalhada em raios
	var juba := PackedVector2Array()
	for k in 20:
		var ang := k * TAU / 20.0
		juba.append(h + Vector2.from_angle(ang) * (14.0 if k % 2 == 0 else 10.0) * e)
	poligono(ci, juba, Color(0.78, 0.45, 0.16))
	circulo(ci, h, 9.5 * e, clara)
	# olhos arregalados, pintados de branco com pupila vermelha
	var olho := Color(1, 0.2, 0.1) if _olho_aceso(anim) else Color(0.15, 0.1, 0.08)
	for s: float in [-1.0, 1.0]:
		circulo(ci, h + Vector2(2, 3.5 * s) * e, 2.4 * e, Color(0.96, 0.94, 0.88))
		ci.draw_circle(h + Vector2(2.7, 3.5 * s) * e, 1.2 * e, olho)
		ci.draw_line(h + Vector2(0, 1.2 * s) * e, h + Vector2(-0.5, 5.8 * s) * e, madeira.darkened(0.4), 1.2 * e)  # sobrancelha brava
	# focinho e boca aberta com dentes
	oval(ci, h + Vector2(6.5, 0) * e, 3.5 * e, 5 * e, clara.lightened(0.08))
	ci.draw_colored_polygon(PackedVector2Array([h + Vector2(6, -3.2) * e, h + Vector2(10.5, -2.2) * e, h + Vector2(10.5, 2.2) * e, h + Vector2(6, 3.2) * e]), Color(0.55, 0.1, 0.1))
	for k in 4:
		var y := (-2.4 + k * 1.6) * e
		ci.draw_line(h + Vector2(6.4, 0) * e + Vector2(0, y), h + Vector2(8.2, 0) * e + Vector2(0, y), Color(0.95, 0.93, 0.85), 1.0 * e)


## Garimpeiro maldito visto de cima: capacete com lanterna, mochila com bateia nas costas, picareta,
## pele pálida e diamantes azuis brilhando pelo corpo. Atira lascas de diamante.
static func _garimpeiro(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 19.0)) / 19.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	var roupa := Color(0.42, 0.38, 0.3)
	oval(ci, Vector2(p + 1, 6.5) * e, 4.5 * e, 3 * e, Color(0.25, 0.2, 0.15))
	oval(ci, Vector2(-p + 1, -6.5) * e, 4.5 * e, 3 * e, Color(0.25, 0.2, 0.15))
	# bateia (prato de garimpo) presa nas costas
	circulo(ci, Vector2(-9, 0) * e, 8 * e, Color(0.38, 0.32, 0.26))
	ci.draw_arc(Vector2(-9, 0) * e, 5 * e, 0, TAU, 14, Color(0.3, 0.25, 0.2), 1.2 * e)
	# corpo
	oval(ci, Vector2.ZERO, 8 * e, 11.5 * e, roupa)
	# diamantes encravados brilhando
	for k in 3:
		var q := Vector2(-3 + k * 3, -5 + k * 5) * e
		var brilho := 0.6 + 0.4 * sin(t * 4.0 + k * 2.0)
		ci.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -2.2) * e, q + Vector2(1.6, 0) * e, q + Vector2(0, 2.2) * e, q + Vector2(-1.6, 0) * e]), Color(0.6, 0.9, 1.0, brilho))
	# braço com a picareta (levanta no aviso, como quem vai jogar a lasca)
	var a := _angulo_golpe(anim, deg_to_rad(45), deg_to_rad(150), deg_to_rad(10))
	var mao := Vector2.from_angle(a) * 14.0 * e
	ci.draw_line(Vector2(0, 9) * e, mao, roupa.darkened(0.1), 3.6 * e)
	var cabo := Vector2.from_angle(a + 0.6)
	ci.draw_line(mao - cabo * 4 * e, mao + cabo * 12 * e, MADEIRA, 2.2 * e)
	var ponta := mao + cabo * 12 * e
	ci.draw_polyline(PackedVector2Array([ponta + cabo.orthogonal() * 6 * e - cabo * 2 * e, ponta, ponta - cabo.orthogonal() * 6 * e - cabo * 2 * e]), Color(0.6, 0.62, 0.66), 2.2 * e)
	circulo(ci, mao, 2.4 * e, Color(0.78, 0.8, 0.82))
	oval(ci, Vector2(5, -10) * e, 2.8 * e, 2.8 * e, Color(0.78, 0.8, 0.82))
	# cabeça com capacete e lanterna acesa
	var h := Vector2(4, 0) * e
	circulo(ci, h, 6.2 * e, Color(0.85, 0.72, 0.2))
	ci.draw_arc(h, 6.2 * e, deg_to_rad(-70), deg_to_rad(70), 8, Color(0.6, 0.5, 0.12), 1.4 * e)
	var luz := 0.7 + 0.3 * pulso(t, 3.0)
	ci.draw_colored_polygon(PackedVector2Array([h + Vector2(5.5, -1.5) * e, h + Vector2(22, -7) * e, h + Vector2(22, 7) * e, h + Vector2(5.5, 1.5) * e]), Color(1.0, 0.95, 0.6, 0.12 * luz))
	circulo(ci, h + Vector2(5.5, 0) * e, 1.8 * e, Color(1.0, 0.95, 0.7, luz))
	if _olho_aceso(anim):
		ci.draw_circle(h + Vector2(5.5, 0) * e, 3.5 * e, Color(0.6, 0.9, 1.0, 0.4))


## Curupira visto de cima: pequeno, com o cabelo de fogo (chamas que se mexem), corpo de folhas
## e os pés virados para trás (o rastro engana quem segue). Atira bolas de fogo.
static func _curupira(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 17.0)) / 17.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 3.5
	var pele := Color(0.55, 0.38, 0.26)
	# pés virados para trás: os dedos apontam para -X
	for s: float in [-1.0, 1.0]:
		var pe := Vector2((p if s > 0 else -p) - 2, 6 * s) * e
		oval(ci, pe, 4 * e, 2.4 * e, pele.darkened(0.15))
		for k in 3:
			ci.draw_circle(pe + Vector2(-4, (k - 1) * 1.2) * e, 0.9 * e, pele.darkened(0.25))
	# corpo de folhas
	oval(ci, Vector2(-1, 0) * e, 7 * e, 9.5 * e, Color(0.2, 0.42, 0.18))
	for k in 6:
		var q := Vector2.from_angle(k * TAU / 6.0 + 0.3) * 6.5 * e + Vector2(-1, 0) * e
		poligono(ci, PackedVector2Array([q, q + Vector2.from_angle(k * TAU / 6.0) * 5 * e + Vector2(0, 1.5) * e, q + Vector2.from_angle(k * TAU / 6.0) * 5 * e - Vector2(0, 1.5) * e]), Color(0.28, 0.55, 0.22), false)
	# braços: o direito levanta a mão com a brasa no aviso
	var a := _angulo_golpe(anim, deg_to_rad(50), deg_to_rad(140), deg_to_rad(0))
	var mao := Vector2.from_angle(a) * 12.0 * e
	ci.draw_line(Vector2(0, 7) * e, mao, pele, 3 * e)
	circulo(ci, mao, 2.2 * e, pele)
	if String(anim.get("estado", "")) == "preparar":
		ci.draw_circle(mao, 4.5 * e * (0.6 + 0.4 * float(anim.get("progresso", 0.0))), Color(1.0, 0.55, 0.15, 0.85))
	oval(ci, Vector2(4, -8) * e, 2.2 * e, 2.2 * e, pele)
	# cabeça e cabelo de fogo: línguas de chama saindo para trás, mexendo
	var h := Vector2(3, 0) * e
	for k in 9:
		var ang := PI + (k - 4) * 0.32
		var comp := (9.0 + 4.0 * sin(t * 9.0 + k * 1.7)) * e
		var base := h + Vector2.from_angle(ang) * 3.5 * e
		var lado := Vector2.from_angle(ang).orthogonal() * 2.6 * e
		ci.draw_colored_polygon(PackedVector2Array([base + lado, base + Vector2.from_angle(ang) * comp, base - lado]), Color(1.0, 0.35 + 0.1 * (k % 3), 0.08, 0.9))
	for k in 5:
		var ang := PI + (k - 2) * 0.4
		var comp := (5.5 + 2.5 * sin(t * 11.0 + k)) * e
		var base := h + Vector2.from_angle(ang) * 3.0 * e
		var lado := Vector2.from_angle(ang).orthogonal() * 1.6 * e
		ci.draw_colored_polygon(PackedVector2Array([base + lado, base + Vector2.from_angle(ang) * comp, base - lado]), Color(1.0, 0.85, 0.3))
	circulo(ci, h + Vector2(1.5, 0) * e, 4.8 * e, pele)
	var olho := Color(1, 0.9, 0.2) if _olho_aceso(anim) else Color(0.15, 0.1, 0.05)
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(4.5, 1.8 * s) * e, 1.0 * e, olho)


## Caipora montada na queixada, vista de cima: o porco-do-mato grande (pelo escuro, faixa branca no queixo,
## presas) e, em cima, a Caipora com cocar de penas e a lança. Atira lanças.
static func _caipora(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 26.0)) / 26.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 4.5
	var pelo := Color(0.2, 0.17, 0.15)
	# patas da queixada
	for pata: Vector2 in [Vector2(10 + p, 10), Vector2(10 - p, -10), Vector2(-10 - p, 10), Vector2(-10 + p, -10)]:
		oval(ci, pata * e, 3.8 * e, 3 * e, pelo.darkened(0.3))
	# corpo da queixada com crina eriçada
	oval(ci, Vector2(-1, 0) * e, 19 * e, 12 * e, pelo)
	for k in 8:
		var x := -14.0 + k * 3.8
		ci.draw_line(Vector2(x, 0) * e, Vector2(x - 2.5, -2.5 + (k % 2) * 5.0) * e, pelo.lightened(0.15), 1.6 * e)
	# cabeça da queixada: focinho comprido, faixa branca no queixo e presas
	var h := Vector2(18, 0) * e
	oval(ci, h, 8 * e, 7 * e, pelo.lightened(0.05))
	for s: float in [-1.0, 1.0]:
		ci.draw_line(h + Vector2(-3, 5.5 * s) * e, h + Vector2(4, 4.5 * s) * e, Color(0.9, 0.88, 0.82), 2.0 * e)
		poligono(ci, PackedVector2Array([h + Vector2(7, 2.5 * s) * e, h + Vector2(12, 4.8 * s) * e, h + Vector2(8, 4.2 * s) * e]), Color(0.95, 0.92, 0.82))
		poligono(ci, PackedVector2Array([h + Vector2(-5, 4 * s) * e, h + Vector2(-8, 8 * s) * e, h + Vector2(-2, 6 * s) * e]), pelo.darkened(0.2))
	oval(ci, h + Vector2(7.5, 0) * e, 3 * e, 3.4 * e, Color(0.45, 0.35, 0.32))
	var olho_q := Color(1, 0.3, 0.15) if _olho_aceso(anim) else CONTORNO
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(2, 3.4 * s) * e, 1.2 * e, olho_q)
	# a Caipora montada: corpo pequeno, cabelo comprido escuro, cocar de penas e a lança
	var c := Vector2(-3, 0) * e
	var a := _angulo_golpe(anim, deg_to_rad(30), deg_to_rad(120), deg_to_rad(-15))
	var mao := c + Vector2.from_angle(a) * 11.0 * e
	var lanca := Vector2.from_angle(a - 1.3)
	ci.draw_line(mao - lanca * 10 * e, mao + lanca * 16 * e, MADEIRA.lightened(0.1), 2.2 * e)
	poligono(ci, PackedVector2Array([mao + lanca * 16 * e + lanca.orthogonal() * 2 * e, mao + lanca * 23 * e, mao + lanca * 16 * e - lanca.orthogonal() * 2 * e]), Color(0.75, 0.72, 0.68))
	oval(ci, c, 6 * e, 8 * e, Color(0.55, 0.35, 0.22))
	ci.draw_line(c + Vector2(0, 7) * e, mao, Color(0.55, 0.35, 0.22), 3 * e)
	circulo(ci, mao, 2.2 * e, Color(0.55, 0.35, 0.22))
	var cab := c + Vector2(2, 0) * e
	oval(ci, cab + Vector2(-4, 0) * e, 5 * e, 4 * e, Color(0.12, 0.08, 0.06), false)   # cabelo para trás
	circulo(ci, cab, 4.6 * e, Color(0.55, 0.35, 0.22))
	# cocar: penas em leque (vermelho, amarelo, verde)
	var cores_pena := [Color(0.85, 0.2, 0.15), Color(0.95, 0.8, 0.2), Color(0.2, 0.6, 0.3)]
	for k in 9:
		var ang := PI + (k - 4) * 0.28
		var base := cab + Vector2.from_angle(ang) * 4 * e
		var ponta := cab + Vector2.from_angle(ang) * (11 + sin(t * 3.0 + k) * 0.8) * e
		ci.draw_line(base, ponta, cores_pena[k % 3], 2.4 * e)
	ci.draw_arc(cab, 4.6 * e, PI * 0.5, PI * 1.5, 10, Color(0.85, 0.2, 0.15), 1.6 * e)
	var olho := Color(1, 0.85, 0.2) if _olho_aceso(anim) else CONTORNO
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(cab + Vector2(2.8, 1.6 * s) * e, 0.9 * e, olho)


# ---------------------------------------------------------------- Minas Gerais (12/12)

## Tatu-de-ferro (Triângulo Mineiro): carapaça em faixas de ferro enferrujado, focinho comprido e garras.
## Na investida ele se enrola um pouco (as faixas se fecham).
static func _tatu_ferro(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 20.0)) / 20.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 3.0
	var ferro := Color(0.5, 0.36, 0.26)
	var faixa := Color(0.36, 0.26, 0.2)
	var enrola := 0.0
	if String(anim.get("estado", "")) == "preparar":
		enrola = float(anim.get("progresso", 0.0))
	for pata: Vector2 in [Vector2(8 + p, 10), Vector2(8 - p, -10), Vector2(-8 - p, 10), Vector2(-8 + p, -10)]:
		oval(ci, pata * e, 3.2 * e, 2.4 * e, Color(0.3, 0.24, 0.2))
		for k in 3:
			ci.draw_line(pata * e, (pata + Vector2(3.5, (k - 1) * 1.6)) * e, Color(0.85, 0.8, 0.7), 0.9 * e)
	# rabo em cone com anéis
	poligono(ci, PackedVector2Array([Vector2(-15, -3) * e, Vector2(-27, 0) * e, Vector2(-15, 3) * e]), faixa)
	oval(ci, Vector2(-1, 0) * e, (17 - 3 * enrola) * e, 12.5 * e, ferro)
	for k in 6:
		var x := (-11.0 + k * 4.2) * (1.0 - 0.15 * enrola)
		ci.draw_line(Vector2(x, -11.5) * e, Vector2(x, 11.5) * e, faixa, 1.8 * e)
		for s: float in [-1.0, 1.0]:
			ci.draw_circle(Vector2(x + 1.8, 6 * s) * e, 0.9 * e, Color(0.75, 0.55, 0.35))   # rebites
	oval(ci, Vector2(-4, -4) * e, 6 * e, 3 * e, ferro.lightened(0.22), false)
	# cabeça
	var h := Vector2(16 - 3 * enrola, 0) * e
	poligono(ci, PackedVector2Array([h + Vector2(-2, -5) * e, h + Vector2(10, -1.5) * e, h + Vector2(10, 1.5) * e, h + Vector2(-2, 5) * e]), Color(0.45, 0.34, 0.28))
	for s: float in [-1.0, 1.0]:
		oval(ci, h + Vector2(-2, 5.5 * s) * e, 2.2 * e, 3.2 * e, Color(0.42, 0.3, 0.24))   # orelhas
		ci.draw_circle(h + Vector2(2.5, 2.8 * s) * e, 1.1 * e, Color(1, 0.35, 0.15) if _olho_aceso(anim) else CONTORNO)
	ci.draw_circle(h + Vector2(10, 0) * e, 1.4 * e, Color(0.2, 0.15, 0.13))
	if _olho_aceso(anim):
		ci.draw_arc(Vector2.ZERO, 22 * e, 0, TAU, 20, Color(1, 0.55, 0.3, 0.25 * pulso(t, 6.0)), 2.0 * e)


## Onça-pintada (Zona da Mata): corpo comprido amarelo com rosetas, cauda balançando e bote rápido.
static func _onca(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 21.0)) / 21.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 4.5
	var pelo := Color(0.86, 0.62, 0.26)
	var mancha := Color(0.18, 0.12, 0.08)
	var bote := 0.0
	if String(anim.get("estado", "")) == "preparar":
		bote = -3.0 * float(anim.get("progresso", 0.0))   # se agacha para trás antes do bote
	for pata: Vector2 in [Vector2(11 + p, 8), Vector2(11 - p, -8), Vector2(-11 - p, 8), Vector2(-11 + p, -8)]:
		oval(ci, (pata + Vector2(bote, 0)) * e, 3.6 * e, 2.8 * e, pelo.darkened(0.15))
	var cauda := PackedVector2Array()
	for k in 9:
		cauda.append(Vector2(-17 - k * 2.6 + bote, sin(t * 3.0 + k * 0.5) * k * 0.9) * e)
	if not economico:
		ci.draw_polyline(cauda, CONTORNO, 5.0 * e)
	ci.draw_polyline(cauda, pelo, 3.2 * e)
	ci.draw_circle(cauda[8], 1.8 * e, mancha)
	oval(ci, Vector2(-1 + bote, 0) * e, 18 * e, 9.5 * e, pelo)
	oval(ci, Vector2(-1 + bote, 0) * e, 14 * e, 4.5 * e, Color(0.95, 0.85, 0.65), false)   # barriga clara (lado de cima)
	for k in 9:
		var q := Vector2(-13 + (k % 5) * 6.0 + bote, -4.5 + (k / 5) * 9.0 + sin(k * 2.3) * 1.2) * e
		ci.draw_arc(q, 2.0 * e, 0, TAU, 8, mancha, 1.2 * e)
		ci.draw_circle(q, 0.6 * e, mancha)
	var h := Vector2(18 + bote, 0) * e
	for s: float in [-1.0, 1.0]:
		circulo(ci, h + Vector2(-3, 5.5 * s) * e, 2.4 * e, pelo.darkened(0.1))
	circulo(ci, h, 7.5 * e, pelo)
	oval(ci, h + Vector2(4.5, 0) * e, 3.5 * e, 3.6 * e, Color(0.95, 0.85, 0.65), false)
	ci.draw_circle(h + Vector2(7, 0) * e, 1.2 * e, Color(0.3, 0.15, 0.12))
	for k in 4:
		ci.draw_circle(h + Vector2(-3 + (k % 2) * 3, (-2 + (k / 2) * 4)) * e, 0.8 * e, mancha)
	var olho := Color(1, 0.35, 0.1) if _olho_aceso(anim) else Color(0.95, 0.85, 0.2)
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(2.5, 3 * s) * e, 1.3 * e, olho)
		ci.draw_line(h + Vector2(2.5, 3 * s - 0.9) * e, h + Vector2(2.5, 3 * s + 0.9) * e, CONTORNO, 0.6 * e)


## Minerador assombrado (Quadrilátero Ferrífero): roupa suja de minério vermelho, capacete com lanterna verde
## de assombração, correntes nos pulsos e a marreta.
static func _minerador(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 22.0)) / 22.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 4.0
	var roupa := Color(0.4, 0.28, 0.24)
	var verde := Color(0.4, 1.0, 0.6)
	for k in 4:
		var fase := fmod(t * 0.6 + k * 0.25, 1.0)
		ci.draw_circle(Vector2(-12 - fase * 14, (k - 1.5) * 5) * e, 5 * e * (1.0 - fase), Color(0.4, 0.9, 0.55, 0.25 * (1.0 - fase)))
	oval(ci, Vector2(p + 1, 7) * e, 5 * e, 3.2 * e, Color(0.22, 0.16, 0.13))
	oval(ci, Vector2(-p + 1, -7) * e, 5 * e, 3.2 * e, Color(0.22, 0.16, 0.13))
	oval(ci, Vector2.ZERO, 10 * e, 13 * e, roupa)
	for k in 5:
		ci.draw_circle(Vector2(-5 + k * 2.5, -8 + k * 4) * e, 1.4 * e, Color(0.62, 0.22, 0.15, 0.8))   # pó de minério
	# braço esquerdo com corrente
	ci.draw_line(Vector2(0, -11) * e, Vector2(10, -14) * e, roupa.darkened(0.1), 4 * e)
	for k in 4:
		ci.draw_arc(Vector2(10 - k * 3.5, -15 - k * 1.5) * e, 1.5 * e, 0, TAU, 8, Color(0.55, 0.55, 0.58), 0.9 * e)
	# marreta
	var a := _angulo_golpe(anim, deg_to_rad(40), deg_to_rad(150), deg_to_rad(5))
	var mao := Vector2.from_angle(a) * 15.0 * e
	ci.draw_line(Vector2(0, 11) * e, mao, roupa.darkened(0.1), 4 * e)
	var cabo := Vector2.from_angle(a + 0.4)
	ci.draw_line(mao - cabo * 4 * e, mao + cabo * 14 * e, MADEIRA, 2.6 * e)
	var cab := mao + cabo * 14 * e
	poligono(ci, PackedVector2Array([cab + cabo.orthogonal() * 6 * e - cabo * 3 * e, cab + cabo.orthogonal() * 6 * e + cabo * 3 * e,
		cab - cabo.orthogonal() * 6 * e + cabo * 3 * e, cab - cabo.orthogonal() * 6 * e - cabo * 3 * e]), Color(0.38, 0.38, 0.42))
	circulo(ci, mao, 2.6 * e, Color(0.62, 0.5, 0.42))
	# cabeça: capacete amassado e lanterna verde
	var h := Vector2(4, 0) * e
	circulo(ci, h, 6.8 * e, Color(0.55, 0.5, 0.36))
	ci.draw_arc(h, 6.8 * e, deg_to_rad(-80), deg_to_rad(80), 8, Color(0.35, 0.3, 0.2), 1.4 * e)
	var luz := 0.6 + 0.4 * pulso(t, 2.5)
	ci.draw_colored_polygon(PackedVector2Array([h + Vector2(6, -1.5) * e, h + Vector2(24, -8) * e, h + Vector2(24, 8) * e, h + Vector2(6, 1.5) * e]), Color(verde, 0.12 * luz))
	circulo(ci, h + Vector2(6, 0) * e, 2.0 * e, Color(verde, luz))
	if _olho_aceso(anim):
		ci.draw_circle(h + Vector2(6, 0) * e, 4 * e, Color(verde, 0.4))


## Mula sem cabeça (Sul de Minas): mula escura com ferraduras de prata e, no lugar da cabeça, uma labareda.
static func _mula(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 24.0)) / 24.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 5.0
	var pelo := Color(0.26, 0.18, 0.13)
	for pata: Vector2 in [Vector2(11 + p, 9), Vector2(11 - p, -9), Vector2(-11 - p, 9), Vector2(-11 + p, -9)]:
		ci.draw_line(Vector2(pata.x, pata.y * 0.4) * e, pata * e, pelo.darkened(0.2), 4.0 * e)
		ci.draw_arc(pata * e, 2.6 * e, 0, TAU, 10, Color(0.82, 0.84, 0.9), 1.4 * e)   # ferradura
		if not economico and sin(t * 9.0 + pata.x) > 0.6:
			ci.draw_circle((pata + Vector2(-3, 0)) * e, 1.2 * e, Color(1, 0.7, 0.3, 0.7))       # faísca no casco
	# rabo
	var rabo := PackedVector2Array()
	for k in 6:
		rabo.append(Vector2(-18 - k * 2.5, sin(t * 4.0 + k * 0.7) * k * 0.8) * e)
	ci.draw_polyline(rabo, pelo.darkened(0.4), 3.0 * e)
	oval(ci, Vector2(-2, 0) * e, 18 * e, 10 * e, pelo)
	oval(ci, Vector2(-6, -2) * e, 8 * e, 4 * e, pelo.lightened(0.12), false)
	# arreio
	ci.draw_line(Vector2(3, -9.5) * e, Vector2(3, 9.5) * e, Color(0.45, 0.28, 0.15), 2.4 * e)
	ci.draw_circle(Vector2(3, 0) * e, 1.8 * e, Color(0.8, 0.7, 0.3))
	# pescoço cortado com fogo saindo
	var pesc := Vector2(15, 0) * e
	oval(ci, pesc, 6 * e, 6.5 * e, pelo.darkened(0.05))
	var forte := 1.0 + (0.5 if _olho_aceso(anim) else 0.0)
	ci.draw_circle(pesc + Vector2(8, 0) * e, 12 * e * forte, Color(1, 0.45, 0.1, 0.15))
	for k in 6:
		var ang := (k - 2.5) * 0.32 + sin(t * 7.0 + k) * 0.12
		var comp := (11.0 + 5.0 * sin(t * 9.0 + k * 1.7)) * forte
		var base := pesc + Vector2(3, 0) * e
		var dir := Vector2.from_angle(ang)
		ci.draw_colored_polygon(PackedVector2Array([base + dir.orthogonal() * 3 * e, base + dir * comp * e, base - dir.orthogonal() * 3 * e]),
			Color(1, 0.4 + 0.08 * k, 0.1, 0.85))
	ci.draw_circle(pesc + Vector2(4, 0) * e, 3.2 * e, Color(1, 0.92, 0.55))


## Saci (Serra do Espinhaço): menino de uma perna só, gorro vermelho, cachimbo e um redemoinho em volta.
static func _saci(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 17.0)) / 17.0
	var t: float = anim.get("t", 0.0)
	var pele := Color(0.35, 0.22, 0.15)
	# redemoinho de poeira girando
	for k in 3:
		ci.draw_arc(Vector2.ZERO, (18 + k * 5) * e, t * (3.0 + k) + k, t * (3.0 + k) + k + 4.0, 16, Color(0.75, 0.65, 0.5, 0.28 - k * 0.07), 2.0 * e)
	# perna única pulando
	var pulo := absf(sin(t * 6.0)) * 2.0
	oval(ci, Vector2(-1 - pulo, 0) * e, 4 * e, 3 * e, pele.darkened(0.2))
	# corpo e bermuda
	oval(ci, Vector2(0, 0) * e, 7 * e, 9 * e, Color(0.85, 0.82, 0.75))
	oval(ci, Vector2(-3, 0) * e, 4 * e, 7.5 * e, Color(0.35, 0.3, 0.55), false)
	# braços: um com o cachimbo, outro jogando o redemoinho
	var a := _angulo_golpe(anim, deg_to_rad(60), deg_to_rad(140), deg_to_rad(20))
	var mao := Vector2.from_angle(a) * 11.0 * e
	ci.draw_line(Vector2(0, 6) * e, mao, pele, 2.6 * e)
	circulo(ci, mao, 2.0 * e, pele)
	if _olho_aceso(anim):
		ci.draw_circle(mao, 5 * e, Color(0.6, 0.8, 1.0, 0.35))
	ci.draw_line(Vector2(0, -6) * e, Vector2(8, -9) * e, pele, 2.6 * e)
	ci.draw_line(Vector2(8, -9) * e, Vector2(13, -8) * e, MADEIRA, 1.6 * e)
	circulo(ci, Vector2(13.5, -8) * e, 1.6 * e, MADEIRA.darkened(0.2))
	for k in 3:
		var f := fmod(t * 0.8 + k / 3.0, 1.0)
		ci.draw_circle(Vector2(14 + f * 6, -9 - f * 6) * e, (1.0 + f * 2.0) * e, Color(0.9, 0.9, 0.9, 0.4 * (1.0 - f)))
	# cabeça com gorro vermelho caído para trás
	var h := Vector2(3, 0) * e
	circulo(ci, h, 5.5 * e, pele)
	poligono(ci, PackedVector2Array([h + Vector2(-1, -5.5) * e, h + Vector2(-13, sin(t * 5.0) * 2.0) * e, h + Vector2(-1, 5.5) * e, h + Vector2(2, 0) * e]), Color(0.85, 0.12, 0.12))
	ci.draw_circle(h + Vector2(-13, sin(t * 5.0) * 2.0) * e, 1.6 * e, Color(0.95, 0.9, 0.85))
	var olho := Color(1, 0.4, 0.2) if _olho_aceso(anim) else Color(0.95, 0.95, 0.9)
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(3.5, 2.2 * s) * e, 1.0 * e, olho)


## Alma penada (Grande Sertão: Veredas): fantasma de lençol claro, sem pernas, com a vela acesa e correntes.
static func _alma_penada(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 22.0)) / 22.0
	var t: float = anim.get("t", 0.0)
	var claro := Color(0.82, 0.88, 0.96, 0.85)
	ci.draw_circle(Vector2.ZERO, 26 * e, Color(0.6, 0.75, 1.0, 0.08 + 0.05 * pulso(t, 1.5)))
	# barra do lençol esfiapando para trás (ondas)
	for k in 5:
		var y := (k - 2) * 5.0
		var comp := 10.0 + 4.0 * sin(t * 4.0 + k * 1.3)
		oval(ci, Vector2(-6 - comp * 0.5, y) * e, comp * 0.7 * e, 3.4 * e, claro.darkened(0.1 + 0.04 * (k % 2)), false)
	oval(ci, Vector2(2, 0) * e, 12 * e, 13 * e, claro, not economico)
	# braços com corrente
	for s: float in [-1.0, 1.0]:
		ci.draw_line(Vector2(4, 9 * s) * e, Vector2(13, 12 * s) * e, claro, 3.2 * e)
		for k in 3:
			ci.draw_arc(Vector2(13 - k * 3.2, (13 + k * 1.2) * s) * e, 1.4 * e, 0, TAU, 8, Color(0.5, 0.5, 0.55), 0.9 * e)
	# vela na mão direita
	var mao := Vector2(14, 11) * e
	ci.draw_line(mao, mao + Vector2(4, 0) * e, Color(0.95, 0.92, 0.8), 2.6 * e)
	var chama := 1.0 + 0.2 * sin(t * 12.0)
	ci.draw_circle(mao + Vector2(6, 0) * e, 5 * e * chama, Color(1, 0.85, 0.4, 0.25))
	ci.draw_circle(mao + Vector2(6, 0) * e, 1.8 * e * chama, Color(1, 0.9, 0.5))
	# rosto: olhos fundos
	var olho := Color(0.6, 0.85, 1.0) if _olho_aceso(anim) else Color(0.1, 0.1, 0.15)
	for s: float in [-1.0, 1.0]:
		oval(ci, Vector2(8, 4 * s) * e, 1.8 * e, 2.4 * e, olho, false)
	oval(ci, Vector2(10.5, 0) * e, 1.2 * e, 2.6 * e, Color(0.1, 0.1, 0.15, 0.7), false)


## Pisadeira (Vale do Jequitinhonha): velha alta e magra de camisola escura, cabelo branco desgrenhado,
## unhas compridas e olhos vermelhos. Joga sombras.
static func _pisadeira(ci: CanvasItem, anim: Dictionary) -> void:
	var e: float = float(anim.get("raio", 24.0)) / 24.0
	var t: float = anim.get("t", 0.0)
	var p := sin(float(anim.get("passo", 0.0))) * 3.0
	var roupa := Color(0.25, 0.18, 0.24)
	var pele := Color(0.7, 0.66, 0.58)
	# sombra rastejando atrás
	for k in 4:
		var fase := fmod(t * 0.5 + k * 0.25, 1.0)
		ci.draw_circle(Vector2(-14 - fase * 16, sin(k * 2.0) * 6) * e, 7 * e * (1.0 - fase), Color(0.15, 0.05, 0.15, 0.35 * (1.0 - fase)))
	# pés de unhas compridas
	for s: float in [-1.0, 1.0]:
		var pe_ := Vector2(2 + p * s, 7 * s) * e
		oval(ci, pe_, 4 * e, 2.2 * e, pele.darkened(0.2))
		for k in 3:
			ci.draw_line(pe_ + Vector2(3, (k - 1) * 1.2) * e, pe_ + Vector2(7, (k - 1) * 1.8) * e, Color(0.85, 0.8, 0.6), 0.8 * e)
	# camisola comprida
	poligono(ci, PackedVector2Array([Vector2(-14, -11) * e, Vector2(6, -9) * e, Vector2(8, 0) * e, Vector2(6, 9) * e, Vector2(-14, 11) * e, Vector2(-17, 0) * e]), roupa)
	ci.draw_line(Vector2(-12, 0) * e, Vector2(5, 0) * e, roupa.lightened(0.12), 1.2 * e)
	# braços magros com garras (abrem no aviso)
	var abre := 0.6 if String(anim.get("estado", "")) == "preparar" else 0.0
	for s: float in [-1.0, 1.0]:
		var mao := Vector2(17, (12 + abre * 8) * s) * e
		ci.draw_line(Vector2(2, 8 * s) * e, mao, pele, 2.2 * e)
		for k in 3:
			var d := Vector2.from_angle((k - 1) * 0.35 + 0.2 * s)
			ci.draw_line(mao, mao + d * 6 * e, Color(0.9, 0.85, 0.65), 0.9 * e)
	# cabeça: cabelo branco espetado e nariz comprido
	var h := Vector2(6, 0) * e
	for k in 9:
		var ang := PI * 0.5 + k * PI / 8.0 + sin(t * 2.0 + k) * 0.08
		ci.draw_line(h, h + Vector2.from_angle(ang) * (9 + (k % 3) * 2) * e, Color(0.88, 0.88, 0.85), 1.6 * e)
	circulo(ci, h, 5.6 * e, pele)
	poligono(ci, PackedVector2Array([h + Vector2(4, -1.2) * e, h + Vector2(10, 0.5) * e, h + Vector2(4, 1.5) * e]), pele.darkened(0.1))
	var olho := Color(1, 0.15, 0.1)
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(h + Vector2(2.5, 2.4 * s) * e, 1.2 * e, olho)
		if _olho_aceso(anim):
			ci.draw_circle(h + Vector2(2.5, 2.4 * s) * e, 2.8 * e, Color(1, 0.15, 0.1, 0.35))
