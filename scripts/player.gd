extends CharacterBody2D
## O personagem: movimento, ataque por classe de arma, esquiva, magia,
## stamina, sobrevivência e equipamento (7 slots).

const Visual = preload("res://scripts/visual.gd")

const VELOCIDADE := 190.0
const VEL_ESQUIVA := 540.0
const CUSTO_ESQUIVA := 24.0
const MAGIAS := {
	"cura": {"nome": "CURA", "mana": 16.0, "recarga": 1.2},
	"cura_leve": {"nome": "CURA", "mana": 10.0, "recarga": 1.2},
	"sagrado": {"nome": "SAGRADO", "mana": 7.0, "recarga": 0.6},
	"fogo": {"nome": "FOGO", "mana": 6.0, "recarga": 0.6},
	"luz": {"nome": "LUZ", "mana": 20.0, "recarga": 1.0},
}
const DURACAO_LUZ := 90.0
const CUSTO_ORBE := 3.0
const FOME_POR_SEG := 0.22
const SEDE_POR_SEG := 0.32

# como cada classe de arma ataca: fôlego, recarga, duração da animação
const ATAQUES := {
	"punho": {"stamina": 12.0, "recarga": 0.35, "duracao": 0.2, "mult": 1.0},
	"espada": {"stamina": 18.0, "recarga": 0.42, "duracao": 0.22, "mult": 1.0},
	"machado": {"stamina": 24.0, "recarga": 0.62, "duracao": 0.3, "mult": 1.2},
	"clava": {"stamina": 20.0, "recarga": 0.52, "duracao": 0.26, "mult": 1.12},
	"arco": {"stamina": 12.0, "recarga": 0.55, "duracao": 0.28, "mult": 1.35},  # arqueiro: dano alto em um alvo
	"cajado": {"stamina": 6.0, "recarga": 0.45, "duracao": 0.25, "mult": 1.0},
}

var main: Node

var xp := 0
var nivel := 1
var vida := 100.0
var mana := 40.0
var stamina := 100.0
var fome := 100.0
var sede := 100.0
var mochila := {}            # id -> quantidade
var equip := {}              # slot -> id ("" = vazio)
var ponto_renascer := Vector2.ZERO

var entrada := Vector2.ZERO  # vem do joystick
var direcao := Vector2.DOWN
var estado := "normal"       # normal, ataque, esquiva, pescando, morto
var alvo_pesca := Vector2.ZERO
var t_estado := 0.0
var duracao_estado := 0.2
var cd_ataque := 0.0
var cd_magia := 0.0
var t_pausa_stamina := 0.0
var invulneravel := 0.0
var t_combate := 0.0
var flash := 0.0
var em_agua := false
var t_aviso := 0.0
var passo := 0.0
var brilho_cura := 0.0
var luz_restante := 0.0
var skills := {}        # skill -> nível
var tentativas := {}    # skill -> progresso para o próximo nível
var tempo := 0.0


func _init() -> void:
	limpar_equipamento()
	limpar_skills()


func limpar_skills() -> void:
	for sk in Data.SKILLS:
		skills[sk] = Data.SKILL_INICIAL
		tentativas[sk] = 0


func skill_da_arma() -> String:
	return String(Data.SKILL_DA_CLASSE.get(classe_arma(), ""))


func bonus_da_skill(sk: String) -> float:
	if sk == "":
		return 1.0
	return Data.bonus_skill(int(skills.get(sk, Data.SKILL_INICIAL)))


## Usar uma arma treina a skill dela (como no Tibia). Magia treina gastando mana.
func treinar(sk: String, quantidade: float = 1.0) -> void:
	if sk == "":
		return
	tentativas[sk] = float(tentativas.get(sk, 0)) + quantidade
	var precisa := Data.tentativas_skill(sk, int(skills[sk]))
	if float(tentativas[sk]) >= precisa:
		tentativas[sk] = float(tentativas[sk]) - precisa
		skills[sk] = int(skills[sk]) + 1
		main.hud.mensagem("Skill de %s subiu para %d!" % [Data.NOME_SKILL[sk], skills[sk]], Color(0.6, 0.9, 1.0))


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1 | 4
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 13
	forma.shape = circulo
	add_child(forma)
	add_to_group("jogador")


