extends Node2D
## Gera e desenha o mapa aberto: chão, lagos, árvores, rochas e limites.
## O sul é verde e mais seguro; quanto mais ao norte, mais cinza e perigoso.

const TAMANHO := Vector2(6000, 6000)
const CELULA := 80

var colunas := 0
var linhas := 0
var agua := PackedByteArray()
var cores := PackedColorArray()
var arvores: Array = []    # [pos, raio, zona]
var rochas: Array = []     # [pos, raio]
var pos_arbustos: Array = []

var inicio := Vector2(3000, 5600)
var arena_chefe := Vector2(3000, 560)
var pontos_fogueira: Array = [
	Vector2(3000, 5480),
	Vector2(1500, 4300),
	Vector2(4450, 3700),
	Vector2(2300, 2600),
	Vector2(3900, 1900),
	Vector2(3000, 1250),
]


## 0 no extremo sul, 1 no extremo norte.
func zona(pos: Vector2) -> float:
	return clampf(1.0 - pos.y / TAMANHO.y, 0.0, 1.0)


func is_agua(pos: Vector2) -> bool:
	var cx := int(pos.x / CELULA)
	var cy := int(pos.y / CELULA)
	if cx < 0 or cy < 0 or cx >= colunas or cy >= linhas:
		return false
	return agua[cy * colunas + cx] == 1


func _area_protegida(pos: Vector2, folga: float) -> bool:
	if pos.distance_to(inicio) < 260.0 + folga:
		return true
	if pos.distance_to(arena_chefe) < 480.0 + folga:
		return true
	for p in pontos_fogueira:
		if pos.distance_to(p) < 200.0 + folga:
			return true
	return false


func gerar(semente: int) -> void:
	colunas = int(TAMANHO.x / CELULA)
	linhas = int(TAMANHO.y / CELULA)
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.08
	var ruido_agua := FastNoiseLite.new()
	ruido_agua.seed = semente + 7
	ruido_agua.frequency = 0.05
	agua.resize(colunas * linhas)
	cores.resize(colunas * linhas)

	var verde := Color(0.16, 0.21, 0.17)
	var cinza := Color(0.36, 0.37, 0.39)
	var neve := Color(0.62, 0.64, 0.67)
	for y in linhas:
		for x in colunas:
			var centro := Vector2((x + 0.5) * CELULA, (y + 0.5) * CELULA)
			var z := zona(centro)
			var base: Color
			if z < 0.55:
				base = verde.lerp(cinza, smoothstep(0.25, 0.55, z))
			else:
				base = cinza.lerp(neve, smoothstep(0.7, 0.95, z))
			var n := ruido.get_noise_2d(x, y)
			var i := y * colunas + x
			cores[i] = base.lightened(n * 0.06) if n > 0.0 else base.darkened(-n * 0.08)
			var na := ruido_agua.get_noise_2d(x, y)
			var e_agua := na < -0.42 and z < 0.88 and not _area_protegida(centro, 0.0)
			agua[i] = 1 if e_agua else 0

	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	for _i in 520:
		var p := Vector2(rng.randf_range(80, TAMANHO.x - 80), rng.randf_range(80, TAMANHO.y - 80))
		if is_agua(p) or _area_protegida(p, 40.0):
			continue
		var r := rng.randf_range(18, 30)
		arvores.append([p, r, zona(p)])
		_criar_colisor(p, r * 0.55)
	for _i in 160:
		var p := Vector2(rng.randf_range(80, TAMANHO.x - 80), rng.randf_range(80, TAMANHO.y - 80))
		if is_agua(p) or _area_protegida(p, 40.0):
			continue
		var r := rng.randf_range(12, 24)
		rochas.append([p, r])
		_criar_colisor(p, r)
	for _i in 140:
		var p := Vector2(rng.randf_range(100, TAMANHO.x - 100), rng.randf_range(1800, TAMANHO.y - 100))
		if is_agua(p) or _area_protegida(p, -120.0):
			continue
		pos_arbustos.append(p)
	# arbustos garantidos perto do início
	pos_arbustos.append(inicio + Vector2(-180, -120))
	pos_arbustos.append(inicio + Vector2(200, -60))
	_criar_bordas()
	_montar_desenho()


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


