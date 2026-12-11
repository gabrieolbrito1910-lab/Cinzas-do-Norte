extends RefCounted
## Desenho das magias e dos ataques por elemento (11/12, dono). Tudo em código, sem imagens.
##
## Elementos por vocação:
##  mago        arma ENERGIA (orbe)   · single FOGO   · área FOGO
##  arqueiro    arma FÍSICO (flecha)  · single SAGRADO · área SAGRADO
##  curandeiro  arma GELO (orbe)      · single TERRA  · área TERRA
##  guerreiro   FÍSICO em tudo (golpe e giro)
##
## Cada animação tem opções (variantes 1, 2, 3). A escolhida fica em `Data.ESTILO_MAGIA`; a vitrine
## (`tests/vitrine_magias.gd`) grava todas para o dono aprovar. Os nomes das opções estão em OPCOES.
## Projéteis: `projetil(ci, elemento, variante, t, dir, rastro)`; efeitos: `efeito(ci, tipo, variante, k, raio, t, ap, dir, semente)`.
## `ap` = achatamento da câmera inclinada: o que fica "em pé" (pilar, espinho, meteoro caindo) é esticado por 1/ap.

const OPCOES := {
	"energia": ["Esfera elétrica", "Raio em zigue-zague", "Plasma roxo"],
	"gelo": ["Caco de gelo", "Floco girando"],
	"flecha": ["Flecha com vento", "Flecha com rastro branco"],
	"fogo": ["Bola de fogo viva", "Cometa"],
	"sagrado": ["Flecha de luz", "Lança que cai do céu", "Estrela de luz"],
	"terra": ["Pedrada", "Espinho de pedra no alvo"],
	"explosao": ["Explosão", "Meteoro", "Pilar de fogo"],
	"chuva": ["Chuva de luz", "Círculo sagrado", "Estrela que explode"],
	"terremoto": ["Terremoto", "Anéis de espinhos", "Pedregulho"],
	"golpe": ["Corte", "Impacto"],
	"giro": ["Redemoinho de aço", "Onda de choque"],
}

## Duração (s) de cada efeito; [tipo, variante] → s. Sem entrada: 0,35.
const DURACAO := {
	"impacto": 0.28,
	"explosao1": 0.6, "explosao2": 0.85, "explosao3": 0.8,
	"chuva1": 0.65, "chuva2": 0.75, "chuva3": 0.5,
	"terremoto1": 0.75, "terremoto2": 0.75, "terremoto3": 0.8,
	"golpe1": 0.3, "golpe2": 0.32,
	"giro1": 0.42, "giro2": 0.5,
	"espinho": 0.55, "lanca_ceu": 0.55,
}
## Quando o dano entra (fração da duração) nos efeitos que caem do céu / sobem do chão.
const IMPACTO := {"explosao2": 0.36, "explosao3": 0.3, "chuva1": 0.2, "chuva2": 0.35, "chuva3": 0.08,
	"terremoto1": 0.12, "terremoto2": 0.15, "terremoto3": 0.36, "espinho": 0.18, "lanca_ceu": 0.25}

const OURO := Color(1.0, 0.86, 0.35)
const OURO_CLARO := Color(1.0, 0.97, 0.75)
const TERRA := Color(0.52, 0.38, 0.24)
const TERRA_ESCURA := Color(0.33, 0.24, 0.15)
const TERRA_CLARA := Color(0.72, 0.6, 0.44)
const POEIRA := Color(0.78, 0.7, 0.55)
const ENERGIA := Color(0.55, 0.85, 1.0)
const GELO := Color(0.72, 0.93, 1.0)


static func duracao(tipo: String, variante: int) -> float:
	return float(DURACAO.get(tipo + str(variante), DURACAO.get(tipo, 0.35)))


static func instante_impacto(tipo: String, variante: int) -> float:
	return float(IMPACTO.get(tipo + str(variante), IMPACTO.get(tipo, 0.0)))


## Número "aleatório" fixo (0..1) para a mesma semente: o desenho não pisca de um quadro para o outro.
static func h(n: float) -> float:
	var x := sin(n * 12.9898 + 78.233) * 43758.5453
	return x - floor(x)


# ============================ projéteis ============================

