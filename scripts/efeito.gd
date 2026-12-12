extends Node2D
## Efeito rápido de magia (explosão, chuva, terremoto, golpe, giro, impactos). O desenho fica em magia_fx.gd;
## a opção de cada um vem de `Data.ESTILO_MAGIA`. Efeitos que caem do céu ou sobem do chão podem levar o dano
## junto (`dano` > 0): ele entra no instante do impacto (`MagiaFx.instante_impacto`), em todos no raio.

const MagiaFx = preload("res://scripts/magia_fx.gd")

var raio := 100.0
var cor := Color.WHITE
var tipo := "giro"
var variante := 1
var direcao := Vector2.RIGHT
var tempo := 0.0
var duracao := 0.35
var semente := 0.0
var main: Node
var dano := 0          # > 0: dano em área no instante do impacto
var raio_dano := 0.0
var bateu := false
var alvo_unico: Node2D = null   # dano só nele (espinho/lança no alvo)
const DURACAO := 0.35


func _ready() -> void:
	duracao = MagiaFx.duracao(tipo, variante)
	semente = float(get_instance_id() % 997)


func _process(delta: float) -> void:
	tempo += delta
	if dano > 0 and not bateu and tempo >= duracao * MagiaFx.instante_impacto(tipo, variante):
		bateu = true
		_causar_dano()
	if tempo >= duracao:
		if dano > 0 and not bateu:
			bateu = true
			_causar_dano()
		queue_free()
		return
	queue_redraw()


func _causar_dano() -> void:
	if main == null:
		return
	if alvo_unico != null:
		if is_instance_valid(alvo_unico) and alvo_unico.vida > 0.0:
			alvo_unico.receber_dano(dano, global_position, 1.0, -1, Data.elemento_dano(tipo))
		return
	main.dano_area(global_position, raio_dano if raio_dano > 0.0 else raio, dano, global_position, false, Data.elemento_dano(tipo))
	if tipo in ["explosao", "terremoto"]:
		main.tremer_camera(4.0)


func _draw() -> void:
	var k := clampf(tempo / duracao, 0.0, 1.0)
	var ap: float = main.achatamento if main and "achatamento" in main else 0.72
	MagiaFx.efeito(self, tipo, variante, k, raio, tempo, ap, direcao, semente, cor)
