extends Node2D
## Gera e desenha o mundo: chão, lagos, mar, montanhas, estradas, árvores, rochas e limites.
##
## Regiões (x, y em pixels):
##  - Mapa original 0–6000 x 3000–9000: sul verde e seguro, norte cinza e nevado.
##  - Terras Sombrias 0–6000 x 0–3000: escuras, monstros fortes, Guardiões.
##  - Leste 6000–10800 x 3000–9000: Bosque Antigo (pinheiros), costa de areia e mar.
##  - Montanhas 6000–10800 x 0–3000: rocha intransponível, só de enfeite.
##  - Ilha Esquecida (alto nível), além do mar, só de barco:
##      andar 0 (ILHA): selva no sul, terra queimada com hordas no norte;
##      andar de cima (ANDAR_CIMA): ruínas de pedra com monstros que atacam de longe.
##    Os andares ficam lado a lado no mapa e se ligam por ESCADAS.
##  - Ilha Gélida (ilha 3, nível mais alto), mais a leste, só de barco (ILHA3):
##      sul = planície de neve (lobos e yetis soltos); oeste = geleira com hordas para lurar (até 10 mil XP);
##      leste = bosque de cristal e norte = trono do inverno, monstros fortes para matar um por um (até 20 mil XP).

const TAMANHO := Vector2(22800, 9000)
const LARGURA_CONTINENTE := 10800.0
const ILHA := Rect2(11300, 3250, 5100, 5500)
const ANDAR_CIMA := Rect2(11300, 250, 5100, 2550)
const ILHA3 := Rect2(17400, 900, 5000, 7850)
const MEIO_ILHA3 := 19900.0      # oeste = hordas, leste = bosque de cristal
const NORTE_ILHA3 := 3600.0      # acima disso: trono do inverno
const SUL_ILHA3 := 6700.0        # abaixo disso: planície de neve
## Pares de escadas: [no andar 0, no andar de cima]
const ESCADAS := [
	[Vector2(12300, 3560), Vector2(12300, 2600)],
	[Vector2(13850, 3520), Vector2(13850, 2600)],
	[Vector2(15400, 3560), Vector2(15400, 2600)],
]
const CELULA := 80
const DESLOCAMENTO_SUL := 3000.0
const LIMITE_SOMBRIO := 3000.0
const LARGURA_ANTIGA := 6000.0   # largura do mapa original (as sementes antigas usam isso)
const INICIO_COSTA := 9350.0
const INICIO_MAR := 9800.0
const LIMITE_MAR := 10150.0      # até onde dá para entrar na água do mar
const TAM_PEDACO := 750.0
const SUB := 2                   # pixels da textura do chão por célula (2 = bordas mais finas)
const TEMPO_REBROTAR := 300.0    # árvore cortada volta em 5 minutos de jogo

var colunas := 0
var linhas := 0
var agua := PackedByteArray()     # 1 = lago/rio/mar (dá para beber e pescar)
var mar := PackedByteArray()      # 1 = mar (peixes diferentes)
var na_estrada := PackedByteArray()
var cores := PackedColorArray()
var textura_chao: ImageTexture
var arvores: Array = []           # dicionários: pos, raio, tipo, cortes, toco_ate, pedaco
var rochas: Array = []            # [pos, raio, cor]
var pos_arbustos: Array = []
var arvores_por_pedaco := {}      # Vector2i -> Array de árvores
var nos_pedaco := {}              # Vector2i -> Node2D que desenha aquele pedaço
var estradas: Array = []          # PackedVector2Array suavizadas
var pilares: Array = []           # colunas das ruínas: [pos, raio]

var inicio := Vector2(3000, 8600)
var arena_chefe := Vector2(3000, 3560)
## Arenas dos Guardiões das Cinzas: a primeira guarda a passagem, as outras ficam nas Terras Sombrias.
var arenas_chefe: Array = [Vector2(3000, 3560), Vector2(1100, 1650), Vector2(4900, 520)]
## Arena dourada do Rei Dourado (boss diário), no trono do inverno da Ilha Gélida.
const ARENA_REI := Vector2(21300, 1700)
const RAIO_ARENA_REI := 420.0
## A ordem importa: o save guarda quais fogueiras estão acesas pela posição na lista.
## Novas fogueiras vão SEMPRE no fim.
var pontos_fogueira: Array = [
	Vector2(3000, 8480),
	Vector2(1500, 7300),
	Vector2(4450, 6700),
	Vector2(2300, 5600),
	Vector2(3900, 4900),
	Vector2(3000, 4250),
	# Terras Sombrias
	Vector2(2000, 2650),
	Vector2(4300, 1800),
	Vector2(3000, 800),
	# Leste
	Vector2(7800, 6330),   # Vila do Bosque
	Vector2(9180, 7700),   # Porto
	Vector2(7300, 4300),   # norte do bosque
	Vector2(8400, 8500),   # sul do bosque
	# Ilha Esquecida
	Vector2(13850, 8150),  # acampamento do cais
	Vector2(13850, 6150),  # meio da ilha
	Vector2(13850, 2350),  # ruínas, perto da escada do meio
	# Ilha Gélida (ilha 3)
	Vector2(19900, 8150),  # acampamento gélido
	Vector2(19900, 6250),  # meio da ilha
	Vector2(18450, 3700),  # beira da geleira
	Vector2(21350, 3700),  # beira do bosque de cristal
	Vector2(19900, 1700),  # trono do inverno
]

## Vilas: casas de madeira prontas e moradores (NPCs).
var vilas: Array = [
	{"nome": "Vila Inicial", "centro": Vector2(3000, 8600),
		"casas": [Vector2(2700, 8700), Vector2(3320, 8720), Vector2(2690, 8400)],
		"npcs": [{"tipo": "mercador", "pos": Vector2(3150, 8560)}, {"tipo": "ferreiro", "pos": Vector2(2880, 8560)}]},
	{"nome": "Vila do Bosque", "centro": Vector2(7800, 6450),
		"casas": [Vector2(7520, 6550), Vector2(8080, 6560), Vector2(7550, 6250), Vector2(8090, 6240), Vector2(7800, 6720)],
		"npcs": [{"tipo": "mercador", "pos": Vector2(7700, 6440)}, {"tipo": "ferreiro", "pos": Vector2(7900, 6440)}]},
	{"nome": "Porto", "centro": Vector2(9200, 7800),
		"casas": [Vector2(9000, 7950), Vector2(9330, 7980)],
		"npcs": [{"tipo": "pescador", "pos": Vector2(9420, 7760)}, {"tipo": "mercador", "pos": Vector2(9050, 7760)},
			{"tipo": "barqueiro", "pos": Vector2(9640, 7640)}]},
	{"nome": "Acampamento da Ilha", "centro": Vector2(13850, 8250),
		"casas": [Vector2(13540, 8300), Vector2(14160, 8300)],
		"npcs": [{"tipo": "barqueiro", "pos": Vector2(13850, 8400)}, {"tipo": "mercador", "pos": Vector2(14020, 8080)},
			{"tipo": "ferreiro", "pos": Vector2(13680, 8080)}]},
	{"nome": "Acampamento Gélido", "centro": Vector2(19900, 8250),
		"casas": [Vector2(19590, 8300), Vector2(20210, 8300)],
		"npcs": [{"tipo": "barqueiro", "pos": Vector2(19900, 8400)}, {"tipo": "mercador", "pos": Vector2(20070, 8080)},
			{"tipo": "ferreiro", "pos": Vector2(19730, 8080)}]},
]
## Onde o barco deixa o jogador.
const CAIS_PORTO := Vector2(9560, 7700)
const CAIS_ILHA := Vector2(13850, 8340)
const CAIS_ILHA3 := Vector2(19900, 8340)

