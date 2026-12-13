extends CharacterBody2D
## O personagem: movimento, vocação (guerreiro, arqueiro, mago, curandeiro) em modo single ou área,
## ataque, esquiva, magias, stamina, sobrevivência e equipamento (7 slots).

const Visual = preload("res://scripts/visual.gd")

const VELOCIDADE := 190.0
const VEL_ESQUIVA := 540.0
const CUSTO_ESQUIVA := 24.0
## Arqueiro e mago andam enquanto atiram, a essa fração da velocidade.
const ANDAR_ATIRANDO := 0.8
const MAGIAS: Dictionary = preload("res://scripts/data.gd").MAGIAS
## Bônus do ataque básico do modo single do guerreiro (um alvo só).
const BONUS_SINGLE_MELEE := 1.2
## Raio do giro do ataque básico do guerreiro no modo área.
const RAIO_GIRO := 72.0
## Raio da explosão de flechas e orbes no modo área.
const RAIO_RESPINGO := 75.0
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
	"arco": {"stamina": 12.0, "recarga": 0.55, "duracao": 0.28, "mult": 1.0},
	"cajado": {"stamina": 6.0, "recarga": 0.45, "duracao": 0.25, "mult": 1.0},
}

var main: Node
const Projectile_VEL := {"fogo": 470.0, "sagrado": 640.0, "gelo": 500.0, "terra": 500.0}

var xp := 0
var nivel := 1
var vida := 100.0
var mana := 40.0
var stamina := 100.0
var fome := 100.0
var sede := 100.0
var vocacao := "guerreiro"   # guerreiro, arqueiro, mago, curandeiro
var modo := "single"         # single ou area
var kits_recebidos: Array = []  # vocações que já ganharam a arma inicial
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
## Guerreiro sem fôlego entra no modo defesa até o fôlego encher de novo:
## toma DANO_DEFESA do dano e não é empurrado pelos monstros.
var em_defesa := false
const DANO_DEFESA := 0.8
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
var bencao := true        # protege mochila e equipamento na próxima morte (grátis até o nível 80)
var auto_mana := true     # bebe poção de mana sozinho quando a mana cai
var t_auto_mana := 0.0
var auto_comer := true    # come sozinho quando a fome ou a sede baixam (bot ligado ou não)
var t_auto_comer := 0.0
var t_sem_comida := 0.0   # espera entre avisos de "acabou a comida"
const AUTO_COMER_FOME := 60.0   # come abaixo disso (acima de 40 a vida regenera)
const AUTO_COMER_SEDE := 0.35   # fração da sede: abaixo disso come o que mais mata a sede
var alvo_preferido: Node2D = null  # o bot diz em quem mirar
var t_preso := 0.0                 # tempo empurrando de frente contra uma árvore/pedra


func _init() -> void:
	limpar_equipamento()
	limpar_skills()


func limpar_skills() -> void:
	for sk in Data.SKILLS:
		skills[sk] = Data.SKILL_INICIAL
		tentativas[sk] = 0


# ---------- vocação ----------

func voc() -> Dictionary:
	return Data.VOCACOES[vocacao]


func nome_vocacao() -> String:
	return "%s · %s" % [voc()["nome"], Data.MODOS[modo]["nome"]]


## A arma na mão combina com a vocação? (arma de outra vocação causa só 30% do dano dela)
func arma_valida() -> bool:
	return classe_arma() in voc()["armas"]


## Nota de um item para uma vocação (quanto maior, melhor). Usada para vestir o melhor set da mochila.
## Guerreiro: dano, defesa, vida e regeneração. Arqueiro: um pouco de tudo e velocidade.
## Mago: magia e mana. Curandeiro: magia e mana, com um pouco de vida.
static func nota_item(id: String, voc_id: String) -> float:
	if id == "" or id == "punhos" or not Data.ITENS.has(id):
		return 0.0
	var it: Dictionary = Data.ITENS[id]
	if it.get("slot", "") == "arma" and not String(it.get("classe", "")) in Data.VOCACOES[voc_id]["armas"]:
		return -1.0  # arma de outra vocação: só se não houver nenhuma
	# peça feita para outra vocação vale bem menos: cada vocação veste o próprio set
	# (antes o arqueiro ficava com a armadura solar do guerreiro, que tem mais vida e defesa)
	var fam := Data.familia_item(id)
	var outra := fam != "" and fam != Data.familia_vocacao(voc_id)
	return _nota_atributos(it, voc_id) * (FATOR_OUTRA_VOCACAO if outra else 1.0)


## Peça de outra vocação só entra se for muito melhor (ou se não houver outra).
const FATOR_OUTRA_VOCACAO := 0.4


static func _nota_atributos(it: Dictionary, voc_id: String) -> float:
	var d := float(it.get("dano", 0))
	var df := float(it.get("defesa", 0))
	var vi := float(it.get("vida_max", 0))
	var ma := float(it.get("mana", 0))
	var rg := float(it.get("regen", 0))
	var rm := float(it.get("regen_mana", 0))
	var mg := float(it.get("magia", 0))
	var ve := float(it.get("vel", 0))
	match voc_id:
		"guerreiro":
			return d * 3.0 + df * 4.0 + vi * 0.5 + rg * 20.0 + ve * 100.0 + 0.01
		"arqueiro":
			return d * 3.0 + df * 2.5 + vi * 0.4 + ma * 0.3 + rg * 10.0 + rm * 10.0 + mg + ve * 200.0 + 0.01
		"mago":
			return d * 0.5 + mg * 5.0 + ma * 0.5 + rm * 20.0 + df * 0.5 + vi * 0.1 + ve * 100.0 + 0.01
		"curandeiro":
			return d * 0.5 + mg * 5.0 + ma * 0.5 + rm * 20.0 + df * 1.0 + vi * 0.25 + rg * 10.0 + ve * 100.0 + 0.01
	return 0.0


