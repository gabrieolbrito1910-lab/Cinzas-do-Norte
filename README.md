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
| MOCHILA | I / Tab | Itens e equipamento (pausa o jogo) |

## Regras do protótipo

- **Mundo**: 6000×9000. Sul verde e seguro, norte cinza com o Guardião das Cinzas guardando a passagem.
  Depois dele ficam as **Terras Sombrias**: chão escuro, árvores mortas, tela escurecendo e monstros fortes
  (lobo das sombras, cavaleiro negro, necromante que ataca de longe, golem de cinzas).
- **Minimapa**: canto superior direito, revela só onde você já andou. Toque nele para ver o mapa inteiro.
- **Câmera**: inclinada (visão 3/4) ou de cima; troca no botão dentro da mochila.
- **Inimigos**: lobo, esqueleto, espectro, troll e o Guardião das Cinzas. Todo golpe tem aviso vermelho: role para escapar.
- **Fogueiras**: recuperam tudo, salvam o jogo, viram o ponto de renascer e fazem os inimigos voltarem.
- **Sobrevivência**: fome e sede caem com o tempo; em zero, você perde vida. Frutas, carne e lagos.
- **Morte**: perde 10% da XP (pode cair de nível), a mochila inteira e 10% de chance de perder cada item equipado.
- **XP**: fórmula do Tibia (nível 2 = 100, nível 5 = 800).
- **Armas**: espada (golpe em arco), machado (mais lento, mais forte, arco maior), arco (flechas de longe, duas mãos),
  cajado (orbe que gasta um pouco de mana e aumenta o dano do FOGO, duas mãos).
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
tests/teste_jogo.gd     teste automático (roda no GitHub Actions)
tests/captura.gd        tira prints do jogo
tests/vitrine.gd        prints de todos os sprites
```

## Rodar no PC

Abra a pasta no Godot 4.7 e aperte F5. Teste automático:

```
godot --headless -s res://tests/teste_jogo.gd
```