## Estradas (pontos de controle; são suavizadas na geração).
const ROTAS := [
	[Vector2(3000, 8560), Vector2(2950, 7700), Vector2(2400, 6700), Vector2(2300, 5650), Vector2(2900, 5000), Vector2(3000, 4300), Vector2(3000, 3980)],
	[Vector2(2950, 7700), Vector2(2200, 7450), Vector2(1550, 7320)],
	[Vector2(2950, 7700), Vector2(3800, 7000), Vector2(4450, 6740), Vector2(5400, 6600), Vector2(6500, 6480), Vector2(7800, 6450)],
	[Vector2(2900, 5000), Vector2(3880, 4930)],
	[Vector2(7800, 6450), Vector2(8500, 7000), Vector2(9200, 7720)],
	[Vector2(7800, 6450), Vector2(7500, 5400), Vector2(7300, 4350)],
	[Vector2(7800, 6450), Vector2(8150, 7600), Vector2(8400, 8460)],
]


# ---------------------------------------------------------------- regiões

## 0 no extremo sul, 1 no norte do mapa antigo (continua 1 nas Terras Sombrias).
func zona(pos: Vector2) -> float:
	return clampf(1.0 - (pos.y - DESLOCAMENTO_SUL) / (TAMANHO.y - DESLOCAMENTO_SUL), 0.0, 1.0)


## 0 fora das Terras Sombrias, 1 dentro (com transição depois do Guardião).
func escuridao(pos: Vector2) -> float:
	var por_y := 1.0 - smoothstep(LIMITE_SOMBRIO - 700.0, LIMITE_SOMBRIO + 350.0, pos.y)
	return por_y * (1.0 - smoothstep(LARGURA_ANTIGA - 150.0, LARGURA_ANTIGA + 250.0, pos.x))


## Profundidade dentro das Terras Sombrias: 0 na entrada, 1 no extremo norte.
func profundidade(pos: Vector2) -> float:
	return clampf(1.0 - pos.y / LIMITE_SOMBRIO, 0.0, 1.0)


func e_leste(pos: Vector2) -> bool:
	return pos.x >= LARGURA_ANTIGA and pos.x < LARGURA_CONTINENTE and pos.y >= LIMITE_SOMBRIO


func e_montanha(pos: Vector2) -> bool:
	return pos.x >= LARGURA_ANTIGA and pos.x < LARGURA_CONTINENTE and pos.y < LIMITE_SOMBRIO


func na_ilha(pos: Vector2) -> bool:
	return ILHA.grow(250.0).has_point(pos)


func no_andar_cima(pos: Vector2) -> bool:
	return ANDAR_CIMA.grow(250.0).has_point(pos)


func na_ilha3(pos: Vector2) -> bool:
	return ILHA3.grow(250.0).has_point(pos)


## Qualquer uma das ilhas (2, ruínas ou 3): o que fica além do mar.
func alem_mar(pos: Vector2) -> bool:
	return pos.x >= LARGURA_CONTINENTE


## Parte da Ilha Gélida: "sul", "geleira" (oeste), "cristal" (leste) ou "trono" (norte).
func parte_ilha3(pos: Vector2) -> String:
	if pos.y >= SUL_ILHA3:
		return "sul"
	if pos.y < NORTE_ILHA3:
		return "trono"
	return "geleira" if pos.x < MEIO_ILHA3 else "cristal"


## 0 no sul da ilha, 1 no norte (onde ficam as hordas).
func norte_da_ilha(pos: Vector2) -> float:
	return 1.0 - smoothstep(5400.0, 6600.0, pos.y)


func _distancia_borda(pos: Vector2, r: Rect2) -> float:
	return minf(minf(pos.x - r.position.x, r.end.x - pos.x), minf(pos.y - r.position.y, r.end.y - pos.y))


func nome_regiao(pos: Vector2) -> String:
	if na_ilha3(pos):
		match parte_ilha3(pos):
			"sul":
				return "Planície de Neve"
			"geleira":
				return "Geleira das Hordas"
			"cristal":
				return "Bosque de Cristal"
		return "Trono do Inverno"
	if no_andar_cima(pos):
		return "Ruínas Altas"
	if na_ilha(pos):
		return "Ilha Esquecida"
	if e_montanha(pos):
		return "Montanhas"
	if e_leste(pos):
		if pos.x >= INICIO_COSTA:
			return "Costa"
		return "Bosque Antigo"
	if escuridao(pos) > 0.5:
		return "Terras Sombrias"
	if zona(pos) > 0.6:
		return "Norte Gelado"
	return "Vale"


func _celula(pos: Vector2) -> int:
	var cx := int(pos.x / CELULA)
	var cy := int(pos.y / CELULA)
	if cx < 0 or cy < 0 or cx >= colunas or cy >= linhas:
		return -1
	return cy * colunas + cx


func is_agua(pos: Vector2) -> bool:
	var i := _celula(pos)
	return i >= 0 and agua[i] == 1


func is_mar(pos: Vector2) -> bool:
	var i := _celula(pos)
	return i >= 0 and mar[i] == 1


func is_estrada(pos: Vector2) -> bool:
	var i := _celula(pos)
	return i >= 0 and na_estrada[i] == 1


func _area_protegida(pos: Vector2, folga: float) -> bool:
	if pos.distance_to(inicio) < 260.0 + folga:
		return true
	for a in arenas_chefe:
		if pos.distance_to(a) < 480.0 + folga:
			return true
	if pos.distance_to(ARENA_REI) < RAIO_ARENA_REI + 60.0 + folga:
		return true
	for p in pontos_fogueira:
		if pos.distance_to(p) < 200.0 + folga:
			return true
	return false


func _perto_de_vila(pos: Vector2, distancia: float) -> bool:
	for v in vilas:
		if pos.distance_to(v["centro"]) < distancia:
			return true
	return false


# ---------------------------------------------------------------- geração

