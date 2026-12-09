# Cinzas do Norte

RPG de sobrevivência em mundo aberto para Android, feito em Godot 4.7.
Mistura o mapa aberto e a morte punitiva do Tibia com o combate de esquiva e stamina do Elden Ring.
Visual minimalista: tudo é desenhado com formas, sem sprites.

## Baixar no celular

Cada envio para `main` gera um APK novo. O link fixo fica em
**Releases → Build de teste → cinzas-do-norte.apk**.
O APK é sempre assinado com a mesma chave de debug (`android/debug.keystore`),
então a versão nova instala por cima da antiga sem apagar o save.

## Controles

| Celular | PC (teste) | Ação |
|---|---|---|
| Joystick (metade esquerda) | WASD / setas | Andar |
| ATACAR / ATIRAR / ORBE (segurar repete) | J | Ataque da arma equipada, gasta fôlego |
| ROLAR | Espaço / K | Esquiva com invencibilidade |
| MAGIA (muda com a arma) | L / U | Guerreiro: CURA · Arqueiro: SAGRADO e CURA · Mago: FOGO |
| USAR | E | Descansar na fogueira, colher, beber água |
| COMER / POÇÃO | F / Q | Comer a melhor comida / beber poção |
| MOCHILA | I / Tab | Itens, equipamento, skills, construir (pausa o jogo) |
| AUTO | B | Caça automática dentro da área onde foi ligada |
| USAR | E | Também: FALAR com moradores, CORTAR árvore (com machado), PESCAR (com vara) |

## Regras do protótipo

- **Mundo**: 16800×9000 (continente + Ilha Esquecida). A leste ficam o Bosque Antigo, a costa e o mar, com 3 vilas de madeira ligadas por estradas.
  No mapa original: Sul verde e seguro, norte cinza com o Guardião das Cinzas guardando a passagem.
  Depois dele ficam as **Terras Sombrias**: chão escuro, árvores mortas, tela escurecendo e monstros fortes
  (lobo das sombras, cavaleiro negro, necromante, golem, aranha, minotauro com investida,
  bruxa com rajada de 3 feitiços, ceifador e gárgula — os cinco últimos dão 700 a 900 de XP).
- **Ilha Esquecida** (alto nível): o Barqueiro do Porto leva por 1000 moedas (a volta custa 100).
  Andar 0: monstros corpo a corpo de 1800 a 3200 XP, com infestações (hordas) no norte para cavaleiros.
  Andar de cima (Ruínas Altas, por escadas): monstros de 3400 a 5000 XP que atacam de longe, para arqueiros e magos.
  Loot: sets dracônico (cavaleiro), arcano (mago) e do vento (arqueiro).
- **Dano por papel**: arqueiro +35% por flecha (dano alto em um alvo), mago +25% em fogo e orbe (maior dano).
- **Vilas**: Mercador (vende/compra; botão "vender todo o loot"), Mestre de tarefas (mate N monstros por XP e moedas)
  e Pescador. Casas servem para descansar como fogueiras.
- **Madeira e construção**: corte árvores com machado; construa casa (40), fogueira (12) e cerca (4) pela mochila.
- **Pesca**: vara de pesca perto de lago ou mar; skill de pesca; no mar saem salmão, peixe dourado e pérola.
- **Bot**: botão AUTO caça sozinho, desvia de golpes, cura, come, acende a luz e pega o loot.
- **Save**: automático a cada minuto e ao minimizar o app.
- **Minimapa**: canto superior direito, revela só onde você já andou. Toque nele para ver o mapa inteiro.
- **Câmera**: inclinada (visão 3/4) ou de cima; troca no botão dentro da mochila.
- **Inimigos**: lobo, esqueleto, espectro, troll e o Guardião das Cinzas. Todo golpe tem aviso vermelho: role para escapar.
- **Fogueiras**: recuperam tudo, salvam o jogo, viram o ponto de renascer e fazem os inimigos voltarem.
- **Sobrevivência**: fome e sede caem com o tempo; em zero, você perde vida. Frutas, carne e lagos.
- **Morte**: perde 10% da XP (pode cair de nível), a mochila inteira e 10% de chance de perder cada item equipado.
- **XP**: fórmula do Tibia (nível 2 = 100, nível 5 = 800).
- **Armas**: espada (golpe em arco), machado (mais lento, mais forte, arco maior), arco (flechas de longe, duas mãos),
  cajado (orbe que gasta um pouco de mana e aumenta o dano do FOGO, duas mãos).
- **Skills** (estilo Tibia/Albion, sem classe fixa): espada, machado, clava, distância, magia, escudo e pesca sobem
  usando a arma (magia sobe gastando mana). Cada nível acima de 10 dá +3% de dano daquela arma.
- **Papéis dos itens**: cavaleiro (ferro, cinzas, sombrio, escudos, martelos) dá vida máxima e regeneração;
  caçador equilibra tudo; mago dá mana, regeneração de mana e magia, mas quase nenhuma defesa.
- **Luz**: qualquer classe; 20 de mana; clareia as Terras Sombrias por 90 s (botão LUZ aparece no escuro, tecla O).
- **Guardiões das Cinzas**: 3 chefes (passagem + 2 nas Terras Sombrias), marcados no mapa; voltam 30 min depois de mortos.
- **Magias por classe** (dependem da arma na mão):
  guerreiro (espada, machado) tem **cura**; arqueiro tem **sagrado** (metade do dano do fogo) e **cura leve**
  (metade da cura do guerreiro); mago (cajado) tem **fogo**, o maior dano, gastando só 6 de mana.
- **Equipamento**: arma, escudo, elmo, armadura, calça, botas e capa, tudo visível no personagem.
  Sets de couro, ferro, mago, caçador e das Cinzas (este só cai do chefe).

Valores de balanceamento ficam em `scripts/data.gd`.

## Estrutura

```
scenes/main.tscn        cena inicial
scripts/main.gd         monta o jogo, morte, fogueiras, save
scripts/world.gd        mapa procedural
scripts/player.gd       jogador
scripts/enemy.gd        IA dos inimigos
scripts/hud.gd          toque, botões, barras, mochila
scripts/data.gd         itens, sets, inimigos, loot, XP
scripts/visual.gd       desenhos: personagem, itens, monstros
scripts/icon_item.gd    ícone de item na mochila
scripts/building.gd     casas e cercas
scripts/npc.gd          moradores das vilas
scripts/bot.gd          caça automática
tests/teste_jogo.gd     teste automático (roda no GitHub Actions)
tests/captura.gd        tira prints do jogo
tests/vitrine.gd        prints de todos os sprites
```

## Rodar no PC

Abra a pasta no Godot 4.7 e aperte F5. Teste automático:

```
godot --headless -s res://tests/teste_jogo.gd
```
