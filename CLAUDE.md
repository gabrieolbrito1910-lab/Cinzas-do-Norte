# Cinzas do Norte — notas para o Claude

- Jogo Android em Godot 4.7.2, GDScript, renderizador GL Compatibility. Single-player.
- Tudo é desenhado em código (`_draw`), sem sprites. Cenas montadas em código a partir de `scenes/main.tscn`.
- Scripts se referenciam por `preload` (sem `class_name`). O autoload `Data` guarda itens, inimigos e a fórmula de XP.
- Textos do jogo e do código em português do Brasil.
- Depois de mudar código, rodar `godot --headless --import` e `godot --headless -s res://tests/teste_jogo.gd`.
  Para ver a tela: `xvfb-run godot --rendering-driver opengl3 -s res://tests/captura.gd -- /tmp/fotos`.
- O APK sai do workflow `.github/workflows/build-apk.yml` e vai para a release `teste`.
  Não troque `android/debug.keystore`: o celular só atualiza por cima se a chave for a mesma.
- O dono decide: morte estilo Tibia antigo (perde XP e itens), combate com joystick + botões e stamina.
