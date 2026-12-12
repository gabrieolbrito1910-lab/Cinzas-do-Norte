# Pendências — Cinzas do Norte

Lista do que o dono pediu e das ideias abertas. Itens feitos ficam marcados até a rodada seguinte.

## Feito (11/12, tarde)
- [x] Nível da hunt Fácil/Médio/Difícil por monstro (libera com 2.500 e 50.000 abates), botão nas Tasks e na wiki Hunts.
- [x] Bug da mochila que descia para fora da tela com ela cheia: Fechar fixo embaixo, coluna do equipamento com rolagem, texto longo corta com "…".
- [x] Crítico sorteado uma vez por magia em área: todos levam crítico juntos e aparece um "CRÍTICO!" grande no centro.
- [x] 4 bosses em arenas fora do mapa (Lobisomem Branco 100, Colosso de Cristal 200, Anjo Caído 300, Dragão Dourado 350), ícone BOSS, magias grandes.
- [x] Guardião das Cinzas e Rei Dourado saíram do mapa (o Dragão Dourado ficou no lugar do Rei para o set dourado).

## A fazer
- [ ] **Próximo pacote (dono, 11/12 15:08, "só anote"):**
  - Fragmento dourado não pode ser vendido no NPC (o dono vendeu sem querer). Tirar da lista VENDER do mercador e bloquear em `main.vender`.
  - Preço de venda dos itens laranja maior. Hoje: roxo 101–532, laranja 134–751, dourado 181–1.053 (só ~1,4× o roxo).
    Proposta: laranja ×3 (uns 400–2.250); ver se o dourado acompanha.
  - Nível da hunt muda SOZINHO (dono, 15:10): ao chegar em 2.500 abates o monstro vira Médio e em 50.000 vira Difícil,
    com aviso na tela ("Carranca agora no Médio!"). Saves que já liberaram sobem ao carregar. "Pela quantidade de bicho,
    o boneco já está forte o suficiente." O botão vira só informação (nível atual e quanto falta pro próximo);
    deixar um jeito de baixar manualmente só se o dono pedir.
  - **Guerreiro solta magia enquanto lura (dono, 11/12 23:42):** "nunca parar de usar habilidade andando com monstros perto".
    Hoje, com `bot.juntando`, o bot só anda e dá `return` (bot.gd, passo 4) — não ataca nada; e no "Sobraram N: puxando mais"
    ele deixa para trás monstro que morria com mais 1 magia. Fazer: durante o lurar, se a magia (single ou área) estiver pronta e houver
    monstro no alcance, soltar sem parar de andar; dar prioridade ao monstro que morre com 1 golpe; o fôlego para lurar continua
    reservado (não gastar a ponto de ficar sem fôlego para correr). Medir antes/depois com `tests/lure_guerreiro.gd` (XP/h e quantos desistem).
  - **Casa de caça com XP offline (dono, 11/12 23:42; "serviceiros de caça / funcionários"):** construir uma casa no meio da hunt;
    a casa guarda o RECORDE de XP/hora daquela hunt e sobe sozinha quando o jogador bate um valor maior; depois de instalada,
    rende essa XP o tempo todo, mesmo deslogado. Por enquanto sem teto e sem custo (balancear depois: teto, custo, funcionários).
    Sugestões passadas ao dono (aguardando resposta):
    1. Recorde medido na média de 10 min (a janela que o `caca_fora.gd` já usa), não num pico de 1 minuto, para não inflar.
    2. Só conta o recorde caçando dentro do círculo da casa (mesma hunt), para a casa não "copiar" XP de outra hunt.
    3. Não somar com a caça minimizada: fora do jogo, credita o MAIOR dos dois (casa ou bot ligado), nunca os dois juntos.
    4. Uma casa ativa por vez (ou várias, mas só a melhor rende), senão vira casa em toda hunt.
    5. Ao entrar: aviso "Sua casa no [lugar] rendeu X de XP em Yh". Painel da casa com o recorde, o total rendido e a hunt.
    6. Usar o relógio real (unix) salvo; se o relógio do celular voltar para trás, não credita negativo.
    7. Só XP por enquanto (sem loot e sem skill). Futuro: funcionário caçador com nível, salário e teto (o "serviceiro").
    **Respostas do dono (11/12 23:47):**
    - Rende XP, **loot e moedas** (no ritmo do recorde).
    - **Gasta poções e comida** no mesmo ritmo do recorde (descontar da mochila, como o `caca_fora.gd` já faz).
    - **Só uma casa de caça** por jogador (construir outra = mudar a casa de lugar; não soma).
    - **Máximo de 24 h** creditadas por vez com o boneco offline.
    - Custo por enquanto: **400 madeiras** (aumentar depois para balancear). Prédio próprio (não é a Casa de madeira de 40).
    Minha decisão a confirmar: sem poção/comida, a casa segue rendendo a 50% (igual à caça minimizada, `RITMO_SEM_POCAO`).
  - **Compra automática de carne e poção para premium (dono, 11/12 23:47):** quando acabar (no bot, na caça minimizada e na casa),
    compra sozinho com as moedas, no preço da loja. Sugestão: o jogador escolhe no painel do Bot quanto manter (ex.: 100 poções, 50 carnes)
    e o jogo repõe até esse número; se faltar moeda, avisa e segue sem.
