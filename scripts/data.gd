extends Node
## Tabelas do jogo: itens, inimigos e fórmula de XP.
## Para balancear o jogo, quase tudo se ajusta aqui.

# Penalidade de morte (estilo Tibia antigo)
const PERDA_XP_MORTE := 0.10        # perde 10% de toda a XP
const CHANCE_PERDER_EQUIPADO := 0.10 # cada item equipado tem 10% de chance de cair

const ITENS := {
	"punhos": {"nome": "Punhos", "tipo": "arma", "dano": 0, "cor": Color(0.8, 0.7, 0.6)},
	"espada_curta": {"nome": "Espada curta", "tipo": "arma", "dano": 3, "cor": Color(0.7, 0.7, 0.75)},
	"espada_ferro": {"nome": "Espada de ferro", "tipo": "arma", "dano": 7, "cor": Color(0.8, 0.82, 0.88)},
	"machado_troll": {"nome": "Machado do troll", "tipo": "arma", "dano": 12, "cor": Color(0.55, 0.6, 0.45)},
	"lamina_cinzas": {"nome": "Lâmina das Cinzas", "tipo": "arma", "dano": 20, "cor": Color(0.95, 0.5, 0.25)},
	"armadura_couro": {"nome": "Armadura de couro", "tipo": "armadura", "defesa": 3, "cor": Color(0.55, 0.38, 0.22)},
	"armadura_ferro": {"nome": "Armadura de ferro", "tipo": "armadura", "defesa": 7, "cor": Color(0.7, 0.72, 0.78)},
	"carne": {"nome": "Carne", "tipo": "comida", "fome": 30, "sede": 0, "cor": Color(0.75, 0.3, 0.3)},
	"frutas": {"nome": "Frutas silvestres", "tipo": "comida", "fome": 12, "sede": 8, "cor": Color(0.7, 0.2, 0.5)},
	"pocao_vida": {"nome": "Poção de vida", "tipo": "pocao", "vida": 70, "cor": Color(0.9, 0.2, 0.2)},
	"pocao_mana": {"nome": "Poção de mana", "tipo": "pocao", "mana": 50, "cor": Color(0.3, 0.4, 0.95)},
	"moedas": {"nome": "Moedas de prata", "tipo": "valor", "cor": Color(0.85, 0.85, 0.9)},
	"osso": {"nome": "Osso", "tipo": "material", "cor": Color(0.9, 0.88, 0.8)},
	"cinza_guardiao": {"nome": "Cinza do Guardião", "tipo": "material", "cor": Color(1.0, 0.6, 0.3)},
}

# loot: [id, chance, mínimo, máximo]
const INIMIGOS := {
	"lobo": {
		"nome": "Lobo", "vida": 32, "dano": 8, "vel": 150.0, "raio": 13.0,
		"xp": 18, "aggro": 270.0, "alcance": 26.0, "preparo": 0.38, "recarga": 1.1,
		"forma": "triangulo", "cor": Color(0.55, 0.55, 0.58),
		"loot": [["carne", 0.7, 1, 2], ["osso", 0.3, 1, 1]],
	},
	"esqueleto": {
		"nome": "Esqueleto", "vida": 58, "dano": 13, "vel": 95.0, "raio": 14.0,
		"xp": 40, "aggro": 240.0, "alcance": 32.0, "preparo": 0.5, "recarga": 1.3,
		"forma": "quadrado", "cor": Color(0.85, 0.83, 0.74),
		"loot": [["moedas", 0.8, 2, 9], ["osso", 0.6, 1, 2], ["pocao_vida", 0.15, 1, 1], ["espada_ferro", 0.06, 1, 1]],
	},
	"espectro": {
		"nome": "Espectro", "vida": 85, "dano": 19, "vel": 125.0, "raio": 15.0,
		"xp": 75, "aggro": 300.0, "alcance": 34.0, "preparo": 0.45, "recarga": 1.2,
		"forma": "losango", "cor": Color(0.55, 0.7, 0.9),
		"loot": [["pocao_mana", 0.3, 1, 1], ["moedas", 0.7, 5, 15], ["armadura_couro", 0.08, 1, 1]],
	},
	"troll": {
		"nome": "Troll", "vida": 150, "dano": 28, "vel": 70.0, "raio": 23.0,
		"xp": 110, "aggro": 230.0, "alcance": 40.0, "preparo": 0.8, "recarga": 1.8,
		"forma": "circulo", "cor": Color(0.42, 0.5, 0.36),
		"loot": [["carne", 0.8, 1, 3], ["moedas", 0.6, 5, 20], ["armadura_couro", 0.15, 1, 1], ["machado_troll", 0.08, 1, 1]],
	},
	"guardiao": {
		"nome": "Guardião das Cinzas", "vida": 1100, "dano": 38, "vel": 85.0, "raio": 40.0,
		"xp": 1500, "aggro": 420.0, "alcance": 52.0, "preparo": 0.9, "recarga": 1.4,
		"forma": "hexagono", "cor": Color(0.75, 0.32, 0.2), "chefe": true,
		"loot": [["lamina_cinzas", 1.0, 1, 1], ["armadura_ferro", 1.0, 1, 1], ["cinza_guardiao", 1.0, 1, 1], ["pocao_vida", 1.0, 3, 3]],
	},
}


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


func nome_item(id: String) -> String:
	if ITENS.has(id):
		return ITENS[id]["nome"]
	return id