func limpar_equipamento() -> void:
	equip = {}
	for slot in Data.SLOTS:
		equip[slot] = ""
	equip["arma"] = "punhos"


# ---------- atributos ----------

func _soma(chave: String) -> float:
	var total := 0.0
	for slot in equip.keys():
		var id: String = equip[slot]
		if id != "" and Data.ITENS.has(id):
			total += float(Data.ITENS[id].get(chave, 0))
	return total


func arma_id() -> String:
	var id: String = equip.get("arma", "")
	return id if id != "" else "punhos"


func classe_arma() -> String:
	return String(Data.ITENS[arma_id()].get("classe", "punho"))


func vida_max() -> float:
	return 100.0 + 15.0 * (nivel - 1) + _soma("vida_max")


## A sede aguenta mais com o nível: +4 por nível e gasta um pouco mais devagar.
func sede_max() -> float:
	return 100.0 + 4.0 * (nivel - 1)


func gasto_sede() -> float:
	return SEDE_POR_SEG * (1.0 - minf(0.4, (nivel - 1) * 0.01))


func mana_max() -> float:
	return 40.0 + 6.0 * (nivel - 1) + _soma("mana")


func stamina_max() -> float:
	return 100.0 + 2.0 * (nivel - 1)


func dano_arma() -> int:
	return int(Data.ITENS[arma_id()].get("dano", 0))


func defesa() -> int:
	var total := _soma("defesa")
	# a skill de escudo aumenta a defesa do escudo
	if equip.get("escudo", "") != "":
		total += float(Data.ITENS[equip["escudo"]].get("defesa", 0)) * (bonus_da_skill("escudo") - 1.0) * 3.0
	return int(total)


## Perda de skills ao morrer (estilo Tibia antigo). Retorna quantos níveis caíram ao todo.
func perder_skills() -> int:
	var caidos := 0
	for sk in Data.SKILLS:
		var nivel_sk: int = skills[sk]
		var t := float(tentativas[sk]) - Data.PERDA_SKILL_MORTE * Data.tentativas_skill(sk, nivel_sk)
		while t < 0.0 and nivel_sk > Data.SKILL_INICIAL:
			nivel_sk -= 1
			caidos += 1
			t += Data.tentativas_skill(sk, nivel_sk)
		skills[sk] = nivel_sk
		tentativas[sk] = maxf(0.0, t)
	return caidos


func poder_magico() -> int:
	return int(_soma("magia"))


func bonus_velocidade() -> float:
	return _soma("vel")


func rolar_dano() -> int:
	var base := (6.0 + nivel + dano_arma()) * float(ATAQUES[classe_arma()]["mult"]) * bonus_da_skill(skill_da_arma())
	return int(round(base * randf_range(0.8, 1.2)))


func rolar_dano_medio() -> int:
	return int(round((6.0 + nivel + dano_arma()) * float(ATAQUES[classe_arma()]["mult"]) * bonus_da_skill(skill_da_arma())))


func custo_ataque() -> float:
	return float(ATAQUES[classe_arma()]["stamina"])


# ---------- ciclo ----------

func _physics_process(delta: float) -> void:
	tempo += delta
	if estado == "morto":
		velocity = Vector2.ZERO
		queue_redraw()
		return
	cd_ataque -= delta
	cd_magia -= delta
	t_pausa_stamina -= delta
	invulneravel -= delta
	t_combate -= delta
	flash -= delta
	t_aviso -= delta
	brilho_cura -= delta
	if luz_restante > 0.0:
		luz_restante -= delta
		if luz_restante <= 0.0:
			main.hud.mensagem("Sua luz se apagou.", Color(1, 0.85, 0.5))

	var dir := entrada
	var teclado := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if teclado.length() > 0.1:
		dir = teclado
	dir = dir.limit_length(1.0)
	em_agua = main.world.is_agua(global_position)

	match estado:
		"normal":
			velocity = dir * VELOCIDADE * (1.0 + bonus_velocidade()) * (0.55 if em_agua else 1.0)
			if dir.length() > 0.15:
				direcao = dir.normalized()
		"ataque":
			velocity = direcao * 40.0 if classe_arma() != "arco" else Vector2.ZERO
			t_estado -= delta
			if t_estado <= 0.0:
				estado = "normal"
		"pescando":
			velocity = Vector2.ZERO
			t_estado -= delta
			if dir.length() > 0.35:
				estado = "normal"
				main.hud.mensagem("Você parou de pescar.")
			elif t_estado <= 0.0:
				estado = "normal"
				main.resultado_pesca(alvo_pesca)
		"esquiva":
			velocity = direcao * VEL_ESQUIVA * (0.7 if em_agua else 1.0)
			t_estado -= delta
			if t_estado <= 0.0:
				estado = "normal"
				collision_mask = 1 | 4
	move_and_slide()
	passo += get_real_velocity().length() * delta * 0.11
	_sobrevivencia(delta)
	_regenerar(delta)
	queue_redraw()


