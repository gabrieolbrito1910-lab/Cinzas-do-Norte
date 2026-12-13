# Histórico — Cinzas do Norte

Registro de tudo que foi feito no jogo, sessão por sessão: o que o dono pediu, o que entrou,
as decisões tomadas e o que ficou para depois. Mais recente no topo.
O que ainda falta fazer fica em `PENDENCIAS.md`; como trabalhar no código fica em `CLAUDE.md`.

---

## 12/12 noite (2) — fôlego do mago, relatório de lag e de XP/h, bot mais leve
**Pedido:** "o mago tá ficando sem fôlego" no single (só o mago; se fosse com todos, pôr regeneração de fôlego no set dourado).
Lag de 5–10 FPS jogando: "você precisava de informações para saber por que tá tendo esse lag"; e se as taxas de XP das hunts
chegam até mim: "dá para desenvolver alguma coisa dentro do jogo para gerar dados?"

**Feito:**
- Fôlego: as calças douradas do guerreiro e do arqueiro tinham roubo de fôlego (1%) e a do mago não. Calça do Sol Eterno +1% e
  Calça do Abismo (mítica) +1,5% (as forjadas também). Medido Pisadeira, mago 614 single, set dourado, 400 s: tempo parado
  esperando fôlego 18 s (5%, e crescia com o tempo) → 0 s; XP/h igual (~311–321 kk/h). Arqueiro já era 0%.
- Diagnóstico no jogo (`scripts/diagnostico.gd`): mede o FPS de segundo em segundo. Abaixo de 25 FPS guarda uma foto do momento
  (lugar, monstros acordados/na tela/perto, projéteis, efeitos, textos, chamadas de desenho, nós, pares de física, memória, bot e
  grupo, e quantos ms cada parte do código gastou: inimigos, bot, jogador, projéteis, hud, mundo, main). Guarda também o FPS médio
  por lugar e cada hunt (lugar, vocação/modo, bot, nível, minutos, XP/h, abates/min, % sem bicho perto, mortes, poções/h).
  Fica salvo no celular e vai junto com as notas do microfone no "Enviar ao GitHub" (etiqueta `diagnostico` além da `nota-dev`);
  sem nota, o botão manda só o relatório. Cada nota agora leva o FPS dos últimos 10 s e o estado certo (antes todo o Brasil dizia "Pernambuco").
- O próprio relatório achou um lag: o bot varria os ~2200 monstros do mapa 7 vezes por passo de física e os ~2200 spawns quando não
  tinha monstro perto. Agora guarda só os monstros a até 2200 px (refaz a cada 0,15 s) e os spawns da área (a cada 5 s).
  Medido no PC (xvfb, mula, guerreiro 614 lurando): bot 220–234 ms por segundo → 52–61 ms. XP/h igual.
- Testes novos (fôlego do mago, quedas de FPS, hunts, tamanho do endereço, salvar): todos passaram.

**Decisões minhas:** o relatório não sai sozinho do celular (precisaria pôr uma senha do GitHub dentro do APK): vai pelo mesmo
botão das notas. Queda = abaixo de 25 FPS; os 15 s depois de abrir/voltar ao jogo não contam.

## 12/12 noite — hunt um por um mais junta, Pisadeira a melhor
**Pedido:** "Coloque mais junto e diminua um pouco o dano, o que importa é que a exp hora tem que bater. Pisadeira tem que ser a melhor
hunt single sem justificativas."

**Feito:**
- Monstros de um por um mais juntos (espaço mínimo por parte): Minas Saci 40 (210 px), Alma penada 38 (210 px), Pisadeira 52 (180 px);
  Bahia garimpeiro 83, curupira 90, caipora 80; PE perna cabeluda 24, caranguejo-rei 18 (200 px).
- Dano do single +45% → +20%.
- Pisadeira: XP 110 mil → 120 mil; dano 520 → 400 e rajada 4 → 3 (com eles juntos o mago morria em 14 s).
- Medido 8 min, nível 500, set dourado: Pisadeira mago 269,7 kk/h e arqueiro 206,8; Alma penada mago 189,8 e arqueiro 181,2;
  Saci mago 170,2 e arqueiro 159,7. Pisadeira mago nível 520 com set laranja (como o do dono): 231,3 kk/h sem morrer (5 min).
  Guerreiro lurando mula (rodada anterior): 124,7.
- Teste: Pisadeira com mais XP por vida e a hunt mais cheia de Minas.

**Decisões minhas:** Bahia e PE ficaram mais cheias também (sem medir o XP/h lá); a Pisadeira passa do teto antigo de 110 mil (pedido do dono).

## 12/12 fim de tarde — hunt um por um vazia
**Pedido:** "Hunt single não está funcionando, muito pouco bicho, como bateu essa exp?" / "Boneco fica muito tempo rodando sem bicho."

**O que estava errado:** a conta da rodada anterior (144 kk/h) veio de um teste de 3 minutos que começava com a hunt cheia. Num jogo de
verdade a Serra do Espinhaço tinha só 26 Sacis numa área do tamanho das partes de horda (~110 mulas), voltando em 2 min.

**Feito:**
- Monstros de matar um por um em PE, BA e MG: pedido 2,5x e espaço mínimo 330 → 260 px. Ficou: Saci 26 → 44, alma penada → 34,
  Pisadeira → 26, garimpeiro → 50, curupira → 75, caipora → 49, perna cabeluda → 14, caranguejo-rei → 12 (o espaço da parte limita).
- Tempo para voltar: testei 60 s (single deu 2x o lurar: Saci 305 kk/h) e deixei 120 s como os outros.
- Os +15% de XP no um por um saíram (com a hunt cheia não precisa).
- Teste de hunt mostra abates por minuto e o tempo sem bicho perto. Medido 8 min, nível 500, set dourado: mago no Saci 190,6 kk/h
  (30 abates/min, 19% do tempo sem Saci perto); arqueiro na Pisadeira 153,5 kk/h (34% sem bicho); guerreiro lurando mula 124,7 kk/h.

**Decisões minhas:** ficar com o single um pouco acima do lurar em vez de igual, porque o dono reclamou do vazio; a Pisadeira ainda fica
1/3 do tempo sem bicho (a parte do Jequitinhonha é estreita).

## 12/12 tarde — FPS nas mulas, loot automático, cor do dano por elemento, single mais forte
**Pedido:** notas do microfone (12/12 11:07 "está batendo 7 de FPS nas mulas", Sul de Minas, nível 524, cajado astral; 12:09 loot
automático para premium, "o loot cai e já vai para dentro da mochila"); cor do número de dano pela magia (energia azul, fogo cor de fogo,
físico branco, sagrado do arqueiro amarelo, gelo azul-claro, terra verde); mais dano no single para a hunt um por um render tanto quanto a
de lurar e, se precisar, um pouco mais de XP nos monstros.

**Feito:**
- FPS: no celular cada forma desenhada vira uma chamada de desenho. Na horda de mula eram ~915 por quadro: ~300 dos pedaços do mapa
  (árvores, pedras, riscos do chão), ~280 dos botões do HUD. Agora os pedaços perto da tela viram uma textura pronta (até 10 ao mesmo
  tempo, reaproveitadas) e os botões também (só redesenham quando algo muda). Medido no xvfb: horda de mula 915 → ~400 chamadas e
  24 mil → 9 mil primitivas; parado no Sul de Minas 796 → 202; continente 1096 → 329. Prints antes/depois iguais.
- Loot automático (premium, ligado por padrão, linha "Loot direto na mochila" no painel do Bot): o loot do monstro e o prêmio do boss
  entram na mochila na hora (aparece na lista de loot), sem saco no chão. Sem premium ou desligado, cai o saco como antes.
- Número de dano na cor do elemento: físico (golpe, giro, flecha) creme/branco como antes, energia (orbe do mago) azul, fogo (bola e
  explosão) laranja, gelo (orbe do curandeiro) azul-claro, terra (pedrada, terremoto) verde, sagrado (flecha sagrada, chuva de luz) amarelo.
  Print: `tests/captura_dano.gd`.
- Single: +45% (era +25%) e os monstros de matar um por um (os que atacam de longe, no mapa todo) dão +15% de XP (os +15% saíram no fim da tarde).
  Bug achado: o bot do mago quase não atacava monstro que atira de longe (fugia dele e o orbe não chegava): mago no Saci 4,8 kk/h.
  Agora vai para perto e usa o alcance da magia. Medido (nível 500, set dourado, 180–240 s): mago no Saci 4,8 → 143,9 kk/h,
  na Pisadeira 151,7; arqueiro no Saci 101,9 → 143,9; guerreiro lurando mula 139,6 e minerador 150,0. Single ≈ lurar.
- Testes novos (loot automático, cores, elemento em área/orbe, single/XP): todos passaram.

**Decisões minhas:** loot automático começa ligado (dá para desligar no Bot); XP extra só nos monstros de longe (um por um), não nas
hordas, para não mexer no lurar que já estava bom; com isso a Pisadeira dá 126,5 mil (passa do teto antigo de 110 mil, a pedido do dono).

## 12/12 manhã — Minas Gerais (nível 500), Demônio das Cinzas e set mítico, mago x guerreiro, bosses com menos vida
**Pedido:** novo estado para o nível 500 (qual estado e qual faixa de XP); "tentei matar um boss de mago e tomei IK, o guerreiro nem
abaixa a vida, estou inarranhável"; boss novo de nível 500, o único que dropa fragmentos do set novo, "bem mais difícil";
vida dos bosses 45% menor.

**Feito:**
- Vocações (medido no nível 500 com o set dourado contra o Dragão Dourado): o guerreiro cortava 97,6% do dano (escudo × skill de escudo)
  e o mago tomava 131% da vida numa magia. Agora: corte máximo por vocação (`corte_max`: guerreiro 95%, arqueiro 85%, curandeiro 80%,
  mago 75%); mago com "escudo arcano" pelo nível (0,12%/nível até 45%) e 8 de vida por nível (era 6); curandeiro 0,13%/nível até 50%
  e 10 de vida (era 8); nenhum golpe/magia de boss tira mais de 40% da vida de uma vez (`Data.TETO_GOLPE_BOSS`). Mago no 500: magia
  do dragão 131% → 40% (teto), golpe 66% → 30%. Mago mata o dragão sem morrer (22 s). Guerreiro na carranca: 97,5 kk/h, sem morrer.