func gerar(semente: int) -> void:
	colunas = int(TAMANHO.x / CELULA)
	linhas = int(TAMANHO.y / CELULA)
	_gerar_estradas()
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.08
	var ruido_agua := FastNoiseLite.new()
	ruido_agua.seed = semente + 7
	ruido_agua.frequency = 0.05
	var ruido_costa := FastNoiseLite.new()
	ruido_costa.seed = semente + 11
	ruido_costa.frequency = 0.04
	agua.resize(colunas * linhas)
	mar.resize(colunas * linhas)
	mar.fill(0)
	cores.resize(colunas * linhas)

	var verde := Color(0.16, 0.21, 0.17)
	var cinza := Color(0.36, 0.37, 0.39)
	var neve := Color(0.62, 0.64, 0.67)
	var sombra := Color(0.24, 0.2, 0.28)
	var abismo := Color(0.16, 0.13, 0.2)
	var bosque := Color(0.11, 0.2, 0.13)
	var areia := Color(0.72, 0.65, 0.47)
	var rocha := Color(0.33, 0.31, 0.32)
	var celulas_sul := DESLOCAMENTO_SUL / CELULA
	for y in linhas:
		for x in colunas:
			var centro := Vector2((x + 0.5) * CELULA, (y + 0.5) * CELULA)
			var i := y * colunas + x
			var n := ruido.get_noise_2d(x, y - celulas_sul)
			var na := ruido_agua.get_noise_2d(x, y - celulas_sul)
			var base: Color
			var e_agua := false
			if centro.x >= LARGURA_CONTINENTE:
				var cor_ilha := _celula_ilha(centro, n, na, ruido_costa, i)
				cores[i] = cor_ilha
				agua[i] = 1 if mar[i] == 1 or (na < -0.55 and ILHA.has_point(centro) and norte_da_ilha(centro) < 0.5 and _distancia_borda(centro, ILHA) > 400.0) \
					or (na < -0.6 and ILHA3.has_point(centro) and centro.y > SUL_ILHA3 + 300.0 and _distancia_borda(centro, ILHA3) > 400.0 and not _perto_de_vila(centro, 700.0)) else 0
				continue
			if e_montanha(centro):
				base = rocha.lerp(neve, clampf(0.6 - centro.y / LIMITE_SOMBRIO, 0.0, 0.6))
			elif e_leste(centro):
				# a costa ondula um pouco
				var costa := INICIO_COSTA + ruido_costa.get_noise_1d(y) * 180.0
				var linha_mar := INICIO_MAR + ruido_costa.get_noise_1d(y + 500) * 120.0
				if centro.x >= linha_mar:
					e_agua = true
					mar[i] = 1
					base = Color(0.12, 0.25, 0.4).darkened(clampf((centro.x - linha_mar) / 900.0, 0.0, 0.4))
				elif centro.x >= costa:
					base = areia
				else:
					base = bosque.lerp(verde, smoothstep(5800.0, 8800.0, centro.y) * 0.5)
					e_agua = na < -0.5 and not _perto_de_vila(centro, 500.0) and not _area_protegida(centro, 0.0)
			else:
				var z := zona(centro)
				var esc := escuridao(centro)
				if z < 0.55:
					base = verde.lerp(cinza, smoothstep(0.25, 0.55, z))
				else:
					base = cinza.lerp(neve, smoothstep(0.7, 0.95, z))
				if esc > 0.0:
					base = base.lerp(sombra.lerp(abismo, profundidade(centro)), esc)
				e_agua = na < -0.42 and (z < 0.88 or esc > 0.9) and not _area_protegida(centro, 0.0)
			if na_estrada[i] == 1 and mar[i] == 0:
				e_agua = false
			cores[i] = base.lightened(n * 0.06) if n > 0.0 else base.darkened(-n * 0.08)
			agua[i] = 1 if e_agua else 0

	# mapa antigo: mesma sequência de sementes de antes
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var desl := Vector2(0, DESLOCAMENTO_SUL)
	for _i in 520:
		var p := Vector2(rng.randf_range(80, LARGURA_ANTIGA - 80), rng.randf_range(80, 6000.0 - 80)) + desl
		_tentar_arvore(p, rng.randf_range(18, 30))
	for _i in 160:
		var p := Vector2(rng.randf_range(80, LARGURA_ANTIGA - 80), rng.randf_range(80, 6000.0 - 80)) + desl
		_tentar_rocha(p, rng.randf_range(12, 24))
	for _i in 140:
		var p := Vector2(rng.randf_range(100, LARGURA_ANTIGA - 100), rng.randf_range(1800, 6000.0 - 100)) + desl
		if is_agua(p) or _area_protegida(p, -120.0) or is_estrada(p) or _perto_de_vila(p, 350.0):
			continue
		pos_arbustos.append(p)
	# Terras Sombrias
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = semente + 3
	for _i in 300:
		var p := Vector2(rng2.randf_range(80, LARGURA_ANTIGA - 80), rng2.randf_range(80, LIMITE_SOMBRIO - 150))
		_tentar_arvore(p, rng2.randf_range(16, 28))
	for _i in 140:
		var p := Vector2(rng2.randf_range(80, LARGURA_ANTIGA - 80), rng2.randf_range(80, LIMITE_SOMBRIO - 150))
		_tentar_rocha(p, rng2.randf_range(12, 30))
	# Leste: bosque denso de pinheiros, poucas pedras, arbustos
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = semente + 21
	for _i in 900:
		var p := Vector2(rng3.randf_range(LARGURA_ANTIGA + 80, INICIO_COSTA - 120), rng3.randf_range(LIMITE_SOMBRIO + 120, TAMANHO.y - 80))
		_tentar_arvore(p, rng3.randf_range(20, 32))
	for _i in 120:
		var p := Vector2(rng3.randf_range(LARGURA_ANTIGA + 80, INICIO_MAR - 100), rng3.randf_range(LIMITE_SOMBRIO + 120, TAMANHO.y - 80))
		_tentar_rocha(p, rng3.randf_range(12, 26))
	for _i in 160:
		var p := Vector2(rng3.randf_range(LARGURA_ANTIGA + 100, INICIO_COSTA - 150), rng3.randf_range(LIMITE_SOMBRIO + 200, TAMANHO.y - 100))
		if is_agua(p) or _area_protegida(p, -120.0) or is_estrada(p) or _perto_de_vila(p, 350.0):
			continue
		pos_arbustos.append(p)
	# Ilha Esquecida: palmeiras no sul, árvores queimadas no norte; colunas nas ruínas
	var rng4 := RandomNumberGenerator.new()
	rng4.seed = semente + 77
	for _i in 520:
		var p := Vector2(rng4.randf_range(ILHA.position.x + 300, ILHA.end.x - 300), rng4.randf_range(ILHA.position.y + 300, ILHA.end.y - 300))
		if _perto_de_escada(p, 220.0):
			continue
		_tentar_arvore(p, rng4.randf_range(18, 28))
	for _i in 110:
		var p := Vector2(rng4.randf_range(ILHA.position.x + 300, ILHA.end.x - 300), rng4.randf_range(ILHA.position.y + 300, ILHA.end.y - 300))
		if not _perto_de_escada(p, 220.0):
			_tentar_rocha(p, rng4.randf_range(14, 28))
	for _i in 160:
		var p := Vector2(rng4.randf_range(ANDAR_CIMA.position.x + 200, ANDAR_CIMA.end.x - 200), rng4.randf_range(ANDAR_CIMA.position.y + 200, ANDAR_CIMA.end.y - 200))
		if _perto_de_escada(p, 260.0) or _area_protegida(p, 40.0):
			continue
		var r := rng4.randf_range(16, 24)
		pilares.append([p, r])
		_criar_colisor(p, r)
	# Ilha Gélida: pinheiros nevados no sul e na geleira, cristais no leste e no norte
	var rng5 := RandomNumberGenerator.new()
	rng5.seed = semente + 133
	for _i in 560:
		var p := Vector2(rng5.randf_range(ILHA3.position.x + 300, ILHA3.end.x - 300), rng5.randf_range(ILHA3.position.y + 300, ILHA3.end.y - 300))
		if parte_ilha3(p) == "geleira" and rng5.randf() < 0.6:
			continue  # geleira mais aberta, para juntar as hordas
		_tentar_arvore(p, rng5.randf_range(18, 28))
	for _i in 120:
		var p := Vector2(rng5.randf_range(ILHA3.position.x + 300, ILHA3.end.x - 300), rng5.randf_range(ILHA3.position.y + 300, ILHA3.end.y - 300))
		_tentar_rocha(p, rng5.randf_range(14, 30))
	# arbustos garantidos perto do início
	pos_arbustos.append(inicio + Vector2(-180, -120))
	pos_arbustos.append(inicio + Vector2(200, -60))
	_criar_bordas()
	_montar_desenho()


