extends RefCounted
## Apresentação exclusiva do depósito; a grade, portas e esconderijo continuam
## sendo a fonte da física e da história. Autoria: tools/blender/deposito_esportes.py.
const ORIGEM:=Vector3(45,0,-19)
const RECORTE:=AABB(Vector3(42.599,-.16,-21.401),Vector3(4.802,3.411,4.802))
const ARQUITETURA=preload("res://capitulo1/assets/modelos/deposito/deposito_arquitetura.glb")
const MOBILIARIO=preload("res://capitulo1/assets/modelos/deposito/deposito_mobiliario.glb")
const PORTA=preload("res://capitulo1/assets/modelos/deposito/deposito_porta.glb")

static func ativo() -> bool:
 # Só para comparação reproduzível da mesma revisão nos testes/capturas.
 return not "--deposito-antes" in OS.get_cmdline_user_args()

static func dentro(p: Vector3) -> bool:
 return p.y<3.4 and p.y>-.2 and p.x>42.59 and p.x<47.41 and p.z> -21.41 and p.z< -16.59

static func montar(escola: Node3D) -> void:
 var root:=Node3D.new(); root.name="DepositoEsportesModelado"; root.position=ORIGEM; escola.add_child(root)
 # Batch por material só no runtime. O .blend e os GLBs mantêm peças/pivôs.
 var grupos:={}
 var materiais:={}
 for cena in [ARQUITETURA,MOBILIARIO]:
  var modelo: Node3D=cena.instantiate()
  root.add_child(modelo)
  for m in modelo.find_children("*","MeshInstance3D",true,false):
   var xf: Transform3D=root.global_transform.affine_inverse()*m.global_transform
   for i in m.mesh.get_surface_count():
    var mat: Material=m.get_active_material(i)
    if materiais.has(mat.resource_name): mat=materiais[mat.resource_name]
    else: materiais[mat.resource_name]=mat
    if not grupos.has(mat):
     var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); grupos[mat]=st
     if mat is BaseMaterial3D: mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
    grupos[mat].append_from(m.mesh,i,xf)
  root.remove_child(modelo); modelo.free()
 for mat in grupos:
  var mi:=MeshInstance3D.new(); mi.name=mat.resource_name; mi.mesh=grupos[mat].commit(); mi.layers=escola.CAMADA_INTERNA
  mi.visibility_range_end=30.0; mi.visibility_range_end_margin=2.0; root.add_child(mi)
 # Colisões simples APENAS dos três móveis novos, sem colisão gerada dos GLBs.
 # Mantém a passagem central, a maçaneta e a entrada do esconderijo livres.
 for spec in [[Vector3(-.65,.97,-2.025),Vector3(2.20,1.94,.53)],
  [Vector3(2.025,.97,.95),Vector3(.53,1.94,1.56)],
  [Vector3(-1.45,.245,2.14),Vector3(1.45,.49,.44)]]:
  var body:=StaticBody3D.new(); body.name="ColisaoMobiliaDeposito"; body.position=spec[0]; body.collision_layer=1; body.collision_mask=2
  var shape:=BoxShape3D.new(); shape.size=spec[1]; var cs:=CollisionShape3D.new(); cs.shape=shape; body.add_child(cs); root.add_child(body)
 for door in escola.doors:
  if door.title!="Materiais de esportes": continue
  for m in door.pivot.find_children("*","MeshInstance3D",true,false): m.visible=false
  var leaf: Node3D=PORTA.instantiate(); leaf.name="FolhaBlender"; door.pivot.add_child(leaf)
  _agrupar_folha(leaf)
 # A luminária nova ocupa o lugar da caixa visual antiga; luz e controles existentes.
 for item in escola.lampadas:
  var luz: OmniLight3D=item["luz"]
  if not dentro(luz.global_position): continue
  item["lampada"].visible=false
  luz.position=ORIGEM+Vector3(0,2.90,-.5)
  luz.light_color=Color(.93,.95,.85)
 root.set_meta("materiais",grupos.size())

static func _agrupar_folha(leaf: Node3D) -> void:
 var grupos:={}
 for m in leaf.find_children("*","MeshInstance3D",true,false):
  var xf: Transform3D=leaf.global_transform.affine_inverse()*m.global_transform
  for i in m.mesh.get_surface_count():
   var mat: Material=m.get_active_material(i)
   if not grupos.has(mat):
    var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); grupos[mat]=st
   grupos[mat].append_from(m.mesh,i,xf)
 for child in leaf.get_children(): child.free()
 for mat in grupos:
  var mi:=MeshInstance3D.new(); mi.mesh=grupos[mat].commit(); leaf.add_child(mi)

## Subtrai do visual antigo somente o interior, preservando as faces externas
## compartilhadas com o refeitório e as salas vizinhas. Não toca em colliders.
## Recorte de triângulos (inclui peças de piso 2×2 que cruzam o limite da sala).
static func append_sem_interior(st: SurfaceTool,mesh: Mesh,surface: int,xf: Transform3D) -> void:
 if not RECORTE.intersects(xf*mesh.get_aabb()):
  st.append_from(mesh,surface,xf); return
 var arr:=mesh.surface_get_arrays(surface)
 var vertices: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
 var uvs: PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
 var indices: PackedInt32Array=arr[Mesh.ARRAY_INDEX]
 var count: int=indices.size() if not indices.is_empty() else vertices.size()
 for i in range(0,count,3):
  var poly: Array=[]
  for j in 3:
   var idx: int=indices[i+j] if not indices.is_empty() else i+j
   poly.append([xf*vertices[idx],(xf.basis*normals[idx]).normalized(),uvs[idx] if not uvs.is_empty() else Vector2.ZERO])
  for axis in 3:
   for side in 2:
    if poly.size()<3: break
    var limit: float=RECORTE.position[axis] if side==0 else RECORTE.end[axis]
    var split:=_split(poly,axis,limit,side==0)
    _emit(st,split[1]); poly=split[0]

static func _split(poly: Array,axis: int,limit: float,greater: bool) -> Array:
 var inside: Array=[]; var outside: Array=[]
 for i in poly.size():
  var a: Array=poly[i]; var b: Array=poly[(i+1)%poly.size()]
  var da: float=(a[0][axis]-limit)*(1.0 if greater else -1.0)
  var db: float=(b[0][axis]-limit)*(1.0 if greater else -1.0)
  if da>=0: inside.append(a)
  else: outside.append(a)
  if (da>=0)!=(db>=0):
   var t:=da/(da-db)
   var v: Array=[a[0].lerp(b[0],t),a[1].lerp(b[1],t).normalized(),a[2].lerp(b[2],t)]
   inside.append(v); outside.append(v)
 return [inside,outside]

static func _emit(st: SurfaceTool,poly: Array) -> void:
 for i in range(1,poly.size()-1):
  for v in [poly[0],poly[i],poly[i+1]]:
   st.set_normal(v[1]); st.set_uv(v[2]); st.add_vertex(v[0])