- Bosses com 45% menos vida: Lobisomem 99 mil, Colosso 286 mil, Anjo 577,5 mil, Dragão 880 mil.
- Demônio das Cinzas (boss 500, arena nova à direita do dragão, carmesim): 2 mi de vida, golpe 5200 que **fura a defesa** (`perfura` 0,18:
  pelo menos 18% entra, então o guerreiro sente), 4 magias (chuva de brasas, chicote, anel de cinzas, inferno), volta em 24 h,
  3,5 mi de XP. Deixa 2–3 fragmentos carmesim (só ele) + às vezes dourados. Medido com o bot (set dourado, 500): guerreiro 68 s,
  vida caiu até 53% e levou ~68 mil de dano; arqueiro 69 s; mago 64 s com 1 morte.
- Set mítico (raridade 6, carmesim, acima do dourado): Infernal (guerreiro, 9 peças), Corvo Carmesim (arqueiro, 6), Abismo (mago, 6);
  atributos = dourado × 1,4 e especiais × 1,5. Só sai no ferreiro: 15 fragmentos carmesim por peça (dourado = 10). Fragmento carmesim não vende.
- Minas Gerais (contorno real, divisa com a Bahia sem parede, entra a pé pelo sul da Bahia ou barco+carroça até BH por 20 mil):
  acampamentos Belo Horizonte, Montes Claros e Uberlândia; 7 fogueiras. Hordas para lurar: Triângulo Mineiro (tatu-de-ferro 30 mil XP),
  Zona da Mata (onça-pintada 34 mil), Quadrilátero Ferrífero (minerador assombrado 38 mil), Sul de Minas (mula sem cabeça 42 mil).
  De longe, um por um: Serra do Espinhaço (Saci 80 mil), Grande Sertão: Veredas (alma penada 95 mil), Vale do Jequitinhonha (Pisadeira 110 mil).
  7 desenhos novos. Medido: guerreiro 500 no minerador 132 kk/h e na mula 116 kk/h (Bahia carranca 97,5); arqueiro no Saci 72 kk/h; sem mortes.
  Desempenho na horda (xvfb): Minas 40 ms/quadro, Bahia 39 ms. Mapa: 2238 monstros (eram 1858).
- Testes novos (Minas, demônio, set mítico, troca, mago sem IK, guerreiro furado): todos passaram. Prints: `tests/captura_minas.gd`;
  comparar vocações: `tests/status_voc.gd -- nivel boss set`.

**Decisões minhas:** estado = Minas Gerais (vizinho da Bahia, serras e minas combinam com nível alto); faixa lurar 30–42 mil e um por um
80–110 mil (teto do teste: > 25 mil e ≤ 45 mil / > 60 mil e ≤ 110 mil); o set novo é "mítico" carmesim e o boss é o Demônio das Cinzas
(rascunho que já existia); 15 fragmentos por peça e 2–3 por dia ≈ 6 dias por peça, ~6 semanas um set.

## 12/12 madrugada — Tela travada para o bolso
**Pedido:** a caça minimizada conta para os 10 min da CC (casa de caça)? Não: só conta o tempo com o jogo rodando e o bot matando de verdade
(senão a CC mediria o próprio crédito). Botão de travar a tela "só com tela preta mesmo", para deixar os 10 minutos com o celular no bolso.

**Feito:**
- Botão TRAVAR (cadeado, ao lado do AUTO) e linha "Travar a tela" no painel do Bot. Tela toda preta com nível, XP ganho, tempo e vida em cinza
  escuro; o mapa e os monstros param de ser desenhados e o jogo cai para 15 quadros/s, mas a caça segue igual (física a 60/s), então os
  10 minutos da CC contam normalmente. Destrava com 4 toques seguidos ou arrastando o cadeado. Nada do HUD responde com ela travada.
- Teste "monstro travado quebra a árvore" (barrava o APK de vez em quando): o laço parava quando OUTRO monstro perto quebrava outra árvore;
  agora espera a árvore do teste. Passou 3 vezes seguidas.

## 11/12 noite — Casa de caça, compra automática, nível da hunt sozinho, magia lurando, venda
**Pedido** (dono, 11/12 15:08–23:49): fragmento dourado não pode ser vendido; laranja vale mais no NPC; nível da hunt muda sozinho;
guerreiro "nunca parar de usar habilidade andando com monstros perto"; casa de caça no meio da hunt que guarda o recorde de XP/h e rende
com o jogo fechado ("serviceiros de caça / funcionários"): XP, loot e moedas, gastando poção, só uma casa, máximo 24 h, 400 madeira, sem poção
rende pela metade; compra automática de carne e poção para premium. "Já pode aplicar tudo."

**Feito:**
- Venda: fragmento dourado não aparece no VENDER e `main.vender` recusa ("O mercador não compra"). Equipamento laranja vende ×3 e dourado ×4
  (ex.: elmo solar 1.028 contra 244 do elmo dracônico roxo).
- Nível da hunt sobe sozinho: no 2.500º abate vira Médio e no 50.000º Difícil, com aviso grande na tela. Saves que já tinham liberado sobem ao
  carregar. O botão nas Tasks virou informação (nível e quanto falta).
- Guerreiro lurando solta a magia (giro/golpe) sem parar de andar quando há monstro no alcance, guardando mana para a cura; e se um monstro
  perto morre com mais uma magia, termina antes de sair puxando. Medido (`hunt_nivel.gd`, carranca, guerreiro 350, 300 s): **49,2 → 86,0 kk XP/h** (+75%), sem morrer.
- Casa de caça (400 madeira, telhado verde com chifres e bandeira dourada): só uma (construir outra muda de lugar; na mesma hunt mantém o recorde).
  Caçando com o bot na hunt dela, a média de 10 min vira o recorde e sobe quando passa. Com o jogo fechado (ou minimizado sem o bot) rende XP,
  loot e moedas nesse ritmo, gasta poção/comida (sem elas 50%), até 24 h. Com o bot ligado vale o maior dos dois, sem somar. Painel na porta
  (recorde, moedas/h, gasto/h, quanto já rendeu); o resumo "Enquanto você estava fora" diz que foi a casa.
- Compra automática (premium): poção de vida, mana e carne; quando o que foi gasto cai abaixo de 5, compra até 100/100/50 (ajustável no painel
  do Bot: 0, 25, 50, 100, 200, 500). Fora do jogo compra antes o que vai faltar (descontando o que a caça dropa). Vender não dispara a compra.
- Testes novos (venda, magia lurando, casa, compra automática, nível automático): todos passaram. Prints: `tests/captura_casa.gd`.

**Decisões minhas:** recorde na média de 10 min; "mesma hunt" = mesmo nome de região e até 6000 px da casa; casa não treina skill; compra
automática só repõe o que foi gasto (não o que foi vendido) e começa ligada para premium; dourado vende ×4 para continuar acima do laranja.

## 11/12 tarde — Nível da hunt, bosses em arenas, crítico por magia, mochila
**Pedido** (áudios do dono, 11/12 11:03–12:16): botão de nível da hunt por monstro (Médio com 2.500 mortos, Difícil com 50.000),
"em vez de muita quantidade, aumentar um pouco vida, XP e dano", 20–25 monstros por lurada, sem mapa vazio, meta 5kk/7kk/10kk XP/h;
bug da mochila que "some para baixo" quando está cheia; crítico sorteado por magia ("todos tomam crítico ao mesmo tempo");
bosses num mapa separado com ícone no alto e lista por nível (100, 200, 300, 350), "mais desenhados", cada um numa cor de raridade,
magias bonitas e chamativas; tirar o Guardião e o Rei Dourado do mapa. Escolheu nos rascunhos: 1, 3, 2 e 3.

**Feito:**
- Nível da hunt (`Data.NIVEIS_HUNT`, `main.nivel_hunt`, salvo): Médio = vida e dano ×1,15, XP ×1,15, +25% de monstros, loot raro ×1,1;
  Difícil = vida e dano ×1,3, XP ×1,35, +50% de monstros, loot raro ×1,25. Abates contam as etapas da task (`main.abates_total`).
  Botão nas Tasks e na wiki Hunts. Medido (`tests/hunt_nivel.gd`, carranca, guerreiro 350, 300 s): 47 → 65 → 90 kk/h (+39%, +91%).
  A maior parte do ganho vem de ter mais monstros por lurada; com XP ×1,6/×2,5 dava +100%/+200%, por isso baixei.
- Mochila: Fechar fora das colunas (sempre visível), coluna do equipamento com rolagem própria, linha de item com texto longo corta com "…".
- Crítico em área: `main.dano_area` sorteia uma vez; `enemy.receber_dano(..., critico_golpe)`; aviso "CRÍTICO!" grande (`critico_area`).
- Bosses: arenas em `world.ARENAS_BOSS` (no mar embaixo do continente, círculo de 900 px com parede, piso com runas e pilares na cor
  do boss, portal SAIR embaixo). Ícone BOSS (caveira) ao lado do Teleport; painel com nível, vida, XP, prêmio e "volta em".
  Lobisomem Branco (100, 180 mil de vida, volta 1 h, peça roxa 60%), Colosso de Cristal (200, 520 mil, 2 h, peça laranja 50%),
  Anjo Caído (300, 1,05 mi, 4 h, peça laranja 80% + fragmentos), Dragão Dourado (350, 1,6 mi, 24 h, 3 fragmentos + 20% peça dourada).
  Desenhos em `scripts/visual_chefes.gd`; magias grandes em `scripts/boss_magia.gd` (aviso com runas e impacto com clarão).
  O bot luta com o boss da arena. Medido (`tests/boss_luta.gd`): guerreiro 97–137 s, arqueiro 62–84 s, sem morrer; mago morre bastante.
- Guardião e Rei Dourado não nascem mais (as clareiras ficaram; defs marcadas `fora`). Tasks não contam bosses.
- Testes: os do Guardião e do Rei viraram testes dos bosses; novos do nível da hunt e do crítico em área. Todos passaram.

**Decisões minhas** (o dono não definiu): nível mínimo para entrar = nível do boss; tempos de volta 1/2/4/24 h; prêmios por cor;
o Dragão Dourado herdou o papel do Rei (fonte do set dourado).

## 11/12 manhã (4) — Monstros fortes mais rápidos, hunt sem atraso, magias dos monstros mais discretas
**Pedido:** a correção do lurar deixou a hunt "muito atrasada" (o guerreiro esperava demais); melhor os monstros mais fortes serem mais rápidos
para acompanhar o knight. As magias dos monstros poluem a tela ("vermelhidão para todo lado"): menos magia e mais sutil.

