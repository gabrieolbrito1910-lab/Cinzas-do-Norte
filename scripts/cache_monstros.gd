extends Node
## Desenhos prontos dos monstros (texturas), usados nas hordas.
##
## Cada monstro desenhado em código são dezenas de formas. Com 60–70 monstros na tela (norte da
## Ilha Esquecida) isso travava o celular. Aqui cada tipo é desenhado UMA vez numa textura com
## QUADROS passos de caminhada (linha 0 = calmo, linha 1 = olhos acesos/perseguindo) e o monstro
## vira um único desenho. Só é usado no modo econômico (muitos monstros na tela); golpes, clarão
## de dano e chefes continuam desenhados em código.

const Visual = preload("res://scripts/visual.gd")

const QUADROS := 6
const ESCALA := 2.0      # desenha maior para ficar nítido em tela de celular

var texturas := {}       # tipo -> {"tex": Texture2D, "celula": float}
var pendentes := {}      # tipo -> true (sendo desenhado)
var ativo := true


func _ready() -> void:
	# sem tela (testes) não há o que desenhar
	ativo = DisplayServer.get_name() != "headless"


## Textura pronta do tipo, ou {} (e começa a desenhar, se ainda não começou).
func textura(tipo: String) -> Dictionary:
	if texturas.has(tipo):
		return texturas[tipo]
	if ativo and not pendentes.has(tipo):
		_criar(tipo)
	return {}


func celula_de(tipo: String) -> float:
	var def: Dictionary = Data.INIMIGOS[tipo]
	return ceilf(float(def["raio"]) * 6.5 * ESCALA)


func _criar(tipo: String) -> void:
	pendentes[tipo] = true
	var celula := celula_de(tipo)
	var vp := SubViewport.new()
	vp.size = Vector2i(int(celula) * QUADROS, int(celula) * 2)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var pintor := Pintor.new()
	pintor.tipo = tipo
	pintor.celula = celula
	vp.add_child(pintor)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img != null and not img.is_empty() and img.get_used_rect().size.x > 0:
		texturas[tipo] = {"tex": ImageTexture.create_from_image(img), "celula": celula}
	vp.queue_free()
	pendentes.erase(tipo)


## Quadro da caminhada: andando segue o passo; parado, respira devagar.
static func quadro(passo: float, tempo: float, andando: bool) -> int:
	if andando:
		return int(fposmod(passo, TAU) / TAU * QUADROS) % QUADROS
	return int(tempo * 4.0) % QUADROS


class Pintor extends Node2D:
	var tipo := ""
	var celula := 100.0

	func _draw() -> void:
		var def: Dictionary = Data.INIMIGOS[tipo]
		var raio := float(def["raio"])
		var economico_antes := Visual.economico
		Visual.economico = false  # a textura sai sempre com contorno
		for linha in 2:
			for k in QUADROS:
				var centro := Vector2(celula * (k + 0.5), celula * (linha + 0.5))
				var estado := "parado" if linha == 0 else "perseguir"
				if bool(def.get("humanoide", false)):
					var esc := ESCALA * raio / 13.0
					draw_set_transform(centro, 0.0, Vector2(esc, esc))
					Visual.personagem(self, def["equip"], {"t": k * 0.15, "passo": k * TAU / QUADROS, "ataque": -1.0, "flash": false})
				else:
					draw_set_transform(centro, 0.0, Vector2(ESCALA, ESCALA))
					Visual.monstro(self, tipo, {
						"t": k * 0.15, "passo": k * TAU / QUADROS, "estado": estado, "raio": raio,
						"progresso": 0.0, "ataque": "golpe", "furioso": false, "flash": false,
					})
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		Visual.economico = economico_antes
