extends SceneTree
## Exporta a montagem original do capítulo com marcadores da rota e da física.
const CAPITULO = preload("res://edson/main.tscn")
var destino: Node3D
var portas: Dictionary = {}
var luzes: Array[String] = []
var shader_simples: StandardMaterial3D

func _initialize() -> void:
 call_deferred("exportar")

func marcador(id: String, pos: Vector3, pai: Node3D = destino) -> Node3D:
 var item := Node3D.new()
 item.name = id
 pai.add_child(item)
 item.position = pos
 return item

func destino_de(origem: Node) -> Node3D:
 var atual := origem
 while atual != null:
  if portas.has(atual):
   return portas[atual]
  atual = atual.get_parent()
 return destino

func copiar(m: MeshInstance3D, nome: String, pai: Node3D) -> void:
 if not m.is_visible_in_tree() or m.mesh == null:
  return
 var nova := MeshInstance3D.new()
 nova.name = nome
 var malha := ArrayMesh.new()
 for i in m.mesh.get_surface_count():
  var data: Array = m.mesh.surface_get_arrays(i)
  if data.is_empty() or data[Mesh.ARRAY_VERTEX].is_empty():
   continue
  malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
  var mat := m.get_active_material(i)
  if mat is ShaderMaterial:
   mat = shader_simples
  malha.surface_set_material(malha.get_surface_count() - 1, mat)
 if malha.get_surface_count() == 0:
  nova.free()
  return
 nova.mesh = malha
 pai.add_child(nova)
 nova.global_transform = m.global_transform

func caixa(nome: String, tamanho: Vector3, xf: Transform3D, pai: Node3D) -> void:
 var item := MeshInstance3D.new()
 item.name = nome
 var mesh := BoxMesh.new()
 mesh.size = tamanho
 item.mesh = mesh
 pai.add_child(item)
 item.global_transform = xf

func exportar() -> void:
 var cap = CAPITULO.instantiate()
 root.add_child(cap)
 cap.process_mode = Node.PROCESS_MODE_DISABLED
 var escola = cap.school
 var roteiro = cap.roteiro
 destino = Node3D.new()
 destino.name = "Escola"
 root.add_child(destino)
 shader_simples = StandardMaterial3D.new()
 shader_simples.albedo_color = Color(.28,.30,.32)
 var portas_dados: Array[Dictionary] = []
 for i in escola.doors.size():
  var porta = escola.doors[i]
  var nome := "PORTA_%03d" % i
  var piv := marcador(nome, Vector3.ZERO)
  piv.global_transform = porta.pivot.global_transform
  portas[porta.pivot] = piv
  marcador("FOLHA_%03d" % i, Vector3(porta.width * .70, 0, 0), piv)
  var giro: float = porta.swing if not porta.opened else -porta.swing
  marcador("GIRO_%03d" % i, Basis(Vector3.UP, giro) * Vector3(porta.width * .70, 0, 0), piv)
  portas_dados.append({"nome": nome, "titulo": porta.title, "aberta": porta.opened, "inicio": porta == roteiro.porta_sala})
 var mochila := marcador("BOLSA", roteiro.bolsa.global_position)
 for m in escola.find_children("*","MeshInstance3D",true,false):
  var pai := destino_de(m)
  if m == escola.bag or escola.bag.is_ancestor_of(m):
   pai = mochila
  copiar(m, "M_%05d" % m.get_index() + "_" + str(m.get_instance_id()), pai)
 var props := {"CHAVE": roteiro.chave, "INTERRUPTOR": roteiro.interruptor, "CUSCUZ": roteiro.cuscuz,
  "MICTORIO": roteiro.mictorio, "BLUSA": roteiro.blusa}
 for id in props:
  var prop: Node3D = props[id]
  var marker := marcador(id, prop.global_position)
  for mesh in prop.find_children("*","MeshInstance3D",true,false):
   copiar(mesh, id + "_M_" + str(mesh.get_index()), marker)
 var index := 0
 for c in escola.find_children("*","CollisionShape3D",true,false):
  if c.disabled or c.shape == null:
   continue
  var body := c.get_parent() as CollisionObject3D
  var pai := destino_de(body)
  if body == null or (pai == destino and body.collision_layer & 1 == 0):
   continue
  if c.shape is BoxShape3D:
   caixa("COL_%05d" % index, c.shape.size, c.global_transform, pai)
  elif c.shape is ConcavePolygonShape3D:
   var m := MeshInstance3D.new()
   m.name = "RAMPA_%05d" % index
   var data: Array = []
   data.resize(Mesh.ARRAY_MAX)
   data[Mesh.ARRAY_VERTEX] = c.shape.get_faces()
   var rampa := ArrayMesh.new()
   rampa.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
   m.mesh = rampa
   pai.add_child(m)
   m.global_transform = c.global_transform
  index += 1
 marcador("INICIO", escola.spawn)
 marcador("BOLSA_ALVO", escola.bag_at)
 marcador("ESCADA_TERREO", escola.stairs_bottom)
 marcador("ESCADA_SUPERIOR", escola.stairs_top)
 marcador("PORTAO", escola.gate_at)
 marcador("RETOMADA", escola.cel(39.5,13.5))
 marcador("HESITACAO", escola.cel(39.5,12.5))
 marcador("EDSON_POSTO", escola.cel(37.2,41.2))
 marcador("EDSON_VOLTA", escola.cel(39.3,42.3))
 var banheiro: Rect2i = escola.rooms["Banheiro masculino"]["rect"]
 marcador("BANHEIRO_PORTA", escola.cel(banheiro.end.x+.9,banheiro.position.y+.8))
 marcador("VULTO_INICIO", escola.cel(banheiro.end.x+3.4,banheiro.end.y-1.0))
 marcador("MURO_BARULHO", escola.cel(16,40,1.5))
 marcador("QUADRA", escola.cel(25,40))
 for i in 4:
  marcador("ROTA_%d" % i, [escola.cel(93,33.2),escola.cel(79,33.2),escola.cel(76,34),escola.cel(76,48)][i])
 for i in escola.lampadas.size():
  var lamp = escola.lampadas[i]["luz"]
  var id := "LUZ_%03d" % i
  if lamp == roteiro.luz_sala:
   id = "LUZ_DEPOSITO"
  elif escola.COZINHA_VISUAL.AREA.has_point(escola.celula_de(lamp.global_position)):
   id = "LUZ_COZINHA_%03d" % i
  marcador(id, lamp.global_position)
  luzes.append(id)
 marcador("LUZ_BANHEIRO", roteiro.mictorio.global_position + Vector3.UP * 1.9)
 var path := OS.get_cmdline_user_args()[0]
 var file := FileAccess.open(path.path_join("Escola.json"), FileAccess.WRITE)
 file.store_string(JSON.stringify({"portas": portas_dados, "luzes": luzes}))
 file.close()
 var doc := GLTFDocument.new()
 var st := GLTFState.new()
 var err := doc.append_from_scene(destino, st)
 if err == OK:
  err = doc.write_to_filesystem(st, path.path_join("Escola.glb"))
 print("ESCOLA: ", destino.get_child_count(), " nós, ", index, " caixas, ", portas_dados.size(), " portas, resultado ", err)
 quit(err)