static func projetil(ci: CanvasItem, elemento: String, v: int, t: float, dir: Vector2, rastro: Array) -> void:
	var perp := dir.orthogonal()
	match elemento:
		"energia":
			match v:
				2:
					# raio: o rastro vira uma linha quebrada que muda a cada 0,05 s
					var pts := PackedVector2Array([Vector2.ZERO])
					var sem := floorf(t * 20.0)
					for i in range(1, rastro.size()):
						pts.append(rastro[i] + perp * (h(sem + i) - 0.5) * 12.0)
					if pts.size() > 1:
						ci.draw_polyline(pts, Color(ENERGIA, 0.45), 6.0)
						ci.draw_polyline(pts, Color(0.9, 0.97, 1.0), 2.0)
					ci.draw_circle(Vector2.ZERO, 9.0, Color(ENERGIA, 0.3))
					_zigue(ci, Vector2.ZERO, dir * 16.0, 3, 5.0, sem + 7.0, Color(1, 1, 1), 2.0)
					ci.draw_circle(Vector2.ZERO, 4.0, Color.WHITE)
				3:
					for i in rastro.size():
						ci.draw_circle(rastro[i], 6.0 - i * 0.8, Color(0.75, 0.4, 1.0, 0.35 - i * 0.05))
					ci.draw_circle(Vector2.ZERO, 11.0 + sin(t * 25.0) * 1.5, Color(0.7, 0.35, 1.0, 0.28))
					ci.draw_circle(Vector2.ZERO, 6.0, Color(0.85, 0.55, 1.0))
					ci.draw_circle(Vector2.ZERO, 3.0, Color(1, 0.9, 1.0))
					ci.draw_arc(Vector2.ZERO, 9.0, t * 9.0, t * 9.0 + 2.2, 10, Color(1, 0.8, 1.0, 0.9), 1.6)
					for k in 3:
						ci.draw_circle(Vector2.from_angle(-t * 12.0 + k * TAU / 3.0) * 11.0, 1.6, Color(1, 0.85, 1.0))
				_:
					# esfera elétrica: núcleo branco e faíscas em zigue-zague girando em volta
					for i in rastro.size():
						var j := perp * (h(i + floor(t * 30.0)) - 0.5) * 6.0
						ci.draw_circle(rastro[i] + j, 2.6 - i * 0.3, Color(0.8, 0.95, 1.0, 0.7 - i * 0.1))
					ci.draw_circle(Vector2.ZERO, 11.0, Color(ENERGIA, 0.22))
					ci.draw_circle(Vector2.ZERO, 6.5, Color(ENERGIA, 0.75))
					ci.draw_circle(Vector2.ZERO, 3.5, Color.WHITE)
					var sem2 := floorf(t * 24.0)
					for k in 3:
						var a := t * 14.0 + k * TAU / 3.0
						_zigue(ci, Vector2.from_angle(a) * 4.0, Vector2.from_angle(a + 0.4) * 14.0, 3, 3.0, sem2 + k, Color(0.9, 0.98, 1.0), 1.4)
		"gelo":
			match v:
				2:
					for i in rastro.size():
						ci.draw_circle(rastro[i], 6.0 - i * 0.7, Color(0.8, 0.95, 1.0, 0.3 - i * 0.04))
					ci.draw_circle(Vector2.ZERO, 10.0, Color(GELO, 0.25))
					for k in 6:
						var a := t * 8.0 + k * TAU / 6.0
						var ponta := Vector2.from_angle(a) * 9.0
						ci.draw_line(Vector2.ZERO, ponta, Color(0.92, 0.98, 1.0), 2.0)
						var meio := ponta * 0.55
						ci.draw_line(meio, meio + Vector2.from_angle(a + 0.8) * 3.5, Color(0.92, 0.98, 1.0), 1.4)
						ci.draw_line(meio, meio + Vector2.from_angle(a - 0.8) * 3.5, Color(0.92, 0.98, 1.0), 1.4)
					ci.draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
				_:
					# caco de gelo: cristal pontudo com névoa e flocos soltando atrás
					for i in rastro.size():
						ci.draw_circle(rastro[i], 7.0 - i * 0.6, Color(0.85, 0.95, 1.0, 0.22 - i * 0.03))
						if i % 2 == 1:
							var f: Vector2 = rastro[i] + perp * (h(i + floor(t * 6.0)) - 0.5) * 14.0
							ci.draw_line(f - Vector2(2, 0), f + Vector2(2, 0), Color(1, 1, 1, 0.8 - i * 0.1), 1.0)
							ci.draw_line(f - Vector2(0, 2), f + Vector2(0, 2), Color(1, 1, 1, 0.8 - i * 0.1), 1.0)
					var cristal := PackedVector2Array([dir * 13.0, perp * 4.5 + dir * 2.0, -dir * 9.0, -perp * 4.5 + dir * 2.0])
					ci.draw_colored_polygon(cristal, Color(0.62, 0.86, 1.0))
					ci.draw_colored_polygon(PackedVector2Array([dir * 13.0, perp * 4.5 + dir * 2.0, Vector2.ZERO]), Color(0.92, 0.98, 1.0))
					cristal.append(cristal[0])
					ci.draw_polyline(cristal, Color(0.35, 0.6, 0.85), 1.0)
		"flecha":
			if v == 2:
				var cauda := -dir * 14.0
				var poli := PackedVector2Array([cauda + perp * 2.5, cauda - dir * 42.0, cauda - perp * 2.5])
				ci.draw_colored_polygon(poli, Color(1, 1, 1, 0.35))
				ci.draw_line(cauda, cauda - dir * 30.0, Color(1, 1, 1, 0.5), 1.2)
			else:
				for k in 3:
					var lado := (k - 1) * 5.0
					var ini := -dir * (18.0 + k * 6.0) + perp * lado
					ci.draw_line(ini, ini - dir * (16.0 + 6.0 * h(k + floor(t * 12.0))), Color(1, 1, 1, 0.45), 1.2)
			Visual_flecha(ci, -dir * 14.0, dir)
		"fogo":
			if v == 2:
				# cometa: cabeça branca e cauda comprida que afina
				if rastro.size() > 1:
					var lado_a := PackedVector2Array()
					var lado_b := PackedVector2Array()
					for i in rastro.size():
						var larg := 7.0 * (1.0 - float(i) / rastro.size())
						lado_a.append(rastro[i] * 1.6 + perp * larg)
						lado_b.append(rastro[i] * 1.6 - perp * larg)
					lado_b.reverse()
					var cauda := lado_a + lado_b
					ci.draw_colored_polygon(cauda, Color(1.0, 0.45, 0.1, 0.55))
				ci.draw_circle(Vector2.ZERO, 12.0, Color(1, 0.6, 0.2, 0.3))
				ci.draw_circle(Vector2.ZERO, 7.0, Color(1, 0.75, 0.3))
				ci.draw_circle(Vector2.ZERO, 4.0, Color(1, 1, 0.9))
			else:
				# bola de fogo viva: chama que treme apontando para trás, brasas soltando
				for i in rastro.size():
					var b: Vector2 = rastro[i] + perp * (h(i * 3.0 + floor(t * 10.0)) - 0.5) * 12.0
					ci.draw_circle(b, 2.4 - i * 0.3, Color(1, 0.5 + 0.08 * i, 0.15, 0.85 - i * 0.12))
				ci.draw_circle(Vector2.ZERO, 14.0, Color(1, 0.45, 0.1, 0.22))
				_chama(ci, Vector2.ZERO, -dir, 9.0, 22.0, t, Color(1.0, 0.42, 0.08))
				_chama(ci, Vector2.ZERO, -dir, 6.0, 14.0, t + 0.3, Color(1.0, 0.78, 0.2))
				ci.draw_circle(Vector2.ZERO, 3.5, Color(1, 1, 0.85))
		"sagrado":
			if v == 3:
				for i in rastro.size():
					_estrela(ci, rastro[i], 3.5 - i * 0.4, 4, t * 4.0, Color(1, 0.92, 0.55, 0.6 - i * 0.09))
				ci.draw_circle(Vector2.ZERO, 13.0, Color(1, 0.92, 0.55, 0.22))
				_estrela(ci, Vector2.ZERO, 15.0, 4, t * 5.0, Color(1, 0.95, 0.65, 0.55))
				_estrela(ci, Vector2.ZERO, 8.0, 8, -t * 6.0, OURO)
				ci.draw_circle(Vector2.ZERO, 3.0, Color.WHITE)
			else:
				# flecha de luz: flecha dourada com auréola e brilhos no rastro
				for i in rastro.size():
					if i % 2 == 0:
						_estrela(ci, rastro[i] + perp * (h(i) - 0.5) * 8.0, 4.0 - i * 0.4, 4, 0.0, Color(1, 0.95, 0.6, 0.8 - i * 0.12))
				ci.draw_circle(Vector2.ZERO, 12.0, Color(1, 0.9, 0.5, 0.25))
				var ponta := dir * 14.0
				ci.draw_line(-dir * 14.0, ponta, OURO_CLARO, 2.4)
				ci.draw_colored_polygon(PackedVector2Array([ponta + dir * 7.0, ponta + perp * 4.0, ponta - perp * 4.0]), OURO_CLARO)
				ci.draw_colored_polygon(PackedVector2Array([-dir * 8.0, -dir * 15.0 + perp * 5.0, -dir * 13.0]), OURO)
				ci.draw_colored_polygon(PackedVector2Array([-dir * 8.0, -dir * 15.0 - perp * 5.0, -dir * 13.0]), OURO)
		"terra":
			# pedrada: rocha girando com poeira atrás
			for i in rastro.size():
				if i % 2 == 0:
					ci.draw_circle(rastro[i] + perp * (h(i) - 0.5) * 6.0, 3.0 + i * 1.2, Color(POEIRA, 0.4 - i * 0.06))
			_rocha(ci, Vector2.ZERO, 9.0, t * 10.0, 3.0, TERRA)
			_rocha(ci, Vector2(-2, -2), 4.0, t * 10.0, 5.0, TERRA_CLARA)


