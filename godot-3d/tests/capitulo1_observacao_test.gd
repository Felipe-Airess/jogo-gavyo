extends SceneTree
## Terror por observação (Felipe, 09/11): nenhum cultista até a cozinha;
## depois só 2–3 caçadores; observadores que só observam e somem; anomalias;
## silêncio honesto perto de caçador; salinha deixa de ser segura.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,m: String) -> void:
 if ok: passed+=1; print("PASS ",m)
 else: failed+=1; print("FAIL ",m)
func tick(s: float) -> void:
 for i in int(s*60): game._physics_process(1.0/60); game._process(1.0/60)
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.set_process(false); game.set_physics_process(false); game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.skip_intro(); tick(.2)
 var o=game.observacao
 o.ligar()
 var ativos: Array=game.enemies.filter(func(e): return not e.has_meta("repouso"))
 check(ativos.is_empty(),"antes da cozinha nenhum cultista no mapa")
 check(game.enemies.all(func(e): return not e.visible or e.has_meta("repouso")),"todos fora de cena e invisíveis")
 # Passos que acompanham e param quando Miguel para.
 o.clock=30.0; game.player.velocity=Vector3(0,0,1.4); o._anomalias(.1)
 check(o.seguindo>0,"anomalia: passos começam a acompanhar Miguel andando")
 game.player.velocity=Vector3.ZERO; o._seguir(.5)
 check(o.seguindo<=0,"os passos param quando Miguel para")
 # Cozinha concluída: só os caçadores voltam.
 game.cozinha.estado="feito"; game.cozinha_concluida()
 ativos=game.enemies.filter(func(e): return not e.has_meta("repouso"))
 var comuns: Array=ativos.filter(func(e): return not e.has_meta("leitor"))
 check(comuns.size()>=2 and comuns.size()<=3,"depois da cozinha só %d caçadores comuns"%comuns.size())
 check(comuns.all(func(e): return e.visible and e.position.y>-1),"caçadores nos postos, visíveis")
 # Observador: aparece fora da tela, de onde vê Miguel, e nunca agarra.
 var achou:=false
 for r in game.caminho.rotas.values():
  for i in range(0,r.size(),6):
   var pp: Vector3=r[i]
   for q in o.pontos:
    var d: float=q.distance_to(pp)
    if absf(q.y-pp.y)>1.0 or d<o.OBS_DIST.x or d>o.OBS_DIST.y: continue
    if not game.visible_between(q+Vector3.UP*1.6,pp+Vector3.UP*1.3): continue
    game.player.position=pp
    var longe: Vector3=pp-q; game.view.yaw=atan2(longe.x,longe.z)+PI; game.view.pitch=0
    game.view.update(.016); game._sync_low_camera()
    if o._na_tela(q+Vector3.UP*1.4): continue
    achou=true; break
   if achou: break
  if achou: break
 check(achou,"existe ponto plausível de observador fora da tela")
 o.estado="espera"; o.proxima=0.0; o._observador(.1)
 check(o.visivel(),"observador aparece")
 if o.visivel():
  check(not o._na_tela(o.figura.position+Vector3.UP*1.4),"observador surge fora da visão da câmera")
  check(o.figura.collision_layer==0 and not game.enemies.has(o.figura),"observador não é inimigo nem colide (nunca ataca)")
  o.ja_visto=true; o._observador(.1)
  check(not o.visivel(),"visto e fora da tela: some")
 # Silêncio honesto: caçador perto → grilos somem.
 var e=comuns[0]
 game.player.position=e.position+Vector3(6,0,0); game.medo.silencio=0.0
 o._silencio_honesto()
 check(game.medo.silencio>0,"caçador perto: o ambiente fica em silêncio")
 # Salinha deixa de ser segura.
 game.bag_found=true; game.player.position=game.school.spawn+Vector3(30,0,0); o._salinha()
 check(o.salinha_marcada and is_instance_valid(o.vela),"depois da bolsa: vela e pena na salinha")
 # Checkpoint (salvo depois da cozinha) mantém a regra.
 game._snapshot()
 game.restore_checkpoint()
 var depois: Array=game.enemies.filter(func(x): return not x.has_meta("repouso") and not x.has_meta("leitor"))
 check(depois.size()==comuns.size(),"checkpoint mantém só os caçadores")
 print("CAPITULO1_OBSERVACAO: %d passed, %d failed"%[passed,failed])
 game.queue_free()
 for i in 3: await process_frame
 quit(1 if failed else 0)
