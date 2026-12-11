extends Node2D
## Morador de vila: mercador (compra e vende), mestre de tarefas e pescador.

const Visual = preload("res://scripts/visual.gd")

const NOMES := {"mercador": "Mercador", "tarefas": "Mestre de tarefas", "pescador": "Pescador", "barqueiro": "Barqueiro", "ferreiro": "Ferreiro", "treinador": "Treinador"}
const ROUPAS := {
	"mercador": {"arma": "punhos", "elmo": "", "armadura": "armadura_couro", "calca": "calca_couro", "botas": "botas_couro", "capa": "capa_viajante"},
	"tarefas": {"arma": "espada_ferro", "escudo": "escudo_ferro", "elmo": "elmo_ferro", "armadura": "armadura_ferro", "calca": "calca_ferro", "botas": "botas_ferro"},
	"barqueiro": {"arma": "punhos", "elmo": "capuz_couro", "armadura": "gibao_cacador", "calca": "calca_couro", "botas": "botas_couro", "capa": "capa_escamas"},
	"ferreiro": {"arma": "martelo_guerra", "elmo": "", "armadura": "armadura_couro", "calca": "calca_ferro", "botas": "botas_ferro", "capa": ""},
	"treinador": {"arma": "espada_ferro", "escudo": "escudo_madeira", "elmo": "", "armadura": "gibao_cacador", "calca": "calca_ferro", "botas": "botas_couro", "capa": "capa_viajante"},
	"pescador": {"arma": "vara_pesca", "elmo": "capuz_cacador", "armadura": "gibao_cacador", "calca": "calca_cacador", "botas": "botas_couro"},
}

var main: Node
var tipo := "mercador"
var olhar := Vector2.DOWN
var tempo := 0.0
var t_redesenho := 0.0


func _ready() -> void:
	add_to_group("npcs")


func nome() -> String:
	return NOMES[tipo]


func _process(delta: float) -> void:
	tempo += delta
	t_redesenho -= delta
	var ate: Vector2 = main.player.global_position - global_position
	if ate.length() > 700.0:
		return
	if ate.length() < 220.0:
		olhar = olhar.slerp(ate.normalized(), minf(1.0, 4.0 * delta))
	if t_redesenho <= 0.0:
		t_redesenho = 0.1
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(Visual.elipse(Vector2(0, 11), Vector2(15, 0), Vector2(0, 6)), Color(0, 0, 0, 0.3))
	draw_set_transform_matrix(main.matriz_em_pe(olhar))
	Visual.personagem(self, ROUPAS[tipo], {"t": tempo, "passo": 0.0})
	# nome flutuando, sempre em pé
	draw_set_transform(Vector2(0, -32), 0.0, Vector2(1.0, 1.0 / main.achatamento))
	var fonte := ThemeDB.fallback_font
	draw_string_outline(fonte, Vector2(-80, 0), nome(), HORIZONTAL_ALIGNMENT_CENTER, 160, 14, 4, Color(0, 0, 0, 0.8))
	draw_string(fonte, Vector2(-80, 0), nome(), HORIZONTAL_ALIGNMENT_CENTER, 160, 14, Color(1, 0.9, 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
