extends SceneTree
## Nocauteia o cultista encostado no muro (de várias posições) e conta juntas que passaram para dentro dele.
## godot --headless --fixed-fps 60 --path godot-3d --script res://lateral/teste_corpo.gd [-- saida_fotos]
const CASOS := [["costas no muro",0.35,1.5,0.0],["bem colado, costas",0.15,1.3,0.0],["de lado, encostado",0.25,0.25,1.2],["de lado, colado",0.12,0.12,1.2],["de quina",0.3,1.2,0.9],["longe do muro",2.5,3.7,0.0]]
func _initialize() -> void:
	seed(5)
	var t := Teste.new(); root.add_child(t)
class Teste extends Node:
	var j: Node
	var saida := ""; var falhas := 0
	func esp(n: int) -> void:
		for i in n: await get_tree().physics_frame
	func _ready() -> void:
		var a := OS.get_cmdline_user_args()
		saida = a[0] if a.size() > 0 else ""
		await esp(3)
		for caso in CASOS:
			if j: j.queue_free(); await esp(3); Engine.time_scale = 1.0
			j = load("res://lateral/patio3d.tscn").instantiate(); get_tree().root.add_child(j); await esp(20)
			var face: float = j.z - j.FUNDO - .02
			j.miguel.position = Vector3(5.0 - caso[3], 0.05, face + caso[2]); j.cultista.position = Vector3(5.0, 0.05, face + caso[1])
			j.origem = j.miguel.position; j._realinhar(true); j._mirar(true); j.parado = true; j.espera = 99.0
			await esp(30)
			var de_onde: Vector3 = j.cultista.bone_point("Hips")
			j._na_linha(func(): j._nocautear())
			await esp(200)
			var dentro := 0; var pior := 0.0
			var sk: Skeleton3D = j.cultista.model.find_children("*", "Skeleton3D", true, false)[0]
			for nome in ["Hips","Spine","UpperChest","Head","LeftLowerArm","LeftHand","RightLowerArm","RightHand","LeftLowerLeg","LeftFoot","RightLowerLeg","RightFoot"]:
				var p: Vector3 = j.cultista.bone_point(nome)
				var fundo: float = face - p.z
				if fundo > 0.0: dentro += 1; pior = maxf(pior, fundo)
			var h: Vector3 = j.cultista.bone_point("Hips")
			var andou := Vector2(h.x - de_onde.x, h.z - de_onde.z).length()
			var ok := dentro == 0 and andou < 1.3
			if not ok: falhas += 1
			print(("PASS " if ok else "FAIL "), caso[0], ": juntas dentro do muro=", dentro, " mais fundo=", snappedf(pior, .01), " m | quadril andou=", snappedf(andou, .01), " m, do muro=", snappedf(h.z - face, .01))
			if saida != "" and DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				var img: Image = get_viewport().get_texture().get_image(); img.convert(Image.FORMAT_RGB8); img.resize(640, 360)
				img.save_jpg("%s_%d.jpg" % [saida, CASOS.find(caso)], .9)
		print("RESULTADO corpo_no_muro: ", falhas, " falhas")
		get_tree().quit()
