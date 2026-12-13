# Cinzas do Norte — notas para o Claude

- Jogo Android em Godot 4.7.2, GDScript, renderizador GL Compatibility. Single-player.
- Tudo é desenhado em código (`_draw`), sem imagens. Os "sprites" ficam em `scripts/visual.gd`
  (personagem com equipamento, ícones de itens, monstros). Personagem e monstros são desenhados virados para +X.
- Itens, sets e loot ficam em `scripts/data.gd`. Equipamento tem 7 slots (`Data.SLOTS`); arco e cajado usam duas mãos.
- Cenas montadas em código a partir de `scenes/main.tscn`.
- Mapa 10800x9000: original em x 0–6000, y 3000–9000; Terras Sombrias x 0–6000, y 0–3000;
  leste (bosque/costa/mar) x 6000–10800, y 3000–9000; montanhas bloqueadas no canto nordeste.
  Ilha Esquecida além do mar: andar 0 = `world.ILHA`, andar de cima = `world.ANDAR_CIMA` (lado a lado no mapa,
  ligados por `world.ESCADAS`). Só se chega de barco (`main.viajar_para("ilha"/"ilha3"/"porto")`). Mapa total 106400x83000 (o Brasil aumentou; continente e ilhas continuam em y < `ALTURA_ANTIGA` 9000).
  Ilha Gélida (ilha 3) = `world.ILHA3` (x 17400–22400), partes por `world.parte_ilha3()` (sul/geleira/cristal/trono), spawns em `main._gerar_spawns_ilha3()`.
  Polígonos pequenos longe da origem (x > 14000) perdem precisão: `_disco` desenha em volta do zero com draw_set_transform.
  Chão: textura com `world.SUB` (2) pixels por célula, filtro linear; o mapa do HUD usa `origem * w.SUB`. Brilho da água em `scripts/brilho_agua.gd`.
  Mapa aberto interativo no hud (`_mapa_inteiro`, `_input_mapa`, `_marcas_mapa`, `_icone_mapa`, `destino_mapa`).
  `Visual.economico` pula contornos quando há mais de 14 monstros na tela (hordas).
  As sementes do mapa antigo usam LARGURA_ANTIGA (6000): não troque, senão árvores e monstros mudam de lugar.
  Save versão 5 (posição, construções, tarefas, skills); saves < 3 têm o renascer movido 3000 px para baixo.
  Novas fogueiras vão sempre no FIM de `pontos_fogueira` (o save guarda as acesas pela posição na lista).
- Brasil (`world.BR_*`): estado por estado, polígonos em longitude/latitude (`CONTORNO_BRASIL`, `ESTADOS`), `world.geo(lon, lat)`,
  2100 px por grau (era 1400 até 10/12 noite; saves antigos: `br_px_grau` no save e `world.converter_escala_br`). Novo estado = entrada em `ESTADOS` (costa com os mesmos pontos do contorno do Brasil), cores em `_celula_estado`,
  árvores/rochas no `gerar`, spawns em `main._gerar_spawns_<estado>`, nomes em `nome_regiao`, barco/teleporte. `estado_em(pos)`,
  `distancia_borda_estado`. Só os estados entram na textura do chão; o resto do Brasil é o polígono `partes_apagadas()`.
  Borda do estado = CollisionPolygon2D em segmentos. Pernambuco: faixas `world.ZONAS_PE`, uma por monstro (capibaribe uçá, beberibe guaiamum, jacare, manguetown homem-caranguejo,
  fundo = perna/rei), separadas por uma faixa sem monstros ("trilha"/"Mangue Aberto", 0,3 grau, SEM árvores a mais: o dono não quer parede de árvore); `parte_pe`, `folga_parte_pe`; spawns `main.HORDAS_PE`/`FORTES_PE`
  a `FOLGA_PE` da divisa (monstros de partes vizinhas a >1000 px). Acampamento `world.RECIFE`, `CAIS_PE`. Fogueiras de PE nas trilhas.
  Coordenadas grandes: desenhe com draw_set_transform e pontos locais (árvore "mangue", terra apagada).
