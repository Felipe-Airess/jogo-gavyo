extends SceneTree
## Uma ponta do teste de rede. Rode duas vezes ao mesmo tempo:
##   -- host miguel [foto.jpg]        -- entrar felipe [foto.jpg]
func _initialize() -> void:
	seed(4)
	var t := Teste.new(); root.add_child(t)
class Teste extends Node:
	var m: Node
	var q := 0
	var lado := ""; var foto := ""
	func _ready() -> void:
		var a := OS.get_cmdline_user_args()
		lado = a[0]; foto = a[2] if a.size() > 2 else ""
		m = load("res://lateral/multi/multi.tscn").instantiate()
		get_tree().root.add_child.call_deferred(m)
		await get_tree().process_frame
		await get_tree().process_frame
		m.meu = a[1]
		if lado == "host": m.criar_sala()
		else:
			await get_tree().create_timer(1.0).timeout
			m.entrar("127.0.0.1")
	func _physics_process(_d: float) -> void:
		if not m or not m.jogo or not m.parceiro: return
		q += 1
		var j: Node = m.jogo
		if q == 60: j.socar("rapido")
		if q == 110: j.socar("rapido")
		if q == 150: j.socar("forte")
		if q == 200 and lado == "host": j.miguel.health = 55.0
		if q == 230: j.socar("rapido")
		if q == 330 and foto != "" and DisplayServer.get_name() != "headless":
			var img2: Image = get_viewport().get_texture().get_image(); img2.convert(Image.FORMAT_RGB8); img2.save_jpg(foto.replace(".jpg", "_luta.jpg"), .9)
		if q == 45 and foto != "" and DisplayServer.get_name() != "headless":
			var img: Image = get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.save_jpg(foto, .9)
		if q == 360:
			var p: Vector3 = m.parceiro.model.global_position
			var c: Vector3 = m.cultista_dele.model.global_position
			var tapando := 0
			for fz in [m.parceiro, m.cultista_dele]:
				if fz.model.visible and m._tapa(fz): tapando += 1
			print("REDE_VISAO %s: parceiro_visivel=%s cultista_dele_visivel=%s tapando=%d" % [lado, m.parceiro.model.visible, m.cultista_dele.model.visible, tapando])
			var vida_certa: bool = lado == "host" or absf(m.vida_dele - 55.0) < 1.0
			var efeitos_ok: bool = m.sons_recebidos > 0 and m.sangue_recebido > 0 and m.sangue_recebido < 60
			print("REDE_EFEITOS %s: sons=%d sangue=%d vida_do_parceiro=%.0f acertos_meus=%d -> %s" % [lado, m.sons_recebidos, m.sangue_recebido, m.vida_dele, j.acertos.size(), "OK" if efeitos_ok and vida_certa else "FALHOU"])
			var ok: bool = m.recebidos > 100 and p.distance_to(j.miguel.position) > 1.0 and c.distance_to(p) < 4.0
			print("REDE_TESTE %s: eu=%s parceiro=%s pacotes=%d parceiro_em=%s meu=%s -> %s" % [lado, m.meu, m.parceiro.id, m.recebidos, str(p.snapped(Vector3(.1, .1, .1))), str(j.miguel.position.snapped(Vector3(.1, .1, .1))), "OK" if ok else "FALHOU"])
		if q == 420: get_tree().quit()