static func Visual_flecha(ci: CanvasItem, cauda: Vector2, dir: Vector2) -> void:
	var perp := dir.orthogonal()
	var ponta := cauda + dir * 24.0
	ci.draw_line(cauda, ponta, Color(0.6, 0.45, 0.28), 1.6)
	ci.draw_colored_polygon(PackedVector2Array([ponta + dir * 4.0, ponta + perp * 2.2, ponta - perp * 2.2]), Color(0.75, 0.76, 0.8))
	ci.draw_colored_polygon(PackedVector2Array([cauda + dir * 5.0, cauda - dir + perp * 3.0, cauda]), Color(0.9, 0.9, 0.88))
	ci.draw_colored_polygon(PackedVector2Array([cauda + dir * 5.0, cauda - dir - perp * 3.0, cauda]), Color(0.8, 0.25, 0.2))


# ============================ efeitos ============================

## k: 0..1 ao longo da duração; t: segundos desde o começo.
static func efeito(ci: CanvasItem, tipo: String, v: int, k: float, raio: float, t: float, ap: float, dir: Vector2, semente: float, cor := Color.WHITE) -> void:
	var em_pe := 1.0 / maxf(ap, 0.3)
	match tipo:
		"impacto_fogo":
			ci.draw_circle(Vector2.ZERO, raio * (0.5 + k), Color(1, 0.55, 0.15, 0.45 * (1.0 - k)))
			for i in 7:
				var a := i * TAU / 7.0 + semente
				ci.draw_circle(Vector2.from_angle(a) * raio * (0.4 + 1.3 * k), 2.6 * (1.0 - k) + 0.5, Color(1, 0.75, 0.25, 1.0 - k))
		"impacto_energia":
			ci.draw_circle(Vector2.ZERO, raio * 0.8 * (1.0 - k * 0.5), Color(ENERGIA, 0.5 * (1.0 - k)))
			for i in 5:
				var a := i * TAU / 5.0 + semente
				_zigue(ci, Vector2.ZERO, Vector2.from_angle(a) * raio * (0.8 + k), 3, 4.0, semente + i + floor(t * 25.0), Color(0.9, 0.98, 1.0, 1.0 - k), 1.6)
		"impacto_gelo":
			for i in 6:
				var a := i * TAU / 6.0 + semente
				var p := Vector2.from_angle(a) * raio * (0.3 + k)
				ci.draw_colored_polygon(PackedVector2Array([p + Vector2.from_angle(a) * 6.0, p + Vector2.from_angle(a + 1.6) * 2.0, p - Vector2.from_angle(a) * 3.0]), Color(GELO, 1.0 - k))
			ci.draw_arc(Vector2.ZERO, raio * (0.4 + 0.6 * k), 0, TAU, 18, Color(1, 1, 1, 0.6 * (1.0 - k)), 2.0)
		"impacto_terra":
			for i in 6:
				var a := i * TAU / 6.0 + semente
				var alt := sin(k * PI) * 14.0 * em_pe * (0.6 + h(semente + i) * 0.6)
				_rocha(ci, Vector2.from_angle(a) * raio * (0.3 + k) + Vector2(0, -alt), 3.0, a, semente + i, TERRA)
			ci.draw_circle(Vector2.ZERO, raio * (0.5 + k * 0.8), Color(POEIRA, 0.35 * (1.0 - k)))
		"impacto_sagrado":
			_estrela(ci, Vector2.ZERO, raio * (0.6 + k) , 4, 0.0, Color(1, 0.95, 0.6, 0.85 * (1.0 - k)))
			ci.draw_circle(Vector2.ZERO, raio * 0.4 * (1.0 - k), Color(1, 1, 0.9, 1.0 - k))
		"explosao":
			_explosao(ci, v, k, raio, t, em_pe, semente)
		"chuva":
			_chuva(ci, v, k, raio, t, em_pe, semente)
		"terremoto":
			_terremoto(ci, v, k, raio, t, em_pe, semente)
		"espinho":
			var i0 := instante_impacto("espinho", 0)
			ci.draw_circle(Vector2.ZERO, raio * 0.9, Color(TERRA_ESCURA, 0.35 * (1.0 - k)))
			_rachaduras(ci, 5, raio * 1.1 * minf(1.0, k / 0.3), semente, Color(0.2, 0.14, 0.08, 0.9 * (1.0 - k)))
			var sobe := clampf((k - i0 * 0.4) / 0.25, 0.0, 1.0) * clampf((1.0 - k) / 0.3, 0.0, 1.0)
			_espinho_pedra(ci, Vector2.ZERO, 11.0, 46.0 * sobe * em_pe)
			_espinho_pedra(ci, Vector2(-14, 5), 6.0, 24.0 * sobe * em_pe)
			_espinho_pedra(ci, Vector2(13, 6), 7.0, 28.0 * sobe * em_pe)
		"lanca_ceu":
			var desce := clampf(k / 0.25, 0.0, 1.0)
			var alto := 320.0 * em_pe
			if k < 0.3:
				ci.draw_line(Vector2(0, -alto), Vector2(0, -alto * (1.0 - desce)), Color(1, 0.95, 0.7, 0.9), 5.0)
				ci.draw_line(Vector2(0, -alto), Vector2(0, -alto * (1.0 - desce)), Color(1, 1, 1), 2.0)
			else:
				var f := 1.0 - (k - 0.3) / 0.7
				ci.draw_rect(Rect2(-7.0 * f, -alto, 14.0 * f, alto), Color(1, 0.95, 0.7, 0.45 * f))
				ci.draw_rect(Rect2(-2.5 * f, -alto, 5.0 * f, alto), Color(1, 1, 0.95, 0.8 * f))
				_estrela(ci, Vector2.ZERO, raio * (0.8 + 0.6 * (1.0 - f)), 4, 0.0, Color(1, 0.95, 0.6, f))
				ci.draw_arc(Vector2.ZERO, raio * (1.4 - f * 0.6), 0, TAU, 24, Color(OURO, f), 2.5)
		"golpe":
			if v == 2:
				# impacto: estrela amarela, anel e rachaduras curtas
				var f := 1.0 - k
				_estrela(ci, Vector2.ZERO, raio * (0.6 + 0.5 * k), 8, semente, Color(1, 0.92, 0.55, 0.9 * f))
				ci.draw_circle(Vector2.ZERO, raio * 0.3 * f, Color(1, 1, 1, f))
				ci.draw_arc(Vector2.ZERO, raio * (0.5 + k), 0, TAU, 24, Color(1, 1, 1, 0.6 * f), 3.0)
				_rachaduras(ci, 4, raio * 0.9, semente, Color(0.15, 0.12, 0.1, 0.7 * f))
			else:
				# corte: meia-lua branca varrendo o alvo, com faíscas
				var base := dir.angle()
				var a0 := base - 1.3 + 2.6 * minf(1.0, k / 0.45)
				var r := raio * 1.1
				for j in 6:
					var a := a0 - j * 0.2
					var alfa := (1.0 - j / 6.0) * (1.0 - maxf(0.0, k - 0.5) * 2.0)
					ci.draw_arc(-dir * raio * 0.95, r, a - 0.2, a, 6, Color(1, 1, 1, alfa), 9.0 - j * 1.2)
				for j in 5:
					var a2 := base + (h(semente + j) - 0.5) * 2.0
					var p := Vector2.from_angle(a2) * raio * (0.4 + k * 1.4)
					ci.draw_line(p, p + Vector2.from_angle(a2) * 6.0, Color(1, 0.9, 0.5, 1.0 - k), 2.0)
		"giro":
			if v == 2:
				var f := 1.0 - k
				ci.draw_arc(Vector2.ZERO, raio * (0.3 + 0.75 * k), 0, TAU, 36, Color(POEIRA, 0.8 * f), 6.0 * f + 1.0)
				ci.draw_circle(Vector2.ZERO, raio * (0.3 + 0.7 * k), Color(POEIRA, 0.15 * f))
				for j in 10:
					var a := j * TAU / 10.0 + semente
					var p := Vector2.from_angle(a) * raio * (0.3 + 0.75 * k)
					ci.draw_circle(p, 7.0 * f + 2.0, Color(POEIRA, 0.45 * f))
					var alt := sin(k * PI) * 18.0 * em_pe * h(semente + j)
					_rocha(ci, p * 0.8 + Vector2(0, -alt), 2.5, a, semente + j, TERRA)
				for j in 2:
					var a3 := k * TAU * 1.2 + j * PI
					ci.draw_arc(Vector2.ZERO, raio * 0.55, a3, a3 + 1.4, 10, Color(0.9, 0.95, 1.0, 0.8 * f), 4.0)
			else:
				# redemoinho de aço: três lâminas girando com rastro, faíscas na borda
				var f := 1.0 - maxf(0.0, k - 0.6) / 0.4
				for i in 3:
					var cab := k * TAU * 1.6 + i * TAU / 3.0
					for j in 4:
						var a := cab - j * 0.3
						ci.draw_arc(Vector2.ZERO, raio * (0.78 + i * 0.07), a - 0.3, a, 5, Color(0.88, 0.94, 1.0, (1.0 - j / 4.0) * 0.9 * f), 6.0 - j)
					var ponta := Vector2.from_angle(cab) * raio * (0.78 + i * 0.07)
					ci.draw_circle(ponta, 3.0, Color(1, 1, 1, f))
					ci.draw_line(ponta, ponta + Vector2.from_angle(cab + 0.6) * 9.0, Color(1, 0.85, 0.4, f), 2.0)
				ci.draw_circle(Vector2.ZERO, raio * 0.9, Color(0.85, 0.9, 1.0, 0.08 * f))
		_:
			# antigo (anel), usado por quem não tem desenho próprio
			var r := raio * (0.35 + 0.65 * k)
			ci.draw_circle(Vector2.ZERO, r, Color(cor, 0.22 * (1.0 - k)))
			ci.draw_arc(Vector2.ZERO, r, 0, TAU, 28, Color(cor, 0.9 * (1.0 - k)), 3.0)