func _sobrevivencia(delta: float) -> void:
	fome = maxf(0.0, fome - FOME_POR_SEG * delta)
	if em_agua:
		sede = minf(sede_max(), sede + 25.0 * delta)
	else:
		sede = maxf(0.0, sede - gasto_sede() * delta)
	if fome <= 0.0 or sede <= 0.0:
		vida -= 2.0 * delta
		if t_aviso <= 0.0:
			main.hud.mensagem("Você está morrendo de %s!" % ("fome" if fome <= 0.0 else "sede"), Color(1, 0.5, 0.3))
			t_aviso = 8.0
		if vida <= 0.0:
			morrer()


func _regenerar(delta: float) -> void:
	if t_pausa_stamina <= 0.0 and estado != "esquiva":
		stamina = minf(stamina_max(), stamina + 38.0 * delta)
	var fora_combate := t_combate <= 0.0
	var regen_mana := (2.5 if fora_combate else 0.8) * (1.0 + poder_magico() * 0.03) + _soma("regen_mana")
	mana = minf(mana_max(), mana + regen_mana * delta)
	# regeneração dos itens (cavaleiro) funciona até em combate, se não estiver passando fome
	var regen := _soma("regen") if fome > 0.0 and sede > 0.0 else 0.0
	if fora_combate and fome > 40.0 and sede > 40.0:
		regen += 1.5 + nivel * 0.15
	if vida < vida_max():
		vida = minf(vida_max(), vida + regen * delta)


# ---------- ações ----------

func atacar() -> void:
	if estado != "normal" or cd_ataque > 0.0:
		return
	var classe := classe_arma()
	if stamina < custo_ataque():
		_sem_stamina()
		return
	var cfg: Dictionary = ATAQUES[classe]
	match classe:
		"arco":
			var alcance: float = Data.ITENS[arma_id()].get("alcance", 450.0)
			_mirar(alcance)
			main.criar_projetil(global_position + direcao * 26.0, direcao, rolar_dano(), "flecha", alcance)
		"cajado":
			if mana >= CUSTO_ORBE:
				_mirar(380.0)
				mana -= CUSTO_ORBE
				var dano := int(round((7.0 + nivel + dano_arma() + poder_magico() * 0.8) * bonus_da_skill("magia") * BONUS_MAGO * randf_range(0.9, 1.1)))
				main.criar_projetil(global_position + direcao * 30.0, direcao, dano, "orbe", 380.0)
				treinar("magia", CUSTO_ORBE)
			else:
				# sem mana, o cajado vira um bastão fraco
				_mirar(110.0)
				_golpe_corpo_a_corpo(60.0, int(round(rolar_dano() * 0.6)))
		_:
			_mirar(110.0)
			var arco_graus := 80.0 if classe == "machado" else (55.0 if classe == "clava" else 65.0)
			_golpe_corpo_a_corpo(arco_graus, -1)
	stamina -= custo_ataque()
	t_pausa_stamina = 0.7
	estado = "ataque"
	duracao_estado = float(cfg["duracao"])
	t_estado = duracao_estado
	cd_ataque = float(cfg["recarga"])
	t_combate = 5.0


func _mirar(distancia: float) -> void:
	var alvo: Node2D = main.inimigo_mais_proximo(global_position, distancia)
	if alvo:
		direcao = (alvo.global_position - global_position).normalized()