- Bahia (`ba`, 11/12): divisa com PE usa os mesmos pontos (sem parede: `world.bordas_externas(id)`, borda = SegmentShape2D em volta de BR_ORIGEM).
  Partes = caixas lon/lat em `world.ZONAS_BA` (`parte_ba`, `folga_parte_ba`, `caixa_parte_ba`; `BA_LONGE` = partes de monstros de longe),
  biomas por `bioma_ba` (divisas tremidas), chão em `_celula_bahia`, rio `RIO_SF`/`SOBRADINHO`. Acampamentos `SALVADOR` (barco, `CAIS_BA`),
  `JUAZEIRO`, `BARREIRAS`. Spawns `main.HORDAS_BA`/`FORTES_BA` com grade (`_perto_na_grade`). Árvores mandacaru/seca/cerrado/mata.
  Teto: lurar > 15 mil e ≤ 25 mil, um por um > 35 mil e ≤ 60 mil (estado novo nunca mais fraco que o anterior). Print: `tests/captura_bahia.gd`.
- Minas Gerais (`mg`, 12/12, nível 500): divisa com a BA usa os mesmos 10 pontos (sem parede). Partes em `world.ZONAS_MG` (`parte_mg`,
  `folga_parte_mg`, `caixa_parte_mg`, `MG_LONGE`), biomas `bioma_mg`, chão `_celula_minas`, acampamentos `VILAS_MG` (BH, Montes Claros,
  Uberlândia), `CAIS_MG` (barco+carroça, `PRECO_BARCO_MG`). Spawns `main.HORDAS_MG`/`FORTES_MG`. Teto: lurar > 25 mil e ≤ 45 mil, um por um
  > 60 mil e ≤ 110 mil. Fogueiras 33–39. Print: `tests/captura_minas.gd`.
- Vocações x boss (12/12): `corte_max` em `Data.VOCACOES` (fator_dano nunca abaixo de 1 − corte_max), `TETO_GOLPE_BOSS` (40% da vida por golpe
  de boss: `player.receber_dano(..., de_boss, perfura)`), `perfura` no def do boss (fração mínima que entra). Comparar: `tests/status_voc.gd`.
- Set mítico (raridade 6, carmesim): `Data.PECAS_MITICAS`/`pecas_miticas`, `fragmento_carmesim` (só o boss `demonio_cinzas`),
  `TROCA_FRAGMENTOS` (raridade → [fragmento, quantos]) usado por `main.trocar_fragmentos`; seção `hud._secao_troca_mitica` no ferreiro.
- Bosses (11/12): fora do mapa, `world.ARENAS_BOSS`/`RAIO_ARENA_BOSS`/`ZONA_BOSS` (buraco no retângulo de colisão embaixo do mapa antigo),
  `arena_boss_em`, `portal_boss`, `entrada_boss`. Defs com `"boss": true`, `nivel`, `volta`, `desenho` (visual_chefes.gd), `magias` (boss_magia.gd),
  `peca`; ordem em `Data.BOSSES`. `main.entrar_boss`/`sair_arena_boss`/`boss_disponivel`/`bosses_mortos` (salvo), `volta_boss`.
  Spawns com `"boss": id`. Painel "bosses" no hud (ícone BOSS). Bot luta com o boss da arena (`bot._boss_da_arena`). Guardião/Rei: `fora`, não nascem.
  Medir: `godot --headless --fixed-fps 60 -s res://tests/boss_luta.gd -- boss voc nivel segundos`. Prints: `tests/captura_bosses.gd`.
- Nível da hunt (11/12): `Data.NIVEIS_HUNT`, `main.nivel_hunt` (salvo), `abates_total`, `trocar_nivel_hunt`, `definir_nivel_hunt`; spawns a mais
  com `"extra"` no fim da lista; `enemy.configurar` multiplica vida/dano/XP (def duplicado, `mult_raro`). Medir: `tests/hunt_nivel.gd` (use `--fixed-fps 60`).