static func _explosao(ci: CanvasItem, v: int, k: float, raio: float, t: float, em_pe: float, s: float) -> void:
	match v:
		2:
			# meteoro: cai do alto (com sombra crescendo no chão), bate e deixa fogo e rachaduras
			var i0 := instante_impacto("explosao", 2)
			if k < i0:
				var q := k / i0
				var alto := Vector2(-150.0, -360.0 * em_pe) * (1.0 - q)
				ci.draw_circle(Vector2.ZERO, raio * 0.35 * q, Color(0, 0, 0, 0.3 * q))
				var dirq := -alto.normalized() if alto.length() > 1.0 else Vector2.DOWN
				for j in 5:
					ci.draw_circle(alto - dirq * (10.0 + j * 13.0), 13.0 - j * 2.2, Color(1, 0.45 + j * 0.06, 0.1, 0.65 - j * 0.11))
				_rocha(ci, alto, 15.0, t * 6.0, s, Color(0.35, 0.2, 0.12))
				_rocha(ci, alto + Vector2(-3, -3), 7.0, t * 6.0, s + 1.0, Color(1, 0.55, 0.15))
			else:
				var q2 := (k - i0) / (1.0 - i0)
				var f := 1.0 - q2
				if q2 < 0.12:
					ci.draw_circle(Vector2.ZERO, raio * 0.9, Color(1, 0.95, 0.7, 0.8))
				ci.draw_circle(Vector2.ZERO, raio * 0.75, Color(0.15, 0.08, 0.04, 0.5 * f))
				_rachaduras(ci, 8, raio * minf(1.0, q2 * 3.0), s, Color(1, 0.5, 0.1, f))
				ci.draw_arc(Vector2.ZERO, raio * (0.4 + 0.8 * q2), 0, TAU, 36, Color(1, 0.6, 0.2, f), 5.0 * f + 1.0)
				for j in 9:
					var a := j * TAU / 9.0 + s
					var p := Vector2.from_angle(a) * raio * 0.45 * (0.6 + h(s + j) * 0.6)
					_chama(ci, p, Vector2.UP, 7.0 * f + 2.0, (22.0 + 14.0 * h(s + j * 2.0)) * f * em_pe, t + j, Color(1, 0.5, 0.1, f))
		3:
			# pilar de fogo: círculo de runas se desenha no chão e as chamas sobem
			var i0 := instante_impacto("explosao", 3)
			var circ := minf(1.0, k / i0)
			var f := 1.0 - maxf(0.0, (k - 0.6) / 0.4)
			ci.draw_arc(Vector2.ZERO, raio * 0.85, -PI / 2.0, -PI / 2.0 + TAU * circ, 36, Color(1, 0.55, 0.15, 0.9 * f), 3.0)
			ci.draw_arc(Vector2.ZERO, raio * 0.65, PI / 2.0, PI / 2.0 + TAU * circ, 30, Color(1, 0.75, 0.3, 0.7 * f), 2.0)
			for j in 8:
				if float(j) / 8.0 < circ:
					var a := j * TAU / 8.0
					ci.draw_line(Vector2.from_angle(a) * raio * 0.65, Vector2.from_angle(a) * raio * 0.85, Color(1, 0.7, 0.25, f), 2.0)
			if k >= i0:
				var q := (k - i0) / (1.0 - i0)
				ci.draw_circle(Vector2.ZERO, raio * 0.8, Color(1, 0.45, 0.1, 0.3 * f))
				var alto := (70.0 + 50.0 * sin(q * PI)) * em_pe * f
				for j in 7:
					var p := Vector2.from_angle(j * TAU / 7.0 + s) * raio * 0.45 * h(s + j)
					_chama(ci, p, Vector2.UP, 12.0 * f + 3.0, alto * (0.6 + 0.5 * h(s + j * 3.0)), t * 1.3 + j, Color(1, 0.42, 0.08, 0.9 * f))
					_chama(ci, p, Vector2.UP, 6.0 * f + 2.0, alto * 0.6, t * 1.7 + j, Color(1, 0.85, 0.3, f))
		_:
			# explosão: clarão, onda de choque, línguas de fogo para fora, brasas e fumaça
			var f := 1.0 - k
			if k < 0.12:
				ci.draw_circle(Vector2.ZERO, raio * (0.4 + k * 3.0), Color(1, 0.97, 0.8, 0.9))
			ci.draw_circle(Vector2.ZERO, raio * (0.35 + 0.55 * k), Color(1, 0.5, 0.12, 0.35 * f))
			ci.draw_arc(Vector2.ZERO, raio * (0.3 + 0.85 * k), 0, TAU, 36, Color(1, 0.8, 0.4, f), 6.0 * f + 1.0)
			for j in 10:
				var a := j * TAU / 10.0 + s
				var comp := raio * (0.3 + 0.7 * minf(1.0, k * 2.5)) * (0.7 + 0.4 * h(s + j))
				_chama(ci, Vector2.from_angle(a) * comp * 0.35, Vector2.from_angle(a), 10.0 * f + 2.0, comp * 0.8, t + j, Color(1, 0.45 + 0.2 * h(j), 0.1, f))
			for j in 12:
				var a2 := j * 0.53 + s
				var p := Vector2.from_angle(a2) * raio * (0.2 + 1.1 * k) * (0.6 + 0.5 * h(s + j * 5.0))
				ci.draw_circle(p, 2.5 * f + 0.6, Color(1, 0.8, 0.3, f))
			if k > 0.4:
				var q := (k - 0.4) / 0.6
				for j in 4:
					var p2 := Vector2.from_angle(j * 1.7 + s) * raio * 0.3 + Vector2(0, -q * 30.0 * em_pe)
					ci.draw_circle(p2, 10.0 + q * 10.0, Color(0.25, 0.22, 0.2, 0.35 * (1.0 - q)))


