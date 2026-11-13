extends SceneTree
## Arte da cozinha amarrada à grade: cada móvel fica dentro das células % que
## cobre, os blocos cinza cobertos somem do visual (a colisão continua) e a
## porta da câmara fria ganha a folha modelada. Não prova que ficou bonito.
const CV=preload("res://capitulo1/mapa/cozinha_visual.gd")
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
 var raiz=s.get_node_or_null("CozinhaModelada")
 check(raiz!=null,"cozinha modelada montada")
 if raiz==null:
  print("COZINHA_VISUAL: %d passed, %d failed"%[passed,failed]); quit(1); return
 var caixas: Dictionary=raiz.get_meta("caixas")
 check(caixas.size()==CV.GRUPOS.size(),"os %d móveis da grade existem no modelo (%d)"%[CV.GRUPOS.size(),caixas.size()])
 var fora: Array=[]; var sem_bloco: Array=[]
 for nome in CV.GRUPOS:
  var r: Rect2i=CV.GRUPOS[nome]
  for c in range(r.position.x,r.end.x):
   for l in range(r.position.y,r.end.y):
    if g.ch(c,l)!="%": sem_bloco.append([nome,c,l])
  if not caixas.has(nome): continue
  var bb: AABB=caixas[nome]
  var a: Vector3=s.cel(r.position.x-.5,r.position.y-.5); var b: Vector3=s.cel(r.end.x-.5,r.end.y-.5)
  # Pode encostar na parede atrás (vão de 40 cm entre a célula e a parede), nunca avançar para o chão livre.
  if bb.position.x<a.x-.42 or bb.end.x>b.x+.42 or bb.position.z<a.z-.42 or bb.end.z>b.z+.42: fora.append(nome)
  # O lado livre (o que dá para célula de chão) não pode passar da borda da célula.
  for d in [[Vector2i(-1,0),a.x-bb.position.x],[Vector2i(1,0),bb.end.x-b.x],[Vector2i(0,-1),a.z-bb.position.z],[Vector2i(0,1),bb.end.z-b.z]]:
   var livre:=false
   for c in range(r.position.x,r.end.x):
    for l in range(r.position.y,r.end.y):
     var viz: Vector2i=Vector2i(c,l)+d[0]
     if not r.has_point(viz) and not g.e_parede(viz.x,viz.y) and g.ch(viz.x,viz.y)!="%": livre=true
   if livre and d[1]>.03: fora.append("%s avança %.2f m sobre o chão livre"%[nome,d[1]])
 check(sem_bloco.is_empty(),"todo móvel está sobre células da grade marcadas como bloco "+str(sem_bloco))
 check(fora.is_empty(),"nenhum móvel sai das suas células para o chão livre "+str(fora))
 # Colisão continua: cada célula coberta ainda tem sólido.
 var espaco: PhysicsDirectSpaceState3D=s.get_world_3d().direct_space_state
 var sem_colisao: Array=[]
 for nome in CV.GRUPOS:
  var r: Rect2i=CV.GRUPOS[nome]
  for c in range(r.position.x,r.end.x):
   for l in range(r.position.y,r.end.y):
    var q:=PhysicsPointQueryParameters3D.new(); q.position=s.cel(c,l,.45); q.collision_mask=1
    if espaco.intersect_point(q,1).is_empty(): sem_colisao.append(Vector2i(c,l))
 check(sem_colisao.is_empty(),"blocos cobertos pela arte continuam sólidos "+str(sem_colisao))
 var porta_ok:=false
 for d in s.doors:
  if d.title=="Câmara fria" and d.pivot.get_node_or_null("FolhaBlender")!=null: porta_ok=true
 check(porta_ok,"porta da câmara fria com a folha modelada")
 print("COZINHA_VISUAL: %d passed, %d failed"%[passed,failed])
 quit(1 if failed>0 else 0)
