extends RefCounted
## Arte da cozinha (13/11/2026) sobre a planta cinza: móveis modelados no
## lugar dos blocos %, revestimento e porta da câmara fria. A grade continua
## sendo a colisão, a IA e a história; aqui é só apresentação.
## Autoria: tools/blender/cozinha.py. SUPOSIÇÃO: não há foto da cozinha real.
const ORIGEM:=Vector3(21,0,-23)
## Células da cozinha (faixa da frente + bloco principal + câmara fria).
const AREA:=Rect2i(82,36,23,9)
const MOVEIS=preload("res://capitulo1/assets/modelos/cozinha/cozinha_moveis.glb")
const PORTA=preload("res://capitulo1/assets/modelos/cozinha/cozinha_porta_camara.glb")
## Móvel -> retângulo de células % que ele cobre (amarração conferida em
## tests/cozinha_visual_test.gd).
const GRUPOS:={
 "Bancada_0":Rect2i(82,39,4,1),"Bancada_1":Rect2i(90,39,4,1),"Ilha":Rect2i(96,39,4,1),
 "Fogao":Rect2i(101,36,4,1),"Panelas":Rect2i(96,41,1,2),"Pia":Rect2i(96,44,4,1),
}
static func ativo() -> bool:
 # Só para comparar com o cinza na mesma revisão.
 return not "--cozinha-sem-arte" in OS.get_cmdline_user_args()
## Bloco % que a arte substitui (o visual cinza some; a colisão fica).
static func bloco_coberto(v: Vector2i) -> bool:
 for nome in GRUPOS:
  if GRUPOS[nome].has_point(v): return true
 return false

static func montar(escola: Node3D) -> void:
 var root:=Node3D.new(); root.name="CozinhaModelada"; root.position=ORIGEM; escola.add_child(root)
 var modelo: Node3D=MOVEIS.instantiate(); root.add_child(modelo)
 var caixas:={}
 for nome in GRUPOS:
  var g=modelo.find_child(nome,true,false)
  if g==null: continue
  var bb:=AABB(); var primeiro:=true
  for m in g.find_children("*","MeshInstance3D",true,false):
   var a: AABB=m.global_transform*m.get_aabb()
   bb=a if primeiro else bb.merge(a); primeiro=false
  caixas[nome]=bb
 # Um desenho por material (como a salinha e o refeitório).
 var grupos:={}; var materiais:={}
 for m in modelo.find_children("*","MeshInstance3D",true,false):
  var xf: Transform3D=root.global_transform.affine_inverse()*m.global_transform
  for i in m.mesh.get_surface_count():
   var mat: Material=m.get_active_material(i)
   if materiais.has(mat.resource_name): mat=materiais[mat.resource_name]
   else: materiais[mat.resource_name]=mat
   if not grupos.has(mat):
    var st:=SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(mat); grupos[mat]=st
   grupos[mat].append_from(m.mesh,i,xf)
 root.remove_child(modelo); modelo.free()
 for mat in grupos:
  var mi:=MeshInstance3D.new(); mi.name=mat.resource_name; mi.mesh=grupos[mat].commit(); mi.layers=escola.CAMADA_INTERNA
  mi.visibility_range_end=30.0; mi.visibility_range_end_margin=2.0; root.add_child(mi)
 root.set_meta("caixas",caixas); root.set_meta("materiais",grupos.size())
 # Porta da câmara fria: folha modelada no lugar da folha do kit (mesmo pivô).
 for door in escola.doors:
  if door.title!="Câmara fria": continue
  for m in door.pivot.find_children("*","MeshInstance3D",true,false): m.visible=false
  var folha: Node3D=PORTA.instantiate(); folha.name="FolhaBlender"; door.pivot.add_child(folha)
  escola.DEPOSITO._agrupar_folha(folha)