**Feito:**
- Velocidade dos monstros corpo a corpo cresce com a força: mínimo 95 + 24 × log10(XP/100) (`enemy.vel_de`): 1 mil XP 119, 9 mil 142,
  17 mil 149, 25 mil 153. Carranca 100 → 153, cangaceiro 116 → 151, jacaré 108 → 145. Os de longe e os chefes não mudaram (kite).
  A wiki mostra a velocidade nova.
- Lurar: só freia quando o mais atrasado passa de 200 px e só para além de 285 px (era 150/240).
  Medido (20 monstros, 60 s): carranca junta em 6,6 s (era 30 s), nenhum desiste; bode 29 s (era 34 s), nenhum desiste.
- Avisos de ataque dos monstros: sem área vermelha cheia; só um contorno fino que acende no fim (pancada = anel fino, golpe = arco,
  investida = faixa bem leve, mira dos de longe = linha fina). Com horda na tela só a pancada mostra aviso.
- Menos magia: monstros comuns usam a pancada em área metade das vezes; os de longe soltam um projétil a menos (mesmo dano total);
  rastro dos projéteis de monstro mais curto.
- Crítico: o número ficou na cor normal (o vermelho é o dano que você leva) e só o "CRÍTICO" em vermelho.
- Kite do mago (PE, lurar 10/bater 5, 3 rodadas): 1–10 golpes levados, XP 144–207 mil em 45 s (antes 1 rodada: 3 golpes, 270 mil). Ver no celular.

## 11/12 manhã (3) — Magias escolhidas e crítico mais discreto
**Pedido:** escolhas da página "Magias para aprovar" e "o crítico ficou muito chamativo, só escrito crítico em vermelho já fica bom".

**Feito:**
- `Data.ESTILO_MAGIA`: mago esfera elétrica (1), cometa (2), meteoro (2); arqueiro flecha com rastro branco (2), estrela de luz (3),
  estrela que explode (3); curandeiro caco de gelo (1), pedrada (1), terremoto (1); guerreiro impacto (2), onda de choque (2).
  As outras opções continuam no `magia_fx.gd` (dá para trocar mudando só o número).
- Crítico: sem estrela e sem pulo; número vermelho do tamanho quase normal com "CRÍTICO" pequeno em vermelho em cima.
- Testes: todos passaram.

