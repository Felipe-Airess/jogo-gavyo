extends SceneTree
## Finalização "puxa pela perna" pelo caminho real do jogo: o perseguidor
## agarra, o jogador erra a seta, a cena roda e volta ao checkpoint.
## Regras em docs/PADRAO-ANIMACAO-FINALIZACAO.md. Só lê poses; não escreve osso.
const DT:=1.0/30
var passed:=0
var failed:=0
var game: Node3D
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1; print("PASS ",label)
 else: failed+=1; print("FAIL ",label)

func caixa(pos: Vector3,tamanho: Vector3) -> StaticBody3D:
 var b:=StaticBody3D.new(); b.collision_layer=1; b.position=pos
 var s:=CollisionShape3D.new(); var f:=BoxShape3D.new(); f.size=tamanho
 s.shape=f; b.add_child(s); game.add_child(b)
 return b

func joelho(c,lado: String) -> float:
 var u: Vector3=c.bone_point(lado+"LowerLeg")-c.bone_point(lado+"UpperLeg")
 var f: Vector3=c.bone_point(lado+"Foot")-c.bone_point(lado+"LowerLeg")
 return rad_to_deg(u.angle_to(f))

func dedos(c) -> Array:
 var r:=[]
 for i in c.rig.get_bone_count():
  var n: String=c.rig.get_bone_name(i)
  if "Thumb" in n or "Index" in n or "Middle" in n or "Ring" in n or "Little" in n:
   r.append(c.rig.get_bone_pose_rotation(i))
 return r

func parado(c) -> Array:
 c.play("novo/Idle"); c.motion.iniciar_seco("novo/Idle",1.0); c.animate(0.0); c.animate(.5)
 c.rig.force_update_all_bone_transforms()
 return dedos(c)

func agarra_e_erra(seguidor) -> void:
 var p=game.player
 p.dead=false; p.state="idle"; p.hidden=false; p.velocity=Vector3.ZERO
 game.sighting_seen=true; game.phase="chase"; game.action_target=null; game.escape.clear()
 seguidor.position=p.position+Vector3(0,0,-.63); seguidor.down=false; seguidor.dead=false
 game.escape_advantage_until=0.0; game.turn_cooldown=0.0
 seguidor.state="idle"; seguidor.opening=0.0
 game._grab()
 check(game.escape.active,"o perseguidor abre a sequência de fuga")
 if not game.escape.active:
  print("CAPITULO1_FINALIZACAO: abortado sem agarrão"); quit(1); return
 var errada=KEY_LEFT if game.escape.sequence[0]!=KEY_LEFT else KEY_RIGHT
 var e:=InputEventKey.new(); e.keycode=errada; e.physical_keycode=errada; e.pressed=true
 game._unhandled_input(e)