## Nota do item para este personagem: igual a nota_item, mas a arma do guerreiro também conta
## a skill dele (espada, machado ou clava). Assim ele sempre usa a arma da skill mais alta.
func nota_para_mim(id: String) -> float:
	var n := nota_item(id, vocacao)
	if n <= 0.0 or vocacao != "guerreiro" or not Data.ITENS.has(id) or Data.ITENS[id].get("slot", "") != "arma":
		return n
	var classe := String(Data.ITENS[id].get("classe", ""))
	if not classe in ["espada", "machado", "clava"]:
		return n
	return n + float(Data.ITENS[id].get("dano", 0)) * 3.0 * (bonus_da_skill(classe) - 1.0)


## Guerreiro: troca para a arma (da mochila) que dá mais dano com as skills atuais.
func usar_arma_da_melhor_skill(avisar: bool = true) -> void:
	if vocacao != "guerreiro":
		return
	var atual: String = equip.get("arma", "")
	var melhor := atual
	var melhor_nota := nota_para_mim(atual) if atual not in ["", "punhos"] else 0.0
	for id in mochila.keys():
		if Data.ITENS[id].get("slot", "") != "arma":
			continue
		var n := nota_para_mim(id)
		if n > melhor_nota + 0.01:
			melhor = id
			melhor_nota = n
	if melhor != atual:
		equipar(melhor, avisar)


## Veste o melhor que houver (mochila + corpo) para a vocação atual, slot por slot. Devolve quantas peças trocou.
func vestir_melhor_set() -> int:
	var trocas := 0
	# arma primeiro (define se sobra mão para o escudo)
	for slot in Data.SLOTS:
		var atual: String = equip.get(slot, "")
		var melhor := atual
		var melhor_nota := nota_para_mim(atual) if atual not in ["", "punhos"] else -0.5
		for id in mochila.keys():
			var it: Dictionary = Data.ITENS[id]
			if it.get("slot", "") != slot:
				continue
			var n := nota_para_mim(id)
			if n > melhor_nota:
				melhor = id
				melhor_nota = n
		if slot == "escudo" and classe_arma() in Data.DUAS_MAOS:
			continue
		if melhor != atual and melhor != "" and melhor_nota > 0.0:
			equipar(melhor, false)
			trocas += 1
	if modo == "area":
		trocas += _vestir_pecas_de_vida()
	return trocas


## Modo área (hunt de waves): troca 1 ou 2 peças pelas que dão mais vida, para aguentar mais monstros em volta.
## Escolhe os slots onde a troca ganha mais vida (pelo menos VIDA_MIN_TROCA). A arma nunca entra.
const PECAS_VIDA_AREA := 2
const VIDA_MIN_TROCA := 10


func _vestir_pecas_de_vida() -> int:
	var opcoes: Array = []   # [ganho de vida, id]
	for slot in Data.SLOTS:
		if slot == "arma" or (slot == "escudo" and classe_arma() in Data.DUAS_MAOS):
			continue
		var atual: String = equip.get(slot, "")
		var vida_atual := int(Data.ITENS[atual].get("vida_max", 0)) if Data.ITENS.has(atual) else 0
		var melhor := ""
		var melhor_vida := vida_atual
		var de_set := ""
		# da mochila ou emprestada de um set travado de outra vocação (volta para ele ao trocar de vocação)
		var candidatos: Array = []
		for id in mochila.keys():
			candidatos.append([id, ""])
		for fam in sets_voc.keys():
			if fam != familia_atual() and sets_voc[fam].has(slot):
				candidatos.append([String(sets_voc[fam][slot]), fam])
		for c in candidatos:
			var it: Dictionary = Data.ITENS[c[0]]
			if it.get("slot", "") == slot and int(it.get("vida_max", 0)) > melhor_vida:
				melhor = c[0]
				de_set = c[1]
				melhor_vida = int(it.get("vida_max", 0))
		if melhor != "" and melhor_vida - vida_atual >= VIDA_MIN_TROCA:
			opcoes.append([melhor_vida - vida_atual, melhor, de_set, slot])
	opcoes.sort_custom(func(a, b): return a[0] > b[0])
	var trocas := 0
	for o in opcoes.slice(0, PECAS_VIDA_AREA):
		if o[2] != "":
			sets_voc[o[2]].erase(o[3])
			adicionar_item(o[1], 1)
		equipar(o[1], false)
		trocas += 1
	return trocas


## Um item novo entrou na mochila (loot, compra, troca): os sets travados das outras vocações pegam o que
## for melhor para eles, e o set da vocação atual (o que está no corpo) veste sozinho se o item for melhor.
func checar_melhor_item(id: String) -> void:
	if not Data.equipavel(id):
		return
	atualizar_sets()
	if not mochila.has(id):
		return  # foi para o set travado de outra vocação
	var slot: String = Data.ITENS[id]["slot"]
	if slot == "escudo" and classe_arma() in Data.DUAS_MAOS:
		return
	var nova := nota_para_mim(id)
	if nova <= 0.0:
		return
	var atual: String = equip.get(slot, "")
	var nota_atual := nota_para_mim(atual) if atual not in ["", "punhos"] else 0.0
	if nova > nota_atual + 0.5:
		equipar(id, false)
		if modo == "area":
			_vestir_pecas_de_vida()
		if equip.get(slot, "") == id and main != null and is_inside_tree():
			main.texto_flutuante("Equipou: " + Data.nome_item(id), global_position + Vector2(0, -52), Data.cor_raridade(id))
		atualizar_sets()  # a peça que saiu do corpo pode servir para outra vocação


