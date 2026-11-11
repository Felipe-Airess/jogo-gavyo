extends SceneTree
## Mede o padrão da morte por punhalada (docs/PADRAO-ANIMACAO-MORTE.md) nos
## dois corpos, quadro a quadro, pelo caminho real do jogo (morte_direta).
## Nenhum teste escreve pose de osso; só lê.
const DT:=1.0/30
var passed:=0
var failed:=0
var game: Node3D
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1; print("PASS ",label)
 else: failed+=1; print("FAIL ",label)

func cotovelo(c,lado: String) -> float:
 var u: Vector3=c.bone_point(lado+"LowerArm")-c.bone_point(lado+"UpperArm")
 var f: Vector3=c.bone_point(lado+"Hand")-c.bone_point(lado+"LowerArm")
 return rad_to_deg(u.angle_to(f))

func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.qa_mode=true
 for i in 3: await physics_frame
 game.begin(); game.skip_intro(); game.celular.fechar()
 game.set_process(false); game.set_physics_process(false)
 var p=game.player; p.position=game.school.cel(69,20); p.dead=true
 game.morte_direta(null)
 var m=game.morte; var c=m.assassino
 var M=m.get_script()
 var tronco:=["Neck","UpperChest","Chest","Spine"]
 var ponta_min:=9.0; var t_ponta:=0.0
 var corpo_min:=9.0; var t_corpo:=0.0
 var cabeca_min:=9.0
 var cot_min:=999.0; var cot_max:=0.0; var cot_golpe:=999.0
 var maos_max:=0.0
 var reacao_t:=-1.0
 var t_peito:=-1.0; var t_maos:=-1.0
 var peito0:=Vector3.ZERO; var mao_alto:=-9.0
 var calib:=""
 var pos0: Vector3=p.position
 var desliza_antes:=0.0
 while m.ativa and m.clock<M.GOLPE:
  game._escape_tick(DT)
  var t: float=m.clock
  var L: Transform3D=c.global_transform.affine_inverse()
  # Ponta pela pose do osso (o BoneAttachment3D não atualiza no headless).
  var mao_t: Transform3D=c.rig.global_transform*c.rig.get_bone_global_pose(c.rig.find_bone("RightHand"))
  var faca_t: Transform3D=mao_t*m._punhal.get_child(0).transform
  var ponta: Vector3=faca_t*Vector3(0,.33,0)
  # 3: a lâmina entra no tronco no contato.
  if absf(t-M.CONTATO)<.2:
   for o in tronco:
    var d: float=ponta.distance_to(p.bone_point(o))
    if d<ponta_min: ponta_min=d; t_ponta=t
  # 7: fora do contato, a lâmina passa longe do crânio.
  elif t<M.CONTATO-.2: cabeca_min=minf(cabeca_min,ponta.distance_to(p.bone_point("Head")))
  # 6: cabeça e tronco fora do manto.
  for o in ["Head","Neck","UpperChest","Chest","Spine"]:
   var q: Vector3=p.bone_point(o)-c.global_position; q.y=0
   if q.length()<corpo_min: corpo_min=q.length(); t_corpo=t
  # 8: cotovelos.
  for lado in ["Right","Left"]:
   var e: float=cotovelo(c,lado)
   cot_min=minf(cot_min,e); cot_max=maxf(cot_max,e)
   if t>M.CONTATO-.27 and t<M.CONTATO+.2: cot_golpe=minf(cot_golpe,e)
  # 10: duas mãos no cabo.
  if t>M.CONTATO-.15 and t<M.CONTATO+.2:
   maos_max=maxf(maos_max,c.bone_point("RightHand").distance_to(c.bone_point("LeftHand")))
  # 3: reação no contato.
  if reacao_t<0 and String(p.motion.requested)=="novo/U_MortePunhal": reacao_t=t
  # 2: o tronco conduz (peito à frente antes das mãos descerem).
  var peito: Vector3=L*c.bone_point("UpperChest"); var mao: Vector3=L*c.bone_point("RightHand")
  if t<1.4: peito0=peito; mao_alto=maxf(mao_alto,mao.y)
  if t>1.4 and t_peito<0 and peito.z-peito0.z>.03: t_peito=t
  if t>1.4 and t_maos<0 and mao.y<mao_alto-.10: t_maos=t
  if t<M.CONTATO: desliza_antes=(p.position-pos0).length()
  if absf(t-M.CONTATO)<DT*.5:
   var hb: Basis=mao_t.basis.orthonormalized()
   var alvo: Vector3=p.bone_point("Chest")
   calib="CALIB mao_local=%s peito_miguel_local=%s lamina_local=%s dist=%.2f"%[mao.snapped(Vector3.ONE*.01),(L*alvo).snapped(Vector3.ONE*.01),(hb.inverse()*(alvo-mao_t.origin).normalized()).snapped(Vector3.ONE*.001),alvo.distance_to(mao_t.origin)]
 print(calib)
 print("MEDIDAS ponta=%.3f@%.2f corpo=%.3f@%.2f cabeca=%.2f cot=[%.0f,%.0f] cot_golpe=%.0f maos=%.2f reacao=%.2f peito=%.2f maos_descem=%.2f"%[ponta_min,t_ponta,corpo_min,t_corpo,cabeca_min,cot_min,cot_max,cot_golpe,maos_max,reacao_t,t_peito,t_maos])
 check(ponta_min<=.12,"3: a ponta do punhal entra no tronco de Miguel no contato (%.3f m)"%ponta_min)
 check(reacao_t>=0 and absf(reacao_t+M.REACAO_CLIPE-M.CONTATO)<=.1,"3: a reação de Miguel começa no contato")
 check(corpo_min>=M.RAIO_CULTISTA-.01,"6: cabeça e tronco de Miguel não entram no manto (%.2f m)"%corpo_min)
 check(cabeca_min>.08,"7: fora do contato a lâmina não atravessa a cabeça (%.2f m)"%cabeca_min)
 check(cot_min>=10 and cot_max<=152,"8: cotovelos do cultista entre 10° e 152° (%.0f–%.0f)"%[cot_min,cot_max])
 check(cot_golpe>=20,"8: no golpe o cotovelo não trava (mín %.0f°)"%cot_golpe)
 check(maos_max<=.15,"10: as duas mãos juntas no cabo no golpe (%.2f m)"%maos_max)
 check(t_peito>0 and t_maos>0 and t_peito<t_maos,"2: o tronco conduz: o peito avança antes das mãos descerem")
 var desliza_queda: float=(p.position-pos0).length()-desliza_antes
 print("DESLIZE antes=%.3f queda=%.3f"%[desliza_antes,desliza_queda])
 check(desliza_antes<=.02,"6: Miguel não desliza para trás antes do golpe (%.3f m)"%desliza_antes)
 check(desliza_queda<=.05,"6: Miguel não desliza enquanto dobra e cai (%.3f m)"%desliza_queda)
 check(p.bone_point("Hips").y-p.position.y<.4,"5: o corte só vem com Miguel no chão")
 print("CAPITULO1_MORTE: %d passed, %d failed"%[passed,failed])
 quit(1 if failed>0 else 0)