static func _chuva(ci: CanvasItem, v: int, k: float, raio: float, t: float, em_pe: float, s: float) -> void:
	match v:
		2:
			# círculo sagrado: runa no chão girando e pilar de luz
			var i0 := instante_impacto("chuva", 2)
			var f := 1.0 - maxf(0.0, (k - 0.55) / 0.45)
			var circ := minf(1.0, k / i0)
			ci.draw_circle(Vector2.ZERO, raio, Color(1, 0.9, 0.5, 0.12 * f))
			ci.draw_arc(Vector2.ZERO, raio, 0, TAU * circ, 40, Color(OURO, f), 3.0)
			ci.draw_arc(Vector2.ZERO, raio * 0.82, 0, -TAU * circ, 36, Color(OURO_CLARO, 0.8 * f), 1.6)
			var pts := PackedVector2Array()
			for j in 6:
				pts.append(Vector2.from_angle(t * 1.5 + j * TAU / 6.0 * 2.0) * raio * 0.8)
			pts.append(pts[0])
			if circ >= 1.0:
				ci.draw_polyline(pts, Color(OURO, 0.85 * f), 2.0)
			if k >= i0:
				var q := (k - i0) / (1.0 - i0)
				var alto := 260.0 * em_pe
				var larg := raio * 0.7 * (1.0 - q * 0.6)
				ci.draw_rect(Rect2(-larg, -alto, larg * 2.0, alto), Color(1, 0.95, 0.7, 0.28 * (1.0 - q)))
				ci.draw_rect(Rect2(-larg * 0.35, -alto, larg * 0.7, alto), Color(1, 1, 0.9, 0.5 * (1.0 - q)))
				for j in 8:
					var a := j * TAU / 8.0
					ci.draw_line(Vector2.from_angle(a) * raio * 0.3, Vector2.from_angle(a) * raio * (0.6 + q * 0.7), Color(1, 0.95, 0.6, 1.0 - q), 2.5)
		3:
			# estrela que explode: estrela de 8 pontas no chão e uma cruz de luz
			var f := 1.0 - k
			var e := minf(1.0, k / 0.25)
			_estrela(ci, Vector2.ZERO, raio * (0.4 + 0.75 * e), 8, k * 0.8, Color(1, 0.9, 0.5, 0.55 * f))
			_estrela(ci, Vector2.ZERO, raio * (0.2 + 0.4 * e), 8, -k * 0.8, Color(1, 0.98, 0.8, 0.9 * f))
			ci.draw_line(Vector2(-raio * 1.3 * e, 0), Vector2(raio * 1.3 * e, 0), Color(1, 1, 0.9, f), 3.0)
			ci.draw_line(Vector2(0, -raio * 1.3 * e * em_pe), Vector2(0, raio * 0.6 * e), Color(1, 1, 0.9, f), 3.0)
			ci.draw_arc(Vector2.ZERO, raio * (0.5 + 0.7 * k), 0, TAU, 32, Color(OURO, f), 3.0 * f + 1.0)
			for j in 10:
				var a := j * TAU / 10.0 + s
				_estrela(ci, Vector2.from_angle(a) * raio * (0.5 + 0.8 * k), 4.0 * f + 1.0, 4, 0.0, Color(1, 0.95, 0.7, f))
		_:
			# chuva de luz: flechas douradas caindo do céu em volta do alvo, cada uma com um brilho ao bater
			var f := 1.0 - maxf(0.0, (k - 0.7) / 0.3)
			ci.draw_circle(Vector2.ZERO, raio, Color(1, 0.92, 0.55, 0.12 * f))
			ci.draw_arc(Vector2.ZERO, raio, 0, TAU, 36, Color(OURO, 0.6 * f), 2.0)
			for j in 12:
				var atraso := h(s + j) * 0.45
				var q := clampf((k - atraso) / 0.22, 0.0, 1.0)
				var p := Vector2.from_angle(h(s + j * 7.0) * TAU) * raio * sqrt(h(s + j * 3.0)) * 0.95
				if q <= 0.0:
					continue
				if q < 1.0:
					var cima := p + Vector2(-20.0, -170.0 * em_pe) * (1.0 - q)
					var d := (p - cima).normalized() if p.distance_to(cima) > 1.0 else Vector2.DOWN
					ci.draw_line(cima - d * 26.0, cima, Color(1, 0.95, 0.65, 0.5), 4.0)
					ci.draw_line(cima - d * 22.0, cima, Color(1, 1, 0.9), 2.0)
					ci.draw_colored_polygon(PackedVector2Array([cima + d * 6.0, cima + d.orthogonal() * 3.0, cima - d.orthogonal() * 3.0]), OURO_CLARO)
				else:
					var b := clampf((k - atraso - 0.22) / 0.25, 0.0, 1.0)
					_estrela(ci, p, 9.0 * (1.0 - b) + 2.0, 4, 0.0, Color(1, 0.95, 0.6, 1.0 - b))
					ci.draw_arc(p, 4.0 + 10.0 * b, 0, TAU, 12, Color(OURO, 1.0 - b), 1.5)


