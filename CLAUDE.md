# Cinzas do Norte — notas para o Claude

- Jogo Android em Godot 4.7.2, GDScript, renderizador GL Compatibility. Single-player.
- Tudo é desenhado em código (`_draw`), sem imagens. Os "sprites" ficam em `scripts/visual.gd`
  (personagem com equipamento, ícones de itens, monstros). Personagem e monstros são desenhados virados para +X.
- Itens, sets e loot ficam em `scripts/data.gd`. Equipamento tem 7 slots (`Data.SLOTS`); arco e cajado usam duas mãos.
- Cenas montadas em código a partir de `scenes/main.tscn`.
- Scripts se referenciam por `preload` (sem `class_name`). O autoload `Data` guarda itens, inimigos e a fórmula de XP.
- Textos do jogo e do código em português do Brasil.
- Depois de mudar código, rodar `godot --headless --import` e `godot --headless -s res://tests/teste_jogo.gd`.
  Para ver a tela: `xvfb-run godot --rendering-driver opengl3 -s res://tests/captura.gd -- /tmp/fotos`.
  Desempenho: `xvfb-run godot --rendering-driver opengl3 -s res://tests/desempenho.gd` (ms por quadro, draw calls).
  Monstros longe dormem e só se desenham perto da tela; o chão é uma textura; árvores/rochas em pedaços de 750px.
  Não volte a desenhar o mapa inteiro num _draw só nem a chamar queue_redraw() em coisas fora da tela.
  Para ver todos os sprites: o mesmo com `res://tests/vitrine.gd` (gera vitrine_itens/sets/monstros.png).
- O APK sai do workflow `.github/workflows/build-apk.yml` e vai para a release `teste`.
  Não troque `android/debug.keystore`: o celular só atualiza por cima se a chave for a mesma.
- O dono decide: morte estilo Tibia antigo (perde XP e itens), combate com joystick + botões e stamina.