- Nível da hunt sobe sozinho (11/12 noite): `main._subir_nivel_hunt(tipo, avisar)` no `_contar_task` e no `_carregar`; o botão nas Tasks é só informação.
- Casa de caça (11/12 noite): construção `casa_caca` (building.gd, 400 madeira, só uma: `main._tirar_casa_caca`), estado em `caca_fora.casa`
  (salvo dentro de `caca_fora`): `instalar_casa`, `na_hunt_da_casa` (mesma `bot.regiao` e a < `RAIO_CASA`), `checar_recorde_casa` (janela de
  10 min, `JANELA_RECORDE_CASA`), `creditar` usa o MAIOR ritmo entre bot e casa (casa até `LIMITE_CASA_HORAS` 24 h, sem treino de skill).
  Sem o bot, `_process` credita buracos > `GAP_CASA` e `ao_carregar` credita o tempo fechado. Painel "casa" no hud (`abrir_painel_casa`). Print: `tests/captura_casa.gd`.
- Compra automática premium: `main.auto_compra` (id -> até quanto, salvo), `repor_auto()` a cada 1 s (só repõe o que foi gasto e ficou < `REPOR_ABAIXO`;
  `vender` limpa `visto_auto`), `comprar_para_fora()` no crédito offline (desconta o que a caça dropa). Linhas no painel do Bot.
- Venda: `Data.pode_vender` (`NAO_VENDE`: fragmento dourado), `MULT_VENDA_RARIDADE` (laranja ×3, dourado ×4) no `Data.preco`.
- Bot guerreiro lurando solta magia andando (`bot._magia_andando`) e não sai lurando se um monstro morre com mais uma (`_morre_com_magia`).
- Tela travada (12/12, bolso): `scripts/tela_travada.gd` (`hud.tela_travada`, último filho do hud). Botão TRAVAR no HUD e linha no painel do Bot.
  Esconde `main.world`/`main.entidades`, `Engine.max_fps` 15 (física segue 60/s); `hud._input` ignora tudo enquanto travada.
  Destrava com 4 toques em 1,6 s ou arrastando o cadeado. Print: `tests/captura_trava.gd`.
- Desempenho 12/12 tarde (7 FPS nas mulas): no celular cada forma (círculo, arco, polígono) é uma chamada de desenho; textos e
  retângulos se juntam. (1) Pedaços do mapa numa textura pronta: `world._process` usa até `MAX_CACHE` SubViewports (reaproveitados)
  para os pedaços perto da tela (`cache_em_uso`, `cache_pronto`, `_desenhar_pedaco_ou_cache`, material PREMULT_ALPHA); mudou o pedaço
  (`_redesenhar_pedaco`) → redesenha a textura. (2) Botões do HUD numa textura (`hud.camada_botoes`/`vp_botoes`/`PintorBotoes`,
  `_estado_botoes`, `_botoes_no_quadro` só redesenha quando a `chave_botoes` muda). Funções de ícone desenham em `hud._ci` (não em self).
  (3) Textos do `_draw` do HUD em fila (`_so`/`_ss`/`_soltar_textos`). Em headless tudo desenha direto. Medido na horda de mula
  (xvfb): 915 → ~400 chamadas, primitivas 24 mil → 9 mil. Medir partes: `ESCONDER=hud|mundo|pedacos|inimigos|jogador|textos|minimapa|soltos`
  e `CONTAR=1` no `tests/desempenho.gd`.
- Loot automático (premium, 12/12): `main.auto_loot` (salvo), `loot_direto()`, `entregar_loot(itens, pos)` (mochila na hora ou saco).
  Linha no painel do Bot. Testes antigos que contam sacos usam `main.auto_loot = false` (o `_carregar` volta para true).
- Cor do número de dano por elemento: `Data.COR_DANO`, `ELEMENTO_DANO`, `elemento_dano(id)`; `enemy.receber_dano(..., elemento)`
  (cor via `main.cor_dano`: o enemy.gd não pode chamar função do Data), `main.dano_area(..., elemento)`, efeito/projétil passam o seu.
  Print: `tests/captura_dano.gd`.
