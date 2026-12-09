extends SceneTree
## Simula o guerreiro em modo área puxando muitos monstros (lure) por 60 segundos.
## godot --headless -s res://tests/lure.gd
## Cada caso: nível, set, monstros e quantos ficam em volta (quem morre é reposto na hora).
## Mostra se sobreviveu, vida mínima, mortes e poções gastas.

var main: Node
var tanque := false  # monstros imortais: mede só se o guerreiro aguenta segurar todos

const LOW := ["esqueleto", "troll", "espectro", "lobo_sombrio"]
const ILHA := ["lagarto_guerreiro", "serpente", "draconato", "brutamontes"]
const ILHA3 := ["lobo_glacial", "yeti", "minotauro_gelo", "golem_cristal"]
const CASOS := [
	# [nível, quantidade, monstros, set, nome, vocação]
	[40, 15, LOW, "barbaro", "40 guerreiro · 15 low", "guerreiro"],
	[40, 15, LOW, "mago", "40 mago · 15 low (morre)", "mago"],
	[40, 12, ILHA, "barbaro", "40 guerreiro · 12 ilha (morre)", "guerreiro"],
	[60, 30, LOW, "sombrio", "60 guerreiro · 30 low", "guerreiro"],
	[60, 12, ILHA, "sombrio", "60 guerreiro · 12 ilha (sofre)", "guerreiro"],
	[80, 15, ILHA, "draconico", "80 guerreiro · 15 ilha", "guerreiro"],
	[80, 15, ILHA, "vento", "80 arqueiro · 15 ilha (morre)", "arqueiro"],
	[100, 8, ILHA3, "draconico", "ilha3 100 guerreiro roxo · 8", "guerreiro"],
	[100, 8, ILHA3, "draconico4", "ilha3 100 guerreiro roxo★4 · 8", "guerreiro"],
	[110, 12, ILHA3, "draconico4", "ilha3 110 guerreiro roxo★4 · 12", "guerreiro"],
	[110, 15, ILHA3, "draconico4", "ilha3 110 guerreiro roxo★4 · 15", "guerreiro"],
	[90, 8, ILHA3, "draconico", "ilha3 90 guerreiro roxo · 8", "guerreiro"],
	[120, 12, ILHA3, "solar", "ilha3 120 guerreiro laranja · 12", "guerreiro"],
]

const SETS := {
	"barbaro": ["machado_barbaro", "elmo_barbaro", "armadura_barbaro", "calca_barbaro", "botas_barbaro", "capa_barbaro", "escudo_barbaro"],
	"sombrio": ["espada_sombria", "capuz_sombrio", "armadura_sombria", "calca_sombria", "botas_sombrias", "capa_sombria", "escudo_sombrio"],
	"mago": ["cajado_runico", "chapeu_mago", "manto_mago", "calca_mago", "botas_mago", "capa_mago"],
	"vento": ["arco_vento", "elmo_vento", "armadura_vento", "calca_vento", "botas_vento", "capa_vento"],
	"draconico4": ["espada_draconica#4", "elmo_draconico#4", "armadura_draconica#4", "calca_draconica#4", "botas_draconicas#4", "capa_draconica#4", "escudo_draconico#4"],
	"solar": ["espada_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar", "escudo_solar"],
	"draconico": ["espada_draconica", "elmo_draconico", "armadura_draconica", "calca_draconica", "botas_draconicas", "capa_draconica", "escudo_draconico"],
}


func _initialize() -> void:
	Engine.max_fps = 0
	Engine.max_physics_steps_per_frame = 8
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _rodar() -> void:
	for i in 10:
		await physics_frame
	var D = root.get_node("Data")
	main.spawns = []
	for e in get_nodes_in_group("inimigos"):
		e.queue_free()
	await physics_frame
	var filtro: Array = Array(OS.get_cmdline_user_args())
	var so_contem := ""
	for f in filtro.duplicate():
		if String(f).begins_with("+"):
			so_contem = String(f).substr(1)
			filtro.erase(f)
	if "tanque" in filtro:
		tanque = true
		filtro.erase("tanque")
	for caso in CASOS:
		if not filtro.is_empty() and not String(caso[4]).begins_with(filtro[0]):
			continue
		if so_contem != "" and not so_contem in String(caso[4]):
			continue
		print(await _simular(D, caso))
	quit()