- [ ] Ver no celular o XP/hora no Médio e no Difícil (medido no teste: Fácil 47kk → Médio 65kk (+39%) → Difícil 90kk (+91%); ajustar se no celular não der 5/7/10kk).
- [ ] Ver no celular a dificuldade dos bosses (no teste com o bot: guerreiro mata em 1,5–2,5 min sem poção; mago morre muito). Ajustar vida/dano se ficou fácil.
- [ ] Ver o lag nas arenas com as magias grandes dos bosses (no xvfb não dá para medir FPS de verdade).
- [ ] Mais bosses depois (o dono disse "por enquanto" 100/200/300/350). Os outros 8 rascunhos estão em `scripts/visual_chefes.gd` (vitrine `tests/vitrine_chefes.gd`).
- [x] Dono escolheu as animações das magias (em `Data.ESTILO_MAGIA`); crítico mais discreto (só "CRÍTICO" em vermelho).
- [ ] Ver no celular a hunt do guerreiro com os monstros mais rápidos e se arqueiro/mago ainda conseguem kitar (monstros corpo a corpo fortes ~150).
- [ ] Ver se os avisos de ataque discretos ainda dão para esquivar jogando na mão.
- [ ] Ver no celular as magias escolhidas (meteoro e estrela que explode dão o dano quando batem no chão: ver se o atraso incomoda).
- [ ] Ver no celular o lag com as hordas maiores da Bahia (6–8 por horda); se pesar, voltar para 5–7.
- [ ] Ver se o fragmento na Bahia ficou baixo demais/alto demais (meta do dono: "pelo menos uma parte" depois de uns dias de caça).
- [ ] Mais monstros também em Pernambuco e na ilha 2? (nesta rodada só a Bahia ganhou).
- [ ] **Lobo (dono, 11/12 manhã): "o lobo aqui tinha ficado o mais bonito; na próxima rodada volte para ele."** O desenho aprovado é o
  da vitrine (`tests/vitrine_lobo.gd`, commit 5f4c4b1), guardado em `docs/referencias/lobo_aprovado_11-12.png`. Na próxima rodada: conferir
  se no jogo (tamanho real, câmera inclinada, modo econômico/cache das hordas) ele aparece igual ao print e deixar igual; usar como
  padrão de qualidade para os outros monstros (nível 1 do gráfico).
