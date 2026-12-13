extends SceneTree
## Toques simulados na luta: botões viram as teclas certas, a alavanca anda, e tocar fora não dá soco.
## godot --headless --fixed-fps 60 --path godot-3d --script res://lateral/teste_toque.gd -- toque [foto.jpg]
func _initialize() -> void:
	seed(2)
	root.add_child(Teste.new())
class Teste extends Node:
	var j: Node
	var falhas := 0
	func esp(n: int) -> void:
		for i in n: await get_tree().physics_frame
	func dedo(p: Vector2, desce: bool, i := 0) -> void:
		var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = desce
		j.toque._input(e)
	func confere(nome: String, ok: bool, extra := "") -> void:
		if not ok: falhas += 1
		print(("PASS " if ok else "FAIL "), nome, " ", extra)
	func _ready() -> void:
		await esp(3)
		Input.emulate_mouse_from_touch = true          # como vem do menu
		j = load("res://lateral/patio3d.tscn").instantiate(); get_tree().root.add_child(j); await esp(30)
		j.parado = true; j.espera = 99.0
		confere("botoes_aparecem", j.toque != null)
		if j.toque == null: print("RESULTADO toque: ", falhas, " falhas"); get_tree().quit(); return
		var zz: float = j.z - j.FUNDO
		j.miguel.position = Vector3(5.0, .05, zz + 5.6); j.cultista.position = Vector3(5.0, .05, zz + 4.4)
		j.origem = j.miguel.position; j._realinhar(true); j._mirar(true); await esp(30)
		var T = j.toque
		var soco := false
		dedo(T._onde(0), true); await esp(3); soco = not j.golpe.is_empty() or not j.chegando.is_empty(); dedo(T._onde(0), false); await esp(60)
		confere("botao_J_da_soco", soco)
		dedo(T._onde(2), true); await esp(8)
		var defendeu: bool = j.estado == j.Estado.DEFESA
		dedo(T._onde(2), false); await esp(30)
		confere("botao_K_defende_enquanto_segura", defendeu and j.estado != j.Estado.DEFESA)
		var antes: Vector3 = j.miguel.position
		var base := Vector2(150, T._area.size.y - 140)
		dedo(base, true, 1)
		var arr := InputEventScreenDrag.new(); arr.index = 1; arr.position = base + Vector2(0, 78); T._input(arr)
		await esp(60)
		var andou: float = j.miguel.position.distance_to(antes)
		var parou_em: Vector3 = j.miguel.position
		dedo(base, false, 1); await esp(40)
		confere("alavanca_anda_e_para", andou > .5 and not Input.is_physical_key_pressed(KEY_S), "andou=%.2f m" % andou)
		var golpes: int = j.acertos.size()
		var clique := InputEventMouseButton.new()
		dedo(Vector2(T._area.size.x * .6, 200), true); await esp(10); dedo(Vector2(T._area.size.x * .6, 200), false)
		confere("tocar_no_vazio_nao_bate", j.golpe.is_empty() and not Input.emulate_mouse_from_touch)
		var a := OS.get_cmdline_user_args()
		if a.size() > 1 and DisplayServer.get_name() != "headless":
			j._mirar(true); dedo(T._onde(0), true); await esp(12); await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.save_jpg(a[1], .92)
		j.queue_free(); await esp(5)
		confere("ao_sair_devolve_o_toque", Input.emulate_mouse_from_touch)
		# o menu e a sala respondem a toque (botão apertado por um dedo)
		for cena in ["res://menu/menu.tscn", "res://lateral/multi/multi.tscn"]:
			get_tree().change_scene_to_file(cena); await esp(30)
			var b: Button = get_tree().current_scene.find_children("*", "Button", true, false)[0 if "menu.tscn" in cena else 1]
			var levou := [false]
			b.pressed.connect(func(): levou[0] = true)
			var p: Vector2 = b.get_global_rect().get_center()
			for desce in [true, false]:
				var e := InputEventScreenTouch.new(); e.index = 0; e.position = get_viewport().get_screen_transform() * p; e.pressed = desce
				Input.parse_input_event(e); await esp(4)
			await esp(20)
			confere("toque_aperta_botao_de_" + cena.get_file(), levou[0])
		print("RESULTADO toque: ", falhas, " falhas")
		get_tree().quit()