func _golpe_corpo_a_corpo(arco_graus: float, dano_fixo: int) -> void:
	var alcance := 50.0 if classe_arma() != "machado" else 56.0
	var acertos := 0
	for e in get_tree().get_nodes_in_group("inimigos"):
		var ate: Vector2 = e.global_position - global_position
		var distancia := ate.length()
		var no_arco := absf(direcao.angle_to(ate)) <= deg_to_rad(arco_graus)
		if (distancia <= alcance + e.raio and no_arco) or distancia <= e.raio + 18.0:
			e.receber_dano(dano_fixo if dano_fixo > 0 else rolar_dano(), global_position)
			if classe_arma() == "clava" and not e.eh_chefe:
				e.empurrao *= 1.6  # clava empurra mais
			acertos += 1
	if acertos > 0 and dano_fixo <= 0:
		treinar(skill_da_arma(), acertos)


func esquivar() -> void:
	if estado != "normal":
		return
	if stamina < CUSTO_ESQUIVA:
		_sem_stamina()
		return
	var dir := entrada
	var teclado := Input.get_vector("esquerda", "direita", "cima", "baixo")
	if teclado.length() > 0.1:
		dir = teclado
	if dir.length() > 0.2:
		direcao = dir.normalized()
	stamina -= CUSTO_ESQUIVA
	t_pausa_stamina = 0.6
	estado = "esquiva"
	duracao_estado = 0.28
	t_estado = duracao_estado
	invulneravel = 0.34
	collision_mask = 1  # atravessa inimigos durante o rolamento


## Magias de cada classe (dependem da arma na mão):
## guerreiro (espada, machado, punhos): cura
## arqueiro (arco): sagrado (metade do dano do fogo) e cura leve (metade da cura do guerreiro)
## mago (cajado): fogo, o maior dano, gastando pouca mana
func magias() -> Array:
	match classe_arma():
		"arco":
			return ["sagrado", "cura_leve"]
		"cajado":
			return ["fogo"]
	return ["cura"]


func custo_magia(id: String) -> float:
	return float(MAGIAS[id]["mana"])


## O mago é quem mais causa dano: +25% em relação à fórmula base.
const BONUS_MAGO := 1.25


func dano_fogo() -> float:
	return (18.0 + nivel * 3.0 + poder_magico() * 1.4) * bonus_da_skill("magia") * BONUS_MAGO


func valor_cura() -> float:
	return (30.0 + nivel * 4.0 + poder_magico() * 0.8) * bonus_da_skill("magia")


func comecar_pesca(ponto: Vector2) -> void:
	if estado != "normal":
		return
	if not mochila.has("vara_pesca"):
		main.hud.mensagem("Você precisa de uma vara de pesca.")
		return
	estado = "pescando"
	alvo_pesca = ponto
	direcao = (ponto - global_position).normalized()
	t_estado = randf_range(2.2, 4.0) * (1.0 - minf(0.4, (int(skills["pesca"]) - 10) * 0.015))
	duracao_estado = t_estado
	main.hud.mensagem("Pescando...", Color(0.6, 0.85, 1.0))


## Magia de luz: qualquer classe pode usar; clareia as Terras Sombrias por um tempo.
func lancar_luz() -> void:
	if estado == "morto":
		return
	var custo := custo_magia("luz")
	if mana < custo:
		main.hud.mensagem("Sem mana para a luz.", Color(0.5, 0.6, 1))
		return
	mana -= custo
	treinar("magia", custo)
	luz_restante = DURACAO_LUZ
	main.hud.mensagem("Uma luz quente envolve você.", Color(1, 0.9, 0.55))


## Atalho antigo: lança a primeira magia da classe.
func magia() -> void:
	lancar_magia(0)


func lancar_magia(indice: int) -> void:
	var lista := magias()
	if indice >= lista.size() or estado != "normal" or cd_magia > 0.0:
		return
	var id: String = lista[indice]
	var cfg: Dictionary = MAGIAS[id]
	if mana < float(cfg["mana"]):
		main.hud.mensagem("Sem mana.", Color(0.5, 0.6, 1))
		return
	match id:
		"cura", "cura_leve":
			if vida >= vida_max():
				main.hud.mensagem("Sua vida já está cheia.", Color(0.6, 1, 0.6))
				return
			var cura := valor_cura() * (0.5 if id == "cura_leve" else 1.0)
			cura = round(cura * randf_range(0.9, 1.1))
			vida = minf(vida_max(), vida + cura)
			brilho_cura = 0.6
			main.texto_flutuante("+%d" % int(cura), global_position + Vector2(0, -30), Color(0.4, 1, 0.5))
		"sagrado":
			_mirar(600.0)
			var dano := int(round(dano_fogo() / BONUS_MAGO * 0.5 * randf_range(0.9, 1.1)))
			main.criar_projetil(global_position + direcao * 20.0, direcao, dano, "sagrado", 600.0)
			t_combate = 5.0
		"fogo":
			_mirar(520.0)
			var dano := int(round(dano_fogo() * randf_range(0.9, 1.1)))
			main.criar_projetil(global_position + direcao * 20.0, direcao, dano, "fogo", 560.0)
			t_combate = 5.0
	mana -= float(cfg["mana"])
	treinar("magia", float(cfg["mana"]))
	cd_magia = float(cfg["recarga"])