# ---------- sets travados (um por vocação) ----------
## Cada vocação (guerreiro, arqueiro e mago/curandeiro) tem o próprio set guardado no boneco.
## O set da vocação atual é o que está no corpo (equip); os outros dois ficam em `sets_voc`, fora da mochila
## (não são vendidos nem desmanchados) e se atualizam sozinhos sempre que cai uma peça melhor da vocação deles.
## Trocar de vocação guarda o set do corpo e veste o da vocação nova.
const FAMILIAS := ["guerreiro", "arqueiro", "mago"]
var sets_voc := {"guerreiro": {}, "arqueiro": {}, "mago": {}}


func familia_atual() -> String:
	return Data.familia_vocacao(vocacao)


## A peça serve para o set travado da família? (peça feita para essa vocação, ou arma que ela usa)
static func peca_da_familia(id: String, fam: String) -> bool:
	if not Data.equipavel(id) or Data.base_item(id) == "punhos":
		return false
	var it: Dictionary = Data.ITENS[id]
	if String(it.get("slot", "")) == "arma":
		return String(it.get("classe", "")) in Data.VOCACOES[fam]["armas"]
	return Data.familia_item(id) == fam


static func _duas_maos(id: String) -> bool:
	return Data.ITENS.has(id) and String(Data.ITENS[id].get("classe", "")) in Data.DUAS_MAOS


## Põe nos sets travados das outras vocações a melhor peça da mochila de cada slot (a peça trocada volta para a mochila).
## Devolve quantas peças entraram.
func atualizar_sets() -> int:
	var trocas := 0
	var ativa := familia_atual()
	for fam in FAMILIAS:
		if fam == ativa:
			continue
		var s: Dictionary = sets_voc[fam]
		for slot in Data.SLOTS:
			if slot == "escudo" and _duas_maos(String(s.get("arma", ""))):
				continue
			var atual := String(s.get(slot, ""))
			var melhor := atual
			var melhor_nota := nota_item(atual, fam) if atual != "" else 0.0
			for id in mochila.keys():
				if String(Data.ITENS[id].get("slot", "")) != slot or not peca_da_familia(id, fam):
					continue
				var n := nota_item(id, fam)
				if n > melhor_nota + 0.01:
					melhor = id
					melhor_nota = n
			if melhor != atual:
				remover_item(melhor, 1)
				if atual != "":
					adicionar_item(atual, 1)
				s[slot] = melhor
				trocas += 1
		if _duas_maos(String(s.get("arma", ""))) and String(s.get("escudo", "")) != "":
			adicionar_item(String(s["escudo"]), 1)
			s.erase("escudo")
	return trocas


## Troca de família: o que está no corpo (da vocação antiga) fica travado; veste o set travado da nova.
func _trocar_set_travado(antes: String, depois: String) -> void:
	var guardado := {}
	for slot in Data.SLOTS:
		var id := String(equip.get(slot, ""))
		if id == "" or id == "punhos":
			continue
		equip[slot] = "punhos" if slot == "arma" else ""
		if peca_da_familia(id, antes):
			guardado[slot] = id
		elif peca_da_familia(id, depois) or not _devolver_emprestada(id, slot, depois):
			adicionar_item(id, 1)
	var novo: Dictionary = sets_voc[depois]
	for slot in novo.keys():
		equip[slot] = novo[slot]
	if _duas_maos(String(equip.get("arma", ""))) and equip.get("escudo", "") != "":
		adicionar_item(equip["escudo"], 1)
		equip["escudo"] = ""
	sets_voc[depois] = {}
	sets_voc[antes] = guardado
	mana = minf(mana, mana_max())


## Peça de vida emprestada (modo área) volta para o set travado de onde veio, se o slot dele estiver vazio.
func _devolver_emprestada(id: String, slot: String, nova_ativa: String) -> bool:
	for fam in FAMILIAS:
		if fam != nova_ativa and peca_da_familia(id, fam) and not sets_voc[fam].has(slot):
			sets_voc[fam][slot] = id
			return true
	return false


## Peças travadas (fora do corpo) de uma família, para o painel e o save.
func set_travado(fam: String) -> Dictionary:
	return equip.duplicate() if fam == familia_atual() else sets_voc[fam]


## Escolhe vocação e modo e veste o melhor set da mochila para ela.
## Sem arma da vocação na mochila, ganha a arma inicial (uma vez por vocação).
func trocar_vocacao(nova: String, novo_modo: String) -> void:
	var antes := familia_atual()
	vocacao = nova
	modo = novo_modo
	var depois := familia_atual()
	var trocou_set := antes != depois
	if trocou_set:
		_trocar_set_travado(antes, depois)
	var trocas := vestir_melhor_set()
	atualizar_sets()
	if trocou_set:
		main.hud.mensagem("Vestiu o set travado de %s." % voc()["nome"], Color(0.9, 0.85, 0.6))
	elif trocas > 0:
		main.hud.mensagem("Vestiu o melhor set de %s (%d peça%s)." % [voc()["nome"], trocas, "" if trocas == 1 else "s"], Color(0.9, 0.85, 0.6))
	if not arma_valida():
		var melhor := ""
		var melhor_dano := -1
		for id in mochila.keys():
			var it: Dictionary = Data.ITENS[id]
			if String(it.get("classe", "")) in voc()["armas"] and int(it.get("dano", 0)) > melhor_dano:
				melhor = id
				melhor_dano = int(it.get("dano", 0))
		if melhor == "" and not nova in kits_recebidos:
			melhor = {"guerreiro": "espada_curta", "arqueiro": "arco_curto", "mago": "cajado_aprendiz", "curandeiro": "cajado_aprendiz"}[nova]
			kits_recebidos.append(nova)
			adicionar_item(melhor, 1)
		if melhor != "":
			equipar(melhor)
		elif classe_arma() != "punho":
			main.hud.mensagem("Sua arma não combina com %s: ela causa só 30%% do dano." % voc()["nome"], Color(1, 0.7, 0.4))
	vida = minf(vida, vida_max())
	mana = minf(mana, mana_max())


