extends Node2D
## Gera e desenha o mundo: chão, lagos, mar, montanhas, estradas, árvores, rochas e limites.
##
## Regiões (x, y em pixels):
##  - Mapa original 0–6000 x 3000–9000: sul verde e seguro, norte cinza e nevado.
##  - Terras Sombrias 0–6000 x 0–3000: escuras, monstros fortes, Guardiões.
##  - Leste 6000–10800 x 3000–9000: Bosque Antigo (pinheiros), costa de areia e mar.
##  - Montanhas 6000–10800 x 0–3000: rocha intransponível, só de enfeite.
##  - Ilha Esquecida (alto nível), além do mar, só de barco:
##      andar 0 (ILHA): selva no sul, terra queimada com hordas no norte;
##      andar de cima (ANDAR_CIMA): ruínas de pedra com monstros que atacam de longe.
##    Os andares ficam lado a lado no mapa e se ligam por ESCADAS.
##  - Ilha Gélida (ilha 3, nível mais alto), mais a leste, só de barco (ILHA3):
##      sul = planície de neve (lobos e yetis soltos); oeste = geleira com hordas para lurar (até 10 mil XP);
##      leste = bosque de cristal e norte = trono do inverno, monstros fortes para matar um por um (até 20 mil XP).
##  - Brasil (BR_*), a leste da ilha 3, montado estado por estado. Cada estado é o polígono de verdade
##    (longitude, latitude) na escala BR_PX_GRAU, então quando todos existirem o mapa tem o formato do Brasil.
##    A parte do Brasil ainda não criada aparece como terra apagada (dentro do contorno) e não dá para entrar.
##    Pernambuco (pe): mangue, em faixas, uma por monstro e com o chão do bioma dele (ZONAS_PE): Capibaribe (uçá),
##    Beberibe (guaiamum), Lagoa dos Jacarés, Manguetown (homem-caranguejo) e Mangue Profundo (os dois fortes, um por um).

const TAMANHO := Vector2(106400, 83000)
const ALTURA_ANTIGA := 9000.0     # altura do mapa até a ilha 3 (continente e ilhas ficam em y < 9000)
const LARGURA_CONTINENTE := 10800.0
const ILHA := Rect2(11300, 3250, 5100, 5500)
const ANDAR_CIMA := Rect2(11300, 250, 5100, 2550)
const ILHA3 := Rect2(17400, 900, 5000, 7850)
const MEIO_ILHA3 := 19900.0      # oeste = hordas, leste = bosque de cristal
const NORTE_ILHA3 := 3600.0      # acima disso: trono do inverno
const SUL_ILHA3 := 6700.0        # abaixo disso: planície de neve
## Pares de escadas: [no andar 0, no andar de cima]
const ESCADAS := [
	[Vector2(12300, 3560), Vector2(12300, 2600)],
	[Vector2(13850, 3520), Vector2(13850, 2600)],
	[Vector2(15400, 3560), Vector2(15400, 2600)],
]

# ---------------- Brasil ----------------
const BR_ORIGEM := Vector2(23400, 200)   # onde fica longitude -74, latitude 5,3
const BR_LON0 := -74.0
const BR_LAT0 := 5.3
const BR_PX_GRAU := 2100.0               # pixels por grau (Pernambuco fica com ~13600 x 4500; era 1400 até 10/12)
const BR_PX_GRAU_ANTIGO := 1400.0       # escala dos saves antigos (posições no Brasil são convertidas)
const BR_INICIO := 23300.0               # daqui para a direita (ou abaixo de ALTURA_ANTIGA) é a área do Brasil
## Contorno do Brasil (longitude, latitude), simplificado. Só para o desenho e o mapa.
const CONTORNO_BRASIL := [
	[-51.6, 4.4], [-51.0, 3.5], [-50.0, 1.8], [-49.9, 0.0], [-48.4, -1.0], [-46.0, -1.0], [-44.3, -2.5],
	[-41.8, -2.8], [-39.0, -3.3], [-37.2, -4.8], [-35.2, -5.2], [-34.8, -7.1], [-34.9, -8.1], [-35.7, -9.6],
	[-37.0, -11.0], [-37.3525, -11.47], [-38.5, -13.0], [-39.0, -15.0], [-39.2, -17.7], [-39.371, -18.35], [-39.7, -19.6], [-41.0, -22.0], [-42.0, -23.0],
	[-44.5, -23.2], [-46.5, -24.1], [-48.0, -25.3], [-48.6, -26.5], [-48.8, -28.5], [-50.0, -30.0], [-51.2, -31.8],
	[-52.8, -33.7], [-53.5, -33.6], [-53.4, -32.5], [-55.6, -30.8], [-57.6, -30.2], [-55.7, -28.0], [-53.8, -27.1],
	[-54.6, -25.6], [-54.3, -24.0], [-55.6, -22.6], [-57.9, -22.1], [-57.6, -19.0], [-58.1, -17.5], [-60.2, -16.3],
	[-60.3, -13.5], [-62.2, -12.9], [-65.4, -10.9], [-66.6, -9.9], [-69.6, -10.9], [-70.6, -11.0], [-70.5, -9.5],
	[-72.2, -10.0], [-73.2, -9.4], [-74.0, -7.5], [-73.0, -5.0], [-70.0, -4.2], [-69.9, -1.0], [-69.4, 1.1],
	[-66.8, 1.2], [-65.5, 0.7], [-64.0, 2.0], [-64.8, 4.0], [-63.0, 3.8], [-60.6, 5.2], [-59.9, 4.0], [-59.6, 2.0],
	[-58.0, 1.5], [-56.0, 1.9], [-54.0, 2.2], [-52.5, 2.5],
]
## Estados já criados: nome, bioma e contorno (longitude, latitude). A costa de um estado usa os mesmos
## pontos do CONTORNO_BRASIL (senão sobra uma faixa de mar ou de terra apagada entre os dois).
const ESTADOS := {
	"pe": {"nome": "Pernambuco", "bioma": "mangue", "contorno": [
		[-34.845, -7.55], [-35.6, -7.4], [-36.5, -7.85], [-37.2, -7.95], [-37.6, -7.4], [-38.6, -7.3], [-39.6, -7.4],
		[-40.6, -7.4], [-41.2, -7.6], [-41.35, -8.3], [-40.9, -8.9], [-40.4, -9.45], [-39.7, -9.3], [-38.9, -9.0],
		[-38.2, -9.3], [-37.5, -9.2], [-36.6, -9.3], [-35.9, -9.0], [-35.33, -8.9], [-34.9, -8.1]]},
	# Bahia: a divisa com Pernambuco usa os MESMOS pontos do contorno de Pernambuco (ali não há parede, dá para
	# atravessar a pé); a costa usa os pontos do CONTORNO_BRASIL.
	"ba": {"nome": "Bahia", "bioma": "sertão", "contorno": [
		[-40.9, -8.9], [-40.4, -9.45], [-39.7, -9.3], [-38.9, -9.0], [-38.2, -9.3],
		[-38.05, -9.7], [-38.25, -10.25], [-37.85, -10.75], [-37.7, -11.3], [-37.3525, -11.47],
		[-38.5, -13.0], [-39.0, -15.0], [-39.2, -17.7], [-39.371, -18.35],
		[-40.2, -17.95], [-40.3, -17.2], [-39.9, -16.0], [-41.2, -15.9], [-42.4, -15.2], [-43.0, -14.75], [-43.9, -14.6],
		[-44.4, -14.3], [-45.0, -14.8], [-45.9, -15.05], [-46.3, -14.2], [-46.0, -13.2], [-46.4, -12.3], [-46.6, -11.3],
		[-46.2, -10.4], [-45.5, -10.3], [-44.6, -10.1], [-43.8, -9.7], [-43.0, -9.4], [-42.2, -9.15], [-41.4, -9.0]]},
	# Minas Gerais (12/12, nível 500): a divisa com a Bahia usa os MESMOS pontos do contorno da Bahia (sem parede);
	# não tem mar. Depois: Espírito Santo, Rio, São Paulo e Goiás (ainda terra apagada, com parede).
	"mg": {"nome": "Minas Gerais", "bioma": "serras", "contorno": [
		[-45.9, -15.05], [-45.0, -14.8], [-44.4, -14.3], [-43.9, -14.6], [-43.0, -14.75], [-42.4, -15.2], [-41.2, -15.9],
		[-39.9, -16.0], [-40.3, -17.2], [-40.2, -17.95],
		[-40.85, -18.25], [-41.0, -19.0], [-41.2, -19.7], [-41.75, -20.25], [-41.9, -20.8],
		[-42.3, -21.25], [-42.9, -21.6], [-43.5, -22.0], [-44.2, -22.35], [-44.75, -22.65],
		[-45.5, -22.75], [-46.3, -22.9], [-46.6, -22.3], [-46.8, -21.7], [-47.1, -21.1], [-47.4, -20.6], [-48.0, -20.25],
		[-48.9, -20.05], [-49.8, -20.0], [-50.6, -19.95], [-51.0, -19.75],
		[-50.3, -19.35], [-49.6, -18.75], [-48.9, -18.4], [-48.2, -18.3], [-47.5, -17.6], [-47.3, -16.9], [-47.4, -16.1],
		[-46.9, -15.5], [-46.3, -15.3]]},
}
## Pernambuco em faixas (longitude), uma por monstro, cada uma com o chão do bioma dela. Entre elas fica uma faixa
## sem monstros ("trilha", "Mangue Aberto", 0,3 grau) só para não misturar; sem árvores a mais (pedido do dono).
## Leste → oeste, do mais fraco ao mais forte. [id, longitude oeste, longitude leste, nome]
const ZONAS_PE := [
	["capibaribe", -36.5, -35.6, "Mangue do Capibaribe"],   # hordas de caranguejo-uçá
	["beberibe", -37.7, -36.8, "Lamaçal do Beberibe"],      # hordas de guaiamum
	["jacare", -38.9, -38.0, "Lagoa dos Jacarés"],          # hordas de jacaré-de-papo-amarelo
	["manguetown", -40.1, -39.2, "Manguetown"],             # hordas de homem-caranguejo
	["fundo", -41.5, -40.4, "Mangue Profundo"],             # um por um: Perna Cabeluda (norte) e Caranguejo-rei (sul)
]
const PE_RECIFE_LON := -35.6      # a leste disso: acampamento do Recife e praia (sem monstros)
const PE_FUNDO_NORTE := -8.1      # Mangue Profundo: acima dessa latitude, Mata da Perna Cabeluda
const PE_FUNDO_SUL := -8.4        # abaixo dessa, Toca do Caranguejo-rei; no meio, trilha
const RECIFE := BR_ORIGEM + Vector2((-35.3 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 8.12) * BR_PX_GRAU)

## Bahia: cada parte com monstros é uma caixa (longitude oeste, leste, latitude norte, sul) com um monstro só.
## Entre as caixas fica terra aberta sem monstros (trilhas). Corpo a corpo (hordas para lurar) e de longe
## (um por um) nunca na mesma parte; as caixas de longe ficam longe das de corpo a corpo.
## Caixas encostadas no mar ou na borda do estado passam da borda (a folga só conta contra as trilhas).
## [id, lon oeste, lon leste, lat norte, lat sul, nome]
const ZONAS_BA := [
	["raso", -39.6, -37.5, -9.6, -10.9, "Raso da Catarina"],              # hordas de bode-do-sertão (17 mil)
	["cangaco", -41.4, -39.9, -10.1, -11.5, "Terra do Cangaço"],          # hordas de cangaceiro assombrado (19,5 mil)
	["francisco", -43.9, -42.5, -10.9, -13.2, "Barrancas do São Francisco"],  # hordas de carranca viva (25 mil)
	["cerrado", -47.0, -44.6, -11.0, -13.8, "Chapadões do Oeste"],        # hordas de lobo-guará (22 mil)
	["chapada", -42.2, -40.8, -11.9, -13.7, "Chapada Diamantina"],        # de longe: garimpeiro maldito (40 mil)
	["mata", -41.2, -38.5, -14.6, -16.1, "Mata Atlântica"],               # de longe: Curupira (50 mil)
	["descobrimento", -41.0, -38.5, -16.6, -19.0, "Costa do Descobrimento"],  # de longe: Caipora (60 mil)
]
const BA_LONGE := ["chapada", "mata", "descobrimento"]   # partes com monstros que atacam de longe
const SALVADOR := BR_ORIGEM + Vector2((-38.62 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 12.75) * BR_PX_GRAU)
const JUAZEIRO := BR_ORIGEM + Vector2((-40.5 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 9.68) * BR_PX_GRAU)
const BARREIRAS := BR_ORIGEM + Vector2((-44.25 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 12.3) * BR_PX_GRAU)
## Rio São Francisco dentro da Bahia (longitude, latitude), de Carinhanha até a divisa com Pernambuco em Juazeiro.
## Passa pelo lago de Sobradinho. É água rasa: dá para atravessar andando, mais devagar.
const RIO_SF := [[-43.85, -14.5], [-43.45, -13.3], [-43.25, -12.2], [-43.15, -11.2], [-42.7, -10.6], [-42.2, -10.15],
	[-41.6, -9.85], [-41.0, -9.55], [-40.55, -9.43]]
const SOBRADINHO := [-41.75, -9.85, 0.42, 0.2]   # lago: centro (lon, lat), meia largura, meia altura (graus)

## Minas Gerais (12/12, nível 500+): como a Bahia, cada parte com monstros é uma caixa com um monstro só.
## Teto: lurar > 25 mil e ≤ 45 mil XP; um por um > 60 mil e ≤ 110 mil (nunca mais fraco que a Bahia).
## [id, lon oeste, lon leste, lat norte, lat sul, nome]
const ZONAS_MG := [
	["triangulo", -50.3, -48.85, -18.55, -19.9, "Triângulo Mineiro"],        # hordas de tatu-de-ferro (30 mil)
	["mata_mg", -42.95, -41.95, -19.6, -21.45, "Zona da Mata"],             # hordas de onça-pintada (34 mil)
	["quadrilatero", -44.7, -43.25, -20.45, -21.6, "Quadrilátero Ferrífero"], # hordas de minerador assombrado (38 mil)
	["sul_mg", -46.6, -44.4, -21.85, -22.75, "Sul de Minas"],               # hordas de mula sem cabeça (42 mil)
	["espinhaco", -44.3, -42.95, -17.4, -19.0, "Serra do Espinhaço"],       # de longe: Saci (80 mil)
	["veredas", -46.7, -45.2, -15.7, -17.0, "Grande Sertão: Veredas"],      # de longe: alma penada (95 mil)
	["jequitinhonha", -42.4, -40.9, -16.4, -17.5, "Vale do Jequitinhonha"], # de longe: Pisadeira (110 mil)
]
const MG_LONGE := ["espinhaco", "veredas", "jequitinhonha"]   # partes com monstros que atacam de longe
const BELO_HORIZONTE := BR_ORIGEM + Vector2((-43.94 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 19.92) * BR_PX_GRAU)
const MONTES_CLAROS := BR_ORIGEM + Vector2((-43.86 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 16.73) * BR_PX_GRAU)
const UBERLANDIA := BR_ORIGEM + Vector2((-48.28 - BR_LON0) * BR_PX_GRAU, (BR_LAT0 + 18.92) * BR_PX_GRAU)
## Acampamentos de Minas e o raio onde não há monstros.
const VILAS_MG := [["belo_horizonte", BELO_HORIZONTE, 1000.0], ["montes_claros", MONTES_CLAROS, 900.0], ["uberlandia", UBERLANDIA, 900.0]]

const COR_TERRA_APAGADA := Color(0.16, 0.18, 0.15)   # Brasil ainda não criado
const CELULA := 80
const DESLOCAMENTO_SUL := 3000.0
const LIMITE_SOMBRIO := 3000.0
const LARGURA_ANTIGA := 6000.0   # largura do mapa original (as sementes antigas usam isso)
const INICIO_COSTA := 9350.0
const INICIO_MAR := 9800.0
const LIMITE_MAR := 10150.0      # até onde dá para entrar na água do mar
const TAM_PEDACO := 750.0
const SUB := 2                   # pixels da textura do chão por célula (2 = bordas mais finas)
const TEMPO_REBROTAR := 300.0    # árvore cortada volta em 5 minutos de jogo

var colunas := 0
var linhas := 0
var agua := PackedByteArray()     # 1 = lago/rio/mar (dá para beber e pescar)
var mar := PackedByteArray()      # 1 = mar (peixes diferentes)
var na_estrada := PackedByteArray()
var cores := PackedColorArray()
var textura_chao: ImageTexture
var arvores: Array = []           # dicionários: pos, raio, tipo, cortes, toco_ate, pedaco
var rochas: Array = []            # [pos, raio, cor]
var pos_arbustos: Array = []
var arvores_por_pedaco := {}      # Vector2i -> Array de árvores
var nos_pedaco := {}              # Vector2i -> Node2D que desenha aquele pedaço
var estradas: Array = []          # PackedVector2Array suavizadas
var pilares: Array = []           # colunas das ruínas: [pos, raio]
var contorno_brasil := PackedVector2Array()   # no mapa
var poligonos_estado := {}        # id -> PackedVector2Array (no mapa)
var caixas_estado := {}           # id -> Rect2
var rio_sf := PackedVector2Array() # rio São Francisco (Bahia), no mapa

