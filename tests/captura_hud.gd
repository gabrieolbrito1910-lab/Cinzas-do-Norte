extends SceneTree
## Prints do HUD (loot à esquerda, nível/XP/tasks maiores, ícones do alto e painel do TELEPORT):
## xvfb-run godot --rendering-driver opengl3 -s res://tests/captura_hud.gd -- /tmp/fotos

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _foto(nome: String) -> void:
	await process_frame
	await process_frame
	var args := OS.get_cmdline_user_args()
	var pasta := args[0] if args.size() > 0 else "/tmp"
	root.get_texture().get_image().save_png(pasta + "/" + nome + ".png")
	print("foto ", nome)


func _rodar() -> void:
	for i in 20:
		await process_frame
	var p = main.player
	p.nivel = 80
	var dados: Node = root.get_node("Data")
	p.xp = dados.xp_para_nivel(80) + (dados.xp_para_nivel(81) - dados.xp_para_nivel(80)) * 2 / 5
	main.premium = true
	for tipo in ["lobo", "esqueleto", "urso"]:
		if dados.INIMIGOS.has(tipo):
			main.task_de(tipo)["feitos"] = 37
			main.tasks_recentes.append(tipo)
	main.hud.loot({"carne": 2, "osso": 1, "moedas": 48})
	main.hud.loot({"elmo_ferro": 1, "moedas": 120, "pocao_mana": 2})
	main.hud.loot({"frutas": 3})
	main.hud.mensagem("Caça automática ligada: círculo de 120 m aqui.", Color(0.6, 1, 0.6))
	for i in 10:
		await process_frame
	await _foto("hud_loot")
	main.hud.abrir_teleporte()
	await _foto("hud_teleport")
	main.hud.fechar_painel_npc()
	main.hud.abrir_bot()
	await _foto("hud_bot_comer")
	quit()