- [ ] **Gráfico: o dono escolhe o nível de melhoria** (1 silhueta dos monstros, 2 luz/sombra, 3 animação, 4 visão de lado, 5 sprites em imagem).
- [ ] Jogar no celular a onda grande em Pernambuco e ver se o lag melhorou. Próximo passo de desempenho: o HUD (~300 draw calls).
- [ ] Testar a noite toda com o bot minimizado e ver o resumo de manhã (ritmo medido x estimado).
- [ ] Balancear o treinador (20 moedas/tentativa) e o crítico/roubo/esquiva do dourado depois de jogar; decidir se vão para outras cores.
- [ ] Atributos especiais crescerem com a forja? (hoje não crescem).
- [ ] Testar no celular o lurar do arqueiro e do mago (linha reta, para a 230 px, atirar andando a 80%) e as opções bater/voltar.
  O arqueiro no teste mata devagar com grupo grande (passa perto de outros e o grupo cresce além do limite): ver no celular.
- [ ] Ver se os monstros quebrando árvore/pedra resolveu o travamento; se quebrar demais, subir `enemy.TEMPO_QUEBRAR` (1,2 s).
- [ ] Decidir se árvore/pedra quebrada por monstro volta depois de um tempo (hoje só volta ao reabrir o jogo).
- [ ] Ver se o dono quer que os sets travados não caiam na morte (hoje caem com a mesma chance do equipamento vestido).
- [ ] Forjar peça de um set travado: hoje só dá vestindo a classe dele. Ver se precisa de forja direto do set.
- [ ] Jogar Pernambuco maior: tamanho das partes e número de hordas (13–14 por parte).
- [x] **Brasil: próximo estado** = Bahia (11/12).
- [ ] Jogar a Bahia no celular: dano das hordas (1260–1560), vida/dano dos de longe (garimpeiro 300 x3, Curupira 340 x4, Caipora 380 x3),
  chance de laranja (0,55–0,65% nas hordas, 1,4–2% nos de longe), barco 10 mil, número de hordas (15–17 por parte).
- [ ] Ver no celular o tempo para abrir o jogo com a Bahia (no PC a carga foi de 1,6 s para 2,2 s; 1738 monstros no mapa).
- [ ] Testes instáveis: "monstro travado quebra a árvore" (falhou 1 vez no CI em 11/12) e "kite do arqueiro" (falhou 1 vez local). Passam na repetição; deixar fixos.
- [ ] Bahia: o garimpeiro dropa pérola (não existe item diamante). Criar "diamante" se o dono quiser.
- [ ] Próximo estado do Brasil depois da Bahia (vizinhos: Alagoas, Sergipe, Piauí, Minas, Goiás, Tocantins). Teto mínimo = o da Bahia (25 mil lurar, 60 mil um por um).
- [ ] Jogar Pernambuco no celular: dano das hordas (840–1180), Perna Cabeluda e Caranguejo-rei, chance de laranja, preço do barco (6000).
- [ ] Ver se o modo defesa (20%) está bom no celular, e se deve desligar já ao atacar ou só com o fôlego cheio.
- [ ] Ver no celular o tempo para abrir o jogo com o mapa maior (no PC o mundo leva ~0,3 s).
- [ ] Rei Dourado fica no trono (monstros de longe a ~800 px da arena): ver se atrapalham a luta.
- [ ] Lutar com o Rei Dourado no celular e ajustar: vida 100 mil, golpe 1100, raios 520 x3 (5 quando furioso), XP 80 mil.
  Meta: luta de uns 5 minutos no nível do set laranja. Ver se arqueiro/mago conseguem sem só correr em volta.
- [ ] Ritmo do set dourado: 2 fragmentos por dia + 20% de peça (da vocação). Peça escolhida = 5 dias; set de 6 peças ≈ 3–4 semanas.
  Se ficar lento/rápido demais, mexer em `Data.FRAGMENTOS_POR_PECA`, `CHANCE_PECA_OURO` ou na quantidade no loot do rei.