var inicio := Vector2(3000, 8600)
var arena_chefe := Vector2(3000, 3560)
## Arenas dos Guardiões das Cinzas: a primeira guarda a passagem, as outras ficam nas Terras Sombrias.
var arenas_chefe: Array = [Vector2(3000, 3560), Vector2(1100, 1650), Vector2(4900, 520)]
## Arena dourada do Rei Dourado (boss diário), no trono do inverno da Ilha Gélida.
const ARENA_REI := Vector2(21300, 1700)
## Arenas dos bosses (11/12): fora do mapa, no mar embaixo do continente. Só se entra pelo ícone BOSS.
## Cada uma é um círculo fechado com paredes; o portal de saída fica embaixo (main.sair_arena_boss).
const ARENAS_BOSS := {
	"lobisomem_branco": Vector2(1500, 11600), "colosso_cristal": Vector2(3800, 11600),
	"anjo_caido": Vector2(6100, 11600), "dragao_dourado": Vector2(8400, 11600),
	"demonio_cinzas": Vector2(10700, 11600),
}
const RAIO_ARENA_BOSS := 900.0
const ZONA_BOSS := Rect2(400, 10400, 11400, 2400)
const PISO_BOSS := {
	"lobisomem_branco": [Color(0.3, 0.32, 0.36), Color(0.85, 0.9, 0.95)],
	"colosso_cristal": [Color(0.16, 0.22, 0.32), Color(0.35, 0.65, 1.0)],
	"anjo_caido": [Color(0.18, 0.12, 0.24), Color(0.7, 0.35, 0.95)],
	"dragao_dourado": [Color(0.3, 0.22, 0.1), Color(1.0, 0.84, 0.22)],
	"demonio_cinzas": [Color(0.2, 0.06, 0.07), Color(0.95, 0.18, 0.28)],
}


## Arena de boss onde a posição está ("" fora de todas).
func arena_boss_em(pos: Vector2) -> String:
	if not ZONA_BOSS.has_point(pos):
		return ""
	for id in ARENAS_BOSS.keys():
		if pos.distance_to(ARENAS_BOSS[id]) <= RAIO_ARENA_BOSS + 40.0:
			return id
	return ""


## Portal de saída (embaixo da arena) e onde se chega ao entrar.
func portal_boss(id: String) -> Vector2:
	return ARENAS_BOSS[id] + Vector2(0, RAIO_ARENA_BOSS - 110.0)


func entrada_boss(id: String) -> Vector2:
	return ARENAS_BOSS[id] + Vector2(0, RAIO_ARENA_BOSS - 320.0)
const RAIO_ARENA_REI := 420.0
## A ordem importa: o save guarda quais fogueiras estão acesas pela posição na lista.
## Novas fogueiras vão SEMPRE no fim.
var pontos_fogueira: Array = [
	Vector2(3000, 8480),
	Vector2(1500, 7300),
	Vector2(4450, 6700),
	Vector2(2300, 5600),
	Vector2(3900, 4900),
	Vector2(3000, 4250),
	# Terras Sombrias
	Vector2(2000, 2650),
	Vector2(4300, 1800),
	Vector2(3000, 800),
	# Leste
	Vector2(7800, 6330),   # Vila do Bosque
	Vector2(9180, 7700),   # Porto
	Vector2(7300, 4300),   # norte do bosque
	Vector2(8400, 8500),   # sul do bosque
	# Ilha Esquecida
	Vector2(13850, 8150),  # acampamento do cais
	Vector2(13850, 6150),  # meio da ilha
	Vector2(13850, 2350),  # ruínas, perto da escada do meio
	# Ilha Gélida (ilha 3)
	Vector2(19900, 8150),  # acampamento gélido
	Vector2(19900, 6250),  # meio da ilha
	Vector2(18450, 3700),  # beira da geleira
	Vector2(21350, 3700),  # beira do bosque de cristal
	Vector2(19900, 1700),  # trono do inverno
	# Brasil · Pernambuco (as fogueiras ficam nas faixas sem monstros entre as partes)
	RECIFE + Vector2(0, -190),   # acampamento do Recife
	geo(-37.85, -8.5),           # trilha Beberibe / Jacarés
	geo(-40.25, -8.45),          # trilha Manguetown / Mangue Profundo
	geo(-36.65, -8.6),           # trilha Capibaribe / Beberibe
	geo(-39.05, -8.5),           # trilha Jacarés / Manguetown
	# Brasil · Bahia (nas trilhas, fora das partes com monstros)
	SALVADOR + Vector2(0, -190),  # acampamento de Salvador
	JUAZEIRO + Vector2(0, -190),  # Juazeiro, na divisa com Pernambuco
	BARREIRAS + Vector2(0, -190), # Barreiras, no oeste
	geo(-39.75, -10.6),           # trilha Raso / Cangaço
	geo(-42.35, -12.4),           # trilha São Francisco / Chapada
	geo(-40.2, -14.2),            # trilha Chapada / Mata
	geo(-40.0, -16.35),           # trilha Mata / Descobrimento
	# Brasil · Minas Gerais (12/12; nas trilhas, fora das partes com monstros)
	BELO_HORIZONTE + Vector2(0, -190),  # Belo Horizonte
	MONTES_CLAROS + Vector2(0, -190),   # Montes Claros, no norte
	UBERLANDIA + Vector2(0, -190),      # Uberlândia, no Triângulo
	geo(-43.1, -20.0),                  # trilha Quadrilátero / Zona da Mata
	geo(-45.5, -21.1),                  # trilha do Sul de Minas
	geo(-43.6, -16.0),                  # entrada pela Bahia (norte)
	geo(-42.6, -18.2),                  # trilha Espinhaço / Jequitinhonha
]

## Vilas: casas de madeira prontas e moradores (NPCs).
var vilas: Array = [
	{"nome": "Vila Inicial", "centro": Vector2(3000, 8600),
		"casas": [Vector2(2700, 8700), Vector2(3320, 8720), Vector2(2690, 8400)],
		"npcs": [{"tipo": "mercador", "pos": Vector2(3150, 8560)}, {"tipo": "ferreiro", "pos": Vector2(2880, 8560)}, {"tipo": "treinador", "pos": Vector2(3010, 8470)}]},
	{"nome": "Vila do Bosque", "centro": Vector2(7800, 6450),
		"casas": [Vector2(7520, 6550), Vector2(8080, 6560), Vector2(7550, 6250), Vector2(8090, 6240), Vector2(7800, 6720)],
		"npcs": [{"tipo": "mercador", "pos": Vector2(7700, 6440)}, {"tipo": "ferreiro", "pos": Vector2(7900, 6440)}, {"tipo": "treinador", "pos": Vector2(7800, 6360)}]},
	{"nome": "Porto", "centro": Vector2(9200, 7800),
		"casas": [Vector2(9000, 7950), Vector2(9330, 7980)],
		"npcs": [{"tipo": "pescador", "pos": Vector2(9420, 7760)}, {"tipo": "mercador", "pos": Vector2(9050, 7760)},
			{"tipo": "barqueiro", "pos": Vector2(9640, 7640)}, {"tipo": "treinador", "pos": Vector2(9220, 7700)}]},
	{"nome": "Acampamento da Ilha", "centro": Vector2(13850, 8250),
		"casas": [Vector2(13540, 8300), Vector2(14160, 8300)],
		"npcs": [{"tipo": "barqueiro", "pos": Vector2(13850, 8400)}, {"tipo": "mercador", "pos": Vector2(14020, 8080)},
			{"tipo": "ferreiro", "pos": Vector2(13680, 8080)}, {"tipo": "treinador", "pos": Vector2(13850, 8060)}]},
	{"nome": "Acampamento Gélido", "centro": Vector2(19900, 8250),
		"casas": [Vector2(19590, 8300), Vector2(20210, 8300)],
		"npcs": [{"tipo": "barqueiro", "pos": Vector2(19900, 8400)}, {"tipo": "mercador", "pos": Vector2(20070, 8080)},
			{"tipo": "ferreiro", "pos": Vector2(19730, 8080)}, {"tipo": "treinador", "pos": Vector2(19900, 8060)}]},
	{"nome": "Recife", "centro": RECIFE,
		"casas": [RECIFE + Vector2(-310, 50), RECIFE + Vector2(310, 50)],
		"npcs": [{"tipo": "barqueiro", "pos": RECIFE + Vector2(350, 210)}, {"tipo": "mercador", "pos": RECIFE + Vector2(170, -170)},
			{"tipo": "ferreiro", "pos": RECIFE + Vector2(-170, -170)}, {"tipo": "treinador", "pos": RECIFE + Vector2(0, -230)}]},
	{"nome": "Salvador", "centro": SALVADOR,
		"casas": [SALVADOR + Vector2(-310, 50), SALVADOR + Vector2(310, 50), SALVADOR + Vector2(0, 260)],
		"npcs": [{"tipo": "barqueiro", "pos": CAIS_BA + Vector2(-40, 0)}, {"tipo": "mercador", "pos": SALVADOR + Vector2(170, -170)},
			{"tipo": "ferreiro", "pos": SALVADOR + Vector2(-170, -170)}, {"tipo": "treinador", "pos": SALVADOR + Vector2(0, -230)}]},
	{"nome": "Juazeiro", "centro": JUAZEIRO,
		"casas": [JUAZEIRO + Vector2(-300, 60), JUAZEIRO + Vector2(300, 60)],
		"npcs": [{"tipo": "mercador", "pos": JUAZEIRO + Vector2(170, -170)}, {"tipo": "ferreiro", "pos": JUAZEIRO + Vector2(-170, -170)},
			{"tipo": "treinador", "pos": JUAZEIRO + Vector2(0, -230)}]},
	{"nome": "Belo Horizonte", "centro": BELO_HORIZONTE,
		"casas": [BELO_HORIZONTE + Vector2(-310, 50), BELO_HORIZONTE + Vector2(310, 50), BELO_HORIZONTE + Vector2(0, 260)],
		"npcs": [{"tipo": "barqueiro", "pos": CAIS_MG + Vector2(-40, 0)}, {"tipo": "mercador", "pos": BELO_HORIZONTE + Vector2(170, -170)},
			{"tipo": "ferreiro", "pos": BELO_HORIZONTE + Vector2(-170, -170)}, {"tipo": "treinador", "pos": BELO_HORIZONTE + Vector2(0, -230)}]},
	{"nome": "Montes Claros", "centro": MONTES_CLAROS,
		"casas": [MONTES_CLAROS + Vector2(-300, 60), MONTES_CLAROS + Vector2(300, 60)],
		"npcs": [{"tipo": "mercador", "pos": MONTES_CLAROS + Vector2(170, -170)}, {"tipo": "ferreiro", "pos": MONTES_CLAROS + Vector2(-170, -170)},
			{"tipo": "treinador", "pos": MONTES_CLAROS + Vector2(0, -230)}]},
	{"nome": "Uberlândia", "centro": UBERLANDIA,
		"casas": [UBERLANDIA + Vector2(-300, 60), UBERLANDIA + Vector2(300, 60)],
		"npcs": [{"tipo": "mercador", "pos": UBERLANDIA + Vector2(170, -170)}, {"tipo": "ferreiro", "pos": UBERLANDIA + Vector2(-170, -170)},
			{"tipo": "treinador", "pos": UBERLANDIA + Vector2(0, -230)}]},
	{"nome": "Barreiras", "centro": BARREIRAS,
		"casas": [BARREIRAS + Vector2(-300, 60), BARREIRAS + Vector2(300, 60)],
		"npcs": [{"tipo": "mercador", "pos": BARREIRAS + Vector2(170, -170)}, {"tipo": "ferreiro", "pos": BARREIRAS + Vector2(-170, -170)},
			{"tipo": "treinador", "pos": BARREIRAS + Vector2(0, -230)}]},
]
## Onde o barco deixa o jogador.
const CAIS_PORTO := Vector2(9560, 7700)
const CAIS_ILHA := Vector2(13850, 8340)
const CAIS_ILHA3 := Vector2(19900, 8340)
const CAIS_PE := RECIFE + Vector2(180, 210)
const CAIS_BA := SALVADOR + Vector2(420, 120)
const CAIS_MG := BELO_HORIZONTE + Vector2(420, 120)   # Minas não tem mar: o barqueiro leva até Salvador e uma carroça sobe até BH

## Estradas (pontos de controle; são suavizadas na geração).
const ROTAS := [
	[Vector2(3000, 8560), Vector2(2950, 7700), Vector2(2400, 6700), Vector2(2300, 5650), Vector2(2900, 5000), Vector2(3000, 4300), Vector2(3000, 3980)],
	[Vector2(2950, 7700), Vector2(2200, 7450), Vector2(1550, 7320)],
	[Vector2(2950, 7700), Vector2(3800, 7000), Vector2(4450, 6740), Vector2(5400, 6600), Vector2(6500, 6480), Vector2(7800, 6450)],
	[Vector2(2900, 5000), Vector2(3880, 4930)],
	[Vector2(7800, 6450), Vector2(8500, 7000), Vector2(9200, 7720)],
	[Vector2(7800, 6450), Vector2(7500, 5400), Vector2(7300, 4350)],
	[Vector2(7800, 6450), Vector2(8150, 7600), Vector2(8400, 8460)],
]


# ---------------------------------------------------------------- regiões

## 0 no extremo sul, 1 no norte do mapa antigo (continua 1 nas Terras Sombrias).
func zona(pos: Vector2) -> float:
	return clampf(1.0 - (pos.y - DESLOCAMENTO_SUL) / (ALTURA_ANTIGA - DESLOCAMENTO_SUL), 0.0, 1.0)


## 0 fora das Terras Sombrias, 1 dentro (com transição depois do Guardião).
func escuridao(pos: Vector2) -> float:
	var por_y := 1.0 - smoothstep(LIMITE_SOMBRIO - 700.0, LIMITE_SOMBRIO + 350.0, pos.y)
	return por_y * (1.0 - smoothstep(LARGURA_ANTIGA - 150.0, LARGURA_ANTIGA + 250.0, pos.x))


## Profundidade dentro das Terras Sombrias: 0 na entrada, 1 no extremo norte.
func profundidade(pos: Vector2) -> float:
	return clampf(1.0 - pos.y / LIMITE_SOMBRIO, 0.0, 1.0)


func e_leste(pos: Vector2) -> bool:
	return pos.x >= LARGURA_ANTIGA and pos.x < LARGURA_CONTINENTE and pos.y >= LIMITE_SOMBRIO


func e_montanha(pos: Vector2) -> bool:
	return pos.x >= LARGURA_ANTIGA and pos.x < LARGURA_CONTINENTE and pos.y < LIMITE_SOMBRIO


func na_ilha(pos: Vector2) -> bool:
	return ILHA.grow(250.0).has_point(pos)


func no_andar_cima(pos: Vector2) -> bool:
	return ANDAR_CIMA.grow(250.0).has_point(pos)


func na_ilha3(pos: Vector2) -> bool:
	return ILHA3.grow(250.0).has_point(pos)


## Ponto no mapa de uma longitude/latitude do Brasil.
static func geo(lon: float, lat: float) -> Vector2:
	return BR_ORIGEM + Vector2((lon - BR_LON0) * BR_PX_GRAU, (BR_LAT0 - lat) * BR_PX_GRAU)