func _simular(D: Node, caso: Array) -> String:
	var p = main.player
	var nivel: int = caso[0]
	var qtd: int = caso[1]
	var tipos: Array = caso[2]
	p.estado = "normal"
	p.nivel = nivel
	p.xp = D.xp_para_nivel(nivel)
	for slot in p.equip.keys():
		p.equip[slot] = ""
	p.mochila = {}
	for id in SETS[caso[3]]:
		p.adicionar_item(id, 1)
		p.equipar(id)
	p.kits_recebidos = ["arqueiro", "mago", "curandeiro"]
	p.trocar_vocacao(caso[5], "area")
	for sk in ["espada", "escudo", "magia"]:
		p.skills[sk] = {"espada": nivel + 10, "escudo": nivel + 10, "magia": 8 + nivel / 8}[sk]
	p.adicionar_item("pocao_vida", 1000)
	p.vida = p.vida_max()
	p.mana = p.mana_max()
	p.fome = 100.0
	p.sede = 100.0
	p.stamina = 100.0
	p.invulneravel = 0.0
	var centro := Vector2(13300, 4700)
	p.global_position = centro
	var monstros: Array = []
	var mortes := 0
	var vida_min: float = p.vida
	var pocoes_antes: int = p.mochila["pocao_vida"]
	var t := 0.0
	var dt := 1.0 / 60.0
	var t_pocao := 0.0
	var dano_recebido := 0.0
	var vida_antes: float = p.vida
	while t < 30.0:
		# repõe os monstros (o lure continua)
		for e in monstros.duplicate():
			if not is_instance_valid(e) or e.vida <= 0.0:
				monstros.erase(e)
				mortes += 1
		while monstros.size() < qtd:
			var e = main.Enemy.new()
			e.main = main
			e.configurar(tipos[randi() % tipos.size()], centro + Vector2.from_angle(randf() * TAU) * randf_range(90.0, 220.0))
			main.entidades.add_child(e)
			e.estado = "perseguir"
			if tanque:
				e.vida = 1e9
			monstros.append(e)
		# o jogador fica parado: ataca, gira, cura e bebe poção (1 a cada segundo, como no Tibia)
		p.global_position = centro
		p.entrada = Vector2.ZERO
		p.fome = 100.0
		p.sede = 100.0
		t_pocao -= dt
		if p.vida < p.vida_max() * 0.55 and p.mana >= p.custo_magia(p.magias()[1]):
			p.lancar_magia(1)
		elif p.vida < p.vida_max() * 0.7 and t_pocao <= 0.0:
			p.usar_item("pocao_vida")
			t_pocao = 1.0
		elif p.mana > p.custo_magia(p.magias()[0]) + p.custo_magia(p.magias()[1]):
			p.lancar_magia(0)
		p.atacar()
		await physics_frame
		if p.vida < vida_antes:
			dano_recebido += vida_antes - p.vida
		vida_antes = p.vida
		t += dt
		vida_min = minf(vida_min, p.vida)
		if p.estado == "morto" or p.vida <= 0.0:
			break
	var morreu: bool = p.estado == "morto" or p.vida <= 0.0
	for e in monstros:
		if is_instance_valid(e):
			e.queue_free()
	await physics_frame
	if morreu:
		main.hud.morte_ativa = false
		main.renascer()
	return "%-34s %s em %4.1fs · vida %d/%d (mín %d) · %d mortos · %d poções · %.0f dano/s · defesa %d · redução %d%%" % [
		caso[4], "MORREU" if morreu else "VIVO", t, int(p.vida), int(p.vida_max()), int(vida_min), mortes,
		pocoes_antes - int(p.mochila.get("pocao_vida", 0)), dano_recebido / maxf(t, 0.1), p.defesa(), int(p.reducao_nivel() * 100)]