- Single: `Data.MULT_SINGLE` 1,2 (12/12 noite; foi 1,25 → 1,45 → 1,2); `Data.MULT_XP_UM_POR_UM` (1,0, entra no `main.mult_hunt`).
  Hunt um por um cheia: `FORTES_PE/BA/MG` = [parte, monstro, quantos, espaço mínimo] (dono: "mais junto"); o espaço da parte limita
  (Saci 40, Alma 38, Pisadeira 52, garimpeiro 83, curupira 90, caipora 80). `main.tempo_renascer(tipo)` (120 s).
  Regra do dono: Pisadeira é a MELHOR hunt um por um (120 mil XP, dano 400, rajada 3; mais cheia que Saci/Alma). Teste checa.
  Meça SEMPRE com teste longo (≥ 480 s): no começo a hunt está cheia e o XP/h engana. `hunt_nivel.gd` mostra abates por tipo e o tempo sem bicho.
  Bot de longe contra monstro que também atira de longe: vai para perto e usa o alcance da magia (`bot._alcance_magia`), não foge.
  `tests/hunt_nivel.gd -- monstro voc nivel nivel_hunt segundos x lurar bater skill modo ouro` (o 6º argumento não é usado).
- Diagnóstico (12/12 noite): `scripts/diagnostico.gd` (`main.diag`). FPS por segundo, quedas < `FPS_RUIM` com foto (`foto()`),
  FPS por lugar, sessões de hunt (`matou`/`morreu`/`gastou`). Tempo por parte: `diag.medir(parte, us)`; os `_physics_process`/`_process`/`_draw`
  de enemy, bot, player, projectile, hud, world e main viraram um invólucro que chama `_fisica`/`_passo*`/`_desenhar_hud` e mede.
  Salvo em `user://diagnostico.json`; `relatorio(ep, sess, lug)` vai no `notas_dev.url_github()` (etiquetas `nota-dev,diagnostico`, corpo
  codificado ≤ `LIMITE_URL` 7000) e é zerado depois de enviar. Ver no PC: `RELATORIO=1 xvfb-run godot --rendering-driver opengl3 -s res://tests/hunt_nivel.gd -- ...`.
  No começo da sessão, as issues `nota-dev` podem trazer o relatório: leia as quedas (ms/s por parte) antes de mexer em desempenho.
- Bot: `bot._inimigos()` (monstros a até `RAIO_CANDIDATOS` 2200 px, refeito a cada 0,15 s, quando o grupo muda de tamanho ou o jogador anda 300 px)
  e `_spawns_da_area()` (a cada 5 s ou quando a área muda). Não volte a varrer `get_nodes_in_group("inimigos")` nem `main.spawns` a cada passo.
- Crítico em área: `main.dano_area` sorteia uma vez e passa `critico_golpe` para `enemy.receber_dano`.
- Regra de spawn (dono, 10/12): corpo a corpo e de longe nunca no mesmo ambiente. Os de longe a `main.FOLGA_DISTANCIA` (600) da divisa,
  os corpo a corpo a `FOLGA_PERTO` (300). Teste: "corpo a corpo e de longe a mais de 600 px".
- Sets travados: `player.sets_voc` (guerreiro/arqueiro/mago; curandeiro usa o do mago), fora da mochila. O da vocação atual é o `equip`.
  `checar_melhor_item` → `atualizar_sets()` + veste sozinho se for melhor; `_trocar_set_travado` ao mudar de família; salvo como `sets_voc`.
  Modo área pode emprestar peça de vida de outro set (volta ao trocar de vocação). Mochila mostra os 3 (`hud.caixa_sets`). Print: `tests/captura_sets.gd`.
- Ferreiro: desmanchar tudo por cor (`hud.desmanche_cores`, `main.desmanchar_tudo(cores)`/`contar_desmanche`); forjado (com estrela) não entra.
- Bot lurar: `bot.lurar` (limite), `bot.bater` (começa a bater com N; `limite_bater()`), `bot.voltar` (volta a puxar quando sobram N;
  `limite_voltar()`), salvos `bot_lurar`/`bot_bater`/`bot_voltar`, painel do Bot. O dono NÃO quer círculo forçado.
