extends SceneTree
## Prints da tela travada (bolso): botão TRAVAR no HUD e a tela preta.
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_trava.gd -- /tmp/fotos

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	for i in 3:
		await process_frame
	var args := OS.get_cmdline_user_args()
	root.get_texture().get_image().save_png((args[0] if args.size() > 0 else "/tmp") + "/" + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for i in 60:
		await process_frame
	await _foto("trava_1_botao")
	main.bot.ligar()
	main.hud.tela_travada.travar()
	for i in 30:
		await physics_frame
	var ev := InputEventScreenTouch.new()
	ev.pressed = true
	ev.position = Vector2(300, 200)
	main.hud.tela_travada._input(ev)
	await _foto("trava_2_tela")
	quit()
