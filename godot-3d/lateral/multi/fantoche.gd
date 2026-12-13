extends RefCounted
## O lutador do OUTRO jogador: um boneco que só recebe a pose pronta (ossos e posição). Não há lógica aqui,
## então agarrão, guarda, pisão e queda aparecem iguais aos da máquina dele sem serem refeitos.
const Modelos:=preload("res://capitulo1/modelos_definitivos.gd")

## Empacota a pose de um lutador: transformação do modelo, quadril e a rotação de cada osso.
static func ler(model: Node3D) -> PackedFloat32Array:
	var sk: Skeleton3D = Modelos.skeleton(model)
	var t := model.global_transform
	var d := PackedFloat32Array()
	for v in [t.basis.x, t.basis.y, t.basis.z, t.origin, sk.get_bone_pose_position(sk.find_bone("Hips"))]:
		d.append(v.x); d.append(v.y); d.append(v.z)
	for i in sk.get_bone_count():
		var q := sk.get_bone_pose_rotation(i)
		d.append(q.x); d.append(q.y); d.append(q.z); d.append(q.w)
	return d

var model: Node3D
var sk: Skeleton3D
var id := ""

func _init(pai: Node, papel: String) -> void:
	id = papel
	model = Modelos.instantiate(papel)
	pai.add_child(model)
	sk = Modelos.skeleton(model)

func vestir(d: PackedFloat32Array) -> void:
	if d.size() != 15 + sk.get_bone_count() * 4: return      # versão diferente do boneco: ignora em vez de deformar
	var v := func(k: int) -> Vector3: return Vector3(d[k], d[k + 1], d[k + 2])
	model.global_transform = Transform3D(Basis(v.call(0), v.call(3), v.call(6)), v.call(9))
	for i in sk.get_bone_count():
		var k := 15 + i * 4
		sk.set_bone_pose_rotation(i, Quaternion(d[k], d[k + 1], d[k + 2], d[k + 3]).normalized())
	sk.set_bone_pose_position(sk.find_bone("Hips"), v.call(12))

func sumir() -> void:
	if model: model.queue_free(); model = null