func _sem_stamina() -> void:
	if t_aviso <= 0.0:
		main.hud.mensagem("Sem fôlego!", Color(0.8, 0.9, 0.4))
		t_aviso = 1.5


func receber_dano(quantidade: float, origem: Vector2) -> bool:
	if invulneravel > 0.0 or estado == "morto":
		return false
	# cada ponto de defesa reduz o dano; 25 de defesa corta metade
	var final := maxi(1, int(round(quantidade * 100.0 / (100.0 + defesa() * 4.0))))
	if equip.get("escudo", "") != "":
		treinar("escudo")
	vida -= final
	flash = 0.15
	if estado == "pescando":
		estado = "normal"
	invulneravel = 0.2
	t_combate = 5.0
	main.texto_flutuante(str(final), global_position + Vector2(0, -26), Color(1, 0.35, 0.3))
	var empurrao := (global_position - origem).normalized() * 14.0
	move_and_collide(empurrao)
	if vida <= 0.0:
		morrer()
	return true


func morrer() -> void:
	if estado == "morto":
		return
	estado = "morto"
	vida = 0.0
	main.jogador_morreu()


func ganhar_xp(qtd: int) -> void:
	xp += qtd
	var novo := Data.nivel_para_xp(xp)
	if novo > nivel:
		nivel = novo
		vida = vida_max()
		mana = mana_max()
		main.hud.mensagem("Você subiu para o nível %d!" % nivel, Color(1, 0.85, 0.3))
		main.texto_flutuante("NÍVEL %d" % nivel, global_position + Vector2(0, -40), Color(1, 0.85, 0.3))


# ---------- mochila e equipamento ----------

func adicionar_item(id: String, qtd: int = 1) -> void:
	mochila[id] = int(mochila.get(id, 0)) + qtd


func remover_item(id: String, qtd: int = 1) -> void:
	var resto := int(mochila.get(id, 0)) - qtd
	if resto <= 0:
		mochila.erase(id)
	else:
		mochila[id] = resto


func equipar(id: String) -> void:
	var item: Dictionary = Data.ITENS[id]
	var slot: String = item["slot"]
	if slot == "escudo" and classe_arma() in Data.DUAS_MAOS:
		main.hud.mensagem("Sua arma usa as duas mãos.", Color(1, 0.7, 0.4))
		return
	remover_item(id)
	desequipar(slot, false)
	equip[slot] = id
	if slot == "arma" and String(item.get("classe", "")) in Data.DUAS_MAOS and equip["escudo"] != "":
		desequipar("escudo", false)
		main.hud.mensagem("O escudo voltou para a mochila.", Color(0.9, 0.85, 0.6))
	mana = minf(mana, mana_max())
	main.hud.mensagem("Equipou: %s." % item["nome"])


func desequipar(slot: String, avisar: bool = true) -> void:
	var atual: String = equip.get(slot, "")
	if atual == "" or atual == "punhos":
		return
	adicionar_item(atual)
	equip[slot] = "punhos" if slot == "arma" else ""
	mana = minf(mana, mana_max())
	if avisar:
		main.hud.mensagem("Guardou: %s." % Data.nome_item(atual))


func usar_item(id: String) -> void:
	if not mochila.has(id):
		return
	var item: Dictionary = Data.ITENS[id]
	if item.has("slot"):
		equipar(id)
		return
	match String(item["tipo"]):
		"comida":
			fome = minf(100.0, fome + float(item["fome"]))
			sede = minf(sede_max(), sede + float(item["sede"]))
			remover_item(id)
			main.hud.mensagem("Você comeu: %s." % item["nome"])
		"pocao":
			vida = minf(vida_max(), vida + float(item.get("vida", 0)))
			mana = minf(mana_max(), mana + float(item.get("mana", 0)))
			remover_item(id)
			main.hud.mensagem("Você bebeu: %s." % item["nome"])
		_:
			main.hud.mensagem("%s não tem uso ainda." % item["nome"])