static func _poligono_geo(pontos: Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for ll in pontos:
		pts.append(geo(float(ll[0]), float(ll[1])))
	return pts


func _montar_brasil() -> void:
	contorno_brasil = _poligono_geo(CONTORNO_BRASIL)
	for id in ESTADOS.keys():
		var poly := _poligono_geo(ESTADOS[id]["contorno"])
		poligonos_estado[id] = poly
		var caixa := Rect2(poly[0], Vector2.ZERO)
		for q in poly:
			caixa = caixa.expand(q)
		caixas_estado[id] = caixa
	rio_sf = _poligono_geo(RIO_SF)


## Estado do Brasil (já criado) onde fica a posição, ou "".
func estado_em(pos: Vector2) -> String:
	if pos.x < BR_INICIO:
		return ""
	for id in caixas_estado.keys():
		if caixas_estado[id].grow(10.0).has_point(pos) and Geometry2D.is_point_in_polygon(pos, poligonos_estado[id]):
			return id
	return ""


## Distância até a borda do estado (onde fica a parede invisível com o mar e a terra não criada).
func distancia_borda_estado(pos: Vector2, id: String) -> float:
	var poly: PackedVector2Array = poligonos_estado[id]
	var menor := INF
	for k in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(pos, poly[k], poly[(k + 1) % poly.size()])
		menor = minf(menor, pos.distance_to(q))
	return menor


func no_brasil(pos: Vector2) -> bool:
	return estado_em(pos) != ""


static func lon_de(x: float) -> float:
	return BR_LON0 + (x - BR_ORIGEM.x) / BR_PX_GRAU


static func lat_de(y: float) -> float:
	return BR_LAT0 - (y - BR_ORIGEM.y) / BR_PX_GRAU


## Posição salva com a escala antiga do Brasil (1400 px por grau) → mesma longitude/latitude na escala atual.
static func converter_escala_br(pos: Vector2, escala_antiga: float) -> Vector2:
	if pos.x < BR_INICIO or escala_antiga == BR_PX_GRAU:
		return pos
	return BR_ORIGEM + (pos - BR_ORIGEM) * (BR_PX_GRAU / escala_antiga)


## Parte de Pernambuco: "recife" (acampamento e praia), uma das ZONAS_PE ("capibaribe", "beberibe", "jacare",
## "manguetown"), "perna" ou "rei" (as duas metades do Mangue Profundo) ou "trilha" (faixa sem monstros entre as partes).
func parte_pe(pos: Vector2) -> String:
	var lon := lon_de(pos.x)
	if lon > PE_RECIFE_LON:
		return "recife"
	for z in ZONAS_PE:
		if lon >= float(z[1]) and lon <= float(z[2]):
			if z[0] != "fundo":
				return z[0]
			var lat := lat_de(pos.y)
			if lat > PE_FUNDO_NORTE:
				return "perna"
			if lat < PE_FUNDO_SUL:
				return "rei"
			return "trilha"
	return "trilha"


## Distância (px) até a divisa da parte de Pernambuco onde fica o ponto (para a folga dos spawns).
func folga_parte_pe(pos: Vector2) -> float:
	var lon := lon_de(pos.x)
	for z in ZONAS_PE:
		if lon >= float(z[1]) and lon <= float(z[2]):
			var d := minf(lon - float(z[1]), float(z[2]) - lon) * BR_PX_GRAU
			if z[0] == "fundo":
				var lat := lat_de(pos.y)
				d = minf(d, (lat - PE_FUNDO_NORTE) * BR_PX_GRAU if lat > PE_FUNDO_NORTE else (PE_FUNDO_SUL - lat) * BR_PX_GRAU)
			return d
	return 0.0



## Parte da Bahia: "salvador"/"juazeiro"/"barreiras" (acampamentos), um id de ZONAS_BA ou "trilha" (terra aberta sem monstros).
func parte_ba(pos: Vector2) -> String:
	if pos.distance_to(SALVADOR) < 1500.0:
		return "salvador"
	if pos.distance_to(JUAZEIRO) < 900.0:
		return "juazeiro"
	if pos.distance_to(BARREIRAS) < 900.0:
		return "barreiras"
	var lon := lon_de(pos.x)
	var lat := lat_de(pos.y)
	for z in ZONAS_BA:
		if lon >= float(z[1]) and lon <= float(z[2]) and lat <= float(z[3]) and lat >= float(z[4]):
			return z[0]
	return "trilha"


## Retângulo (no mapa) da parte da Bahia, cortado pela caixa do estado (para sortear spawns só ali).
func caixa_parte_ba(id: String) -> Rect2:
	for z in ZONAS_BA:
		if z[0] == id:
			var a := geo(float(z[1]), float(z[3]))
			var b := geo(float(z[2]), float(z[4]))
			return Rect2(a, b - a).intersection(caixas_estado["ba"])
	return Rect2()


## Distância (px) até a divisa da parte da Bahia onde fica o ponto (bordas da caixa da parte e dos acampamentos).
func folga_parte_ba(pos: Vector2) -> float:
	var lon := lon_de(pos.x)
	var lat := lat_de(pos.y)
	for z in ZONAS_BA:
		if lon >= float(z[1]) and lon <= float(z[2]) and lat <= float(z[3]) and lat >= float(z[4]):
			var d := minf(minf(lon - float(z[1]), float(z[2]) - lon), minf(float(z[3]) - lat, lat - float(z[4]))) * BR_PX_GRAU
			for v in [[SALVADOR, 1500.0], [JUAZEIRO, 900.0], [BARREIRAS, 900.0]]:
				d = minf(d, pos.distance_to(v[0]) - float(v[1]))
			return d
	return 0.0


## Bioma da Bahia num ponto (o chão, as árvores e o nome das trilhas): "caatinga", "cerrado", "chapada", "mata" ou "vale" (beira do rio).
func bioma_ba(pos: Vector2) -> String:
	# divisas tremidas (senão os biomas viram retângulos no mapa)
	var lon0 := lon_de(pos.x)
	var lat0 := lat_de(pos.y)
	var lon := lon0 + 0.16 * sin(lat0 * 4.1 + lon0 * 1.3) + 0.06 * sin(lat0 * 13.0)
	var lat := lat0 + 0.16 * sin(lon0 * 3.7 - lat0 * 1.1) + 0.06 * sin(lon0 * 11.0)
	if (lat < -14.0 and lon > -41.3) or (lat < -12.3 and lon > -39.7):
		return "mata"
	if lon < -44.3:
		return "cerrado"
	if lon > -42.4 and lon < -40.6 and lat < -11.6 and lat > -14.0:
		return "chapada"
	if distancia_rio_sf(pos) < 0.45 * BR_PX_GRAU:
		return "vale"
	if lat < -13.6:
		return "cerrado"
	return "caatinga"


## Parte de Minas: "belo_horizonte"/"montes_claros"/"uberlandia" (acampamentos), um id de ZONAS_MG ou "trilha".
func parte_mg(pos: Vector2) -> String:
	for v in VILAS_MG:
		if pos.distance_to(v[1]) < float(v[2]):
			return v[0]
	var lon := lon_de(pos.x)
	var lat := lat_de(pos.y)
	for z in ZONAS_MG:
		if lon >= float(z[1]) and lon <= float(z[2]) and lat <= float(z[3]) and lat >= float(z[4]):
			return z[0]
	return "trilha"


func caixa_parte_mg(id: String) -> Rect2:
	for z in ZONAS_MG:
		if z[0] == id:
			var a := geo(float(z[1]), float(z[3]))
			var b := geo(float(z[2]), float(z[4]))
			return Rect2(a, b - a).intersection(caixas_estado["mg"])
	return Rect2()


## Distância (px) até a divisa da parte de Minas onde fica o ponto (bordas da caixa e dos acampamentos).
func folga_parte_mg(pos: Vector2) -> float:
	var lon := lon_de(pos.x)
	var lat := lat_de(pos.y)
	for z in ZONAS_MG:
		if lon >= float(z[1]) and lon <= float(z[2]) and lat <= float(z[3]) and lat >= float(z[4]):
			var d := minf(minf(lon - float(z[1]), float(z[2]) - lon), minf(float(z[3]) - lat, lat - float(z[4]))) * BR_PX_GRAU
			for v in VILAS_MG:
				d = minf(d, pos.distance_to(v[1]) - float(v[2]))
			return d
	return 0.0


## Bioma de Minas: "cerrado" (oeste e norte), "serra" (Espinhaço e Quadrilátero, rocha e campo rupestre),
## "mata" (Zona da Mata, leste), "seco" (Jequitinhonha, nordeste) ou "campo" (Sul de Minas, morros verdes).
func bioma_mg(pos: Vector2) -> String:
	var lon0 := lon_de(pos.x)
	var lat0 := lat_de(pos.y)
	var lon := lon0 + 0.16 * sin(lat0 * 4.3 + lon0 * 1.2) + 0.06 * sin(lat0 * 12.0)
	var lat := lat0 + 0.16 * sin(lon0 * 3.5 - lat0 * 1.3) + 0.06 * sin(lon0 * 10.0)
	if lat < -21.3:
		return "campo"
	if lon > -42.8 and lat < -19.4:
		return "mata"
	if lon > -44.5 and lon < -42.85 and lat < -17.3:
		return "serra"
	if lon > -42.8 and lat > -18.4:
		return "seco"
	return "cerrado"


## Distância (px) até o meio do rio São Francisco.
func distancia_rio_sf(pos: Vector2) -> float:
	var menor := INF
	for k in rio_sf.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(pos, rio_sf[k], rio_sf[k + 1])
		menor = minf(menor, pos.distance_to(q))
	return menor


func no_lago_sobradinho(pos: Vector2) -> bool:
	var dx := (lon_de(pos.x) - float(SOBRADINHO[0])) / float(SOBRADINHO[2])
	var dy := (lat_de(pos.y) - float(SOBRADINHO[1])) / float(SOBRADINHO[3])
	return dx * dx + dy * dy < 1.0


## Leito do rio Capibaribe: y do meio do rio para um x (de RIO_INICIO até o mar). Desce do agreste
## mais ao sul e chega ao mar ao norte do acampamento do Recife.
const RIO_INICIO := BR_ORIGEM.x + (-38.0 - BR_LON0) * BR_PX_GRAU


func y_rio_capibaribe(x: float) -> float:
	var lon := BR_LON0 + (x - BR_ORIGEM.x) / BR_PX_GRAU
	var lat := lerpf(-8.35, -7.85, smoothstep(-37.5, -35.6, lon)) + 0.06 * sin(lon * 6.0)
	return BR_ORIGEM.y + (BR_LAT0 - lat) * BR_PX_GRAU


## Qualquer uma das ilhas (2, ruínas ou 3): o que fica além do mar.
func alem_mar(pos: Vector2) -> bool:
	return pos.x >= LARGURA_CONTINENTE


## Parte da Ilha Gélida: "sul", "geleira" (oeste), "cristal" (leste) ou "trono" (norte).
func parte_ilha3(pos: Vector2) -> String:
	if pos.y >= SUL_ILHA3:
		return "sul"
	if pos.y < NORTE_ILHA3:
		return "trono"
	return "geleira" if pos.x < MEIO_ILHA3 else "cristal"


## 0 no sul da ilha, 1 no norte (onde ficam as hordas).
func norte_da_ilha(pos: Vector2) -> float:
	return 1.0 - smoothstep(5400.0, 6600.0, pos.y)


func _distancia_borda(pos: Vector2, r: Rect2) -> float:
	return minf(minf(pos.x - r.position.x, r.end.x - pos.x), minf(pos.y - r.position.y, r.end.y - pos.y))


func nome_regiao(pos: Vector2) -> String:
	var arena := arena_boss_em(pos)
	if arena != "":
		return "Arena: " + String(Data.INIMIGOS[arena]["nome"])
	if pos.x >= BR_INICIO:
		match estado_em(pos):
			"pe":
				var parte := parte_pe(pos)
				match parte:
					"recife":
						return "Recife"
					"perna":
						return "Mata da Perna Cabeluda"
					"rei":
						return "Toca do Caranguejo-rei"
					"trilha":
						return "Mangue Aberto"
				for z in ZONAS_PE:
					if z[0] == parte:
						return z[3]
				return "Pernambuco"
			"ba":
				var parte := parte_ba(pos)
				match parte:
					"salvador":
						return "Salvador"
					"juazeiro":
						return "Juazeiro"
					"barreiras":
						return "Barreiras"
					"trilha":
						return {"caatinga": "Sertão Aberto", "cerrado": "Cerrado Aberto", "chapada": "Serras da Chapada",
							"mata": "Mata Aberta", "vale": "Vale do São Francisco"}[bioma_ba(pos)]
				for z in ZONAS_BA:
					if z[0] == parte:
						return z[5]
				return "Bahia"
			"mg":
				var parte := parte_mg(pos)
				match parte:
					"belo_horizonte":
						return "Belo Horizonte"
					"montes_claros":
						return "Montes Claros"
					"uberlandia":
						return "Uberlândia"
					"trilha":
						return {"cerrado": "Cerrado Mineiro", "serra": "Serras de Minas", "mata": "Mata Mineira",
							"seco": "Sertão Mineiro", "campo": "Morros do Sul"}[bioma_mg(pos)]
				for z in ZONAS_MG:
					if z[0] == parte:
						return z[5]
				return "Minas Gerais"
		return "Brasil"
	if na_ilha3(pos):
		match parte_ilha3(pos):
			"sul":
				return "Planície de Neve"
			"geleira":
				return "Geleira das Hordas"
			"cristal":
				return "Bosque de Cristal"
		return "Trono do Inverno"
	if no_andar_cima(pos):
		return "Ruínas Altas"
	if na_ilha(pos):
		return "Ilha Esquecida"
	if e_montanha(pos):
		return "Montanhas"
	if e_leste(pos):
		if pos.x >= INICIO_COSTA:
			return "Costa"
		return "Bosque Antigo"
	if escuridao(pos) > 0.5:
		return "Terras Sombrias"
	if zona(pos) > 0.6:
		return "Norte Gelado"
	return "Vale"


func _celula(pos: Vector2) -> int:
	var cx := int(pos.x / CELULA)
	var cy := int(pos.y / CELULA)
	if cx < 0 or cy < 0 or cx >= colunas or cy >= linhas:
		return -1
	return cy * colunas + cx


func is_agua(pos: Vector2) -> bool:
	var i := _celula(pos)
	return i >= 0 and agua[i] == 1


func is_mar(pos: Vector2) -> bool:
	var i := _celula(pos)
	return i >= 0 and mar[i] == 1


func is_estrada(pos: Vector2) -> bool:
	var i := _celula(pos)
	return i >= 0 and na_estrada[i] == 1


func _area_protegida(pos: Vector2, folga: float) -> bool:
	if pos.distance_to(inicio) < 260.0 + folga:
		return true
	for a in arenas_chefe:
		if pos.distance_to(a) < 480.0 + folga:
			return true
	if pos.distance_to(ARENA_REI) < RAIO_ARENA_REI + 60.0 + folga:
		return true
	for p in pontos_fogueira:
		if pos.distance_to(p) < 200.0 + folga:
			return true
	return false


func _perto_de_vila(pos: Vector2, distancia: float) -> bool:
	for v in vilas:
		if pos.distance_to(v["centro"]) < distancia:
			return true
	return false


# ---------------------------------------------------------------- geração

func gerar(semente: int) -> void:
	colunas = int(TAMANHO.x / CELULA)
	linhas = int(TAMANHO.y / CELULA)
	_gerar_estradas()
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.08
	var ruido_agua := FastNoiseLite.new()
	ruido_agua.seed = semente + 7
	ruido_agua.frequency = 0.05
	var ruido_costa := FastNoiseLite.new()
	ruido_costa.seed = semente + 11
	ruido_costa.frequency = 0.04
	agua.resize(colunas * linhas)
	mar.resize(colunas * linhas)
	mar.fill(0)
	cores.resize(colunas * linhas)

	var verde := Color(0.16, 0.21, 0.17)
	var cinza := Color(0.36, 0.37, 0.39)
	var neve := Color(0.62, 0.64, 0.67)
	var sombra := Color(0.24, 0.2, 0.28)
	var abismo := Color(0.16, 0.13, 0.2)
	var bosque := Color(0.11, 0.2, 0.13)
	var areia := Color(0.72, 0.65, 0.47)
	var rocha := Color(0.33, 0.31, 0.32)
	var celulas_sul := DESLOCAMENTO_SUL / CELULA
	_montar_brasil()
	var faixas_brasil := _faixas(contorno_brasil)
	var faixas_estados := {}
	for id in poligonos_estado.keys():
		faixas_estados[id] = _faixas(poligonos_estado[id])
	var cor_oceano := Color(0.08, 0.2, 0.34)
	# começa tudo como oceano; o mapa antigo e o Brasil pintam por cima
	mar.fill(1)
	agua.fill(1)
	cores.fill(cor_oceano)
	_pintar_brasil(faixas_brasil, faixas_estados, ruido, ruido_agua)
	_secar_terra_apagada(faixas_brasil)
	# arenas dos bosses: chão firme (o desenho do piso fica no nó da arena)
	for id_a in ARENAS_BOSS.keys():
		var c_a: Vector2 = ARENAS_BOSS[id_a]
		var r_c := int(RAIO_ARENA_BOSS / CELULA) + 2
		var cx0 := int(c_a.x / CELULA)
		var cy0 := int(c_a.y / CELULA)
		for yy in range(cy0 - r_c, cy0 + r_c + 1):
			for xx in range(cx0 - r_c, cx0 + r_c + 1):
				if xx < 0 or yy < 0 or xx >= colunas or yy >= linhas:
					continue
				var centro_c := Vector2((xx + 0.5) * CELULA, (yy + 0.5) * CELULA)
				if centro_c.distance_to(c_a) <= RAIO_ARENA_BOSS + CELULA:
					var i_c := yy * colunas + xx
					agua[i_c] = 0
					mar[i_c] = 0
					cores[i_c] = PISO_BOSS[id_a][0]
	var colunas_antigas := mini(colunas, int(BR_INICIO / CELULA))
	var linhas_antigas := mini(linhas, int(ALTURA_ANTIGA / CELULA))
	for y in linhas_antigas:
		var cy := (y + 0.5) * CELULA
		for x in colunas_antigas:
			var centro := Vector2((x + 0.5) * CELULA, cy)
			var i := y * colunas + x
			mar[i] = 0
			var n := ruido.get_noise_2d(x, y - celulas_sul)
			var na := ruido_agua.get_noise_2d(x, y - celulas_sul)
			var base: Color
			var e_agua := false
			if centro.x >= LARGURA_CONTINENTE:
				var cor_ilha := _celula_ilha(centro, n, na, ruido_costa, i)
				cores[i] = cor_ilha
				agua[i] = 1 if mar[i] == 1 or (na < -0.55 and ILHA.has_point(centro) and norte_da_ilha(centro) < 0.5 and _distancia_borda(centro, ILHA) > 400.0) \
					or (na < -0.6 and ILHA3.has_point(centro) and centro.y > SUL_ILHA3 + 300.0 and _distancia_borda(centro, ILHA3) > 400.0 and not _perto_de_vila(centro, 700.0)) else 0
				continue
			if e_montanha(centro):
				base = rocha.lerp(neve, clampf(0.6 - centro.y / LIMITE_SOMBRIO, 0.0, 0.6))
			elif e_leste(centro):
				# a costa ondula um pouco
				var costa := INICIO_COSTA + ruido_costa.get_noise_1d(y) * 180.0
				var linha_mar := INICIO_MAR + ruido_costa.get_noise_1d(y + 500) * 120.0
				if centro.x >= linha_mar:
					e_agua = true
					mar[i] = 1
					base = Color(0.12, 0.25, 0.4).darkened(clampf((centro.x - linha_mar) / 900.0, 0.0, 0.4))
				elif centro.x >= costa:
					base = areia
				else:
					base = bosque.lerp(verde, smoothstep(5800.0, 8800.0, centro.y) * 0.5)
					e_agua = na < -0.5 and not _perto_de_vila(centro, 500.0) and not _area_protegida(centro, 0.0)
			else:
				var z := zona(centro)
				var esc := escuridao(centro)
				if z < 0.55:
					base = verde.lerp(cinza, smoothstep(0.25, 0.55, z))
				else:
					base = cinza.lerp(neve, smoothstep(0.7, 0.95, z))
				if esc > 0.0:
					base = base.lerp(sombra.lerp(abismo, profundidade(centro)), esc)
				e_agua = na < -0.42 and (z < 0.88 or esc > 0.9) and not _area_protegida(centro, 0.0)
			if na_estrada[i] == 1 and mar[i] == 0:
				e_agua = false
			cores[i] = base.lightened(n * 0.06) if n > 0.0 else base.darkened(-n * 0.08)
			agua[i] = 1 if e_agua else 0

	# mapa antigo: mesma sequência de sementes de antes
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	var desl := Vector2(0, DESLOCAMENTO_SUL)
	for _i in 520:
		var p := Vector2(rng.randf_range(80, LARGURA_ANTIGA - 80), rng.randf_range(80, 6000.0 - 80)) + desl
		_tentar_arvore(p, rng.randf_range(18, 30))
	for _i in 160:
		var p := Vector2(rng.randf_range(80, LARGURA_ANTIGA - 80), rng.randf_range(80, 6000.0 - 80)) + desl
		_tentar_rocha(p, rng.randf_range(12, 24))
	for _i in 140:
		var p := Vector2(rng.randf_range(100, LARGURA_ANTIGA - 100), rng.randf_range(1800, 6000.0 - 100)) + desl
		if is_agua(p) or _area_protegida(p, -120.0) or is_estrada(p) or _perto_de_vila(p, 350.0):
			continue
		pos_arbustos.append(p)
	# Terras Sombrias
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = semente + 3
	for _i in 300:
		var p := Vector2(rng2.randf_range(80, LARGURA_ANTIGA - 80), rng2.randf_range(80, LIMITE_SOMBRIO - 150))
		_tentar_arvore(p, rng2.randf_range(16, 28))
	for _i in 140:
		var p := Vector2(rng2.randf_range(80, LARGURA_ANTIGA - 80), rng2.randf_range(80, LIMITE_SOMBRIO - 150))
		_tentar_rocha(p, rng2.randf_range(12, 30))
	# Leste: bosque denso de pinheiros, poucas pedras, arbustos
	var rng3 := RandomNumberGenerator.new()
	rng3.seed = semente + 21
	for _i in 900:
		var p := Vector2(rng3.randf_range(LARGURA_ANTIGA + 80, INICIO_COSTA - 120), rng3.randf_range(LIMITE_SOMBRIO + 120, ALTURA_ANTIGA - 80))
		_tentar_arvore(p, rng3.randf_range(20, 32))
	for _i in 120:
		var p := Vector2(rng3.randf_range(LARGURA_ANTIGA + 80, INICIO_MAR - 100), rng3.randf_range(LIMITE_SOMBRIO + 120, ALTURA_ANTIGA - 80))
		_tentar_rocha(p, rng3.randf_range(12, 26))
	for _i in 160:
		var p := Vector2(rng3.randf_range(LARGURA_ANTIGA + 100, INICIO_COSTA - 150), rng3.randf_range(LIMITE_SOMBRIO + 200, ALTURA_ANTIGA - 100))
		if is_agua(p) or _area_protegida(p, -120.0) or is_estrada(p) or _perto_de_vila(p, 350.0):
			continue
		pos_arbustos.append(p)
	# Ilha Esquecida: palmeiras no sul, árvores queimadas no norte; colunas nas ruínas
	var rng4 := RandomNumberGenerator.new()
	rng4.seed = semente + 77
	for _i in 520:
		var p := Vector2(rng4.randf_range(ILHA.position.x + 300, ILHA.end.x - 300), rng4.randf_range(ILHA.position.y + 300, ILHA.end.y - 300))
		if _perto_de_escada(p, 220.0):
			continue
		_tentar_arvore(p, rng4.randf_range(18, 28))
	for _i in 110:
		var p := Vector2(rng4.randf_range(ILHA.position.x + 300, ILHA.end.x - 300), rng4.randf_range(ILHA.position.y + 300, ILHA.end.y - 300))
		if not _perto_de_escada(p, 220.0):
			_tentar_rocha(p, rng4.randf_range(14, 28))
	for _i in 160:
		var p := Vector2(rng4.randf_range(ANDAR_CIMA.position.x + 200, ANDAR_CIMA.end.x - 200), rng4.randf_range(ANDAR_CIMA.position.y + 200, ANDAR_CIMA.end.y - 200))
		if _perto_de_escada(p, 260.0) or _area_protegida(p, 40.0):
			continue
		var r := rng4.randf_range(16, 24)
		pilares.append([p, r])
		_criar_colisor(p, r)
	# Ilha Gélida: pinheiros nevados no sul e na geleira, cristais no leste e no norte
	var rng5 := RandomNumberGenerator.new()
	rng5.seed = semente + 133
	for _i in 560:
		var p := Vector2(rng5.randf_range(ILHA3.position.x + 300, ILHA3.end.x - 300), rng5.randf_range(ILHA3.position.y + 300, ILHA3.end.y - 300))
		if parte_ilha3(p) == "geleira" and rng5.randf() < 0.6:
			continue  # geleira mais aberta, para juntar as hordas
		_tentar_arvore(p, rng5.randf_range(18, 28))
	for _i in 120:
		var p := Vector2(rng5.randf_range(ILHA3.position.x + 300, ILHA3.end.x - 300), rng5.randf_range(ILHA3.position.y + 300, ILHA3.end.y - 300))
		_tentar_rocha(p, rng5.randf_range(14, 30))
	# Brasil · Pernambuco: árvores de mangue (fechado no oeste e na beira do rio, aberto onde ficam as hordas)
	var rng6 := RandomNumberGenerator.new()
	rng6.seed = semente + 2026
	var caixa_pe: Rect2 = caixas_estado["pe"]
	for _i in 3400:
		var p := Vector2(rng6.randf_range(caixa_pe.position.x, caixa_pe.end.x), rng6.randf_range(caixa_pe.position.y, caixa_pe.end.y))
		if estado_em(p) != "pe":
			continue
		var beira_rio := p.x > RIO_INICIO and absf(p.y - y_rio_capibaribe(p.x)) < 320.0
		var parte := parte_pe(p)
		if parte in ["perna", "rei"]:
			if rng6.randf() < 0.45:
				continue
		elif not beira_rio and rng6.randf() < 0.82:
			continue  # lama aberta para juntar as hordas
		_tentar_arvore(p, rng6.randf_range(20, 30))
	for _i in 360:
		var p := Vector2(rng6.randf_range(caixa_pe.position.x, caixa_pe.end.x), rng6.randf_range(caixa_pe.position.y, caixa_pe.end.y))
		if estado_em(p) == "pe":
			_tentar_rocha(p, rng6.randf_range(14, 26))
	# Brasil · Bahia: cada bioma com a sua vegetação; aberto nas partes com hordas, mais fechado na mata
	var rng7 := RandomNumberGenerator.new()
	rng7.seed = semente + 2027
	var caixa_ba: Rect2 = caixas_estado["ba"]
	for _i in 14000:
		var p := Vector2(rng7.randf_range(caixa_ba.position.x, caixa_ba.end.x), rng7.randf_range(caixa_ba.position.y, caixa_ba.end.y))
		if estado_em(p) != "ba":
			continue
		var parte := parte_ba(p)
		var chance := 0.22   # trilhas e caatinga aberta
		match bioma_ba(p):
			"mata":
				chance = 0.75
			"cerrado":
				chance = 0.3
			"chapada":
				chance = 0.18
			"vale":
				chance = 0.3
		if parte in ["raso", "cangaco", "francisco", "cerrado"]:
			chance *= 0.45   # chão aberto para juntar as hordas
		elif parte in BA_LONGE:
			chance *= 0.8
		if rng7.randf() > chance:
			continue
		_tentar_arvore(p, rng7.randf_range(18, 30))
	for _i in 1400:
		var p := Vector2(rng7.randf_range(caixa_ba.position.x, caixa_ba.end.x), rng7.randf_range(caixa_ba.position.y, caixa_ba.end.y))
		if estado_em(p) != "ba":
			continue
		var b := bioma_ba(p)
		if b in ["chapada", "caatinga"] or rng7.randf() < 0.3:
			_tentar_rocha(p, rng7.randf_range(16, 34) if b == "chapada" else rng7.randf_range(12, 26))
	# Brasil · Minas Gerais (12/12): cerrado, serras de pedra, mata, sertão seco e morros verdes
	var rng8 := RandomNumberGenerator.new()
	rng8.seed = semente + 2028
	var caixa_mg: Rect2 = caixas_estado["mg"]
	for _i in 15000:
		var p := Vector2(rng8.randf_range(caixa_mg.position.x, caixa_mg.end.x), rng8.randf_range(caixa_mg.position.y, caixa_mg.end.y))
		if estado_em(p) != "mg":
			continue
		var parte := parte_mg(p)
		var chance := 0.24
		match bioma_mg(p):
			"mata":
				chance = 0.7
			"serra":
				chance = 0.14
			"seco":
				chance = 0.2
			"campo":
				chance = 0.34
		if parte in ["triangulo", "mata_mg", "quadrilatero", "sul_mg"]:
			chance *= 0.4   # chão aberto para juntar as hordas
		elif parte in MG_LONGE:
			chance *= 0.8
		if rng8.randf() > chance:
			continue
		_tentar_arvore(p, rng8.randf_range(18, 30))
	for _i in 1800:
		var p := Vector2(rng8.randf_range(caixa_mg.position.x, caixa_mg.end.x), rng8.randf_range(caixa_mg.position.y, caixa_mg.end.y))
		if estado_em(p) != "mg":
			continue
		var b := bioma_mg(p)
		if b in ["serra", "seco"] or rng8.randf() < 0.25:
			_tentar_rocha(p, rng8.randf_range(18, 38) if b == "serra" else rng8.randf_range(12, 26))
	# arbustos garantidos perto do início
	pos_arbustos.append(inicio + Vector2(-180, -120))
	pos_arbustos.append(inicio + Vector2(200, -60))
	_criar_bordas()
	_montar_desenho()


## Suaviza as rotas (Catmull-Rom) e marca as células da estrada.
func _gerar_estradas() -> void:
	na_estrada.resize(colunas * linhas)
	na_estrada.fill(0)
	for rota in ROTAS:
		var pts := PackedVector2Array(rota)
		var suave := PackedVector2Array()
		for i in pts.size() - 1:
			var p0 := pts[maxi(i - 1, 0)]
			var p1 := pts[i]
			var p2 := pts[i + 1]
			var p3 := pts[mini(i + 2, pts.size() - 1)]
			var passos := maxi(2, int(p1.distance_to(p2) / 60.0))
			for k in passos:
				var t := float(k) / passos
				var t2 := t * t
				var t3 := t2 * t
				suave.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
		suave.append(pts[pts.size() - 1])
		estradas.append(suave)
		for i in suave.size() - 1:
			var a := suave[i]
			var b := suave[i + 1]
			var passos := maxi(1, int(a.distance_to(b) / 20.0))
			for k in passos + 1:
				var p := a.lerp(b, float(k) / passos)
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						var q := p + Vector2(dx, dy) * 26.0
						var cx := int(q.x / CELULA)
						var cy := int(q.y / CELULA)
						if cx >= 0 and cy >= 0 and cx < colunas and cy < linhas:
							na_estrada[cy * colunas + cx] = 1


## Para cada linha de células, os x onde a linha cruza a borda do polígono (ordenados).
## Dentro = número ímpar de cruzamentos à esquerda. Bem mais rápido que testar célula por célula.
func _faixas(poly: PackedVector2Array) -> Dictionary:
	var faixas := {}
	var n := poly.size()
	for y in linhas:
		var cy := (y + 0.5) * CELULA
		var xs: Array = []
		for k in n:
			var a := poly[k]
			var b := poly[(k + 1) % n]
			if (a.y <= cy and b.y > cy) or (b.y <= cy and a.y > cy):
				xs.append(a.x + (cy - a.y) / (b.y - a.y) * (b.x - a.x))
		if xs.size() > 0:
			xs.sort()
			faixas[y] = xs
	return faixas


static func _dentro_faixa(faixas: Dictionary, y: int, x: float) -> bool:
	var xs: Array = faixas.get(y, [])
	var dentro := false
	for cruza in xs:
		if cruza > x:
			break
		dentro = not dentro
	return dentro


## Pinta os estados criados do Brasil (só as células dentro dos contornos, linha por linha); o resto fica oceano.
## A terra ainda não criada é um polígono desenhado por cima do oceano (`_desenhar_terra_apagada`), não entra na textura.
func _pintar_brasil(faixas_brasil: Dictionary, faixas_estados: Dictionary, ruido: FastNoiseLite, ruido_agua: FastNoiseLite) -> void:
	for id in faixas_estados.keys():
		for y in faixas_estados[id].keys():
			var xs: Array = faixas_estados[id][y]
			for k in range(0, xs.size() - 1, 2):
				var x0 := maxi(0, int(ceil(xs[k] / CELULA - 0.5)))
				var x1 := mini(colunas - 1, int(floor(xs[k + 1] / CELULA - 0.5)))
				for x in range(x0, x1 + 1):
					var i: int = y * colunas + x
					mar[i] = 0
					var centro := Vector2((x + 0.5) * CELULA, (y + 0.5) * CELULA)
					if id == "ba":
						_celula_bahia(centro, x, y, i, faixas_brasil, ruido, ruido_agua)
					elif id == "mg":
						_celula_minas(centro, x, y, i, ruido, ruido_agua)
					else:
						_celula_estado(centro, x, y, i, faixas_brasil, ruido, ruido_agua)


## Em volta de cada estado: a terra ainda não criada não é água (senão aparece "beber" e brilho de água na divisa).
func _secar_terra_apagada(faixas_brasil: Dictionary) -> void:
	for id in poligonos_estado.keys():
		var c: Rect2 = caixas_estado[id].grow(6.0 * CELULA)
		for y in range(maxi(0, int(c.position.y / CELULA)), mini(linhas, int(c.end.y / CELULA) + 1)):
			for x in range(maxi(0, int(c.position.x / CELULA)), mini(colunas, int(c.end.x / CELULA) + 1)):
				var i := y * colunas + x
				if mar[i] == 1 and _dentro_faixa(faixas_brasil, y, (x + 0.5) * CELULA):
					mar[i] = 0
					agua[i] = 0
					cores[i] = COR_TERRA_APAGADA


## Célula de um estado criado (por enquanto só Pernambuco, mangue).
func _celula_estado(centro: Vector2, x: int, y: int, i: int, faixas_brasil: Dictionary,
		ruido: FastNoiseLite, ruido_agua: FastNoiseLite) -> void:
	agua[i] = 0
	var n := ruido.get_noise_2d(x, y)
	var na := ruido_agua.get_noise_2d(x, y)
	# mangue (Pernambuco)
	var lama := Color(0.3, 0.26, 0.19)
	var verde := Color(0.13, 0.24, 0.15)
	var cor := lama.lerp(verde, clampf(0.5 + n * 1.2, 0.0, 1.0))
	var parte := parte_pe(centro)
	match parte:
		"beberibe":
			cor = cor.lerp(Color(0.26, 0.22, 0.16), 0.35)   # mais lama
		"jacare":
			cor = cor.lerp(Color(0.14, 0.36, 0.12), 0.65)   # verdão de lagoa (bioma do jacaré)
		"manguetown":
			cor = cor.lerp(Color(0.3, 0.29, 0.26), 0.4)     # lama cinzenta
		"perna", "rei":
			cor = cor.darkened(0.25).lerp(Color(0.08, 0.16, 0.11), 0.3)  # mangue fechado e escuro
	# praia de lama perto do mar (o mar é o que fica fora do contorno do Brasil)
	if lon_de(centro.x) > -36.0 and _perto_do_oceano(centro, faixas_brasil, 3):
		cor = Color(0.5, 0.45, 0.34)
	cores[i] = cor.lightened(n * 0.05) if n > 0.0 else cor.darkened(-n * 0.07)
	# canais do mangue (gamboas) e o rio Capibaribe, longe do acampamento
	var no_rio := centro.x > RIO_INICIO and absf(centro.y - y_rio_capibaribe(centro.x)) < 90.0
	# na Lagoa dos Jacarés há bem mais água (lagoas); na trilha, nenhuma em cima do caminho
	var limite_agua := -0.32 if parte == "jacare" else -0.5
	var gamboa := na < limite_agua and not _perto_de_vila(centro, 750.0) and not _area_protegida(centro, 60.0)
	if (no_rio or gamboa) and not centro.distance_to(CAIS_PE) < 400.0:
		agua[i] = 1


## Célula da Bahia: chão de cada bioma (caatinga, cerrado, chapada, mata, vale do rio), um tom próprio em cada
## parte com monstros, praia perto do mar e o rio São Francisco com o lago de Sobradinho.
func _celula_bahia(centro: Vector2, x: int, y: int, i: int, faixas_brasil: Dictionary,
		ruido: FastNoiseLite, ruido_agua: FastNoiseLite) -> void:
	agua[i] = 0
	var n := ruido.get_noise_2d(x, y)
	var na := ruido_agua.get_noise_2d(x, y)
	var cor: Color
	var bioma := bioma_ba(centro)
	match bioma:
		"caatinga":
			cor = Color(0.52, 0.43, 0.3).lerp(Color(0.4, 0.4, 0.27), clampf(0.5 + n * 1.3, 0.0, 1.0))   # terra seca e mato cinza
		"cerrado":
			cor = Color(0.5, 0.45, 0.26).lerp(Color(0.3, 0.36, 0.18), clampf(0.5 + n * 1.3, 0.0, 1.0))  # capim dourado e verde
		"chapada":
			cor = Color(0.38, 0.36, 0.33).lerp(Color(0.26, 0.32, 0.22), clampf(0.5 + n * 1.2, 0.0, 1.0))  # rocha e campo rupestre
		"mata":
			cor = Color(0.1, 0.25, 0.13).lerp(Color(0.16, 0.32, 0.15), clampf(0.5 + n * 1.2, 0.0, 1.0))  # mata fechada
		_:
			cor = Color(0.3, 0.38, 0.2).lerp(Color(0.42, 0.4, 0.26), clampf(0.5 + n * 1.2, 0.0, 1.0))    # vale do rio
	# tom de cada parte com monstros, sumindo perto da divisa (sem retângulo marcado no chão)
	var parte := parte_ba(centro)
	var peso := clampf(folga_parte_ba(centro) / 900.0, 0.0, 1.0) if parte not in ["trilha", "salvador", "juazeiro", "barreiras"] else 0.0
	match parte:
		"raso":
			cor = cor.lerp(Color(0.62, 0.38, 0.22), 0.5 * peso)    # cânions vermelhos
		"cangaco":
			cor = cor.lerp(Color(0.48, 0.42, 0.34), 0.35 * peso)   # chão batido
		"francisco":
			cor = cor.lerp(Color(0.32, 0.4, 0.22), 0.3 * peso)
		"cerrado":
			cor = cor.lerp(Color(0.62, 0.55, 0.3), 0.3 * peso)     # capim dourado
		"chapada":
			cor = cor.lerp(Color(0.3, 0.27, 0.3), 0.3 * peso)      # pedra escura
		"mata", "descobrimento":
			cor = cor.darkened(0.15 * peso)
	if lon_de(centro.x) > -40.0 and _perto_do_oceano(centro, faixas_brasil, 3):
		cor = Color(0.78, 0.7, 0.5)   # praia
	cores[i] = cor.lightened(n * 0.05) if n > 0.0 else cor.darkened(-n * 0.07)
	# rio São Francisco e Sobradinho (longe dos acampamentos); poças e riachos na mata
	var no_rio := distancia_rio_sf(centro) < 120.0 or no_lago_sobradinho(centro)
	var riacho := bioma == "mata" and na < -0.5 and not _perto_de_vila(centro, 750.0) and not _area_protegida(centro, 60.0)
	if (no_rio or riacho) and not _perto_de_vila(centro, 500.0):
		agua[i] = 1


## Célula de Minas Gerais: chão de cada bioma, um tom próprio em cada parte com monstros (o Quadrilátero
## avermelhado de minério de ferro, o Sul verde) e riachos na mata e nos morros do sul.
func _celula_minas(centro: Vector2, x: int, y: int, i: int, ruido: FastNoiseLite, ruido_agua: FastNoiseLite) -> void:
	agua[i] = 0
	var n := ruido.get_noise_2d(x, y)
	var na := ruido_agua.get_noise_2d(x, y)
	var k := clampf(0.5 + n * 1.3, 0.0, 1.0)
	var cor: Color
	var bioma := bioma_mg(centro)
	match bioma:
		"cerrado":
			cor = Color(0.52, 0.44, 0.27).lerp(Color(0.34, 0.37, 0.2), k)    # capim seco e cerrado verde
		"serra":
			cor = Color(0.42, 0.37, 0.34).lerp(Color(0.32, 0.34, 0.26), k)   # quartzito e campo rupestre
		"mata":
			cor = Color(0.1, 0.27, 0.14).lerp(Color(0.17, 0.33, 0.16), k)    # mata atlântica
		"seco":
			cor = Color(0.55, 0.47, 0.36).lerp(Color(0.44, 0.4, 0.3), k)     # sertão do Jequitinhonha
		_:
			cor = Color(0.2, 0.36, 0.17).lerp(Color(0.3, 0.42, 0.2), k)      # morros verdes do sul
	var parte := parte_mg(centro)
	var peso := clampf(folga_parte_mg(centro) / 900.0, 0.0, 1.0)
	match parte:
		"triangulo":
			cor = cor.lerp(Color(0.6, 0.34, 0.22), 0.4 * peso)    # terra roxa
		"quadrilatero":
			cor = cor.lerp(Color(0.5, 0.24, 0.18), 0.5 * peso)    # chão de minério de ferro
		"mata_mg":
			cor = cor.darkened(0.12 * peso)
		"sul_mg":
			cor = cor.lerp(Color(0.24, 0.44, 0.2), 0.3 * peso)
		"espinhaco":
			cor = cor.lerp(Color(0.62, 0.6, 0.56), 0.3 * peso)    # quartzito claro (diamantes)
		"veredas":
			cor = cor.lerp(Color(0.3, 0.38, 0.22), 0.35 * peso)   # buritis e veredas
		"jequitinhonha":
			cor = cor.lerp(Color(0.6, 0.46, 0.34), 0.35 * peso)
		"trilha", "belo_horizonte", "montes_claros", "uberlandia":
			pass
	cores[i] = cor.lightened(n * 0.05) if n > 0.0 else cor.darkened(-n * 0.07)
	var riacho := bioma in ["mata", "campo"] and na < -0.52
	if parte == "veredas" and na < -0.45:
		riacho = true   # brejos das veredas
	if riacho and not _perto_de_vila(centro, 750.0) and not _area_protegida(centro, 60.0):
		agua[i] = 1


func _perto_do_oceano(centro: Vector2, faixas_brasil: Dictionary, celulas: int) -> bool:
	var y := int(centro.y / CELULA)
	for dy in range(-celulas, celulas + 1):
		for dx in range(-celulas, celulas + 1):
			if not _dentro_faixa(faixas_brasil, y + dy, centro.x + dx * CELULA):
				return true
	return false


## Cor de uma célula da ilha/ruínas/mar distante (e marca o mar).
func _celula_ilha(centro: Vector2, n: float, _na: float, ruido_costa: FastNoiseLite, i: int) -> Color:
	var mar_fundo := Color(0.08, 0.2, 0.34)
	if ILHA3.grow(60.0).has_point(centro):
		var d := _distancia_borda(centro, ILHA3)
		var costa := 140.0 + ruido_costa.get_noise_2d(centro.x * 0.02 + 300.0, centro.y * 0.02) * 110.0
		if d < costa:
			mar[i] = 1
			return Color(0.14, 0.32, 0.45)
		if d < costa + 150.0:
			return Color(0.66, 0.72, 0.78)  # gelo da praia
		var cor: Color
		match parte_ilha3(centro):
			"sul":
				cor = Color(0.72, 0.76, 0.82)
			"geleira":
				cor = Color(0.5, 0.63, 0.74)
			"cristal":
				cor = Color(0.34, 0.38, 0.52)
			_:
				cor = Color(0.24, 0.28, 0.38)
		return cor.lightened(n * 0.06) if n > 0.0 else cor.darkened(-n * 0.07)
	if ANDAR_CIMA.has_point(centro):
		var d := _distancia_borda(centro, ANDAR_CIMA)
		var pedra := Color(0.37, 0.35, 0.32)
		if (int(centro.x / CELULA) + int(centro.y / CELULA)) % 2 == 0:
			pedra = pedra.lightened(0.04)
		if d < 90.0:
			pedra = Color(0.2, 0.18, 0.17)  # beirada do penhasco
		return pedra.lightened(n * 0.05) if n > 0.0 else pedra.darkened(-n * 0.06)
	if ILHA.grow(60.0).has_point(centro):
		var d := _distancia_borda(centro, ILHA)
		var costa := 140.0 + ruido_costa.get_noise_2d(centro.x * 0.02, centro.y * 0.02) * 110.0
		if d < costa:
			mar[i] = 1
			return Color(0.13, 0.3, 0.42)
		if d < costa + 150.0:
			return Color(0.55, 0.5, 0.42) if norte_da_ilha(centro) < 0.5 else Color(0.2, 0.18, 0.18)  # areia / areia vulcânica
		var selva := Color(0.1, 0.24, 0.15)
		var queimado := Color(0.24, 0.15, 0.12)
		var base := selva.lerp(queimado, norte_da_ilha(centro))
		return base.lightened(n * 0.06) if n > 0.0 else base.darkened(-n * 0.08)
	if ANDAR_CIMA.grow(160.0).has_point(centro):
		return Color(0.03, 0.03, 0.05)  # abismo em volta das ruínas
	mar[i] = 1
	return mar_fundo


func _tipo_arvore(p: Vector2) -> String:
	if p.x >= BR_INICIO:
		var est := estado_em(p)
		if est == "mg":
			match bioma_mg(p):
				"mata":
					return "mata"
				"seco":
					return "seca"
				"campo":
					return "mata" if fmod(p.x * 0.29 + p.y * 0.13, 10.0) > 4.0 else "cerrado"
			return "cerrado"
		if est == "ba":
			match bioma_ba(p):
				"caatinga":
					return "mandacaru" if fmod(p.x * 0.31 + p.y * 0.17, 10.0) > 5.5 else "seca"
				"cerrado", "chapada":
					return "cerrado"
				"mata":
					return "mata"
			return "cerrado"
		return "mangue"
	if na_ilha3(p):
		return "cristal" if parte_ilha3(p) in ["cristal", "trono"] else "nevado"
	if na_ilha(p):
		return "queimada" if norte_da_ilha(p) > 0.5 else "palmeira"
	if escuridao(p) > 0.5:
		return "morta"
	if e_leste(p):
		return "pinheiro" if fmod(p.x * 0.37 + p.y * 0.11, 10.0) > 2.5 else "carvalho"
	if zona(p) > 0.62:
		return "nevado"
	if zona(p) > 0.4:
		return "pinheiro" if fmod(p.x * 0.29 + p.y * 0.17, 10.0) > 5.0 else "carvalho"
	return "carvalho"


func _perto_de_escada(p: Vector2, distancia: float) -> bool:
	for par in ESCADAS:
		if p.distance_to(par[0]) < distancia or p.distance_to(par[1]) < distancia:
			return true
	return false


func _tentar_arvore(p: Vector2, r: float) -> void:
	if is_agua(p) or _area_protegida(p, 40.0) or is_estrada(p) or _perto_de_vila(p, 380.0):
		return
	var arvore := {"pos": p, "raio": r, "tipo": _tipo_arvore(p), "cortes": 0, "toco_ate": 0.0}
	arvores.append(arvore)
	var chave := _chave(p)
	if not arvores_por_pedaco.has(chave):
		arvores_por_pedaco[chave] = []
	arvores_por_pedaco[chave].append(arvore)
	_criar_colisor(p, r * 0.5).set_meta("arvore", arvore)


func _tentar_rocha(p: Vector2, r: float) -> void:
	if is_agua(p) or _area_protegida(p, 40.0) or is_estrada(p) or _perto_de_vila(p, 380.0):
		return
	var cor := Color(0.42, 0.42, 0.45).lerp(Color(0.3, 0.27, 0.34), escuridao(p))
	if e_leste(p):
		cor = Color(0.4, 0.4, 0.38)
	elif na_ilha(p):
		cor = Color(0.18, 0.16, 0.16)
	elif na_ilha3(p):
		cor = Color(0.62, 0.7, 0.8)
	elif p.x >= BR_INICIO:
		cor = Color(0.36, 0.29, 0.21)  # monte de lama
		if estado_em(p) == "ba":
			match bioma_ba(p):
				"chapada":
					cor = Color(0.42, 0.4, 0.4)    # arenito cinza da chapada
				"caatinga":
					cor = Color(0.58, 0.4, 0.28) if parte_ba(p) == "raso" else Color(0.5, 0.45, 0.38)
				_:
					cor = Color(0.4, 0.38, 0.33)
		elif estado_em(p) == "mg":
			match bioma_mg(p):
				"serra":
					cor = Color(0.6, 0.57, 0.53) if parte_mg(p) == "espinhaco" else Color(0.42, 0.32, 0.28)   # quartzito / itabirito
				"seco":
					cor = Color(0.52, 0.45, 0.38)
				_:
					cor = Color(0.42, 0.4, 0.36)
	var rocha := [p, r, cor]
	rochas.append(rocha)
	_criar_colisor(p, r).set_meta("rocha", rocha)


func _criar_colisor(pos: Vector2, raio: float) -> StaticBody2D:
	var corpo := StaticBody2D.new()
	corpo.position = pos
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = raio
	forma.shape = circulo
	corpo.add_child(forma)
	add_child(corpo)
	return corpo


func _criar_retangulo(ret: Rect2) -> void:
	var corpo := StaticBody2D.new()
	corpo.position = ret.get_center()
	var forma := CollisionShape2D.new()
	var caixa := RectangleShape2D.new()
	caixa.size = ret.size
	forma.shape = caixa
	corpo.add_child(forma)
	add_child(corpo)


func _criar_bordas() -> void:
	var lados := [
		[Vector2(0, 0), Vector2.DOWN],
		[Vector2(0, TAMANHO.y), Vector2.UP],
		[Vector2(0, 0), Vector2.RIGHT],
		[Vector2(TAMANHO.x, 0), Vector2.LEFT],
	]
	for lado in lados:
		var corpo := StaticBody2D.new()
		corpo.position = lado[0]
		var forma := CollisionShape2D.new()
		var limite := WorldBoundaryShape2D.new()
		limite.normal = lado[1]
		forma.shape = limite
		corpo.add_child(forma)
		add_child(corpo)
	# montanhas: um paredão de rocha ao norte do leste
	_criar_retangulo(Rect2(LARGURA_ANTIGA, -200, LARGURA_CONTINENTE - LARGURA_ANTIGA, LIMITE_SOMBRIO + 200 - 40))
	# mar aberto entre o continente e a ilha (só se atravessa de barco)
	_criar_retangulo(Rect2(LIMITE_MAR, -200, ILHA.position.x - 100.0 - LIMITE_MAR, TAMANHO.y + 400))
	# em volta da ilha e das ruínas (o mar entre a ilha 2 e a ilha 3 só se atravessa de barco)
	_criar_retangulo(Rect2(ILHA.end.x + 100.0, -200, ILHA3.position.x - 100.0 - (ILHA.end.x + 100.0), TAMANHO.y + 400))
	# em volta da Ilha Gélida
	_criar_retangulo(Rect2(ILHA3.end.x + 100.0, -200, BR_INICIO - ILHA3.end.x - 100.0, ALTURA_ANTIGA + 200))
	# embaixo do mapa antigo (o mundo ficou mais alto por causa do Brasil)
	# (com um buraco para a zona das arenas dos bosses, que têm parede própria)
	_criar_retangulo(Rect2(-200, ALTURA_ANTIGA, BR_INICIO + 200, ZONA_BOSS.position.y - ALTURA_ANTIGA))
	_criar_retangulo(Rect2(-200, ZONA_BOSS.position.y, ZONA_BOSS.position.x + 200, ZONA_BOSS.size.y))
	_criar_retangulo(Rect2(ZONA_BOSS.end.x, ZONA_BOSS.position.y, BR_INICIO + 200 - ZONA_BOSS.end.x, ZONA_BOSS.size.y))
	_criar_retangulo(Rect2(-200, ZONA_BOSS.end.y, BR_INICIO + 200, TAMANHO.y - ZONA_BOSS.end.y + 200))
	for id_a in ARENAS_BOSS.keys():
		var corpo_a := StaticBody2D.new()
		corpo_a.position = ARENAS_BOSS[id_a]
		var n_seg := 64
		for k in n_seg:
			var forma_a := CollisionShape2D.new()
			var seg_a := SegmentShape2D.new()
			seg_a.a = Vector2.from_angle(TAU * k / n_seg) * RAIO_ARENA_BOSS
			seg_a.b = Vector2.from_angle(TAU * (k + 1) / n_seg) * RAIO_ARENA_BOSS
			forma_a.shape = seg_a
			corpo_a.add_child(forma_a)
		add_child(corpo_a)
	# Brasil: cada estado criado é cercado pela própria borda (mar e terra ainda não criada).
	# A divisa entre dois estados criados não tem parede (dá para ir a pé de Pernambuco para a Bahia).
	for id in poligonos_estado.keys():
		var corpo := StaticBody2D.new()
		corpo.position = BR_ORIGEM   # pontos em volta da origem do Brasil (não perde precisão)
		for seg in bordas_externas(id):
			var forma := CollisionShape2D.new()
			var linha := SegmentShape2D.new()
			linha.a = seg[0] - BR_ORIGEM
			linha.b = seg[1] - BR_ORIGEM
			forma.shape = linha
			corpo.add_child(forma)
		add_child(corpo)
	_criar_retangulo(Rect2(ILHA3.position.x - 100.0, ILHA3.end.y + 100.0, ILHA3.size.x + 200.0, 400))
	_criar_retangulo(Rect2(ILHA3.position.x - 100.0, -200, ILHA3.size.x + 200.0, ILHA3.position.y + 100.0))
	_criar_retangulo(Rect2(ILHA.position.x - 100.0, ILHA.end.y + 100.0, ILHA.size.x + 200.0, 400))
	_criar_retangulo(Rect2(ILHA.position.x - 100.0, ANDAR_CIMA.end.y, ILHA.size.x + 200.0, ILHA.position.y - 100.0 - ANDAR_CIMA.end.y))
	_criar_retangulo(Rect2(ILHA.position.x - 100.0, -200, ILHA.size.x + 200.0, ANDAR_CIMA.position.y + 200))


# ---------------------------------------------------------------- árvores (corte)

func _chave(pos: Vector2) -> Vector2i:
	return Vector2i(int(pos.x / TAM_PEDACO), int(pos.y / TAM_PEDACO))


## Árvore em pé mais perto de pos (só olha os pedaços vizinhos).
func arvore_proxima(pos: Vector2, distancia: float) -> Dictionary:
	var melhor := {}
	var melhor_d := distancia
	var c := _chave(pos)
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var lista: Array = arvores_por_pedaco.get(c + Vector2i(dx, dy), [])
			for a in lista:
				if a["tipo"] == "morta" or float(a["toco_ate"]) > 0.0:
					continue
				var d: float = pos.distance_to(a["pos"]) - float(a["raio"]) * 0.5
				if d < melhor_d:
					melhor_d = d
					melhor = a
	return melhor


## Dá um golpe de machado. Retorna a madeira ganha (0 se a árvore ainda não caiu).
func cortar(arvore: Dictionary, tempo_jogo: float) -> int:
	arvore["cortes"] = int(arvore["cortes"]) + 1
	var golpes := 3 if arvore["tipo"] != "carvalho" else 4
	if int(arvore["cortes"]) >= golpes:
		arvore["toco_ate"] = tempo_jogo + TEMPO_REBROTAR
		arvore["cortes"] = 0
		_redesenhar_pedaco(arvore["pos"])
		return 3 + int(float(arvore["raio"]) / 10.0)
	_redesenhar_pedaco(arvore["pos"])
	return 0


## Monstro travado quebrou uma árvore ou pedra (enfeite do mapa): some o colisor (não volta a crescer
## enquanto o jogo estiver aberto) e devolve o que cai no chão ({} se não era árvore/pedra ou já estava quebrada).
## Casas, cercas, NPCs, bordas e pilares das ruínas não têm a marca e nunca quebram.
const QUEBRADA := 1.0e12


func quebrar_obstaculo(corpo: Object) -> Dictionary:
	if corpo == null or not is_instance_valid(corpo):
		return {}
	var itens := {}
	var pos := Vector2.ZERO
	if corpo.has_meta("arvore"):
		var a: Dictionary = corpo.get_meta("arvore")
		pos = a["pos"]
		if float(a["toco_ate"]) <= 0.0:
			itens = {"madeira": 3 + int(float(a["raio"]) / 10.0)}
		a["toco_ate"] = QUEBRADA
		corpo.remove_meta("arvore")
	elif corpo.has_meta("rocha"):
		var r: Array = corpo.get_meta("rocha")
		pos = r[0]
		r.append(true)   # quebrada: o desenho vira cascalho
		itens = {"pedra": 2 + int(float(r[1]) / 10.0)}
		corpo.remove_meta("rocha")
	else:
		return {}
	corpo.set_deferred("collision_layer", 0)
	_redesenhar_pedaco(pos)
	return itens


## Faz os tocos voltarem a ser árvores depois do tempo.
func rebrotar(tempo_jogo: float) -> void:
	for a in arvores:
		if float(a["toco_ate"]) > 0.0 and tempo_jogo >= float(a["toco_ate"]):
			a["toco_ate"] = 0.0
			_redesenhar_pedaco(a["pos"])


func _redesenhar_pedaco(pos: Vector2) -> void:
	var chave := _chave(pos)
	var no: Node2D = nos_pedaco.get(chave)
	if no:
		no.queue_redraw()
	# pedaço numa textura pronta: desenha a textura de novo (árvore cortada, rocha quebrada...)
	if cache_em_uso.has(chave):
		var vp: SubViewport = cache_em_uso[chave]
		vp.get_child(0).queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# ---------------------------------------------------------------- pedaços em textura pronta
# Cada árvore, rocha e risco do chão é uma forma, e no celular cada forma é uma chamada de desenho:
# na Minas eram ~300 por quadro só nos pedaços (12/12, 7 FPS nas mulas). Os pedaços perto da tela são
# desenhados UMA vez numa textura (SubViewport reaproveitado) e depois viram um desenho só.
const MARGEM_CACHE := 110.0      # copas que passam da borda do pedaço
const RES_CACHE := 1.25          # texels por pixel do mapa (a câmera aproxima 1,6x)
const MAX_CACHE := 10            # texturas de pedaço ao mesmo tempo (~5,6 MB cada)
var conteudo_pedaco := {}        # Vector2i -> [coisas, árvores]
var cache_em_uso := {}           # Vector2i -> SubViewport
var cache_pronto := {}           # Vector2i -> quadro em que a textura fica pronta
var cache_livres: Array = []
var cache_ligado := true
var _mat_premult: CanvasItemMaterial


func _process(_delta: float) -> void:
	var t0 := Time.get_ticks_usec()
	_passo_mundo()
	var d = get_parent().get("diag") if get_parent() else null
	if d:
		d.medir("mundo", Time.get_ticks_usec() - t0)


func _passo_mundo() -> void:
	if not cache_ligado or nos_pedaco.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		cache_ligado = false
		return
	var vt := get_viewport().canvas_transform.affine_inverse() * get_viewport().get_visible_rect()
	var area := vt.grow(220.0)
	var c0 := _chave(area.position)
	var c1 := _chave(area.end)
	var precisa := {}
	for cx in range(c0.x, c1.x + 1):
		for cy in range(c0.y, c1.y + 1):
			var k := Vector2i(cx, cy)
			if nos_pedaco.has(k):
				precisa[k] = true
	# solta os que saíram da tela
	for k in cache_em_uso.keys():
		if not precisa.has(k):
			var vp: SubViewport = cache_em_uso[k]
			cache_em_uso.erase(k)
			cache_pronto.erase(k)
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			cache_livres.append(vp)
			var no_k: Node2D = nos_pedaco[k]
			no_k.material = null
			no_k.queue_redraw()
	# texturas que acabaram de ficar prontas
	var quadro := Engine.get_frames_drawn()
	for k in cache_pronto.keys():
		if cache_pronto[k] >= 0 and quadro >= cache_pronto[k]:
			cache_pronto[k] = -1
			var no_p: Node2D = nos_pedaco[k]
			no_p.material = _mat_premult
			no_p.queue_redraw()
	# pinta no máximo 2 pedaços novos por quadro (sem engasgo ao andar)
	var novos := 0
	for k in precisa.keys():
		if novos >= 2:
			break
		if cache_em_uso.has(k):
			continue
		var vp: SubViewport = _pegar_viewport_cache()
		if vp == null:
			break
		var pintor: Node2D = vp.get_child(0)
		var origem := Vector2(k) * TAM_PEDACO - Vector2.ONE * MARGEM_CACHE
		pintor.set_meta("chave", k)
		pintor.position = -origem * RES_CACHE
		pintor.scale = Vector2.ONE * RES_CACHE
		pintor.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		cache_em_uso[k] = vp
		cache_pronto[k] = quadro + 2
		novos += 1


func _pegar_viewport_cache() -> SubViewport:
	if not cache_livres.is_empty():
		return cache_livres.pop_back()
	if cache_em_uso.size() >= MAX_CACHE:
		return null
	if _mat_premult == null:
		_mat_premult = CanvasItemMaterial.new()
		_mat_premult.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	var vp := SubViewport.new()
	var lado := ceili((TAM_PEDACO + 2.0 * MARGEM_CACHE) * RES_CACHE)
	vp.size = Vector2i(lado, lado)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var pintor := Node2D.new()
	pintor.draw.connect(func():
		var k: Vector2i = pintor.get_meta("chave", Vector2i(-99999, -99999))
		if conteudo_pedaco.has(k):
			_desenhar_pedaco(pintor, conteudo_pedaco[k][0], conteudo_pedaco[k][1]))
	vp.add_child(pintor)
	add_child(vp)
	return vp


func _desenhar_pedaco_ou_cache(no: Node2D, chave: Vector2i) -> void:
	if cache_em_uso.has(chave) and int(cache_pronto.get(chave, 0)) == -1:
		var vp: SubViewport = cache_em_uso[chave]
		var origem := Vector2(chave) * TAM_PEDACO - Vector2.ONE * MARGEM_CACHE
		var lado := TAM_PEDACO + 2.0 * MARGEM_CACHE
		no.draw_texture_rect(vp.get_texture(), Rect2(origem, Vector2(lado, lado)), false)
		return
	var c: Array = conteudo_pedaco[chave]
	_desenhar_pedaco(no, c[0], c[1])


# ---------------------------------------------------------------- desenho

## O chão vira uma textura pequena (1 pixel por célula) esticada: 1 desenho só.
## Árvores, rochas, estradas e lagos ficam em pedaços de 750x750, e o Godot pula
## os pedaços que estão fora da tela.
func _montar_desenho() -> void:
	textura_chao = ImageTexture.create_from_image(_imagem_chao())
	var chao := Sprite2D.new()
	chao.name = "Chao"
	chao.texture = textura_chao
	chao.centered = false
	chao.scale = Vector2(CELULA, CELULA) / SUB
	# filtro suave: as bordas entre grama, pedra, areia e água ficam macias (sem quadrados)
	chao.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	chao.z_index = -3
	add_child(chao)
	# Brasil ainda não criado: terra apagada por cima do oceano (o formato do Brasil aparece aos poucos)
	var apagada := Node2D.new()
	apagada.name = "BrasilApagado"
	apagada.z_index = -3
	add_child(apagada)
	apagada.draw.connect(_desenhar_terra_apagada.bind(apagada))
	apagada.queue_redraw()
	# brilho da água que se mexe (só o que está na tela)
	var brilho := Node2D.new()
	brilho.name = "BrilhoAgua"
	brilho.z_index = -2
	add_child(brilho)
	brilho.set_script(preload("res://scripts/brilho_agua.gd"))
	brilho.set("world", self)
	# praça de pedra e placa com o nome em cada vila
	var vilas_no := Node2D.new()
	vilas_no.z_index = -2
	add_child(vilas_no)
	vilas_no.draw.connect(_desenhar_pracas.bind(vilas_no))
	vilas_no.queue_redraw()

	var grupos := {}
	for rocha in rochas:
		_no_pedaco(grupos, rocha[0], ["rocha", rocha])
	_detalhes_do_chao(grupos)
	for pilar in pilares:
		_no_pedaco(grupos, pilar[0], ["pilar", pilar[0], pilar[1]])
	for par in ESCADAS:
		_no_pedaco(grupos, par[0], ["escada", par[0], true])
		_no_pedaco(grupos, par[1], ["escada", par[1], false])
	# picos das montanhas
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for _i in 260:
		var p := Vector2(rng.randf_range(LARGURA_ANTIGA + 60, LARGURA_CONTINENTE - 60), rng.randf_range(0, LIMITE_SOMBRIO - 60))
		_no_pedaco(grupos, p, ["pico", p, rng.randf_range(60, 150)])
	for chave in arvores_por_pedaco.keys():
		if not grupos.has(chave):
			grupos[chave] = []
	# estradas: cortadas em trechos por pedaço do mapa, para a tela pular o que não aparece
	var trechos := {}
	for rota in estradas:
		var atual := PackedVector2Array()
		var chave_atual := Vector2i(-999, -999)
		for p in rota:
			var chave := _chave(p)
			if chave != chave_atual and atual.size() > 0:
				atual.append(p)  # liga com o próximo trecho
				if not trechos.has(chave_atual):
					trechos[chave_atual] = []
				trechos[chave_atual].append(atual)
				atual = PackedVector2Array([atual[atual.size() - 2]])
			chave_atual = chave
			atual.append(p)
		if atual.size() > 1:
			if not trechos.has(chave_atual):
				trechos[chave_atual] = []
			trechos[chave_atual].append(atual)
	for chave in trechos.keys():
		var trecho := Node2D.new()
		trecho.z_index = -2
		add_child(trecho)
		trecho.draw.connect(_desenhar_estrada.bind(trecho, trechos[chave]))
		trecho.queue_redraw()
	for chave in grupos.keys():
		var pedaco := Node2D.new()
		pedaco.z_index = -1
		add_child(pedaco)
		nos_pedaco[chave] = pedaco
		conteudo_pedaco[chave] = [grupos[chave], arvores_por_pedaco.get(chave, [])]
		pedaco.draw.connect(_desenhar_pedaco_ou_cache.bind(pedaco, chave))
		pedaco.queue_redraw()
	var arena := Node2D.new()
	arena.z_index = -1
	add_child(arena)
	# (11/12: o Guardião e o Rei Dourado saíram do mapa; as clareiras deles ficaram como estavam)
	arena.draw.connect(func():
		for id_a in ARENAS_BOSS.keys():
			_desenhar_arena_boss(arena, id_a))
	arena.queue_redraw()


## Piso da arena do boss: anéis, runas e pilares na cor do boss; portal de saída embaixo.
func _desenhar_arena_boss(no: Node2D, id: String) -> void:
	var c: Vector2 = ARENAS_BOSS[id]
	var base: Color = PISO_BOSS[id][0]
	var luz: Color = PISO_BOSS[id][1]
	var r := RAIO_ARENA_BOSS
	no.draw_set_transform(c, 0.0, Vector2.ONE)
	no.draw_circle(Vector2.ZERO, r + 60.0, Color(0.03, 0.03, 0.05))
	no.draw_circle(Vector2.ZERO, r, base)
	for k in 6:
		no.draw_circle(Vector2.ZERO, r * (0.95 - k * 0.15), base.lightened(0.03 * (k % 2)))
	# lajotas em anéis
	for anel in 5:
		var ra := r * (0.2 + anel * 0.18)
		no.draw_arc(Vector2.ZERO, ra, 0, TAU, 96, base.darkened(0.35), 3.0, true)
		var n := 8 + anel * 6
		for k in n:
			var a := TAU * (k + 0.5 * (anel % 2)) / n
			no.draw_line(Vector2.from_angle(a) * ra, Vector2.from_angle(a) * (ra + r * 0.18), base.darkened(0.3), 2.0)
	# círculo de runas no meio
	no.draw_arc(Vector2.ZERO, r * 0.42, 0, TAU, 96, Color(luz, 0.55), 5.0, true)
	no.draw_arc(Vector2.ZERO, r * 0.36, 0, TAU, 96, Color(luz, 0.3), 2.5, true)
	for k in 12:
		var a := k * TAU / 12.0
		var p := Vector2.from_angle(a) * r * 0.39
		no.draw_line(p + Vector2.from_angle(a + 1.2) * 10.0, p - Vector2.from_angle(a + 1.2) * 10.0, Color(luz, 0.6), 3.0)
		no.draw_circle(p, 4.0, Color(luz, 0.7))
	var estrela := PackedVector2Array()
	for k in 6:
		estrela.append(Vector2.from_angle(-PI / 2 + k * TAU * 2.0 / 5.0 if k < 5 else -PI / 2) * r * 0.34)
	no.draw_polyline(estrela, Color(luz, 0.25), 3.0, true)
	# borda e pilares
	no.draw_arc(Vector2.ZERO, r, 0, TAU, 128, Color(luz, 0.85), 8.0, true)
	no.draw_arc(Vector2.ZERO, r - 24.0, 0, TAU, 128, Color(luz, 0.3), 3.0, true)
	for k in 10:
		var a := k * TAU / 10.0 + 0.31
		var p := Vector2.from_angle(a) * (r - 60.0)
		no.draw_circle(p + Vector2(4, 6), 24.0, Color(0, 0, 0, 0.35))
		no.draw_circle(p, 24.0, base.lightened(0.25))
		no.draw_circle(p, 17.0, base.lightened(0.12))
		no.draw_circle(p, 7.0, Color(luz, 0.85))
	# portal de saída
	var pt := portal_boss(id) - c
	no.draw_circle(pt, 62.0, Color(0.25, 0.55, 1.0, 0.18))
	no.draw_arc(pt, 52.0, 0, TAU, 48, Color(0.5, 0.8, 1.0, 0.9), 5.0, true)
	no.draw_arc(pt, 36.0, 0, TAU, 40, Color(0.7, 0.9, 1.0, 0.6), 3.0, true)
	no.draw_circle(pt, 20.0, Color(0.8, 0.95, 1.0, 0.5))
	no.draw_string(ThemeDB.fallback_font, pt + Vector2(-60, 86), "SAIR", HORIZONTAL_ALIGNMENT_CENTER, 120, 22, Color(0.8, 0.95, 1.0))
	no.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Lados do contorno do estado que NÃO são divisa com outro estado criado: [[a, b], ...] no mapa.
func bordas_externas(id: String) -> Array:
	var poly: PackedVector2Array = poligonos_estado[id]
	var lados: Array = []
	for k in poly.size():
		var a := poly[k]
		var b := poly[(k + 1) % poly.size()]
		var divisa := false
		for outro in poligonos_estado.keys():
			if outro == id:
				continue
			var p2: PackedVector2Array = poligonos_estado[outro]
			for j in p2.size():
				var c := p2[j]
				var d := p2[(j + 1) % p2.size()]
				if (a.distance_to(c) < 1.0 and b.distance_to(d) < 1.0) or (a.distance_to(d) < 1.0 and b.distance_to(c) < 1.0):
					divisa = true
					break
			if divisa:
				break
		if not divisa:
			lados.append([a, b])
	return lados


## Pedaços do Brasil que ainda não foram criados (contorno do Brasil menos os estados), em volta de BR_ORIGEM.
var _partes_apagadas: Array = []


func partes_apagadas() -> Array:
	if not _partes_apagadas.is_empty():
		return _partes_apagadas
	var resto: Array = [contorno_brasil]
	for id in poligonos_estado.keys():
		var novo: Array = []
		for pedaco in resto:
			novo.append_array(Geometry2D.clip_polygons(pedaco, poligonos_estado[id]))
		resto = novo
	_partes_apagadas = resto
	return resto


func _desenhar_terra_apagada(no: Node2D) -> void:
	# desenha em volta de BR_ORIGEM (coordenadas menores: a conta do polígono não perde precisão)
	no.draw_set_transform(BR_ORIGEM)
	for pedaco: PackedVector2Array in partes_apagadas():
		var local := PackedVector2Array()
		for q in pedaco:
			local.append(q - BR_ORIGEM)
		no.draw_colored_polygon(local, COR_TERRA_APAGADA)
		local.append(local[0])
		no.draw_polyline(local, Color(0.1, 0.11, 0.1), 10.0)
	# borda de cada estado criado com a terra apagada: névoa (a divisa entre dois estados criados fica sem névoa)
	for id in poligonos_estado.keys():
		var local := PackedVector2Array()
		for seg in bordas_externas(id):
			local.append_array(PackedVector2Array([seg[0] - BR_ORIGEM, seg[1] - BR_ORIGEM]))
		no.draw_multiline(local, Color(0.75, 0.78, 0.8, 0.18), 90.0)
		no.draw_multiline(local, Color(0.85, 0.88, 0.9, 0.25), 30.0)
	no.draw_set_transform(Vector2.ZERO)


## Textura do chão: 2 pixels por célula, com a borda de cada célula "tremida" (fica orgânica),
## um granulado leve e uma margem clara onde a terra encosta na água doce.
## Mapa grande (Brasil): células "lisas" (iguais às 4 vizinhas, como o oceano e a terra ainda não criada)
## são pintadas em faixas de uma vez; só as outras passam pelo tremido pixel a pixel.
func _imagem_chao() -> Image:
	var cor_agua := Color(0.16, 0.29, 0.37)
	var cor_pantano := Color(0.1, 0.13, 0.12)
	var cor_gelo_agua := Color(0.3, 0.45, 0.55)
	var cor_mangue_agua := Color(0.2, 0.28, 0.25)
	var cor_oceano := Color(0.08, 0.2, 0.34)
	var largura := colunas * SUB
	var altura := linhas * SUB
	var img := Image.create(largura, altura, false, Image.FORMAT_RGB8)
	img.fill(cor_oceano)
	# só onde há terra: o mapa antigo e a caixa de cada estado criado (o resto é oceano liso)
	var regioes: Array = [Rect2i(0, 0, mini(colunas, int(BR_INICIO / CELULA)), mini(linhas, int(ALTURA_ANTIGA / CELULA)))]
	for id in caixas_estado.keys():
		var c: Rect2 = caixas_estado[id]
		var r := Rect2i(int(c.position.x / CELULA) - 2, int(c.position.y / CELULA) - 2, int(c.size.x / CELULA) + 5, int(c.size.y / CELULA) + 5)
		regioes.append(r.intersection(Rect2i(0, 0, colunas, linhas)))
	# cor final de cada célula e se é margem (terra encostada em lago/rio)
	var final := cores.duplicate()
	for reg: Rect2i in regioes:
		for y in range(reg.position.y, reg.end.y):
			for x in range(reg.position.x, reg.end.x):
				var i := y * colunas + x
				if mar[i] == 1:
					continue
				if agua[i] == 1:
					var pos := Vector2(x * CELULA, y * CELULA)
					if pos.x >= BR_INICIO:
						final[i] = Color(0.18, 0.32, 0.38) if estado_em(pos) == "ba" else cor_mangue_agua
					else:
						final[i] = cor_gelo_agua if na_ilha3(pos) else cor_agua.lerp(cor_pantano, escuridao(pos))
				elif _encosta_em_agua(x, y):
					final[i] = cores[i].lerp(Color(0.62, 0.58, 0.45), 0.35)  # margem (areia molhada)
	var dados := img.get_data()
	for reg: Rect2i in regioes:
		for cy0 in range(reg.position.y, reg.end.y):
			for cx0 in range(reg.position.x, reg.end.x):
				var i0 := cy0 * colunas + cx0
				var c0 := final[i0]
				if c0 == cor_oceano and (cx0 == 0 or final[i0 - 1] == c0) and (cx0 == colunas - 1 or final[i0 + 1] == c0) \
						and (cy0 == 0 or final[i0 - colunas] == c0) and (cy0 == linhas - 1 or final[i0 + colunas] == c0):
					continue  # oceano liso: já está pintado
				for oy in SUB:
					var sy := cy0 * SUB + oy
					for ox in SUB:
						var sx := cx0 * SUB + ox
						var h := ((sx * 73856093) ^ (sy * 19349663)) & 0xFFFF
						var h2 := ((sx * 83492791) ^ (sy * 2971215073)) & 0xFFFF
						# borda tremida: às vezes pega a cor da célula vizinha
						var cx := clampi(int((sx + (h / 65535.0 - 0.5) * 1.1) / SUB), 0, colunas - 1)
						var cy := clampi(int((sy + (h2 / 65535.0 - 0.5) * 1.1) / SUB), 0, linhas - 1)
						var c := final[cy * colunas + cx]
						var grao := 1.0 + ((h ^ h2) & 0xFF) / 255.0 * 0.07 - 0.035
						var k := (sy * largura + sx) * 3
						dados[k] = clampi(int(c.r * grao * 255.0), 0, 255)
						dados[k + 1] = clampi(int(c.g * grao * 255.0), 0, 255)
						dados[k + 2] = clampi(int(c.b * grao * 255.0), 0, 255)
	return Image.create_from_data(largura, altura, false, Image.FORMAT_RGB8, dados)


func _encosta_em_agua(x: int, y: int) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx := x + d.x
		var ny := y + d.y
		if nx < 0 or ny < 0 or nx >= colunas or ny >= linhas:
			continue
		var j := ny * colunas + nx
		if agua[j] == 1 and mar[j] == 0:
			return true
	return false


## Tufos de grama, flores, pedrinhas, neve... espalhados pelo chão. Entram no desenho do pedaço
## (são desenhados uma vez só, como as árvores).
func _detalhes_do_chao(grupos: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4321
	var px := int(ceil(TAMANHO.x / TAM_PEDACO))
	var py := int(ceil(TAMANHO.y / TAM_PEDACO))
	for cy in py:
		for cx in px:
			for _n in 22:
				var p := Vector2((cx + rng.randf()) * TAM_PEDACO, (cy + rng.randf()) * TAM_PEDACO)
				var tipo := rng.randi() % 5
				if p.x >= TAMANHO.x or p.y >= TAMANHO.y or is_agua(p) or is_estrada(p) or e_montanha(p) or _perto_de_vila(p, 300.0):
					continue
				var i := _celula(p)
				if i < 0 or cores[i].a <= 0.0:
					continue
				if alem_mar(p) and not (ILHA.has_point(p) or ILHA3.has_point(p) or ANDAR_CIMA.has_point(p) or no_brasil(p)):
					continue  # mar aberto e terra do Brasil ainda não criada
				_no_pedaco(grupos, p, ["detalhe", p, tipo, rng.randf()])


func _desenhar_pracas(no: Node2D) -> void:
	var fonte := ThemeDB.fallback_font
	for v in vilas:
		var c: Vector2 = v["centro"]
		# praça redonda de pedra
		no.draw_set_transform(c)
		no.draw_circle(Vector2.ZERO, 190.0, Color(0.3, 0.28, 0.26, 0.35))
		no.draw_circle(Vector2.ZERO, 180.0, Color(0.42, 0.39, 0.35, 0.3))
		var rng := RandomNumberGenerator.new()
		rng.seed = int(c.x + c.y)
		for _k in 45:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 170.0
			var q := Vector2.from_angle(a) * r
			no.draw_rect(Rect2(q - Vector2(9, 6), Vector2(18, 12)), Color(0.52, 0.49, 0.44, 0.35).darkened(rng.randf() * 0.2))
		no.draw_arc(Vector2.ZERO, 190.0, 0, TAU, 64, Color(0.25, 0.23, 0.21, 0.45), 3.0, true)
		# placa com o nome da vila (poste + tábua), ao lado da entrada norte
		var placa := Vector2(150, -215)
		no.draw_rect(Rect2(placa + Vector2(-4, -8), Vector2(8, 44)), Color(0.35, 0.24, 0.14))
		var nome: String = v["nome"]
		var largura := fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 24.0
		var tabua := Rect2(placa + Vector2(-largura / 2.0, -40), Vector2(largura, 32))
		no.draw_rect(Rect2(tabua.position + Vector2(3, 4), tabua.size), Color(0, 0, 0, 0.35))
		no.draw_rect(tabua, Color(0.55, 0.38, 0.2))
		no.draw_rect(tabua, Color(0.3, 0.2, 0.1), false, 2.5)
		no.draw_string(fonte, tabua.position + Vector2(12, 23), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.93, 0.75))
		no.draw_set_transform(Vector2.ZERO)


func _no_pedaco(grupos: Dictionary, pos: Vector2, coisa: Array) -> void:
	var chave := _chave(pos)
	if not grupos.has(chave):
		grupos[chave] = []
	grupos[chave].append(coisa)


func _desenhar_estrada(no: Node2D, partes: Array) -> void:
	var borda := Color(0.3, 0.24, 0.17)
	var terra := Color(0.47, 0.39, 0.27)
	var meio := Color(0.53, 0.45, 0.32)
	for rota in partes:
		no.draw_polyline(rota, borda, 50.0)
	for rota in partes:
		no.draw_polyline(rota, terra, 40.0)
	for rota in partes:
		no.draw_polyline(rota, meio, 6.0)


func _desenhar_pedaco(no: Node2D, coisas: Array, lista_arvores: Array) -> void:
	# detalhes do chão: todos os risquinhos do pedaço numa chamada só
	var riscos := PackedVector2Array()
	var cores_riscos := PackedColorArray()
	for coisa in coisas:
		if String(coisa[0]) == "detalhe":
			_detalhe(no, coisa[1], coisa[2], coisa[3], riscos, cores_riscos)
	if riscos.size() > 0:
		no.draw_multiline_colors(riscos, cores_riscos, 1.8)
	for coisa in coisas:
		match String(coisa[0]):
			"reflexo":
				var p: Vector2 = coisa[1]
				var cor := Color(0.24, 0.38, 0.46) if not coisa[2] else Color(0.35, 0.5, 0.62)
				no.draw_line(p, p + Vector2(28, 0), cor, 2.0)
				if coisa[2]:
					no.draw_line(p + Vector2(10, 14), p + Vector2(30, 14), Color(cor, 0.6), 2.0)
			"rocha":
				var p: Vector2 = coisa[1][0]
				var r: float = coisa[1][1]
				var pedra: Color = coisa[1][2]
				if coisa[1].size() > 3:
					# quebrada por um monstro: só cascalho
					for k in 4:
						_disco(no, p + Vector2.from_angle(k * 1.7) * r * 0.5, r * 0.18, pedra.darkened(0.1))
					continue
				_disco(no, p + Vector2(4, 5), r, Color(0, 0, 0, 0.25))
				_disco(no, p, r, pedra.darkened(0.15))
				_disco(no, p + Vector2(-1, -1), r * 0.88, pedra)
				_disco(no, p + Vector2(-r * 0.25, -r * 0.25), r * 0.42, pedra.lightened(0.1))
			"pilar":
				var p: Vector2 = coisa[1]
				var r: float = coisa[2]
				_disco(no, p + Vector2(8, 10), r * 1.1, Color(0, 0, 0, 0.35))
				_disco(no, p, r * 1.15, Color(0.3, 0.28, 0.26))
				_disco(no, p, r, Color(0.55, 0.52, 0.47))
				for k in 8:
					var a := k * TAU / 8.0
					no.draw_line(p + Vector2.from_angle(a) * r * 0.35, p + Vector2.from_angle(a) * r * 0.95, Color(0.42, 0.4, 0.36), 1.5)
				_disco(no, p, r * 0.32, Color(0.62, 0.6, 0.55))
				if fmod(p.x * 0.7, 5.0) < 1.5:
					no.draw_line(p + Vector2(-r * 0.6, -r * 0.2), p + Vector2(r * 0.1, r * 0.5), Color(0.25, 0.23, 0.2), 2.0)  # rachadura
			"escada":
				var p: Vector2 = coisa[1]
				var sobe: bool = coisa[2]
				var ret := Rect2(p - Vector2(60, 46), Vector2(120, 92))
				no.draw_rect(Rect2(ret.position + Vector2(8, 10), ret.size), Color(0, 0, 0, 0.35))
				no.draw_rect(ret, Color(0.42, 0.4, 0.37))
				for k in 6:
					var y := ret.position.y + 8 + k * 14
					var cor := Color(0.55, 0.52, 0.48).darkened(k * 0.08 if sobe else (5 - k) * 0.08)
					no.draw_rect(Rect2(Vector2(ret.position.x + 8, y), Vector2(ret.size.x - 16, 10)), cor)
				no.draw_rect(ret, Color(0.15, 0.14, 0.13), false, 3.0)
				var seta := -1.0 if sobe else 1.0
				no.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 18 * seta), p + Vector2(-12, -4 * seta), p + Vector2(12, -4 * seta)]), Color(1, 0.85, 0.4, 0.9))
			"pico":
				var p: Vector2 = coisa[1]
				var h: float = coisa[2]
				var base_e := p + Vector2(-h * 0.7, h * 0.35)
				var base_d := p + Vector2(h * 0.7, h * 0.35)
				var topo := p + Vector2(0, -h * 0.6)
				no.draw_colored_polygon(PackedVector2Array([base_e, topo, base_d]), Color(0.3, 0.28, 0.3))
				no.draw_colored_polygon(PackedVector2Array([topo, base_d, p + Vector2(h * 0.1, h * 0.35)]), Color(0.22, 0.2, 0.23))
				no.draw_colored_polygon(PackedVector2Array([topo, topo.lerp(base_e, 0.3), topo + Vector2(0, h * 0.25), topo.lerp(base_d, 0.3)]), Color(0.9, 0.92, 0.95))
	for a in lista_arvores:
		_desenhar_arvore(no, a)