## Suaviza as rotas (Catmull-Rom) e marca as células da estrada.
func _gerar_estradas() -> void:
	na_estrada.resize(colunas * linhas)
	na_estrada.fill(0)
	for rota in ROTAS:
		var pts := PackedVector2Array(rota)
		var suave := PackedVector2Array()
		for i in pts.size() - 1:
			var p0 := pts[maxi(i - 1, 0)]
			var p1 := pts[i]
			var p2 := pts[i + 1]
			var p3 := pts[mini(i + 2, pts.size() - 1)]
			var passos := maxi(2, int(p1.distance_to(p2) / 60.0))
			for k in passos:
				var t := float(k) / passos
				var t2 := t * t
				var t3 := t2 * t
				suave.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
		suave.append(pts[pts.size() - 1])
		estradas.append(suave)
		for i in suave.size() - 1:
			var a := suave[i]
			var b := suave[i + 1]
			var passos := maxi(1, int(a.distance_to(b) / 20.0))
			for k in passos + 1:
				var p := a.lerp(b, float(k) / passos)
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2(dx, dy) * 26.0
						var cx := int(q.x / CELULA)
						var cy := int(q.y / CELULA)
						if cx >= 0 and cy >= 0 and cx < colunas and cy < linhas:
							na_estrada[cy * colunas + cx] = 1


## Cor de uma célula da ilha/ruínas/mar distante (e marca o mar).
func _celula_ilha(centro: Vector2, n: float, _na: float, ruido_costa: FastNoiseLite, i: int) -> Color:
	var mar_fundo := Color(0.08, 0.2, 0.34)
	if ILHA3.grow(60.0).has_point(centro):
		var d := _distancia_borda(centro, ILHA3)
		var costa := 140.0 + ruido_costa.get_noise_2d(centro.x * 0.02 + 300.0, centro.y * 0.02) * 110.0
		if d < costa:
			mar[i] = 1
			return Color(0.14, 0.32, 0.45)
		if d < costa + 150.0:
			return Color(0.66, 0.72, 0.78)  # gelo da praia
		var cor: Color
		match parte_ilha3(centro):
			"sul":
				cor = Color(0.72, 0.76, 0.82)
			"geleira":
				cor = Color(0.5, 0.63, 0.74)
			"cristal":
				cor = Color(0.34, 0.38, 0.52)
			_:
				cor = Color(0.24, 0.28, 0.38)
		return cor.lightened(n * 0.06) if n > 0.0 else cor.darkened(-n * 0.07)
	if ANDAR_CIMA.has_point(centro):
		var d := _distancia_borda(centro, ANDAR_CIMA)
		var pedra := Color(0.37, 0.35, 0.32)
		if (int(centro.x / CELULA) + int(centro.y / CELULA)) % 2 == 0:
			pedra = pedra.lightened(0.04)
		if d < 90.0:
			pedra = Color(0.2, 0.18, 0.17)  # beirada do penhasco
		return pedra.lightened(n * 0.05) if n > 0.0 else pedra.darkened(-n * 0.06)
	if ILHA.grow(60.0).has_point(centro):
		var d := _distancia_borda(centro, ILHA)
		var costa := 140.0 + ruido_costa.get_noise_2d(centro.x * 0.02, centro.y * 0.02) * 110.0
		if d < costa:
			mar[i] = 1
			return Color(0.13, 0.3, 0.42)
		if d < costa + 150.0:
			return Color(0.55, 0.5, 0.42) if norte_da_ilha(centro) < 0.5 else Color(0.2, 0.18, 0.18)  # areia / areia vulcânica
		var selva := Color(0.1, 0.24, 0.15)
		var queimado := Color(0.24, 0.15, 0.12)
		var base := selva.lerp(queimado, norte_da_ilha(centro))
		return base.lightened(n * 0.06) if n > 0.0 else base.darkened(-n * 0.08)
	if ANDAR_CIMA.grow(160.0).has_point(centro):
		return Color(0.03, 0.03, 0.05)  # abismo em volta das ruínas
	mar[i] = 1
	return mar_fundo


func _tipo_arvore(p: Vector2) -> String:
	if na_ilha3(p):
		return "cristal" if parte_ilha3(p) in ["cristal", "trono"] else "nevado"
	if na_ilha(p):
		return "queimada" if norte_da_ilha(p) > 0.5 else "palmeira"
	if escuridao(p) > 0.5:
		return "morta"
	if e_leste(p):
		return "pinheiro" if fmod(p.x * 0.37 + p.y * 0.11, 10.0) > 2.5 else "carvalho"
	if zona(p) > 0.62:
		return "nevado"
	if zona(p) > 0.4:
		return "pinheiro" if fmod(p.x * 0.29 + p.y * 0.17, 10.0) > 5.0 else "carvalho"
	return "carvalho"


func _perto_de_escada(p: Vector2, distancia: float) -> bool:
	for par in ESCADAS:
		if p.distance_to(par[0]) < distancia or p.distance_to(par[1]) < distancia:
			return true
	return false


func _tentar_arvore(p: Vector2, r: float) -> void:
	if is_agua(p) or _area_protegida(p, 40.0) or is_estrada(p) or _perto_de_vila(p, 380.0):
		return
	var arvore := {"pos": p, "raio": r, "tipo": _tipo_arvore(p), "cortes": 0, "toco_ate": 0.0}
	arvores.append(arvore)
	var chave := _chave(p)
	if not arvores_por_pedaco.has(chave):
		arvores_por_pedaco[chave] = []
	arvores_por_pedaco[chave].append(arvore)
	_criar_colisor(p, r * 0.5)


func _tentar_rocha(p: Vector2, r: float) -> void:
	if is_agua(p) or _area_protegida(p, 40.0) or is_estrada(p) or _perto_de_vila(p, 380.0):
		return
	var cor := Color(0.42, 0.42, 0.45).lerp(Color(0.3, 0.27, 0.34), escuridao(p))
	if e_leste(p):
		cor = Color(0.4, 0.4, 0.38)
	elif na_ilha(p):
		cor = Color(0.18, 0.16, 0.16)
	elif na_ilha3(p):
		cor = Color(0.62, 0.7, 0.8)
	rochas.append([p, r, cor])
	_criar_colisor(p, r)


func _criar_colisor(pos: Vector2, raio: float) -> void:
	var corpo := StaticBody2D.new()
	corpo.position = pos
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = raio
	forma.shape = circulo
	corpo.add_child(forma)
	add_child(corpo)


func _criar_retangulo(ret: Rect2) -> void:
	var corpo := StaticBody2D.new()
	corpo.position = ret.get_center()
	var forma := CollisionShape2D.new()
	var caixa := RectangleShape2D.new()
	caixa.size = ret.size
	forma.shape = caixa
	corpo.add_child(forma)
	add_child(corpo)


