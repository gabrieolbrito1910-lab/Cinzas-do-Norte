extends Control
## Tela travada (dono, 12/12): para deixar o bot caçando com o celular no bolso.
## Tela toda preta (em tela AMOLED é quase a tela apagada), o mapa e os monstros param de ser desenhados
## e o jogo cai para poucos quadros por segundo, mas a caça continua normal (a física segue a 60 por segundo).
## Destrava com 4 toques seguidos ou arrastando o cadeado até o fim da barra.

const TOQUES_DESTRAVAR := 4
const JANELA_TOQUES := 1.6     # os 4 toques têm de caber nesse tempo (segundos)
const FPS_TRAVADA := 15

var main: Node
var toques: Array = []         # horários dos últimos toques
var arrastando := -1           # dedo que segura o cadeado
var puxado := 0.0              # 0..1 do caminho do cadeado
var xp_inicio := 0
var nivel_inicio := 0
var inicio := 0.0
var fps_antes := 0
var t_redesenho := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func travar() -> void:
	if visible:
		return
	visible = true
	toques.clear()
	arrastando = -1
	puxado = 0.0
	xp_inicio = main.player.xp
	nivel_inicio = main.player.nivel
	inicio = Time.get_unix_time_from_system()
	main.player.entrada = Vector2.ZERO
	main.hud.dedo_joystick = -1
	main.hud.toques.clear()
	# economia: não desenha o mundo e roda a poucos quadros (a física continua igual)
	main.world.visible = false
	main.entidades.visible = false
	fps_antes = Engine.max_fps
	Engine.max_fps = FPS_TRAVADA
	queue_redraw()


func destravar() -> void:
	if not visible:
		return
	visible = false
	main.world.visible = true
	main.entidades.visible = true
	Engine.max_fps = fps_antes
	main.camera_reset()
	main.hud.mensagem("Tela destravada.", Color(0.7, 0.9, 1))


func _process(delta: float) -> void:
	if not visible:
		return
	t_redesenho -= delta
	var agora := Time.get_ticks_msec() / 1000.0
	if not toques.is_empty() and agora - float(toques[-1]) > JANELA_TOQUES:
		toques.clear()   # parou de tocar: volta a dica inicial
		t_redesenho = 0.0
	if t_redesenho <= 0.0:
		t_redesenho = 1.0
		queue_redraw()


func _rect_barra() -> Rect2:
	var largura := minf(520.0, size.x - 80.0)
	return Rect2(Vector2((size.x - largura) / 2.0, size.y - 120.0), Vector2(largura, 64))


func _centro_cadeado() -> Vector2:
	var r := _rect_barra()
	return Vector2(r.position.x + 32.0 + puxado * (r.size.x - 64.0), r.get_center().y)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.distance_to(_centro_cadeado()) < 50.0:
				arrastando = event.index
				return
			var agora := Time.get_ticks_msec() / 1000.0
			toques.append(agora)
			while not toques.is_empty() and agora - float(toques[0]) > JANELA_TOQUES:
				toques.pop_front()
			if toques.size() >= TOQUES_DESTRAVAR:
				destravar()
				return
			queue_redraw()
		elif event.index == arrastando:
			arrastando = -1
			if puxado >= 0.95:
				destravar()
			else:
				puxado = 0.0
				queue_redraw()
	elif event is InputEventScreenDrag and event.index == arrastando:
		var r := _rect_barra()
		puxado = clampf((event.position.x - r.position.x - 32.0) / (r.size.x - 64.0), 0.0, 1.0)
		if puxado >= 0.98:
			arrastando = -1
			destravar()
			return
		queue_redraw()


static func _tempo(s: float) -> String:
	var total := int(s)
	var h := total / 3600
	var m := (total % 3600) / 60
	if h == 0:
		return "%d min" % m
	return "%d h %02d min" % [h, m]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var fonte := get_theme_default_font()
	var cinza := Color(0.38, 0.38, 0.42)
	var p: Node = main.player
	var bot_txt := "bot caçando" if main.bot.ativo else "bot DESLIGADO"
	var linhas := [
		"Tela travada  ·  %s" % bot_txt,
		"Nível %d  ·  +%s XP  ·  %s" % [p.nivel, _numero(p.xp - xp_inicio), _tempo(Time.get_unix_time_from_system() - inicio)],
		"Vida %d%%" % int(100.0 * p.vida / maxf(1.0, p.vida_max())),
	]
	var y := size.y * 0.36
	for i in linhas.size():
		var cor := cinza if not (i == 0 and not main.bot.ativo) else Color(0.6, 0.3, 0.25)
		draw_string(fonte, Vector2(0, y), linhas[i], HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, cor)
		y += 34.0
	# barra do cadeado
	var r := _rect_barra()
	draw_rect(r, Color(0.08, 0.08, 0.09))
	draw_rect(r, Color(0.18, 0.18, 0.2), false, 2.0)
	draw_string(fonte, Vector2(r.position.x, r.get_center().y + 7), "arraste para destravar  ›", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color(0.3, 0.3, 0.33))
	var c := _centro_cadeado()
	draw_circle(c, 26.0, Color(0.22, 0.22, 0.25))
	# cadeado
	draw_rect(Rect2(c + Vector2(-10, -3), Vector2(20, 15)), Color(0.55, 0.55, 0.6))
	draw_arc(c + Vector2(0, -4), 7.0, PI, TAU, 12, Color(0.55, 0.55, 0.6), 3.0)
	var falta := TOQUES_DESTRAVAR - toques.size()
	var dica := "ou toque %d vezes seguidas" % TOQUES_DESTRAVAR if toques.is_empty() else "mais %d toque%s" % [falta, "" if falta == 1 else "s"]
	draw_string(fonte, Vector2(0, r.end.y + 34), dica, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.3, 0.3, 0.33))


static func _numero(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out
