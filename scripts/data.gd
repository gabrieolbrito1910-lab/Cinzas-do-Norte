extends Node
## Tabelas do jogo: itens, sets, inimigos e fórmula de XP.
## Para balancear o jogo, quase tudo se ajusta aqui.

# Penalidade de morte (estilo Tibia antigo)
const PERDA_XP_MORTE := 0.10        # perde 10% de toda a XP
const CHANCE_PERDER_EQUIPADO := 0.10 # cada item equipado tem 10% de chance de cair

const SLOTS := ["arma", "escudo", "elmo", "armadura", "calca", "botas", "capa"]
const NOME_SLOT := {
	"arma": "Arma", "escudo": "Escudo", "elmo": "Elmo", "armadura": "Armadura",
	"calca": "Calça", "botas": "Botas", "capa": "Capa",
}
const DUAS_MAOS := ["arco", "cajado"]

# ------------------------------------------------------------------ vocações
## 4 vocações, cada uma com 2 modos: "single" (muito dano em um alvo) e "area" (dano menor em todos em volta,
## para upar lurando). A vocação define vida/mana por nível, redução de dano, regeneração, dano e cura.
const VOCACOES := {
	"guerreiro": {"nome": "Guerreiro", "vida_nivel": 18.0, "mana_nivel": 4.0, "reducao_nivel": 0.006, "reducao_max": 0.5, "corte_max": 0.95,
		"regen_nivel": 0.06, "dano": 0.85, "cura": 1.0, "armas": ["espada", "machado", "clava", "punho"],
		"resumo": "Tanque corpo a corpo. Aguenta muitos monstros, upa em lugares mais fortes com menos nível, mas causa menos dano."},
	"arqueiro": {"nome": "Arqueiro", "vida_nivel": 12.0, "mana_nivel": 12.0, "reducao_nivel": 0.003, "reducao_max": 0.3, "corte_max": 0.85,
		"regen_nivel": 0.03, "dano": 1.15, "cura": 0.75, "armas": ["arco"],
		"resumo": "Equilibrado: dano médio, cura média, ataca de longe."},
	"curandeiro": {"nome": "Curandeiro", "vida_nivel": 10.0, "mana_nivel": 24.0, "reducao_nivel": 0.0013, "reducao_max": 0.5, "corte_max": 0.8,
		"regen_nivel": 0.02, "dano": 0.85, "cura": 1.7, "armas": ["cajado"],
		"resumo": "Corpo de papel, dano igual ao do guerreiro, a melhor cura do jogo (no futuro cura os colegas)."},
	"mago": {"nome": "Mago", "vida_nivel": 8.0, "mana_nivel": 28.0, "reducao_nivel": 0.0012, "reducao_max": 0.45, "corte_max": 0.75,
		"regen_nivel": 0.015, "dano": 1.45, "cura": 0.4, "armas": ["cajado"],
		"resumo": "O maior dano do jogo. Ainda mais frágil que o curandeiro e com pouca cura."},
}
## 12/12 (dono: "o mago toma IK do boss e o guerreiro nem abaixa a vida"):
## corte_max = quanto do dano dá para cortar no máximo (defesa + nível). O guerreiro chegava a cortar 97,6%.
## O mago e o curandeiro ganharam proteção que cresce com o nível ("escudo arcano") e um pouco mais de vida.
## Nenhum golpe ou magia de boss tira mais que esta fração da vida máxima de uma vez (sem IK com a vida cheia).
const TETO_GOLPE_BOSS := 0.4
## Boss com "perfura" no def: pelo menos essa fração do dano entra, mesmo com muita defesa (o guerreiro também sente).
const ORDEM_VOCACOES := ["guerreiro", "arqueiro", "mago", "curandeiro"]
const MODOS := {
	"single": {"nome": "Single", "resumo": "Muito dano em um alvo só."},
	"area": {"nome": "Área", "resumo": "Dano menor, mas em todos em volta. Para upar lurando vários monstros."},
}
## No modo área, o dano por monstro é esta fração do dano single.
const MULT_AREA := 0.55
## No modo single, ataques e magias de um alvo dão +45% (dono: single estava fraco; 12/12 subiu de 25% para 45%
## para a hunt um por um render perto da hunt de lurar).
const MULT_SINGLE := 1.2   # 12/12 noite: 1,45 → 1,2 (dono: diminuir um pouco o dano; hunt mais cheia)
## XP extra dos monstros de matar um por um (de longe). 12/12 tarde: voltou para 1,0 (sem extra); com a hunt cheia o single
## já rende igual ou mais que lurar (Saci ~190 kk/h, Pisadeira ~150 kk/h, mula lurando ~125–150 kk/h, nível 500).
const MULT_XP_UM_POR_UM := 1.0

## Bênção: comprada pela mochila; protege mochila e equipamento na próxima morte e some.
## A XP e as skills caem normalmente. Preço = moedas por nível (mínimo 1 nível).
const PRECO_BENCAO_NIVEL := 200

func preco_bencao(nivel: int) -> int:
	if nivel <= BENCAO_GRATIS_ATE:
		return 0
	return PRECO_BENCAO_NIVEL * maxi(1, nivel)

## Até este nível a bênção é de graça e se renova sozinha a cada morte.
const BENCAO_GRATIS_ATE := 80

## Auto poção de mana: bebe quando a mana fica abaixo desta fração (no máximo 1 por segundo).
const AUTO_MANA_LIMITE := 0.5
const AUTO_MANA_INTERVALO := 1.0

## "Vender tudo": regra por raridade dos equipamentos (0 branco … 4 laranja).
## "tudo" vende todos; "repetidos" deixa 1 de cada (contando o equipado); "guardar" não vende.
## Materiais e objetos de valor sempre são vendidos; comida, poções, ferramentas e madeira nunca.
const REGRAS_VENDA := ["tudo", "repetidos", "guardar"]
const NOME_REGRA_VENDA := {"tudo": "Vende todos", "repetidos": "Só repetidos", "guardar": "Não vende"}
## Padrão (pedido do dono): todas as cores vendem só os repetidos.
const VENDA_PADRAO := ["repetidos", "repetidos", "repetidos", "repetidos", "repetidos"]

## Magias: [magia 1, magia 2] por vocação e modo. A luz é de todos e tem botão próprio.
const MAGIAS_VOCACAO := {
	"guerreiro": {"single": ["golpe", "cura"], "area": ["giro", "cura"]},
	"arqueiro": {"single": ["sagrado", "cura_media"], "area": ["chuva", "cura_media"]},
	"mago": {"single": ["fogo", "cura_leve"], "area": ["explosao", "cura_leve"]},
	"curandeiro": {"single": ["terra", "cura_forte"], "area": ["terremoto", "cura_forte"]},
}
## Elementos (11/12, dono): mago arma ENERGIA, single/área FOGO; arqueiro flecha FÍSICA, single/área SAGRADO;
## curandeiro arma GELO, single/área TERRA; guerreiro FÍSICO em tudo. Opção de animação escolhida para cada um
## (nomes em magia_fx.gd OPCOES; o dono aprova pela vitrine tests/vitrine_magias.gd).
## Escolha do dono (11/12): esfera elétrica, cometa, meteoro, flecha com rastro branco, estrela de luz, estrela que explode,
## caco de gelo, pedrada, terremoto, golpe de impacto, onda de choque.
var ESTILO_MAGIA := {"energia": 1, "gelo": 1, "flecha": 2, "fogo": 2, "sagrado": 3, "terra": 1,
	"explosao": 2, "chuva": 3, "terremoto": 1, "golpe": 2, "giro": 2}
const ELEMENTO_ARMA := {"mago": "energia", "curandeiro": "gelo", "arqueiro": "flecha"}
## Cor do número de dano por elemento (dono 12/12): físico continua branco, energia azul, fogo laranja,
## gelo azul-claro, terra verde, sagrado amarelo.
const COR_DANO := {
	"fisico": Color(1, 0.95, 0.8), "energia": Color(0.4, 0.62, 1.0), "fogo": Color(1, 0.5, 0.12),
	"gelo": Color(0.6, 0.92, 1.0), "terra": Color(0.45, 0.9, 0.3), "sagrado": Color(1, 0.88, 0.2),
}
## Magia, projétil ou efeito -> elemento do dano.
const ELEMENTO_DANO := {
	"energia": "energia", "orbe": "energia", "fogo": "fogo", "explosao": "fogo", "gelo": "gelo", "tempestade": "gelo",
	"terra": "terra", "terremoto": "terra", "espinho": "terra", "sagrado": "sagrado", "chuva": "sagrado", "lanca_ceu": "sagrado",
	"flecha": "fisico", "golpe": "fisico", "giro": "fisico",
}


static func elemento_dano(id: String) -> String:
	return ELEMENTO_DANO.get(id, "fisico")


static func cor_dano(elemento: String) -> Color:
	return COR_DANO.get(elemento, COR_DANO["fisico"])
## mana, recarga (s); "area" = raio do golpe em área; "alcance" = até onde mira; "mult" sobre a fórmula base.
const MAGIAS := {
	"golpe": {"nome": "GOLPE", "titulo": "Golpe brutal", "mana": 14.0, "recarga": 1.5, "alcance": 95.0, "mult": 2.6,
		"texto": "Um golpe pesado no monstro mais perto."},
	"giro": {"nome": "GIRO", "titulo": "Giro de aço", "mana": 20.0, "recarga": 1.6, "area": 160.0, "mult": 2.6,
		"texto": "Gira a arma e acerta todos em volta."},
	"sagrado": {"nome": "SAGRADO", "titulo": "Flecha sagrada", "mana": 8.0, "recarga": 0.7, "alcance": 620.0, "mult": 1.0,
		"texto": "Dano sagrado em um alvo."},
	"chuva": {"nome": "LUZ", "titulo": "Chuva de luz", "mana": 16.0, "recarga": 1.5, "alcance": 600.0, "area": 140.0, "mult": 1.0,
		"texto": "Dano sagrado: luz cai em volta do alvo."},
	"fogo": {"nome": "FOGO", "titulo": "Bola de fogo", "mana": 8.0, "recarga": 0.6, "alcance": 560.0, "mult": 1.0,
		"texto": "O maior dano mágico em um alvo."},
	"explosao": {"nome": "EXPLOSÃO", "titulo": "Explosão de fogo", "mana": 18.0, "recarga": 1.4, "alcance": 560.0, "area": 150.0, "mult": 1.0,
		"texto": "Explode em volta do alvo e queima todos perto dele."},
	"gelo": {"nome": "GELO", "titulo": "Lança de gelo", "mana": 8.0, "recarga": 0.6, "alcance": 560.0, "mult": 1.0,
		"texto": "Uma lança de gelo em um alvo."},
	"tempestade": {"nome": "TEMPESTADE", "titulo": "Tempestade de gelo", "mana": 18.0, "recarga": 1.4, "alcance": 560.0, "area": 150.0, "mult": 1.0,
		"texto": "Gelo cai em volta do alvo."},
	"terra": {"nome": "PEDRA", "titulo": "Pedrada", "mana": 8.0, "recarga": 0.6, "alcance": 560.0, "mult": 1.0,
		"texto": "Dano de terra em um alvo."},
	"terremoto": {"nome": "TERREMOTO", "titulo": "Terremoto", "mana": 18.0, "recarga": 1.4, "alcance": 560.0, "area": 150.0, "mult": 1.0,
		"texto": "Dano de terra em volta do alvo."},
	"cura": {"nome": "CURA", "titulo": "Cura", "mana": 16.0, "recarga": 1.2, "texto": "Recupera vida."},
	"cura_media": {"nome": "CURA", "titulo": "Cura", "mana": 14.0, "recarga": 1.2, "texto": "Recupera vida."},
	"cura_leve": {"nome": "CURA", "titulo": "Cura leve", "mana": 12.0, "recarga": 1.2, "texto": "Recupera pouca vida."},
	"cura_forte": {"nome": "CURA", "titulo": "Cura forte", "mana": 18.0, "recarga": 1.0, "texto": "Recupera muita vida."},
	"luz": {"nome": "LUZ", "titulo": "Luz", "mana": 20.0, "recarga": 1.0, "texto": "Clareia o escuro por 90 segundos."},
}


# Skills (estilo Tibia/Albion): sobem usando a arma, e cada nível acima de 10 dá +3% de dano dela.
const SKILLS := ["espada", "machado", "clava", "distancia", "magia", "escudo", "pesca"]
const NOME_SKILL := {"espada": "Espada", "machado": "Machado", "clava": "Clava", "distancia": "Distância",
	"magia": "Magia", "escudo": "Escudo", "pesca": "Pesca"}
## Ao morrer, cada skill perde metade do que é preciso para o nível atual (pode cair de nível).
const PERDA_SKILL_MORTE := 0.5
const SKILL_DA_CLASSE := {"espada": "espada", "machado": "machado", "clava": "clava", "arco": "distancia", "cajado": "magia"}
const SKILL_INICIAL := 10
## Treinador: moedas por tentativa de skill (magia precisa de 4x mais tentativas, então custa 1/4 por tentativa).
## Assim um nível custa o mesmo em todas as skills e fica mais caro quanto mais alta a skill.
const PRECO_TENTATIVA := 20.0
## Pacotes de moedas do treinador (0 = todas as moedas).
const PACOTES_TREINO := [1000, 10000, 100000, 1000000, 0]


func preco_tentativa(skill: String) -> float:
	return PRECO_TENTATIVA / (4.0 if skill == "magia" else 1.0)

# Cores base de cada set
const C_COURO := Color(0.55, 0.38, 0.22)
const C_COURO2 := Color(0.36, 0.24, 0.13)
const C_FERRO := Color(0.66, 0.68, 0.73)
const C_FERRO2 := Color(0.42, 0.44, 0.5)
const C_MAGO := Color(0.28, 0.3, 0.62)
const C_MAGO2 := Color(0.9, 0.75, 0.35)
const C_CACA := Color(0.27, 0.42, 0.27)
const C_CACA2 := Color(0.5, 0.36, 0.2)
const C_CINZA := Color(0.2, 0.19, 0.21)
const C_CINZA2 := Color(1.0, 0.5, 0.18)
const C_SOMBRA := Color(0.13, 0.11, 0.17)
const C_SOMBRA2 := Color(0.7, 0.35, 1.0)
const C_BARB := Color(0.45, 0.33, 0.22)
const C_BARB2 := Color(0.82, 0.78, 0.68)
const C_DRUI := Color(0.2, 0.36, 0.2)
const C_DRUI2 := Color(0.75, 0.6, 0.3)
const C_ESCA := Color(0.2, 0.45, 0.48)
const C_ESCA2 := Color(0.75, 0.9, 0.85)
const C_DRAC := Color(0.5, 0.12, 0.1)
const C_DRAC2 := Color(1.0, 0.75, 0.3)
const C_ARCA := Color(0.32, 0.2, 0.55)
const C_ARCA2 := Color(0.6, 0.95, 1.0)
const C_VENTO := Color(0.75, 0.82, 0.85)
const C_VENTO2 := Color(0.35, 0.6, 0.85)
const C_NECRO := Color(0.12, 0.16, 0.13)
const C_NECRO2 := Color(0.45, 1.0, 0.55)

