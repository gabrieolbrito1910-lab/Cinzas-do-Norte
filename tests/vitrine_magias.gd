extends SceneTree
## Vitrine das magias para o dono escolher: cada grupo (energia, fogo, explosão...) vira uma fila com as opções
## lado a lado, animadas, com o número e o nome de cada uma. Grava os quadros em pasta/<grupo>/q000.png
## (depois o ffmpeg junta em gif).
## xvfb-run godot --rendering-driver opengl3 -s res://tests/vitrine_magias.gd -- pasta [grupo ...]

const MagiaFx = preload("res://scripts/magia_fx.gd")
const Visual = preload("res://scripts/visual.gd")

const CEL := Vector2(400, 330)
const AP := 0.72
const FPS := 20.0
const LOOP := 1.6

## grupo -> [título da fila, como mostrar]. "projetil": sai do herói até o monstro; "alvo": no monstro; "volta": em volta do herói.
const GRUPOS := {
	"energia": ["MAGO · ataque do cajado · ENERGIA", "projetil"],
	"fogo": ["MAGO · magia single · FOGO", "projetil"],
	"explosao": ["MAGO · magia em área · FOGO", "alvo"],
	"flecha": ["ARQUEIRO · flecha · FÍSICO", "projetil"],
	"sagrado": ["ARQUEIRO · magia single · SAGRADO", "projetil"],
	"chuva": ["ARQUEIRO · magia em área · SAGRADO", "alvo"],
	"gelo": ["CURANDEIRO · ataque do cajado · GELO", "projetil"],
	"terra": ["CURANDEIRO · magia single · TERRA", "projetil"],
	"terremoto": ["CURANDEIRO · magia em área · TERRA", "alvo"],
	"golpe": ["GUERREIRO · golpe single · FÍSICO", "alvo"],
	"giro": ["GUERREIRO · giro em área · FÍSICO", "volta"],
}
const IMPACTO := {"energia": "impacto_energia", "fogo": "impacto_fogo", "sagrado": "impacto_sagrado", "gelo": "impacto_gelo", "terra": "impacto_terra"}
const COR_CHAO := Color(0.27, 0.36, 0.22)