## Redução de dano que vem do nível (o guerreiro chega a 60% no nível 80).
func reducao_nivel() -> float:
	return minf(float(voc()["reducao_max"]), float(voc()["reducao_nivel"]) * nivel)


func skill_da_arma() -> String:
	match vocacao:
		"arqueiro":
			return "distancia"
		"mago", "curandeiro":
			return "magia"
	var classe := classe_arma()
	return classe if classe in ["espada", "machado", "clava"] else "espada"


func bonus_da_skill(sk: String) -> float:
	if sk == "":
		return 1.0
	return Data.bonus_skill(int(skills.get(sk, Data.SKILL_INICIAL)))


## Usar uma arma treina a skill dela (como no Tibia). Magia treina gastando mana.
func treinar(sk: String, quantidade: float = 1.0) -> void:
	if sk == "":
		return
	tentativas[sk] = float(tentativas.get(sk, 0)) + quantidade
	if main and main.caca_fora:
		main.caca_fora.treinou(sk, quantidade)
	var precisa := Data.tentativas_skill(sk, int(skills[sk]))
	if float(tentativas[sk]) >= precisa:
		tentativas[sk] = float(tentativas[sk]) - precisa
		skills[sk] = int(skills[sk]) + 1
		main.hud.mensagem("Skill de %s subiu para %d!" % [Data.NOME_SKILL[sk], skills[sk]], Color(0.6, 0.9, 1.0))
		if sk in ["espada", "machado", "clava"]:
			usar_arma_da_melhor_skill()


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


# ---------- crítico, roubo e esquiva (set dourado) ----------

func chance_critico() -> float:
	return minf(_soma("critico"), Data.MAX_CRITICO)


func chance_esquiva() -> float:
	return minf(_soma("esquiva"), Data.MAX_ESQUIVA)


## Chamado a cada acerto num monstro com o dano que entrou: devolve vida, mana e fôlego conforme o roubo.
func ao_acertar(dano: int) -> void:
	if dano <= 0 or estado == "morto":
		return
	var rv := _soma("roubo_vida")
	if rv > 0.0:
		var antes := vida
		vida = minf(vida_max(), vida + dano * rv)
		roubo_mostrar["roubo_vida"] += vida - antes
	var rm := _soma("roubo_mana")
	if rm > 0.0:
		var antes_m := mana
		mana = minf(mana_max(), mana + dano * rm)
		roubo_mostrar["roubo_mana"] += mana - antes_m
	var rf := _soma("roubo_folego")
	if rf > 0.0:
		var antes_f := stamina
		stamina = minf(stamina_max(), stamina + stamina_max() * rf)
		roubo_mostrar["folego"] += stamina - antes_f


## Roubo de vida/mana/fôlego somado e mostrado de tempos em tempos (um número por tipo, não um por golpe).
var roubo_mostrar := {"roubo_vida": 0.0, "roubo_mana": 0.0, "folego": 0.0}
var t_roubo := 0.0
const CORES_ROUBO := {"roubo_vida": Color(0.45, 1.0, 0.5), "roubo_mana": Color(0.55, 0.75, 1.0), "folego": Color(1.0, 0.92, 0.35)}


func _mostrar_roubo(delta: float) -> void:
	t_roubo -= delta
	if t_roubo > 0.0:
		return
	t_roubo = 0.6
	for tipo in roubo_mostrar.keys():
		var v: float = roubo_mostrar[tipo]
		if v >= 1.0 and main:
			main.texto_flutuante("+%d" % int(round(v)), global_position + Vector2(0, -50), CORES_ROUBO[tipo], tipo)
		roubo_mostrar[tipo] = 0.0


func arma_id() -> String:
	var id: String = equip.get("arma", "")
	return id if id != "" else "punhos"


func classe_arma() -> String:
	return String(Data.ITENS[arma_id()].get("classe", "punho"))


func vida_max() -> float:
	return 100.0 + float(voc()["vida_nivel"]) * (nivel - 1) + _soma("vida_max")


## A sede aguenta mais com o nível: +4 por nível e gasta um pouco mais devagar.
func sede_max() -> float:
	return 100.0 + 4.0 * (nivel - 1)


func gasto_sede() -> float:
	return SEDE_POR_SEG * (1.0 - minf(0.4, (nivel - 1) * 0.01))


func mana_max() -> float:
	return 40.0 + float(voc()["mana_nivel"]) * (nivel - 1) + _soma("mana")


func stamina_max() -> float:
	return 100.0 + 2.0 * (nivel - 1)


func dano_arma() -> int:
	var dano := int(Data.ITENS[arma_id()].get("dano", 0))
	return dano if arma_valida() else int(dano * 0.3)


## Quanto do dano dos monstros chega de fato (0..1).
func fator_dano() -> float:
	var f := 100.0 / (100.0 + defesa() * 2.0) * (1.0 - reducao_nivel())
	return maxf(f, 1.0 - float(voc().get("corte_max", 0.95)))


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


