extends RefCounted
## Rascunhos dos bosses novos (níveis 100, 200, 300 e 350): 3 opções por nível para o dono escolher.
## Maiores e mais trabalhados que os monstros do mapa, cada um na cor de uma raridade dos sets.
## Vistos de cima, virados para +X. Unidade: o corpo tem uns 60 de raio (o jogo escala depois).

const V = preload("res://scripts/visual.gd")
const C := Color(0.06, 0.05, 0.06)

const LISTA := {
	100: [["lobisomem", "Lobisomem Branco", "branco"], ["mapinguari", "Mapinguari", "verde"], ["sucuri", "Sucuri Rainha", "verde"]],
	200: [["boitata", "Boitatá Azul", "azul"], ["iara", "Iara Abissal", "azul"], ["colosso", "Colosso de Cristal", "azul"]],
	300: [["lich", "Rei Lich", "roxo"], ["anjo", "Anjo Caído", "roxo"], ["serpente_fim", "Serpente do Fim", "roxo"]],
	350: [["demonio", "Demônio das Cinzas", "laranja"], ["hidra", "Hidra de Brasa", "laranja"], ["dragao", "Dragão Dourado", "dourado"]],
}

const COR_RARIDADE := {
	"branco": Color(0.92, 0.92, 0.9), "verde": Color(0.35, 0.85, 0.35), "azul": Color(0.3, 0.6, 1.0),
	"roxo": Color(0.7, 0.35, 0.95), "laranja": Color(1.0, 0.55, 0.15), "dourado": Color(1.0, 0.84, 0.22),
}


static func desenhar(ci: CanvasItem, id: String, t: float) -> void:
	match id:
		"lobisomem": _lobisomem(ci, t)
		"mapinguari": _mapinguari(ci, t)
		"sucuri": _sucuri(ci, t)
		"boitata": _boitata(ci, t)
		"iara": _iara(ci, t)
		"colosso": _colosso(ci, t)
		"lich": _lich(ci, t)
		"anjo": _anjo(ci, t)
		"serpente_fim": _serpente_fim(ci, t)
		"demonio": _demonio(ci, t)
		"hidra": _hidra(ci, t)
		"dragao": _dragao(ci, t)


# ---------------- ajudantes de volume ----------------

## Oval com contorno, sombra embaixo-direita e brilho em cima-esquerda (luz vindo do alto da tela).
static func _vol(ci: CanvasItem, c: Vector2, rx: float, ry: float, cor: Color, ang: float = 0.0) -> void:
	var a := Vector2.from_angle(ang)
	var b := a.orthogonal()
	ci.draw_colored_polygon(V.elipse(c, a * (rx + 2.5), b * (ry + 2.5), 32), C)
	ci.draw_colored_polygon(V.elipse(c, a * rx, b * ry, 32), cor.darkened(0.3))
	ci.draw_colored_polygon(V.elipse(c - b * ry * 0.12 - a * rx * 0.05, a * rx * 0.9, b * ry * 0.82, 32), cor)
	ci.draw_colored_polygon(V.elipse(c - b * ry * 0.38 - a * rx * 0.15, a * rx * 0.45, b * ry * 0.32, 24), cor.lightened(0.25))


static func _pol(ci: CanvasItem, pts: PackedVector2Array, cor: Color, borda: float = 3.0) -> void:
	var f := pts.duplicate()
	f.append(pts[0])
	ci.draw_polyline(f, C, borda * 2.0, true)
	ci.draw_colored_polygon(pts, cor)


static func _linha(ci: CanvasItem, a: Vector2, b: Vector2, cor: Color, larg: float) -> void:
	ci.draw_line(a, b, C, larg + 4.0, true)
	ci.draw_line(a, b, cor, larg, true)
	ci.draw_line(a, b, cor.lightened(0.18), larg * 0.35, true)


static func _cadeia(ci: CanvasItem, pts: PackedVector2Array, cor: Color, larg: float) -> void:
	ci.draw_polyline(pts, C, larg + 4.0, true)
	ci.draw_polyline(pts, cor.darkened(0.2), larg, true)
	ci.draw_polyline(pts, cor, larg * 0.6, true)
	ci.draw_polyline(pts, cor.lightened(0.25), larg * 0.18, true)


static func _ponta(ci: CanvasItem, base: Vector2, ang: float, comp: float, larg: float, cor: Color, borda: bool = true) -> void:
	var lado := Vector2.from_angle(ang).orthogonal() * larg
	var pts := PackedVector2Array([base + lado, base + Vector2.from_angle(ang) * comp, base - lado])
	if borda:
		_pol(ci, pts, cor, 1.5)
	else:
		ci.draw_colored_polygon(pts, cor)


