extends SceneTree
## Exercita a cena do capítulo, a cápsula e a interação reais. Não altera saves.
var game
var passed:=0
var failed:=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1; print("PASS ",label)
 else: failed+=1; push_error("FAIL "+label)
func look(at: Vector3) -> void:
 var d: Vector3=at-game.player.position
 game.view.yaw=atan2(-d.x,-d.z); game.view.pitch=0
 game.player.face(at)
func walk(to: Vector3) -> bool:
 var p=game.player
 var delta: Vector3=to-p.position
 var steps:=ceili(delta.length()/.04)
 var last_hit: KinematicCollision3D
 for i in steps:
  var motion: Vector3=(to-p.position)/float(steps-i)
  var hit=p.move_and_collide(motion)
  if hit!=null: last_hit=hit
 if p.position.distance_to(to)>=.06:
  print("WALK_BLOCKED from=",p.position," target=",to," collider=",last_hit.get_collider().get_path() if last_hit!=null else "none")
 return p.position.distance_to(to)<.06
func path_to(to: Vector3) -> bool:
 var a:=Vector2i(roundi(game.school.spawn.x*2),roundi(game.school.spawn.z*2))
 var b:=Vector2i(roundi(to.x*2),roundi(to.z*2))
 return not game.path_grid.get_id_path(a,b,false).is_empty()
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.qa_mode=true; game.set_process(false); game.set_physics_process(false)
 for i in 3: await physics_frame
 var s=game.school
 var p=game.player
 var depot=s.get_node_or_null("DepositoEsportesModelado")
 check(depot!=null,"sala integrada no capítulo principal")
 check(s.spawn.is_equal_approx(Vector3(44.5,0,-18.5)),"spawn @ original preservado")
 check(s.rooms["Materiais de esportes"]["rect"]==Rect2(96,15,4,4),"grade original 4×4, interior entre faces 4.8×4.8 m")
 check(s.LEVEL==3.4,"altura estrutural original 3.4 m")
 var d
 for door in s.doors:
  if door.title=="Materiais de esportes": d=door; break
 check(d!=null and d.position.is_equal_approx(Vector3(42.5,0,-19)),"porta original e posição preservadas")
 check(is_equal_approx(d.width,1.5) and is_equal_approx(s.KIT.VAO_PORTA,1.56),"vão livre e colisão da folha preservados")
 check(d.pivot.get_node_or_null("FolhaBlender")!=null,"folha Blender no pivô funcional existente")
 if depot!=null:
  var bodies=depot.find_children("*","StaticBody3D",true,false)
  check(bodies.size()==3,"exatamente três colisões novas, só para mobiliário")
  check(int(depot.get_meta("materiais",99))<=24,"visuais estáticos agrupados em até 24 materiais")
  var bad:=false
  for body in bodies:
   var shape: Vector3=body.get_child(0).shape.size
   if shape.x>3 or shape.z>3: bad=true
  check(not bad,"nenhuma colisão de parede/piso/teto duplicada nos GLBs")
 var antigos_no_interior:=0
 var recorte: AABB=s.DEPOSITO.RECORTE.grow(-.0001)
 for mi in s.visual_mesclado.get_children():
  if not mi is MeshInstance3D: continue
  for surface in mi.mesh.get_surface_count():
   var arr: Array=mi.mesh.surface_get_arrays(surface)
   var verts: PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
   var ids: PackedInt32Array=arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   var count: int=ids.size() if not ids.is_empty() else verts.size()
   for i in range(0,count,3):
    var centro:=Vector3.ZERO
    for j in 3: centro+=verts[ids[i+j] if not ids.is_empty() else i+j]/3.0
    if recorte.has_point(mi.to_global(centro)): antigos_no_interior+=1
 check(antigos_no_interior==0,"triângulos do visual antigo removidos do interior, sem paredes/pisos sobrepostos")
 var hide: Dictionary={}
 for h in s.hides:
  if h["inside"].distance_to(s.spawn)<4: hide=h; break
 check(not hide.is_empty() and hide["inside"].is_equal_approx(Vector3(46.85,0,-20.5)),"esconderijo original intacto")
 var vent: Dictionary={}
 for v in game.ventilacao.grades:
  if v["nome"]=="Materiais de esportes": vent=v; break
 check(not vent.is_empty() and vent["pos"].is_equal_approx(Vector3(45,.45,-17.12)),"grade do atalho preservada nas coordenadas originais")
 check(vent["par"]["nome"]=="Estoque da cozinha","atalho e vínculo com estoque preservados")
 game.begin(); game.end_intro(); game.set_process(false); game.set_physics_process(false)
 check(game.phase=="investigate" and p.position.distance_to(s.spawn)<.001,"acordar devolve Miguel ao spawn e à exploração")
 # Porta fechada bloqueia a cápsula real.
 d.set_open(false,true); await physics_frame
 var start: Vector3=d.position-d.normal*.85+Vector3.UP*.005
 p.position=start
 check(p.test_move(p.global_transform,d.normal*1.7),"porta fechada bloqueia passagem")
 p.state="idle"; look(d.center()); game.interact()
 await create_timer(1.6).timeout
 check(d.opened and not d.moving,"interact() real abre a porta pela lógica existente")
 check(d.body.collision_layer==0,"porta aberta retira somente sua própria colisão")
 p.state="idle"; p.position=s.spawn+Vector3.UP*.005
 check(walk(Vector3(43.30,.005,-19)),"cápsula caminha do spawn até a saída")
 check(walk(Vector3(41.65,.005,-19)),"cápsula atravessa a porta e sai ao refeitório")
 p.position=s.spawn+Vector3.UP*.005
 check(walk(Vector3(45,.005,-18.4)) and walk(Vector3(45,.005,-17.87)),"aproximação da ventilação livre, sem bloqueio pelo banco")
 p.position=s.spawn+Vector3.UP*.005
 var acesso: Vector3=hide["entry"]+hide["normal"]*.5+Vector3(0,.005,.4)
 check(walk(Vector3(45.4,.005,-19.3)) and walk(acesso),"aproximação de interação do armário alcançável pela cápsula")
 game._build_paths()
 check(path_to(Vector3(41.5,0,-19)),"grade de navegação encontra saída para o refeitório")
 check(path_to(acesso),"grade de navegação alcança a aproximação do esconderijo")
 check(game.medo.caixa.position.is_equal_approx(Vector3(46.5,.25,-19.5)),"caixa do susto na célula (99,16), fora da boca do armário")
 # Física dos móveis: prateleiras não são só decoração atravessável.
 p.position=Vector3(44.35,.005,-20.30)
 check(p.test_move(p.global_transform,Vector3(0,0,-1)),"nova estante tem colisão simples funcional")
 # Entrar no armário com a caixa do susto ainda FECHADA (antes de 11/11 a
 # caixa ficava na boca do armário e roubava o Espaço).
 # Coordenadas fixas do depósito (deposito_esportes.gd) têm de bater com a grade:
 # se a sala mudar de lugar no terreo.txt, este teste acusa.
 var sala: Dictionary=s.rooms["Materiais de esportes"]
 var DEP=load("res://capitulo1/mapa/deposito_esportes.gd")
 check(Vector2(sala["center"].x,sala["center"].z).is_equal_approx(Vector2(DEP.ORIGEM.x,DEP.ORIGEM.z)),"ORIGEM do depósito = centro da sala na grade")
 var r: Rect2=sala["rect"]
 check(is_equal_approx(DEP.RECORTE.size.x,r.size.x+.802) and is_equal_approx(DEP.RECORTE.size.z,r.size.y+.802),"RECORTE do depósito = tamanho da sala na grade")
 check(not game.medo.caixa_aberta,"caixa do susto começa fechada")
 p.position=hide["entry"]+hide["normal"]*.5+Vector3(0,.005,0); p.state="idle"; p.velocity=Vector3.ZERO
 look(hide["inside"]+Vector3.UP*.9)
 await physics_frame
 check(not game.medo.perto_da_caixa(),"mirando o armário, o Espaço não vai para a caixa")
 game.interact()
 for i in 300:
  if p.hidden or game.interaction.is_empty(): break
  game._interaction_tick(1.0/60.0)
  await physics_frame
 check(p.hidden,"Miguel entra no armário da salinha")
 if p.hidden: game.interact()
 for i in 120:
  if not p.hidden and game.interaction.is_empty(): break
  game._interaction_tick(1.0/60.0); await physics_frame
 # A caixa continua abrível de frente.
 p.state="idle"; p.position=game.medo.caixa.position+Vector3(-1.0,-.245,0); p.velocity=Vector3.ZERO
 look(game.medo.caixa.position+Vector3.UP*.3)
 await physics_frame
 check(game.medo.perto_da_caixa(),"de frente para a caixa, o Espaço abre a caixa")
 print("DEPOSITO_ESPORTES: %d passed, %d failed"%[passed,failed])
 game.queue_free(); for i in 3: await process_frame
 quit(1 if failed else 0)