class Cena extends Node2D:
	var grupo := "energia"
	var modo := "projetil"
	var titulo := ""
	var t := 0.0
	var fonte: Font
	var zoom := 1.0

	func _ready() -> void:
		fonte = ThemeDB.fallback_font

	func _draw() -> void:
		var n: int = MagiaFx.OPCOES[grupo].size()
		draw_rect(Rect2(Vector2.ZERO, Vector2(CEL.x * n, CEL.y + 34)), Color(0.12, 0.12, 0.14))
		draw_string(fonte, Vector2(10, 23), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.9, 0.6))
		for v in range(1, n + 1):
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var canto := Vector2((v - 1) * CEL.x, 34)
			draw_rect(Rect2(canto + Vector2(3, 0), CEL - Vector2(6, 4)), COR_CHAO)
			var nome: String = "%d · %s" % [v, MagiaFx.OPCOES[grupo][v - 1]]
			draw_string(fonte, canto + Vector2(12, CEL.y - 14), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1))
			_celula(canto + Vector2(CEL.x * 0.5, CEL.y * 0.56), v)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_string(fonte, canto + Vector2(12, CEL.y - 14), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	## Desenha no "mundo" da célula: x normal, y achatado como a câmera inclinada do jogo.
	func _mundo(centro: Vector2) -> void:
		draw_set_transform(centro, 0.0, Vector2(zoom, zoom * AP))

	func _monstro(centro: Vector2, p: Vector2, olhar: float) -> void:
		# em pé: desfaz o achatamento
		draw_set_transform(centro + Vector2(p.x, p.y * AP) * zoom, 0.0, Vector2(zoom * olhar, zoom))
		Visual.monstro(self, "bode_sertao", {"t": t, "raio": 18.0})

	func _heroi(centro: Vector2, p: Vector2) -> void:
		draw_set_transform(centro + Vector2(p.x, p.y * AP) * zoom, 0.0, Vector2(zoom, zoom))
		draw_circle(Vector2(0, 4), 12, Color(0, 0, 0, 0.25))
		draw_circle(Vector2.ZERO, 11, Color(0.55, 0.6, 0.75))
		draw_circle(Vector2(4, -2), 6, Color(0.92, 0.78, 0.62))

	func _celula(centro: Vector2, v: int) -> void:
		var tl := fmod(t, LOOP if modo != "projetil" else LOOP * 0.5)
		var semente := 37.0 + v * 11.0
		match modo:
			"projetil":
				var ini := Vector2(-85, 22)
				var fim := Vector2(80, -8)
				var dir := (fim - ini).normalized()
				var vel := 520.0
				var t_voo := ini.distance_to(fim) / vel
				_heroi(centro, ini)
				_monstro(centro, fim, -1.0)
				var instantaneo := (grupo == "sagrado" and v == 2) or (grupo == "terra" and v == 2)
				if instantaneo:
					var tipo := "lanca_ceu" if grupo == "sagrado" else "espinho"
					var dur := MagiaFx.duracao(tipo, 1)
					if tl < dur:
						_mundo(centro + Vector2(fim.x, fim.y * AP) * zoom)
						MagiaFx.efeito(self, tipo, 1, tl / dur, 26.0, tl, AP, dir, semente)
					return
				if tl < t_voo:
					var pos := ini + dir * vel * tl
					var rastro: Array = []
					for i in 6:
						var atras := dir * vel * i / 60.0
						if (pos - atras - ini).dot(dir) >= 0.0:
							rastro.append(-atras)
					_mundo(centro + Vector2(pos.x, pos.y * AP) * zoom)
					MagiaFx.projetil(self, grupo, v, tl, dir, rastro)
				elif IMPACTO.has(grupo):
					var k := (tl - t_voo) / MagiaFx.duracao("impacto", 1)
					if k < 1.0:
						_mundo(centro + Vector2(fim.x, fim.y * AP) * zoom)
						MagiaFx.efeito(self, IMPACTO[grupo], 1, k, 22.0, tl - t_voo, AP, dir, semente)
			"alvo":
				var alvo := Vector2(25, 0)
				var raio := 150.0 if grupo != "golpe" else 36.0
				if grupo == "golpe":
					_heroi(centro, alvo + Vector2(-60, 10))
				else:
					_heroi(centro, Vector2(-150, 60))
					_monstro(centro, alvo + Vector2(-55, -40), 1.0)
					_monstro(centro, alvo + Vector2(60, 30), -1.0)
				_monstro(centro, alvo, -1.0)
				var dur := MagiaFx.duracao(grupo, v)
				if tl < dur:
					_mundo(centro + Vector2(alvo.x, alvo.y * AP) * zoom)
					MagiaFx.efeito(self, grupo, v, tl / dur, raio, tl, AP, Vector2.RIGHT, semente)
			"volta":
				_monstro(centro, Vector2(-80, -60), 1.0)
				_monstro(centro, Vector2(90, -40), -1.0)
				_monstro(centro, Vector2(20, 90), -1.0)
				_heroi(centro, Vector2.ZERO)
				var dur2 := MagiaFx.duracao(grupo, v)
				if tl < dur2:
					_mundo(centro)
					MagiaFx.efeito(self, grupo, v, tl / dur2, 160.0, tl, AP, Vector2.RIGHT, semente)


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp/magias"
	var grupos: Array = GRUPOS.keys() if args.size() <= 1 else args.slice(1)
	var vp := SubViewport.new()
	vp.size = Vector2i(int(CEL.x * 3), int(CEL.y + 34))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)
	var cena := Cena.new()
	vp.add_child(cena)
	for g in grupos:
		cena.grupo = g
		cena.titulo = GRUPOS[g][0]
		cena.modo = GRUPOS[g][1]
		cena.zoom = 1.9 if cena.modo == "projetil" or g == "golpe" else 1.05
		DirAccess.make_dir_recursive_absolute(pasta + "/" + g)
		var n := int(MagiaFx.OPCOES[g].size())
		vp.size = Vector2i(int(CEL.x * n), int(CEL.y + 34))
		for q in int(LOOP * FPS):
			cena.t = q / FPS
			cena.queue_redraw()
			await process_frame
			await process_frame
			vp.get_texture().get_image().save_png("%s/%s/q%03d.png" % [pasta, g, q])
		print("grupo ", g)
	quit()
