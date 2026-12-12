extends SceneTree
## Compara as vocações num nível com o melhor set: vida, defesa, quanto do dano entra, regeneração,
## e quanto um golpe/magia do boss tira de vida (em % da vida máxima).
## godot --headless -s res://tests/status_voc.gd -- nivel boss set(dourado|laranja)

var main: Node


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	main = load("res://scenes/main.tscn").instantiate()
	main.pedir_vocacao = false
	root.add_child(main)
	_rodar.call_deferred()


func _rodar() -> void:
	for i in 10:
		await process_frame
	var D = root.get_node("Data")
	var args := OS.get_cmdline_user_args()
	var nivel := int(args[0]) if args.size() > 0 else 500
	var boss: String = args[1] if args.size() > 1 else "dragao_dourado"
	var set_: String = args[2] if args.size() > 2 else "dourado"
	var p = main.player
	p.nivel = nivel
	p.xp = D.xp_para_nivel(nivel)
	var ids := []
	if set_ == "dourado":
		for v in ["guerreiro", "arqueiro", "mago"]:
			ids.append_array(D.pecas_ouro(v))
	else:
		ids = ["martelo_solar", "escudo_solar", "elmo_solar", "armadura_solar", "calca_solar", "botas_solares", "capa_solar", "arco_fenix", "elmo_fenix", "armadura_fenix", "calca_fenix", "botas_fenix", "capa_fenix",
			"cajado_astral", "chapeu_astral", "manto_astral", "calca_astral", "botas_astrais", "capa_astral"]
	if args.size() > 3:
		ids.append_array(args[3].split(","))
	var b: Dictionary = D.INIMIGOS[boss]
	for voc in ["guerreiro", "arqueiro", "mago", "curandeiro"]:
		p.mochila = {}
		for id in ids:
			p.adicionar_item(id)
		p.trocar_vocacao(voc, "single")
		for sk in p.skills.keys():
			p.skills[sk] = int(nivel * 0.55) + 20
		var f: float = p.fator_dano()
		var golpe: float = float(b["dano"]) * f
		var magia := 0.0
		for m in b.get("magias", []):
			magia = maxf(magia, float(b["dano"]) * float(m["dano"]) * f)
		var regen: float = p._soma("regen") + float(p.voc()["regen_nivel"]) * nivel
		print("%-10s vida %6d  defesa %4d  entra %4.1f%%  golpe %5d (%4.1f%%)  magia %5d (%4.1f%%)  regen %5.1f/s  dano %d  esquiva %.0f%%" % [
			voc, p.vida_max(), p.defesa(), f * 100.0, golpe, golpe / p.vida_max() * 100.0, magia, magia / p.vida_max() * 100.0, regen, p.rolar_dano_medio(), p.chance_esquiva() * 100.0])
		print("           equip: ", p.equip.values())
	quit()