static func _terremoto(ci: CanvasItem, v: int, k: float, raio: float, t: float, em_pe: float, s: float) -> void:
	match v:
		2:
			# anéis de espinhos: brotam do centro para fora e afundam
			var f := 1.0 - maxf(0.0, (k - 0.7) / 0.3)
			ci.draw_circle(Vector2.ZERO, raio * minf(1.0, k * 2.5), Color(TERRA_ESCURA, 0.3 * f))
			for anel in 3:
				var ini := anel * 0.13
				var q := clampf((k - ini) / 0.2, 0.0, 1.0) * clampf((1.0 - k) / 0.3, 0.0, 1.0)
				if q <= 0.0:
					continue
				var n := 4 + anel * 4
				var r := raio * (0.15 + anel * 0.38)
				for j in n:
					var a := j * TAU / n + anel * 0.4 + s
					var p := Vector2.from_angle(a) * r
					_espinho_pedra(ci, p, 6.0 + 2.0 * (2 - anel), (30.0 - anel * 5.0) * q * em_pe * (0.8 + 0.4 * h(s + j + anel * 10.0)))
		3:
			# pedregulho: cai do alto, quebra em pedaços e levanta poeira
			var i0 := instante_impacto("terremoto", 3)
			if k < i0:
				var q := k / i0
				var alto := Vector2(0, -330.0 * em_pe) * (1.0 - q * q)
				ci.draw_circle(Vector2.ZERO, raio * 0.4 * q, Color(0, 0, 0, 0.3 * q))
				_rocha(ci, alto, 24.0, t * 4.0, s, TERRA)
				_rocha(ci, alto + Vector2(-6, -6), 10.0, t * 4.0, s + 2.0, TERRA_CLARA)
			else:
				var q2 := (k - i0) / (1.0 - i0)
				var f := 1.0 - q2
				ci.draw_circle(Vector2.ZERO, raio * (0.4 + 0.7 * q2), Color(POEIRA, 0.45 * f))
				ci.draw_arc(Vector2.ZERO, raio * (0.3 + 0.8 * q2), 0, TAU, 32, Color(POEIRA, 0.8 * f), 4.0 * f + 1.0)
				_rachaduras(ci, 7, raio * minf(1.0, q2 * 3.0), s, Color(0.2, 0.14, 0.08, 0.9 * f))
				for j in 9:
					var a := j * TAU / 9.0 + s
					var alt := sin(minf(q2 * 1.4, 1.0) * PI) * 40.0 * em_pe * (0.5 + h(s + j))
					_rocha(ci, Vector2.from_angle(a) * raio * (0.15 + 0.85 * q2) + Vector2(0, -alt), 6.0 * (0.6 + h(j)), a + t * 6.0, s + j, TERRA)
		_:
			# terremoto: rachaduras saindo do centro, pedras pulando e anel de poeira
			var f := 1.0 - maxf(0.0, (k - 0.55) / 0.45)
			ci.draw_circle(Vector2.ZERO, raio * minf(1.0, k * 3.0), Color(TERRA_ESCURA, 0.25 * f))
			_rachaduras(ci, 9, raio * minf(1.0, k * 2.5), s, Color(0.18, 0.12, 0.07, f))
			ci.draw_arc(Vector2.ZERO, raio * (0.2 + 0.95 * k), 0, TAU, 36, Color(POEIRA, 0.75 * (1.0 - k)), 7.0 * (1.0 - k) + 1.0)
			for j in 12:
				var atraso := h(s + j) * 0.3
				var q := clampf((k - atraso) / 0.4, 0.0, 1.0)
				if q <= 0.0 or q >= 1.0:
					continue
				var p := Vector2.from_angle(h(s + j * 7.0) * TAU) * raio * sqrt(h(s + j * 3.0)) * 0.9
				var alt := sin(q * PI) * (20.0 + 25.0 * h(s + j * 2.0)) * em_pe
				ci.draw_circle(p, 5.0 * (1.0 - q) + 1.0, Color(0, 0, 0, 0.25))
				_rocha(ci, p + Vector2(0, -alt), 4.0 + 4.0 * h(s + j * 5.0), q * 8.0 + j, s + j, TERRA)


