extends Node2D
## Monta o jogo: mundo, jogador, inimigos, fogueiras, HUD, morte e salvamento.

const World = preload("res://scripts/world.gd")
const Player = preload("res://scripts/player.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Projectile = preload("res://scripts/projectile.gd")
const LootBag = preload("res://scripts/loot_bag.gd")
const Bonfire = preload("res://scripts/bonfire.gd")
const Bush = preload("res://scripts/bush.gd")
const FloatText = preload("res://scripts/float_text.gd")
const Hud = preload("res://scripts/hud.gd")

const SEMENTE_MUNDO := 1910
const ARQUIVO_SAVE := "user://save.json"
const RAIO_INTERACAO := 70.0

var world: Node2D
var entidades: Node2D
var player: CharacterBody2D
var camera: Camera2D
var hud: Control
var fogueiras: Array = []
var arbustos: Array = []
var spawns: Array = []          # {tipo, pos, no}
var chefe_derrotado := false
var tremor := 0.0


func _ready() -> void:
	_configurar_teclas()
	world = World.new()
	world.name = "Mundo"
	add_child(world)
	world.gerar(SEMENTE_MUNDO)

	entidades = Node2D.new()
	entidades.name = "Entidades"
	entidades.y_sort_enabled = true
	add_child(entidades)

	for p in world.pontos_fogueira:
		var f := Bonfire.new()
		f.position = p
		entidades.add_child(f)
		fogueiras.append(f)
	for p in world.pos_arbustos:
		var b := Bush.new()
		b.position = p
		entidades.add_child(b)
		arbustos.append(b)

	player = Player.new()
	player.name = "Jogador"
	player.main = self
	player.position = world.inicio
	player.ponto_renascer = world.inicio
	entidades.add_child(player)
	_itens_iniciais()

	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(world.TAMANHO.x)
	camera.limit_bottom = int(world.TAMANHO.y)
	player.add_child(camera)

	var camada := CanvasLayer.new()
	camada.layer = 10
	camada.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(camada)
	hud = Hud.new()
	hud.main = self
	camada.add_child(hud)

	_gerar_spawns()
	_carregar()
	_criar_inimigos()
	hud.mensagem("Bem-vindo ao Norte. Encontre fogueiras e sobreviva.", Color(1, 0.8, 0.5))
	hud.mensagem("O Guardião das Cinzas espera no extremo norte.", Color(0.9, 0.6, 0.5))


func _configurar_teclas() -> void:
	# Teclado só para testar no PC. No celular tudo é por toque.
	var teclas := {
		"cima": [KEY_W, KEY_UP], "baixo": [KEY_S, KEY_DOWN],
		"esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
		"atacar": [KEY_J], "esquivar": [KEY_SPACE, KEY_K], "magia": [KEY_L],
		"usar": [KEY_E], "comer": [KEY_F], "pocao": [KEY_Q], "mochila": [KEY_I, KEY_TAB],
	}
	for acao in teclas.keys():
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for tecla in teclas[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			InputMap.action_add_event(acao, ev)


func _itens_iniciais() -> void:
	# começa com espada, mas leva um arco e um cajado para testar as outras classes
	player.mochila = {"frutas": 3, "pocao_vida": 1, "arco_curto": 1, "cajado_aprendiz": 1}
	player.limpar_equipamento()
	player.equip["arma"] = "espada_curta"
	player.equip["capa"] = "capa_viajante"


func _gerar_spawns() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEMENTE_MUNDO + 99
	var tentativas := 0
	while spawns.size() < 150 and tentativas < 2000:
		tentativas += 1
		var p := Vector2(rng.randf_range(150, world.TAMANHO.x - 150), rng.randf_range(150, world.TAMANHO.y - 150))
		if world.is_agua(p) or p.distance_to(world.inicio) < 650.0 or p.distance_to(world.arena_chefe) < 650.0:
			continue
		var perto_fogueira := false
		for f in world.pontos_fogueira:
			if p.distance_to(f) < 380.0:
				perto_fogueira = true
		if perto_fogueira:
			continue
		var z: float = world.zona(p)
		var r := rng.randf()
		var tipo := "lobo"
		if z < 0.3:
			tipo = "lobo"
		elif z < 0.55:
			tipo = "lobo" if r < 0.4 else "esqueleto"
		elif z < 0.8:
			tipo = "esqueleto" if r < 0.35 else ("troll" if r < 0.65 else "espectro")
		else:
			tipo = "troll" if r < 0.4 else "espectro"
		var quantidade := 1
		if tipo == "lobo":
			quantidade = rng.randi_range(1, 3)
		for i in quantidade:
			spawns.append({"tipo": tipo, "pos": p + Vector2(i * 34, (i % 2) * 30), "no": null})
	spawns.append({"tipo": "guardiao", "pos": world.arena_chefe, "no": null})


func _criar_inimigos() -> void:
	for s in spawns:
		if s["tipo"] == "guardiao" and chefe_derrotado:
			continue
		var no = s["no"]
		if no != null and is_instance_valid(no):
			no.reiniciar()
		else:
			var e := Enemy.new()
			e.main = self
			e.configurar(s["tipo"], s["pos"])
			entidades.add_child(e)
			s["no"] = e


func _process(delta: float) -> void:
	if tremor > 0.0:
		tremor = maxf(0.0, tremor - 30.0 * delta)
		camera.offset = Vector2(randf_range(-tremor, tremor), randf_range(-tremor, tremor))
	else:
		camera.offset = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if player.estado == "morto":
		return
	if event.is_action_pressed("atacar"):
		player.atacar()
	elif event.is_action_pressed("esquivar"):
		player.esquivar()
	elif event.is_action_pressed("magia"):
		player.magia()
	elif event.is_action_pressed("usar"):
		interagir()
	elif event.is_action_pressed("comer"):
		player.comer()
	elif event.is_action_pressed("pocao"):
		player.usar_pocao()
	elif event.is_action_pressed("mochila"):
		hud.alternar_mochila()


# ---------- consultas ----------

func inimigo_mais_proximo(pos: Vector2, distancia_max: float) -> Node2D:
	var melhor: Node2D = null
	var melhor_d := distancia_max
	for e in get_tree().get_nodes_in_group("inimigos"):
		var d := pos.distance_to(e.global_position) - float(e.raio)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	return melhor


func chefe_em_combate() -> Node2D:
	for s in spawns:
		if s["tipo"] == "guardiao":
			var no = s["no"]
			if no != null and is_instance_valid(no) and no.estado != "parado" and no.estado != "voltar":
				return no
	return null


## Objeto perto do jogador que pode ser usado: [tipo, nó] ou [].
func objeto_proximo() -> Array:
	var pos := player.global_position
	for f in fogueiras:
		if pos.distance_to(f.global_position) < RAIO_INTERACAO:
			return ["fogueira", f]
	for b in arbustos:
		if b.com_frutas and pos.distance_to(b.global_position) < RAIO_INTERACAO:
			return ["arbusto", b]
	if world.is_agua(pos):
		return ["agua", null]
	return []


func interagir() -> void:
	var obj := objeto_proximo()
	if obj.is_empty():
		hud.mensagem("Nada para usar aqui.")
		return
	match String(obj[0]):
		"fogueira":
			descansar(obj[1])
		"arbusto":
			var qtd: int = obj[1].colher()
			if qtd > 0:
				player.adicionar_item("frutas", qtd)
				hud.mensagem("Você colheu %d frutas." % qtd, Color(0.9, 0.5, 0.7))
		"agua":
			player.sede = 100.0
			hud.mensagem("Você bebeu água.", Color(0.5, 0.8, 1))


func descansar(fogueira: Node2D) -> void:
	if player.t_combate > 0.0:
		hud.mensagem("Não dá para descansar em combate.", Color(1, 0.5, 0.4))
		return
	if not fogueira.acesa:
		fogueira.acesa = true
		hud.mensagem("Fogueira acesa.", Color(1, 0.7, 0.3))
	player.vida = player.vida_max()
	player.mana = player.mana_max()
	player.stamina = player.stamina_max()
	player.ponto_renascer = fogueira.global_position + Vector2(0, 40)
	_criar_inimigos()
	salvar()
	hud.mensagem("Você descansou. Os inimigos voltaram a andar pelo mundo.", Color(1, 0.75, 0.4))


# ---------- eventos ----------

func criar_projetil(pos: Vector2, dir: Vector2, dano: int, tipo: String = "fogo", alcance: float = 560.0) -> void:
	var p := Projectile.new()
	p.main = self
	p.tipo = tipo
	p.alcance = alcance
	p.position = pos
	p.direcao = dir
	p.dano = dano
	entidades.add_child(p)


func texto_flutuante(texto: String, pos: Vector2, cor: Color) -> void:
	var t := FloatText.new()
	t.position = pos
	add_child(t)
	t.iniciar(texto, cor)


func tremer_camera(forca: float) -> void:
	tremor = maxf(tremor, forca)


func inimigo_morreu(e: Node2D) -> void:
	var def: Dictionary = e.def
	player.ganhar_xp(int(def["xp"]))
	texto_flutuante("+%d XP" % int(def["xp"]), e.global_position + Vector2(0, -40), Color(0.6, 1, 0.6))
	var itens := {}
	for linha in def["loot"]:
		if randf() < float(linha[1]):
			itens[linha[0]] = randi_range(int(linha[2]), int(linha[3]))
	if not itens.is_empty():
		var saco := LootBag.new()
		saco.main = self
		saco.itens = itens
		saco.position = e.global_position
		entidades.add_child.call_deferred(saco)
	if e.eh_chefe:
		chefe_derrotado = true
		hud.mensagem("O GUARDIÃO DAS CINZAS CAIU!", Color(1, 0.8, 0.3))
		tremer_camera(14.0)
		salvar()


func jogador_morreu() -> void:
	var perda_xp := int(player.xp * Data.PERDA_XP_MORTE)
	var nivel_antes: int = player.nivel
	player.xp -= perda_xp
	player.nivel = Data.nivel_para_xp(player.xp)
	var perdidos: Array = []
	var qtd_mochila := 0
	for id in player.mochila.keys():
		qtd_mochila += int(player.mochila[id])
	player.mochila = {}
	for slot in Data.SLOTS:
		var id: String = player.equip[slot]
		if id != "" and id != "punhos" and randf() < Data.CHANCE_PERDER_EQUIPADO:
			perdidos.append(Data.nome_item(id))
			player.equip[slot] = "punhos" if slot == "arma" else ""
	var linhas: Array = ["Você perdeu %d de experiência." % perda_xp]
	if player.nivel < nivel_antes:
		linhas.append("Você caiu para o nível %d." % player.nivel)
	if qtd_mochila > 0:
		linhas.append("Todos os %d itens da mochila foram perdidos." % qtd_mochila)
	if not perdidos.is_empty():
		linhas.append("Equipamento perdido: " + ", ".join(perdidos))
	hud.mostrar_morte("\n".join(linhas))
	salvar()


func renascer() -> void:
	player.global_position = player.ponto_renascer
	player.vida = player.vida_max()
	player.mana = player.mana_max()
	player.stamina = player.stamina_max()
	player.fome = maxf(player.fome, 60.0)
	player.sede = maxf(player.sede, 60.0)
	player.estado = "normal"
	player.collision_mask = 1 | 4
	player.t_combate = 0.0
	camera.reset_smoothing()
	_criar_inimigos()
	salvar()


# ---------- salvar / carregar ----------

func salvar() -> void:
	var dados := {
		"versao": 2,
		"xp": player.xp,
		"vida": player.vida,
		"fome": player.fome,
		"sede": player.sede,
		"mochila": player.mochila,
		"equip": player.equip,
		"renascer": [player.ponto_renascer.x, player.ponto_renascer.y],
		"fogueiras": fogueiras.map(func(f): return f.acesa),
		"chefe_derrotado": chefe_derrotado,
	}
	var arq := FileAccess.open(ARQUIVO_SAVE, FileAccess.WRITE)
	if arq:
		arq.store_string(JSON.stringify(dados))


func _carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO_SAVE):
		return
	var texto := FileAccess.get_file_as_string(ARQUIVO_SAVE)
	var dados = JSON.parse_string(texto)
	if typeof(dados) != TYPE_DICTIONARY:
		return
	player.xp = int(dados.get("xp", 0))
	player.nivel = Data.nivel_para_xp(player.xp)
	player.vida = clampf(float(dados.get("vida", player.vida_max())), 1.0, player.vida_max())
	player.mana = player.mana_max()
	player.fome = float(dados.get("fome", 100.0))
	player.sede = float(dados.get("sede", 100.0))
	var mochila := {}
	var salva = dados.get("mochila", {})
	if typeof(salva) == TYPE_DICTIONARY:
		for id in salva.keys():
			if Data.ITENS.has(id):
				mochila[id] = int(salva[id])
	player.mochila = mochila
	player.limpar_equipamento()
	var equip_salvo = dados.get("equip", {})
	if typeof(equip_salvo) != TYPE_DICTIONARY:
		equip_salvo = {}
	if equip_salvo.is_empty():
		# save antigo (versão 1) só tinha arma e armadura
		equip_salvo = {"arma": dados.get("arma", "espada_curta"), "armadura": dados.get("armadura", "")}
	for slot in Data.SLOTS:
		var id := String(equip_salvo.get(slot, ""))
		if Data.ITENS.has(id) and String(Data.ITENS[id].get("slot", "")) == slot:
			player.equip[slot] = id
	var r = dados.get("renascer", [world.inicio.x, world.inicio.y])
	player.ponto_renascer = Vector2(float(r[0]), float(r[1]))
	player.position = player.ponto_renascer
	var acesas = dados.get("fogueiras", [])
	for i in mini(acesas.size(), fogueiras.size()):
		fogueiras[i].acesa = bool(acesas[i])
	chefe_derrotado = bool(dados.get("chefe_derrotado", false))