static func _brilho(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	for k in 6:
		ci.draw_circle(c, r * (1.0 - k * 0.15), Color(cor, 0.05 + k * 0.025))


static func _olho(ci: CanvasItem, c: Vector2, r: float, cor: Color) -> void:
	_brilho(ci, c, r * 3.0, cor)
	ci.draw_circle(c, r + 1.2, C)
	ci.draw_circle(c, r, cor)
	ci.draw_circle(c + Vector2(r * 0.25, -r * 0.25), r * 0.4, Color(1, 1, 1, 0.9))


static func _sombra(ci: CanvasItem, r: float) -> void:
	ci.draw_colored_polygon(V.elipse(Vector2(6, 10), Vector2(r, 0), Vector2(0, r * 0.85), 32), Color(0, 0, 0, 0.18))


static func _garras(ci: CanvasItem, mao: Vector2, ang: float, tam: float, cor: Color) -> void:
	for k in 3:
		_ponta(ci, mao + Vector2.from_angle(ang + (k - 1) * 0.5) * tam * 0.6, ang + (k - 1) * 0.35, tam, tam * 0.22, cor)


# ---------------- nível 100 ----------------

## Lobisomem branco (raridade branca): pelo claro em tufos, cicatrizes, correntes quebradas nos pulsos, olhos vermelhos.
static func _lobisomem(ci: CanvasItem, t: float) -> void:
	var pelo := Color(0.88, 0.87, 0.84)
	_sombra(ci, 52)
	# cauda
	var cauda := PackedVector2Array()
	for k in 8:
		cauda.append(Vector2(-30 - k * 6, sin(t * 3 + k * 0.5) * k * 1.6))
	_cadeia(ci, cauda, pelo.darkened(0.15), 16)
	# pernas de trás
	for s: float in [-1.0, 1.0]:
		_vol(ci, Vector2(-22, 24 * s), 14, 10, pelo.darkened(0.1), 0.3 * s)
		_garras(ci, Vector2(-14, 32 * s), 0.0, 8, Color(0.25, 0.22, 0.2))
	# tronco largo com tufos
	for k in 26:
		var ang := k * TAU / 26.0
		_ponta(ci, Vector2(-4, 0) + Vector2(cos(ang) * 26, sin(ang) * 30), ang + sin(t * 2 + k) * 0.1, 12 + (k % 3) * 4, 5, pelo.darkened(0.12), false)
	_vol(ci, Vector2(-4, 0), 30, 34, pelo)
	for k in 3:
		ci.draw_line(Vector2(-14 + k * 6, -20), Vector2(-4 + k * 6, -8), Color(0.6, 0.2, 0.18), 2.2, true)
	# braços com corrente quebrada
	for s: float in [-1.0, 1.0]:
		var golpe := sin(t * 2.5 + (0.0 if s > 0 else PI)) * 8
		var mao := Vector2(34 + golpe, 40 * s)
		_linha(ci, Vector2(4, 26 * s), mao, pelo.darkened(0.05), 15)
		ci.draw_arc(mao - Vector2(8, 0), 7, 0, TAU, 16, Color(0.45, 0.45, 0.5), 3, true)
		for k in 3:
			ci.draw_arc(mao - Vector2(18 + k * 7, 4 * s * k), 3.5, 0, TAU, 8, Color(0.5, 0.5, 0.55), 2.2, true)
		_garras(ci, mao, 0.15 * s, 12, Color(0.2, 0.18, 0.16))
	# cabeça de lobo
	var h := Vector2(30, 0)
	for k in 9:
		_ponta(ci, h + Vector2(-6, (k - 4) * 4.5), PI + (k - 4) * 0.18, 16, 4, pelo.darkened(0.08), false)
	_vol(ci, h, 17, 15, pelo)
	_pol(ci, PackedVector2Array([h + Vector2(8, -9), h + Vector2(30, -5), h + Vector2(34, 0), h + Vector2(30, 5), h + Vector2(8, 9)]), pelo.lightened(0.05), 1.5)
	ci.draw_circle(h + Vector2(33, 0), 3.2, C)
	for s: float in [-1.0, 1.0]:
		_ponta(ci, h + Vector2(-6, 10 * s), PI - 0.5 * s, 16, 5, pelo.darkened(0.1))
		_ponta(ci, h + Vector2(-5, 10 * s), PI - 0.5 * s, 10, 2.2, Color(0.85, 0.6, 0.6), false)
		_olho(ci, h + Vector2(10, 6.5 * s), 2.6, Color(1, 0.15, 0.1))
		ci.draw_line(h + Vector2(14, 8 * s), h + Vector2(26, 6 * s), C, 1.5, true)


## Mapinguari (verde): gigante coberto de musgo e cipó, um olho só na testa, boca dentada na barriga, garras enormes.
static func _mapinguari(ci: CanvasItem, t: float) -> void:
	var pelo := Color(0.32, 0.45, 0.22)
	_sombra(ci, 58)
	for s: float in [-1.0, 1.0]:
		var bal := sin(t * 2 + s) * 6
		var mao := Vector2(30 + bal, 52 * s)
		_linha(ci, Vector2(0, 34 * s), mao, pelo.darkened(0.1), 20)
		_garras(ci, mao, 0.3 * s, 20, Color(0.88, 0.84, 0.72))
	for k in 34:
		var ang := k * TAU / 34.0
		_ponta(ci, Vector2(cos(ang) * 40, sin(ang) * 38), ang + sin(t * 1.5 + k) * 0.12, 14 + (k % 4) * 4, 6, pelo.darkened(0.25 + 0.05 * (k % 2)), false)
	_vol(ci, Vector2.ZERO, 44, 42, pelo)
	# cipós e folhas
	for k in 5:
		var pts := PackedVector2Array()
		for j in 8:
			pts.append(Vector2(-36 + j * 9, -30 + k * 14 + sin(j * 1.3 + k) * 5))
		ci.draw_polyline(pts, Color(0.2, 0.32, 0.12), 2.6, true)
		for j in [2, 5]:
			ci.draw_colored_polygon(V.elipse(pts[j], Vector2(4, -2), Vector2(1.5, 2.5)), Color(0.45, 0.75, 0.3))
	# boca na barriga
	var abre := 10 + 4 * V.pulso(t, 1.5)
	ci.draw_colored_polygon(V.elipse(Vector2(-6, 0), Vector2(11, 0), Vector2(0, abre + 8), 24), C)
	ci.draw_colored_polygon(V.elipse(Vector2(-6, 0), Vector2(9, 0), Vector2(0, abre + 6), 24), Color(0.4, 0.04, 0.06))
	for k in 7:
		var y := -abre - 2 + k * (abre * 2 + 4) / 6.0
		_ponta(ci, Vector2(-15, y), 0.0, 6, 2, Color(0.95, 0.92, 0.82), false)
		_ponta(ci, Vector2(3, y), PI, 6, 2, Color(0.95, 0.92, 0.82), false)
	# cabeça e olho único
	_vol(ci, Vector2(34, 0), 16, 18, pelo.lightened(0.05))
	_olho(ci, Vector2(40, 0), 8, Color(1, 0.75, 0.15))
	ci.draw_circle(Vector2(41, 0), 3.5, C)
	ci.draw_arc(Vector2(40, 0), 10, -2.4, 2.4, 20, C, 2.2, true)


## Sucuri rainha (verde): cobra gigante em espiral com coroa de chifres e manchas, língua bifurcada.
static func _sucuri(ci: CanvasItem, t: float) -> void:
	var pele := Color(0.3, 0.55, 0.25)
	_sombra(ci, 56)
	var n := 40
	var pts: Array = []
	for k in n:
		var ang := -k * 0.3 + t * 0.3
		pts.append(Vector2.from_angle(ang) * (6.0 + k * 1.25))
	for k in range(n - 1, -1, -1):
		var p: Vector2 = pts[k]
		var r := 15.0 - k * 0.25
		_vol(ci, p, r, r, pele, 0)
		if k % 3 == 0:
			ci.draw_colored_polygon(V.elipse(p, Vector2(r * 0.5, 0), Vector2(0, r * 0.35)), Color(0.12, 0.2, 0.1))
			ci.draw_circle(p, r * 0.18, Color(0.85, 0.75, 0.3))
	var h: Vector2 = pts[0] + Vector2(12, 0)
	_pol(ci, PackedVector2Array([h + Vector2(-12, -13), h + Vector2(14, -10), h + Vector2(26, 0), h + Vector2(14, 10), h + Vector2(-12, 13), h + Vector2(-16, 0)]), pele.lightened(0.08), 2)
	for k in 5:
		_ponta(ci, h + Vector2(-10, (k - 2) * 5), PI + (k - 2) * 0.35, 14, 2.8, Color(0.85, 0.75, 0.3))
	for s: float in [-1.0, 1.0]:
		_olho(ci, h + Vector2(10, 7 * s), 2.8, Color(1, 0.9, 0.2))
	var lingua := h + Vector2(26, 0)
	var sai := 8 + 6 * V.pulso(t, 5)
	ci.draw_line(lingua, lingua + Vector2(sai, 0), Color(0.85, 0.15, 0.2), 2, true)
	for s: float in [-1.0, 1.0]:
		ci.draw_line(lingua + Vector2(sai, 0), lingua + Vector2(sai + 5, 3 * s), Color(0.85, 0.15, 0.2), 1.6, true)


# ---------------- nível 200 ----------------

## Boitatá azul: serpente de fogo-fátuo azul, gomos que brilham, olhões enormes, rastro de chamas frias.
static func _boitata(ci: CanvasItem, t: float) -> void:
	var fogo := Color(0.3, 0.6, 1.0)
	_brilho(ci, Vector2.ZERO, 90, fogo)
	var n := 22
	var pts: Array = []
	for k in n:
		pts.append(Vector2(44 - k * 7.0, sin(t * 2.5 + k * 0.45) * (6 + k * 1.3)))
	for k in range(n - 1, -1, -1):
		var p: Vector2 = pts[k]
		var r := 18.0 - k * 0.6
		for j in 3:
			var ang := PI + (j - 1) * 0.9 + sin(t * 9 + k + j) * 0.3
			_ponta(ci, p, ang, r * (1.3 + 0.4 * sin(t * 8 + k * 1.3 + j)), r * 0.35, Color(0.35, 0.7, 1.0, 0.55), false)
		_vol(ci, p, r, r, Color(0.12, 0.3, 0.75))
		ci.draw_circle(p, r * 0.5, Color(0.6, 0.85, 1.0))
		ci.draw_circle(p, r * 0.25, Color(0.95, 0.98, 1.0))
	var h: Vector2 = pts[0] + Vector2(14, 0)
	_vol(ci, h, 22, 20, Color(0.1, 0.25, 0.65))
	for s: float in [-1.0, 1.0]:
		_olho(ci, h + Vector2(6, 10 * s), 8, Color(0.85, 0.95, 1.0))
		ci.draw_circle(h + Vector2(8, 10 * s), 3.5, Color(0.1, 0.3, 0.9))
	for k in 5:
		_ponta(ci, h + Vector2(18, 0), (k - 2) * 0.25 + sin(t * 10 + k) * 0.15, 14 + 5 * sin(t * 9 + k), 3, Color(0.7, 0.9, 1.0, 0.85), false)


## Iara abissal: sereia gigante de escamas azuis, cabelo de algas, tridente de coral, bolhas e ondas em volta.
static func _iara(ci: CanvasItem, t: float) -> void:
	for k in 4:
		var f := fmod(t * 0.5 + k / 4.0, 1.0)
		ci.draw_arc(Vector2.ZERO, 40 + f * 50, 0, TAU, 60, Color(0.3, 0.6, 1.0, 0.35 * (1 - f)), 3, true)
	_sombra(ci, 50)
	var esc := Color(0.15, 0.38, 0.8)
	var cauda := PackedVector2Array()
	var meio: Array = []
	for k in 12:
		meio.append(Vector2(-k * 6.0, sin(t * 2.5 + k * 0.45) * k * 1.4))
	for k in 12:
		cauda.append(meio[k] + Vector2(0, -(14 - k)))
	for k in range(11, -1, -1):
		cauda.append(meio[k] + Vector2(0, 14 - k))
	_pol(ci, cauda, esc, 2)
	for k in range(1, 11, 2):
		ci.draw_arc(meio[k], 5, -PI / 2, PI / 2, 8, esc.lightened(0.3), 1.6, true)
	var ponta: Vector2 = meio[11]
	_pol(ci, PackedVector2Array([ponta, ponta + Vector2(-22, -22), ponta + Vector2(-12, 0), ponta + Vector2(-22, 22)]), Color(0.3, 0.6, 1.0), 2)
	# tronco, braços e tridente
	_vol(ci, Vector2(10, 0), 16, 15, Color(0.55, 0.75, 0.85))
	var trid := Vector2(26, 22)
	_linha(ci, Vector2(14, 12), trid, Color(0.55, 0.75, 0.85), 6)
	_linha(ci, Vector2(-20, 22), Vector2(46, 22), Color(0.95, 0.55, 0.45), 4)
	for k in 3:
		_ponta(ci, Vector2(46, 22 + (k - 1) * 6), 0.0, 10, 2, Color(0.95, 0.55, 0.45))
	_linha(ci, Vector2(14, -12), Vector2(26, -24), Color(0.55, 0.75, 0.85), 6)
	_brilho(ci, Vector2(28, -26), 14, Color(0.4, 0.9, 1.0))
	# cabelo de algas
	for k in 11:
		var y := (k - 5) * 3.0
		var pts := PackedVector2Array()
		for j in 10:
			pts.append(Vector2(18 - j * 6.0, y * (1 + j * 0.2) + sin(t * 3 + j * 0.7 + k) * j * 1.0))
		ci.draw_polyline(pts, C, 5, true)
		ci.draw_polyline(pts, Color(0.1, 0.35, 0.3), 3, true)
	_vol(ci, Vector2(22, 0), 10, 9, Color(0.6, 0.78, 0.88))
	for s: float in [-1.0, 1.0]:
		_olho(ci, Vector2(28, 4 * s), 1.8, Color(0.5, 1, 1))
	for k in 8:
		var q := Vector2(fmod(t * 25 + k * 17, 90) - 45, sin(k * 1.9) * 50)
		ci.draw_arc(q, 2 + k % 3, 0, TAU, 10, Color(0.7, 0.9, 1.0, 0.6), 1.2, true)


## Colosso de cristal (azul): gigante de pedra escura com cristais azuis crescendo nos ombros e nos punhos.
static func _colosso(ci: CanvasItem, t: float) -> void:
	var pedra := Color(0.3, 0.32, 0.38)
	var cristal := Color(0.35, 0.65, 1.0)
	_sombra(ci, 62)
	for s: float in [-1.0, 1.0]:
		var punho := Vector2(30 + sin(t * 2 + s) * 6, 54 * s)
		_linha(ci, Vector2(0, 34 * s), punho, pedra.darkened(0.1), 22)
		_pol(ci, PackedVector2Array([punho + Vector2(-14, -12), punho + Vector2(12, -14), punho + Vector2(18, 8), punho + Vector2(-10, 14)]), pedra.lightened(0.05))
		for k in 3:
			_cristal(ci, punho + Vector2(4 + k * 3, (k - 1) * 6), 0.3 * (k - 1), 14, cristal)
	_pol(ci, PackedVector2Array([Vector2(-36, -26), Vector2(-8, -40), Vector2(24, -32), Vector2(32, 0), Vector2(24, 32), Vector2(-8, 40), Vector2(-36, 26), Vector2(-42, 0)]), pedra)
	_pol(ci, PackedVector2Array([Vector2(-26, -18), Vector2(-6, -30), Vector2(14, -22), Vector2(10, -4), Vector2(-20, -2)]), pedra.lightened(0.12), 1)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			_cristal(ci, Vector2(-14 + k * 8, 30 * s), PI / 2 * s + (k - 1.5) * 0.3, 22 - absf(k - 1.5) * 4, cristal)
	for k in 5:
		_cristal(ci, Vector2(-30, (k - 2) * 9), PI + (k - 2) * 0.3, 18, cristal)
	var luz := Color(0.6, 0.9, 1.0, 0.7 + 0.3 * V.pulso(t, 2))
	ci.draw_polyline(PackedVector2Array([Vector2(-20, 14), Vector2(-6, 6), Vector2(6, 12), Vector2(18, 4)]), luz, 2.6, true)
	_pol(ci, PackedVector2Array([Vector2(20, -14), Vector2(40, -10), Vector2(44, 0), Vector2(40, 10), Vector2(20, 14)]), pedra.lightened(0.08))
	_olho(ci, Vector2(36, -5), 2.6, Color(0.6, 0.95, 1.0))
	_olho(ci, Vector2(36, 5), 2.6, Color(0.6, 0.95, 1.0))


static func _cristal(ci: CanvasItem, base: Vector2, ang: float, comp: float, cor: Color) -> void:
	var d := Vector2.from_angle(ang)
	var o := d.orthogonal() * comp * 0.22
	var pts := PackedVector2Array([base + o, base + d * comp * 0.75 + o, base + d * comp, base + d * comp * 0.75 - o, base - o])
	_pol(ci, pts, cor.darkened(0.15), 1.2)
	ci.draw_colored_polygon(PackedVector2Array([base, base + d * comp * 0.75 + o, base + d * comp]), cor.lightened(0.35))


# ---------------- nível 300 ----------------

## Rei Lich (roxo): esqueleto de mago num manto roxo enorme, coroa, cajado com caveira e almas girando.
static func _lich(ci: CanvasItem, t: float) -> void:
	var roxo := Color(0.42, 0.18, 0.6)
	_brilho(ci, Vector2.ZERO, 80, Color(0.6, 0.3, 0.9))
	for k in 5:
		var ang := t * 1.2 + k * TAU / 5.0
		var q := Vector2.from_angle(ang) * 62
		ci.draw_colored_polygon(V.elipse(q, Vector2(7, 0), Vector2(0, 5)), Color(0.75, 0.6, 1.0, 0.6))
		_ponta(ci, q, ang - PI / 2, 14, 4, Color(0.75, 0.6, 1.0, 0.35), false)
		ci.draw_circle(q + Vector2(2, -1.5), 1, C)
		ci.draw_circle(q + Vector2(2, 1.5), 1, C)
	var manto := PackedVector2Array([Vector2(16, -30)])
	for k in 13:
		var ang := -PI / 2 - 0.15 - k * 0.25
		manto.append(Vector2.from_angle(ang) * (46 + (k % 2) * 8 + sin(t * 2 + k) * 3))
	manto.append(Vector2(16, 30))
	_pol(ci, manto, roxo)
	for k in 5:
		ci.draw_line(Vector2(0, (k - 2) * 10), Vector2.from_angle(PI + (k - 2) * 0.4) * 44, roxo.darkened(0.35), 2, true)
	ci.draw_polyline(manto, Color(0.95, 0.8, 0.3), 2, true)
	_vol(ci, Vector2(4, 0), 16, 24, roxo.lightened(0.1))
	# mãos de osso e cajado
	var cab := Vector2(46, 30)
	_linha(ci, Vector2(-30, 30), cab, Color(0.3, 0.22, 0.18), 5)
	_brilho(ci, cab, 26, Color(0.7, 0.3, 1.0))
	_vol(ci, cab, 8, 7, Color(0.92, 0.9, 0.82))
	ci.draw_circle(cab + Vector2(3, -2.5), 1.8, Color(0.8, 0.4, 1.0))
	ci.draw_circle(cab + Vector2(3, 2.5), 1.8, Color(0.8, 0.4, 1.0))
	for s: float in [-1.0, 1.0]:
		for k in 4:
			ci.draw_line(Vector2(18, 26 * s), Vector2(26, (26 + (k - 1.5) * 3) * s), Color(0.92, 0.9, 0.82), 1.6, true)
	# crânio com coroa
	_vol(ci, Vector2(14, 0), 12, 11, Color(0.92, 0.9, 0.82))
	for s: float in [-1.0, 1.0]:
		ci.draw_circle(Vector2(19, 4.5 * s), 3.2, C)
		_olho(ci, Vector2(19, 4.5 * s), 1.4, Color(0.8, 0.4, 1.0))
	for k in 7:
		var ang := PI / 2 + k * PI / 6.0
		_ponta(ci, Vector2(14, 0) + Vector2.from_angle(ang) * 11, ang, 8, 2.4, Color(1, 0.84, 0.22))
	ci.draw_arc(Vector2(14, 0), 11.5, PI / 2, 3 * PI / 2, 20, Color(1, 0.84, 0.22), 3, true)
	ci.draw_circle(Vector2(3, 0), 2.4, Color(0.75, 0.3, 1.0))


## Anjo caído (roxo): seis asas negras-roxas com penas em brasa violeta, auréola quebrada, espada de luz.
static func _anjo(ci: CanvasItem, t: float) -> void:
	_brilho(ci, Vector2.ZERO, 70, Color(0.6, 0.25, 0.9))
	var bate := sin(t * 1.8) * 0.1
	for par in 3:
		for s: float in [-1.0, 1.0]:
			var raiz := Vector2(-4 - par * 6, 8 * s)
			var pts := PackedVector2Array([raiz])
			for k in 8:
				var ang := (PI / 2 - 0.75 + par * 0.55 + k * 0.16 + bate) * s
				pts.append(raiz + Vector2.from_angle(ang) * (70 - par * 14 - absf(k - 3.5) * 5))
			_pol(ci, pts, Color(0.16, 0.08, 0.22).lightened(par * 0.06), 1.5)
			for k in range(1, 9):
				ci.draw_line(raiz, pts[k], Color(0.4, 0.22, 0.55), 1.4, true)
				_ponta(ci, pts[k], (pts[k] - raiz).angle(), 7, 2.4, Color(0.7, 0.35, 1.0, 0.85), false)
	_vol(ci, Vector2.ZERO, 14, 18, Color(0.82, 0.78, 0.86))
	ci.draw_line(Vector2(-10, 0), Vector2(10, 0), Color(0.3, 0.15, 0.4), 4, true)
	var mao := Vector2(14, 18)
	_linha(ci, Vector2(4, 12), mao, Color(0.82, 0.78, 0.86), 6)
	ci.draw_line(mao + Vector2(-8, 0), mao + Vector2(66, 0), Color(0.75, 0.45, 1.0, 0.35), 12, true)
	ci.draw_line(mao + Vector2(-8, 0), mao + Vector2(66, 0), Color(0.95, 0.85, 1.0), 4, true)
	ci.draw_line(mao + Vector2(0, -8), mao + Vector2(0, 8), Color(0.95, 0.8, 0.35), 3.5, true)
	_vol(ci, Vector2(8, 0), 9, 8.5, Color(0.88, 0.84, 0.9))
	for k in 8:
		ci.draw_line(Vector2(4, (k - 3.5) * 2), Vector2(-14, (k - 3.5) * 3.2), Color(0.85, 0.85, 0.9), 1.6, true)
	ci.draw_arc(Vector2(8, 0), 16, 0.5, TAU - 1.4, 30, Color(1, 0.85, 0.35), 3, true)
	ci.draw_arc(Vector2(8, 0), 16, TAU - 1.0, TAU + 0.3, 8, Color(1, 0.85, 0.35, 0.45), 3, true)
	for s: float in [-1.0, 1.0]:
		_olho(ci, Vector2(13, 3 * s), 1.4, Color(0.85, 0.3, 1.0))


## Serpente do Fim (roxo): verme colossal enrolado em anéis de osso, bocarra redonda cheia de dentes, vórtice roxo.
static func _serpente_fim(ci: CanvasItem, t: float) -> void:
	var corpo := Color(0.3, 0.16, 0.38)
	for k in 3:
		ci.draw_arc(Vector2.ZERO, 70 + k * 6, t * (0.5 + k * 0.2), t * (0.5 + k * 0.2) + 4.0, 40, Color(0.7, 0.35, 1.0, 0.3), 3, true)
	_sombra(ci, 64)
	var n := 36
	for k in range(n - 1, -1, -1):
		var ang := -k * 0.36 + t * 0.35
		var p := Vector2.from_angle(ang) * (12.0 + k * 1.45)
		var rr := 20.0 - k * 0.32
		if k % 3 == 0:
			_vol(ci, p, rr * 1.05, rr * 1.05, Color(0.85, 0.82, 0.74))
			for j in 2:
				var a2 := ang + PI / 2 + j * PI
				_ponta(ci, p + Vector2.from_angle(a2) * rr, a2, 7, 2.4, Color(0.85, 0.82, 0.74))
		else:
			_vol(ci, p, rr, rr, corpo)
			ci.draw_circle(p, rr * 0.3, Color(0.75, 0.35, 1.0, 0.55))
	var h := Vector2.from_angle(t * 0.35) * 8
	_vol(ci, h, 24, 24, corpo.lightened(0.1))
	ci.draw_circle(h, 18, C)
	ci.draw_circle(h, 16, Color(0.35, 0.04, 0.12))
	for anel in 2:
		for k in 18:
			var ang := k * TAU / 18.0 + t * (0.5 if anel == 0 else -0.7)
			var r := 16.0 - anel * 6
			_ponta(ci, h + Vector2.from_angle(ang) * r, ang + PI, 7 - anel * 2, 1.8, Color(0.95, 0.92, 0.82))
	_brilho(ci, h, 10, Color(0.8, 0.4, 1.0))
	ci.draw_circle(h, 3.5, Color(0.9, 0.6, 1.0))


# ---------------- nível 350 ----------------

## Demônio das Cinzas (laranja): demônio grandão de pele vermelha, chifres curvos, asas de morcego,
## chicote de fogo numa mão e lâmina na outra, rachaduras de lava pelo corpo.
static func _demonio(ci: CanvasItem, t: float) -> void:
	var pele := Color(0.72, 0.16, 0.08)
	_brilho(ci, Vector2.ZERO, 90, Color(1, 0.45, 0.1))
	# asas de morcego
	var bate := sin(t * 2.2) * 0.14
	for s: float in [-1.0, 1.0]:
		var raiz := Vector2(-10, 14 * s)
		var dedos: Array = []
		for k in 4:
			dedos.append(raiz + Vector2.from_angle((PI / 2 - 0.55 + k * 0.36 + bate) * s) * (76 - k * 8))
		var pts := PackedVector2Array([raiz])
		for k in 4:
			pts.append(dedos[k])
			if k < 3:
				var meio: Vector2 = (dedos[k] + dedos[k + 1]) * 0.5
				pts.append(meio + (raiz - meio) * 0.22)
		pts.append(raiz + Vector2(-26, 2 * s))
		_pol(ci, pts, Color(0.35, 0.06, 0.05), 2)
		for k in 4:
			_linha(ci, raiz, dedos[k], Color(0.5, 0.1, 0.07), 3)
			_ponta(ci, dedos[k], (dedos[k] - raiz).angle(), 9, 2.4, Color(0.15, 0.1, 0.08))
	# cauda com ponta de flecha
	var cauda := PackedVector2Array()
	for k in 10:
		cauda.append(Vector2(-26 - k * 6, sin(t * 2.6 + k * 0.6) * k * 1.8))
	_cadeia(ci, cauda, pele.darkened(0.1), 9)
	var fim: Vector2 = cauda[9]
	_pol(ci, PackedVector2Array([fim + Vector2(2, -7), fim + Vector2(-14, 0), fim + Vector2(2, 7), fim + Vector2(-3, 0)]), pele.darkened(0.2), 1.5)
	# corpo musculoso
	_vol(ci, Vector2(-2, 0), 30, 34, pele)
	for s: float in [-1.0, 1.0]:
		_vol(ci, Vector2(6, 26 * s), 15, 13, pele.lightened(0.04))
		for k in 3:
			_ponta(ci, Vector2(2 + (k - 1) * 7, 34 * s), PI / 2 * s + (k - 1) * 0.2, 10, 2.6, Color(0.2, 0.15, 0.12))
	var lava := Color(1, 0.6 + 0.2 * V.pulso(t, 2), 0.15)
	ci.draw_polyline(PackedVector2Array([Vector2(-22, -10), Vector2(-12, -4), Vector2(-16, 6), Vector2(-4, 14)]), lava, 2.2, true)
	ci.draw_polyline(PackedVector2Array([Vector2(-6, -22), Vector2(2, -12), Vector2(-2, -4), Vector2(8, 2)]), lava, 2.0, true)
	ci.draw_polyline(PackedVector2Array([Vector2(-20, 18), Vector2(-10, 22), Vector2(-6, 28)]), lava, 1.8, true)
	# braço direito com chicote de fogo
	var mao_d := Vector2(30, 44)
	_linha(ci, Vector2(8, 30), mao_d, pele, 13)
	var chicote := PackedVector2Array([mao_d])
	for k in 14:
		chicote.append(mao_d + Vector2(k * 7.0, sin(t * 6 + k * 0.6) * k * 1.4 + k * 1.5))
	ci.draw_polyline(chicote, Color(1, 0.4, 0.05, 0.5), 9, true)
	ci.draw_polyline(chicote, Color(1, 0.8, 0.3), 3, true)
	_garras(ci, mao_d, 0.3, 9, Color(0.15, 0.1, 0.08))
	# braço esquerdo com lâmina
	var mao_e := Vector2(32, -42)
	_linha(ci, Vector2(8, -30), mao_e, pele, 13)
	var lam_ang := -0.5 + sin(t * 2) * 0.15
	var lam := PackedVector2Array([mao_e + Vector2.from_angle(lam_ang + PI / 2) * 5, mao_e + Vector2.from_angle(lam_ang) * 56, mao_e + Vector2.from_angle(lam_ang) * 60 + Vector2.from_angle(lam_ang - PI / 2) * 8, mao_e + Vector2.from_angle(lam_ang - PI / 2) * 6])
	_pol(ci, lam, Color(0.25, 0.22, 0.24), 1.5)
	ci.draw_line(mao_e, mao_e + Vector2.from_angle(lam_ang) * 54, Color(1, 0.55, 0.15), 1.8, true)
	_garras(ci, mao_e, -0.3, 9, Color(0.15, 0.1, 0.08))
	# cabeça com chifres curvos
	var h := Vector2(30, 0)
	for s: float in [-1.0, 1.0]:
		var chifre := PackedVector2Array()
		for k in 7:
			var ang := (PI - 0.4 - k * 0.32) * s
			chifre.append(h + Vector2(-4, 6 * s) + Vector2.from_angle(ang) * (8 + k * 3.2))
		_cadeia(ci, chifre, Color(0.25, 0.2, 0.18), 6)
	_vol(ci, h, 16, 15, pele.lightened(0.05))
	_pol(ci, PackedVector2Array([h + Vector2(6, -9), h + Vector2(20, -5), h + Vector2(22, 0), h + Vector2(20, 5), h + Vector2(6, 9)]), pele.darkened(0.05), 1.5)
	for s: float in [-1.0, 1.0]:
		_olho(ci, h + Vector2(10, 6 * s), 2.6, Color(1, 0.9, 0.2))
		_ponta(ci, h + Vector2(19, 3 * s), 0.0, 6, 1.4, Color(0.95, 0.92, 0.82), false)
	_brilho(ci, h + Vector2(24, 0), 10 * V.pulso(t, 1.2), Color(1, 0.5, 0.1))


## Hidra de brasa (laranja): corpo de lagarto blindado com placas de magma e cinco cabeças em pescoços compridos.
static func _hidra(ci: CanvasItem, t: float) -> void:
	var esc := Color(0.55, 0.2, 0.08)
	_sombra(ci, 60)
	var cauda := PackedVector2Array()
	for k in 10:
		cauda.append(Vector2(-30 - k * 7, sin(t * 2 + k * 0.5) * k * 1.6))
	_cadeia(ci, cauda, esc.darkened(0.1), 16 - 0.0)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			_vol(ci, Vector2(-18 + k * 26, 32 * s), 11, 8, esc.darkened(0.1), 0.4 * s)
			_garras(ci, Vector2(-10 + k * 26, 38 * s), 0.3 * s, 8, Color(0.2, 0.15, 0.12))
	_vol(ci, Vector2(-4, 0), 36, 30, esc)
	for k in 7:
		var x := -30.0 + k * 9
		_pol(ci, PackedVector2Array([Vector2(x - 4, -4), Vector2(x + 2, -14 + (k % 2) * 3), Vector2(x + 6, -2), Vector2(x + 2, 6)]), Color(0.3, 0.12, 0.08), 1)
		ci.draw_line(Vector2(x - 2, 0), Vector2(x + 4, -2), Color(1, 0.6, 0.15), 1.8, true)
	for i in 5:
		var base_ang := (i - 2) * 0.45
		var bal := sin(t * 2.2 + i * 1.7) * 0.3
		var raiz := Vector2(24, (i - 2) * 9)
		var pts := PackedVector2Array([raiz])
		var p := raiz
		for j in 7:
			p += Vector2.from_angle(base_ang + bal * (j / 6.0)) * 7.5
			pts.append(p)
		_cadeia(ci, pts, esc.lightened(0.08), 11)
		var ang := base_ang + bal
		var h := p + Vector2.from_angle(ang) * 4
		var d := Vector2.from_angle(ang)
		var o := d.orthogonal()
		_pol(ci, PackedVector2Array([h + o * 8 - d * 4, h + d * 8 + o * 5, h + d * 16, h + d * 8 - o * 5, h - o * 8 - d * 4]), esc.lightened(0.15), 1.5)
		for s: float in [-1.0, 1.0]:
			_ponta(ci, h - d * 3 + o * 6 * s, ang + PI - 0.5 * s, 10, 2, Color(0.25, 0.2, 0.18))
			_olho(ci, h + d * 5 + o * 3.5 * s, 1.5, Color(1, 0.9, 0.3))
		if i == 2 or i == (int(t * 1.5) % 5):
			for k in 3:
				_ponta(ci, h + d * 16, ang + (k - 1) * 0.25, 18 + 6 * sin(t * 10 + k), 3, Color(1, 0.5 + 0.15 * k, 0.1, 0.85), false)


## Dragão dourado (dourado): dragão de escamas de ouro, asas enormes de membrana clara, chifres e joias, sopro de luz.
static func _dragao(ci: CanvasItem, t: float) -> void:
	var ouro := Color(1.0, 0.8, 0.22)
	_brilho(ci, Vector2.ZERO, 95, Color(1, 0.85, 0.3))
	var bate := sin(t * 2.0) * 0.16
	for s: float in [-1.0, 1.0]:
		var raiz := Vector2(0, 14 * s)
		var dedos: Array = []
		for k in 5:
			dedos.append(raiz + Vector2.from_angle((PI / 2 - 0.65 + k * 0.32 + bate) * s) * (86 - absf(k - 1.5) * 10))
		var pts := PackedVector2Array([raiz])
		for k in 5:
			pts.append(dedos[k])
			if k < 4:
				var meio: Vector2 = (dedos[k] + dedos[k + 1]) * 0.5
				pts.append(meio + (raiz - meio) * 0.18)
		pts.append(raiz + Vector2(-30, 4 * s))
		_pol(ci, pts, Color(0.95, 0.88, 0.62), 2)
		for k in 5:
			_linha(ci, raiz, dedos[k], ouro.darkened(0.15), 3.5)
			_ponta(ci, dedos[k], (dedos[k] - raiz).angle(), 8, 2.4, Color(0.95, 0.95, 0.9))
	var cauda := PackedVector2Array()
	for k in 12:
		cauda.append(Vector2(-26 - k * 6.5, sin(t * 2 + k * 0.5) * k * 1.7))
	_cadeia(ci, cauda, ouro.darkened(0.1), 14 - 0.0)
	for k in range(0, 12, 2):
		_ponta(ci, cauda[k], -PI / 2, 7, 2.4, Color(0.95, 0.95, 0.9), false)
	_vol(ci, Vector2(-2, 0), 30, 24, ouro)
	for k in 6:
		_ponta(ci, Vector2(-24 + k * 8, 0), -PI / 2, 9, 3, Color(0.95, 0.95, 0.9))
	for k in 12:
		var q := Vector2(-18 + (k % 4) * 10, -10 + (k / 4) * 10)
		ci.draw_arc(q, 4, 0.3, PI - 0.3, 6, ouro.darkened(0.3), 1.4, true)
	var pesc := PackedVector2Array()
	for k in 6:
		pesc.append(Vector2(22 + k * 5, sin(t * 1.5 + k * 0.4) * 3))
	_cadeia(ci, pesc, ouro, 14)
	var h: Vector2 = pesc[5] + Vector2(8, 0)
	for s: float in [-1.0, 1.0]:
		var chifre := PackedVector2Array()
		for k in 5:
			chifre.append(h + Vector2(-4, 6 * s) + Vector2.from_angle((PI - 0.3 - k * 0.12) * s) * (4 + k * 4))
		_cadeia(ci, chifre, Color(0.95, 0.95, 0.88), 4)
	_pol(ci, PackedVector2Array([h + Vector2(-8, -11), h + Vector2(14, -7), h + Vector2(24, 0), h + Vector2(14, 7), h + Vector2(-8, 11), h + Vector2(-12, 0)]), ouro.lightened(0.1), 2)
	_olho(ci, h + Vector2(4, 0), 2.6, Color(0.25, 0.6, 1.0))
	for s: float in [-1.0, 1.0]:
		_olho(ci, h + Vector2(8, 6 * s), 2.0, Color(1, 0.3, 0.1))
	var forca := V.pulso(t, 0.8)
	_brilho(ci, h + Vector2(30, 0), 18 * forca, Color(1, 0.95, 0.6))