# ============================ peças ============================

## Linha quebrada (raio elétrico) de a até b.
static func _zigue(ci: CanvasItem, a: Vector2, b: Vector2, partes: int, amp: float, sem: float, cor: Color, larg: float) -> void:
	var pts := PackedVector2Array([a])
	var perp := (b - a).normalized().orthogonal()
	for i in range(1, partes):
		pts.append(a.lerp(b, float(i) / partes) + perp * (h(sem * 3.1 + i) - 0.5) * 2.0 * amp)
	pts.append(b)
	ci.draw_polyline(pts, cor, larg)


## Chama em gota: base redonda em c, ponta para `para` (que treme com o tempo).
static func _chama(ci: CanvasItem, c: Vector2, para: Vector2, larg: float, comp: float, t: float, cor: Color) -> void:
	if larg <= 0.5 or comp <= 0.5:
		return
	var perp := para.orthogonal()
	var treme := sin(t * 23.0) * 0.18 + sin(t * 37.0) * 0.1
	var ponta := c + para * (comp + larg * 0.3) + perp * treme * comp
	# base redonda + triângulo até a ponta (duas peças convexas: nunca falha ao triangular)
	ci.draw_circle(c, larg, cor)
	ci.draw_colored_polygon(PackedVector2Array([c + perp * larg * 0.98, ponta, c - perp * larg * 0.98]), cor)


