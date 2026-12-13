extends SceneTree
## Cada personagem escolhível luta: bate, agarra, dá cabeçada e arremessa/derruba. Falha se não acertar.
const Multi := preload("res://lateral/multi/multi.gd")
const Ator := preload("res://capitulo1/ator.gd")
func _initialize() -> void:
	seed(6)
	root.add_child(Teste.new())
class Teste extends Node:
	var j: Node
	func esp(n: int) -> void:
		for i in n: await get_tree().physics_frame
	func _ready() -> void:
		await esp(3)
		var falhas := 0
		for id in Multi.PERSONAGENS:
			if j: j.queue_free(); await esp(3); Engine.time_scale = 1.0
			Ator.papel_jogador = id
			j = load("res://lateral/patio3d.tscn").instantiate(); get_tree().root.add_child(j); await esp(20)
			j.parado = true; j.espera = 99.0
			var zz: float = j.z - j.FUNDO
			var pos := func():
				j.miguel.position = Vector3(5.0, 0.05, zz + 5.6); j.cultista.position = Vector3(5.0, 0.05, zz + 4.4)
				j.origem = j.miguel.position; j._realinhar(true); j._mirar(true)
			pos.call(); await esp(30)
			j._na_linha(func(): j.pegar_gola()); await esp(60)
			var pegou: bool = j.estado == j.Estado.GOLA
			if pegou: j._na_linha(func(): j.gola.bater_com("cabeca")); await esp(70)
			var cab: bool = "gola_cabeca" in j.eventos
			if j.estado == j.Estado.GOLA: j._na_linha(func(): j.gola.derrubar())
			await esp(420); j.cabeca = 0.0; j.cultista.health = 100.0; pos.call(); await esp(60)
			var antes: int = j.acertos.size()
			for i in 10:
				j.socar("rapido" if i % 3 else "forte"); await esp(45); j.cabeca = 0.0; j.cultista.health = 100.0
			var golpes: int = j.acertos.size() - antes
			var altura: float = j.miguel.bone_point("Head").y - j.miguel.position.y
			var ok := golpes >= 3 and pegou and cab
			if not ok: falhas += 1
			print(("PASS " if ok else "FAIL "), id, ": golpes_que_pegaram=", golpes, " agarrou=", pegou, " cabecada=", cab, " altura_cabeca=", snappedf(altura, .01))
		Ator.papel_jogador = "miguel"
		print("RESULTADO personagens: ", falhas, " falhas")
		get_tree().quit()