## Um detalhe do chão conforme a região. Risquinhos vão para a lista (uma chamada só no fim).
func _detalhe(no: Node2D, p: Vector2, tipo: int, sorte: float, riscos: PackedVector2Array, cores_riscos: PackedColorArray) -> void:
	var base := cores[_celula(p)]
	if p.x >= BR_INICIO:
		# mangue: tocas de caranguejo, raizinhas saindo da lama e capim
		if tipo < 2:
			_disco(no, p, 3.2 + sorte * 2.2, base.darkened(0.5))
			_disco(no, p + Vector2(1, -1), 1.6 + sorte, Color(0.05, 0.04, 0.03))
		elif tipo < 4:
			var raiz := Color(0.32, 0.22, 0.14, 0.9)
			for k in 3:
				var a := sorte * 6.0 + k * 2.1
				riscos.append(p)
				riscos.append(p + Vector2.from_angle(a) * (8.0 + k * 2.0))
				cores_riscos.append(raiz)
		else:
			_riscos_tufo(p, Color(0.3, 0.42, 0.22, 0.8), riscos, cores_riscos, 4, 11.0)
		return
	if na_ilha3(p):
		# neve brilhando / lasquinha de gelo
		if tipo < 3:
			_riscos_tufo(p, Color(base.lightened(0.3), 0.8), riscos, cores_riscos, 3, 7.0)
		else:
			_disco(no, p, 3.5, Color(0.85, 0.95, 1.0, 0.7))
		return
	if no_andar_cima(p):
		# rachaduras na pedra
		riscos.append_array(PackedVector2Array([p, p + Vector2(14, 6), p + Vector2(14, 6), p + Vector2(22, 3)]))
		for _k in 2:
			cores_riscos.append(base.darkened(0.3))
		return
	if na_ilha(p) and norte_da_ilha(p) > 0.5:
		if tipo == 0:
			_disco(no, p, 2.5, Color(1.0, 0.45, 0.12, 0.8))  # brasa
		else:
			_disco(no, p, 4.0 + sorte * 3.0, base.darkened(0.25))  # cinza
		return
	if escuridao(p) > 0.5:
		_riscos_tufo(p, Color(0.35, 0.28, 0.38), riscos, cores_riscos, 3, 9.0)
		return
	if e_leste(p) and p.x >= INICIO_COSTA - 100.0:
		_disco(no, p, 2.5 + sorte * 2.5, Color(0.85, 0.8, 0.68))  # conchinha/pedrinha
		return
	if zona(p) > 0.62 and not e_leste(p) and not na_ilha(p):
		if tipo < 2:
			_disco(no, p, 3.0 + sorte * 3.0, base.darkened(0.2))  # pedrinha
		else:
			_riscos_tufo(p, Color(base.lightened(0.15), 0.8), riscos, cores_riscos, 2, 6.0)
		return
	# grama, com uma florzinha de vez em quando
	_riscos_tufo(p, Color(base.lightened(0.12), 0.8), riscos, cores_riscos, 4, 10.0)
	if tipo == 0:
		var flor: Color = [Color(0.95, 0.85, 0.3), Color(0.95, 0.5, 0.6), Color(0.75, 0.6, 1.0), Color(1, 1, 1)][int(sorte * 4.0) % 4]
		_disco(no, p + Vector2(6, -3), 2.6, flor)