func _criar_bordas() -> void:
	var lados := [
		[Vector2(0, 0), Vector2.DOWN],
		[Vector2(0, TAMANHO.y), Vector2.UP],
		[Vector2(0, 0), Vector2.RIGHT],
		[Vector2(TAMANHO.x, 0), Vector2.LEFT],
	]
	for lado in lados:
		var corpo := StaticBody2D.new()
		corpo.position = lado[0]
		var forma := CollisionShape2D.new()
		var limite := WorldBoundaryShape2D.new()
		limite.normal = lado[1]
		forma.shape = limite
		corpo.add_child(forma)
		add_child(corpo)
	# montanhas: um paredão de rocha ao norte do leste
	_criar_retangulo(Rect2(LARGURA_ANTIGA, -200, LARGURA_CONTINENTE - LARGURA_ANTIGA, LIMITE_SOMBRIO + 200 - 40))
	# mar aberto entre o continente e a ilha (só se atravessa de barco)
	_criar_retangulo(Rect2(LIMITE_MAR, -200, ILHA.position.x - 100.0 - LIMITE_MAR, TAMANHO.y + 400))
	# em volta da ilha e das ruínas (o mar entre a ilha 2 e a ilha 3 só se atravessa de barco)
	_criar_retangulo(Rect2(ILHA.end.x + 100.0, -200, ILHA3.position.x - 100.0 - (ILHA.end.x + 100.0), TAMANHO.y + 400))
	# em volta da Ilha Gélida
	_criar_retangulo(Rect2(ILHA3.end.x + 100.0, -200, TAMANHO.x - ILHA3.end.x + 200.0, TAMANHO.y + 400))
	_criar_retangulo(Rect2(ILHA3.position.x - 100.0, ILHA3.end.y + 100.0, ILHA3.size.x + 200.0, 400))
	_criar_retangulo(Rect2(ILHA3.position.x - 100.0, -200, ILHA3.size.x + 200.0, ILHA3.position.y + 100.0))
	_criar_retangulo(Rect2(ILHA.position.x - 100.0, ILHA.end.y + 100.0, ILHA.size.x + 200.0, 400))
	_criar_retangulo(Rect2(ILHA.position.x - 100.0, ANDAR_CIMA.end.y, ILHA.size.x + 200.0, ILHA.position.y - 100.0 - ANDAR_CIMA.end.y))
	_criar_retangulo(Rect2(ILHA.position.x - 100.0, -200, ILHA.size.x + 200.0, ANDAR_CIMA.position.y + 200))


# ---------------------------------------------------------------- árvores (corte)

func _chave(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x / TAM_PEDACO), int(pos.y / TAM_PEDACO))


## Árvore em pé mais perto de pos (só olha os pedaços vizinhos).
func arvore_proxima(pos: Vector2, distancia: float) -> Dictionary:
	var melhor := {}
	var melhor_d := distancia
	var c := _chave(pos)
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var lista: Array = arvores_por_pedaco.get(c + Vector2i(dx, dy), [])
			for a in lista:
				if a["tipo"] == "morta" or float(a["toco_ate"]) > 0.0:
					continue
				var d: float = pos.distance_to(a["pos"]) - float(a["raio"]) * 0.5
				if d < melhor_d:
					melhor_d = d
					melhor = a
	return melhor


## Dá um golpe de machado. Retorna a madeira ganha (0 se a árvore ainda não caiu).
func cortar(arvore: Dictionary, tempo_jogo: float) -> int:
	arvore["cortes"] = int(arvore["cortes"]) + 1
	var golpes := 3 if arvore["tipo"] != "carvalho" else 4
	if int(arvore["cortes"]) >= golpes:
		arvore["toco_ate"] = tempo_jogo + TEMPO_REBROTAR
		arvore["cortes"] = 0
		_redesenhar_pedaco(arvore["pos"])
		return 3 + int(float(arvore["raio"]) / 10.0)
	_redesenhar_pedaco(arvore["pos"])
	return 0


## Faz os tocos voltarem a ser árvores depois do tempo.
func rebrotar(tempo_jogo: float) -> void:
	for a in arvores:
		if float(a["toco_ate"]) > 0.0 and tempo_jogo >= float(a["toco_ate"]):
			a["toco_ate"] = 0.0
			_redesenhar_pedaco(a["pos"])


func _redesenhar_pedaco(pos: Vector2) -> void:
	var no: Node2D = nos_pedaco.get(_chave(pos))
	if no:
		no.queue_redraw()


# ---------------------------------------------------------------- desenho