- Bot de longe (arco/cajado): não rola (só cercado, `_saida_do_cerco`). `bot._mover_de_longe`: puxa em linha reta até o limite atirando,
  depois fica parado atirando e se afasta quando chegam perto; curva larga em volta da casa do grupo (longe ~950 px eles desistem);
  anda mais devagar se o grupo ficar para trás; direção suavizada. Mira sempre no perseguidor mais perto. Fôlego volta com 50% (`RECARGA_LONGE`).
  Arco e cajado atiram andando a `player.ANDAR_ATIRANDO` (80%). Medir: `godot -s res://tests/captura_kite.gd -- /tmp mago 10 5 0` (voc, lurar, bater, voltar).
- Monstro travado em árvore/pedra por `enemy.TEMPO_QUEBRAR` sem sair de 40 px quebra o obstáculo (`world.quebrar_obstaculo`, meta "arvore"/"rocha"
  no StaticBody2D) e cai madeira/pedra num saco (`main.monstro_quebrou`). Não volta a crescer na sessão. Casas, cercas, bordas e pilares não quebram.
- Modo defesa do guerreiro: `player.em_defesa`/`_checar_defesa()`, `DANO_DEFESA`. Peça de cada vocação: `Data.familia_item()`;
  `nota_item` multiplica por `FATOR_OUTRA_VOCACAO`. Save guarda `explorado_colunas`. Print: `tests/captura_brasil.gd`.
- Câmera própria em main.gd (`canvas_transform`), sem Camera2D. Visão inclinada = escala Y menor no desenho;
  a física continua plana. Tudo que fica "em pé" (personagem, monstros) desenha com `main.matriz_em_pe()`.
- Pedidos do dono ainda não feitos ficam em `PENDENCIAS.md`; atualize ao terminar cada um.
- Ao fim de cada sessão, registre em `HISTORICO.md` (mais recente no topo): pedido, o que foi feito, commits e decisões.
- Microfone do desenvolvedor: `scripts/notas_dev.gd`. As notas do dono viram issues com a etiqueta `nota-dev`;
  no começo de cada sessão, rode `gh api "repos/gabrieolbrito1910-lab/Cinzas-do-Norte/issues?labels=nota-dev&state=open"` (o `gh issue list` dá 403) e trate as abertas.
- Vilas e estradas em `world.vilas` / `world.ROTAS`; NPCs em npc.gd; casas/cercas em building.gd; bot em bot.gd.
- Loja, tasks, construção e pesca ficam em main.gd (seções); painéis no hud.gd (`_abrir_painel`).
- Vocações: `Data.VOCACOES`/`MAGIAS_VOCACAO`/`MAGIAS`; `player.vocacao` e `player.modo` ("single"/"area");
  dano em área por `main.dano_area()` e efeito `main.efeito()` (efeito.gd). Testes desligam o painel inicial com `main.pedir_vocacao = false`.
  Balanço de lure: `godot --headless -s res://tests/lure.gd -- tanque` (demora ~5 min).
- Tasks automáticas: `main.tasks` (tipo -> {etapa, feitos}), `Data.etapa_task()`/`premio_task()`. Não há mais NPC de tarefas.
- Raridade: `Data.RARIDADE_ITEM` (0 branco … 4 laranja). 12 sets, 3 por cor (guerreiro/arqueiro/mago), atributos = base × 1,5/2,5/3,5/5;
  o item é pintado na cor da raridade. Itens com `guardado: true` não caem nem aparecem na wiki. Continente até azul, Ilha Esquecida verde/azul/roxo; Ilha Gélida roxo/laranja
  (laranja: sets solar, fênix e astral). Monstros de gelo reaproveitam os desenhos com `Visual.gelo`.
  Dourado (raridade 5, acima do laranja): sets Rei Dourado/Falcão Dourado/Sol Eterno (`Data.PECAS_OURO`, `pecas_ouro(vocacao)`),
  estilos "real"/"falcao"/"sol" no visual.gd, aura com o set completo (`player.set_dourado_completo()`, `Visual.aura_dourada`).
  Peças douradas: só o Dragão Dourado (boss 350) e a troca de fragmentos. Antes era o Rei Dourado (fora do mapa desde 11/12): spawn com `"diario": true` em `world.ARENA_REI`, `main.rei_morto_em`/`rei_disponivel()`/`tempo_ate_rei()`
  (volta em `Data.TEMPO_VOLTA_REI`), fragmentos dourados → `main.trocar_fragmentos()` no ferreiro. Ataque de longe dos chefes: `raios_longe` no def (enemy).
  Aviso de item melhor: `player.checar_melhor_item()` → `hud.avisar_melhor_item()`. Modo área: `player._vestir_pecas_de_vida()`.
  Premium: `main.premium` (padrão ligado), teleporte em `main.teleporte_premium(destino)` (lista `main.DESTINOS_TELEPORTE`, painel "teleporte" no hud). `tempo_jogo` soma o tempo real fechado (campo `relogio` do save).