func comer() -> void:
	var melhor := ""
	var valor := 0.0
	for id in mochila.keys():
		var item: Dictionary = Data.ITENS[id]
		if item["tipo"] == "comida" and float(item["fome"]) > valor:
			melhor = id
			valor = float(item["fome"])
	if melhor == "":
		main.hud.mensagem("Você não tem comida. Colha frutas ou cace.", Color(1, 0.7, 0.4))
		return
	usar_item(melhor)


func usar_pocao() -> void:
	if mochila.has("pocao_vida"):
		usar_item("pocao_vida")
	else:
		main.hud.mensagem("Sem poções de vida.", Color(1, 0.6, 0.6))


# ---------- desenho ----------

func dados_animacao() -> Dictionary:
	var progresso := -1.0
	var puxada := 0.0
	if estado == "ataque":
		progresso = clampf(1.0 - t_estado / duracao_estado, 0.0, 1.0)
		if classe_arma() == "arco":
			puxada = 1.0 - progresso  # acabou de soltar a flecha
	if classe_arma() == "arco" and estado == "normal" and cd_ataque <= 0.0 and t_combate > 0.0:
		puxada = 0.8  # pronto para atirar
	return {"passo": passo, "t": tempo, "ataque": progresso, "puxada": puxada, "flash": flash > 0.0}


func _draw() -> void:
	if estado == "morto":
		draw_circle(Vector2.ZERO, 13, Color(0.3, 0.3, 0.3, 0.6))
		return
	draw_colored_polygon(Visual.elipse(Vector2(0, 11), Vector2(15, 0), Vector2(0, 6)), Color(0, 0, 0, 0.3))
	if estado == "esquiva":
		draw_circle(-direcao * 14.0, 11, Color(1, 1, 1, 0.12))
		draw_circle(-direcao * 26.0, 8, Color(1, 1, 1, 0.06))
	if luz_restante > 0.0:
		var forca := clampf(luz_restante / 5.0, 0.0, 1.0) * (0.85 + 0.15 * sin(tempo * 3.0))
		draw_circle(Vector2.ZERO, 190.0, Color(1, 0.85, 0.5, 0.05 * forca))
		draw_circle(Vector2.ZERO, 120.0, Color(1, 0.85, 0.5, 0.07 * forca))
		draw_circle(Vector2.ZERO, 60.0, Color(1, 0.9, 0.6, 0.08 * forca))
	if brilho_cura > 0.0:
		var f := brilho_cura / 0.6
		draw_circle(Vector2.ZERO, 22.0, Color(0.4, 1.0, 0.5, 0.25 * f))
		draw_arc(Vector2.ZERO, 30.0 - 12.0 * f, 0, TAU, 32, Color(0.6, 1.0, 0.6, f), 3.0, true)
		for k in 5:
			var p := Vector2.from_angle(k * TAU / 5.0 + f * 2.0) * 16.0 + Vector2(0, -20.0 * (1.0 - f))
			draw_circle(p, 2.2, Color(0.8, 1.0, 0.7, f))
	var matriz: Transform2D = main.matriz_em_pe(direcao)
	var anim := dados_animacao()
	var roupa := equip
	if estado == "pescando":
		# boia na água balançando; a vara aparece na mão no lugar da arma
		var boia := alvo_pesca - global_position + Vector2(0, sin(tempo * 5.0) * 2.0)
		var mordendo := t_estado < 0.6
		draw_arc(boia, 8.0 + fmod(tempo * 8.0, 6.0), 0, TAU, 16, Color(1, 1, 1, 0.35), 1.5)
		draw_circle(boia, 4.5, Color(0.95, 0.3, 0.25) if not mordendo else Color(1, 0.9, 0.3))
		draw_circle(boia + Vector2(0, -2), 2.0, Color.WHITE)
		roupa = equip.duplicate()
		roupa["arma"] = "vara_pesca"
		roupa["escudo"] = ""
		anim["boia"] = matriz.affine_inverse() * boia
	draw_set_transform_matrix(matriz)
	Visual.personagem(self, roupa, anim)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