## O chão vira uma textura pequena (1 pixel por célula) esticada: 1 desenho só.
## Árvores, rochas, estradas e lagos ficam em pedaços de 750x750, e o Godot pula
## os pedaços que estão fora da tela.
func _montar_desenho() -> void:
	textura_chao = ImageTexture.create_from_image(_imagem_chao())
	var chao := Sprite2D.new()
	chao.name = "Chao"
	chao.texture = textura_chao
	chao.centered = false
	chao.scale = Vector2(CELULA, CELULA) / SUB
	# filtro suave: as bordas entre grama, pedra, areia e água ficam macias (sem quadrados)
	chao.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	chao.z_index = -3
	add_child(chao)
	# brilho da água que se mexe (só o que está na tela)
	var brilho := Node2D.new()
	brilho.name = "BrilhoAgua"
	brilho.z_index = -2
	add_child(brilho)
	brilho.set_script(preload("res://scripts/brilho_agua.gd"))
	brilho.set("world", self)
	# praça de pedra e placa com o nome em cada vila
	var vilas_no := Node2D.new()
	vilas_no.z_index = -2
	add_child(vilas_no)
	vilas_no.draw.connect(_desenhar_pracas.bind(vilas_no))
	vilas_no.queue_redraw()

	var grupos := {}
	for rocha in rochas:
		_no_pedaco(grupos, rocha[0], ["rocha", rocha])
	_detalhes_do_chao(grupos)
	for pilar in pilares:
		_no_pedaco(grupos, pilar[0], ["pilar", pilar[0], pilar[1]])
	for par in ESCADAS:
		_no_pedaco(grupos, par[0], ["escada", par[0], true])
		_no_pedaco(grupos, par[1], ["escada", par[1], false])
	# picos das montanhas
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for _i in 260:
		var p := Vector2(rng.randf_range(LARGURA_ANTIGA + 60, LARGURA_CONTINENTE - 60), rng.randf_range(0, LIMITE_SOMBRIO - 60))
		_no_pedaco(grupos, p, ["pico", p, rng.randf_range(60, 150)])
	for chave in arvores_por_pedaco.keys():
		if not grupos.has(chave):
			grupos[chave] = []
	# estradas: cortadas em trechos por pedaço do mapa, para a tela pular o que não aparece
	var trechos := {}
	for rota in estradas:
		var atual := PackedVector2Array()
		var chave_atual := Vector2i(-999, -999)
		for p in rota:
			var chave := _chave(p)
			if chave != chave_atual and atual.size() > 0:
				atual.append(p)  # liga com o próximo trecho
				if not trechos.has(chave_atual):
					trechos[chave_atual] = []
				trechos[chave_atual].append(atual)
				atual = PackedVector2Array([atual[atual.size() - 2]])
			chave_atual = chave
			atual.append(p)
		if atual.size() > 1:
			if not trechos.has(chave_atual):
				trechos[chave_atual] = []
			trechos[chave_atual].append(atual)
	for chave in trechos.keys():
		var trecho := Node2D.new()
		trecho.z_index = -2
		add_child(trecho)
		trecho.draw.connect(_desenhar_estrada.bind(trecho, trechos[chave]))
		trecho.queue_redraw()
	for chave in grupos.keys():
		var pedaco := Node2D.new()
		pedaco.z_index = -1
		add_child(pedaco)
		nos_pedaco[chave] = pedaco
		pedaco.draw.connect(_desenhar_pedaco.bind(pedaco, grupos[chave], arvores_por_pedaco.get(chave, [])))
		pedaco.queue_redraw()
	var arena := Node2D.new()
	arena.z_index = -1
	add_child(arena)
	arena.draw.connect(func():
		for a in arenas_chefe:
			arena.draw_circle(a, 470.0, Color(0.3, 0.12, 0.1, 0.35))
			arena.draw_arc(a, 470.0, 0, TAU, 96, Color(0.6, 0.22, 0.15, 0.8), 6.0, true)
		# arena dourada (desenhada em volta do zero: longe da origem os polígonos perdem precisão)
		arena.draw_set_transform(ARENA_REI, 0.0, Vector2.ONE)
		arena.draw_circle(Vector2.ZERO, RAIO_ARENA_REI, Color(0.55, 0.42, 0.12, 0.3))
		arena.draw_arc(Vector2.ZERO, RAIO_ARENA_REI, 0, TAU, 96, Color(1.0, 0.84, 0.22, 0.85), 7.0, true)
		arena.draw_arc(Vector2.ZERO, RAIO_ARENA_REI - 22.0, 0, TAU, 96, Color(1.0, 0.84, 0.22, 0.35), 3.0, true)
		for k in 12:
			var a_k := k * TAU / 12.0
			arena.draw_line(Vector2.from_angle(a_k) * 70.0, Vector2.from_angle(a_k) * (RAIO_ARENA_REI - 40.0), Color(1.0, 0.84, 0.22, 0.12), 6.0)
		arena.draw_circle(Vector2.ZERO, 60.0, Color(1.0, 0.84, 0.22, 0.18))
		arena.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	arena.queue_redraw()


## Textura do chão: 2 pixels por célula, com a borda de cada célula "tremida" (fica orgânica),
## um granulado leve e uma margem clara onde a terra encosta na água doce.
func _imagem_chao() -> Image:
	var cor_agua := Color(0.16, 0.29, 0.37)
	var cor_pantano := Color(0.1, 0.13, 0.12)
	var cor_gelo_agua := Color(0.3, 0.45, 0.55)
	# cor final de cada célula e se é margem (terra encostada em lago/rio)
	var final := PackedColorArray()
	final.resize(colunas * linhas)
	for y in linhas:
		for x in colunas:
			var i := y * colunas + x
			if agua[i] == 1 and mar[i] == 0:
				var pos := Vector2(x * CELULA, y * CELULA)
				final[i] = cor_gelo_agua if na_ilha3(pos) else cor_agua.lerp(cor_pantano, escuridao(pos))
			else:
				var c := cores[i]
				if agua[i] == 0 and _encosta_em_agua(x, y):
					c = c.lerp(Color(0.62, 0.58, 0.45), 0.35)  # margem (areia molhada)
				final[i] = c
	var largura := colunas * SUB
	var altura := linhas * SUB
	var dados := PackedByteArray()
	dados.resize(largura * altura * 3)
	var k := 0
	for sy in altura:
		for sx in largura:
			var h := ((sx * 73856093) ^ (sy * 19349663)) & 0xFFFF
			var h2 := ((sx * 83492791) ^ (sy * 2971215073)) & 0xFFFF
			# borda tremida: às vezes pega a cor da célula vizinha
			var cx := int((sx + (h / 65535.0 - 0.5) * 1.1) / SUB)
			var cy := int((sy + (h2 / 65535.0 - 0.5) * 1.1) / SUB)
			cx = clampi(cx, 0, colunas - 1)
			cy = clampi(cy, 0, linhas - 1)
			var c := final[cy * colunas + cx]
			var grao := 1.0 + ((h ^ h2) & 0xFF) / 255.0 * 0.07 - 0.035
			dados[k] = clampi(int(c.r * grao * 255.0), 0, 255)
			dados[k + 1] = clampi(int(c.g * grao * 255.0), 0, 255)
			dados[k + 2] = clampi(int(c.b * grao * 255.0), 0, 255)
			k += 3
	return Image.create_from_data(largura, altura, false, Image.FORMAT_RGB8, dados)


func _encosta_em_agua(x: int, y: int) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx := x + d.x
		var ny := y + d.y
		if nx < 0 or ny < 0 or nx >= colunas or ny >= linhas:
			continue
		var j := ny * colunas + nx
		if agua[j] == 1 and mar[j] == 0:
			return true
	return false


## Tufos de grama, flores, pedrinhas, neve... espalhados pelo chão. Entram no desenho do pedaço
## (são desenhados uma vez só, como as árvores).
func _detalhes_do_chao(grupos: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4321
	var px := int(ceil(TAMANHO.x / TAM_PEDACO))
	var py := int(ceil(TAMANHO.y / TAM_PEDACO))
	for cy in py:
		for cx in px:
			for _n in 22:
				var p := Vector2((cx + rng.randf()) * TAM_PEDACO, (cy + rng.randf()) * TAM_PEDACO)
				var tipo := rng.randi() % 5
				if p.x >= TAMANHO.x or p.y >= TAMANHO.y or is_agua(p) or is_estrada(p) or e_montanha(p) or _perto_de_vila(p, 300.0):
					continue
				var i := _celula(p)
				if i < 0 or cores[i].a <= 0.0:
					continue
				if alem_mar(p) and not (ILHA.has_point(p) or ILHA3.has_point(p) or ANDAR_CIMA.has_point(p)):
					continue  # mar aberto
				_no_pedaco(grupos, p, ["detalhe", p, tipo, rng.randf()])


func _desenhar_pracas(no: Node2D) -> void:
	var fonte := ThemeDB.fallback_font
	for v in vilas:
		var c: Vector2 = v["centro"]
		# praça redonda de pedra
		no.draw_set_transform(c)
		no.draw_circle(Vector2.ZERO, 190.0, Color(0.3, 0.28, 0.26, 0.35))
		no.draw_circle(Vector2.ZERO, 180.0, Color(0.42, 0.39, 0.35, 0.3))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(c.x + c.y)
		for _k in 45:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 170.0
			var q := Vector2.from_angle(a) * r
			no.draw_rect(Rect2(q - Vector2(9, 6), Vector2(18, 12)), Color(0.52, 0.49, 0.44, 0.35).darkened(rng.randf() * 0.2))
		no.draw_arc(Vector2.ZERO, 190.0, 0, TAU, 64, Color(0.25, 0.23, 0.21, 0.45), 3.0, true)
		# placa com o nome da vila (poste + tábua), ao lado da entrada norte
		var placa := Vector2(150, -215)
		no.draw_rect(Rect2(placa + Vector2(-4, -8), Vector2(8, 44)), Color(0.35, 0.24, 0.14))
		var nome: String = v["nome"]
		var largura := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 24.0
		var tabua := Rect2(placa + Vector2(-largura / 2.0, -40), Vector2(largura, 32))
		no.draw_rect(Rect2(tabua.position + Vector2(3, 4), tabua.size), Color(0, 0, 0, 0.35))
		no.draw_rect(tabua, Color(0.55, 0.38, 0.2))
		no.draw_rect(tabua, Color(0.3, 0.2, 0.1), false, 2.5)
		no.draw_string(fonte, tabua.position + Vector2(12, 23), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.93, 0.75))
		no.draw_set_transform(Vector2.ZERO)


func _no_pedaco(grupos: Dictionary, pos: Vector2, coisa: Array) -> void:
	var chave := _chave(pos)
	if not grupos.has(chave):
		grupos[chave] = []
	grupos[chave].append(coisa)


func _desenhar_estrada(no: Node2D, partes: Array) -> void:
	var borda := Color(0.3, 0.24, 0.17)
	var terra := Color(0.47, 0.39, 0.27)
	var meio := Color(0.53, 0.45, 0.32)
	for rota in partes:
		no.draw_polyline(rota, borda, 50.0)
	for rota in partes:
		no.draw_polyline(rota, terra, 40.0)
	for rota in partes:
		no.draw_polyline(rota, meio, 6.0)


func _desenhar_pedaco(no: Node2D, coisas: Array, lista_arvores: Array) -> void:
	# detalhes do chão: todos os risquinhos do pedaço numa chamada só
	var riscos := PackedVector2Array()
	var cores_riscos := PackedColorArray()
	for coisa in coisas:
		if String(coisa[0]) == "detalhe":
			_detalhe(no, coisa[1], coisa[2], coisa[3], riscos, cores_riscos)
	if riscos.size() > 0:
		no.draw_multiline_colors(riscos, cores_riscos, 1.8)
	for coisa in coisas:
		match String(coisa[0]):
			"reflexo":
				var p: Vector2 = coisa[1]
				var cor := Color(0.24, 0.38, 0.46) if not coisa[2] else Color(0.35, 0.5, 0.62)
				no.draw_line(p, p + Vector2(28, 0), cor, 2.0)
				if coisa[2]:
					no.draw_line(p + Vector2(10, 14), p + Vector2(30, 14), Color(cor, 0.6), 2.0)
			"rocha":
				var p: Vector2 = coisa[1][0]
				var r: float = coisa[1][1]
				var pedra: Color = coisa[1][2]
				_disco(no, p + Vector2(4, 5), r, Color(0, 0, 0, 0.25))
				_disco(no, p, r, pedra.darkened(0.15))
				_disco(no, p + Vector2(-1, -1), r * 0.88, pedra)
				_disco(no, p + Vector2(-r * 0.25, -r * 0.25), r * 0.42, pedra.lightened(0.1))
			"pilar":
				var p: Vector2 = coisa[1]
				var r: float = coisa[2]
				_disco(no, p + Vector2(8, 10), r * 1.1, Color(0, 0, 0, 0.35))
				_disco(no, p, r * 1.15, Color(0.3, 0.28, 0.26))
				_disco(no, p, r, Color(0.55, 0.52, 0.47))
				for k in 8:
					var a := k * TAU / 8.0
					no.draw_line(p + Vector2.from_angle(a) * r * 0.35, p + Vector2.from_angle(a) * r * 0.95, Color(0.42, 0.4, 0.36), 1.5)
				_disco(no, p, r * 0.32, Color(0.62, 0.6, 0.55))
				if fmod(p.x * 0.7, 5.0) < 1.5:
					no.draw_line(p + Vector2(-r * 0.6, -r * 0.2), p + Vector2(r * 0.1, r * 0.5), Color(0.25, 0.23, 0.2), 2.0)  # rachadura
			"escada":
				var p: Vector2 = coisa[1]
				var sobe: bool = coisa[2]
				var ret := Rect2(p - Vector2(60, 46), Vector2(120, 92))
				no.draw_rect(Rect2(ret.position + Vector2(8, 10), ret.size), Color(0, 0, 0, 0.35))
				no.draw_rect(ret, Color(0.42, 0.4, 0.37))
				for k in 6:
					var y := ret.position.y + 8 + k * 14
					var cor := Color(0.55, 0.52, 0.48).darkened(k * 0.08 if sobe else (5 - k) * 0.08)
					no.draw_rect(Rect2(Vector2(ret.position.x + 8, y), Vector2(ret.size.x - 16, 10)), cor)
				no.draw_rect(ret, Color(0.15, 0.14, 0.13), false, 3.0)
				var seta := -1.0 if sobe else 1.0
				no.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 18 * seta), p + Vector2(-12, -4 * seta), p + Vector2(12, -4 * seta)]), Color(1, 0.85, 0.4, 0.9))
			"pico":
				var p: Vector2 = coisa[1]
				var h: float = coisa[2]
				var base_e := p + Vector2(-h * 0.7, h * 0.35)
				var base_d := p + Vector2(h * 0.7, h * 0.35)
				var topo := p + Vector2(0, -h * 0.6)
				no.draw_colored_polygon(PackedVector2Array([base_e, topo, base_d]), Color(0.3, 0.28, 0.3))
				no.draw_colored_polygon(PackedVector2Array([topo, base_d, p + Vector2(h * 0.1, h * 0.35)]), Color(0.22, 0.2, 0.23))
				no.draw_colored_polygon(PackedVector2Array([topo, topo.lerp(base_e, 0.3), topo + Vector2(0, h * 0.25), topo.lerp(base_d, 0.3)]), Color(0.9, 0.92, 0.95))
	for a in lista_arvores:
		_desenhar_arvore(no, a)