## Campos dos itens equipáveis:
## slot, classe (armas), estilo (desenho), cor, cor2,
## dano, defesa, magia (força das magias), mana (mana máxima), vel (velocidade extra)
## Itens do jogo. ITENS (abaixo) é uma cópia desta lista mais as versões forjadas (id#1 ... id#5).
const ITENS_BASE := {
	# ----- armas: espadas (uma mão) -----
	"punhos": {"nome": "Punhos", "tipo": "arma", "slot": "arma", "classe": "punho", "dano": 0, "cor": Color(0.9, 0.76, 0.6)},
	"espada_curta": {"nome": "Espada curta", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 16.0, "dano": 3, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"espada_ferro": {"nome": "Espada de ferro", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 21.0, "dano": 8, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"lamina_cinzas": {"guardado": true, "nome": "Lâmina das Cinzas", "tipo": "arma", "slot": "arma", "classe": "espada", "dano": 20, "lamina": 28.0, "cor": Color(0.3, 0.28, 0.3), "cor2": C_CINZA2, "brilho": true},
	# ----- machados (uma mão, mais lentos e fortes) -----
	"machado_lenhador": {"nome": "Machado de lenhador", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.0, "dano": 6, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"machado_troll": {"nome": "Machado do troll", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.3, "dano": 13, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	# ----- clavas e martelos (uma mão, golpe forte que empurra) -----
	"clava_madeira": {"nome": "Clava de madeira", "tipo": "arma", "slot": "arma", "classe": "clava", "estilo": "madeira", "dano": 4, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"maca_ferro": {"nome": "Maça de ferro", "tipo": "arma", "slot": "arma", "classe": "clava", "estilo": "maca", "dano": 9, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"martelo_guerra": {"nome": "Martelo de guerra", "tipo": "arma", "slot": "arma", "classe": "clava", "estilo": "martelo", "dano": 15, "vida_max": 10, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	"martelo_sombrio": {"nome": "Martelo sombrio", "tipo": "arma", "slot": "arma", "classe": "clava", "estilo": "martelo", "dano": 26, "vida_max": 25, "brilho": true, "cor": Color(0.22, 0.38, 0.80), "cor2": Color(0.12, 0.20, 0.50)},
	# ----- arcos (duas mãos, atacam de longe) -----
	"arco_curto": {"nome": "Arco curto", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 0.9, "alcance": 420.0, "dano": 4, "cor": Color(0.92, 0.90, 0.84), "cor2": Color(0.62, 0.58, 0.50)},
	"arco_longo": {"nome": "Arco longo", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.15, "alcance": 520.0, "dano": 11, "cor": Color(0.42, 0.76, 0.35), "cor2": Color(0.20, 0.44, 0.17)},
	"arco_espectral": {"nome": "Arco espectral", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.1, "alcance": 560.0, "dano": 13, "cor": Color(0.42, 0.76, 0.35), "cor2": Color(0.20, 0.44, 0.17)},
	"arco_cinzas": {"guardado": true, "nome": "Arco das Cinzas", "tipo": "arma", "slot": "arma", "classe": "arco", "dano": 18, "alcance": 600.0, "tam": 1.2, "cor": C_CINZA, "cor2": C_CINZA2, "brilho": true},
	# ----- cajados (duas mãos, soltam orbes e fortalecem magias) -----
	"cajado_aprendiz": {"nome": "Cajado de aprendiz", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "aprendiz", "dano": 2, "magia": 4, "regen_mana": 0.2, "cor": Color(0.95, 0.95, 1.00), "cor2": Color(0.68, 0.70, 0.82)},
	"cajado_runico": {"nome": "Cajado rúnico", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "runico", "dano": 4, "magia": 14, "regen_mana": 0.5, "cor": Color(0.25, 0.68, 0.45), "cor2": Color(0.65, 0.95, 0.60)},
	"cajado_cinzas": {"guardado": true, "nome": "Cajado das Cinzas", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "cinzas", "dano": 6, "magia": 20, "regen_mana": 0.6, "cor": C_CINZA2, "cor2": C_CINZA},

	# ----- escudos -----
	"escudo_madeira": {"nome": "Escudo de madeira", "tipo": "escudo", "slot": "escudo", "estilo": "madeira", "defesa": 2, "vida_max": 8, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"escudo_ferro": {"nome": "Escudo de ferro", "tipo": "escudo", "slot": "escudo", "estilo": "ferro", "defesa": 5, "vida_max": 24, "regen": 0.3, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"escudo_cinzas": {"guardado": true, "nome": "Escudo das Cinzas", "tipo": "escudo", "slot": "escudo", "estilo": "cinzas", "defesa": 10, "vida_max": 45, "regen": 0.6, "cor": C_CINZA, "cor2": C_CINZA2},

	# ----- set de couro (iniciante) -----
	"capuz_couro": {"nome": "Capuz de couro", "tipo": "elmo", "slot": "elmo", "estilo": "couro", "defesa": 2, "vida_max": 9, "regen": 0.1, "mana": 6, "regen_mana": 0.1, "vel": 0.01, "cor": Color(0.92, 0.90, 0.84), "cor2": Color(0.62, 0.58, 0.50)},
	"armadura_couro": {"nome": "Armadura de couro", "tipo": "armadura", "slot": "armadura", "estilo": "couro", "defesa": 3, "vida_max": 16, "regen": 0.15, "mana": 10, "regen_mana": 0.15, "vel": 0.01, "cor": Color(0.92, 0.90, 0.84), "cor2": Color(0.62, 0.58, 0.50)},
	"calca_couro": {"nome": "Calça de couro", "tipo": "calca", "slot": "calca", "estilo": "couro", "defesa": 2, "vida_max": 8, "mana": 4, "cor": Color(0.72, 0.70, 0.66), "cor2": Color(0.92, 0.90, 0.84)},
	"botas_couro": {"nome": "Botas de couro", "tipo": "botas", "slot": "botas", "estilo": "couro", "defesa": 1, "vida_max": 4, "vel": 0.03, "cor": Color(0.72, 0.70, 0.66), "cor2": Color(0.92, 0.90, 0.84)},
	# ----- set de ferro (cavaleiro) -----
	"elmo_ferro": {"nome": "Elmo de ferro", "tipo": "elmo", "slot": "elmo", "estilo": "ferro", "defesa": 3, "vida_max": 18, "regen": 0.2, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"armadura_ferro": {"nome": "Armadura de ferro", "tipo": "armadura", "slot": "armadura", "estilo": "ferro", "defesa": 6, "vida_max": 38, "regen": 0.45, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"calca_ferro": {"nome": "Calça de ferro", "tipo": "calca", "slot": "calca", "estilo": "ferro", "defesa": 3, "vida_max": 18, "regen": 0.2, "cor": Color(0.67, 0.68, 0.70), "cor2": Color(0.86, 0.87, 0.90)},
	"botas_ferro": {"nome": "Botas de ferro", "tipo": "botas", "slot": "botas", "estilo": "ferro", "defesa": 2, "vida_max": 10, "vel": 0.01, "cor": Color(0.67, 0.68, 0.70), "cor2": Color(0.86, 0.87, 0.90)},
	# ----- set de mago -----
	"chapeu_mago": {"nome": "Chapéu de mago", "tipo": "elmo", "slot": "elmo", "estilo": "mago", "defesa": 0, "magia": 6, "mana": 30, "regen_mana": 0.4, "cor": Color(0.25, 0.68, 0.45), "cor2": Color(0.65, 0.95, 0.60)},
	"manto_mago": {"nome": "Manto de mago", "tipo": "armadura", "slot": "armadura", "estilo": "mago", "defesa": 0, "magia": 9, "mana": 55, "regen_mana": 0.7, "cor": Color(0.25, 0.68, 0.45), "cor2": Color(0.65, 0.95, 0.60)},
	"calca_mago": {"nome": "Calça de linho arcano", "tipo": "calca", "slot": "calca", "estilo": "mago", "magia": 3, "mana": 15, "regen_mana": 0.2, "cor": Color(0.20, 0.53, 0.35), "cor2": Color(0.25, 0.68, 0.45)},
	"botas_mago": {"nome": "Sandálias do sábio", "tipo": "botas", "slot": "botas", "estilo": "mago", "mana": 15, "regen_mana": 0.25, "vel": 0.03, "cor": Color(0.20, 0.53, 0.35), "cor2": Color(0.25, 0.68, 0.45)},
	"capa_mago": {"nome": "Capa estrelada", "tipo": "capa", "slot": "capa", "estilo": "mago", "magia": 4, "mana": 15, "regen_mana": 0.25, "cor": Color(0.25, 0.68, 0.45), "cor2": Color(0.65, 0.95, 0.60)},
	# ----- set de caçador (arqueiro) -----
	"capuz_cacador": {"nome": "Capuz de caçador", "tipo": "elmo", "slot": "elmo", "estilo": "cacador", "defesa": 2, "vida_max": 15, "regen": 0.2, "mana": 10, "regen_mana": 0.15, "vel": 0.01, "cor": Color(0.42, 0.76, 0.35), "cor2": Color(0.20, 0.44, 0.17)},
	"gibao_cacador": {"nome": "Gibão de caçador", "tipo": "armadura", "slot": "armadura", "estilo": "cacador", "defesa": 6, "vida_max": 28, "regen": 0.25, "mana": 18, "regen_mana": 0.2, "vel": 0.03, "cor": Color(0.42, 0.76, 0.35), "cor2": Color(0.20, 0.44, 0.17)},
	"calca_cacador": {"nome": "Calça de caçador", "tipo": "calca", "slot": "calca", "estilo": "cacador", "defesa": 2, "vida_max": 12, "mana": 8, "cor": Color(0.33, 0.59, 0.27), "cor2": Color(0.42, 0.76, 0.35)},
	"botas_cacador": {"nome": "Botas de caçador", "tipo": "botas", "slot": "botas", "estilo": "cacador", "defesa": 2, "vida_max": 8, "vel": 0.05, "cor": Color(0.33, 0.59, 0.27), "cor2": Color(0.42, 0.76, 0.35)},
	"capa_cacador": {"nome": "Capa da floresta", "tipo": "capa", "slot": "capa", "estilo": "cacador", "defesa": 1, "vida_max": 10, "mana": 10, "vel": 0.03, "cor": Color(0.42, 0.76, 0.35), "cor2": Color(0.20, 0.44, 0.17)},
	# ----- set das cinzas (chefe) -----
	"elmo_cinzas": {"guardado": true, "nome": "Elmo das Cinzas", "tipo": "elmo", "slot": "elmo", "estilo": "cinzas", "defesa": 5, "vida_max": 35, "regen": 0.5, "cor": C_CINZA, "cor2": C_CINZA2},
	"armadura_cinzas": {"guardado": true, "nome": "Armadura das Cinzas", "tipo": "armadura", "slot": "armadura", "estilo": "cinzas", "defesa": 10, "vida_max": 70, "regen": 1.0, "cor": C_CINZA, "cor2": C_CINZA2},
	"calca_cinzas": {"guardado": true, "nome": "Calça das Cinzas", "tipo": "calca", "slot": "calca", "estilo": "cinzas", "defesa": 4, "vida_max": 35, "regen": 0.5, "cor": C_CINZA, "cor2": C_CINZA2},
	"botas_cinzas": {"guardado": true, "nome": "Botas das Cinzas", "tipo": "botas", "slot": "botas", "estilo": "cinzas", "defesa": 3, "vel": 0.05, "vida_max": 20, "cor": C_CINZA, "cor2": C_CINZA2},
	"capa_cinzas": {"guardado": true, "nome": "Manto de brasas", "tipo": "capa", "slot": "capa", "estilo": "cinzas", "defesa": 3, "vida_max": 25, "regen": 0.5, "cor": Color(0.35, 0.08, 0.06), "cor2": C_CINZA2},
	# ----- set sombrio (Terras Sombrias) -----
	"capuz_sombrio": {"nome": "Capuz sombrio", "tipo": "elmo", "slot": "elmo", "estilo": "sombrio", "defesa": 7, "vida_max": 42, "regen": 0.5, "cor": Color(0.22, 0.38, 0.80), "cor2": Color(0.12, 0.20, 0.50)},
	"armadura_sombria": {"nome": "Armadura sombria", "tipo": "armadura", "slot": "armadura", "estilo": "sombrio", "defesa": 14, "vida_max": 88, "regen": 1.05, "cor": Color(0.22, 0.38, 0.80), "cor2": Color(0.12, 0.20, 0.50)},
	"calca_sombria": {"nome": "Calça sombria", "tipo": "calca", "slot": "calca", "estilo": "sombrio", "defesa": 7, "vida_max": 42, "regen": 0.5, "cor": Color(0.17, 0.30, 0.62), "cor2": Color(0.22, 0.38, 0.80)},
	"botas_sombrias": {"nome": "Botas sombrias", "tipo": "botas", "slot": "botas", "estilo": "sombrio", "defesa": 4, "vida_max": 24, "vel": 0.04, "cor": Color(0.17, 0.30, 0.62), "cor2": Color(0.22, 0.38, 0.80)},
	"capa_sombria": {"nome": "Capa da noite", "tipo": "capa", "slot": "capa", "estilo": "sombrio", "defesa": 4, "vida_max": 28, "regen": 0.35, "cor": Color(0.22, 0.38, 0.80), "cor2": Color(0.12, 0.20, 0.50)},
	"escudo_sombrio": {"nome": "Escudo sombrio", "tipo": "escudo", "slot": "escudo", "estilo": "sombrio", "defesa": 12, "vida_max": 56, "regen": 0.7, "cor": Color(0.22, 0.38, 0.80), "cor2": Color(0.12, 0.20, 0.50)},
	"espada_sombria": {"nome": "Espada sombria", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 30.0, "dano": 26, "brilho": true, "cor": Color(0.22, 0.38, 0.80), "cor2": Color(0.12, 0.20, 0.50)},
	"arco_sombrio": {"nome": "Arco sombrio", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.2, "alcance": 620.0, "dano": 24, "brilho": true, "cor": Color(0.30, 0.58, 0.95), "cor2": Color(0.15, 0.33, 0.65)},
	# ----- roupas do necromante -----
	"capuz_necromante": {"guardado": true, "nome": "Capuz do necromante", "tipo": "elmo", "slot": "elmo", "estilo": "sombrio", "magia": 9, "mana": 35, "regen_mana": 0.4, "defesa": 0, "cor": C_NECRO, "cor2": C_NECRO2},
	"manto_necromante": {"guardado": true, "nome": "Manto do necromante", "tipo": "armadura", "slot": "armadura", "estilo": "mago", "magia": 14, "mana": 70, "regen_mana": 0.8, "defesa": 1, "cor": C_NECRO, "cor2": C_NECRO2},
	"cajado_necromante": {"guardado": true, "nome": "Cajado do necromante", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "runico", "dano": 8, "magia": 28, "regen_mana": 0.8, "cor": C_NECRO2, "cor2": Color(0.25, 0.22, 0.2)},
	# ----- roupas da bruxa -----
	"chapeu_bruxa": {"guardado": true, "nome": "Chapéu da bruxa", "tipo": "elmo", "slot": "elmo", "estilo": "mago", "defesa": 0, "magia": 7, "mana": 30, "regen_mana": 0.4, "cor": Color(0.25, 0.12, 0.3), "cor2": Color(0.5, 0.95, 0.4)},
	"manto_bruxa": {"guardado": true, "nome": "Manto da bruxa", "tipo": "armadura", "slot": "armadura", "estilo": "mago", "defesa": 0, "magia": 10, "mana": 55, "regen_mana": 0.6, "cor": Color(0.22, 0.1, 0.28), "cor2": Color(0.5, 0.95, 0.4)},
	"cajado_bruxa": {"guardado": true, "nome": "Galho da bruxa", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "runico", "dano": 5, "magia": 16, "regen_mana": 0.5, "cor": Color(0.6, 1.0, 0.4), "cor2": Color(0.3, 0.2, 0.15)},
	# ----- set bárbaro (cavaleiro do leste: pele de urso) -----
	"elmo_barbaro": {"nome": "Elmo bárbaro", "tipo": "elmo", "slot": "elmo", "estilo": "barbaro", "defesa": 5, "vida_max": 30, "regen": 0.4, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	"armadura_barbaro": {"nome": "Peitoral de pele", "tipo": "armadura", "slot": "armadura", "estilo": "barbaro", "defesa": 10, "vida_max": 62, "regen": 0.75, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	"calca_barbaro": {"nome": "Calça de pele", "tipo": "calca", "slot": "calca", "estilo": "barbaro", "defesa": 5, "vida_max": 30, "regen": 0.4, "cor": Color(0.23, 0.48, 0.23), "cor2": Color(0.30, 0.62, 0.30)},
	"botas_barbaro": {"nome": "Botas de pele", "tipo": "botas", "slot": "botas", "estilo": "barbaro", "defesa": 3, "vida_max": 18, "vel": 0.03, "cor": Color(0.23, 0.48, 0.23), "cor2": Color(0.30, 0.62, 0.30)},
	"capa_barbaro": {"nome": "Manto de urso", "tipo": "capa", "slot": "capa", "estilo": "barbaro", "defesa": 2, "vida_max": 20, "regen": 0.25, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	"machado_barbaro": {"nome": "Machado bárbaro", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.25, "dano": 16, "vida_max": 15, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	# ----- set druida (mago da natureza) -----
	"capuz_druida": {"nome": "Galhada do druida", "tipo": "elmo", "slot": "elmo", "estilo": "druida", "defesa": 0, "magia": 8, "mana": 42, "regen_mana": 0.55, "cor": Color(0.25, 0.48, 0.90), "cor2": Color(0.62, 0.86, 1.00)},
	"manto_druida": {"nome": "Manto de folhas", "tipo": "armadura", "slot": "armadura", "estilo": "druida", "defesa": 1, "magia": 13, "mana": 77, "regen_mana": 1, "cor": Color(0.25, 0.48, 0.90), "cor2": Color(0.62, 0.86, 1.00)},
	"calca_druida": {"nome": "Calça de casca", "tipo": "calca", "slot": "calca", "estilo": "druida", "magia": 4, "mana": 21, "regen_mana": 0.3, "cor": Color(0.20, 0.37, 0.70), "cor2": Color(0.25, 0.48, 0.90)},
	"botas_druida": {"nome": "Sandálias de raiz", "tipo": "botas", "slot": "botas", "estilo": "druida", "mana": 21, "regen_mana": 0.35, "vel": 0.04, "cor": Color(0.20, 0.37, 0.70), "cor2": Color(0.25, 0.48, 0.90)},
	"capa_druida": {"nome": "Capa de musgo", "tipo": "capa", "slot": "capa", "estilo": "druida", "magia": 6, "mana": 21, "regen_mana": 0.35, "cor": Color(0.25, 0.48, 0.90), "cor2": Color(0.62, 0.86, 1.00)},
	"cajado_druida": {"nome": "Cajado do druida", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "druida", "dano": 6, "magia": 26, "regen_mana": 0.8, "regen": 0.4, "brilho": true, "cor": Color(0.25, 0.48, 0.90), "cor2": Color(0.62, 0.86, 1.00)},
	# ----- set de escamas (arqueiro do mar) -----
	"elmo_escamas": {"nome": "Elmo de escamas", "tipo": "elmo", "slot": "elmo", "estilo": "escamas", "defesa": 4, "vida_max": 21, "regen": 0.3, "mana": 14, "regen_mana": 0.2, "vel": 0.02, "cor": Color(0.30, 0.58, 0.95), "cor2": Color(0.15, 0.33, 0.65)},
	"armadura_escamas": {"nome": "Cota de escamas", "tipo": "armadura", "slot": "armadura", "estilo": "escamas", "defesa": 8, "vida_max": 38, "regen": 0.35, "mana": 24, "regen_mana": 0.3, "vel": 0.04, "cor": Color(0.30, 0.58, 0.95), "cor2": Color(0.15, 0.33, 0.65)},
	"calca_escamas": {"nome": "Calça de escamas", "tipo": "calca", "slot": "calca", "estilo": "escamas", "defesa": 4, "vida_max": 18, "mana": 10, "cor": Color(0.23, 0.45, 0.74), "cor2": Color(0.30, 0.58, 0.95)},
	"botas_escamas": {"nome": "Botas de escamas", "tipo": "botas", "slot": "botas", "estilo": "escamas", "defesa": 2, "vida_max": 10, "vel": 0.07, "cor": Color(0.23, 0.45, 0.74), "cor2": Color(0.30, 0.58, 0.95)},
	"capa_escamas": {"nome": "Capa de alga", "tipo": "capa", "slot": "capa", "estilo": "escamas", "defesa": 1, "vida_max": 14, "mana": 14, "vel": 0.04, "cor": Color(0.30, 0.58, 0.95), "cor2": Color(0.15, 0.33, 0.65)},
	"arco_elfico": {"nome": "Arco élfico", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.15, "alcance": 580.0, "dano": 21, "vel": 0.03, "brilho": true, "cor": Color(0.30, 0.58, 0.95), "cor2": Color(0.15, 0.33, 0.65)},
	# ----- Ilha Esquecida: set dracônico (cavaleiro) -----
	"elmo_draconico": {"nome": "Elmo dracônico", "tipo": "elmo", "slot": "elmo", "estilo": "cinzas", "defesa": 10, "vida_max": 60, "regen": 0.75, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	"armadura_draconica": {"nome": "Armadura dracônica", "tipo": "armadura", "slot": "armadura", "estilo": "cinzas", "defesa": 20, "vida_max": 125, "regen": 1.5, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	"calca_draconica": {"nome": "Calça dracônica", "tipo": "calca", "slot": "calca", "estilo": "cinzas", "defesa": 10, "vida_max": 60, "regen": 0.75, "cor": Color(0.41, 0.19, 0.62), "cor2": Color(0.52, 0.24, 0.80)},
	"botas_draconicas": {"nome": "Botas dracônicas", "tipo": "botas", "slot": "botas", "estilo": "cinzas", "defesa": 6, "vida_max": 35, "vel": 0.05, "cor": Color(0.41, 0.19, 0.62), "cor2": Color(0.52, 0.24, 0.80)},
	"escudo_draconico": {"nome": "Escudo dracônico", "tipo": "escudo", "slot": "escudo", "estilo": "cinzas", "defesa": 17, "vida_max": 80, "regen": 1, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	"espada_draconica": {"nome": "Espada dracônica", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 32.0, "dano": 36, "vida_max": 30, "brilho": true, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	"machado_draconico": {"nome": "Machado dracônico", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.35, "dano": 38, "vida_max": 30, "brilho": true, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	"martelo_draconico": {"nome": "Martelo dracônico", "tipo": "arma", "slot": "arma", "classe": "clava", "estilo": "martelo", "dano": 37, "vida_max": 40, "brilho": true, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	# ----- set arcano (mago) -----
	"chapeu_arcano": {"nome": "Chapéu arcano", "tipo": "elmo", "slot": "elmo", "estilo": "mago", "defesa": 0, "magia": 12, "mana": 60, "regen_mana": 0.8, "cor": Color(0.48, 0.24, 0.85), "cor2": Color(0.88, 0.68, 1.00)},
	"manto_arcano": {"nome": "Manto arcano", "tipo": "armadura", "slot": "armadura", "estilo": "mago", "defesa": 1, "magia": 18, "mana": 110, "regen_mana": 1.4, "cor": Color(0.48, 0.24, 0.85), "cor2": Color(0.88, 0.68, 1.00)},
	"calca_arcana": {"nome": "Calça arcana", "tipo": "calca", "slot": "calca", "estilo": "mago", "magia": 6, "mana": 30, "regen_mana": 0.4, "cor": Color(0.37, 0.19, 0.66), "cor2": Color(0.48, 0.24, 0.85)},
	"botas_arcanas": {"nome": "Botas arcanas", "tipo": "botas", "slot": "botas", "estilo": "mago", "mana": 30, "regen_mana": 0.5, "vel": 0.05, "cor": Color(0.37, 0.19, 0.66), "cor2": Color(0.48, 0.24, 0.85)},
	"capa_arcana": {"nome": "Capa arcana", "tipo": "capa", "slot": "capa", "estilo": "mago", "magia": 8, "mana": 30, "regen_mana": 0.5, "cor": Color(0.48, 0.24, 0.85), "cor2": Color(0.88, 0.68, 1.00)},
	"cajado_arcano": {"nome": "Cajado arcano", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "runico", "dano": 10, "magia": 40, "regen_mana": 1.2, "brilho": true, "cor": Color(0.48, 0.24, 0.85), "cor2": Color(0.88, 0.68, 1.00)},
	# ----- set do vento (arqueiro) -----
	"elmo_vento": {"nome": "Elmo do vento", "tipo": "elmo", "slot": "elmo", "estilo": "cacador", "defesa": 5, "vida_max": 30, "regen": 0.4, "mana": 20, "regen_mana": 0.3, "vel": 0.03, "cor": Color(0.70, 0.46, 0.95), "cor2": Color(0.40, 0.22, 0.62)},
	"armadura_vento": {"nome": "Gibão do vento", "tipo": "armadura", "slot": "armadura", "estilo": "cacador", "defesa": 11, "vida_max": 55, "regen": 0.5, "mana": 35, "regen_mana": 0.45, "vel": 0.05, "cor": Color(0.70, 0.46, 0.95), "cor2": Color(0.40, 0.22, 0.62)},
	"calca_vento": {"nome": "Calça do vento", "tipo": "calca", "slot": "calca", "estilo": "escamas", "defesa": 5, "vida_max": 25, "mana": 15, "cor": Color(0.55, 0.36, 0.74), "cor2": Color(0.70, 0.46, 0.95)},
	"botas_vento": {"nome": "Botas do vento", "tipo": "botas", "slot": "botas", "estilo": "escamas", "defesa": 3, "vida_max": 15, "vel": 0.10, "cor": Color(0.55, 0.36, 0.74), "cor2": Color(0.70, 0.46, 0.95)},
	"capa_vento": {"nome": "Capa do vento", "tipo": "capa", "slot": "capa", "estilo": "cacador", "defesa": 2, "vida_max": 20, "mana": 20, "vel": 0.05, "cor": Color(0.70, 0.46, 0.95), "cor2": Color(0.40, 0.22, 0.62)},
	"arco_vento": {"nome": "Arco do vento", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.2, "alcance": 660.0, "dano": 30, "vel": 0.04, "brilho": true, "cor": Color(0.70, 0.46, 0.95), "cor2": Color(0.40, 0.22, 0.62)},
	# ----- capa simples -----
	"capa_viajante": {"nome": "Capa de viajante", "tipo": "capa", "slot": "capa", "estilo": "couro", "defesa": 1, "vida_max": 6, "mana": 6, "vel": 0.01, "cor": Color(0.92, 0.90, 0.84), "cor2": Color(0.62, 0.58, 0.50)},

	# ----- peças novas dos 12 sets (branco, verde, azul e roxo) -----
	"capa_ferro": {"nome": "Capa de ferro", "tipo": "capa", "slot": "capa", "estilo": "couro", "defesa": 2, "vida_max": 12, "regen": 0.15, "cor": Color(0.86, 0.87, 0.90), "cor2": Color(0.55, 0.56, 0.62)},
	"escudo_barbaro": {"nome": "Escudo bárbaro", "tipo": "escudo", "slot": "escudo", "estilo": "madeira", "defesa": 8, "vida_max": 40, "regen": 0.5, "cor": Color(0.30, 0.62, 0.30), "cor2": Color(0.15, 0.36, 0.15)},
	"capa_draconica": {"nome": "Capa dracônica", "tipo": "capa", "slot": "capa", "estilo": "cinzas", "defesa": 5, "vida_max": 40, "regen": 0.5, "cor": Color(0.52, 0.24, 0.80), "cor2": Color(0.30, 0.12, 0.48)},
	# ===== LARANJA (lendário): só cai na Ilha Gélida (ilha 3). Atributos = roxo x 1,43 (base x 5) =====
	# ----- set solar (guerreiro) -----
	"elmo_solar": {"nome": "Elmo solar", "tipo": "elmo", "slot": "elmo", "estilo": "cinzas", "defesa": 14, "vida_max": 86, "regen": 1.1, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	"armadura_solar": {"nome": "Armadura solar", "tipo": "armadura", "slot": "armadura", "estilo": "cinzas", "defesa": 29, "vida_max": 180, "regen": 2.1, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	"calca_solar": {"nome": "Calça solar", "tipo": "calca", "slot": "calca", "estilo": "cinzas", "defesa": 14, "vida_max": 86, "regen": 1.1, "cor": Color(0.85, 0.42, 0.08), "cor2": Color(1.0, 0.55, 0.12)},
	"botas_solares": {"nome": "Botas solares", "tipo": "botas", "slot": "botas", "estilo": "cinzas", "defesa": 9, "vida_max": 50, "vel": 0.06, "cor": Color(0.85, 0.42, 0.08), "cor2": Color(1.0, 0.55, 0.12)},
	"escudo_solar": {"nome": "Escudo solar", "tipo": "escudo", "slot": "escudo", "estilo": "cinzas", "defesa": 24, "vida_max": 115, "regen": 1.4, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	"capa_solar": {"nome": "Capa solar", "tipo": "capa", "slot": "capa", "estilo": "cinzas", "defesa": 7, "vida_max": 57, "regen": 0.7, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	"espada_solar": {"nome": "Espada solar", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 34.0, "dano": 51, "vida_max": 43, "brilho": true, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	"machado_solar": {"nome": "Machado solar", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.4, "dano": 54, "vida_max": 43, "brilho": true, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	"martelo_solar": {"nome": "Martelo solar", "tipo": "arma", "slot": "arma", "classe": "clava", "estilo": "martelo", "dano": 53, "vida_max": 57, "brilho": true, "cor": Color(1.0, 0.55, 0.12), "cor2": Color(0.62, 0.28, 0.04)},
	# ----- set da fênix (arqueiro) -----
	"elmo_fenix": {"nome": "Capuz da fênix", "tipo": "elmo", "slot": "elmo", "estilo": "cacador", "defesa": 7, "vida_max": 43, "regen": 0.6, "mana": 29, "regen_mana": 0.43, "vel": 0.04, "cor": Color(1.0, 0.64, 0.22), "cor2": Color(0.7, 0.3, 0.06)},
	"armadura_fenix": {"nome": "Gibão da fênix", "tipo": "armadura", "slot": "armadura", "estilo": "cacador", "defesa": 16, "vida_max": 79, "regen": 0.7, "mana": 50, "regen_mana": 0.64, "vel": 0.06, "cor": Color(1.0, 0.64, 0.22), "cor2": Color(0.7, 0.3, 0.06)},
	"calca_fenix": {"nome": "Calça da fênix", "tipo": "calca", "slot": "calca", "estilo": "escamas", "defesa": 7, "vida_max": 36, "mana": 21, "cor": Color(0.88, 0.5, 0.14), "cor2": Color(1.0, 0.64, 0.22)},
	"botas_fenix": {"nome": "Botas da fênix", "tipo": "botas", "slot": "botas", "estilo": "escamas", "defesa": 4, "vida_max": 21, "vel": 0.12, "cor": Color(0.88, 0.5, 0.14), "cor2": Color(1.0, 0.64, 0.22)},
	"capa_fenix": {"nome": "Capa da fênix", "tipo": "capa", "slot": "capa", "estilo": "cacador", "defesa": 3, "vida_max": 29, "mana": 29, "vel": 0.06, "cor": Color(1.0, 0.64, 0.22), "cor2": Color(0.7, 0.3, 0.06)},
	"arco_fenix": {"nome": "Arco da fênix", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.25, "alcance": 700.0, "dano": 43, "vel": 0.05, "brilho": true, "cor": Color(1.0, 0.64, 0.22), "cor2": Color(0.7, 0.3, 0.06)},
	# ----- set astral (mago) -----
	"chapeu_astral": {"nome": "Chapéu astral", "tipo": "elmo", "slot": "elmo", "estilo": "mago", "defesa": 0, "magia": 17, "mana": 86, "regen_mana": 1.1, "cor": Color(0.98, 0.5, 0.15), "cor2": Color(1.0, 0.86, 0.5)},
	"manto_astral": {"nome": "Manto astral", "tipo": "armadura", "slot": "armadura", "estilo": "mago", "defesa": 1, "magia": 26, "mana": 157, "regen_mana": 2.0, "cor": Color(0.98, 0.5, 0.15), "cor2": Color(1.0, 0.86, 0.5)},
	"calca_astral": {"nome": "Calça astral", "tipo": "calca", "slot": "calca", "estilo": "mago", "magia": 9, "mana": 43, "regen_mana": 0.57, "cor": Color(0.82, 0.4, 0.1), "cor2": Color(0.98, 0.5, 0.15)},
	"botas_astrais": {"nome": "Botas astrais", "tipo": "botas", "slot": "botas", "estilo": "mago", "mana": 43, "regen_mana": 0.7, "vel": 0.06, "cor": Color(0.82, 0.4, 0.1), "cor2": Color(0.98, 0.5, 0.15)},
	"capa_astral": {"nome": "Capa astral", "tipo": "capa", "slot": "capa", "estilo": "mago", "magia": 11, "mana": 43, "regen_mana": 0.7, "cor": Color(0.98, 0.5, 0.15), "cor2": Color(1.0, 0.86, 0.5)},
	"cajado_astral": {"nome": "Cajado astral", "tipo": "arma", "slot": "arma", "classe": "cajado", "estilo": "runico", "dano": 14, "magia": 57, "regen_mana": 1.7, "brilho": true, "cor": Color(0.98, 0.5, 0.15), "cor2": Color(1.0, 0.86, 0.5)},
	# ----- sets DOURADOS (só o boss diário Rei Dourado): atributos = laranja x 1,4 -----
	"coroa_dourada": {"nome": "Coroa do Rei Dourado", "tipo": "elmo", "slot": "elmo", "estilo": "real", "defesa": 20, "vida_max": 120, "regen": 1.54, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "critico": 0.02},
	"armadura_real": {"nome": "Armadura do Rei Dourado", "tipo": "armadura", "slot": "armadura", "estilo": "real", "defesa": 41, "vida_max": 252, "regen": 2.94, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "roubo_vida": 0.02},
	"calca_real": {"nome": "Calça do Rei Dourado", "tipo": "calca", "slot": "calca", "estilo": "real", "defesa": 20, "vida_max": 120, "regen": 1.54, "cor": Color(0.74, 0.55, 0.1), "cor2": Color(1.0, 0.84, 0.22), "roubo_folego": 0.01},
	"botas_reais": {"nome": "Botas do Rei Dourado", "tipo": "botas", "slot": "botas", "estilo": "real", "defesa": 13, "vida_max": 70, "vel": 0.08, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "esquiva": 0.02},
	"escudo_real": {"nome": "Escudo do Sol Real", "tipo": "escudo", "slot": "escudo", "estilo": "real", "defesa": 34, "vida_max": 161, "regen": 1.96, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "esquiva": 0.02},
	"capa_real": {"nome": "Manto do Rei Dourado", "tipo": "capa", "slot": "capa", "estilo": "real", "defesa": 10, "vida_max": 80, "regen": 0.98, "cor": Color(0.95, 0.93, 0.86), "cor2": Color(1.0, 0.84, 0.22), "roubo_vida": 0.01},
	"espada_real": {"nome": "Espada do Rei Dourado", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 38.0, "brilho": true, "vida_max": 60, "dano": 71, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(1.0, 0.97, 0.72), "critico": 0.04, "roubo_vida": 0.01},
	"machado_real": {"nome": "Machado do Rei Dourado", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.5, "brilho": true, "vida_max": 60, "dano": 76, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(1.0, 0.97, 0.72), "critico": 0.04, "roubo_vida": 0.01},
	"martelo_real": {"nome": "Martelo do Rei Dourado", "tipo": "arma", "slot": "arma", "classe": "clava", "brilho": true, "estilo": "martelo", "vida_max": 80, "dano": 74, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(1.0, 0.97, 0.72), "critico": 0.04, "roubo_vida": 0.01},
	"capuz_falcao": {"nome": "Capuz do Falcão Dourado", "tipo": "elmo", "slot": "elmo", "estilo": "falcao", "defesa": 10, "vida_max": 60, "regen": 0.84, "mana": 41, "regen_mana": 0.60, "vel": 0.06, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "critico": 0.03},
	"gibao_falcao": {"nome": "Gibão do Falcão Dourado", "tipo": "armadura", "slot": "armadura", "estilo": "falcao", "defesa": 22, "vida_max": 111, "regen": 0.98, "mana": 70, "regen_mana": 0.90, "vel": 0.08, "cor": Color(0.95, 0.93, 0.86), "cor2": Color(1.0, 0.84, 0.22), "esquiva": 0.03},
	"calca_falcao": {"nome": "Calça do Falcão Dourado", "tipo": "calca", "slot": "calca", "estilo": "falcao", "defesa": 10, "vida_max": 50, "mana": 29, "cor": Color(0.74, 0.55, 0.1), "cor2": Color(1.0, 0.84, 0.22), "roubo_folego": 0.01},
	"botas_falcao": {"nome": "Botas do Falcão Dourado", "tipo": "botas", "slot": "botas", "estilo": "falcao", "defesa": 6, "vida_max": 29, "vel": 0.16, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "esquiva": 0.03},
	"capa_falcao": {"nome": "Asas do Falcão Dourado", "tipo": "capa", "slot": "capa", "estilo": "falcao", "defesa": 4, "vida_max": 41, "mana": 41, "vel": 0.08, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "critico": 0.02},
	"arco_falcao": {"nome": "Arco do Falcão Dourado", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.3, "alcance": 720.0, "brilho": true, "estilo": "falcao", "vel": 0.07, "dano": 60, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(1.0, 0.97, 0.72), "critico": 0.05, "roubo_vida": 0.01},
	"aureola_sol": {"nome": "Auréola do Sol Eterno", "tipo": "elmo", "slot": "elmo", "estilo": "sol", "defesa": 0, "mana": 120, "regen_mana": 1.54, "magia": 24, "cor": Color(0.95, 0.93, 0.86), "cor2": Color(1.0, 0.84, 0.22), "roubo_mana": 0.015},
	"manto_sol": {"nome": "Manto do Sol Eterno", "tipo": "armadura", "slot": "armadura", "estilo": "sol", "defesa": 1, "mana": 220, "regen_mana": 2.80, "magia": 36, "cor": Color(0.95, 0.93, 0.86), "cor2": Color(1.0, 0.84, 0.22), "roubo_vida": 0.01},
	"calca_sol": {"nome": "Calça do Sol Eterno", "tipo": "calca", "slot": "calca", "estilo": "sol", "mana": 60, "regen_mana": 0.80, "magia": 13, "cor": Color(0.74, 0.55, 0.1), "cor2": Color(1.0, 0.84, 0.22), "roubo_mana": 0.01, "roubo_folego": 0.01},
	"botas_sol": {"nome": "Botas do Sol Eterno", "tipo": "botas", "slot": "botas", "estilo": "sol", "mana": 60, "regen_mana": 0.98, "vel": 0.08, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "esquiva": 0.02},
	"capa_sol": {"nome": "Capa do Sol Eterno", "tipo": "capa", "slot": "capa", "estilo": "sol", "mana": 60, "regen_mana": 0.98, "magia": 15, "cor": Color(0.95, 0.93, 0.86), "cor2": Color(1.0, 0.84, 0.22), "critico": 0.02},
	"cajado_sol": {"nome": "Cajado do Sol Eterno", "tipo": "arma", "slot": "arma", "classe": "cajado", "brilho": true, "estilo": "sol", "regen_mana": 2.38, "dano": 20, "magia": 80, "cor": Color(1.0, 0.84, 0.22), "cor2": Color(0.74, 0.55, 0.1), "critico": 0.03, "roubo_mana": 0.02},
	# ----- sets MÍTICOS carmesim (12/12; só fragmentos do Demônio das Cinzas, boss 500): dourado x 1,4, especiais x 1,5 -----
	"elmo_infernal": {"nome": "Elmo Infernal", "tipo": "elmo", "slot": "elmo", "estilo": "real", "defesa": 28, "vida_max": 168, "regen": 2.16, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "critico": 0.030},
	"armadura_infernal": {"nome": "Armadura Infernal", "tipo": "armadura", "slot": "armadura", "estilo": "real", "defesa": 57, "vida_max": 353, "regen": 4.12, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_vida": 0.030},
	"calca_infernal": {"nome": "Calça Infernal", "tipo": "calca", "slot": "calca", "estilo": "real", "defesa": 28, "vida_max": 168, "regen": 2.16, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_folego": 0.015},
	"botas_infernais": {"nome": "Botas Infernais", "tipo": "botas", "slot": "botas", "estilo": "real", "defesa": 18, "vida_max": 98, "vel": 0.10, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "esquiva": 0.030},
	"escudo_infernal": {"nome": "Escudo Infernal", "tipo": "escudo", "slot": "escudo", "estilo": "real", "defesa": 48, "vida_max": 225, "regen": 2.74, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "esquiva": 0.030},
	"capa_infernal": {"nome": "Manto Infernal", "tipo": "capa", "slot": "capa", "estilo": "real", "defesa": 14, "vida_max": 112, "regen": 1.37, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_vida": 0.015},
	"espada_infernal": {"nome": "Espada Infernal", "tipo": "arma", "slot": "arma", "classe": "espada", "lamina": 38.0, "brilho": true, "vida_max": 84, "dano": 99, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(1.0, 0.55, 0.45), "critico": 0.060, "roubo_vida": 0.015},
	"machado_infernal": {"nome": "Machado Infernal", "tipo": "arma", "slot": "arma", "classe": "machado", "tam": 1.5, "brilho": true, "vida_max": 84, "dano": 106, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(1.0, 0.55, 0.45), "critico": 0.060, "roubo_vida": 0.015},
	"martelo_infernal": {"nome": "Martelo Infernal", "tipo": "arma", "slot": "arma", "classe": "clava", "brilho": true, "estilo": "martelo", "vida_max": 112, "dano": 104, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(1.0, 0.55, 0.45), "critico": 0.060, "roubo_vida": 0.015},
	"capuz_corvo": {"nome": "Capuz do Corvo Carmesim", "tipo": "elmo", "slot": "elmo", "estilo": "falcao", "defesa": 14, "vida_max": 84, "regen": 1.18, "mana": 57, "regen_mana": 0.84, "vel": 0.07, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "critico": 0.045},
	"gibao_corvo": {"nome": "Gibão do Corvo Carmesim", "tipo": "armadura", "slot": "armadura", "estilo": "falcao", "defesa": 31, "vida_max": 155, "regen": 1.37, "mana": 98, "regen_mana": 1.26, "vel": 0.10, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "esquiva": 0.045},
	"calca_corvo": {"nome": "Calça do Corvo Carmesim", "tipo": "calca", "slot": "calca", "estilo": "falcao", "defesa": 14, "vida_max": 70, "mana": 41, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_folego": 0.015},
	"botas_corvo": {"nome": "Botas do Corvo Carmesim", "tipo": "botas", "slot": "botas", "estilo": "falcao", "defesa": 8, "vida_max": 41, "vel": 0.20, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "esquiva": 0.045},
	"capa_corvo": {"nome": "Asas do Corvo Carmesim", "tipo": "capa", "slot": "capa", "estilo": "falcao", "defesa": 6, "vida_max": 57, "mana": 57, "vel": 0.10, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "critico": 0.030},
	"arco_corvo": {"nome": "Arco do Corvo Carmesim", "tipo": "arma", "slot": "arma", "classe": "arco", "tam": 1.3, "alcance": 720.0, "brilho": true, "estilo": "falcao", "vel": 0.09, "dano": 84, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(1.0, 0.55, 0.45), "critico": 0.075, "roubo_vida": 0.015},
	"coroa_abismo": {"nome": "Coroa do Abismo", "tipo": "elmo", "slot": "elmo", "estilo": "sol", "defesa": 0, "mana": 168, "regen_mana": 2.16, "magia": 34, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_mana": 0.022},
	"manto_abismo": {"nome": "Manto do Abismo", "tipo": "armadura", "slot": "armadura", "estilo": "sol", "defesa": 1, "mana": 308, "regen_mana": 3.92, "magia": 50, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_vida": 0.015},
	"calca_abismo": {"nome": "Calça do Abismo", "tipo": "calca", "slot": "calca", "estilo": "sol", "mana": 84, "regen_mana": 1.12, "magia": 18, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "roubo_mana": 0.015, "roubo_folego": 0.015},
	"botas_abismo": {"nome": "Botas do Abismo", "tipo": "botas", "slot": "botas", "estilo": "sol", "mana": 84, "regen_mana": 1.37, "vel": 0.10, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "esquiva": 0.030},
	"capa_abismo": {"nome": "Capa do Abismo", "tipo": "capa", "slot": "capa", "estilo": "sol", "mana": 84, "regen_mana": 1.37, "magia": 21, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(0.22, 0.04, 0.07), "critico": 0.030},
	"cajado_abismo": {"nome": "Cajado do Abismo", "tipo": "arma", "slot": "arma", "classe": "cajado", "brilho": true, "estilo": "sol", "regen_mana": 3.33, "dano": 28, "magia": 112, "cor": Color(0.86, 0.12, 0.2), "cor2": Color(1.0, 0.55, 0.45), "critico": 0.045, "roubo_mana": 0.030},
	"chapeu_aprendiz": {"nome": "Chapéu de aprendiz", "tipo": "elmo", "slot": "elmo", "estilo": "mago", "defesa": 0, "magia": 4, "mana": 18, "regen_mana": 0.25, "cor": Color(0.95, 0.95, 1.00), "cor2": Color(0.68, 0.70, 0.82)},
	"manto_aprendiz": {"nome": "Túnica de aprendiz", "tipo": "armadura", "slot": "armadura", "estilo": "mago", "defesa": 0, "magia": 5, "mana": 33, "regen_mana": 0.4, "cor": Color(0.95, 0.95, 1.00), "cor2": Color(0.68, 0.70, 0.82)},
	"calca_aprendiz": {"nome": "Calça de aprendiz", "tipo": "calca", "slot": "calca", "estilo": "mago", "magia": 2, "mana": 9, "regen_mana": 0.1, "cor": Color(0.74, 0.74, 0.78), "cor2": Color(0.95, 0.95, 1.00)},
	"botas_aprendiz": {"nome": "Sandálias de aprendiz", "tipo": "botas", "slot": "botas", "estilo": "mago", "mana": 9, "regen_mana": 0.15, "vel": 0.01, "cor": Color(0.74, 0.74, 0.78), "cor2": Color(0.95, 0.95, 1.00)},
	"capa_aprendiz": {"nome": "Capa de aprendiz", "tipo": "capa", "slot": "capa", "estilo": "mago", "magia": 2, "mana": 9, "regen_mana": 0.15, "cor": Color(0.95, 0.95, 1.00), "cor2": Color(0.68, 0.70, 0.82)},

	# ----- consumíveis e materiais -----
	"carne": {"nome": "Carne", "tipo": "comida", "fome": 30, "sede": 0, "cor": Color(0.75, 0.3, 0.3)},
	"frutas": {"nome": "Frutas silvestres", "tipo": "comida", "fome": 12, "sede": 8, "cor": Color(0.7, 0.2, 0.5)},
	"pocao_vida": {"nome": "Poção de vida", "tipo": "pocao", "vida": 70, "cor": Color(0.9, 0.2, 0.2)},
	"pocao_mana": {"nome": "Poção de mana", "tipo": "pocao", "mana": 50, "cor": Color(0.3, 0.4, 0.95)},
	"moedas": {"nome": "Moedas de prata", "tipo": "valor", "preco": 1, "cor": Color(0.85, 0.85, 0.9)},
	"osso": {"nome": "Osso", "tipo": "material", "preco": 3, "cor": Color(0.9, 0.88, 0.8)},
	"cinza_guardiao": {"nome": "Cinza do Guardião", "tipo": "material", "preco": 250, "cor": Color(1.0, 0.6, 0.3)},
	"madeira": {"nome": "Madeira", "tipo": "material", "preco": 2, "cor": Color(0.6, 0.42, 0.24)},
	"pedra": {"nome": "Pedra", "tipo": "material", "preco": 1, "cor": Color(0.55, 0.55, 0.58)},
	"pele_urso": {"nome": "Pele de urso", "tipo": "material", "preco": 30, "cor": Color(0.4, 0.28, 0.18)},
	"escama": {"nome": "Escama", "tipo": "material", "preco": 18, "cor": Color(0.4, 0.75, 0.75)},
	# ----- forja (não entram no "vender tudo") -----
	"minerio_ferro": {"nome": "Minério de ferro", "tipo": "forja", "preco": 2, "cor": Color(0.55, 0.5, 0.48)},
	"fragmento_dourado": {"nome": "Fragmento dourado", "tipo": "forja", "preco": 500, "cor": Color(1.0, 0.84, 0.22)},
	"fragmento_carmesim": {"nome": "Fragmento carmesim", "tipo": "forja", "preco": 2000, "cor": Color(0.9, 0.12, 0.22)},
	"moeda_forja": {"nome": "Moeda de forja", "tipo": "forja", "preco": 5, "cor": Color(0.85, 0.5, 0.25)},
	# ----- pesca -----
	"vara_pesca": {"nome": "Vara de pesca", "tipo": "ferramenta", "preco": 30, "cor": Color(0.6, 0.45, 0.25)},
	"peixe": {"nome": "Peixe", "tipo": "comida", "fome": 18, "sede": 4, "preco": 4, "cor": Color(0.55, 0.65, 0.75)},
	"truta": {"nome": "Truta", "tipo": "comida", "fome": 26, "sede": 4, "preco": 8, "cor": Color(0.7, 0.55, 0.5)},
	"salmao": {"nome": "Salmão", "tipo": "comida", "fome": 36, "sede": 5, "preco": 14, "cor": Color(0.9, 0.5, 0.4)},
	"peixe_dourado": {"nome": "Peixe dourado", "tipo": "valor", "preco": 150, "cor": Color(1.0, 0.8, 0.25)},
	"perola": {"nome": "Pérola", "tipo": "valor", "preco": 300, "cor": Color(0.95, 0.93, 0.98)},
}

# loot: [id, chance, mínimo, máximo]
const INIMIGOS := {
	"lobo": {
		"nome": "Lobo", "vida": 32, "dano": 8, "vel": 150.0, "raio": 13.0,
		"xp": 18, "aggro": 270.0, "alcance": 26.0, "preparo": 0.38, "recarga": 1.1,
		"cor": Color(0.55, 0.55, 0.58),
		"loot": [["carne", 0.7, 1, 2], ["osso", 0.3, 1, 1], ["capuz_couro", 0.05, 1, 1], ["botas_couro", 0.05, 1, 1],
			["arco_curto", 0.04, 1, 1], ["botas_aprendiz", 0.04, 1, 1]],
	},
	"esqueleto": {
		"nome": "Esqueleto", "vida": 58, "dano": 13, "vel": 95.0, "raio": 14.0,
		"xp": 40, "aggro": 240.0, "alcance": 32.0, "preparo": 0.5, "recarga": 1.3,
		"cor": Color(0.88, 0.86, 0.78),
		"loot": [["moedas", 0.8, 2, 9], ["osso", 0.6, 1, 2], ["pocao_vida", 0.15, 1, 1], ["espada_ferro", 0.05, 1, 1],
			["escudo_madeira", 0.08, 1, 1], ["armadura_couro", 0.06, 1, 1], ["calca_couro", 0.06, 1, 1], ["machado_lenhador", 0.05, 1, 1],
			["cajado_aprendiz", 0.05, 1, 1], ["clava_madeira", 0.06, 1, 1], ["elmo_ferro", 0.03, 1, 1], ["capa_viajante", 0.05, 1, 1],
			["chapeu_aprendiz", 0.04, 1, 1], ["calca_aprendiz", 0.04, 1, 1]],
	},
	"espectro": {
		"nome": "Espectro", "vida": 85, "dano": 19, "vel": 125.0, "raio": 15.0,
		"xp": 75, "aggro": 300.0, "alcance": 34.0, "preparo": 0.45, "recarga": 1.2,
		"cor": Color(0.55, 0.7, 0.9),
		"loot": [["pocao_mana", 0.3, 1, 1], ["moedas", 0.7, 5, 15], ["chapeu_mago", 0.05, 1, 1], ["manto_mago", 0.04, 1, 1],
			["calca_mago", 0.05, 1, 1], ["botas_mago", 0.05, 1, 1], ["capa_mago", 0.05, 1, 1], ["cajado_runico", 0.04, 1, 1],
			["arco_espectral", 0.02, 1, 1], ["manto_aprendiz", 0.05, 1, 1], ["capa_aprendiz", 0.05, 1, 1]],
	},
	"troll": {
		"nome": "Troll", "vida": 150, "dano": 28, "vel": 70.0, "raio": 23.0,
		"xp": 110, "aggro": 230.0, "alcance": 40.0, "preparo": 0.8, "recarga": 1.8,
		"cor": Color(0.42, 0.5, 0.36),
		"loot": [["carne", 0.8, 1, 3], ["moedas", 0.6, 5, 20], ["machado_troll", 0.08, 1, 1], ["maca_ferro", 0.06, 1, 1],
			["armadura_ferro", 0.04, 1, 1], ["calca_ferro", 0.05, 1, 1], ["botas_ferro", 0.05, 1, 1], ["capa_ferro", 0.05, 1, 1],
			["escudo_ferro", 0.06, 1, 1], ["arco_longo", 0.05, 1, 1], ["capuz_cacador", 0.05, 1, 1], ["gibao_cacador", 0.04, 1, 1],
			["calca_cacador", 0.05, 1, 1], ["botas_cacador", 0.05, 1, 1], ["capa_cacador", 0.04, 1, 1]],
	},
	# ----- Terras Sombrias -----
	"lobo_sombrio": {
		"nome": "Lobo das sombras", "vida": 150, "dano": 30, "vel": 175.0, "raio": 15.0,
		"xp": 170, "aggro": 330.0, "alcance": 28.0, "preparo": 0.33, "recarga": 0.9,
		"cor": Color(0.2, 0.17, 0.26),
		"loot": [["carne", 0.7, 1, 2], ["osso", 0.4, 1, 2], ["botas_sombrias", 0.03, 1, 1], ["capuz_sombrio", 0.02, 1, 1]],
	},
	"cavaleiro_negro": {
		"nome": "Cavaleiro negro", "vida": 340, "dano": 46, "vel": 92.0, "raio": 17.0,
		"xp": 420, "aggro": 300.0, "alcance": 38.0, "preparo": 0.6, "recarga": 1.3, "humanoide": true,
		"cor": C_SOMBRA,
		"equip": {"arma": "espada_sombria", "escudo": "escudo_sombrio", "elmo": "capuz_sombrio", "armadura": "armadura_sombria", "calca": "calca_sombria", "botas": "botas_sombrias", "capa": "capa_sombria"},
		"loot": [["moedas", 0.9, 20, 60], ["pocao_vida", 0.4, 1, 2], ["espada_sombria", 0.04, 1, 1], ["escudo_sombrio", 0.04, 1, 1],
			["armadura_sombria", 0.03, 1, 1], ["calca_sombria", 0.04, 1, 1], ["capuz_sombrio", 0.04, 1, 1], ["capa_sombria", 0.03, 1, 1],
			["martelo_guerra", 0.04, 1, 1]],
	},
	"necromante": {
		"nome": "Necromante", "vida": 210, "dano": 38, "vel": 85.0, "raio": 15.0,
		"xp": 330, "aggro": 420.0, "alcance": 360.0, "preparo": 0.75, "recarga": 1.8, "humanoide": true,
		"distancia": true, "cor": C_NECRO,
		"equip": {"arma": "cajado_necromante", "elmo": "capuz_necromante", "armadura": "manto_necromante", "botas": "botas_mago"},
		"loot": [["pocao_mana", 0.6, 1, 2], ["moedas", 0.8, 15, 40], ["capuz_druida", 0.05, 1, 1], ["manto_druida", 0.04, 1, 1],
			["calca_druida", 0.05, 1, 1], ["cajado_druida", 0.03, 1, 1], ["arco_sombrio", 0.02, 1, 1]],
	},
	"golem": {
		"nome": "Golem de cinzas", "vida": 700, "dano": 62, "vel": 60.0, "raio": 30.0,
		"xp": 800, "aggro": 260.0, "alcance": 46.0, "preparo": 1.0, "recarga": 2.0,
		"pancada": 0.5, "raio_pancada": 140.0, "cor": Color(0.3, 0.27, 0.27),
		"loot": [["cinza_guardiao", 0.5, 1, 1], ["moedas", 1.0, 30, 80], ["pocao_vida", 0.6, 1, 3],
			["armadura_sombria", 0.06, 1, 1], ["botas_sombrias", 0.06, 1, 1], ["escudo_sombrio", 0.05, 1, 1]],
	},
	# ----- Leste: Bosque Antigo e Costa -----
	"javali": {
		"nome": "Javali", "vida": 75, "dano": 14, "vel": 140.0, "raio": 15.0,
		"xp": 45, "aggro": 220.0, "alcance": 90.0, "preparo": 0.5, "recarga": 1.6, "investida": 430.0,
		"cor": Color(0.38, 0.28, 0.22),
		"loot": [["carne", 0.9, 1, 3], ["osso", 0.3, 1, 1], ["botas_barbaro", 0.03, 1, 1]],
	},
	"urso": {
		"nome": "Urso", "vida": 270, "dano": 32, "vel": 110.0, "raio": 22.0,
		"xp": 170, "aggro": 220.0, "alcance": 34.0, "preparo": 0.6, "recarga": 1.4,
		"cor": Color(0.32, 0.22, 0.15),
		"loot": [["carne", 1.0, 2, 4], ["pele_urso", 0.5, 1, 1], ["capa_barbaro", 0.05, 1, 1], ["armadura_barbaro", 0.04, 1, 1],
			["elmo_barbaro", 0.04, 1, 1], ["calca_barbaro", 0.05, 1, 1], ["escudo_barbaro", 0.04, 1, 1]],
	},
	"bandido": {
		"nome": "Bandido", "vida": 160, "dano": 22, "vel": 105.0, "raio": 14.0,
		"xp": 120, "aggro": 260.0, "alcance": 32.0, "preparo": 0.5, "recarga": 1.1, "humanoide": true,
		"cor": Color(0.5, 0.35, 0.22),
		"equip": {"arma": "machado_lenhador", "elmo": "capuz_couro", "armadura": "armadura_couro", "calca": "calca_couro", "botas": "botas_couro", "capa": "capa_viajante"},
		"loot": [["moedas", 1.0, 10, 40], ["pocao_vida", 0.25, 1, 1], ["vara_pesca", 0.05, 1, 1], ["machado_lenhador", 0.06, 1, 1],
			["armadura_couro", 0.06, 1, 1], ["machado_barbaro", 0.02, 1, 1], ["maca_ferro", 0.04, 1, 1], ["escudo_barbaro", 0.03, 1, 1]],
	},
	"bandido_arqueiro": {
		"nome": "Bandido arqueiro", "vida": 120, "dano": 20, "vel": 100.0, "raio": 14.0,
		"xp": 140, "aggro": 340.0, "alcance": 330.0, "preparo": 0.7, "recarga": 1.6, "humanoide": true,
		"distancia": true, "projetil": "flecha", "cor": Color(0.27, 0.42, 0.27),
		"equip": {"arma": "arco_curto", "elmo": "capuz_cacador", "armadura": "gibao_cacador", "calca": "calca_cacador", "botas": "botas_cacador"},
		"loot": [["moedas", 1.0, 10, 40], ["arco_longo", 0.05, 1, 1], ["capuz_cacador", 0.05, 1, 1], ["gibao_cacador", 0.04, 1, 1],
			["arco_elfico", 0.02, 1, 1]],
	},
	"homem_peixe": {
		"nome": "Homem-peixe", "vida": 300, "dano": 30, "vel": 115.0, "raio": 16.0,
		"xp": 260, "aggro": 260.0, "alcance": 44.0, "preparo": 0.5, "recarga": 1.2,
		"cor": Color(0.25, 0.5, 0.5),
		"loot": [["peixe", 0.8, 1, 3], ["escama", 0.6, 1, 2], ["perola", 0.02, 1, 1], ["elmo_escamas", 0.04, 1, 1],
			["armadura_escamas", 0.03, 1, 1], ["calca_escamas", 0.04, 1, 1], ["botas_escamas", 0.04, 1, 1], ["capa_escamas", 0.04, 1, 1],
			["arco_elfico", 0.02, 1, 1]],
	},
	"ent": {
		"nome": "Ent ancião", "vida": 900, "dano": 48, "vel": 55.0, "raio": 30.0,
		"xp": 650, "aggro": 230.0, "alcance": 46.0, "preparo": 0.9, "recarga": 2.0, "pancada": 0.45, "raio_pancada": 130.0,
		"cor": Color(0.35, 0.26, 0.17),
		"loot": [["madeira", 1.0, 6, 12], ["capuz_druida", 0.05, 1, 1], ["manto_druida", 0.04, 1, 1], ["calca_druida", 0.05, 1, 1],
			["botas_druida", 0.05, 1, 1], ["capa_druida", 0.05, 1, 1], ["cajado_druida", 0.03, 1, 1]],
	},
	# ----- monstros de XP boa (700 a 900), Terras Sombrias -----
	"aranha": {
		"nome": "Aranha das cinzas", "vida": 520, "dano": 48, "vel": 165.0, "raio": 20.0,
		"xp": 720, "aggro": 300.0, "alcance": 30.0, "preparo": 0.4, "recarga": 1.0,
		"cor": Color(0.3, 0.2, 0.16),
		"loot": [["osso", 0.6, 1, 3], ["moedas", 0.9, 20, 50], ["pocao_vida", 0.4, 1, 2],
			["botas_cacador", 0.05, 1, 1], ["arco_longo", 0.05, 1, 1], ["capa_cacador", 0.05, 1, 1]],
	},
	"minotauro": {
		"nome": "Minotauro negro", "vida": 680, "dano": 66, "vel": 105.0, "raio": 22.0,
		"xp": 850, "aggro": 330.0, "alcance": 130.0, "preparo": 0.8, "recarga": 2.2, "investida": 640.0,
		"cor": Color(0.25, 0.18, 0.15),
		"loot": [["carne", 0.9, 2, 4], ["moedas", 0.9, 25, 60], ["maca_ferro", 0.08, 1, 1], ["martelo_guerra", 0.06, 1, 1],
			["martelo_sombrio", 0.02, 1, 1], ["escudo_ferro", 0.06, 1, 1], ["armadura_ferro", 0.05, 1, 1]],
	},
	"bruxa": {
		"nome": "Bruxa do pântano", "vida": 420, "dano": 34, "vel": 90.0, "raio": 15.0,
		"xp": 760, "aggro": 430.0, "alcance": 360.0, "preparo": 0.85, "recarga": 2.0, "humanoide": true,
		"distancia": true, "rajada": 3, "cor": Color(0.22, 0.1, 0.28),
		"equip": {"arma": "cajado_bruxa", "elmo": "chapeu_bruxa", "armadura": "manto_bruxa", "botas": "botas_mago", "capa": "capa_mago"},
		"loot": [["pocao_mana", 0.7, 1, 2], ["frutas", 0.6, 2, 4], ["moedas", 0.8, 20, 50], ["chapeu_mago", 0.05, 1, 1],
			["manto_mago", 0.05, 1, 1], ["cajado_runico", 0.05, 1, 1], ["capa_mago", 0.05, 1, 1]],
	},
	"ceifador": {
		"nome": "Ceifador", "vida": 620, "dano": 58, "vel": 130.0, "raio": 19.0,
		"xp": 900, "aggro": 340.0, "alcance": 44.0, "preparo": 0.55, "recarga": 1.3,
		"cor": Color(0.3, 0.12, 0.16),
		"loot": [["pocao_mana", 0.4, 1, 2], ["moedas", 0.9, 25, 70], ["capa_sombria", 0.05, 1, 1],
			["espada_sombria", 0.03, 1, 1], ["arco_sombrio", 0.03, 1, 1], ["capuz_sombrio", 0.04, 1, 1]],
	},
	"gargula": {
		"nome": "Gárgula", "vida": 750, "dano": 55, "vel": 115.0, "raio": 22.0,
		"xp": 800, "aggro": 280.0, "alcance": 40.0, "preparo": 0.7, "recarga": 1.6,
		"pancada": 0.35, "raio_pancada": 120.0, "cor": Color(0.4, 0.4, 0.43),
		"loot": [["moedas", 1.0, 25, 60], ["cinza_guardiao", 0.3, 1, 1], ["martelo_sombrio", 0.04, 1, 1],
			["escudo_sombrio", 0.04, 1, 1], ["calca_sombria", 0.04, 1, 1]],
	},
	# ----- Ilha Esquecida, andar 0: corpo a corpo, em hordas no norte (1800 a 3200 XP) -----
	"lagarto_guerreiro": {
		"nome": "Lagarto guerreiro", "vida": 1300, "dano": 75, "vel": 120.0, "raio": 16.0,
		"xp": 1800, "aggro": 300.0, "alcance": 34.0, "preparo": 0.5, "recarga": 1.2,
		"cor": Color(0.3, 0.45, 0.25),
		"loot": [["moedas", 1.0, 40, 120], ["pocao_vida", 0.4, 1, 2], ["escama", 0.5, 1, 3], ["botas_draconicas", 0.02, 1, 1],
			["calca_vento", 0.02, 1, 1], ["machado_troll", 0.08, 1, 1], ["armadura_escamas", 0.05, 1, 1], ["escudo_sombrio", 0.03, 1, 1]],
	},
	"serpente": {
		"nome": "Serpente de fogo", "vida": 1500, "dano": 85, "vel": 150.0, "raio": 18.0,
		"xp": 2200, "aggro": 300.0, "alcance": 110.0, "preparo": 0.45, "recarga": 1.4, "investida": 480.0,
		"cor": Color(0.6, 0.25, 0.12),
		"loot": [["moedas", 1.0, 50, 140], ["escama", 0.6, 2, 4], ["pocao_mana", 0.3, 1, 2], ["botas_vento", 0.02, 1, 1],
			["capa_vento", 0.02, 1, 1],
				["botas_escamas", 0.05, 1, 1], ["arco_elfico", 0.03, 1, 1]],
	},
	"draconato": {
		"nome": "Draconato", "vida": 1900, "dano": 95, "vel": 105.0, "raio": 17.0,
		"xp": 2700, "aggro": 300.0, "alcance": 38.0, "preparo": 0.55, "recarga": 1.2, "humanoide": true,
		"cor": C_DRAC,
		"equip": {"arma": "espada_draconica", "escudo": "escudo_draconico", "elmo": "elmo_draconico", "armadura": "armadura_draconica", "calca": "calca_draconica", "botas": "botas_draconicas"},
		"loot": [["moedas", 1.0, 60, 180], ["pocao_vida", 0.5, 1, 3], ["elmo_draconico", 0.02, 1, 1], ["calca_draconica", 0.02, 1, 1],
			["escudo_draconico", 0.015, 1, 1], ["espada_draconica", 0.012, 1, 1], ["machado_draconico", 0.012, 1, 1], ["capa_draconica", 0.02, 1, 1],
			["espada_sombria", 0.03, 1, 1], ["armadura_sombria", 0.025, 1, 1], ["elmo_barbaro", 0.06, 1, 1]],
	},
	"brutamontes": {
		"nome": "Brutamontes de lava", "vida": 2600, "dano": 120, "vel": 80.0, "raio": 28.0,
		"xp": 3200, "aggro": 260.0, "alcance": 46.0, "preparo": 0.9, "recarga": 1.8, "pancada": 0.4, "raio_pancada": 140.0,
		"cor": Color(0.35, 0.18, 0.12),
		"loot": [["moedas", 1.0, 80, 220], ["cinza_guardiao", 0.3, 1, 1], ["armadura_draconica", 0.025, 1, 1], ["martelo_draconico", 0.012, 1, 1],
			["botas_draconicas", 0.02, 1, 1], ["capa_draconica", 0.02, 1, 1], ["martelo_sombrio", 0.03, 1, 1], ["calca_sombria", 0.04, 1, 1],
			["armadura_barbaro", 0.05, 1, 1]],
	},
	# ----- Ilha Esquecida, andar de cima: atacam de longe (3400 a 5000 XP) -----
	"xama_lagarto": {
		"nome": "Xamã lagarto", "vida": 2200, "dano": 90, "vel": 90.0, "raio": 16.0,
		"xp": 3400, "aggro": 450.0, "alcance": 380.0, "preparo": 0.8, "recarga": 1.8, "distancia": true, "projetil": "fogo",
		"cor": Color(0.35, 0.5, 0.3),
		"loot": [["moedas", 1.0, 80, 200], ["pocao_mana", 0.6, 1, 3], ["chapeu_arcano", 0.02, 1, 1], ["calca_arcana", 0.02, 1, 1],
			["elmo_vento", 0.02, 1, 1],
				["manto_druida", 0.05, 1, 1], ["cajado_druida", 0.03, 1, 1]],
	},
	"vigia_arcano": {
		"nome": "Vigia arcano", "vida": 2600, "dano": 85, "vel": 70.0, "raio": 20.0,
		"xp": 3800, "aggro": 470.0, "alcance": 420.0, "preparo": 0.9, "recarga": 2.0, "distancia": true, "projetil": "orbe", "rajada": 2,
		"cor": Color(0.4, 0.35, 0.6),
		"loot": [["moedas", 1.0, 90, 240], ["pocao_mana", 0.7, 2, 3], ["botas_arcanas", 0.02, 1, 1], ["capa_arcana", 0.02, 1, 1],
			["cajado_arcano", 0.01, 1, 1], ["capa_mago", 0.05, 1, 1], ["capuz_druida", 0.03, 1, 1], ["calca_druida", 0.04, 1, 1]],
	},
	"dragao_jovem": {
		"nome": "Dragão jovem", "vida": 3600, "dano": 105, "vel": 85.0, "raio": 30.0,
		"xp": 4400, "aggro": 460.0, "alcance": 400.0, "preparo": 1.0, "recarga": 2.2, "distancia": true, "projetil": "fogo", "rajada": 3,
		"cor": Color(0.6, 0.18, 0.12),
		"loot": [["moedas", 1.0, 120, 300], ["pocao_vida", 0.6, 2, 3], ["escama", 1.0, 3, 6], ["armadura_vento", 0.02, 1, 1],
			["arco_vento", 0.012, 1, 1], ["armadura_draconica", 0.02, 1, 1], ["manto_arcano", 0.012, 1, 1],
				["capa_sombria", 0.04, 1, 1], ["arco_sombrio", 0.025, 1, 1], ["capa_escamas", 0.05, 1, 1]],
	},
	"lich": {
		"nome": "Lich", "vida": 4200, "dano": 95, "vel": 75.0, "raio": 18.0,
		"xp": 5000, "aggro": 480.0, "alcance": 420.0, "preparo": 1.1, "recarga": 2.4, "distancia": true, "projetil": "sombra", "rajada": 5,
		"cor": Color(0.3, 0.2, 0.45),
		"loot": [["moedas", 1.0, 150, 350], ["pocao_mana", 0.8, 2, 4], ["manto_arcano", 0.015, 1, 1], ["cajado_arcano", 0.012, 1, 1],
			["chapeu_arcano", 0.02, 1, 1], ["capa_arcana", 0.02, 1, 1], ["cajado_druida", 0.03, 1, 1], ["capa_druida", 0.04, 1, 1]],
	},
	# ----- Ilha Gélida (ilha 3). Lurar (corpo a corpo, em hordas na geleira): 5 a 10 mil XP.
	# Um por um (bosque de cristal e trono do inverno): 12 a 20 mil XP. Roxo e laranja. -----
	"lobo_glacial": {
		"nome": "Lobo glacial", "vida": 3600, "dano": 560, "vel": 155.0, "raio": 16.0,
		"xp": 5000, "aggro": 320.0, "alcance": 34.0, "preparo": 0.4, "recarga": 1.0,
		"cor": Color(0.72, 0.82, 0.92),
		"loot": [["moedas", 1.0, 120, 300], ["pocao_vida", 0.5, 2, 4], ["botas_draconicas", 0.02, 1, 1], ["botas_vento", 0.02, 1, 1], ["botas_arcanas", 0.02, 1, 1], ["capa_vento", 0.02, 1, 1], ["botas_solares", 0.003, 1, 1], ["botas_fenix", 0.003, 1, 1], ["botas_astrais", 0.003, 1, 1], ["capa_fenix", 0.003, 1, 1], ["armadura_draconica", 0.015, 1, 1], ["armadura_vento", 0.015, 1, 1], ["manto_arcano", 0.015, 1, 1], ["armadura_solar", 0.003, 1, 1], ["armadura_fenix", 0.003, 1, 1], ["manto_astral", 0.003, 1, 1]],
	},
	"yeti": {
		"nome": "Yeti", "vida": 5200, "dano": 680, "vel": 115.0, "raio": 22.0,
		"xp": 7000, "aggro": 300.0, "alcance": 40.0, "preparo": 0.55, "recarga": 1.3,
		"cor": Color(0.88, 0.9, 0.95),
		"loot": [["moedas", 1.0, 150, 380], ["pocao_vida", 0.5, 2, 4], ["elmo_draconico", 0.02, 1, 1], ["calca_draconica", 0.02, 1, 1], ["capa_draconica", 0.02, 1, 1], ["calca_vento", 0.02, 1, 1], ["calca_arcana", 0.02, 1, 1], ["elmo_solar", 0.003, 1, 1], ["calca_solar", 0.003, 1, 1], ["capa_solar", 0.003, 1, 1], ["calca_fenix", 0.003, 1, 1], ["calca_astral", 0.003, 1, 1], ["armadura_draconica", 0.015, 1, 1], ["armadura_vento", 0.015, 1, 1], ["manto_arcano", 0.015, 1, 1], ["armadura_solar", 0.003, 1, 1], ["armadura_fenix", 0.003, 1, 1], ["manto_astral", 0.003, 1, 1]],
	},
	"minotauro_gelo": {
		"nome": "Minotauro de gelo", "vida": 6500, "dano": 780, "vel": 120.0, "raio": 20.0,
		"xp": 8500, "aggro": 300.0, "alcance": 40.0, "preparo": 0.5, "recarga": 1.3, "investida": 420.0,
		"cor": Color(0.55, 0.68, 0.85),
		"loot": [["moedas", 1.0, 180, 450], ["pocao_vida", 0.5, 2, 4], ["armadura_draconica", 0.015, 1, 1], ["escudo_draconico", 0.015, 1, 1], ["machado_draconico", 0.015, 1, 1], ["elmo_vento", 0.015, 1, 1], ["armadura_solar", 0.0035, 1, 1], ["escudo_solar", 0.0035, 1, 1], ["machado_solar", 0.0035, 1, 1], ["elmo_fenix", 0.0035, 1, 1], ["capa_astral", 0.0035, 1, 1]],
	},
	"golem_cristal": {
		"nome": "Golem de cristal", "vida": 8500, "dano": 920, "vel": 80.0, "raio": 28.0,
		"xp": 10000, "aggro": 260.0, "alcance": 46.0, "preparo": 0.9, "recarga": 1.8, "pancada": 0.4, "raio_pancada": 150.0,
		"cor": Color(0.5, 0.6, 0.9),
		"loot": [["moedas", 1.0, 220, 550], ["cinza_guardiao", 0.3, 1, 1], ["espada_draconica", 0.015, 1, 1], ["martelo_draconico", 0.015, 1, 1], ["armadura_vento", 0.015, 1, 1], ["manto_arcano", 0.015, 1, 1], ["espada_solar", 0.004, 1, 1], ["martelo_solar", 0.004, 1, 1], ["armadura_solar", 0.004, 1, 1], ["armadura_fenix", 0.004, 1, 1], ["manto_astral", 0.004, 1, 1]],
	},
	"gargula_gelo": {
		"nome": "Gárgula de gelo", "vida": 9500, "dano": 190, "vel": 110.0, "raio": 20.0,
		"xp": 12000, "aggro": 380.0, "alcance": 40.0, "preparo": 0.5, "recarga": 1.2, "investida": 460.0,
		"cor": Color(0.5, 0.58, 0.7),
		"loot": [["moedas", 1.0, 250, 600], ["pocao_vida", 0.5, 2, 4], ["elmo_draconico", 0.02, 1, 1], ["escudo_draconico", 0.02, 1, 1], ["elmo_vento", 0.02, 1, 1], ["chapeu_arcano", 0.02, 1, 1], ["elmo_solar", 0.007, 1, 1], ["escudo_solar", 0.007, 1, 1], ["elmo_fenix", 0.007, 1, 1], ["botas_fenix", 0.007, 1, 1], ["chapeu_astral", 0.007, 1, 1], ["botas_astrais", 0.007, 1, 1]],
	},
	"feiticeira_gelo": {
		"nome": "Feiticeira do gelo", "vida": 11000, "dano": 165, "vel": 80.0, "raio": 16.0,
		"xp": 14000, "aggro": 470.0, "alcance": 420.0, "preparo": 0.85, "recarga": 1.9, "distancia": true, "projetil": "gelo", "rajada": 3, "humanoide": true,
		"equip": {"arma": "cajado_arcano", "elmo": "chapeu_arcano", "armadura": "manto_arcano", "calca": "calca_arcana", "botas": "botas_arcanas", "capa": "capa_arcana"},
		"cor": Color(0.6, 0.75, 1.0),
		"loot": [["moedas", 1.0, 280, 650], ["pocao_mana", 0.6, 2, 4], ["chapeu_arcano", 0.02, 1, 1], ["manto_arcano", 0.02, 1, 1], ["cajado_arcano", 0.02, 1, 1], ["capa_arcana", 0.02, 1, 1], ["chapeu_astral", 0.008, 1, 1], ["manto_astral", 0.008, 1, 1], ["calca_astral", 0.008, 1, 1], ["capa_astral", 0.008, 1, 1], ["cajado_astral", 0.008, 1, 1]],
	},
	"lich_gelo": {
		"nome": "Lich do inverno", "vida": 14000, "dano": 175, "vel": 75.0, "raio": 18.0,
		"xp": 17000, "aggro": 480.0, "alcance": 430.0, "preparo": 1.0, "recarga": 2.3, "distancia": true, "projetil": "sombra", "rajada": 5,
		"cor": Color(0.45, 0.6, 0.85),
		"loot": [["moedas", 1.0, 320, 750], ["pocao_mana", 0.6, 2, 4], ["manto_arcano", 0.02, 1, 1], ["cajado_arcano", 0.02, 1, 1], ["armadura_vento", 0.02, 1, 1], ["arco_vento", 0.02, 1, 1], ["manto_astral", 0.008, 1, 1], ["cajado_astral", 0.008, 1, 1], ["armadura_fenix", 0.008, 1, 1], ["arco_fenix", 0.008, 1, 1], ["capa_solar", 0.008, 1, 1]],
	},
	"dragao_gelo": {
		"nome": "Dragão de gelo", "vida": 17000, "dano": 210, "vel": 85.0, "raio": 34.0,
		"xp": 20000, "aggro": 470.0, "alcance": 420.0, "preparo": 1.0, "recarga": 2.2, "distancia": true, "projetil": "gelo", "rajada": 3,
		"cor": Color(0.45, 0.65, 0.9),
		"loot": [["moedas", 1.0, 400, 900], ["escama", 0.6, 2, 5], ["armadura_draconica", 0.025, 1, 1], ["espada_draconica", 0.025, 1, 1], ["arco_vento", 0.025, 1, 1], ["cajado_arcano", 0.025, 1, 1], ["armadura_solar", 0.009, 1, 1], ["espada_solar", 0.009, 1, 1], ["arco_fenix", 0.009, 1, 1], ["armadura_fenix", 0.009, 1, 1], ["cajado_astral", 0.009, 1, 1], ["capa_fenix", 0.009, 1, 1]],
	},
	# ----- Brasil · Pernambuco (mangue). Todos corpo a corpo (nada de longe no mesmo ambiente).
	# Lurar (hordas no Mangue do Capibaribe e no Lamaçal do Beberibe): 9 a 15 mil XP.
	# Um por um (Mangue Profundo): Perna Cabeluda 25 mil e Caranguejo-rei 35 mil. Laranja cai mais que na ilha 3. -----
	"caranguejo_uca": {
		"nome": "Caranguejo-uçá", "vida": 7500, "dano": 840, "vel": 125.0, "raio": 18.0,
		"xp": 9000, "aggro": 300.0, "alcance": 36.0, "preparo": 0.45, "recarga": 1.1,
		"cor": Color(0.62, 0.36, 0.2),
		"loot": [["moedas", 1.0, 200, 480], ["pocao_vida", 0.5, 2, 4], ["carne", 0.6, 1, 2],
			["botas_solares", 0.004, 1, 1], ["botas_fenix", 0.004, 1, 1], ["botas_astrais", 0.004, 1, 1], ["capa_solar", 0.004, 1, 1],
			["capa_fenix", 0.004, 1, 1], ["capa_astral", 0.004, 1, 1], ["calca_solar", 0.004, 1, 1], ["calca_fenix", 0.004, 1, 1], ["calca_astral", 0.004, 1, 1]],
	},
	"guaiamum": {
		"nome": "Guaiamum", "vida": 9500, "dano": 960, "vel": 118.0, "raio": 20.0,
		"xp": 11000, "aggro": 300.0, "alcance": 38.0, "preparo": 0.5, "recarga": 1.2, "pancada": 0.25, "raio_pancada": 130.0,
		"cor": Color(0.3, 0.42, 0.75),
		"loot": [["moedas", 1.0, 240, 560], ["pocao_vida", 0.5, 2, 4], ["minerio_ferro", 0.5, 1, 3],
			["elmo_solar", 0.0045, 1, 1], ["elmo_fenix", 0.0045, 1, 1], ["chapeu_astral", 0.0045, 1, 1], ["escudo_solar", 0.0045, 1, 1],
			["armadura_solar", 0.004, 1, 1], ["armadura_fenix", 0.004, 1, 1], ["manto_astral", 0.004, 1, 1]],
	},
	"jacare_papo": {
		"nome": "Jacaré-de-papo-amarelo", "vida": 11000, "dano": 1080, "vel": 108.0, "raio": 24.0,
		"xp": 13000, "aggro": 300.0, "alcance": 42.0, "preparo": 0.55, "recarga": 1.3, "investida": 440.0,
		"cor": Color(0.3, 0.36, 0.22),
		"loot": [["moedas", 1.0, 280, 650], ["pocao_vida", 0.5, 2, 4], ["escama", 0.8, 2, 5], ["minerio_ferro", 0.5, 1, 3],
			["espada_solar", 0.0045, 1, 1], ["machado_solar", 0.0045, 1, 1], ["martelo_solar", 0.0045, 1, 1], ["arco_fenix", 0.0045, 1, 1],
			["cajado_astral", 0.0045, 1, 1], ["armadura_solar", 0.0045, 1, 1], ["armadura_fenix", 0.0045, 1, 1], ["manto_astral", 0.0045, 1, 1]],
	},
	"homem_caranguejo": {
		"nome": "Homem-caranguejo", "vida": 13000, "dano": 1180, "vel": 112.0, "raio": 21.0,
		"xp": 15000, "aggro": 310.0, "alcance": 40.0, "preparo": 0.5, "recarga": 1.2, "pancada": 0.3, "raio_pancada": 150.0,
		"cor": Color(0.7, 0.3, 0.22),
		"loot": [["moedas", 1.0, 320, 750], ["pocao_vida", 0.6, 2, 4], ["cinza_guardiao", 0.2, 1, 1],
			["elmo_solar", 0.005, 1, 1], ["calca_solar", 0.005, 1, 1], ["escudo_solar", 0.005, 1, 1], ["elmo_fenix", 0.005, 1, 1],
			["calca_fenix", 0.005, 1, 1], ["chapeu_astral", 0.005, 1, 1], ["calca_astral", 0.005, 1, 1], ["armadura_solar", 0.005, 1, 1],
			["armadura_fenix", 0.005, 1, 1], ["manto_astral", 0.005, 1, 1]],
	},
	"perna_cabeluda": {
		"nome": "Perna Cabeluda", "vida": 20000, "dano": 340, "vel": 125.0, "raio": 22.0,
		"xp": 25000, "aggro": 380.0, "alcance": 44.0, "preparo": 0.5, "recarga": 1.1, "investida": 520.0,
		"cor": Color(0.55, 0.38, 0.28),
		"loot": [["moedas", 1.0, 500, 1100], ["pocao_vida", 0.7, 2, 5], ["minerio_ferro", 0.7, 2, 5],
			["botas_solares", 0.012, 1, 1], ["botas_fenix", 0.012, 1, 1], ["botas_astrais", 0.012, 1, 1], ["calca_solar", 0.012, 1, 1],
			["calca_fenix", 0.012, 1, 1], ["calca_astral", 0.012, 1, 1], ["espada_solar", 0.01, 1, 1], ["machado_solar", 0.01, 1, 1],
			["arco_fenix", 0.01, 1, 1], ["cajado_astral", 0.01, 1, 1]],
	},
	"caranguejo_rei": {
		"nome": "Caranguejo-rei do mangue", "vida": 27000, "dano": 430, "vel": 95.0, "raio": 32.0,
		"xp": 35000, "aggro": 360.0, "alcance": 50.0, "preparo": 0.8, "recarga": 1.6, "pancada": 0.35, "raio_pancada": 175.0,
		"cor": Color(0.75, 0.2, 0.15),
		"loot": [["moedas", 1.0, 700, 1500], ["pocao_vida", 0.8, 3, 5], ["cinza_guardiao", 0.5, 1, 2], ["minerio_ferro", 0.8, 3, 6],
			["armadura_solar", 0.015, 1, 1], ["armadura_fenix", 0.015, 1, 1], ["manto_astral", 0.015, 1, 1], ["elmo_solar", 0.012, 1, 1],
			["elmo_fenix", 0.012, 1, 1], ["chapeu_astral", 0.012, 1, 1], ["escudo_solar", 0.012, 1, 1], ["martelo_solar", 0.012, 1, 1],
			["capa_solar", 0.012, 1, 1], ["capa_fenix", 0.012, 1, 1], ["capa_astral", 0.012, 1, 1]],
	},
	# ----- Brasil · Minas Gerais (12/12, nível 500+). Mais forte que a Bahia: lurar de 30 a 42 mil XP (acima dos 25 mil da BA),
	# um por um de 80 a 110 mil (acima dos 60 mil). Hordas corpo a corpo; os um por um atacam DE LONGE, cada tipo na sua
	# parte (world.ZONAS_MG). Laranja cai um pouco mais que na Bahia e o fragmento dourado também. -----
	"tatu_ferro": {
		"nome": "Tatu-de-ferro", "vida": 26000, "dano": 1750, "vel": 100.0, "raio": 20.0,
		"xp": 30000, "aggro": 320.0, "alcance": 40.0, "preparo": 0.5, "recarga": 1.15, "investida": 380.0,
		"cor": Color(0.55, 0.42, 0.32),
		"loot": [["fragmento_dourado", 0.003, 1, 1], ["moedas", 1.0, 900, 1900], ["pocao_vida", 0.6, 2, 5], ["minerio_ferro", 0.7, 2, 5],
			["elmo_solar", 0.0045, 1, 1], ["armadura_solar", 0.0045, 1, 1], ["calca_solar", 0.0045, 1, 1], ["botas_solares", 0.0045, 1, 1], ["escudo_solar", 0.0045, 1, 1], ["capa_solar", 0.0045, 1, 1], ["espada_solar", 0.0045, 1, 1], ["machado_solar", 0.0045, 1, 1], ["martelo_solar", 0.0045, 1, 1], ["elmo_fenix", 0.0045, 1, 1], ["armadura_fenix", 0.0045, 1, 1], ["calca_fenix", 0.0045, 1, 1], ["botas_fenix", 0.0045, 1, 1], ["capa_fenix", 0.0045, 1, 1], ["arco_fenix", 0.0045, 1, 1], ["chapeu_astral", 0.0045, 1, 1], ["manto_astral", 0.0045, 1, 1], ["calca_astral", 0.0045, 1, 1], ["botas_astrais", 0.0045, 1, 1], ["capa_astral", 0.0045, 1, 1], ["cajado_astral", 0.0045, 1, 1]],
	},
	"onca_pintada": {
		"nome": "Onça-pintada", "vida": 29000, "dano": 1850, "vel": 100.0, "raio": 21.0,
		"xp": 34000, "aggro": 320.0, "alcance": 42.0, "preparo": 0.4, "recarga": 1.0,
		"cor": Color(0.85, 0.6, 0.25),
		"loot": [["fragmento_dourado", 0.0032, 1, 1], ["moedas", 1.0, 1000, 2100], ["pocao_vida", 0.6, 2, 5], ["carne", 0.8, 2, 4],
			["elmo_solar", 0.0048, 1, 1], ["armadura_solar", 0.0048, 1, 1], ["calca_solar", 0.0048, 1, 1], ["botas_solares", 0.0048, 1, 1], ["escudo_solar", 0.0048, 1, 1], ["capa_solar", 0.0048, 1, 1], ["espada_solar", 0.0048, 1, 1], ["machado_solar", 0.0048, 1, 1], ["martelo_solar", 0.0048, 1, 1], ["elmo_fenix", 0.0048, 1, 1], ["armadura_fenix", 0.0048, 1, 1], ["calca_fenix", 0.0048, 1, 1], ["botas_fenix", 0.0048, 1, 1], ["capa_fenix", 0.0048, 1, 1], ["arco_fenix", 0.0048, 1, 1], ["chapeu_astral", 0.0048, 1, 1], ["manto_astral", 0.0048, 1, 1], ["calca_astral", 0.0048, 1, 1], ["botas_astrais", 0.0048, 1, 1], ["capa_astral", 0.0048, 1, 1], ["cajado_astral", 0.0048, 1, 1]],
	},
	"minerador": {
		"nome": "Minerador assombrado", "vida": 32000, "dano": 1950, "vel": 100.0, "raio": 22.0,
		"xp": 38000, "aggro": 320.0, "alcance": 46.0, "preparo": 0.55, "recarga": 1.2, "pancada": 0.3, "raio_pancada": 170.0,
		"cor": Color(0.45, 0.4, 0.36),
		"loot": [["fragmento_dourado", 0.0035, 1, 1], ["moedas", 1.0, 1150, 2400], ["pocao_vida", 0.6, 2, 5], ["minerio_ferro", 1.0, 4, 9],
			["elmo_solar", 0.005, 1, 1], ["armadura_solar", 0.005, 1, 1], ["calca_solar", 0.005, 1, 1], ["botas_solares", 0.005, 1, 1], ["escudo_solar", 0.005, 1, 1], ["capa_solar", 0.005, 1, 1], ["espada_solar", 0.005, 1, 1], ["machado_solar", 0.005, 1, 1], ["martelo_solar", 0.005, 1, 1], ["elmo_fenix", 0.005, 1, 1], ["armadura_fenix", 0.005, 1, 1], ["calca_fenix", 0.005, 1, 1], ["botas_fenix", 0.005, 1, 1], ["capa_fenix", 0.005, 1, 1], ["arco_fenix", 0.005, 1, 1], ["chapeu_astral", 0.005, 1, 1], ["manto_astral", 0.005, 1, 1], ["calca_astral", 0.005, 1, 1], ["botas_astrais", 0.005, 1, 1], ["capa_astral", 0.005, 1, 1], ["cajado_astral", 0.005, 1, 1]],
	},
	"mula_sem_cabeca": {
		"nome": "Mula sem cabeça", "vida": 35500, "dano": 2050, "vel": 100.0, "raio": 24.0,
		"xp": 42000, "aggro": 320.0, "alcance": 44.0, "preparo": 0.5, "recarga": 1.15, "investida": 420.0,
		"cor": Color(0.3, 0.2, 0.14),
		"loot": [["fragmento_dourado", 0.0038, 1, 1], ["moedas", 1.0, 1300, 2700], ["pocao_vida", 0.65, 3, 5], ["carne", 0.5, 1, 3],
			["elmo_solar", 0.0055, 1, 1], ["armadura_solar", 0.0055, 1, 1], ["calca_solar", 0.0055, 1, 1], ["botas_solares", 0.0055, 1, 1], ["escudo_solar", 0.0055, 1, 1], ["capa_solar", 0.0055, 1, 1], ["espada_solar", 0.0055, 1, 1], ["machado_solar", 0.0055, 1, 1], ["martelo_solar", 0.0055, 1, 1], ["elmo_fenix", 0.0055, 1, 1], ["armadura_fenix", 0.0055, 1, 1], ["calca_fenix", 0.0055, 1, 1], ["botas_fenix", 0.0055, 1, 1], ["capa_fenix", 0.0055, 1, 1], ["arco_fenix", 0.0055, 1, 1], ["chapeu_astral", 0.0055, 1, 1], ["manto_astral", 0.0055, 1, 1], ["calca_astral", 0.0055, 1, 1], ["botas_astrais", 0.0055, 1, 1], ["capa_astral", 0.0055, 1, 1], ["cajado_astral", 0.0055, 1, 1]],
	},
	"saci": {
		"nome": "Saci", "vida": 58000, "dano": 440, "vel": 135.0, "raio": 17.0,
		"xp": 80000, "aggro": 480.0, "alcance": 440.0, "preparo": 0.8, "recarga": 1.9, "distancia": true, "projetil": "orbe", "rajada": 4,
		"cor": Color(0.55, 0.25, 0.18),
		"loot": [["fragmento_dourado", 0.011, 1, 1], ["moedas", 1.0, 1800, 3600], ["pocao_mana", 0.7, 3, 6], ["pocao_vida", 0.6, 3, 5],
			["elmo_solar", 0.016, 1, 1], ["armadura_solar", 0.016, 1, 1], ["calca_solar", 0.016, 1, 1], ["botas_solares", 0.016, 1, 1], ["escudo_solar", 0.016, 1, 1], ["capa_solar", 0.016, 1, 1], ["espada_solar", 0.016, 1, 1], ["machado_solar", 0.016, 1, 1], ["martelo_solar", 0.016, 1, 1], ["elmo_fenix", 0.016, 1, 1], ["armadura_fenix", 0.016, 1, 1], ["calca_fenix", 0.016, 1, 1], ["botas_fenix", 0.016, 1, 1], ["capa_fenix", 0.016, 1, 1], ["arco_fenix", 0.016, 1, 1], ["chapeu_astral", 0.016, 1, 1], ["manto_astral", 0.016, 1, 1], ["calca_astral", 0.016, 1, 1], ["botas_astrais", 0.016, 1, 1], ["capa_astral", 0.016, 1, 1], ["cajado_astral", 0.016, 1, 1]],
	},
	"alma_penada": {
		"nome": "Alma penada", "vida": 68000, "dano": 480, "vel": 105.0, "raio": 22.0,
		"xp": 95000, "aggro": 480.0, "alcance": 450.0, "preparo": 0.9, "recarga": 2.0, "distancia": true, "projetil": "sagrado", "rajada": 3,
		"cor": Color(0.78, 0.85, 0.95),
		"loot": [["fragmento_dourado", 0.013, 1, 1], ["moedas", 1.0, 2100, 4200], ["pocao_mana", 0.7, 3, 6], ["cinza_guardiao", 0.5, 1, 2],
			["elmo_solar", 0.018, 1, 1], ["armadura_solar", 0.018, 1, 1], ["calca_solar", 0.018, 1, 1], ["botas_solares", 0.018, 1, 1], ["escudo_solar", 0.018, 1, 1], ["capa_solar", 0.018, 1, 1], ["espada_solar", 0.018, 1, 1], ["machado_solar", 0.018, 1, 1], ["martelo_solar", 0.018, 1, 1], ["elmo_fenix", 0.018, 1, 1], ["armadura_fenix", 0.018, 1, 1], ["calca_fenix", 0.018, 1, 1], ["botas_fenix", 0.018, 1, 1], ["capa_fenix", 0.018, 1, 1], ["arco_fenix", 0.018, 1, 1], ["chapeu_astral", 0.018, 1, 1], ["manto_astral", 0.018, 1, 1], ["calca_astral", 0.018, 1, 1], ["botas_astrais", 0.018, 1, 1], ["capa_astral", 0.018, 1, 1], ["cajado_astral", 0.018, 1, 1]],
	},
	"pisadeira": {
		"nome": "Pisadeira", "vida": 78000, "dano": 400, "vel": 112.0, "raio": 24.0,
		"xp": 120000, "aggro": 480.0, "alcance": 460.0, "preparo": 0.9, "recarga": 2.1, "distancia": true, "projetil": "sombra", "rajada": 3,
		"cor": Color(0.32, 0.22, 0.3),
		"loot": [["fragmento_dourado", 0.015, 1, 1], ["moedas", 1.0, 2400, 4800], ["pocao_mana", 0.75, 3, 6], ["pocao_vida", 0.7, 3, 6],
			["elmo_solar", 0.02, 1, 1], ["armadura_solar", 0.02, 1, 1], ["calca_solar", 0.02, 1, 1], ["botas_solares", 0.02, 1, 1], ["escudo_solar", 0.02, 1, 1], ["capa_solar", 0.02, 1, 1], ["espada_solar", 0.02, 1, 1], ["machado_solar", 0.02, 1, 1], ["martelo_solar", 0.02, 1, 1], ["elmo_fenix", 0.02, 1, 1], ["armadura_fenix", 0.02, 1, 1], ["calca_fenix", 0.02, 1, 1], ["botas_fenix", 0.02, 1, 1], ["capa_fenix", 0.02, 1, 1], ["arco_fenix", 0.02, 1, 1], ["chapeu_astral", 0.02, 1, 1], ["manto_astral", 0.02, 1, 1], ["calca_astral", 0.02, 1, 1], ["botas_astrais", 0.02, 1, 1], ["capa_astral", 0.02, 1, 1], ["cajado_astral", 0.02, 1, 1]],
	},
	# ----- Brasil · Bahia. Mais forte que Pernambuco: lurar de 17 a 25 mil XP (acima dos 15 mil de PE),
	# um por um de 40 a 60 mil (acima dos 35 mil de PE). Hordas corpo a corpo e os um por um atacam DE LONGE,
	# cada tipo na sua parte (world.ZONAS_BA). Só laranja, e cai mais que em Pernambuco.
	# Fragmento dourado raro (11/12, dono): 0,2–0,25% nas hordas, 0,6–0,8% nos de longe (10 fragmentos = 1 peça no ferreiro). -----
	"bode_sertao": {
		"nome": "Bode-do-sertão", "vida": 14500, "dano": 1260, "vel": 132.0, "raio": 18.0,
		"xp": 17000, "aggro": 300.0, "alcance": 38.0, "preparo": 0.45, "recarga": 1.1, "investida": 430.0,
		"cor": Color(0.6, 0.5, 0.38),
		"loot": [["fragmento_dourado", 0.002, 1, 1], ["moedas", 1.0, 360, 820], ["pocao_vida", 0.5, 2, 4], ["carne", 0.7, 1, 3], ["osso", 0.5, 1, 2],
			["botas_solares", 0.0055, 1, 1], ["botas_fenix", 0.0055, 1, 1], ["botas_astrais", 0.0055, 1, 1], ["capa_solar", 0.0055, 1, 1],
			["capa_fenix", 0.0055, 1, 1], ["capa_astral", 0.0055, 1, 1], ["calca_solar", 0.0055, 1, 1], ["calca_fenix", 0.0055, 1, 1], ["calca_astral", 0.0055, 1, 1]],
	},
	"cangaceiro": {
		"nome": "Cangaceiro assombrado", "vida": 16500, "dano": 1350, "vel": 116.0, "raio": 18.0,
		"xp": 19500, "aggro": 310.0, "alcance": 40.0, "preparo": 0.5, "recarga": 1.15, "pancada": 0.25, "raio_pancada": 140.0,
		"cor": Color(0.55, 0.42, 0.28),
		"loot": [["fragmento_dourado", 0.002, 1, 1], ["moedas", 1.0, 420, 940], ["pocao_vida", 0.55, 2, 4], ["minerio_ferro", 0.5, 1, 3],
			["elmo_solar", 0.006, 1, 1], ["elmo_fenix", 0.006, 1, 1], ["chapeu_astral", 0.006, 1, 1], ["escudo_solar", 0.006, 1, 1],
			["espada_solar", 0.0055, 1, 1], ["machado_solar", 0.0055, 1, 1], ["arco_fenix", 0.0055, 1, 1], ["cajado_astral", 0.0055, 1, 1]],
	},
	"lobo_guara": {
		"nome": "Lobo-guará", "vida": 18500, "dano": 1450, "vel": 142.0, "raio": 19.0,
		"xp": 22000, "aggro": 320.0, "alcance": 38.0, "preparo": 0.42, "recarga": 1.05, "investida": 470.0,
		"cor": Color(0.78, 0.42, 0.18),
		"loot": [["fragmento_dourado", 0.0022, 1, 1], ["moedas", 1.0, 480, 1080], ["pocao_vida", 0.55, 2, 4], ["carne", 0.7, 1, 3], ["osso", 0.5, 1, 2],
			["armadura_solar", 0.006, 1, 1], ["armadura_fenix", 0.006, 1, 1], ["manto_astral", 0.006, 1, 1],
			["botas_solares", 0.006, 1, 1], ["botas_fenix", 0.006, 1, 1], ["botas_astrais", 0.006, 1, 1],
			["capa_solar", 0.006, 1, 1], ["capa_fenix", 0.006, 1, 1], ["capa_astral", 0.006, 1, 1]],
	},
	"carranca": {
		"nome": "Carranca viva", "vida": 21000, "dano": 1560, "vel": 100.0, "raio": 24.0,
		"xp": 25000, "aggro": 310.0, "alcance": 46.0, "preparo": 0.6, "recarga": 1.3, "pancada": 0.3, "raio_pancada": 165.0,
		"cor": Color(0.55, 0.35, 0.2),
		"loot": [["fragmento_dourado", 0.0025, 1, 1], ["moedas", 1.0, 540, 1220], ["pocao_vida", 0.6, 2, 5], ["madeira", 0.8, 3, 8], ["cinza_guardiao", 0.25, 1, 1],
			["elmo_solar", 0.0065, 1, 1], ["calca_solar", 0.0065, 1, 1], ["escudo_solar", 0.0065, 1, 1], ["martelo_solar", 0.0065, 1, 1],
			["elmo_fenix", 0.0065, 1, 1], ["calca_fenix", 0.0065, 1, 1], ["chapeu_astral", 0.0065, 1, 1], ["calca_astral", 0.0065, 1, 1],
			["armadura_solar", 0.0065, 1, 1], ["armadura_fenix", 0.0065, 1, 1], ["manto_astral", 0.0065, 1, 1]],
	},
	"garimpeiro": {
		"nome": "Garimpeiro maldito", "vida": 30000, "dano": 300, "vel": 92.0, "raio": 19.0,
		"xp": 40000, "aggro": 470.0, "alcance": 420.0, "preparo": 0.9, "recarga": 2.0, "distancia": true, "projetil": "diamante", "rajada": 3,
		"cor": Color(0.5, 0.45, 0.4),
		"loot": [["fragmento_dourado", 0.006, 1, 1], ["moedas", 1.0, 800, 1700], ["pocao_mana", 0.6, 2, 4], ["pocao_vida", 0.6, 2, 4], ["minerio_ferro", 0.8, 3, 6], ["perola", 0.05, 1, 1],
			["elmo_solar", 0.016, 1, 1], ["elmo_fenix", 0.016, 1, 1], ["chapeu_astral", 0.016, 1, 1], ["escudo_solar", 0.016, 1, 1],
			["martelo_solar", 0.014, 1, 1], ["machado_solar", 0.014, 1, 1], ["arco_fenix", 0.014, 1, 1], ["cajado_astral", 0.014, 1, 1]],
	},
	"curupira": {
		"nome": "Curupira", "vida": 37000, "dano": 340, "vel": 130.0, "raio": 17.0,
		"xp": 50000, "aggro": 480.0, "alcance": 430.0, "preparo": 0.8, "recarga": 1.9, "distancia": true, "projetil": "fogo", "rajada": 4,
		"cor": Color(0.85, 0.35, 0.15),
		"loot": [["fragmento_dourado", 0.007, 1, 1], ["moedas", 1.0, 950, 2000], ["pocao_mana", 0.7, 2, 5], ["pocao_vida", 0.6, 2, 4], ["madeira", 0.6, 3, 8],
			["armadura_solar", 0.018, 1, 1], ["armadura_fenix", 0.018, 1, 1], ["manto_astral", 0.018, 1, 1],
			["calca_solar", 0.016, 1, 1], ["calca_fenix", 0.016, 1, 1], ["calca_astral", 0.016, 1, 1],
			["botas_solares", 0.016, 1, 1], ["botas_fenix", 0.016, 1, 1], ["botas_astrais", 0.016, 1, 1]],
	},
	"caipora": {
		"nome": "Caipora", "vida": 44000, "dano": 380, "vel": 115.0, "raio": 26.0,
		"xp": 60000, "aggro": 480.0, "alcance": 430.0, "preparo": 0.9, "recarga": 2.1, "distancia": true, "projetil": "flecha", "rajada": 3,
		"cor": Color(0.35, 0.28, 0.2),
		"loot": [["fragmento_dourado", 0.008, 1, 1], ["moedas", 1.0, 1100, 2400], ["pocao_mana", 0.7, 2, 5], ["pocao_vida", 0.7, 3, 5], ["cinza_guardiao", 0.5, 1, 2], ["carne", 0.8, 2, 4],
			["espada_solar", 0.02, 1, 1], ["machado_solar", 0.02, 1, 1], ["martelo_solar", 0.02, 1, 1], ["arco_fenix", 0.02, 1, 1], ["cajado_astral", 0.02, 1, 1],
			["armadura_solar", 0.018, 1, 1], ["armadura_fenix", 0.018, 1, 1], ["manto_astral", 0.018, 1, 1],
			["capa_solar", 0.018, 1, 1], ["capa_fenix", 0.018, 1, 1], ["capa_astral", 0.018, 1, 1]],
	},
	"guardiao": {
		"nome": "Guardião das Cinzas", "vida": 1100, "dano": 38, "vel": 85.0, "raio": 40.0,
		"xp": 1500, "aggro": 420.0, "alcance": 52.0, "preparo": 0.9, "recarga": 1.4,
		"cor": Color(0.22, 0.2, 0.22), "chefe": true, "fora": true, "pancada": 0.4, "raio_pancada": 175.0,
		"loot": [["cinza_guardiao", 1.0, 1, 1], ["pocao_vida", 1.0, 3, 3], ["armadura_sombria", 0.5, 1, 1], ["escudo_sombrio", 0.4, 1, 1],
			["espada_sombria", 0.3, 1, 1], ["martelo_sombrio", 0.3, 1, 1], ["armadura_escamas", 0.4, 1, 1], ["arco_elfico", 0.3, 1, 1],
			["manto_druida", 0.4, 1, 1], ["cajado_druida", 0.3, 1, 1]],
	},
	# ----- boss diário: Rei Dourado, no trono da Ilha Gélida (world.ARENA_REI). Uma vez a cada 24 h.
	# Golpe forte, pancada em área e, de longe, lança raios dourados (não dá para só correr em volta).
	# Deixa sempre fragmentos dourados e às vezes uma peça dourada da sua vocação (ver main.inimigo_morreu).
	"rei_dourado": {
		"nome": "Rei Dourado", "vida": 100000, "dano": 1100, "vel": 105.0, "raio": 30.0,
		"xp": 80000, "aggro": 520.0, "alcance": 46.0, "preparo": 0.7, "recarga": 1.2,
		"cor": Color(1.0, 0.84, 0.22), "chefe": true, "fora": true, "pancada": 0.3, "raio_pancada": 220.0,
		"raios_longe": 560.0, "projetil": "sagrado", "rajada": 3, "dano_longe": 520,
		"humanoide": true,
		"equip": {"arma": "espada_real", "escudo": "escudo_real", "elmo": "coroa_dourada", "armadura": "armadura_real", "calca": "calca_real", "botas": "botas_reais", "capa": "capa_real"},
		"loot": [["moedas", 1.0, 3000, 6000], ["fragmento_dourado", 1.0, 2, 2], ["pocao_vida", 1.0, 5, 8], ["pocao_mana", 1.0, 5, 8], ["cinza_guardiao", 1.0, 2, 3]],
	},
	# ----- bosses (11/12): ficam fora do mapa, cada um na sua arena (world.ARENAS_BOSS), entra pelo ícone BOSS.
	# "nivel" = nível mínimo para entrar. "volta" = segundos até renascer. "desenho" = visual_chefes.gd.
	# "magias": magias grandes e chamativas (boss_magia.gd): padrao circulo (no jogador) / chuva (várias em volta do
	# jogador) / anel (em volta do boss) / linha (do boss até o jogador). dano = fração do dano do boss.
	# "peca": [raridade, chance] = uma peça dessa cor da sua vocação.
	# 12/12: vida de todos os bosses 45% menor (dono): 180 mil → 99 mil, 520 → 286 mil, 1,05 mi → 577,5 mil, 1,6 mi → 880 mil.
	"lobisomem_branco": {
		"nome": "Lobisomem Branco", "nivel": 100, "volta": 3600.0, "desenho": "lobisomem",
		"vida": 99000, "dano": 800, "vel": 125.0, "raio": 58.0, "xp": 150000, "aggro": 900.0, "alcance": 64.0,
		"preparo": 0.6, "recarga": 1.0, "cor": Color(0.92, 0.92, 0.9), "chefe": true, "boss": true, "pancada": 0.25, "raio_pancada": 230.0,
		"magias": [
			{"padrao": "anel", "fx": "giro", "variante": 2, "raio": 340.0, "dano": 1.6, "cor": Color(0.85, 0.95, 1.0), "nome": "Uivo"},
			{"padrao": "linha", "fx": "golpe", "variante": 2, "raio": 120.0, "dano": 1.3, "n": 5, "cor": Color(1.0, 0.35, 0.3), "nome": "Garras"},
			{"padrao": "chuva", "fx": "terremoto", "variante": 2, "raio": 130.0, "dano": 1.2, "n": 5, "cor": Color(0.9, 0.9, 0.95), "nome": "Salto"},
		],
		"intervalo_magia": 4.5,
		"loot": [["moedas", 1.0, 8000, 15000], ["pocao_vida", 1.0, 6, 10], ["pocao_mana", 1.0, 6, 10], ["minerio_ferro", 1.0, 20, 40], ["fragmento_dourado", 0.08, 1, 1]],
		"peca": [3, 0.6],
	},
	"colosso_cristal": {
		"nome": "Colosso de Cristal", "nivel": 200, "volta": 7200.0, "desenho": "colosso",
		"vida": 286000, "dano": 1380, "vel": 95.0, "raio": 68.0, "xp": 450000, "aggro": 900.0, "alcance": 72.0,
		"preparo": 0.9, "recarga": 1.3, "cor": Color(0.35, 0.65, 1.0), "chefe": true, "boss": true, "pancada": 0.35, "raio_pancada": 260.0,
		"raios_longe": 620.0, "projetil": "gelo", "rajada": 3, "dano_longe": 750,
		"magias": [
			{"padrao": "chuva", "fx": "terremoto", "variante": 3, "raio": 150.0, "dano": 1.4, "n": 6, "cor": Color(0.45, 0.75, 1.0), "nome": "Chuva de cristais"},
			{"padrao": "circulo", "fx": "terremoto", "variante": 2, "raio": 300.0, "dano": 1.8, "cor": Color(0.5, 0.8, 1.0), "nome": "Espinhos de cristal"},
			{"padrao": "anel", "fx": "terremoto", "variante": 1, "raio": 380.0, "dano": 1.5, "cor": Color(0.6, 0.85, 1.0), "nome": "Terremoto"},
		],
		"intervalo_magia": 4.5,
		"loot": [["moedas", 1.0, 20000, 35000], ["pocao_vida", 1.0, 8, 14], ["pocao_mana", 1.0, 8, 14], ["minerio_ferro", 1.0, 40, 70], ["fragmento_dourado", 0.5, 1, 1]],
		"peca": [4, 0.5],
	},
	"anjo_caido": {
		"nome": "Anjo Caído", "nivel": 300, "volta": 14400.0, "desenho": "anjo",
		"vida": 577500, "dano": 1880, "vel": 118.0, "raio": 62.0, "xp": 1000000, "aggro": 950.0, "alcance": 70.0,
		"preparo": 0.65, "recarga": 1.1, "cor": Color(0.7, 0.35, 0.95), "chefe": true, "boss": true, "pancada": 0.3, "raio_pancada": 250.0,
		"raios_longe": 650.0, "projetil": "sagrado", "rajada": 4, "dano_longe": 940,
		"magias": [
			{"padrao": "chuva", "fx": "chuva", "variante": 1, "raio": 140.0, "dano": 1.4, "n": 8, "cor": Color(0.8, 0.5, 1.0), "nome": "Chuva de luz"},
			{"padrao": "linha", "fx": "chuva", "variante": 3, "raio": 130.0, "dano": 1.5, "n": 6, "cor": Color(0.95, 0.8, 1.0), "nome": "Estrelas caídas"},
			{"padrao": "anel", "fx": "chuva", "variante": 2, "raio": 400.0, "dano": 1.6, "cor": Color(0.7, 0.35, 0.95), "nome": "Círculo profano"},
		],
		"intervalo_magia": 4.0,
		"loot": [["moedas", 1.0, 40000, 70000], ["pocao_vida", 1.0, 10, 16], ["pocao_mana", 1.0, 10, 16], ["minerio_ferro", 1.0, 60, 100], ["fragmento_dourado", 1.0, 1, 2]],
		"peca": [4, 0.8],
	},
	# o Dragão Dourado substituiu o Rei Dourado: uma vez por dia, sempre fragmentos e às vezes uma peça dourada
	"dragao_dourado": {
		"nome": "Dragão Dourado", "nivel": 350, "volta": 86400.0, "desenho": "dragao", "dourado": true,
		"vida": 880000, "dano": 2250, "vel": 112.0, "raio": 72.0, "xp": 1800000, "aggro": 1000.0, "alcance": 78.0,
		"preparo": 0.7, "recarga": 1.15, "cor": Color(1.0, 0.84, 0.22), "chefe": true, "boss": true, "pancada": 0.3, "raio_pancada": 280.0,
		"raios_longe": 680.0, "projetil": "fogo", "rajada": 4, "dano_longe": 1120,
		"magias": [
			{"padrao": "chuva", "fx": "explosao", "variante": 2, "raio": 160.0, "dano": 1.4, "n": 8, "cor": Color(1.0, 0.7, 0.2), "nome": "Chuva de meteoros"},
			{"padrao": "linha", "fx": "explosao", "variante": 3, "raio": 130.0, "dano": 1.6, "n": 7, "cor": Color(1.0, 0.85, 0.3), "nome": "Sopro dourado"},
			{"padrao": "circulo", "fx": "explosao", "variante": 1, "raio": 340.0, "dano": 2.0, "cor": Color(1.0, 0.9, 0.4), "nome": "Explosão solar"},
		],
		"intervalo_magia": 3.8,
		"loot": [["moedas", 1.0, 60000, 100000], ["fragmento_dourado", 1.0, 3, 3], ["pocao_vida", 1.0, 12, 18], ["pocao_mana", 1.0, 12, 18], ["minerio_ferro", 1.0, 80, 140]],
	},
	# 12/12: boss 500, o único que deixa fragmentos carmesim (set mítico). Bem mais forte que o dragão.
	"demonio_cinzas": {
		"nome": "Demônio das Cinzas", "nivel": 500, "volta": 86400.0, "desenho": "demonio", "mitico": true,
		"vida": 2000000, "dano": 5200, "vel": 128.0, "perfura": 0.18, "raio": 74.0, "xp": 3500000, "aggro": 1000.0, "alcance": 80.0,
		"preparo": 0.6, "recarga": 1.05, "cor": Color(0.95, 0.18, 0.28), "chefe": true, "boss": true, "pancada": 0.35, "raio_pancada": 300.0,
		"raios_longe": 700.0, "projetil": "fogo", "rajada": 5, "dano_longe": 2600,
		"magias": [
			{"padrao": "chuva", "fx": "explosao", "variante": 2, "raio": 170.0, "dano": 1.5, "n": 10, "cor": Color(1.0, 0.3, 0.2), "nome": "Chuva de brasas"},
			{"padrao": "linha", "fx": "explosao", "variante": 3, "raio": 140.0, "dano": 1.7, "n": 8, "cor": Color(0.95, 0.15, 0.25), "nome": "Chicote infernal"},
			{"padrao": "anel", "fx": "explosao", "variante": 1, "raio": 420.0, "dano": 1.8, "cor": Color(1.0, 0.45, 0.2), "nome": "Anel de cinzas"},
			{"padrao": "circulo", "fx": "explosao", "variante": 1, "raio": 360.0, "dano": 2.2, "cor": Color(0.85, 0.1, 0.2), "nome": "Inferno"},
		],
		"intervalo_magia": 3.3,
		"loot": [["moedas", 1.0, 150000, 250000], ["fragmento_carmesim", 1.0, 2, 3], ["fragmento_dourado", 0.5, 1, 2], ["pocao_vida", 1.0, 15, 25], ["pocao_mana", 1.0, 15, 25], ["minerio_ferro", 1.0, 150, 250]],
	},
}

## Bosses na ordem do painel (nível mínimo).
const BOSSES := ["lobisomem_branco", "colosso_cristal", "anjo_caido", "dragao_dourado", "demonio_cinzas"]

## Boss diário: volta 24 h depois de morto (tempo real, conta com o jogo fechado).
const TEMPO_VOLTA_REI := 86400.0
## Chance do Dragão Dourado (antes o Rei) deixar uma peça dourada (da vocação de quem matou).
const CHANCE_PECA_OURO := 0.2
## Fragmentos dourados para trocar por uma peça no ferreiro.
const FRAGMENTOS_POR_PECA := 10
const PECAS_OURO := {
	"guerreiro": ["coroa_dourada", "armadura_real", "calca_real", "botas_reais", "escudo_real", "capa_real", "espada_real", "machado_real", "martelo_real"],
	"arqueiro": ["capuz_falcao", "gibao_falcao", "calca_falcao", "botas_falcao", "capa_falcao", "arco_falcao"],
	"mago": ["aureola_sol", "manto_sol", "calca_sol", "botas_sol", "capa_sol", "cajado_sol"],
}


## Sets míticos (raridade 6): só trocando fragmentos carmesim no ferreiro. Mais caro que o dourado.
const FRAGMENTOS_POR_PECA_MITICO := 15
const PECAS_MITICAS := {
	"guerreiro": ["elmo_infernal", "armadura_infernal", "calca_infernal", "botas_infernais", "escudo_infernal", "capa_infernal", "espada_infernal", "machado_infernal", "martelo_infernal"],
	"arqueiro": ["capuz_corvo", "gibao_corvo", "calca_corvo", "botas_corvo", "capa_corvo", "arco_corvo"],
	"mago": ["coroa_abismo", "manto_abismo", "calca_abismo", "botas_abismo", "capa_abismo", "cajado_abismo"],
}
## Fragmento e quantos por peça de cada raridade que se troca no ferreiro.
const TROCA_FRAGMENTOS := {5: ["fragmento_dourado", FRAGMENTOS_POR_PECA], 6: ["fragmento_carmesim", FRAGMENTOS_POR_PECA_MITICO]}


func pecas_miticas(vocacao: String) -> Array:
	return PECAS_MITICAS.get("mago" if vocacao == "curandeiro" else vocacao, PECAS_MITICAS["guerreiro"])


## Peças douradas que servem para a vocação (curandeiro usa o set do mago).
func pecas_ouro(vocacao: String) -> Array:
	return PECAS_OURO.get("mago" if vocacao == "curandeiro" else vocacao, PECAS_OURO["guerreiro"])


## XP total para chegar ao nível (fórmula do Tibia).
func xp_para_nivel(nivel: int) -> int:
	if nivel <= 1:
		return 0
	var l := float(nivel)
	return int(round((50.0 / 3.0) * (l * l * l - 6.0 * l * l + 17.0 * l - 12.0)))


func nivel_para_xp(xp: int) -> int:
	var nivel := 1
	while xp >= xp_para_nivel(nivel + 1):
		nivel += 1
	return nivel


## ------------------------------------------------------------------ raridade
## Régua de cores dos itens: branco < verde < azul < roxo < laranja < dourado.
## Dourado: só o Rei Dourado (boss diário no trono da Ilha Gélida).
## Continente (ilha 1): branco, verde e azul. Ilha Esquecida (ilha 2): verde, azul e roxo.
## Ilha Gélida (ilha 3): roxo e laranja.
const RARIDADES := [
	{"nome": "Comum", "cor": Color(0.85, 0.85, 0.85)},
	{"nome": "Incomum", "cor": Color(0.35, 0.9, 0.35)},
	{"nome": "Raro", "cor": Color(0.35, 0.6, 1.0)},
	{"nome": "Épico", "cor": Color(0.75, 0.4, 1.0)},
	{"nome": "Lendário", "cor": Color(1.0, 0.6, 0.2)},
	{"nome": "Dourado", "cor": Color(1.0, 0.86, 0.2)},
	{"nome": "Mítico", "cor": Color(0.95, 0.18, 0.28)},
]
const RARIDADE_ITEM := {
	# verde
	"elmo_barbaro": 1, "armadura_barbaro": 1, "calca_barbaro": 1, "botas_barbaro": 1, "capa_barbaro": 1, "escudo_barbaro": 1,
	"capuz_cacador": 1, "gibao_cacador": 1, "calca_cacador": 1, "botas_cacador": 1, "capa_cacador": 1, "chapeu_mago": 1,
	"manto_mago": 1, "calca_mago": 1, "botas_mago": 1, "capa_mago": 1, "machado_troll": 1, "martelo_guerra": 1,
	"machado_barbaro": 1, "arco_longo": 1, "arco_espectral": 1, "cajado_runico": 1,
	# azul (guardados no fim: Cinzas, necromante e bruxa, fora do jogo até a próxima ilha)
	"capuz_sombrio": 2, "armadura_sombria": 2, "calca_sombria": 2, "botas_sombrias": 2, "capa_sombria": 2, "escudo_sombrio": 2,
	"elmo_escamas": 2, "armadura_escamas": 2, "calca_escamas": 2, "botas_escamas": 2, "capa_escamas": 2, "capuz_druida": 2,
	"manto_druida": 2, "calca_druida": 2, "botas_druida": 2, "capa_druida": 2, "espada_sombria": 2, "martelo_sombrio": 2,
	"arco_elfico": 2, "arco_sombrio": 2, "cajado_druida": 2, "lamina_cinzas": 2, "arco_cinzas": 2, "cajado_cinzas": 2,
	"escudo_cinzas": 2, "elmo_cinzas": 2, "armadura_cinzas": 2, "calca_cinzas": 2, "botas_cinzas": 2, "capa_cinzas": 2,
	"capuz_necromante": 2, "manto_necromante": 2, "cajado_necromante": 2, "chapeu_bruxa": 2, "manto_bruxa": 2, "cajado_bruxa": 2,
	# roxo
	"elmo_draconico": 3, "armadura_draconica": 3, "calca_draconica": 3, "botas_draconicas": 3, "capa_draconica": 3, "escudo_draconico": 3,
	"elmo_vento": 3, "armadura_vento": 3, "calca_vento": 3, "botas_vento": 3, "capa_vento": 3, "chapeu_arcano": 3,
	"manto_arcano": 3, "calca_arcana": 3, "botas_arcanas": 3, "capa_arcana": 3, "espada_draconica": 3, "machado_draconico": 3,
	"martelo_draconico": 3, "arco_vento": 3, "cajado_arcano": 3,
	# laranja (só na Ilha Gélida)
	"elmo_solar": 4, "armadura_solar": 4, "calca_solar": 4, "botas_solares": 4, "escudo_solar": 4, "capa_solar": 4,
	"espada_solar": 4, "machado_solar": 4, "martelo_solar": 4,
	"elmo_fenix": 4, "armadura_fenix": 4, "calca_fenix": 4, "botas_fenix": 4, "capa_fenix": 4, "arco_fenix": 4,
	"chapeu_astral": 4, "manto_astral": 4, "calca_astral": 4, "botas_astrais": 4, "capa_astral": 4, "cajado_astral": 4,
	# dourado (só o Rei Dourado, boss diário)
	"coroa_dourada": 5, "armadura_real": 5, "calca_real": 5, "botas_reais": 5, "escudo_real": 5, "capa_real": 5, "espada_real": 5, "machado_real": 5, "martelo_real": 5, "capuz_falcao": 5, "gibao_falcao": 5, "calca_falcao": 5, "botas_falcao": 5, "capa_falcao": 5, "arco_falcao": 5, "aureola_sol": 5, "manto_sol": 5, "calca_sol": 5, "botas_sol": 5, "capa_sol": 5, "cajado_sol": 5,
	# mítico carmesim (só fragmentos do Demônio das Cinzas, boss 500)
	"elmo_infernal": 6, "armadura_infernal": 6, "calca_infernal": 6, "botas_infernais": 6, "escudo_infernal": 6, "capa_infernal": 6, "espada_infernal": 6, "machado_infernal": 6, "martelo_infernal": 6, "capuz_corvo": 6, "gibao_corvo": 6, "calca_corvo": 6, "botas_corvo": 6, "capa_corvo": 6, "arco_corvo": 6, "coroa_abismo": 6, "manto_abismo": 6, "calca_abismo": 6, "botas_abismo": 6, "capa_abismo": 6, "cajado_abismo": 6,
	# branco (comum) = tudo que não está aqui
}


## 0 = branco (comum) ... 4 = laranja (lendário). Itens sem slot são sempre brancos.
func raridade(id: String) -> int:
	return int(RARIDADE_ITEM.get(base_item(id), 0))


# ---------------------------------------------------------------- forja
## Todo monstro pode deixar minério de ferro; desmanchar equipamento no ferreiro dá moedas de forja.
## Forjar põe uma estrela no item: cada estrela +10% em todos os atributos.
## Máximo de estrelas pela cor: branco 1, verde 2, azul 3, roxo 4, laranja 5, dourado 6. Nunca falha.
## A versão forjada é outro item: "espada_ferro#1", "espada_draconica#3"...
const BONUS_ESTRELA := 0.10
const MAX_ESTRELAS := [1, 2, 3, 4, 5, 6, 7]
const DESMANCHE := [1, 3, 8, 20, 40, 80, 160]     # moedas de forja por cor (x (1 + estrelas))
## Atributos especiais (por enquanto só no set dourado). Valores em fração (0,02 = 2%).
## crítico: chance de dano ×DANO_CRITICO; roubo de vida/mana: parte do dano causado volta;
## roubo de fôlego: % do fôlego máximo por acerto; esquiva: chance de não levar o golpe.
const ATRIBUTOS_ESPECIAIS := [["critico", "crítico"], ["roubo_vida", "roubo de vida"], ["roubo_mana", "roubo de mana"],
	["roubo_folego", "roubo de fôlego"], ["esquiva", "esquiva"]]
const DANO_CRITICO := 1.5
const MAX_CRITICO := 0.3
const MAX_ESQUIVA := 0.15
const ATRIBUTOS_FORJA := ["dano", "defesa", "vida_max", "regen", "magia", "mana", "regen_mana", "vel"]
const CHANCE_MINERIO := 0.45

var ITENS: Dictionary = {}


func _init() -> void:
	ITENS = ITENS_BASE.duplicate(true)
	for id in ITENS_BASE:
		if ITENS_BASE[id].has("slot") and id != "punhos":
			for n in range(1, max_estrelas(id) + 1):
				ITENS["%s#%d" % [id, n]] = _versao_forjada(id, n)


func _versao_forjada(id: String, n: int) -> Dictionary:
	var it: Dictionary = ITENS_BASE[id].duplicate(true)
	var mult := 1.0 + BONUS_ESTRELA * n
	for k in ATRIBUTOS_FORJA:
		if not it.has(k):
			continue
		if typeof(it[k]) == TYPE_INT:
			if int(it[k]) > 0:
				it[k] = maxi(int(it[k]) + n, int(round(int(it[k]) * mult)))
		else:
			it[k] = float(it[k]) * mult
	it["nome"] = "%s %s" % [ITENS_BASE[id]["nome"], "★".repeat(n)]
	it["forjado"] = true
	it["base"] = id
	it["estrelas"] = n
	return it


## "espada_ferro#2" -> "espada_ferro"
func base_item(id: String) -> String:
	return id.get_slice("#", 0)


func estrelas(id: String) -> int:
	return int(id.get_slice("#", 1)) if "#" in id else 0


func max_estrelas(id: String) -> int:
	return MAX_ESTRELAS[clampi(raridade(id), 0, MAX_ESTRELAS.size() - 1)]


## Id do item com uma estrela a mais, ou "" se já está no máximo.
func proxima_forja(id: String) -> String:
	var n := estrelas(id) + 1
	if not equipavel(id) or base_item(id) == "punhos" or n > max_estrelas(id):
		return ""
	return "%s#%d" % [base_item(id), n]


## Custo da próxima estrela: [minério de ferro, moedas de forja].
func custo_forja(id: String) -> Array:
	var n := estrelas(id) + 1
	var r := raridade(id) + 1
	return [10 * n * r, 4 * n * r]


## Moedas de forja ao desmanchar um equipamento.
func valor_desmanche(id: String) -> int:
	return DESMANCHE[clampi(raridade(id), 0, DESMANCHE.size() - 1)] * (1 + estrelas(id))


func cor_raridade(id: String) -> Color:
	return RARIDADES[raridade(id)]["cor"]


func nome_raridade(id: String) -> String:
	return RARIDADES[raridade(id)]["nome"]


func nome_item(id: String) -> String:
	if ITENS.has(id):
		return ITENS[id]["nome"]
	return id


## De qual vocação é uma peça (pelos atributos): "guerreiro", "arqueiro", "mago" ou "" (arma ou sem atributos).
## Mago e curandeiro usam as mesmas peças ("mago").
## Botas: as do guerreiro têm muita vida para pouca velocidade; as do arqueiro, o contrário.
## Peça de equipamento sorteada dessa raridade que serve para a vocação (prêmio dos bosses).
func peca_aleatoria(rar: int, vocacao: String) -> String:
	var fam := "mago" if vocacao == "curandeiro" else vocacao
	var armas := {"guerreiro": ["espada", "machado", "clava"], "arqueiro": ["arco"], "mago": ["cajado"]}
	var lista: Array = []
	for id in ITENS_BASE.keys():
		if int(RARIDADE_ITEM.get(id, -1)) != rar or ITENS_BASE[id].get("guardado", false) or not equipavel(id):
			continue
		var it: Dictionary = ITENS_BASE[id]
		if String(it.get("slot", "")) == "arma":
			if String(it.get("classe", "")) in armas.get(fam, []):
				lista.append(id)
		elif familia_item(id) == fam:
			lista.append(id)
	if lista.is_empty():
		return ""
	return lista[randi() % lista.size()]


func familia_item(id: String) -> String:
	if not ITENS.has(id):
		return ""
	var it: Dictionary = ITENS[id]
	var slot := String(it.get("slot", ""))
	if slot == "" or slot == "arma":
		return ""
	if slot == "escudo":
		return "guerreiro"
	var df := float(it.get("defesa", 0))
	var vi := float(it.get("vida_max", 0))
	var ma := float(it.get("mana", 0))
	var ve := float(it.get("vel", 0))
	if float(it.get("magia", 0)) > 0.0 or (df <= 0.0 and vi <= 0.0 and ma > 0.0):
		return "mago"
	if ma > 0.0:
		return "arqueiro"
	if float(it.get("regen", 0)) > 0.0:
		return "guerreiro"
	if ve > 0.0:
		return "guerreiro" if vi / ve > 300.0 else "arqueiro"
	return "guerreiro" if df > 0.0 or vi > 0.0 else ""


func familia_vocacao(voc_id: String) -> String:
	return "mago" if voc_id in ["mago", "curandeiro"] else voc_id


func equipavel(id: String) -> bool:
	return ITENS.has(id) and ITENS[id].has("slot")


## Texto curto com os atributos do item, para a mochila.
func resumo_item(id: String) -> String:
	var item: Dictionary = ITENS[id]
	var partes: Array = []
	for par in ATRIBUTOS_ESPECIAIS:
		if float(item.get(par[0], 0.0)) > 0.0:
			partes.append("%s %s%%" % [par[1], str(snappedf(float(item[par[0]]) * 100.0, 0.1)).trim_suffix(".0")])
	if item.get("dano", 0) > 0:
		partes.append("ataque %d" % item["dano"])
	if item.get("defesa", 0) > 0:
		partes.append("defesa %d" % item["defesa"])
	if item.get("vida_max", 0) > 0:
		partes.append("vida +%d" % item["vida_max"])
	if item.get("regen", 0.0) > 0.0:
		partes.append("regen %.1f/s" % item["regen"])
	if item.get("magia", 0) > 0:
		partes.append("magia %d" % item["magia"])
	if item.get("mana", 0) > 0:
		partes.append("mana +%d" % item["mana"])
	if item.get("regen_mana", 0.0) > 0.0:
		partes.append("regen mana %.1f/s" % item["regen_mana"])
	if item.get("vel", 0.0) > 0.0:
		partes.append("veloc. +%d%%" % int(round(item["vel"] * 100)))
	if item.has("fome"):
		partes.append("fome +%d" % item["fome"])
	if item.has("vida"):
		partes.append("vida +%d" % item["vida"])
	if item.has("classe") and item["classe"] in DUAS_MAOS:
		partes.append("duas mãos")
	return ", ".join(partes)


## Tentativas (acertos, ou mana gasta para magia) para passar do nível de skill atual.
func tentativas_skill(skill: String, nivel_skill: int) -> int:
	var base := 30.0 * pow(1.12, nivel_skill - SKILL_INICIAL)
	if skill == "magia":
		base *= 4.0  # magia conta mana gasta, não acertos
	return int(ceil(base))


func bonus_skill(nivel_skill: int) -> float:
	return 1.0 + (nivel_skill - SKILL_INICIAL) * 0.03


## Preço de venda de um item (o mercador compra por isso e vende por PRECO_COMPRA x mais).
const PRECO_COMPRA := 2.5


func preco(id: String) -> int:
	var item: Dictionary = ITENS[id]
	if item.has("preco"):
		return int(item["preco"])
	match String(item["tipo"]):
		"comida":
			return 2 + int(item.get("fome", 0)) / 6
		"pocao":
			return 20
	var valor := 10.0
	valor += float(item.get("dano", 0)) * 9.0
	valor += float(item.get("defesa", 0)) * 10.0
	valor += float(item.get("magia", 0)) * 9.0
	valor += float(item.get("vida_max", 0)) * 1.6
	valor += float(item.get("mana", 0)) * 1.2
	valor += float(item.get("regen", 0.0)) * 50.0
	valor += float(item.get("regen_mana", 0.0)) * 60.0
	valor += float(item.get("vel", 0.0)) * 500.0
	if item.has("slot"):
		valor *= float(MULT_VENDA_RARIDADE.get(raridade(id), 1.0))
	return int(round(valor))


## Laranja e dourado valem mais no NPC (dono, 11/12): antes eram só ~1,4× o roxo.
const MULT_VENDA_RARIDADE := {4: 3.0, 5: 4.0, 6: 6.0}
## Itens que o NPC não compra (o dono vendeu fragmento dourado sem querer).
const NAO_VENDE := ["fragmento_dourado", "fragmento_carmesim"]


func pode_vender(id: String) -> bool:
	return id != "moedas" and not NAO_VENDE.has(base_item(id))


## O que o mercador vende (id -> preço).
const LOJA := {
	"mercador": ["pocao_vida", "pocao_mana", "carne", "frutas", "machado_lenhador", "vara_pesca", "clava_madeira", "arco_curto", "cajado_aprendiz", "escudo_madeira"],
	"pescador": ["vara_pesca", "peixe", "truta"],
}


func preco_compra(id: String) -> int:
	return maxi(2, int(round(preco(id) * PRECO_COMPRA)))


## Tarefas automáticas: todo monstro tem uma tarefa sem precisar pegar com NPC.
## Etapas: 25, 50, 100, 250, 500, 1000, 2000, 5000, 10000 e depois 20 mil, 50 mil, 100 mil... para sempre.
## Ao completar uma etapa: XP = (abates da etapa) x (XP do monstro) x PERCENTUAL_TASK.
const ETAPAS_TASK := [25, 50, 100, 250, 500, 1000, 2000, 5000, 10000]
const PERCENTUAL_TASK := 0.20

## Nível da hunt por monstro (dono 11/12): libera com o total de abates daquele monstro.
## Monstro mais forte e um pouco mais de monstros (até umas 20–25 por lurada), sem encher demais para não travar.
## Meta do bot Fácil ~5kk/h, Médio ~7kk/h (+40%), Difícil ~10kk/h (+100%). Medido 11/12 (tests/hunt_nivel.gd):
## a maior parte do ganho vem de ter mais monstros por lurada (menos tempo andando); o resto do XP a mais.
## qtd = monstros a mais por spawn (0,5 = metade dos spawns ganha um irmão). raro = multiplica a chance de equipamento e fragmento.
const NIVEIS_HUNT := [
	{"nome": "Fácil", "abates": 0, "vida": 1.0, "dano": 1.0, "xp": 1.0, "qtd": 0.0, "raro": 1.0, "cor": Color(0.6, 0.9, 0.6)},
	{"nome": "Médio", "abates": 2500, "vida": 1.15, "dano": 1.15, "xp": 1.15, "qtd": 0.25, "raro": 1.1, "cor": Color(1.0, 0.8, 0.35)},
	{"nome": "Difícil", "abates": 50000, "vida": 1.3, "dano": 1.3, "xp": 1.35, "qtd": 0.5, "raro": 1.25, "cor": Color(1.0, 0.4, 0.3)},
]


func etapa_task(indice: int) -> int:
	if indice < ETAPAS_TASK.size():
		return ETAPAS_TASK[indice]
	# depois de 10 mil: 20 mil, 50 mil, 100 mil, 200 mil, 500 mil...
	var extra := indice - ETAPAS_TASK.size()
	var base := 10000 * int(pow(10, extra / 3))
	match extra % 3:
		0:
			return base * 2
		1:
			return base * 5
	return base * 10


## Abates somados de todas as etapas já fechadas (para liberar o nível da hunt).
func abates_ate_etapa(etapa: int) -> int:
	var total := 0
	for i in etapa:
		total += etapa_task(i)
	return total


func premio_task(tipo: String, indice: int) -> int:
	return int(round(etapa_task(indice) * int(INIMIGOS[tipo]["xp"]) * PERCENTUAL_TASK))


## Barco para a Ilha Esquecida.
const PRECO_BARCO_IDA := 1000
const PRECO_BARCO_VOLTA := 100
const PRECO_BARCO_ILHA3 := 3000   # para a Ilha Gélida
const PRECO_BARCO_PE := 6000      # para Pernambuco (Brasil)
const PRECO_BARCO_BA := 10000     # para a Bahia (Salvador)
const PRECO_BARCO_MG := 20000     # para Minas Gerais (barco até Salvador e carroça até Belo Horizonte)
## Destinos do barqueiro: nome, onde chega.
const DESTINOS_BARCO := {"porto": "Porto", "ilha": "Ilha Esquecida", "ilha3": "Ilha Gélida", "pe": "Pernambuco (Brasil)", "ba": "Salvador, Bahia (Brasil)", "mg": "Belo Horizonte, Minas (Brasil)"}