- Single: `Data.MULT_SINGLE` (+20% desde 12/12 noite). Auto mana: `player._auto_pocao_mana()` (`player.auto_mana`).
  Bênção: `player.bencao`, `main.comprar_bencao()`, preço `Data.preco_bencao()`; `jogador_morreu()` não tira nada se abençoado.
  Vender tudo: `main.itens_para_vender()` segue `main.venda_regras` (por raridade: tudo/repetidos/guardar). Botões no alto da mochila.
- Forja: `Data.ITENS` é var = `ITENS_BASE` + versões forjadas "id#n" (criadas em `Data._init`; `base_item`, `estrelas`,
  `proxima_forja`, `custo_forja`, `valor_desmanche`). Visual usa `ITENS_BASE` (o forjado desenha como o base). NPC ferreiro,
  `main.forjar()`/`main.desmanchar()`, painel "forja" no hud. Itens de tipo "forja" (minério, moeda de forja) não entram no vender tudo.
- Bênção grátis até `Data.BENCAO_GRATIS_ATE` (80): `renascer()` e `_carregar()` religam.
- Hordas: `scripts/cache_monstros.gd` desenha cada tipo numa textura (SubViewport) e o inimigo usa no modo econômico; em headless fica desligado.
  Monstros contornam obstáculos (`enemy._escolher_contorno`); jogador escorrega ao bater de frente (`player._destravar`).
  Monstros não colidem entre si (mask 1|2); `enemy._espalhar` afasta os encostados com uma grade estática de 64 px.
- Bot: círculo `bot.raio_area` (OPCOES_AREA, salvo `bot_area`), `bot.mesmo_bioma` (salvo `bot_bioma`, compara `world.nome_regiao`),
  `bot.na_area(pos)`; destravar em `bot._andar()` (vezes_preso, contorno, `ignorados`); ronda em `bot._patrulha()`.
- HUD: ícones do alto habilidades/bot/bencao/wiki → painéis "habilidades" e "bot" (`_painel_habilidades`, `_painel_bot`);
  a mochila ficou só com equipamento, itens, vender e construir. Nível/XP/moedas ficam embaixo das barras.
  Loja compra em quantidade (`hud.qtd_compra`, `main.comprar(id, qtd)`, `main.comprados`).
- Treinador (NPC `treinador` em todas as vilas/acampamentos): `main.treinar_com_moedas(skills, moedas)` divide as moedas entre as skills marcadas,
  `custo_nivel_skill`, `Data.PRECO_TENTATIVA` (20/tentativa; magia ÷4), painel `hud._painel_treino` (pacotes `Data.PACOTES_TREINO`).
- Quantidade: `hud._seletor_qtd()` (1·5·10·25·50·100·Máx, `qtd_compra`, `qtd_toque()`); `main.vender/desmanchar(id, qtd)`, `trocar_fragmentos(id, qtd)`, `forjar_varias`.
- Wiki com Ir: páginas "hunts" e "lugares"; `main.ir_para(pos, nome)` (premium teleporta, sem premium marca `destino_mapa`), `ir_para_caca(tipo, bot)`,
  `ir_para_npc(tipo)`, `lugar_perto` (ponto livre na mesma região, `ponto_andavel`), `spawn_mais_perto`.
