extends SceneTree
## A vítima manda na recuperação: pisão com a subida já começada (cedo: deita de novo; tarde: não é mais pisão)
## e, sem pisão nenhum, o cultista continua levantando normalmente.
func _initialize() -> void:
	seed(2)
	var cena: Node = load("res://lateral/patio3d.tscn").instantiate()
	root.add_child(cena)
	var t := Teste.new()
	t.j = cena
	root.add_child(t)
class Teste extends Node:
	var j: Node
	var n := 0
	var caso := 0
	var ini := 0
	var apertou := -1
	var alto := 0.0
	var falhas: Array = []
	func confere(ok: bool, texto: String) -> void:
		print(("PASS " if ok else "FAIL ") + texto)
		if not ok: falhas.append(texto)
	func quadril() -> float: return j.cultista.bone_point("Hips").y - j.cultista.position.y
	func _physics_process(_d: float) -> void:
		n += 1
		j.parado = true; j.espera = 99.0
		var t := n - ini
		if t == 20:
			j._recomecar(); apertou = -1; alto = 0.0
		if t == 30:
			j.cultista.position = j.miguel.position + Vector3(1.6, 0, 0)
			j.eventos.clear()
			j._derrubar("luta/tombo", 4.4)
		if t < 32: return
		var cedo: bool = j.levantando and j.caido > j.subida * 0.8
		var tarde: bool = j.levantando and j.caido < j.subida * 0.4
		if apertou < 0 and ((caso == 0 and cedo) or (caso == 1 and tarde)):
			apertou = n
			var rumo_: Vector3 = (j.miguel.position - j.cultista.position) * Vector3(1, 0, 1)
			j.miguel.position = j.cultista.position + rumo_.normalized() * 1.4      # o tombo o leva para longe: chega perto
			j.socar("rapido")
		if apertou > 0 and n > apertou + 15: alto = maxf(alto, quadril())
		if caso == 0 and apertou > 0 and n == apertou + 70:
			confere(j.eventos.has("pisou"), "cedo na subida: o pisão sai")
			confere(j.dele == j.Inimigo.CAIDO and alto < 0.5, "cedo na subida: ele volta a deitar e não levanta durante o pisão (quadril máx %.2f m)" % alto)
			caso = 1; ini = n
		elif caso == 1 and apertou > 0 and n == apertou + 30:
			confere(not j.eventos.has("mov_pisar"), "quase em pé: não vira pisão")
			caso = 2; ini = n
		elif caso == 2 and t > 40 and j.dele == j.Inimigo.LIVRE:
			confere(t < 60 * 8, "sem pisão, ele se levanta sozinho (%.1f s)" % ((t - 30) / 60.0))
			print("RESULTADO pisao: %d falhas" % falhas.size())
			get_tree().quit(0 if falhas.is_empty() else 1)
		if n > 4000:
			print("FAIL travou no caso ", caso); get_tree().quit(1)