## Um detalhe do chão conforme a região. Risquinhos vão para a lista (uma chamada só no fim).
func _detalhe(no: Node2D, p: Vector2, tipo: int, sorte: float, riscos: PackedVector2Array, cores_riscos: PackedColorArray) -> void:
	var base := cores[_celula(p)]
	if na_ilha3(p):
		# neve brilhando / lasquinha de gelo
		if tipo < 3:
			_riscos_tufo(p, Color(base.lightened(0.3), 0.8), riscos, cores_riscos, 3, 7.0)
		else:
			_disco(no, p, 3.5, Color(0.85, 0.95, 1.0, 0.7))
		return
	if no_andar_cima(p):
		# rachaduras na pedra
		riscos.append_array(PackedVector2Array([p, p + Vector2(14, 6), p + Vector2(14, 6), p + Vector2(22, 3)]))
		for _k in 2:
			cores_riscos.append(base.darkened(0.3))
		return
	if na_ilha(p) and norte_da_ilha(p) > 0.5:
		if tipo == 0:
			_disco(no, p, 2.5, Color(1.0, 0.45, 0.12, 0.8))  # brasa
		else:
			_disco(no, p, 4.0 + sorte * 3.0, base.darkened(0.25))  # cinza
		return
	if escuridao(p) > 0.5:
		_riscos_tufo(p, Color(0.35, 0.28, 0.38), riscos, cores_riscos, 3, 9.0)
		return
	if e_leste(p) and p.x >= INICIO_COSTA - 100.0:
		_disco(no, p, 2.5 + sorte * 2.5, Color(0.85, 0.8, 0.68))  # conchinha/pedrinha
		return
	if zona(p) > 0.62 and not e_leste(p) and not na_ilha(p):
		if tipo < 2:
			_disco(no, p, 3.0 + sorte * 3.0, base.darkened(0.2))  # pedrinha
		else:
			_riscos_tufo(p, Color(base.lightened(0.15), 0.8), riscos, cores_riscos, 2, 6.0)
		return
	# grama, com uma florzinha de vez em quando
	_riscos_tufo(p, Color(base.lightened(0.12), 0.8), riscos, cores_riscos, 4, 10.0)
	if tipo == 0:
		var flor: Color = [Color(0.95, 0.85, 0.3), Color(0.95, 0.5, 0.6), Color(0.75, 0.6, 1.0), Color(1, 1, 1)][int(sorte * 4.0) % 4]
		_disco(no, p + Vector2(6, -3), 2.6, flor)


func _riscos_tufo(p: Vector2, cor: Color, riscos: PackedVector2Array, cores_riscos: PackedColorArray, n: int, alto: float) -> void:
	for k in n:
		var x := (k - (n - 1) / 2.0) * 3.0
		riscos.append(p + Vector2(x, 0))
		riscos.append(p + Vector2(x * 1.6, -alto * (0.7 + 0.3 * float(k % 2))))
		cores_riscos.append(cor)