func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.skip_intro(); game.celular.fechar()
 game.set_process(false); game.set_physics_process(false)
 var p=game.player
 var F=game.finalizacao
 var M=F.get_script()
 var base:=Vector3(200,0,200)
 caixa(base+Vector3.DOWN*.05,Vector3(24,.1,24))
 for i in game.enemies.size(): game.enemies[i].position=Vector3(260+i*2,0,200)
 game.pursuer=game.spawn_actor(base+Vector3(0,0,-.6),true,true)
 var seg=game.pursuer
 check(not M.LIGADA and not F.cabe(seg),"vem desligada: o perseguidor segue com a punhalada")
 F.ligada=true   # o teste liga a cena só aqui
 p.position=base; p.face(base+Vector3.FORWARD,1.0); seg.face(base,1.0)
 await physics_frame
 await physics_frame
 var dedos_antes:=parado(p)
 var tinha_faca: bool=seg.held_knife!=null and seg.held_knife.visible
 agarra_e_erra(seg)
 check(game.morte==F and F.ativa,"pego pelo perseguidor com espaço: usa a finalização")
 check(is_equal_approx(game.escape_blackout,M.DURACAO+game.PRETO),"o preto dura o clipe mais %.1f s"%game.PRETO)
 check(seg.held_knife==null or not seg.held_knife.visible,"a faca provisória some durante a pegada")

 var juntos:=true; var pior_junto:=0.0
 var pega_min:=9.0; var pega_max:=0.0
 var joelho_max:=0.0
 var clipes_ok:=true
 var chao_min:=9.0
 var cam_ok:=true
 var preto_cedo:=false
 var origem: Vector3=F._origem
 var quadris:=[]
 while game.escape_blackout>game.PRETO+DT*.5:
  game._escape_tick(DT)
  var t: float=F.clock
  if t>=M.DURACAO: break
  p.rig.force_update_all_bone_transforms(); seg.rig.force_update_all_bone_transforms()
  pior_junto=maxf(pior_junto,p.position.distance_to(seg.position))
  juntos=juntos and p.position.distance_to(seg.position)<.001 and absf(angle_difference(p.model.rotation.y,seg.model.rotation.y))<.001
  if t>M.PEGADA+.04:
   var d: float=seg.bone_point("RightHand").distance_to(p.bone_point("RightFoot"))
   pega_min=minf(pega_min,d); pega_max=maxf(pega_max,d)
  for c in [p,seg]:
   for lado in ["Left","Right"]:
    joelho_max=maxf(joelho_max,joelho(c,lado))
    chao_min=minf(chao_min,c.bone_point(lado+"Foot").y-origem.y)
  clipes_ok=clipes_ok and String(p.motion.active_clip)=="novo/"+M.CLIPE_MIGUEL and String(seg.motion.active_clip)=="novo/"+M.CLIPE_PERSEGUIDOR
  var plano: Array=F.shot()
  cam_ok=cam_ok and plano[0].y>origem.y+.15 and plano[0].distance_to(plano[1])>.8
  preto_cedo=preto_cedo or F.preto()
  var q: Vector3=F._base.inverse()*(p.bone_point("Hips")-origem)
  quadris.append([t,q.z])
 check(quadris.size()>=155,"a cena foi medida quadro a quadro (%d quadros)"%quadris.size())
 print("MEDIDAS junto=%.4f pega=[%.3f,%.3f] joelho_max=%.0f pe_min=%.3f"%[pior_junto,pega_min,pega_max,joelho_max,chao_min])
 check(juntos,"os dois atores no mesmo ponto e com o mesmo giro em todos os quadros")
 check(clipes_ok,"cada ator toca o seu clipe até o corte, sem voltar para a locomoção")
 check(pega_max<=.16 and pega_min>=.07,"a mão direita do perseguidor não solta o tornozelo (punho a %.3f–%.3f m)"%[pega_min,pega_max])
 check(joelho_max<=150,"nenhum joelho dobra além de 150° (%.0f°)"%joelho_max)
 check(chao_min>=.0,"nenhum tornozelo passa do chão (%.3f m)"%chao_min)
 check(cam_ok,"a câmera fica acima do chão e afastada do alvo")
 check(not preto_cedo,"o preto não vem antes do fim da cena")
 var pior_trajeto:=0.0
 for item in quadris: pior_trajeto=maxf(pior_trajeto,absf(item[1]-F._miguel_z(item[0])))
 check(pior_trajeto<=.30,"a guia da câmera acompanha o quadril de Miguel (erro %.2f m)"%pior_trajeto)
 check(quadris[-1][1]<-1.3,"Miguel termina arrastado para trás (z=%.2f)"%quadris[-1][1])

 game._physics_process(maxf(0.0,game.escape_blackout-game.PRETO)+.01); game.hud.update(0)
 check(game.hud.escape_black.visible,"depois da cena, tela preta")
 game._physics_process(game.PRETO+.05)
 check(not p.dead and game.escape_blackout==0 and not F.ativa,"volta ao checkpoint")
 check(not tinha_faca or (is_instance_valid(seg) and seg.held_knife.visible) or not is_instance_valid(seg),"a faca provisória volta depois da cena")
 var dedos_depois:=parado(p)
 var pior_dedo:=0.0
 for i in dedos_antes.size(): pior_dedo=maxf(pior_dedo,rad_to_deg(dedos_antes[i].angle_to(dedos_depois[i])))
 check(dedos_antes.size()>0 and pior_dedo<2.0,"os dedos de Miguel voltam ao normal (%d ossos, pior %.2f°)"%[dedos_antes.size(),pior_dedo])

 # Pulo da cena.
 if not is_instance_valid(game.pursuer): game.pursuer=game.spawn_actor(base,true,true)
 seg=game.pursuer
 p.position=base; seg.position=base+Vector3(0,0,-.6)
 await physics_frame
 agarra_e_erra(seg)
 game._escape_tick(DT)
 # Chama pular() direto: no game.gd, o "if escape_blackout>0: return" de
 # _unhandled_input vem antes do trecho do [Espaço] (já era assim antes).
 F.pular(); game.escape_blackout=minf(game.escape_blackout,game.PRETO)
 check(game.morte==F and F.preto(),"pular() leva direto para o preto")
 game._physics_process(game.PRETO+.05)

 # Sem espaço: cercado por paredes, cai na punhalada.
 if not is_instance_valid(game.pursuer): game.pursuer=game.spawn_actor(base,true,true)
 seg=game.pursuer
 var cela:=Vector3(200,0,230)
 caixa(cela+Vector3.DOWN*.05,Vector3(10,.1,10))
 for lado in [Vector3(1.3,1,0),Vector3(-1.3,1,0),Vector3(0,1,1.3),Vector3(0,1,-1.3)]:
  caixa(cela+lado,Vector3(.2,2,2.8) if lado.x!=0 else Vector3(2.8,2,.2))
 p.position=cela; seg.position=cela+Vector3(0,0,-.6)
 await physics_frame
 await physics_frame
 agarra_e_erra(seg)
 check(game.morte==game.punhalada and game.punhalada.ativa,"sem espaço para os dois corpos: punhalada")
 check(is_equal_approx(game.escape_blackout,game.MORTE_CENA+game.PRETO),"a punhalada mantém o tempo dela")
 game.punhalada.terminar()

 # No mapa real: em quantos pontos do térreo a finalização cabe.
 var total:=0; var cabe:=0
 seg.collision_layer=2
 for col in range(2,100,3):
  for lin in range(2,100,3):
   var ponto: Vector3=game.school.cel(col,lin)
   var teto:=PhysicsRayQueryParameters3D.create(ponto+Vector3.UP*.8,ponto+Vector3.DOWN*.5,1)
   if game.get_world_3d().direct_space_state.intersect_ray(teto).is_empty(): continue
   var esfera:=SphereShape3D.new(); esfera.radius=.3
   var q:=PhysicsShapeQueryParameters3D.new(); q.shape=esfera; q.collision_mask=1
   q.transform=Transform3D(Basis.IDENTITY,ponto+Vector3.UP*.8)
   if not game.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): continue
   total+=1
   p.position=ponto; seg.position=ponto+Vector3(0,0,-.6)
   if F.cabe(seg): cabe+=1
 print("MAPA cabe em %d de %d pontos amostrados com piso"%[cabe,total])
 check(total>50 and cabe>total/4,"há espaço para a finalização em boa parte do mapa (%d/%d)"%[cabe,total])
 print("CAPITULO1_FINALIZACAO: %d passed, %d failed"%[passed,failed])
 quit(1 if failed>0 else 0)