## Dano do ataque básico (antes do bônus de modo). Cresce com nível, arma, skill e vocação.
func rolar_dano() -> int:
	return int(round(rolar_dano_medio() * randf_range(0.8, 1.2)))


func rolar_dano_medio() -> int:
	var mult_arma := float(ATAQUES[classe_ataque()]["mult"]) if arma_valida() else 1.0
	return int(round((6.0 + nivel * 1.2 + dano_arma()) * mult_arma * bonus_da_skill(skill_da_arma()) * float(voc()["dano"])))


## Base das magias de ataque (cresce com nível, magia dos itens e skill de magia).
func dano_magia_base() -> float:
	return (18.0 + nivel * 3.0 + poder_magico() * 1.4) * bonus_da_skill("magia")


## Qual "jeito de atacar" a vocação usa (define fôlego, recarga e animação).
func classe_ataque() -> String:
	match vocacao:
		"arqueiro":
			return "arco"
		"mago", "curandeiro":
			return "cajado"
	var classe := classe_arma()
	return classe if classe in ["espada", "machado", "clava", "punho"] else "punho"


func alcance_arco() -> float:
	return float(Data.ITENS[arma_id()].get("alcance", 450.0)) if arma_valida() and Data.ITENS.has(arma_id()) else 400.0


func custo_ataque() -> float:
	return float(ATAQUES[classe_ataque()]["stamina"])


# ---------- ciclo ----------