static func _estrela(ci: CanvasItem, c: Vector2, r: float, pontas: int, giro: float, cor: Color) -> void:
	if r <= 0.3:
		return
	var pts := PackedVector2Array()
	for i in pontas * 2:
		pts.append(c + Vector2.from_angle(giro + i * PI / pontas) * (r if i % 2 == 0 else r * 0.38))
	ci.draw_colored_polygon(pts, cor)


static func _rocha(ci: CanvasItem, c: Vector2, r: float, giro: float, sem: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 7:
		pts.append(c + Vector2.from_angle(giro + i * TAU / 7.0) * r * (0.72 + 0.35 * h(sem * 1.7 + i)))
	ci.draw_colored_polygon(pts, cor)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color(0.2, 0.14, 0.09, cor.a), 1.2)


## Espinho de pedra em pé (triângulo com um lado claro).
static func _espinho_pedra(ci: CanvasItem, base: Vector2, larg: float, alto: float) -> void:
	if alto <= 1.0:
		return
	var ponta := base + Vector2(0, -alto)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-larg, 0), ponta, base + Vector2(larg, 0)]), TERRA)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-larg, 0), ponta, base + Vector2(-larg * 0.1, 0)]), TERRA_CLARA)
	ci.draw_polyline(PackedVector2Array([base + Vector2(-larg, 0), ponta, base + Vector2(larg, 0)]), TERRA_ESCURA, 1.2)


static func _rachaduras(ci: CanvasItem, n: int, r: float, sem: float, cor: Color) -> void:
	if r <= 2.0:
		return
	for i in n:
		var a := i * TAU / n + h(sem + i) * 0.6
		var pts := PackedVector2Array([Vector2.ZERO])
		for j in range(1, 5):
			pts.append(Vector2.from_angle(a + (h(sem + i * 5.0 + j) - 0.5) * 0.7) * r * j / 4.0)
		ci.draw_polyline(pts, cor, 2.0)