- Crítico/roubo/esquiva (`Data.ATRIBUTOS_ESPECIAIS`: critico, roubo_vida, roubo_mana, roubo_folego, esquiva) só no set dourado; aplicados em
  `enemy.receber_dano` (todo dano em monstro é do jogador) → `player.ao_acertar`, e esquiva em `player.receber_dano`. Não multiplicam na forja.
- Monstros longe dormem com a física desligada (`enemy.dormindo`); `main._acordar_inimigos()` acorda a cada 0,1 s e no `camera_reset`.
- Magias por elemento (11/12): desenho em `scripts/magia_fx.gd` (`projetil`, `efeito`, OPCOES, DURACAO, IMPACTO), opção escolhida em
  `Data.ESTILO_MAGIA`, elemento do cajado em `Data.ELEMENTO_ARMA`. `main.efeito(pos, raio, cor, tipo, variante, dir, dano, alvo_unico)`:
  com dano > 0 o efeito dá o dano no instante do impacto. Projétil do jogador com `elemento` desenha pelo magia_fx. Curandeiro: magias "terra"/"terremoto".
  Vitrine: `xvfb-run godot --rendering-driver opengl3 -s res://tests/vitrine_magias.gd -- /tmp/magias [grupo]` (quadros → gif com ffmpeg).
- Sinais na tela: `main.texto_flutuante(texto, pos, cor, tipo)` com tipo critico/roubo_vida/roubo_mana/folego/esquiva/ouro (float_text.gd).
- Lurar do guerreiro no ritmo do grupo: `bot._ritmo_do_grupo` (RITMO_LIVRE 200, RITMO_ESPERA 285). Velocidade dos monstros corpo a corpo
  cresce com o XP: `enemy.vel_de(def)` (static, no enemy.gd: o teste preloada enemy.gd antes do autoload, então não chame função de Data ali
  na configuração). Comuns de longe soltam `enemy.rajada()` (um a menos que a tabela); pancada dos comuns pela metade. Medir: `tests/lure_guerreiro.gd -- carranca 20 60`.
- Números flutuantes: um nó só (`float_text.gd`, `main.textos_flutuantes`), máximo 40. Medir onda: `desempenho.gd -- onda jacare_papo 20 guerreiro`.
- Caça minimizada: `scripts/caca_fora.gd` (`main.caca_fora`; ritmo por lugar em `recordes`, `_estimar()` sem medição, tempo "em câmera lenta" em `perdido`, sem poção segue a 50%, tela acesa com o bot) mede o ritmo do bot (ganchos em `inimigo_morreu`, loot_bag, `usar_item`,
  `_auto_pocao_mana`, `treinar`) e credita o tempo sem quadros (`_process` acha o buraco no relógio; `ao_carregar` no load). Painel "fora" no hud.
- Bot lurando: `bot.lurar` (salvo como `bot_lurar`), `bot.juntando`, `bot.tamanho_grupo()`; botão "Lurar" na mochila. Print: `tests/captura_lure.gd`.
- Bot: `player.alvo_preferido` (mira) e `_mirar(dist, vel_projetil)` mira à frente. Guerreiro no bot não rola (os de longe só cercados); arma da melhor skill em `player.usar_arma_da_melhor_skill()`.
- Botões do HUD têm ícone em `hud._icone_botao()`.
- Loot pego vai para `hud.loot()` (lista à esquerda), não para `hud.mensagem()`. Comer sozinho: `player._auto_comer()` (`auto_comer`, salvo). Print do HUD: `tests/captura_hud.gd`.
- Medir um ponto parado: `xvfb-run godot --rendering-driver opengl3 -s res://tests/desempenho.gd -- ponto X Y`.
- Skills: `Data.SKILLS`, `player.treinar()`. Guardiões: `world.arenas_chefe`, `main.chefes_mortos` (volta em 30 min).
- Monstros humanoides (cavaleiro, necromante, bruxa) usam `Visual.personagem` com o `equip` definido em data.gd.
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