func _physics_process(delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_fisica(delta)
	var d = main.diag if main else null
	if d:
		d.medir("jogador", Time.get_ticks_usec() - t0)


func _fisica(delta: float) -> void:
	tempo += delta
	if estado == "morto":
		velocity = Vector2.ZERO
		queue_redraw()
		return
	cd_ataque -= delta
	cd_magia -= delta
	_mostrar_roubo(delta)
	t_pausa_stamina -= delta
	invulneravel -= delta
	t_combate -= delta
	flash -= delta
	t_aviso -= delta
	brilho_cura -= delta
	t_auto_mana -= delta
	_auto_pocao_mana()
	t_auto_comer -= delta
	t_sem_comida -= delta
	_auto_comer()
	_checar_defesa()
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
			if classe_ataque() in ["arco", "cajado"]:
				# de longe: atira andando (mais devagar), para o kite ficar fluido; a mira (direcao) não muda
				velocity = dir * VELOCIDADE * (1.0 + bonus_velocidade()) * ANDAR_ATIRANDO * (0.55 if em_agua else 1.0)
			else:
				velocity = direcao * 40.0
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
	_destravar(dir, delta)
	passo += get_real_velocity().length() * delta * 0.11
	_sobrevivencia(delta)
	_regenerar(delta)
	queue_redraw()


## Bateu de frente numa árvore ou pedra: para na hora, mas se continuar empurrando
## escorrega para o lado mais perto e contorna (não fica preso).
func _destravar(dir: Vector2, delta: float) -> void:
	if estado != "normal" or dir.length() < 0.5 or get_real_velocity().length() > 40.0:
		t_preso = 0.0
		return
	var normal := Vector2.ZERO
	var centro := Vector2.ZERO
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var forma = col.get_collider_shape()
		if col.get_collider() is StaticBody2D and forma is CollisionShape2D and forma.shape is CircleShape2D:
			normal = col.get_normal()
			centro = (col.get_collider() as Node2D).global_position
			break
	if normal == Vector2.ZERO:
		t_preso = 0.0
		return
	t_preso += delta
	if t_preso < 0.12:
		return
	var lado := normal.orthogonal()
	# vai para o lado em que o obstáculo já está menos na frente
	var rel := centro - global_position
	if lado.dot(dir) < -0.05 or (absf(lado.dot(dir)) <= 0.05 and lado.dot(rel) > 0.0):
		lado = -lado
	move_and_collide(lado * VELOCIDADE * 0.8 * delta)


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
	var regen := (_soma("regen") + float(voc()["regen_nivel"]) * nivel) if fome > 0.0 and sede > 0.0 else 0.0
	if fora_combate and fome > 40.0 and sede > 40.0:
		regen += 1.5 + nivel * 0.15
	if vida < vida_max():
		vida = minf(vida_max(), vida + regen * delta)


# ---------- ações ----------

func atacar() -> void:
	if estado != "normal" or cd_ataque > 0.0:
		return
	if stamina < custo_ataque():
		_sem_stamina()
		return
	var cfg: Dictionary = ATAQUES[classe_ataque()]
	var area := modo == "area"
	match vocacao:
		"arqueiro":
			var alcance: float = float(Data.ITENS[arma_id()].get("alcance", 450.0)) if arma_valida() else 400.0
			_mirar(alcance, 680.0)
			var dano := rolar_dano()
			if area:
				main.criar_projetil(global_position + direcao * 26.0, direcao, int(dano * Data.MULT_AREA), "flecha", alcance, false, RAIO_RESPINGO, "flecha")
			else:
				main.criar_projetil(global_position + direcao * 26.0, direcao, int(round(dano * Data.MULT_SINGLE)), "flecha", alcance, false, 0.0, "flecha")
		"mago", "curandeiro":
			if mana >= CUSTO_ORBE:
				_mirar(380.0, 520.0)
				mana -= CUSTO_ORBE
				var dano := int(round((7.0 + nivel * 1.2 + dano_arma() + poder_magico() * 0.8) * bonus_da_skill("magia") * float(voc()["dano"]) * randf_range(0.9, 1.1)))
				if area:
					main.criar_projetil(global_position + direcao * 30.0, direcao, int(dano * Data.MULT_AREA), "orbe", 380.0, false, RAIO_RESPINGO, Data.ELEMENTO_ARMA[vocacao])
				else:
					main.criar_projetil(global_position + direcao * 30.0, direcao, int(round(dano * Data.MULT_SINGLE)), "orbe", 380.0, false, 0.0, Data.ELEMENTO_ARMA[vocacao])
				treinar("magia", CUSTO_ORBE)
			else:
				# sem mana, o cajado vira um bastão fraco
				_mirar(110.0)
				_golpe_unico(int(round(rolar_dano() * 0.6)))
		_:
			_mirar(110.0)
			if area:
				var acertos: int = main.dano_area(global_position, RAIO_GIRO, int(rolar_dano_medio() * Data.MULT_AREA), global_position, true)
				main.efeito(global_position, RAIO_GIRO + 10.0, Color(0.9, 0.9, 1.0), "giro")
				if acertos > 0:
					treinar(skill_da_arma(), acertos)
			else:
				if _golpe_unico(int(round(rolar_dano() * BONUS_SINGLE_MELEE * Data.MULT_SINGLE))):
					treinar(skill_da_arma())
	stamina -= custo_ataque()
	em_defesa = false
	t_pausa_stamina = 0.7
	estado = "ataque"
	duracao_estado = float(cfg["duracao"])
	t_estado = duracao_estado
	cd_ataque = float(cfg["recarga"])
	t_combate = 5.0


## Acerta só o monstro mais perto na frente (modo single). Retorna se acertou.
func _golpe_unico(dano: int) -> bool:
	var alvo: Node2D = main.inimigo_mais_proximo(global_position, 58.0)
	if alvo == null:
		return false
	alvo.receber_dano(dano, global_position)
	if classe_arma() == "clava" and not alvo.eh_chefe:
		alvo.empurrao *= 1.6  # clava empurra mais
	return true


## Vira para o monstro mais perto (ou o alvo escolhido pelo bot). Com velocidade de projétil,
## mira um pouco à frente de quem está andando, para a flecha/orbe não passar atrás dele.
func _mirar(distancia: float, vel_projetil: float = 0.0) -> void:
	var alvo: Node2D = null
	if alvo_preferido != null and is_instance_valid(alvo_preferido) and not alvo_preferido.is_queued_for_deletion() \
			and global_position.distance_to(alvo_preferido.global_position) - float(alvo_preferido.raio) < distancia:
		alvo = alvo_preferido
	else:
		alvo = main.inimigo_mais_proximo(global_position, distancia)
	if alvo == null:
		return
	var destino: Vector2 = alvo.global_position
	if vel_projetil > 0.0:
		var vel_alvo: Vector2 = alvo.get_real_velocity() if alvo is CharacterBody2D else Vector2.ZERO
		for _k in 2:
			var tempo_voo := global_position.distance_to(destino) / vel_projetil
			destino = alvo.global_position + vel_alvo * tempo_voo
	direcao = (destino - global_position).normalized()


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
	em_defesa = false
	t_pausa_stamina = 0.6
	estado = "esquiva"
	duracao_estado = 0.28
	t_estado = duracao_estado
	invulneravel = 0.34
	collision_mask = 1  # atravessa inimigos durante o rolamento


## Magias da vocação no modo atual: [magia 1, magia 2].
func magias() -> Array:
	return Data.MAGIAS_VOCACAO[vocacao][modo]


func custo_magia(id: String) -> float:
	return float(MAGIAS[id]["mana"])


func valor_cura() -> float:
	return (30.0 + nivel * 4.0 + poder_magico() * 0.8) * bonus_da_skill("magia") * float(voc()["cura"])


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
	var dano_vocacao := dano_magia_base() * float(cfg.get("mult", 1.0)) * float(voc()["dano"])
	match id:
		"cura", "cura_media", "cura_leve", "cura_forte":
			if vida >= vida_max():
				main.hud.mensagem("Sua vida já está cheia.", Color(0.6, 1, 0.6))
				return
			var cura: float = round(valor_cura() * randf_range(0.9, 1.1))
			vida = minf(vida_max(), vida + cura)
			brilho_cura = 0.6
			main.texto_flutuante("+%d" % int(cura), global_position + Vector2(0, -30), Color(0.4, 1, 0.5))
		"golpe":
			var alvo: Node2D = main.inimigo_mais_proximo(global_position, float(cfg["alcance"]))
			if alvo == null:
				main.hud.mensagem("Nenhum monstro perto.")
				return
			direcao = (alvo.global_position - global_position).normalized()
			alvo.receber_dano(int(round(rolar_dano() * float(cfg["mult"]) * Data.MULT_SINGLE)), global_position)
			main.efeito(alvo.global_position, alvo.raio + 18.0, Color(1, 0.85, 0.5), "golpe", 0, direcao)
			treinar(skill_da_arma())
		"giro":
			var acertos: int = main.dano_area(global_position, float(cfg["area"]), int(rolar_dano_medio() * float(cfg["mult"]) * Data.MULT_AREA), global_position, true)
			main.efeito(global_position, float(cfg["area"]), Color(0.85, 0.9, 1.0), "giro")
			main.tremer_camera(3.0)
			if acertos > 0:
				treinar(skill_da_arma(), acertos)
		"sagrado", "fogo", "gelo", "terra":
			var dano_s := int(round(dano_vocacao * Data.MULT_SINGLE * randf_range(0.9, 1.1)))
			var instantaneo := (id == "sagrado" and int(Data.ESTILO_MAGIA.get("sagrado", 1)) == 2) or (id == "terra" and int(Data.ESTILO_MAGIA.get("terra", 1)) == 2)
			var alvo_i: Node2D = main.inimigo_mais_proximo(global_position, float(cfg["alcance"])) if instantaneo else null
			if alvo_i:
				# lança do céu / espinho de pedra: cai (ou brota) em cima do alvo
				direcao = (alvo_i.global_position - global_position).normalized()
				main.efeito(alvo_i.global_position, 26.0, Color.WHITE, "lanca_ceu" if id == "sagrado" else "espinho", 1, direcao, dano_s, alvo_i)
			else:
				_mirar(float(cfg["alcance"]), float(Projectile_VEL.get(id, 500.0)))
				main.criar_projetil(global_position + direcao * 20.0, direcao, dano_s, id, float(cfg["alcance"]), false, 0.0, id)
		"explosao", "tempestade":
			_mirar(float(cfg["alcance"]), 480.0)
			var tipo := "fogo" if id == "explosao" else "gelo"
			var dano_a := int(round(dano_vocacao * Data.MULT_AREA))
			var alvo_m: Node2D = null
			if id == "explosao" and int(Data.ESTILO_MAGIA.get("explosao", 1)) != 1:
				alvo_m = main.inimigo_mais_proximo(global_position, float(cfg["alcance"]))
			if alvo_m:
				# meteoro / pilar de fogo: no alvo, sem projétil
				main.efeito(alvo_m.global_position, float(cfg["area"]), Color(1, 0.55, 0.2), "explosao", 0, direcao, dano_a)
			else:
				main.criar_projetil(global_position + direcao * 20.0, direcao, dano_a, tipo, float(cfg["alcance"]), false, float(cfg["area"]), tipo)
		"chuva", "terremoto":
			var alvo: Node2D = main.inimigo_mais_proximo(global_position, float(cfg["alcance"]))
			var ponto: Vector2 = alvo.global_position if alvo else global_position + direcao * 220.0
			if alvo:
				direcao = (ponto - global_position).normalized()
			# o dano entra quando a luz/pedra bate no chão (efeito.gd)
			main.efeito(ponto, float(cfg["area"]), Color(1, 0.9, 0.55), id, 0, direcao, int(round(dano_vocacao * Data.MULT_AREA)))
	if id in ["golpe", "giro", "sagrado", "fogo", "gelo", "terra", "explosao", "tempestade", "chuva", "terremoto"]:
		t_combate = 5.0
	mana -= float(cfg["mana"])
	treinar("magia", float(cfg["mana"]))
	cd_magia = float(cfg["recarga"])


## Liga o modo defesa quando o guerreiro fica sem fôlego para atacar; desliga com o fôlego cheio.
func _checar_defesa() -> void:
	if vocacao != "guerreiro" or estado == "morto":
		em_defesa = false
		return
	if not em_defesa and stamina < custo_ataque():
		em_defesa = true
		if main and main.hud:
			main.texto_flutuante("DEFESA", global_position + Vector2(0, -44), Color(0.55, 0.8, 1.0))
	elif em_defesa and stamina >= stamina_max() - 0.5:
		em_defesa = false


func _sem_stamina() -> void:
	if t_aviso <= 0.0:
		main.hud.mensagem("Sem fôlego!", Color(0.8, 0.9, 0.4))
		t_aviso = 1.5


func receber_dano(quantidade: float, origem: Vector2, de_boss: bool = false, perfura: float = 0.0) -> bool:
	if invulneravel > 0.0 or estado == "morto":
		return false
	if randf() < chance_esquiva():
		main.texto_flutuante("ESQUIVOU", global_position + Vector2(0, -26), Color(0.7, 0.95, 1.0), "esquiva")
		return false
	# cada ponto de defesa reduz o dano; 50 de defesa corta metade
	# defesa dos itens e redução que vem do nível (forte no guerreiro)
	var final := maxi(1, int(round(quantidade * maxf(fator_dano(), perfura) * (DANO_DEFESA if em_defesa else 1.0))))
	if de_boss:  # boss nunca mata de uma vez com a vida cheia
		final = mini(final, maxi(1, int(vida_max() * Data.TETO_GOLPE_BOSS)))
	if equip.get("escudo", "") != "":
		treinar("escudo")
	vida -= final
	flash = 0.15
	if estado == "pescando":
		estado = "normal"
	# sem invencibilidade depois de apanhar: puxar muitos monstros tem de doer mais
	t_combate = 5.0
	main.texto_flutuante(str(final), global_position + Vector2(0, -26), Color(1, 0.35, 0.3))
	if not em_defesa:  # no modo defesa o guerreiro finca o pé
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


func equipar(id: String, avisar: bool = true) -> void:
	var item: Dictionary = Data.ITENS[id]
	var slot: String = item["slot"]
	if slot == "escudo" and classe_arma() in Data.DUAS_MAOS:
		if avisar:
			main.hud.mensagem("Sua arma usa as duas mãos.", Color(1, 0.7, 0.4))
		return
	remover_item(id)
	desequipar(slot, false)
	equip[slot] = id
	if slot == "arma" and String(item.get("classe", "")) in Data.DUAS_MAOS and equip["escudo"] != "":
		desequipar("escudo", false)
		if avisar:
			main.hud.mensagem("O escudo voltou para a mochila.", Color(0.9, 0.85, 0.6))
	mana = minf(mana, mana_max())
	if avisar:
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


func usar_item(id: String, avisar_uso: bool = true) -> void:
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
			main.caca_fora.gastou(id)
			if avisar_uso:
				main.hud.mensagem("Você comeu: %s." % item["nome"])
			else:
				main.texto_flutuante("+" + String(item["nome"]).to_lower(), global_position + Vector2(0, -34), Color(0.95, 0.7, 0.4))
		"pocao":
			vida = minf(vida_max(), vida + float(item.get("vida", 0)))
			mana = minf(mana_max(), mana + float(item.get("mana", 0)))
			remover_item(id)
			main.caca_fora.gastou(id)
			main.hud.mensagem("Você bebeu: %s." % item["nome"])
		_:
			main.hud.mensagem("%s não tem uso ainda." % item["nome"])


## Auto poção de mana: bebe sozinho quando a mana cai abaixo da metade (1 por segundo).
func _auto_pocao_mana() -> void:
	if not auto_mana or t_auto_mana > 0.0 or estado == "morto" or not mochila.has("pocao_mana"):
		return
	if mana >= mana_max() * Data.AUTO_MANA_LIMITE:
		return
	t_auto_mana = Data.AUTO_MANA_INTERVALO
	mana = minf(mana_max(), mana + float(Data.ITENS["pocao_mana"].get("mana", 0)))
	remover_item("pocao_mana")
	main.caca_fora.gastou("pocao_mana")
	main.texto_flutuante("+mana", global_position + Vector2(0, -34), Color(0.45, 0.6, 1.0))


## Auto comer: come sozinho (no máximo 1 a cada 2 s) quando a fome cai abaixo de 60
## ou a sede abaixo de 35%. Funciona com o bot ligado ou desligado.
func _auto_comer() -> void:
	if not auto_comer or t_auto_comer > 0.0 or estado == "morto":
		return
	var com_fome := fome < AUTO_COMER_FOME
	var com_sede := sede < sede_max() * AUTO_COMER_SEDE
	if not com_fome and not com_sede:
		return
	t_auto_comer = 2.0
	var id := melhor_comida(com_sede and not com_fome)
	if id == "":
		if t_sem_comida <= 0.0 and (fome < 30.0 or sede < sede_max() * 0.2):
			main.hud.mensagem("Acabou a comida! Compre carne ou frutas no mercador.", Color(1, 0.6, 0.35))
			t_sem_comida = 60.0
		return
	# sem fome, só com sede: só come se a comida matar a sede
	if not com_fome and float(Data.ITENS[id].get("sede", 0)) <= 0.0:
		return
	usar_item(id, false)


## A comida da mochila que mais mata a fome (ou a sede, com por_sede).
func melhor_comida(por_sede: bool = false) -> String:
	var melhor := ""
	var valor := -1.0
	for id in mochila.keys():
		var item: Dictionary = Data.ITENS[id]
		if item["tipo"] != "comida":
			continue
		var v := float(item.get("sede", 0)) * 10.0 + float(item["fome"]) if por_sede else float(item["fome"])
		if v > valor:
			melhor = id
			valor = v
	return melhor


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


## Elmo, armadura, calça, botas e capa dourados (qualquer mistura dos 3 sets dourados).
func set_dourado_completo() -> bool:
	for slot in ["elmo", "armadura", "calca", "botas", "capa"]:
		var id: String = equip.get(slot, "")
		if id == "" or Data.raridade(id) < 5:
			return false
	return true


func _draw() -> void:
	if estado == "morto":
		draw_circle(Vector2.ZERO, 13, Color(0.3, 0.3, 0.3, 0.6))
		return
	draw_colored_polygon(Visual.elipse(Vector2(0, 11), Vector2(15, 0), Vector2(0, 6)), Color(0, 0, 0, 0.3))
	if set_dourado_completo():
		Visual.aura_dourada(self, tempo, main.achatamento)
	if estado == "esquiva":
		draw_circle(-direcao * 14.0, 11, Color(1, 1, 1, 0.12))
		draw_circle(-direcao * 26.0, 8, Color(1, 1, 1, 0.06))
	if luz_restante > 0.0:
		var forca := clampf(luz_restante / 5.0, 0.0, 1.0) * (0.85 + 0.15 * sin(tempo * 3.0))
		draw_circle(Vector2.ZERO, 190.0, Color(1, 0.85, 0.5, 0.05 * forca))
		draw_circle(Vector2.ZERO, 120.0, Color(1, 0.85, 0.5, 0.07 * forca))
		draw_circle(Vector2.ZERO, 60.0, Color(1, 0.9, 0.6, 0.08 * forca))
	if em_defesa:
		# escudo azul em volta: modo defesa (sem fôlego)
		var pul := 0.75 + 0.25 * sin(tempo * 5.0)
		draw_circle(Vector2.ZERO, 30.0, Color(0.35, 0.6, 1.0, 0.1 * pul))
		draw_arc(Vector2.ZERO, 30.0, 0, TAU, 32, Color(0.55, 0.8, 1.0, 0.75 * pul), 3.0, true)
		var esc := Vector2(0, -50)
		draw_colored_polygon(PackedVector2Array([esc + Vector2(-8, -8), esc + Vector2(8, -8), esc + Vector2(7, 2), esc + Vector2(0, 10), esc + Vector2(-7, 2)]), Color(0.3, 0.5, 0.85, 0.9))
		draw_polyline(PackedVector2Array([esc + Vector2(-8, -8), esc + Vector2(8, -8), esc + Vector2(7, 2), esc + Vector2(0, 10), esc + Vector2(-7, 2), esc + Vector2(-8, -8)]), Color(0.85, 0.92, 1.0), 1.5, true)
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
