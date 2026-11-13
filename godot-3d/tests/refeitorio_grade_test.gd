extends SceneTree
## Amarração: texto -> volumes físicos -> grupos visuais (quando integrados).
const L=preload("res://capitulo1/mapa/refeitorio_layout.gd")
const GRADE=preload("res://capitulo1/mapa/grade.gd")
const NIVEL=preload("res://capitulo1/nivel.gd")
var passed:=0
var failed:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,message: String) -> void:
 if ok: passed+=1; print("PASS ",message)
 else: failed+=1; push_error("FAIL "+message)
func run() -> void:
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false)
 for i in 3: await physics_frame
 var s=game.school; var g=s.andares[0]
 var expected: Dictionary={}
 var specs: Array=L.MESAS.duplicate(); specs.append_array([L.CARRINHO,L.SOFA])
 for rect in specs:
  for r in range(rect.position.y,rect.end.y):
   for c in range(rect.position.x,rect.end.x): expected[Vector2i(c,r)]="%"
 for r in L.LINHAS_PATIO: expected[Vector2i(L.COLUNAS_PATIO,r)]="C"
 for r in L.LINHAS_LESTE: expected[Vector2i(L.COLUNAS_LESTE,r)]="C"
 var mismatch: Array=[]
 for v in expected:
  if g.chv(v)!=expected[v]: mismatch.append(v)
 check(mismatch.is_empty(),"grupos de móveis/escada/sofá/colunas batem com os marcadores da grade")
 var orphan: Array=[]
 for cell in g.celulas("%C"):
  if L.AREA.has_point(cell) and not expected.has(cell): orphan.append(cell)
 check(orphan.is_empty(),"nenhuma célula % ou C do setor fica sem objeto correspondente")
 var wrong:=false
 for v in expected:
  if g.chv(v)=="%" and not L.SOFA.has_point(v) and not L.ESCADA.has_point(v):
   var q:=PhysicsPointQueryParameters3D.new(); q.position=s.cel(v.x,v.y,.45); q.collision_mask=1
   var hits: Array=game.get_world_3d().direct_space_state.intersect_point(q)
   if hits.is_empty(): wrong=true
 var air:=PhysicsPointQueryParameters3D.new(); air.position=s.cel(81,21,.84); air.collision_mask=1
 check(game.get_world_3d().direct_space_state.intersect_point(air).is_empty(),"colisor das mesas acompanha o tampo a 78 cm, sem bloquear o empanado acima")
 check(not wrong,"todos os móveis de chão possuem colisão real sobre suas células %")
 var bodies_ok:=true
 for body in s.find_children("*","StaticBody3D",true,false):
  if body.name!="Bloco" and body.name!="Coluna": continue
  if not L.AREA.has_point(s.celula_de(body.global_position)): continue
  if (body.collision_layer&1)==0: bodies_ok=false
  for child in body.get_children():
   if child is CollisionShape3D and not child.shape is BoxShape3D: bodies_ok=false
 check(bodies_ok,"colisões de móveis e colunas são BoxShape3D na camada 1, legíveis pelo A*")
 for column in [L.COLUNAS_PATIO,L.COLUNAS_LESTE]:
  var cells: Array=[]
  for cell in g.celulas("C"):
   if cell.x==column and L.AREA.has_point(cell): cells.append(cell.y)
  cells.sort(); var spaced:=true
  for i in range(1,cells.size()): spaced=spaced and cells[i]-cells[i-1]==3
  check(spaced and cells.size()>=6,"linha de pilares %d mantém passo de 3 m"%column)
 check(g.ch(88,35)=="D" and g.ch(89,35)=="D" and g.ch(95,31)=="D" and g.ch(95,32)=="D","portas da cozinha e do estoque preservadas")
 check(g.ch(88,32)!="6" and g.celulas("6")==[Vector2i(70,41)] and g.ch(84,34)!="&","posto 6 fora do refeitório; armário da frente do balcão retirado (Felipe 12/11)")
 check(g.ch(86,23)=="L" and g.ch(78,31)=="L","duas marcas L preservadas")
 check(NIVEL.PONTOS["refeitorio"][0]==Vector2(90,23) and NIVEL.PONTOS["batida_metal"][0]==Vector2(84,25),"pontos de roteiro preservados no nivel.gd")
 check(NIVEL.ITENS[0][1]==Vector2(80,21) and Vector2(86,31) in NIVEL.OBJETOS,"empanado e objeto arremessável preservados")
 check(g.ch(97,39)=="%" and game.cozinha.mesa.is_equal_approx(s.cel(97,39)),"mesa do cultista na ilha da cozinha refeita (12/11)")
 check(preload("res://capitulo1/fluxo.gd").PAINEL==Rect2i(87,36,3,3),"painel removível da cantina preservado")
 check(s.palco_topo.is_equal_approx(s.cel(NIVEL.PALCO_SOFA.x,NIVEL.PALCO_SOFA.y,s.KIT.PALCO)) and game.mobilia.sofa_at.is_equal_approx(s.palco_topo),"sofá acompanha o novo palco, com âncora documentada em nivel.gd")
 var rampa=s.get_node_or_null("RampaPalco")
 check(rampa!=null and rampa.position.is_equal_approx(Vector3(29.5,.65,-20.5)),"escadinha e rampa traseiras mantêm a posição da versão anterior")
 var pp:=true
 for c in range(83,87): pp=pp and g.ch(c,35)=="P"
 check(pp and "P" in GRADE.PAREDES and "P" in GRADE.RETAS and "P" in GRADE.RESERVADOS,"passa-prato P registrado na grade e na parede norte da cozinha")
 var space=game.get_world_3d().direct_space_state
 var hit_low: Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(s.cel(85,34,.5),s.cel(85,36,.5),1))
 var hit_eye: Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(s.cel(85,34,1.5),s.cel(85,36,1.5),1))
 var hit_top: Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(s.cel(85,34,2.6),s.cel(85,36,2.6),1))
 check(not hit_low.is_empty() and hit_eye.is_empty() and not hit_top.is_empty(),"P tem peitoril sólido, vão à altura do olho e verga sólida")
 var observer: Vector3=s.cel(80,34,1.6)
 check(space.intersect_ray(PhysicsRayQueryParameters3D.create(observer,game.cozinha.mesa+Vector3(0,1.45,.75),1)).is_empty(),"cultista pode ser observado pelo passa-prato antes de entrar")
 check(space.intersect_ray(PhysicsRayQueryParameters3D.create(observer,game.cozinha.mesa+Vector3.UP*2.08,1)).is_empty(),"pendente da cozinha pode ser observado antes de entrar")
 for door in s.doors: door.set_open(true,true)
 await physics_frame
 var p=game.player; p.position=s.spawn+Vector3.UP*.005; var walked:=true
 var path: PackedVector3Array=game.caminho.rota(s.spawn,game.cozinha.porta)
 for target in path:
  p.move_and_collide(Vector3(target.x-p.position.x,0,target.z-p.position.z))
  if Vector2(target.x-p.position.x,target.z-p.position.z).length()>.08: walked=false; break
 check(walked and path.size()>2,"cápsula real percorre o A* do acordar à porta da cozinha")
 var old_path:="res://../docs/modelagem-refeitorio-20261111/espaco/terreo-antes.txt"
 if FileAccess.file_exists(old_path):
  var old=GRADE.new(); old._ler_texto(FileAccess.get_file_as_string(old_path))
  var outside_same:=true
  # Exceções aprovadas por Felipe (11/11): posto 6 levado do refeitório para o
  # corredor da Coordenação, com um armário-esconderijo junto.
  var excecoes:=[Vector2i(70,41),Vector2i(72,43),Vector2i(84,34)]
  # Cozinha refeita em cinza (12/11, autorizada por Felipe) e armário da frente do balcão retirado.
  var COZINHA:=Rect2i(82,35,24,11)
  for r in old.altura:
   for c in old.largura:
    if not L.AREA.has_point(Vector2i(c,r)) and not Vector2i(c,r) in excecoes and not COZINHA.has_point(Vector2i(c,r)) and old.ch(c,r)!=g.ch(c,r): outside_same=false
  check(outside_same,"nenhuma célula fora do retângulo autorizado mudou")
 var sector=s.get_node_or_null("RefeitorioModelado")
 if sector!=null:
  check(sector.find_children("*","StaticBody3D",true,false).is_empty(),"GLBs não geram colisões duplicadas")
  var links: Array=sector.get_meta("vinculos",[]); var linked: Dictionary={}; var aligned:=true
  for item in links:
   var r: Rect2i=item["rect"]; var a: AABB=item["aabb"]
   for z in range(r.position.y,r.end.y):
    for x in range(r.position.x,r.end.x):
     var point: Vector3=s.cel(x,z,a.get_center().y)
     if not a.grow(.05).has_point(point): aligned=false
     linked[Vector2i(x,z)]=true
  for v in expected:
   if not linked.has(v): aligned=false
  check(aligned,"AABBs das malhas importadas cobrem todos os %/C e batem com seus grupos")
 print("REFEITORIO_GRADE: %d passed, %d failed"%[passed,failed])
 game.queue_free(); await process_frame; quit(1 if failed else 0)