## Árvores vistas de cima: sombra, tronco aparecendo, copa em camadas.
func _desenhar_arvore(no: Node2D, a: Dictionary) -> void:
	var p: Vector2 = a["pos"]
	var r: float = a["raio"]
	var tipo: String = a["tipo"]
	if float(a["toco_ate"]) > 0.0:
		# toco cortado
		_disco(no, p + Vector2(2, 3), r * 0.34, Color(0, 0, 0, 0.3))
		_disco(no, p, r * 0.32, Color(0.4, 0.27, 0.15))
		_disco(no, p, r * 0.24, Color(0.72, 0.58, 0.38))
		no.draw_arc(p, r * 0.14, 0, TAU, 12, Color(0.55, 0.4, 0.24), 1.5)
		return
	var semente := p.x * 0.13 + p.y * 0.07
	match tipo:
		"palmeira":
			# folhas longas saindo do centro
			_disco(no, p + Vector2(7, 9), r * 0.7, Color(0, 0, 0, 0.3))
			for k in 7:
				var ang := k * TAU / 7.0 + semente
				var dir := Vector2.from_angle(ang)
				var lado := dir.orthogonal()
				var fim := p + dir * r * 1.25
				no.draw_colored_polygon(PackedVector2Array([p + lado * 2.0, p + dir * r * 0.6 + lado * r * 0.22, fim, p + dir * r * 0.6 - lado * r * 0.22, p - lado * 2.0]), Color(0.18, 0.45, 0.2).darkened(0.15 * (k % 2)))
				no.draw_line(p, fim, Color(0.3, 0.55, 0.25), 1.2)
			_disco(no, p, r * 0.2, Color(0.45, 0.32, 0.18))
			_disco(no, p + Vector2(3, 2), r * 0.1, Color(0.35, 0.5, 0.2))
		"queimada":
			# tronco carbonizado com brasas nas pontas
			var carvao := Color(0.12, 0.1, 0.09)
			_disco(no, p + Vector2(5, 7), r * 0.45, Color(0, 0, 0, 0.35))
			for k in 4:
				var ang := k * TAU / 4.0 + semente
				var fim := p + Vector2.from_angle(ang) * r * 0.7
				no.draw_line(p, fim, carvao, 4.0)
				_disco(no, fim, 2.2, Color(1.0, 0.45, 0.12))
			_disco(no, p, r * 0.3, carvao)
			_disco(no, p, r * 0.14, Color(0.9, 0.35, 0.1))
		"morta":
			var galho := Color(0.3, 0.25, 0.33)
			_disco(no, p + Vector2(5, 7), r * 0.6, Color(0, 0, 0, 0.35))
			for k in 6:
				var ang := k * TAU / 6.0 + p.x * 0.01
				var fim := p + Vector2.from_angle(ang) * r * (0.8 + 0.3 * sin(p.y + k))
				no.draw_line(p, fim, galho, 3.0)
				no.draw_line(fim, fim + Vector2.from_angle(ang + 0.6) * r * 0.35, galho, 2.0)
			_disco(no, p, r * 0.28, galho.lightened(0.05))
		"cristal":
			# aglomerado de cristais de gelo (vistos de cima): lascas saindo do centro
			_disco(no, p + Vector2(7, 9), r * 0.8, Color(0, 0, 0.1, 0.3))
			_disco(no, p, r * 0.95, Color(0.55, 0.75, 1.0, 0.12))
			for k in 6:
				var ang := k * TAU / 6.0 + semente
				var dir := Vector2.from_angle(ang)
				var lado := dir.orthogonal()
				var comp := r * (0.75 + 0.35 * absf(sin(semente * 3.0 + k)))
				var base_l := r * 0.2
				var pts := PackedVector2Array([p - lado * base_l, p + dir * comp * 0.7 - lado * base_l * 0.9, p + dir * comp, p + dir * comp * 0.7 + lado * base_l * 0.9, p + lado * base_l])
				no.draw_colored_polygon(pts, Color(0.45, 0.62, 0.9) if k % 2 == 0 else Color(0.55, 0.5, 0.85))
				no.draw_colored_polygon(PackedVector2Array([p, p + dir * comp * 0.7 - lado * base_l * 0.9, p + dir * comp]), Color(0.75, 0.88, 1.0))
			_disco(no, p, r * 0.22, Color(0.85, 0.95, 1.0))
		"pinheiro", "nevado":
			# estrelas sobrepostas, da maior (escura) para a menor (clara)
			_disco(no, p + Vector2(7, 9), r * 0.95, Color(0, 0, 0, 0.3))
			var escuro := Color(0.08, 0.2, 0.12) if tipo == "pinheiro" else Color(0.14, 0.24, 0.2)
			var claro := Color(0.18, 0.38, 0.22) if tipo == "pinheiro" else Color(0.26, 0.4, 0.34)
			for camada in 3:
				var rc := r * (1.0 - camada * 0.27)
				var cor := escuro.lerp(claro, camada / 2.0)
				var pts := PackedVector2Array()
				var pontas := 9 - camada
				for k in pontas * 2:
					var ang := k * PI / pontas + semente + camada * 0.3
					pts.append(p + Vector2.from_angle(ang) * (rc if k % 2 == 0 else rc * 0.68))
				no.draw_colored_polygon(pts, cor)
				if tipo == "nevado":
					for k in pontas:
						var ang := k * TAU / pontas + semente + camada * 0.3
						_disco(no, p + Vector2.from_angle(ang) * rc * 0.78, rc * 0.12, Color(0.92, 0.94, 0.97))
			_disco(no, p, r * 0.13, Color(0.4, 0.3, 0.18) if tipo == "pinheiro" else Color(0.95, 0.96, 0.98))
		_:
			# carvalho: tufos redondos com contorno escuro e luz no canto
			var copa := Color(0.13, 0.3, 0.17)
			_disco(no, p + Vector2(7, 9), r * 1.05, Color(0, 0, 0, 0.3))
			_disco(no, p + Vector2(r * 0.35, r * 0.55), r * 0.22, Color(0.36, 0.25, 0.14))  # tronco aparecendo
			var tufos := PackedVector2Array()
			for k in 5:
				tufos.append(p + Vector2.from_angle(k * TAU / 5.0 + semente) * r * 0.48)
			for t in tufos:
				_disco(no, t, r * 0.62, copa.darkened(0.35))
			for t in tufos:
				_disco(no, t, r * 0.55, copa)
			_disco(no, p, r * 0.6, copa.lightened(0.05))
			for k in 3:
				_disco(no, p + Vector2.from_angle(semente + k * 2.1) * r * 0.32 + Vector2(-r * 0.15, -r * 0.2), r * 0.24, copa.lightened(0.16))
	if int(a["cortes"]) > 0:
		# marcas de machado
		no.draw_line(p + Vector2(-r * 0.2, r * 0.3), p + Vector2(r * 0.2, r * 0.4), Color(0.9, 0.8, 0.6), 2.0)


## Círculo com poucos lados (bem mais barato que draw_circle, que usa dezenas de vértices).
func _disco(no: Node2D, c: Vector2, r: float, cor: Color) -> void:
	if r < 3.0:
		no.draw_circle(c, r, cor)  # muito pequeno para virar polígono
		return
	var lados := 10 if r < 12.0 else 14
	var pts := PackedVector2Array()
	pts.resize(lados)
	if c.x > 14000.0:
		# longe da origem (ilha 3) a conta do polígono perde precisão: desenha em volta do zero e desloca
		for i in lados:
			pts[i] = Vector2(cos(TAU * i / lados), sin(TAU * i / lados)) * r
		no.draw_set_transform(c)
		no.draw_colored_polygon(pts, cor)
		no.draw_set_transform(Vector2.ZERO)
		return
	for i in lados:
		pts[i] = c + Vector2(cos(TAU * i / lados), sin(TAU * i / lados)) * r
	no.draw_colored_polygon(pts, cor)
