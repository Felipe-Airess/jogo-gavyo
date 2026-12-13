extends SceneTree
## Luta dentro do capítulo 1: ser pego abre a luta; vencendo, a história continua; perdendo, cena de morte.
## godot --headless --fixed-fps 60 --path godot-3d --script res://lateral/teste_historia.gd [-- prefixo_das_fotos]
func _initialize() -> void:
	seed(9)
	root.add_child(Teste.new())
class Teste extends Node:
	var g: Node
	var foto := ""; var falhas := 0
	func esp(n: int) -> void:
		for i in n: await get_tree().physics_frame
	func tira(nome: String) -> void:
		if foto == "" or DisplayServer.get_name() == "headless": return
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.save_jpg("%s_%s.jpg" % [foto, nome], .9)
	func confere(nome: String, cond: bool, extra := "") -> void:
		if not cond: falhas += 1
		print(("PASS " if cond else "FAIL "), nome, " ", extra)
	## Um lugar livre a cerca de 1 m do Miguel (sem parede no meio).
	func ao_lado(p: Vector3) -> Vector3:
		for i in 16:
			var para := Basis(Vector3.UP, i * TAU / 16.0) * Vector3(0.58, 0, 0)
			var r: Dictionary = g.player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, .9, 0), p + Vector3(0, .9, 0) + para * 2.0, 1))
			if r.is_empty(): return p + para
		return p + Vector3(.58, 0, 0)
	func abre(onde: Vector3) -> CharacterBody3D:
		if g: g.queue_free(); await esp(5); Engine.time_scale = 1.0
		g = load("res://capitulo1/main.tscn").instantiate(); get_tree().root.add_child(g)
		g.qa_mode = true; g.begin(); g.end_intro(); await esp(30)
		var e: CharacterBody3D = g.enemies[0]
		for outro in g.enemies:
			if outro != e: outro.position.y = -60; outro.dead = true
		if onde != Vector3.ZERO: g.player.position = onde
		e.position = ao_lado(g.player.position)
		g.luta_forcada = true; g.phase = "investigate"
		g.set_physics_process(false)          # o teste decide quando ele é pego
		e.face(g.player.position); await esp(3)
		var pegou: bool = g._grab_player(e)
		if not pegou: print("NAO PEGOU dist=", g.player.position.distance_to(e.position), " fase=", g.phase, " visivel=", g.visible_between(e.bone_point("Chest"), g.player.bone_point("Chest")), " estado=", e.state, " escondido=", g.player.hidden)
		await esp(40)
		return e
	func _ready() -> void:
		var a := OS.get_cmdline_user_args(); foto = a[0] if a.size() > 0 else ""
		await esp(3)
		# ---- vitória, na salinha onde ele acorda
		var e := await abre(Vector3.ZERO)
		var f: Node = g.luta
		confere("ser_pego_abre_a_luta", f != null and f.pronto, "")
		if f == null: print("RESULTADO historia: ", falhas, " falhas"); get_tree().quit(); return
		var onde: Vector3 = g.player.position
		confere("comeca_onde_foi_pego", g.player.position.distance_to(e.position) < 2.5 and absf(g.player.position.y - onde.y) < .3, "dist=%.2f" % g.player.position.distance_to(e.position))
		await tira("1_inicio")
		f.parado = true; f.espera = 99.0
		for i in 8: f.socar("rapido" if i % 3 else "forte"); await esp(35)
		confere("golpes_pegam_na_historia", f.acertos.size() >= 3, "acertos=%d" % f.acertos.size())
		await tira("2_lutando")
		var cam: Camera3D = g.low_camera
		var visto := 0
		for q in [g.player, e]:
			var cab: Vector3 = q.bone_point("Head")
			var rr: Dictionary = g.player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cab))
			# algo colado na própria cabeça (ele encostado numa estante) não esconde
			if (rr.is_empty() or rr.position.distance_to(cab) < .2) and not cam.is_position_behind(cab): visto += 1
		confere("camera_ve_os_dois", visto == 2, "cabecas_visiveis=%d camera_a=%.1f m" % [visto, cam.global_position.distance_to(g.player.bone_point("Head"))])
		var fora_da_sala: float = g.player.position.distance_to(onde)
		confere("nao_atravessa_parede", fora_da_sala < 4.0, "andou=%.2f m" % fora_da_sala)
		f._na_linha(func(): f._nocautear()); await esp(150)
		await tira("3_nocaute")
		await esp(150)
		confere("vitoria_devolve_a_historia", g.luta == null and g.is_physics_processing() and e.dead and not g.player.dead, "vida=%d" % int(g.player.health))
		g.set_physics_process(true); await esp(60)
		confere("historia_segue_andando", g.luta == null and not g.player.dead and g.hud.visible, "")
		await tira("4_de_volta")
		# ---- derrota, parado e apanhando
		e = await abre(Vector3.ZERO)
		f = g.luta
		var golpes := 0; var vida_ant: float = g.player.health; var quadros := 0
		while g.luta != null and quadros < 2400:
			await esp(1); quadros += 1
			if g.luta != null and g.player.health < vida_ant: golpes += 1
			vida_ant = g.player.health
		await esp(30)
		confere("derrota_leva_a_cena_de_morte", g.player.dead and g.luta == null, "golpes_ate_morrer=%d em %.1f s" % [golpes, quadros / 60.0])
		await tira("5_derrota")
		await esp(120)
		await tira("6_cena_de_morte")
		print("RESULTADO historia: ", falhas, " falhas")
		get_tree().quit()
