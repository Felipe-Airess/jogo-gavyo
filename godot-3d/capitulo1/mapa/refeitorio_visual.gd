extends RefCounted
## Arte do refeitório. Grade e colisões simples continuam sendo a fonte física.
const L=preload("res://capitulo1/mapa/refeitorio_layout.gd")
const DEPOSITO=preload("res://capitulo1/mapa/deposito_esportes.gd")
const ORIGEM:=Vector3(21,0,-23)
const RECORTE:=AABB(Vector3(24.049,-.151,-21.401),Vector3(18.352,3.502,21.002))
const ARQUITETURA=preload("res://capitulo1/assets/modelos/refeitorio/refeitorio_arquitetura.glb")
const MOBILIARIO=preload("res://capitulo1/assets/modelos/refeitorio/refeitorio_mobiliario.glb")
static func ativo() -> bool:
 return not "--refeitorio-sem-arte" in OS.get_cmdline_user_args()
static func dentro(p: Vector3) -> bool:
 return RECORTE.has_point(p)
static func _aabb(node: Node3D) -> AABB:
 var box:=AABB(); var first:=true
 for mesh in node.find_children("*","MeshInstance3D",true,false):
  var a: AABB=mesh.global_transform*mesh.get_aabb()
  box=a if first else box.merge(a); first=false
 return box
static func montar(escola: Node3D) -> void:
 var root:=Node3D.new(); root.name="RefeitorioModelado"; root.position=ORIGEM; escola.add_child(root)
 var grupos:={}; var materiais:={}; var links: Array=[]
 for cena in [ARQUITETURA,MOBILIARIO]:
  var modelo: Node3D=cena.instantiate(); root.add_child(modelo)
  _luminarias(escola,modelo)
  for i in L.MESAS.size():
   var table=modelo.find_child("Mesa_%d"%i,true,false)
   if table!=null: links.append({"rect":L.MESAS[i],"aabb":_aabb(table)})
  var cart=modelo.find_child("Carrinho",true,false)
  if cart!=null: links.append({"rect":L.CARRINHO,"aabb":_aabb(cart)})
  for v in escola.andares[0].celulas("C"):
   if not L.AREA.has_point(v): continue
   var column=modelo.find_child("Coluna_%d_%d"%[v.x,v.y],true,false)
   if column!=null: links.append({"rect":Rect2i(v,Vector2i.ONE),"aabb":_aabb(column)})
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
 for item in escola.lampadas:
  var light: OmniLight3D=item["luz"]
  if L.AREA.has_point(escola.celula_de(light.global_position)): item["lampada"].visible=false
 root.set_meta("vinculos",links); root.set_meta("materiais",grupos.size())
## Toda lâmpada (L) do mapa dentro do refeitório tem o modelo da luminária:
## as que o GLB não traz são cópias da primeira (13/11, luz do trecho 1).
static func _luminarias(escola: Node3D,modelo: Node3D) -> void:
 var molde: Node3D=null; var cel_molde:=Vector2i.ZERO
 for n in modelo.find_children("Luminaria_*","Node3D",true,false):
  var p: PackedStringArray=n.name.split("_")
  if p.size()==3 and p[1].is_valid_int() and p[2].is_valid_int(): molde=n; cel_molde=Vector2i(int(p[1]),int(p[2])); break
 if molde==null: return
 for item in escola.lampadas:
  var c: Vector2i=escola.celula_de(item["luz"].global_position)
  if not L.AREA.has_point(c) or modelo.find_child("Luminaria_%d_%d"%[c.x,c.y],true,false)!=null: continue
  var copia: Node3D=molde.duplicate(); copia.name="Luminaria_%d_%d"%[c.x,c.y]
  molde.get_parent().add_child(copia)
  copia.position=molde.position+Vector3(c.x-cel_molde.x,0,c.y-cel_molde.y)
static func vincular_sofa(escola: Node3D,box: AABB) -> void:
 var root=escola.get_node("RefeitorioModelado")
 var links: Array=root.get_meta("vinculos"); links.append({"rect":L.SOFA,"aabb":box})
 root.set_meta("vinculos",links)

## Subtrai a união dos interiores novos. Só malhas visuais, nunca a física.
static func append_sem_interiores(st: SurfaceTool,mesh: Mesh,surface: int,xf: Transform3D) -> void:
 var cuts: Array=[RECORTE]
 if DEPOSITO.ativo(): cuts.append(DEPOSITO.RECORTE)
 var touches:=false
 for cut in cuts: touches=touches or cut.intersects(xf*mesh.get_aabb())
 if not touches: st.append_from(mesh,surface,xf); return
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
  var pieces: Array=[poly]
  for cut in cuts:
   var next: Array=[]
   for part in pieces:
    var remaining: Array=part
    for axis in 3:
     for side in 2:
      if remaining.size()<3: break
      var limit: float=cut.position[axis] if side==0 else cut.end[axis]
      var split:=DEPOSITO._split(remaining,axis,limit,side==0)
      if split[1].size()>=3: next.append(split[1])
      remaining=split[0]
   pieces=next
  for part in pieces: DEPOSITO._emit(st,part)