- [ ] Ver no celular a aura dourada do set completo e os sprites dourados (coroa, asas, auréola).
- [ ] Decidir se o Rei volta à meia-noite (diário de calendário) em vez de 24 h depois de morto.
- [ ] Ver no celular o HUD novo (letras maiores, loot à esquerda, ícones maiores) e o painel TELEPORT.
- [ ] Ver se o comer sozinho a 60 de fome gasta comida demais na caça minimizada.
- [ ] Sede no bot: na Ilha Gélida não há água perto; se a sede apertar, pensar num item de bebida (cantil) no mercador.
- [ ] Testar no celular a caça minimizada: ligar o bot, esperar 1 min, minimizar e voltar; ver se o ritmo bate com o real.
  Decidir se fica 100% do ritmo e 12 h, ou se deve render menos / ter risco de morte / ser só premium.
- [ ] **Próxima rodada: mais monstros na ilha 2** (resposta do dono em 10/12 à nota "achei a ilha 2 pequena").
  Pôr mais spawns na Ilha Esquecida (andar 0 e de cima) e medir o FPS nas hordas (ponto 12802, 5492) depois.
- [ ] Testar no celular o bot com círculo de 120 m e "mesmo bioma"; ver se o autoloot ainda deixa item.
- [ ] Ver no celular se os ícones do alto (SKILLS, BOT, BÊNÇÃO, WIKI) ficaram bons e se o nível embaixo das barras atrapalha.
- [ ] Testar no celular o bot lurando (6–10 monstros) e ver se o limite de 50% de vida para parar de juntar está bom.
- [ ] Ver no celular se os monstros ainda travam em algum lugar (agora só árvore, pedra e parede seguram).
- [ ] Ver no celular se o bot com fôlego em ciclo mata mais rápido; ajustar 70%/40% de vida se precisar.
- [ ] Jogar a ilha 3 no celular e ajustar: dano dos monstros, chance de laranja (meta: ~2 dias até o primeiro set), preço do barco.
- [ ] Ver o FPS no celular depois do chão novo e dos detalhes (medido no PC: igual).
- [ ] Sprites mais claros: ver no celular se os ícones novos dos botões agradaram; depois personagem e monstros.
- [ ] Conferir no celular o FPS nas hordas da ilha 2 com o desenho pronto dos monstros.
- [ ] Balancear custo da forja depois de jogar (minério por monstro, moedas por desmanche).
- [ ] Pagamento real da conta premium (Play Store) — hoje é um interruptor de teste.
- [ ] Curandeiro curar colegas (quando houver grupo/multijogador).
- [ ] Ajustar números das vocações depois de jogar no celular.
- [ ] Conferir no celular se a nota do "melhor set" escolhe as peças que o dono espera.
- [ ] Ilha 3 com os itens laranja (lendários).
- [ ] Ilha 3: decidir o destino do set das Cinzas, necromante e bruxa (guardados, `guardado: true` em data.gd).
- [ ] Conferir no celular se o single +25% ficou bom (dono achava fraco).
- [ ] Rodar de novo o balanço de lure com os sets novos e ajustar se o guerreiro ficou fraco/forte.

## Notas do microfone
As notas ditadas no jogo chegam como issues com a etiqueta `nota-dev` no GitHub
(`gh api "repos/gabrieolbrito1910-lab/Cinzas-do-Norte/issues?labels=nota-dev&state=open"`). A cada rodada: ler, copiar os pedidos para cá,
aplicar e fechar a issue com um comentário dizendo o que foi feito.

## Sugestões para as próximas rodadas
- **Baú na casa** para guardar itens (não perder tudo ao morrer).
- **Profissões com madeira**: carpintaria (arcos, cajados, escudos de madeira) e fogão para cozinhar peixe e carne (comida melhor).
- **Barco** no Porto para ilhas no mar com monstros e pesca rara.
- **Chefe do leste** (ex.: Rei Bandido no acampamento, Leviatã na costa).
- **Lista de mortes/estatísticas** e conquistas.
- **Som**: passos, golpes, ambiente do bosque e das Terras Sombrias.
- **Bot**: escolher o que vender, voltar para a vila quando a mochila encher, limite de poções.
- **Publicação na Play Store**: chave de assinatura própria, ícone adaptativo, nome do pacote definitivo.