const TAM_PEDACO := 750.0

## O chão vira uma textura pequena (1 pixel por célula) esticada: 1 desenho só.
## Árvores, rochas e lagos ficam em pedaços de 750x750, e o Godot pula
## os pedaços que estão fora da tela.
func _montar_desenho() -> void:
	var imagem := Image.create(colunas, linhas, false, Image.FORMAT_RGBA8)
	var cor_agua := Color(0.16, 0.27, 0.34)
	for y in linhas:
		for x in colunas:
			var i := y * colunas + x
			imagem.set_pixel(x, y, cor_agua if agua[i] == 1 else cores[i])
	var chao := Sprite2D.new()
	chao.name = "Chao"
	chao.texture = ImageTexture.create_from_image(imagem)
	chao.centered = false
	chao.scale = Vector2(CELULA, CELULA)
	chao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chao.z_index = -2
	add_child(chao)

	var grupos := {}
	for arvore in arvores:
		_no_pedaco(grupos, arvore[0], ["arvore", arvore])
	for rocha in rochas:
		_no_pedaco(grupos, rocha[0], ["rocha", rocha])
	for y in linhas:
		for x in colunas:
			if agua[y * colunas + x] == 1 and (x * 7 + y * 13) % 5 == 0:
				var p := Vector2(x * CELULA + 20, y * CELULA + 40)
				_no_pedaco(grupos, p, ["reflexo", p])
	for chave in grupos.keys():
		var pedaco := Node2D.new()
		pedaco.z_index = -1
		add_child(pedaco)
		pedaco.draw.connect(_desenhar_pedaco.bind(pedaco, grupos[chave]))
		pedaco.queue_redraw()
	var arena := Node2D.new()
	arena.z_index = -1
	add_child(arena)
	arena.draw.connect(func():
		arena.draw_circle(arena_chefe, 470.0, Color(0.3, 0.12, 0.1, 0.35))
		arena.draw_arc(arena_chefe, 470.0, 0, TAU, 96, Color(0.6, 0.22, 0.15, 0.8), 6.0, true))
	arena.queue_redraw()


func _no_pedaco(grupos: Dictionary, pos: Vector2, coisa: Array) -> void:
	var chave := Vector2i(int(pos.x / TAM_PEDACO), int(pos.y / TAM_PEDACO))
	if not grupos.has(chave):
		grupos[chave] = []
	grupos[chave].append(coisa)


func _desenhar_pedaco(no: Node2D, coisas: Array) -> void:
	var cor_reflexo := Color(0.24, 0.38, 0.46)
	# reflexos e rochas primeiro, árvores por cima
	for coisa in coisas:
		match String(coisa[0]):
			"reflexo":
				var p: Vector2 = coisa[1]
				no.draw_line(p, p + Vector2(28, 0), cor_reflexo, 2.0)
			"rocha":
				var p: Vector2 = coisa[1][0]
				var r: float = coisa[1][1]
				no.draw_circle(p + Vector2(4, 5), r, Color(0, 0, 0, 0.25))
				no.draw_circle(p, r, Color(0.42, 0.42, 0.45))
				no.draw_circle(p + Vector2(-r * 0.25, -r * 0.25), r * 0.45, Color(0.5, 0.5, 0.53))
	for coisa in coisas:
		if String(coisa[0]) == "arvore":
			var p: Vector2 = coisa[1][0]
			var r: float = coisa[1][1]
			var z: float = coisa[1][2]
			var copa := Color(0.12, 0.27, 0.16).lerp(Color(0.3, 0.3, 0.32), smoothstep(0.4, 0.75, z))
			no.draw_circle(p + Vector2(6, 8), r, Color(0, 0, 0, 0.3))
			no.draw_circle(p, r, copa)
			no.draw_circle(p + Vector2(-r * 0.3, -r * 0.3), r * 0.5, copa.lightened(0.12))
