# Histórico — Cinzas do Norte

Registro de tudo que foi feito no jogo, sessão por sessão: o que o dono pediu, o que entrou,
as decisões tomadas e o que ficou para depois. Mais recente no topo.
O que ainda falta fazer fica em `PENDENCIAS.md`; como trabalhar no código fica em `CLAUDE.md`.

---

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