## 11/12 manhã (2) — Lurar no ritmo, hunt maior, fragmento na Bahia, sinais de crítico, magias por elemento
**Pedido:** o guerreiro corria demais lurando e deixava os monstros para trás; 300 m de limite da hunt é pouco; mais monstros e respawn
mais rápido; monstros da Bahia dropando fragmento do set de ouro (bem baixo); o crítico não aparecia ("deve sair um dano com uma imagem
dizendo que foi crítico", e todo benefício novo sinalizado); magias por elemento: mago arma energia e single/área fogo; arqueiro flecha física
e single/área sagrado; curandeiro arma gelo e single/área terra; guerreiro físico em tudo. Sugestões de animação para ele aprovar.

**Feito** (commit 438fdf1):
- Lurar do guerreiro: anda no ritmo do monstro mais atrasado (`bot._ritmo_do_grupo`: até 150 px normal, até 240 px vai freando, mais longe
  espera). Medido (`tests/lure_guerreiro.gd -- carranca 20 60`): carranca (a mais lenta) 11 monstros desistiam em 60 s → 0; grupo de 20 junta.
  Andar devagar de propósito não conta mais como "preso".
- Círculo de caça: opções até 400, 500, 650 e 800 m (era até 300 m).
- Respawn 3 → 2 min (`TEMPO_RENASCER_MONSTRO` 120). Bahia: hordas de 6–8 (eram 5–7) e mais hordas onde coube; corpo a corpo 346 → ~460,
  de longe 68 → 86. As partes do Raso e do Cangaço já estavam quase cheias. Carga igual (3,7 s neste PC antes e depois).
- Fragmento dourado na Bahia: 0,2–0,25% nas hordas, 0,6–0,8% nos de longe. Aviso grande na tela e mensagem quando cai.
- Sinais: crítico com estrela laranja, "CRÍTICO" em cima e número grande que dá um pulo; roubo de vida (coração), mana (gota), fôlego (raio)
  somados a cada 0,6 s; esquiva com risco de vento; fragmento com estrela dourada (`float_text.gd`, tipos). Obs.: o crítico só existe no set
  dourado — por isso nunca tinha aparecido.
- Magias: arquivo novo `scripts/magia_fx.gd` com 27 opções de desenho (energia 3, gelo 2, flecha 2, fogo 2, sagrado 3, terra 2, explosão 3,
  chuva 3, terremoto 3, golpe 2, giro 2), impacto por elemento. Curandeiro troca gelo/tempestade por Pedrada/Terremoto; chuva do arqueiro
  vira Chuva de luz. Meteoro, pilar, lança, espinho, chuva e terremoto dão o dano quando batem (`efeito.gd`). Opção escolhida em
  `Data.ESTILO_MAGIA` (tudo na 1 até o dono aprovar). Vitrine `tests/vitrine_magias.gd` → página "Magias para aprovar" com os gifs.
- Desempenho (onda de 20 carrancas, xvfb, oscila muito): guerreiro ~89 → ~103 ms, mago ~80 → ~88–98 ms, com 36–50 monstros perto
  em vez de 31 (hordas maiores). Os efeitos novos pesam pouco; o grosso é o número de monstros.
- Testes: 22 checagens novas (ritmo do lurar, círculo, respawn, hordas, fragmento, selo de crítico e roubo, cada opção de cada magia acerta,
  cajado do mago atira energia, curandeiro terra). Todas passaram (2 rodadas seguidas).

**Decisões (minhas):** chances do fragmento; ritmo 150/240 px; tamanhos do círculo; respawn 2 min; hordas 6–8; opção 1 como padrão até a escolha.

## 11/12 manhã — Bahia, o estado ao lado de Pernambuco
**Pedido:** "Pernambuco já ficou fraco" (nível 300): criar o estado ao lado, eu escolho qual e digo os biomas. Escolhi a Bahia; o dono
aceitou com o teto que sugeri (25 mil lurar, 60 mil um por um) e mínimo acima de Pernambuco (15 mil e 35 mil): nada mais fraco que PE.

**Feito** (commit 72c62c6):
- Bahia com o contorno real (19400 x 19800 px). A divisa com Pernambuco usa os mesmos pontos e não tem parede: dá para ir a pé
  (`world.bordas_externas`, borda virou segmentos). Costa com os pontos do contorno do Brasil (2 pontos novos na costa).
- Biomas com divisas tremidas: caatinga (mandacaru e arbusto seco), cerrado (árvore torta), Chapada Diamantina (pedra), Mata Atlântica
  (mata fechada, ipê), vale do São Francisco. Rio São Francisco e lago de Sobradinho (água rasa, atravessa devagar). Praia no litoral.
- 7 partes, um monstro cada, entre elas terra aberta sem monstros. Hordas corpo a corpo para lurar: Raso da Catarina (bode-do-sertão 17 mil),
  Terra do Cangaço (cangaceiro assombrado 19,5 mil), Chapadões do Oeste (lobo-guará 22 mil), Barrancas do São Francisco (carranca viva 25 mil).
  De longe, um por um: Chapada Diamantina (garimpeiro maldito 40 mil, lasca de diamante), Mata Atlântica (Curupira 50 mil, fogo),
  Costa do Descobrimento (Caipora na queixada 60 mil, lança). Só laranja, mais que em PE. Desenhos novos (`tests/vitrine.gd`, página bahia).
- Acampamentos com mercador, ferreiro e treinador: Salvador (barqueiro, 10 mil moedas), Juazeiro (divisa com PE) e Barreiras (oeste).
  Teleporte premium para os três. 7 fogueiras novas (no fim da lista). Nomes no mapa e na wiki.
- Spawns da Bahia e de Pernambuco com grade de 600 px (a carga tinha ido a 3,5 s; ficou 2,2 s no PC, antes da Bahia era 1,6 s).
- Desempenho parado na hunt: Lagoa dos Jacarés 30,7 → 32,3 ms, Raso 31,3 ms; onda de 20 carrancas 58 ms (jacaré 59 ms). Sem piora real.
- Testes: 22 checagens novas da Bahia (XP acima de PE, corpo a corpo x de longe a 1711 px, partes a 1553 px, travessia a pé). Tudo passou.
  O teste do kite do arqueiro falhou uma vez e passou na repetição (já era instável). Prints: `tests/captura_bahia.gd`.

**Decisões (minhas):** Bahia (vizinho com mais biomas); valores de vida/dano/loot; barco 10 mil; 3 acampamentos; hordas 15–17 por parte.

## 10/12 madrugada — Treinador, quantidade em tudo, wiki com Ir, caça minimizada garantida, crítico/roubo/esquiva, lobo novo
**Pedido:** todas as compras e vendas com quantidade; um jeito de gastar o dinheiro acumulado comprando skill (Treinador: 1 skill com grana
ou várias com o progresso dividido); sugestões de níveis de melhoria do gráfico (a esposa achou que o lobo parecia um peixe); garantia de que o
boneco fica a noite toda upando (o hunting minimizado às vezes bugava); "Pernambuco deu umas lagadas com big wave hoje"; wiki interativa
(clico em hunts, jacaré, Ir, e o boneco vai para a hunt). No meio: crítico, roubo de mana, vida e fôlego e esquiva, leve, no set dourado.

**Feito** (commit 5f4c4b1):
- Quantidade: botões 1 · 5 · 10 · 25 · 50 · 100 · Máx no alto da loja e do ferreiro. Vale para comprar, vender (antes vendia 1 por toque),
  desmanchar, forjar várias estrelas seguidas e trocar fragmentos dourados.
- Treinador: NPC novo nas 6 vilas/acampamentos (marca de alvo no mapa). Marca 1 skill (tudo vai para ela) ou várias (moedas divididas igual).
  20 moedas por tentativa (magia 5, porque precisa de 4x mais): espada 30→31 custa ~17,5 mil; 62→63 ~217 mil. Pacotes 1 mil, 10 mil, 100 mil,
  1 milhão, Tudo, e "subir 1 nível exato". Prévia de quanto cada skill anda. Atalho no painel de Skills.
- Wiki: páginas "Hunts" (todos os monstros por lugar, com Ir) e "Lugares" (treinador, mercador, ferreiro, barqueiro mais perto e as cidades).
  No monstro: Ir e Ir + bot. "Quem dropa" no item leva ao monstro. Tasks também têm Ir. Premium teleporta para um ponto livre a ~300 px da
  hunt (mesma região); sem premium marca a seta. Não funciona em combate.
- Caça minimizada à prova de falha: o ritmo de cada lugar fica salvo (religar o bot ou trocar de lugar não zera); sem medição usa estimativa
  (2 monstros/min dos que nascem em volta, XP e moedas); se o celular deixar o jogo rodando devagar em segundo plano, o tempo que a física
  não andou é creditado de 20 em 20 s; sem poção/comida segue caçando a 50% (antes parava e desligava o bot); tela não apaga com o bot ligado.
- Crítico/roubo/esquiva só no set dourado: guerreiro rouba vida (armadura 2%, capa 1%, armas 1%) e fôlego (calça 1%/acerto), crítico nas armas 4%
  e coroa 2%, esquiva botas/escudo 2%; arqueiro crítico (arco 5%, capuz 3%, asas 2%) e esquiva (gibão/botas 3%); mago rouba mana (cajado 2%,
  auréola 1,5%, calça 1%), crítico no cajado 3%. Crítico ×1,5 (número laranja com "!"), teto 30%; esquiva teto 15% ("ESQUIVOU").
- Lobo redesenhado (e o sombrio): rabo peludo que abana, juba, orelhas em pé, focinho comprido, patas. Print: `tests/vitrine_lobo.gd`.
- Lag em onda: monstros longe dormem com a física desligada (1324 no mapa) e os números de dano viraram um nó só (eram Labels, 60–120 vivos).
  Onda de 20 jacarés no guerreiro (xvfb/PC): ~98 → ~80 ms por quadro. Parado na Lagoa dos Jacarés ~51 → ~47 ms.
  Achado: o HUD custa ~300 draw calls (~20 ms no PC) — próximo alvo.
- HUD: com muitas moedas o texto não cobre mais o nível (vai para a linha de baixo).
- Testes: 32 checagens novas; 344 passaram. Prints: `tests/captura_rodada.gd`.

**Decisões (minhas):** 20 moedas por tentativa, pacotes, treinador em toda vila, Ir só premium (sem premium seta), ponto a ~300 px da hunt,
estimativa 2/min, 50% sem poção, valores dos atributos do dourado, eles não crescem com a forja.

## 10/12 noite (2) — Lurar com limite, bater e voltar; sem paredes de árvore; monstro quebra árvore e pedra
**Pedido:** o kite em círculo não ficou fluido (virava de um lado para o outro e não atacava); pode lurar em linha reta.
Opções: limite de monstros para lurar, a partir de quantos já começa a bater (ex.: mago lura 10 e bate com 4–5) e, para o guerreiro,
com quantos ele volta a lurar (não perder tempo matando um só). Tirar as árvores que separavam as partes de Pernambuco (só não misturar
os monstros; jacaré no mais verdão). Monstro travado em árvore/pedra quebra o obstáculo e deixa madeira (pedra etc.) no chão.

**Feito** (commit 41adac3):
- Painel do Bot: "Lurar (limite)", "Começa a bater" (2 até o limite, ou só com todos) e "Volta a lurar" (quando sobrarem 1–8, ou só com o grupo morto).
  Salvos (`bot_bater`, `bot_voltar`). Arqueiro e mago continuam puxando até o limite enquanto batem.
- Bot de longe sem círculo: puxa em linha reta atirando; com o grupo completo fica parado atirando e só se afasta quando chegam perto;
  faz curva larga em volta das casas do grupo (senão eles desistem e voltam curados); espera quem ficou para trás; mira sempre no mais perto;
  com o fôlego no fim volta a atirar com 50% (antes esperava encher). Medido (uçá, 45 s): mago lurar 10/bater 5: 18 mortes, 0 golpes, 0 rolagens;
  no teste do arqueiro, 0 viradas de direção em 25 s.
- Pernambuco: tiradas as paredes de árvore e a trilha; a faixa entre as partes vira "Mangue Aberto" (sem monstros, chão normal).
  Lagoa dos Jacarés bem mais verde. Árvores do mundo 5053 → ~3460.
- Monstro preso numa árvore ou pedra por 1,2 s (sem sair de 40 px) quebra: a árvore vira toco e a pedra vira cascalho, e cai madeira ou pedra
  (item novo, vende por 1) num saco no chão. Não cresce de novo até fechar o jogo. Casas, cercas, NPCs, bordas e pilares das ruínas não quebram.
- Testes: 12 checagens novas (bater a partir de, voltar a lurar, sem viradas, árvore/pedra quebrando, casa não quebra); todas as 312 passaram.

**Decisões (minhas):** opções do bater/voltar, distâncias do arqueiro/mago (para a 230 px, anda abaixo de ~150), 50% de fôlego,
1,2 s para quebrar, pedra como item novo, obstáculo quebrado não volta na sessão, pilares das ruínas fora.

## 10/12 noite — Sets travados por vocação, desmanchar tudo por cor, kite do bot de longe e Pernambuco maior
**Pedido:** os 3 sets (um por classe) ficarem travados no boneco, atualizando sozinhos a cada item novo, e só ficar ativo
o da classe escolhida; no ferreiro, desmanchar todos os itens de uma vez escolhendo a cor; tirar o rolar do bot das
classes de longe (só rolar quando ficar trapado), com o lure fluido: juntar os monstros em círculo e atacar de fora;
Pernambuco pequeno: caves mais separadas, um canto só com jacaré etc.

**Feito** (commit 55615d2):
- Sets travados (`player.sets_voc`): guerreiro, arqueiro e mago (o curandeiro usa o do mago). O da classe atual é o que está no corpo;
  os outros ficam fora da mochila (não são vendidos nem desmanchados). Cada item que cai, é comprado ou trocado vai sozinho
  para o set da vocação dele se for melhor (a peça velha volta para a mochila). Peça melhor da classe atual veste sozinha
  (texto "Equipou: …"). Trocar de classe guarda o set do corpo e veste o da nova. Morte: as peças travadas têm a mesma chance
  de cair que as vestidas (a bênção protege). Mochila mostra os 3 sets ("SETS TRAVADOS", a ativa com ▶). Salvo como `sets_voc`.
  O modo área pode emprestar peça de vida de outro set; ela volta ao trocar de classe.
- Ferreiro: botões de cor (Branco, Verde, Azul ligados por padrão; Roxo, Laranja, Dourado desligados) e a linha
  "DESMANCHAR TUDO: N itens" com o total de moedas de forja. Item forjado (com estrela) não entra.
- Bot de longe (arqueiro, mago, curandeiro): não rola mais para desviar. Com monstros atrás, anda num círculo de 300 px
  em volta deles atirando para dentro; eles se juntam no meio. Só rola se ficar cercado (3+ encostados sem saída, ou preso
  com monstro encostado). Arco e cajado agora atiram andando a 80% da velocidade (antes o arqueiro parava a cada tiro).
  Medido numa horda de caranguejo-uçá, lurando 6, 45 s: arqueiro 0 golpes levados, 0 rolagens, andando 97% do tempo;
  mago 2 golpes, 0 rolagens, 96%.
- Pernambuco maior: o Brasil passou de 1400 para 2100 px por grau (mapa 106400 x 83000). Pernambuco ~13660 x 4515 (2,25x a área).
  Uma parte por monstro, de leste a oeste, separadas por mata fechada com uma trilha de terra no meio ("Trilha do Mangue", sem monstros):
  Mangue do Capibaribe (só caranguejo-uçá), Lamaçal do Beberibe (só guaiamum), Lagoa dos Jacarés (só jacaré, com mais lagoas),
  Manguetown (só homem-caranguejo) e Mangue Profundo dividido em Mata da Perna Cabeluda (norte) e Toca do Caranguejo-rei (sul).
  54 hordas (~330 monstros) e 46 fortes. Monstros de partes diferentes ficam a 1188 px ou mais. Recife sem monstros.
  Fogueiras de PE nas trilhas (2 novas no fim da lista). Save antigo: posição, renascer, construções e centro do bot no Brasil
  vão para a mesma longitude/latitude (campo novo `br_px_grau`).
- Desempenho (xvfb/PC): hordas de jacaré 43,9 ms (antes 46,1), de uçá 39,6 ms (antes 41,6). Árvores do mundo 2889 → 5053.
- Testes: 27 checagens novas (sets, desmanche, Pernambuco separado, kite, cerco); 3 antigas ajustadas ao comportamento novo
  (o aviso de item melhor virou vestir sozinho). Todos passaram. Prints novos: `tests/captura_sets.gd`, `tests/captura_kite.gd`
  e mais 3 páginas em `tests/captura_brasil.gd` (jacarés, Manguetown, trilha).

**Decisões (minhas):** escala 2100 px/grau, nomes Lagoa dos Jacarés/Manguetown/Mata da Perna Cabeluda/Toca do Caranguejo-rei,
mata de 0,3 grau entre as partes, sets travados podem cair na morte como o equipamento, item melhor da classe atual veste sozinho,
cores padrão do desmanche, forjado fora do desmanche, raio do círculo 300 px, atirar andando a 80% também no jogo manual.

## 10/12 tarde (2) — Modo defesa, melhor set por vocação, ilha 3 separada e Brasil: Pernambuco
**Pedido:** guerreiro sem fôlego entrar no modo defesa (uns 20% menos de dano e sem ser empurrado); ao trocar de vocação
não estava vestindo o melhor set; na ilha 3 os monstros corpo a corpo não podem ficar no mesmo ambiente que os de longe
(bugam o bot do guerreiro) e atualizar a skill para não repetir; a ilha 3 está acabando: a próxima "ilha" é o **Brasil**,
estado por estado, com monstros do bioma de cada estado, e no fim o mapa tem o formato do Brasil. Começar por
**Pernambuco, mangue**. Teto de XP: 15 mil para lurar; só 2 monstros de matar um por um, 25 mil e 35 mil.
No meio, o dono avisou que outra conversa tinha feito o set dourado e o Rei Dourado: juntei por cima, nada foi apagado.

**Feito** (commit b4af64d):
- Modo defesa (`player.em_defesa`, `DANO_DEFESA` 0,8): só o guerreiro. Liga quando o fôlego não dá para atacar e desliga com o fôlego cheio
  (ou ao atacar/rolar). Toma 20% menos de dano e não é empurrado. Escudo azul em volta, "DEFESA" no alto e a barra vira "FÔLEGO · DEFESA -20%".
- Melhor set: a nota do item dava ao arqueiro a armadura solar do guerreiro (mais vida/defesa que a da fênix). Agora cada peça tem dona
  (`Data.familia_item`: guerreiro, arqueiro ou mago/curandeiro) e peça de outra vocação vale 40% (`FATOR_OUTRA_VOCACAO`).
  Guerreiro → solar, arqueiro → fênix, mago → astral, e volta. O modo área continua trocando até 2 peças por vida (decisão antiga).
- Ilha 3: bosque de cristal e trono só com os de longe (feiticeira, lich, dragão); gárgula de gelo (corpo a corpo) foi para a geleira,
  solta entre as hordas. Os de longe nascem a 600 px da divisa e os corpo a corpo a 300 px: o mais perto entre os dois tipos ficou a 1057 px.
- Brasil: mapa 78800 x 55200. Contorno do Brasil e de cada estado em longitude/latitude (`world.CONTORNO_BRASIL`, `ESTADOS`), 1400 px por grau.
  O Brasil ainda não criado aparece como terra apagada (não dá para entrar; borda com névoa). No mapa aberto: contorno do Brasil e nome dos estados.
- Pernambuco (~9100 x 3000, 20 milhões de px², metade da ilha 3), mangue: lama, mangue verde, gamboas, rio Capibaribe chegando ao mar,
  árvores de mangue com raízes, tocas de caranguejo. Partes: Mangue do Capibaribe (leste, hordas), Lamaçal do Beberibe (meio, hordas)
  e Mangue Profundo (oeste, um por um). Acampamento **Recife** com barqueiro, mercador, ferreiro e 3 fogueiras novas (no fim da lista).
  Barco 6000 moedas; teleporte premium tem Pernambuco.
- 6 monstros, todos corpo a corpo, sprites novos: caranguejo-uçá 9000 XP, guaiamum 11000, jacaré-de-papo-amarelo 13000 (investida),
  homem-caranguejo 15000 (chapéu de palha); um por um: Perna Cabeluda 25000 (chute) e Caranguejo-rei do mangue 35000 (pancada).
  ~28 hordas (~160 monstros) e 37 fortes. Só dropam laranja (0,4–0,5% nas hordas, 1–1,5% nos fortes; mais que na ilha 3).
- Save antigo: a exploração do mapa é copiada para o mapa maior (o save agora guarda `explorado_colunas`).
- Desempenho (xvfb/PC): gerar o mundo 186 → ~320 ms; hordas de Pernambuco 37–38 ms por quadro (geleira da ilha 3: 50–58 ms).
- Testes: 26 checagens novas (defesa, set por vocação, separação na ilha 3, Pernambuco, barco, borda, save antigo); todos os 276 passaram.
  Prints novos: `tests/captura_brasil.gd` e página "mangue" na vitrine.

**Decisões (minhas):** escala 1400 px por grau (Pernambuco fica com metade da ilha 3; menor que isso ficava pequeno demais),
Pernambuco todo de mangue, monstros/nomes (lendas do Recife: Perna Cabeluda; Chico Science: homem-caranguejo), preço do barco 6000,
defesa até o fôlego encher, folgas de 600/300 px.

## 10/12 tarde — Set dourado e boss diário Rei Dourado
**Pedido:** um set novo, amarelo (de ouro), mais difícil de conseguir, dropado por um boss diário.
Mostrei 3 conceitos (um por papel) em 2 opções de cor; o dono escolheu a **opção A** (ouro + marfim + gema safira)
e aprovou a ideia do boss (Rei Dourado no trono da Ilha Gélida, 1 vez por dia, fragmentos para trocar no ferreiro).

**Feito** (commit 8296fe8):
- Cor nova de raridade "Dourado" (índice 5, acima do laranja). 21 peças, atributos = laranja × 1,4, forja até 6 estrelas, desmanche 80:
  Rei Dourado (guerreiro: coroa, armadura, calça, botas, escudo, manto, espada, machado, martelo),
  Falcão Dourado (arqueiro: capuz, gibão, calça, botas, asas, arco) e Sol Eterno (mago/curandeiro: auréola, manto, calça, botas, capa, cajado).
- Sprites novos em `visual.gd` (estilos "real", "falcao", "sol"): elmo-coroa, ombreiras de sol, escudo raiado, capa de asas,
  capuz de falcão com bico, arco com penas, auréola com luzes girando, cajado-sol; ícones de todas as peças e do fragmento.
- Set dourado completo (elmo, armadura, calça, botas e capa) põe uma aura dourada no chão (`player.set_dourado_completo()`).
- Boss **Rei Dourado** (`rei_dourado`): arena dourada em `world.ARENA_REI` (21300, 1700), vida 100 mil, golpe 1100,
  pancada em área (30%), raios dourados em quem fica longe (3, ou 5 furioso), 80 mil XP, 3–6 mil moedas.
  Volta 24 h depois de morto (`main.rei_morto_em`, salvo; conta com o jogo fechado). Marca de coroa no mapa com "volta em Xh".
  Barra do chefe no rodapé mostra o nome do chefe (dourada para o Rei).
- Drop: sempre 2 fragmentos dourados; 20% de chance de uma peça dourada da vocação de quem matou (curandeiro = set do mago).
  Ferreiro: "TROCA DOURADA" no fim do painel, 10 fragmentos = 1 peça da vocação (`main.trocar_fragmentos`).
- "Vender tudo" nunca vende dourado nem fragmento. Monstros comuns não nascem na arena.
- Testes: 20 checagens novas (peças, mais forte que laranja, não cai de monstro comum, 24 h, save, fragmentos, troca, aura, raios);
  as 4 checagens antigas de Guardião/ilha 3 passaram a ignorar o Rei. Todos passaram.
  Vitrine ganhou a página `vitrine_dourados.png`; prints do boss em `tests/captura_rei.gd`.

**Decisões:** cor e boss do dono. Minhas: números do boss, 24 h desde a morte (e não meia-noite), 2 fragmentos/dia,
10 por peça, 20% de peça, peça da vocação, arena no leste do trono, aura só com as 5 peças de roupa.

## 10/12 manhã (3) — Comer sozinho, loot discreto, HUD maior e TELEPORT com lista
**Pedido (notas coladas no chat, 10/12 07:54–08:11, Ilha Gélida nível 77–80):** o bot precisa comer sozinho;
a mensagem dos itens dropados no meio da tela está feia e grande; nível, experiência e tasks muito pequenos;
ícones do bot e da bênção pequenos; o botão de teleporte (ILHA 2 / ILHA 3 / PORTO) virar uma aba "Teleport"
que abre uma lista para escolher direto, sem passar de mapa em mapa.

**Feito** (commit 3cb8ce9):
- Comer sozinho (`player._auto_comer`, `player.auto_comer`, salvo como `auto_comer`, padrão SIM): come abaixo de 60 de fome
  (antes o bot só comia abaixo de 30, e acima de 40 é que a vida regenera) ou com sede abaixo de 35% (aí prefere frutas, que matam a sede).
  No máximo 1 a cada 2 s, funciona com o bot ligado ou não, mostra só um texto flutuante. Sem comida: aviso a cada 60 s.
  Opção "Comer sozinho" no painel do Bot.
- Loot: "Você pegou…" saiu do meio da tela. Agora é uma lista pequena à esquerda, embaixo das tasks (`hud.loot`, `_desenhar_loot`):
  uma linha por saco, ícone do melhor item, cor da raridade, até 4 linhas, some em 5 s.
- Nível 22 → 28 com % do nível ao lado; XP 15 → 19 (com pontos de milhar); moedas à direita na linha do nível; tasks 15 → 18.
- Ícones do alto (WIKI, BÊNÇÃO, BOT, SKILLS) raio 31 → 40, nome embaixo maior.
- Botão TELEPORT (ícone de portal) abre o painel "teleporte": Vila Inicial, Vila do Bosque, Porto, Ilha Esquecida e Ilha Gélida;
  marca "Você está aqui". `main.teleporte_premium(destino)`, `main.DESTINOS_TELEPORTE`, `posicao_teleporte`. Continua só premium e fora de combate.
- Testes: 12 checagens novas (lista do teleport, ir direto à ilha 3 e à Vila do Bosque, comer com fome/sede, não comer sem precisar,
  desligado não come, loot fora do meio). O teste do bot lurando às vezes falhava por medir o grupo um quadro antes; corrigido.
  Todos passaram. Print novo: `tests/captura_hud.gd`.

**Decisões (minhas):** limites de 60 de fome e 35% de sede, vilas incluídas no teleporte, tamanhos das letras e dos ícones.

## 10/12 manhã (2) — Bot continua upando com o jogo minimizado
**Pedido:** um sistema para o jogo continuar upando no bot mesmo com ele minimizado.

**Feito** (commit af664c7):
- O Android congela o jogo em segundo plano, então o bot não pode rodar de verdade minimizado. Novo `scripts/caca_fora.gd`:
  enquanto o bot caça, mede o ritmo real dos últimos 10 min (monstros mortos por tipo, loot pego, poções/comida gastas, treino de skills).
- Ao voltar (minimizado) ou ao abrir de novo (app fechado com o bot ligado), credita o tempo fora nesse ritmo: XP, tasks, loot,
  skills, e desconta poções e comida da mochila. Se uma delas acabar, a caça fora para ali e o bot desliga. Máximo de 12 h por vez.
- Precisa de 1 minuto de caça medida antes de valer. Fechado com o bot ligado: volta com o bot caçando no mesmo círculo.
- Painel "Enquanto você estava fora" (tempo, nível antes → depois, XP, monstros, skills, loot, gastos) e seção
  "COM O JOGO MINIMIZADO" no painel do Bot com o ritmo em XP/h. Campo novo no save: `caca_fora`.
- Testes: 10 checagens novas (sem medir não dá nada, mede o ritmo, para quando a poção acaba, limite de 12 h, app fechado 1 h); todos passaram.
  Prints novos: `4d_bot_minimizado`, `4e_caca_fora`.

**Decisões (minhas):** 100% do ritmo medido (sem risco de morte fora), limite de 12 h, 1 minuto de medição, janela de 10 min.

## 10/12 manhã — Mochila separada em ícones, bot com círculo de caça e compra em quantidade
**Pedido (notas coladas no chat, 09/12 tarde a 10/12 manhã):** autoloot deixando item para trás; ilha 2 pequena;
comprar muitos itens no mercador; bot andando muito em linha reta (opção de tamanho do círculo de caça e ficar no
mesmo bioma); bot travado tentando lurar em linha reta com um monstro bloqueando; armadura não cai (set laranja e armadura ainda azul).
E separar a mochila: ícone para habilidades, outro para mochila + set, outro para o bot, um só para bênção,
wiki separada; "vender tudo" fica na mochila; auto mana vai para as configurações do bot.

**Feito** (commit 4eb38a7):
- Ícones novos no alto da tela, ao lado da MOCHILA: SKILLS, BOT, BÊNÇÃO (dourado quando abençoado) e WIKI.
  Nível, XP e moedas desceram para baixo das barras, à esquerda.
- Mochila: só equipamento (com vida/ataque/defesa resumidos), itens, "Vender tudo ★", "O que vender" e "Construir".
- Painel Habilidades: atributos, skills com % para o próximo, Vocação, Tasks, Câmera e Gráficos.
- Painel Bot: ligar/desligar, tamanho do círculo de caça (50/80/120/160/200/300 m, padrão 120 m; antes era 200 m fixo),
  ficar no mesmo bioma (padrão SIM: só caça monstros da região onde ligou), Lurar e Auto poção de mana. Salvos (`bot_area`, `bot_bioma`).
- Bot sem área de monstros: anda em volta do centro (ronda) em vez de ficar indo e voltando em linha reta.
- Bot destrava: se manda andar e o personagem não sai do lugar (0,4 s), contorna pelo lado e troca de lado se continuar preso.
  Lurando, depois de 4 tentativas deixa aquele monstro de lado por 20 s; com 6 e já tendo grupo, começa a lutar ("Caminho bloqueado").
  Caçando, se um monstro na frente bloqueia o caminho até o alvo, bate nele primeiro.
- Autoloot: o bot busca sacos até 700 px mesmo com alvo (antes 260), desde que nenhum monstro esteja encostado;
  lurando, pega o loot até 700 px quando o grupo morre. Com o AUTO ligado o saco é pego a 130 px (antes 90).
- Mercador: "Quantidade por toque" (1, 5, 10, 25, 50, 100); se as moedas não dão, compra o que dá. COMPRAR subiu na loja.
- Armaduras: lobo glacial e yeti (Planície de Neve) não deixavam nenhuma; agora deixam as roxas (1,5%) e laranjas (0,3%)
  das 3 vocações. Ilha 2: dracônica 1,2% → 2,5% (brutamontes) e 1% → 2% (dragão jovem, que ganhou manto arcano 1,2%), gibão do vento 2%.
- Testes: 15 checagens novas (círculo, bioma, contornar, desistir do monstro, loot a 450 px, compra de 10 e de "o que dá",
  armadura no yeti, ícones e painéis); todas passaram. Prints novos: `4b_habilidades`, `4c_bot`.

**Decisões (minhas):** opções e padrão do círculo (120 m), bioma = nome da região que aparece na tela, 20 s de "deixar de lado",
quantidades da compra, chances das armaduras. Ilha 2 pequena ficou anotada: é uma mudança grande no mapa (pergunta ao dono).

## 09/12 noite (4) — Bot lurando e monstros agrupáveis
**Pedido:** o bot lurar a quantidade de monstros que o dono marcar antes de matar; os monstros seguem travando no mapa,
ideia de deixar os monstros agrupáveis.

**Feito** (commit 82114d0):
- Lurar no bot: botão "Lurar" na mochila (não, 2, 3, 4, 5, 6, 8, 10, 12, 15, 20; fica salvo, campo `bot_lurar`).
  O bot anda até o próximo monstro quieto da área sem bater, até juntar o número marcado atrás dele (monstros a até 450 px).
  Começa a lutar antes se a vida cair abaixo de 50%, se não houver mais monstro para puxar ou depois de 45 s.
  Quando o grupo morre, pega o loot e volta a juntar. Curas e poções seguem funcionando enquanto junta.
- Monstros agrupáveis: não colidem mais entre si (só com árvores, pedras e o jogador), então não se trancam em fila.
  Para não virarem uma pilha só, se afastam de leve dos vizinhos encostados (grade de 64 px, conta a cada 2 quadros).
- Medido no ponto das hordas da ilha 2 (12802, 5492), xvfb/PC: física 5,75 → 4,28 ms; quadro 40,9 → 31,5 ms.
- Testes: 6 checagens novas (bot junta antes de bater, não bate enquanto junta, mata o grupo, monstro não colide com monstro,
  monstros no mesmo ponto se espalham); todas passaram. Print novo: `tests/captura_lure.gd`.

**Decisões (minhas):** opções do botão, limite de 50% de vida para parar de juntar, 45 s de tempo máximo.
O jogador continua sendo bloqueado pelos monstros (dá para ser cercado, como no Tibia).

## 09/12 noite (3) — Bot: curas, magias e fôlego
**Pedido:** o bot não usava as curas nem as magias de ataque e spamava o ataque, gastando o fôlego sem deixar carregar;
deixar o fôlego ir até 100% antes de gastar de novo é mais efetivo.

**Feito** (commit 513cee9):
- Causa: o bot atacava antes de tentar a magia, e a magia só sai com o personagem parado; o ataque sem parar zerava a espera do fôlego.
- Magias antes do ataque comum (`bot._atacar`, `bot._tentar_magia`), sem mensagens de "sem mana"/"vida cheia".
- Cura com magia abaixo de 70% de vida; poção abaixo de 40% (antes: só abaixo de 40% e só sem poção).
- Fôlego em ciclo: ataca até acabar, depois só magias e posicionamento até encher 100% (`bot.recarregando`).
- Mago/curandeiro: orbe sempre deixa mana para uma cura; tirada a regra de só usar magia acima de 50–60% de mana.
- Testes: 3 checagens novas (cura com 60% de vida, magia de ataque, espera o fôlego encher); todos passaram.

**Decisões (minhas):** limites de 70% (cura) e 40% (poção).

## 09/12 noite (2) — Ilha Gélida (ilha 3), itens laranja, mapa mais bonito e mapa interativo
**Pedido:** aplicar todas as sugestões de mapa; minimapa interativo e aberto; criar a ilha 3 (região 2 ficou fraca) com teto de
20 mil XP para monstros de single target e 10 mil para os de lurar; entrar e já ficar um pouco difícil; uns 2 dias lá forjando
até aparecer item laranja; criar itens laranja.

**Feito** (commit 76f3fbf):
- Mapa cresceu para 22800 de largura. Ilha Gélida (`world.ILHA3`, x 17400–22400) só de barco (3000 moedas; volta 100).
  Partes: Planície de Neve (sul, lobos glaciais e yetis em grupinhos), Geleira das Hordas (oeste, 30 hordas de 5–7 para lurar),
  Bosque de Cristal (leste) e Trono do Inverno (norte) com 75 monstros espalhados para matar um por um.
  Acampamento Gélido com barqueiro, mercador e ferreiro; 5 fogueiras novas (no fim da lista). Árvores de cristal e pinheiros nevados.
- 8 monstros (versões de gelo dos desenhos, com aura fria): lurar = lobo glacial 5000 XP, yeti 7000, minotauro de gelo 8500,
  golem de cristal 10000 (teto). Um por um = gárgula de gelo 12000, feiticeira do gelo 14000, lich do inverno 17000, dragão de gelo 20000 (teto).
  Balanço medido no teste de lure (30 s): guerreiro 100 roxo com 8 monstros chega a 761/2312 de vida (difícil);
  roxo ★4 aguenta 12–15 monstros. Bot arqueiro/mago 100 ★3 no Bosque de Cristal sobrevive (9–13 milhões XP/h); mago no Trono morre (o mais difícil).
- 21 itens laranja (roxo × 1,43): set solar (guerreiro, + espada/machado/martelo), set da fênix (arqueiro), set astral (mago). Só caem na ilha 3
  (0,3–0,4% cada nos de lurar, 0,7–0,9% nos de um por um); forjam até 5 estrelas.
- Barqueiro com lista de destinos (`main.viajar_para`, `preco_barco`); teleporte premium em ciclo Porto → Ilha 2 → Ilha 3 → Porto.
- Visual do mapa: chão com 2 pixels por célula, bordas tremidas e filtro suave (sem quadrados), granulado leve, margem clara nos lagos;
  brilho animado na água (`scripts/brilho_agua.gd`, só a tela); tufos de grama, flores, pedrinhas, neve, brasas e rachaduras por região
  (1 chamada por pedaço); praça de pedra e placa com o nome em cada vila; faixa com o nome da região ao entrar.
- Mapa aberto interativo: arrastar, pinça/roda/+/− para zoom, botão de voltar ao jogador, ícones (fogueira, vila, mercador,
  ferreiro, barco, escada, Guardião), tocar num ícone mostra o nome, tocar no chão marca destino (bandeira + seta com metros na tela;
  some ao chegar). Minimapa com os mesmos ícones.
- Save antigo: o mapa explorado é copiado linha por linha para o mapa maior.
- Testes: 191 checagens, todas passando (novas: ilha 3, laranja, barco, mapa interativo).

**Decisões (minhas):** tema da ilha 3 = gelo; preço do barco 3000; laranja só por drop (a forja continua só subindo estrelas);
sombras das árvores já existiam, não mexi; desempenho medido igual ao de antes (+1 ms, +140 draw calls no PC).

## 09/12 noite — notas do microfone, forja, bênção grátis, ícones e hordas mais leves
**Pedido:** 4 notas ditadas (guerreiro usar a arma da melhor skill; guerreiro no auto não rolar; monstros não desviam
das árvores; bot mago atacando de longe e errando; ilha 2 travando em (12802, 5492); autoloot deixando item para trás);
bênção grátis até o nível 80; não ficar preso em árvores e pedras; forja simples (minério de ferro de todos os monstros +
moedas de forja de desmanchar armas, itens com estrelas); botões menos "bola com texto"; sugestões para o mapa.
Respostas do dono: estrela = +10% de força (branco 1★, verde 2★, azul 3★, roxo 4★, laranja 5★); forja nunca falha;
botões com ícone e nome pequeno embaixo.

**Feito** (commit f45bd87):
- Guerreiro sempre na arma da skill mais alta: a nota da arma conta o bônus da skill (`player.nota_para_mim`);
  troca sozinho quando sobe espada/machado/clava e ao ligar o AUTO (`usar_arma_da_melhor_skill`).
- Bot: guerreiro não rola mais. Arqueiro/mago ficam mais perto (até ~62% do alcance, no máximo 300 px) e só atiram
  dentro de 85% do alcance; a mira segue o alvo do bot e mira à frente de quem anda (flecha, orbe, fogo, gelo, sagrado).
- Autoloot: com o AUTO ligado o saco é pego a 90 px (antes 28); o bot vai pegar loot a até 260 px mesmo com alvo,
  se nenhum monstro estiver encostado, e a até 700 px sem alvo. Saco dura 300 s (antes 150).
- Monstros contornam árvores, pedras e paredes: ao bater, andam de lado por 0,45 s (`enemy._escolher_contorno`).
  Monstro parado fora da tela não roda física.
- Jogador: bate na árvore/pedra e para; se continuar empurrando de frente por 0,12 s, escorrega para o lado e contorna (`player._destravar`).
- Travamento na ilha 2: o ponto tinha 71 monstros num raio de 700 px (hordas do norte). Novo `scripts/cache_monstros.gd`:
  no modo econômico cada tipo de monstro é desenhado uma vez numa textura (6 passos × calmo/perseguindo) e vira 1 desenho.
  Medido no ponto: 61 → 35 ms por quadro, 1658 → 1116 draw calls (xvfb, PC).
- Bênção grátis até o nível 80 (`Data.BENCAO_GRATIS_ATE`): começa abençoado e volta sozinha a cada renascer; acima de 80 custa 200 × nível.
- Forja: ferreiro na Vila Inicial, Vila do Bosque e acampamento da ilha. Monstros deixam minério de ferro (45%, 1 + XP/1200).
  Desmanchar dá moedas de forja: branco 1, verde 3, azul 8, roxo 20 (× 1 + estrelas). Forjar a estrela n custa
  10·n·(cor+1) minério e 4·n·(cor+1) moedas (ex.: roxo ★3 = 120 minério + 48 moedas). Cada estrela +10% (mínimo +1 por atributo).
  Item forjado = id "base#n", criado em `Data._init` (ITENS virou var; a lista fixa é ITENS_BASE). Estrelas aparecem no ícone e no nome.
  Minério e moedas de forja não entram no "vender tudo". Wiki ganhou "Forja" e "Bênção".
- Botões da tela com ícone desenhado e nome miúdo: arma equipada no ATACAR, orbe, chama, floco de gelo, cruz de cura,
  mochila, poção, carne, setas do AUTO, barco do teleporte, mira (single), ondas (área), armas das vocações e ícone do USAR
  conforme a ação (fogueira, mão, balão de fala, machado, vara...).
- Testes: 26 checagens novas (forja, bênção, arma por skill, minério, contorno de árvore); todos passaram.

**Decisões (minhas):** bênção até 80 renova sozinha (não precisa apertar); forja só no ferreiro; desmanchar só da mochila
(o vestido não); cache de monstros só no modo econômico (mais de 14 monstros na tela), o resto continua desenhado em código.

## 09/12 tarde (5) — notas do microfone: auto mana, single mais forte, bênção, vender por cor
**Pedido (3 notas ditadas na Ilha Esquecida, issue #1):** auto usar poção de mana; aumentar um pouco o dano single;
bênção que protege os itens da mochila na morte, com preço alto; no "vender tudo", escolher por cor o que vende
(ex.: vende branco/verde/azul e guarda roxo) e opção de vender só os repetidos (tem 2 espadas roxas, vende 1).
Respostas do dono: a bênção protege mochila **e** equipamento; preço 200 × nível.

**Feito** (commit a97c29b):
- Auto poção de mana: bebe sozinho quando a mana fica abaixo de 50%, no máximo 1 por segundo ("+mana" na tela).
  Botão "Auto mana: SIM/não" no alto da mochila (ligado por padrão, fica no save).
- Single +25% (`Data.MULT_SINGLE`): ataque básico (espada, flecha, orbe) e magias de um alvo (golpe, sagrado, fogo, gelo).
- Bênção: botão "Bênção" no alto da mochila; custa 200 moedas × nível (nível 36 = 7.200); não compra em combate.
  Na próxima morte não cai nada da mochila nem do equipamento; a XP e as skills caem normalmente; a bênção some. Fica no save.
- Vender tudo com regras por cor: botão "O que vender" (mochila) e as mesmas linhas no mercador. Cada cor alterna
  Vende todos → Só repetidos → Não vende. Padrão: branco/verde/azul vendem todos, roxo só repetidos.
  "Só repetidos" deixa 1 de cada item contando o que está vestido. Materiais sempre vendem; comida, poções, ferramentas e madeira nunca.
- Testes: 16 checagens novas, todos passaram.

**Decisões (minhas):** limite da auto mana em 50%; a bênção é comprada pela mochila em qualquer lugar.

**Ajuste do dono (commit 451b942):** bênção pode ser comprada em combate; "só repetidos" vale para todos os itens:
agora é o padrão em todas as cores (saves antigos passam para o novo padrão) e há a linha "Todas as cores: só repetidos".
Cada cor ainda pode ser trocada para "Vende todos" ou "Não vende". Teste antigo do mercador ajustado (fica 1 de cada item).

## 09/12 tarde (4) — 12 sets por cor, cada cor com sua força
**Pedido:** a cor do item acompanhar a borda; cada cor um nível de força; 3 sets por cor (guerreiro, arqueiro, mago/curandeiro).
Respostas do dono: aceitou a divisão proposta, pintar o item inteiro, e tirar Cinzas/necromante/bruxa do jogo guardando para a próxima ilha.

**Feito** (commit 49cc1e1):
- 12 sets de 5 peças (guerreiro tem escudo também):
  branco = ferro / couro / aprendiz (novo); verde = bárbaro / caçador / mago; azul = sombrio / escamas / druida; roxo = dracônico / vento / arcano.
- Peças novas: set Aprendiz (5), Capa de ferro, Escudo bárbaro, Capa dracônica.
- Força por cor: atributos = base da classe × 1,5 (branco), 2,5 (verde), 3,5 (azul), 5 (roxo). A mesma cor tem a mesma força nas 3 classes.
  Ex.: armadura do guerreiro def 6/10/14/20, vida 38/63/88/125. Armas também por cor (espada roxo 36, azul 26; cajado magia 4/14/26/40).
- Todo item pintado na cor da raridade (tons claro/escuro por classe); chifres, espinhos e mãos das armaduras seguem a cor.
- Set das Cinzas, necromante e bruxa ficaram no código com `guardado: true`, não caem de nenhum monstro e somem da wiki.
  Guardião agora dá peças azuis (sombrio, escamas, druida). Necromante dá druida; bruxa dá mago.
- Wiki: página "Sets" e itens ordenados por cor. Vitrine de sets mostra os 12.
- Testes: todos passaram, com 2 checagens novas (12 sets e cada cor mais forte que a anterior; guardados não caem).

**Decisões (minhas):** itens das Cinzas/necromante/bruxa que já estão no save continuam usáveis (azuis);
o balanço de lure (`tests/lure.gd`) agora usa bárbaro no lugar das Cinzas e não foi rodado de novo.

## 09/12 tarde (3) — raridade, item melhor, vida no modo área, teleporte premium
**Pedido:** aviso na tela de novo melhor item; toda classe no modo área usar 1 ou 2 itens de vida para tankar mais waves;
botão de teleporte fácil para a ilha 2 só para premium (premium infinito no personagem dele); tempo do boss correr com o jogo fechado;
tirar os itens laranjas dos níveis baixos: ilha 1 até azul, ilha 2 verde/azul/roxo, laranja só na ilha 3; roxo é o mais forte por enquanto.

**Feito** (commit bf6c457):
- Raridade em `Data.RARIDADES`/`RARIDADE_ITEM`: branco (comum), verde, azul, roxo, laranja (reservado). Moldura do ícone e nome na mochila
  na cor da raridade; wiki mostra a raridade. A moldura laranja antiga (cinzas e arco espectral) acabou: viraram azul.
  Continente: no máximo azul (cinzas, sombrio, necromante, raros do leste). Ilha Esquecida: sets dracônico, arcano e do vento = roxo;
  2–3 drops novos verde/azul em cada um dos 8 monstros da ilha. Nenhum laranja existe.
- Aviso "NOVO MELHOR ITEM" no alto da tela por 10 s ao pegar loot ou comprar um item com nota maior que o equipado (pela vocação);
  tocar no aviso equipa.
- Modo área: depois do melhor set, troca até 2 peças (nunca a arma) pelas de mais vida, se ganharem pelo menos 10 de vida.
  Trocar Single/Área agora refaz o set. Teste: mago com arcano + dracônico vai de 142 para 322 de vida no modo área.
- Botão ILHA 2 (premium): teleporte grátis do continente para o cais da Ilha Esquecida; na ilha vira PORTO. Bloqueado em combate.
- Premium ligado por padrão e religado em saves antigos (campo `premium_v6`); o interruptor do painel premium continua.
- Relógio real: o save grava a hora (`relogio`) e ao carregar soma o tempo fechado; com o app minimizado também soma. O Guardião
  (30 min) e os monstros (3 min) voltam no horário mesmo sem jogar.
- Testes: 21 checagens novas, todas passaram.

**Decisões (minhas):** cinzas e arco espectral viraram azul (ilha 1 só até azul), roxo ficou com os sets da ilha 2;
o desenho dos itens das Cinzas continua com detalhes cor de brasa, só a moldura mudou; teleporte não funciona com 5 s de combate.

## 09/12 tarde (2) — barra rápida de vocação no topo
**Pedido:** 4 botões na própria tela do jogo (no topo, como os de comer), sem abrir painel: tocar numa classe
veste o melhor set dela que estiver na mochila e já vira essa classe; aí aparecem 2 botões, Single e Área.

**Feito** (commit 06b3df2):
- Barra no topo, ao lado do microfone: GUERREIRO, ARQUEIRO, MAGO, CURANDEIRO (a ativa fica acesa com anel).
- Tocar numa classe troca na hora e veste o melhor de cada slot (mochila + corpo) com uma nota por vocação
  (`player.nota_item`): guerreiro = dano, defesa, vida e regen; arqueiro = um pouco de tudo e velocidade;
  mago = magia, mana e regen de mana; curandeiro = como o mago com um pouco de vida e defesa. Arma de outra vocação não entra.
- Depois de tocar, SINGLE e ÁREA aparecem embaixo por 8 s; tocar num deles troca o modo e some. Mensagem resumida
  ("Vestiu o melhor set de Mago (6 peças)") no lugar de uma linha por peça.
- O antigo botão colorido saiu; o painel de vocação continua na mochila (e no primeiro jogo) e também veste o melhor set.
- Testes: 5 checagens novas (botões, set de mago, modos, volta ao set de ferro); todos passaram.

**Decisões (minhas):** ao trocar de classe o modo atual é mantido até ele tocar em Single/Área; os botões de modo
somem sozinhos depois de 8 s.

## 09/12 tarde — vocações single/área, tasks automáticas, vender tudo e wiki
**Pedido:** progressão para o guerreiro lurar (nível 40: 10–15 monstros low; 60: 25–30; 80: 10–15 da ilha);
4 vocações (guerreiro, arqueiro, mago, curandeiro) com 2 modos cada (single e área), escolhidas com 4 botões e
depois 2; tasks sem NPC, automáticas e infinitas (25, 50, 100, 250, 500, 1.000... com 20% da XP por monstro);
"vender tudo" no NPC e na mochila (só premium); wiki dentro do jogo.

**Feito** (commit e3d1e05):
- Vocações em `Data.VOCACOES`: vida/mana por nível (guerreiro 18/4, arqueiro 12/12, curandeiro 8/24, mago 6/28),
  redução de dano por nível (guerreiro até 50%, arqueiro 25%, curandeiro 15%, mago 8%), regen por nível,
  dano (mago 1,45, arqueiro 1,15, guerreiro e curandeiro 0,85) e cura (curandeiro 1,7, guerreiro 1,0, arqueiro 0,75, mago 0,4).
- Modo área = 55% do dano. Guerreiro: golpe/giro; arqueiro: sagrado/chuva de flechas; mago: fogo/explosão;
  curandeiro: gelo/tempestade; cada um com sua cura. Ataque básico em área: giro de 72 px, flecha e orbe que explodem.
- Arma de outra vocação causa só 30%; ao escolher a vocação ganha a arma inicial uma vez.
- Painel de vocação (abre no primeiro jogo; botão colorido ao lado do microfone e na mochila).
- Sem invencibilidade de 0,2 s depois de apanhar; defesa agora corta metade com 50 pontos (antes 25).
- Simulação `tests/lure.gd -- tanque` (monstros imortais em volta, 30–60 s): guerreiro 40 segura low com ~23 poções/min;
  40 na ilha morre; 60 segura 30 low quase sem poção; 60 na ilha sofre (52 poções/min); 80 segura 15 da ilha
  (~28 poções/min); mago 40 morre com 15 low em 16 s. Obs.: só uns 8–10 monstros cabem encostados.
- Tasks automáticas por monstro (`main.tasks`), metas 25 → 50 → 100 → 250 → 500 → 1.000 → 2.000 → 5.000 → 10.000 → 20.000...;
  prêmio = meta × XP × 20%. Mestres de tarefas removidos das vilas. HUD mostra as 3 últimas caçadas; painel "Tasks" na mochila.
- "Vender tudo" no mercador; "Vender tudo ★" na mochila só com premium (sem pagamento ainda: liga no painel premium para testar).
- Wiki: classes, monstros (XP, vida, dano, onde nasce, loot %), itens (atributos, preço, quem dropa), regiões, sistemas e controles.
- Save continua versão 5 com campos novos (vocacao, modo, kits, tasks, premium).

**Decisões (minhas, o dono não respondeu):** trocar de vocação é livre a qualquer hora; premium é só um interruptor de teste;
monstros do arqueiro/curandeiro/mago e números de cura podem ser ajustados depois de jogar.

## 09/12 manhã (2) — histórico e microfone do desenvolvedor
**Pedido:** uma skill para anotar tudo que fizemos; depois, um "microfone do desenvolvedor" dentro do jogo para
comentar modificações e ideias enquanto joga, salvando nos resumos para aplicar depois.

**Feito** (commits d62a093 → 829c049):
- HISTORICO.md com todas as sessões desde o protótipo; regra no CLAUDE.md de registrar cada sessão; skill `cinzas-diario`.
- Botão de microfone no HUD (ao lado das barras, tecla M no PC) com contador de notas não enviadas.
- Caixa de notas na metade de cima da tela: o dono dita pelo microfone do teclado do celular (ex.: Gboard).
- Cada nota guarda contexto: região, posição, nível, arma, vida, data/hora e versão (0.9.0).
- Notas salvas no aparelho (`user://notas_dev.json`). Botões: Salvar, Enviar ao GitHub, Copiar tudo, Apagar.
- "Enviar ao GitHub" abre uma issue já preenchida com a etiqueta `nota-dev`; o dono confirma no navegador.

**Decisões (minhas, explicadas ao dono):** não gravar áudio. O arquivo ficaria preso no celular, e enviar sozinho
exigiria uma senha do GitHub dentro do APK, que é público. O ditado do teclado já vira texto que eu consigo ler.

---

## 09/12 manhã — Ilha Esquecida (alto nível)
**Pedido:** segunda ilha para alto nível (a primeira vira "low level"), NPC que leva cobrando caro;
andar 0 com monstros corpo a corpo e infestações no norte (1800–3200 XP) para o cavaleiro lurar;
andar de cima com monstros à distância (3400–5000 XP) para arqueiro e mago matarem um por um;
bot andando mais longe; arqueiro com mais dano single; mago +25%.

**Feito** (commit e49079a):
- Ilha Esquecida além do mar (x 11300+). Barqueiro no Porto: ida 1000 moedas, volta 100. Acampamento com fogueira, mercador e tarefas.
- Andar 0: lagarto guerreiro (1800), serpente de fogo (2200, bote), draconato (2700), brutamontes de lava (3200, pancada em área).
  Sul com monstros soltos; norte com 32 hordas de 5 a 7 (~210 monstros).
- Andar de cima (Ruínas Altas, 3 escadas): xamã lagarto (3400), vigia arcano (3800), dragão jovem (4400), lich (5000), espalhados.
- Sets dracônico (cavaleiro), arcano (mago), do vento (arqueiro) + espada/machado/martelo dracônicos, cajado arcano, arco do vento.
- Bot: área 2000 px, busca 800 px; desliga ao trocar de andar ou viajar.
- Arqueiro +35% por flecha; mago +25% em fogo e orbe (sagrado continua metade do fogo sem o bônus do mago).
- Modo econômico: com mais de 14 monstros na tela, os contornos não são desenhados (infestação de ~76 para ~45 ms no teste).

**Decisões:** andares ficam lado a lado no mapa e se ligam por escadas; projéteis de monstros são mais lentos para dar tempo de rolar.

---

## 09/12 madrugada — rodada grande sem o dono (ele foi dormir)
**Pedido:** skills caem na morte; skill shielding; sede cresce com nível; FPS 8 no mapa escuro; mais sets, monstros e mapa
(para os lados); vender loot; slots como no Tibia; tarefas; bot de caça; pesca com skill; árvores melhores e estradas;
madeira e construção de casas/vilas; aceitar sugestões.

**Feito** (commits b855b10 → e556d67):
- Desempenho: monstros redesenham ~20x/s, HUD 30x/s, minimapa ~7x/s; opção "Gráficos: rápido" (1280x720 ampliado), padrão.
- Skills caem ao morrer (metade do necessário para o nível, pode cair de nível). Skill de escudo e de pesca.
- Sede máxima +4 por nível e gasto menor. Slots como no Tibia (elmo/armadura/calça/botas na coluna do meio).
- Mapa para o leste: Bosque Antigo, costa e mar; montanhas ao norte do leste. Estradas; árvores redesenhadas.
- 3 vilas de madeira: Mercador (vender todo o loot / item a item, comprar), Mestre de tarefas (até 3, XP e moedas), Pescador.
- Madeira com machado (toco rebrota em 5 min); construir casa (40), fogueira (12), cerca (4); casa = ponto de descanso.
- Pesca com vara: lagos e mar; peixes, peixe dourado, pérola.
- Monstros do leste: javali, urso, bandido, bandido arqueiro, homem-peixe, ent. Sets bárbaro, druida, escamas; arco élfico.
- Bot (AUTO): caça na área, desvia, cura, come, luz, pega loot, patrulha.
- Monstros comuns renascem 3 min depois, fora da vista. Save automático a cada minuto e ao minimizar o app.

**Sugestões deixadas:** baú, bênçãos, cozinhar, barco para ilhas, chefe do leste, som, bot que vende.

---

## 08/12 noite (3) — skills, papéis e mais monstros
**Pedido:** luz para todas as classes; sem classe fixa (estilo Albion) com skills espada/machado/clava/distância/magia;
itens de cavaleiro dão vida e regen, arqueiro equilíbrio, mago mana/regen/dano com pouca defesa; rolagem da mochila;
Guardião não aparecia, fazer 3; 5 monstros de 700–900 XP.

**Feito** (commit d672ca0): skills que sobem com o uso (+3% de dano por nível acima de 10); classe clava;
papéis dos sets; magia de luz (20 mana, 90 s); 3 Guardiões que voltam em 30 min; aranha, minotauro, bruxa, ceifador, gárgula;
mochila rola arrastando em qualquer lugar.

**Decisão minha (sem resposta do dono):** Guardiões voltam 30 min de jogo depois de mortos.

---

## 08/12 noite (2) — magias por classe
**Pedido:** espada → cura; arco → magia de ataque (metade do fogo) e cura (metade da do guerreiro); cajado → fogo barato e forte.
**Feito** (commit 7f888ef): CURA / SAGRADO + CURA leve / FOGO conforme a arma; segundo botão de magia só para o arqueiro.
**Nota:** a câmera inclinada parecia só zoom; o dono gostou de como estava e ficou assim.

---

## 08/12 noite (1) — câmera, minimapa, Terras Sombrias
**Pedido:** câmera inclinada, minimapa, monstros mais fortes mais longe, mapa mais sombrio.
**Feito** (commit f26e3b8): câmera própria com visão inclinada (liga/desliga); minimapa com névoa e mapa inteiro;
mapa cresce para o norte (Terras Sombrias) com escurecimento e vinheta; lobo das sombras, cavaleiro negro, necromante, golem.

---

## 08/12 tarde/noite — sprites, desempenho
**Pedido:** sprites de armas, sets, cajados, arcos, roupas e roupas dos monstros; depois "está travando muito".
**Feito** (commits 3d6e6be, cda0471): visual minimalista detalhado (personagem com 7 slots visíveis, 46 itens, monstros com roupa);
cada arma luta diferente (arco atira, cajado solta orbe); chão como textura e árvores em pedaços (~340 ms → ~30 ms por quadro).

---

## 08/12 tarde — começo do projeto
**Pedido:** jogo novo do zero para Android, RPG/aventura, mistura de Tibia com Elden Ring, publicar na Play Store, visual minimalista.
**Decisões do dono:** single-player; joystick + botões com stamina; morte estilo Tibia antigo (perde XP e itens); repositório no GitHub.
**Feito** (commit 997b181): Godot 4.7.2, mapa aberto procedural, combate com esquiva e aviso de golpe, fome e sede,
fogueiras, morte com perda, mochila, save, APK pelo GitHub Actions na release `teste`.