func _riscos_tufo(p: Vector2, cor: Color, riscos: PackedVector2Array, cores_riscos: PackedColorArray, n: int, alto: float) -> void:
	for k in n:
		var x := (k - (n - 1) / 2.0) * 3.0
		riscos.append(p + Vector2(x, 0))
		riscos.append(p + Vector2(x * 1.6, -alto * (0.7 + 0.3 * float(k % 2))))
		cores_riscos.append(cor)


## Árvores vistas de cima: sombra, tronco aparecendo, copa em camadas.
func _desenhar_arvore(no: Node2D, a: Dictionary) -> void:
	var p: Vector2 = a["pos"]
	var r: float = a["raio"]
	var tipo: String = a["tipo"]
	if float(a["toco_ate"]) > 0.0:
		# toco cortado
		_disco(no, p + Vector2(2, 3), r * 0.34, Color(0, 0, 0, 0.3))
		_disco(no, p, r * 0.32, Color(0.4, 0.27, 0.15))
		_disco(no, p, r * 0.24, Color(0.72, 0.58, 0.38))
		no.draw_arc(p, r * 0.14, 0, TAU, 12, Color(0.55, 0.4, 0.24), 1.5)
		return
	var semente := p.x * 0.13 + p.y * 0.07
	match tipo:
		"mangue":
			# mangue visto de cima: raízes em arco saindo para os lados e copa baixa (desenha em volta do zero)
			no.draw_set_transform(p)
			_disco(no, Vector2(8, 10), r * 1.05, Color(0, 0, 0, 0.3))
			var raiz := Color(0.36, 0.25, 0.16)
			var linhas_raiz := PackedVector2Array()
			for k in 7:
				var ang := k * TAU / 7.0 + fmod(semente, TAU)
				var d := Vector2.from_angle(ang)
				var meio := d * r * 0.9 + d.orthogonal() * r * 0.25
				linhas_raiz.append_array(PackedVector2Array([d * r * 0.2, meio, meio, d * r * 1.35]))
			no.draw_multiline(linhas_raiz, raiz, 3.0)  # todas as raízes numa chamada só
			var copa := Color(0.1, 0.27, 0.14)
			_disco(no, Vector2.ZERO, r * 1.0, copa.darkened(0.3))
			for k in 4:
				var c := Vector2.from_angle(k * TAU / 4.0 + semente * 0.5) * r * 0.42
				_disco(no, c, r * 0.52, copa)
			_disco(no, Vector2(-r * 0.15, -r * 0.2), r * 0.38, copa.lightened(0.14))
			_disco(no, Vector2(r * 0.25, -r * 0.3), r * 0.16, Color(0.75, 0.72, 0.35))  # florzinha amarela do mangue
			no.draw_set_transform(Vector2.ZERO)
		"mandacaru":
			# cacto visto de cima: braços em cruz saindo do tronco, com costelas e espinhos (desenha em volta do zero)
			no.draw_set_transform(p)
			_disco(no, Vector2(6, 8), r * 0.75, Color(0, 0, 0, 0.3))
			var cacto := Color(0.24, 0.42, 0.3)
			var bracos := PackedVector2Array()
			for k in 4:
				var d := Vector2.from_angle(k * TAU / 4.0 + fmod(semente, 1.0))
				bracos.append_array(PackedVector2Array([Vector2.ZERO, d * r * 0.8, d * r * 0.8, d * r * 0.8 + d.orthogonal() * r * 0.35]))
			no.draw_multiline(bracos, cacto.darkened(0.35), r * 0.36)
			no.draw_multiline(bracos, cacto, r * 0.24)
			_disco(no, Vector2.ZERO, r * 0.42, cacto.darkened(0.2))
			_disco(no, Vector2.ZERO, r * 0.3, cacto.lightened(0.1))
			for k in 8:
				var d2 := Vector2.from_angle(k * TAU / 8.0)
				no.draw_line(d2 * r * 0.3, d2 * r * 0.48, Color(0.92, 0.88, 0.7), 1.0)
			_disco(no, Vector2(r * 0.1, -r * 0.1), r * 0.1, Color(0.9, 0.4, 0.5))   # flor
			no.draw_set_transform(Vector2.ZERO)
		"seca":
			# arbusto da caatinga: galhos cinzentos e retorcidos com pouquíssimas folhas
			no.draw_set_transform(p)
			_disco(no, Vector2(5, 7), r * 0.7, Color(0, 0, 0, 0.3))
			var galho := Color(0.55, 0.52, 0.48)
			var galhos := PackedVector2Array()
			for k in 7:
				var ang := k * TAU / 7.0 + fmod(semente, TAU)
				var meio := Vector2.from_angle(ang) * r * 0.55
				var fim := meio + Vector2.from_angle(ang + 0.5 * sin(semente + k)) * r * 0.5
				galhos.append_array(PackedVector2Array([Vector2.ZERO, meio, meio, fim]))
			no.draw_multiline(galhos, galho.darkened(0.3), 3.2)
			no.draw_multiline(galhos, galho, 2.0)
			for k in 4:
				_disco(no, Vector2.from_angle(k * 1.7 + semente) * r * 0.75, r * 0.16, Color(0.45, 0.5, 0.3))
			_disco(no, Vector2.ZERO, r * 0.2, galho.darkened(0.15))
			no.draw_set_transform(Vector2.ZERO)
		"cerrado":
			# árvore torta do cerrado: tronco grosso e retorcido aparecendo, copa baixa e rala, verde-amarelada
			no.draw_set_transform(p)
			_disco(no, Vector2(7, 9), r * 0.95, Color(0, 0, 0, 0.28))
			var tronco := Color(0.36, 0.26, 0.17)
			no.draw_polyline(PackedVector2Array([Vector2(-r * 0.5, r * 0.5), Vector2(-r * 0.1, r * 0.1), Vector2(r * 0.2, r * 0.25), Vector2(r * 0.55, -r * 0.2)]), tronco, 4.5)
			var copa := Color(0.38, 0.45, 0.2)
			for k in 4:
				var c := Vector2.from_angle(k * TAU / 4.0 + semente) * r * 0.45
				_disco(no, c, r * 0.48, copa.darkened(0.25))
			for k in 4:
				var c := Vector2.from_angle(k * TAU / 4.0 + semente) * r * 0.45
				_disco(no, c + Vector2(-1.5, -1.5), r * 0.38, copa)
			_disco(no, Vector2(-r * 0.2, -r * 0.25), r * 0.22, copa.lightened(0.18))
			no.draw_set_transform(Vector2.ZERO)
		"mata":
			# árvore da Mata Atlântica: copa grande e fechada, em camadas, com cipó e flor de ipê às vezes
			no.draw_set_transform(p)
			_disco(no, Vector2(8, 10), r * 1.15, Color(0, 0, 0, 0.32))
			var copa := Color(0.08, 0.26, 0.12)
			for k in 6:
				var c := Vector2.from_angle(k * TAU / 6.0 + semente) * r * 0.58
				_disco(no, c, r * 0.6, copa.darkened(0.3))
			for k in 6:
				var c := Vector2.from_angle(k * TAU / 6.0 + semente) * r * 0.52
				_disco(no, c, r * 0.5, copa)
			_disco(no, Vector2.ZERO, r * 0.65, copa.lightened(0.06))
			_disco(no, Vector2(-r * 0.2, -r * 0.25), r * 0.32, copa.lightened(0.18))
			if fmod(semente * 7.0, 10.0) > 8.2:
				for k in 5:
					_disco(no, Vector2.from_angle(k * 1.3 + semente) * r * 0.4, r * 0.18, Color(0.95, 0.75, 0.2))  # ipê amarelo
			no.draw_set_transform(Vector2.ZERO)
		"palmeira":
			# folhas longas saindo do centro
			_disco(no, p + Vector2(7, 9), r * 0.7, Color(0, 0, 0, 0.3))
			for k in 7:
				var ang := k * TAU / 7.0 + semente
				var dir := Vector2.from_angle(ang)
				var lado := dir.orthogonal()
				var fim := p + dir * r * 1.25
				no.draw_colored_polygon(PackedVector2Array([p + lado * 2.0, p + dir * r * 0.6 + lado * r * 0.22, fim, p + dir * r * 0.6 - lado * r * 0.22, p - lado * 2.0]), Color(0.18, 0.45, 0.2).darkened(0.15 * (k % 2)))
				no.draw_line(p, fim, Color(0.3, 0.55, 0.25), 1.2)
			_disco(no, p, r * 0.2, Color(0.45, 0.32, 0.18))
			_disco(no, p + Vector2(3, 2), r * 0.1, Color(0.35, 0.5, 0.2))
		"queimada":
			# tronco carbonizado com brasas nas pontas
			var carvao := Color(0.12, 0.1, 0.09)
			_disco(no, p + Vector2(5, 7), r * 0.45, Color(0, 0, 0, 0.35))
			for k in 4:
				var ang := k * TAU / 4.0 + semente
				var fim := p + Vector2.from_angle(ang) * r * 0.7
				no.draw_line(p, fim, carvao, 4.0)
				_disco(no, fim, 2.2, Color(1.0, 0.45, 0.12))
			_disco(no, p, r * 0.3, carvao)
			_disco(no, p, r * 0.14, Color(0.9, 0.35, 0.1))
		"morta":
			var galho := Color(0.3, 0.25, 0.33)
			_disco(no, p + Vector2(5, 7), r * 0.6, Color(0, 0, 0, 0.35))
			for k in 6:
				var ang := k * TAU / 6.0 + p.x * 0.01
				var fim := p + Vector2.from_angle(ang) * r * (0.8 + 0.3 * sin(p.y + k))
				no.draw_line(p, fim, galho, 3.0)
				no.draw_line(fim, fim + Vector2.from_angle(ang + 0.6) * r * 0.35, galho, 2.0)
			_disco(no, p, r * 0.28, galho.lightened(0.05))
		"cristal":
			# aglomerado de cristais de gelo (vistos de cima): lascas saindo do centro
			_disco(no, p + Vector2(7, 9), r * 0.8, Color(0, 0, 0.1, 0.3))
			_disco(no, p, r * 0.95, Color(0.55, 0.75, 1.0, 0.12))
			for k in 6:
				var ang := k * TAU / 6.0 + semente
				var dir := Vector2.from_angle(ang)
				var lado := dir.orthogonal()
				var comp := r * (0.75 + 0.35 * absf(sin(semente * 3.0 + k)))
				var base_l := r * 0.2
				var pts := PackedVector2Array([p - lado * base_l, p + dir * comp * 0.7 - lado * base_l * 0.9, p + dir * comp, p + dir * comp * 0.7 + lado * base_l * 0.9, p + lado * base_l])
				no.draw_colored_polygon(pts, Color(0.45, 0.62, 0.9) if k % 2 == 0 else Color(0.55, 0.5, 0.85))
				no.draw_colored_polygon(PackedVector2Array([p, p + dir * comp * 0.7 - lado * base_l * 0.9, p + dir * comp]), Color(0.75, 0.88, 1.0))
			_disco(no, p, r * 0.22, Color(0.85, 0.95, 1.0))
		"pinheiro", "nevado":
			# estrelas sobrepostas, da maior (escura) para a menor (clara)
			_disco(no, p + Vector2(7, 9), r * 0.95, Color(0, 0, 0, 0.3))
			var escuro := Color(0.08, 0.2, 0.12) if tipo == "pinheiro" else Color(0.14, 0.24, 0.2)
			var claro := Color(0.18, 0.38, 0.22) if tipo == "pinheiro" else Color(0.26, 0.4, 0.34)
			for camada in 3:
				var rc := r * (1.0 - camada * 0.27)
				var cor := escuro.lerp(claro, camada / 2.0)
				var pts := PackedVector2Array()
				var pontas := 9 - camada
				for k in pontas * 2:
					var ang := k * PI / pontas + semente + camada * 0.3
					pts.append(p + Vector2.from_angle(ang) * (rc if k % 2 == 0 else rc * 0.68))
				no.draw_colored_polygon(pts, cor)
				if tipo == "nevado":
					for k in pontas:
						var ang := k * TAU / pontas + semente + camada * 0.3
						_disco(no, p + Vector2.from_angle(ang) * rc * 0.78, rc * 0.12, Color(0.92, 0.94, 0.97))
			_disco(no, p, r * 0.13, Color(0.4, 0.3, 0.18) if tipo == "pinheiro" else Color(0.95, 0.96, 0.98))
		_:
			# carvalho: tufos redondos com contorno escuro e luz no canto
			var copa := Color(0.13, 0.3, 0.17)
			_disco(no, p + Vector2(7, 9), r * 1.05, Color(0, 0, 0, 0.3))
			_disco(no, p + Vector2(r * 0.35, r * 0.55), r * 0.22, Color(0.36, 0.25, 0.14))  # tronco aparecendo
			var tufos := PackedVector2Array()
			for k in 5:
				tufos.append(p + Vector2.from_angle(k * TAU / 5.0 + semente) * r * 0.48)
			for t in tufos:
				_disco(no, t, r * 0.62, copa.darkened(0.35))
			for t in tufos:
				_disco(no, t, r * 0.55, copa)
			_disco(no, p, r * 0.6, copa.lightened(0.05))
			for k in 3:
				_disco(no, p + Vector2.from_angle(semente + k * 2.1) * r * 0.32 + Vector2(-r * 0.15, -r * 0.2), r * 0.24, copa.lightened(0.16))
	if int(a["cortes"]) > 0:
		# marcas de machado
		no.draw_line(p + Vector2(-r * 0.2, r * 0.3), p + Vector2(r * 0.2, r * 0.4), Color(0.9, 0.8, 0.6), 2.0)


## Círculo com poucos lados (bem mais barato que draw_circle, que usa dezenas de vértices).
func _disco(no: Node2D, c: Vector2, r: float, cor: Color) -> void:
	if r < 3.0:
		no.draw_circle(c, r, cor)  # muito pequeno para virar polígono
		return
	var lados := 10 if r < 12.0 else 14
	var pts := PackedVector2Array()
	pts.resize(lados)
	if c.x > 14000.0:
		# longe da origem (ilha 3) a conta do polígono perde precisão: desenha em volta do zero e desloca
		for i in lados:
			pts[i] = Vector2(cos(TAU * i / lados), sin(TAU * i / lados)) * r
		no.draw_set_transform(c)
		no.draw_colored_polygon(pts, cor)
		no.draw_set_transform(Vector2.ZERO)
		return
	for i in lados:
		pts[i] = c + Vector2(cos(TAU * i / lados), sin(TAU * i / lados)) * r
	no.draw_colored_polygon(pts, cor)
