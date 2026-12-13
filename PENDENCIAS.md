# Pendências — Cinzas do Norte

Lista do que o dono pediu e das ideias abertas. Itens feitos ficam marcados até a rodada seguinte.

## Feito (12/12, noite)
- [x] Fôlego do mago no single: roubo de fôlego na calça do Sol Eterno e do Abismo.
- [x] Relatório de lag (FPS por lugar e quedas com foto) e de XP/h das hunts, enviado junto com as notas do microfone.
- [x] Bot 4x mais leve (não varre mais o mapa inteiro a cada passo).

## A fazer
- [ ] **Dono:** jogar normalmente e, depois de uma hunt com lag, tocar no microfone → "Enviar ao GitHub". Na próxima rodada, ler a
  issue com a etiqueta `diagnostico` e atacar o que a foto mostrar (parte do código com mais ms/s, chamadas de desenho, monstros).
- [ ] O bot ainda gasta ~55 ms/s no PC (era ~225): `na_area` chama `world.nome_regiao` para cada monstro perto; dá para guardar.
- [ ] O jogo tem ~24.700 nós e ~10.800 pares de física (medido no relatório): ver se dá para cortar (arbustos/fogueiras com `_process`, colisões).
- [ ] Fôlego em geral: o fôlego só volta 0,7 s depois do último ataque, e o cajado ataca a cada 0,45 s; sem roubo de fôlego, quem
  ataca sem parar nunca recupera. Hoje só os sets dourado/mítico têm roubo. Ver se o dono quer mudar isso para todos.
- [ ] Ver no celular o FPS nas mulas depois das texturas prontas (meta: bem acima de 7). Se ainda pesar: magias do mago em área e números
  flutuantes (máx. 40) são os próximos; a física tem ~9800 pares de colisão em todo lugar (ver se dá para cortar).
- [ ] Ver se a memória aguenta as 10 texturas de pedaço (~5,6 MB cada) em celular fraco; dá para baixar `world.MAX_CACHE` ou `RES_CACHE`.
- [ ] Ver no celular a hunt um por um. Pisadeira de mago (270 kk/h) ficou bem acima de lurar mula (125): se achar demais, baixar a
  quantidade da Pisadeira. Bahia e PE ficaram mais cheias e não foram medidas.
- [ ] Jogar o Demônio das Cinzas no celular: no teste o guerreiro chegou a 53% de vida e o mago morreu 1 vez. Se ficou fácil, subir
  `perfura` (0,18) ou o dano (5200); se o mago sofrer demais, baixar o `TETO_GOLPE_BOSS` (40%).
- [ ] Ver se o guerreiro ainda está "inarranhável" nas hunts com o corte de 95% (antes 97,6%). Próximo passo, se precisar: 92%.
- [ ] Ver se o set mítico deve ter desenho próprio (hoje usa os desenhos do dourado pintados de carmesim) e aura própria.
- [ ] Jogar Minas no celular: dano das hordas (1750–2050), XP/h (guerreiro 116–132 kk/h no teste), tempo para abrir o jogo (2238 monstros).
- [ ] Próximo estado depois de Minas (vizinhos: Espírito Santo, Rio, São Paulo, Goiás). Teto mínimo = o de Minas (45 mil lurar, 110 mil um por um).
- [ ] Ver no celular o XP/h do guerreiro com a magia lurando (no teste subiu 75%: 49 → 86 kk/h). Se ficou forte demais, limitar
  a magia andando só ao modo área ou só com 3+ monstros perto.
- [ ] Casa de caça: balancear depois (dono): teto de XP/h, custo de manutenção, "funcionário caçador" com nível e salário. Hoje rende
  o recorde inteiro, sem custo além das poções. Ícone da casa no mapa e "Ir" na wiki ainda não existem.
- [ ] Ver no celular se a tela travada economiza bateria e se a CC mede os 10 min com ela (deve medir: a física não para).
- [ ] Ver se a compra automática começar ligada (100/100/50) agrada; o guerreiro compra poção de mana mesmo sem usar? (só repõe o que gasta).
- [ ] Ver no celular o XP/hora no Médio e no Difícil (medido no teste: Fácil 47kk → Médio 65kk (+39%) → Difícil 90kk (+91%); ajustar se no celular não der 5/7/10kk).
- [ ] Ver no celular a dificuldade dos bosses com 45% menos vida (no 500 o guerreiro mata o dragão em 48 s, o mago em 22 s).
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
- [ ] Teste instável: "kite do arqueiro" (falhou 1 vez local). O da árvore foi corrigido em 12/12.
- [ ] Bahia: o garimpeiro dropa pérola (não existe item diamante). Criar "diamante" se o dono quiser.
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
