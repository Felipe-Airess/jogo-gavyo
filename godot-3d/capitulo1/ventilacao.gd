extends RefCounted
## Ventilações (decisão de Felipe, 05/11/2026): atalho rastejando por um duto
## curto de uma sala para outra, totalmente seguro (ninguém vê nem entra).
## A primeira saída da ventilação marcada tem o jumpscare do rosto na grade:
## só susto, sem perigo.
## [PROVISÓRIO: rastejar usa o agachado até chegar "Crawling" do Mixamo.]
## Só posiciona atores e câmera; nunca escreve pose de osso.

## [sala A, sala B, susto na primeira saída]
const DUTOS:=[
 ["Materiais de esportes","Estoque da cozinha",true],
 ["Laboratório Informática 2","Laboratório de hardware",false],
]
const ENTRAR:=.55
const ESCURECER:=.35
const VELOCIDADE_DUTO:=1.3
const SUSTO:=1.1

var game: Node3D
var grades: Array=[]          # {pos, normal, par, susto, no}
var estado:=""                # "" · entrando · dentro · susto · saindo
var clock:=0.0
var de: Dictionary={}
var para: Dictionary={}
var duracao:=3.0
var susto_usado:=false        # vale para a sessão: o susto não se repete
var rosto: CharacterBody3D
var luz_rosto: OmniLight3D
var _som:=0.0

func setup(owner_game: Node3D) -> void:
 game=owner_game
 var s=game.school
 for d in DUTOS:
  if not s.rooms.has(d[0]) or not s.rooms.has(d[1]):
   push_warning("Ventilação: sala ausente "+str(d)); continue
  var a=_grade(s.rooms[d[0]],s.rooms[d[1]])
  var b=_grade(s.rooms[d[1]],s.rooms[d[0]])
  a["par"]=b; b["par"]=a
  a["susto"]=false; b["susto"]=d[2]  # o susto é ao sair do lado B
  a["nome"]=d[0]; b["nome"]=d[1]
  grades.append(a); grades.append(b)
 _montar_tunel()

## Grade na parede da sala voltada para a outra sala, a 35 cm do chão.
func _grade(sala: Dictionary,outra: Dictionary) -> Dictionary:
 var s=game.school
 var rect: Rect2=sala["rect"]
 var dir: Vector3=outra["center"]-sala["center"]; dir.y=0
 var eixo:=Vector3(signf(dir.x),0,0) if absf(dir.x)>absf(dir.z) else Vector3(0,0,signf(dir.z))
 var centro: Vector3=sala["center"]
 var meio: float
 var pos: Vector3
 if eixo.x!=0:
  meio=(rect.end.x if eixo.x>0 else rect.position.x)+s.ORIGEM.x
  pos=Vector3(meio-eixo.x*.12,sala["floor"]+.45,centro.z)
 else:
  meio=(rect.end.y if eixo.z>0 else rect.position.y)+s.ORIGEM.z
  pos=Vector3(centro.x,sala["floor"]+.45,meio-eixo.z*.12)
 var no=Node3D.new(); no.position=pos; no.rotation.y=atan2(eixo.x,eixo.z); s.add_child(no)
 var fundo=MeshInstance3D.new(); var m=BoxMesh.new(); m.size=Vector3(.9,.6,.04); fundo.mesh=m
 var preto=StandardMaterial3D.new(); preto.albedo_color=Color(.02,.02,.025); fundo.material_override=preto
 no.add_child(fundo)
 var metal=StandardMaterial3D.new(); metal.albedo_color=Color(.62,.64,.66); metal.metallic=.4
 metal.emission_enabled=true; metal.emission=Color(.12,.13,.14) # lê no escuro
 for i in 7:
  var barra=MeshInstance3D.new(); var bm=BoxMesh.new(); bm.size=Vector3(.03,.56,.03); barra.mesh=bm
  barra.material_override=metal; barra.position=Vector3(-.36+i*.12,0,-.03); no.add_child(barra)
 # Moldura clara em volta da grade.
 for borda in [[Vector3(1.0,.06,.05),Vector3(0,.33,-.02)],[Vector3(1.0,.06,.05),Vector3(0,-.33,-.02)],[Vector3(.06,.72,.05),Vector3(-.5,0,-.02)],[Vector3(.06,.72,.05),Vector3(.5,0,-.02)]]:
  var b2=MeshInstance3D.new(); var bm2=BoxMesh.new(); bm2.size=borda[0]; b2.mesh=bm2; b2.material_override=metal; b2.position=borda[1]; no.add_child(b2)
 return {"pos":pos,"normal":-eixo,"no":no}

## Interior do duto (Felipe, 10/11: "fazer a transição dele dentro do duto").
## Um túnel de metal fora do mapa (abaixo dele): Miguel rasteja por dentro com
## a câmera atrás; os sons continuam saindo do caminho real entre as salas.
const TUNEL_ORIGEM:=Vector3(0,60,-200)   # longe do mapa, acima da neblina rasteira
const TUNEL_LARGURA:=.95
const TUNEL_ALTURA:=.75
const TUNEL_COMPRIMENTO:=9.0
var tunel: Node3D
var _real:=Vector3.ZERO      # posição no mundo (entre as duas salas)
func _montar_tunel() -> void:
 tunel=Node3D.new(); tunel.name="InteriorDoDuto"; game.add_child(tunel)
 tunel.position=TUNEL_ORIGEM
 var chapa:=StandardMaterial3D.new(); chapa.albedo_color=Color(.30,.32,.33); chapa.metallic=.5; chapa.roughness=.55
 var sujo:=StandardMaterial3D.new(); sujo.albedo_color=Color(.13,.12,.10); sujo.roughness=1.0
 var L:=TUNEL_COMPRIMENTO; var w:=TUNEL_LARGURA; var h:=TUNEL_ALTURA
 for parte in [[Vector3(w,.03,L),Vector3(0,-.015,L*.5),sujo],[Vector3(w,.03,L),Vector3(0,h+.015,L*.5),chapa],
  [Vector3(.03,h,L),Vector3(-w*.5-.015,h*.5,L*.5),chapa],[Vector3(.03,h,L),Vector3(w*.5+.015,h*.5,L*.5),chapa]]:
  _peca(parte[0],parte[1],parte[2])
 # Emendas das chapas a cada 1,2 m (dão leitura de movimento).
 var z:=.6
 while z<L:
  for e in [[Vector3(w+.02,.02,.04),Vector3(0,h-.005,z)],[Vector3(.02,h,.04),Vector3(-w*.5+.005,h*.5,z)],[Vector3(.02,h,.04),Vector3(w*.5-.005,h*.5,z)]]:
   _peca(e[0],e[1],chapa)
  z+=1.2
 # Frestas de luz no teto (grades de outras salas) e poeira no chão.
 var fresta:=StandardMaterial3D.new(); fresta.albedo_color=Color(.9,.9,.8); fresta.emission_enabled=true
 fresta.emission=Color(.8,.85,1.0); fresta.emission_energy_multiplier=1.5
 for zf in [2.0,5.0,7.6]:
  for i in 4: _peca(Vector3(.5,.005,.03),Vector3(0,h-.002,zf+i*.07),fresta)
  var luz:=OmniLight3D.new(); luz.light_color=Color(.7,.78,1.0); luz.light_energy=.9; luz.omni_range=2.2
  luz.shadow_enabled=false; tunel.add_child(luz); luz.position=Vector3(0,h-.1,zf+.1)
 for pz in [1.3,3.4,6.1]: _peca(Vector3(.3,.01,.25),Vector3(.15 if int(pz)%2==0 else -.18,.006,pz),sujo)
 # Grade de saída no fim, com luz atrás.
 for i in 7: _peca(Vector3(.03,h-.08,.03),Vector3(-.36+i*.12,h*.5,L-.05),chapa)
 var saida:=OmniLight3D.new(); saida.light_color=Color(1,.9,.7); saida.light_energy=1.4; saida.omni_range=2.5
 saida.shadow_enabled=false; tunel.add_child(saida); saida.position=Vector3(0,h*.5,L+.3)
 tunel.visible=false
func _peca(tam: Vector3,pos: Vector3,m: Material) -> void:
 var mi:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=tam; mi.mesh=bm; mi.material_override=m
 mi.position=pos; mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; tunel.add_child(mi)

func perto() -> Dictionary:
 if estado!="": return {}
 for g in grades:
  if game._near_looking(g["pos"],1.4): return g
 return {}

func texto() -> String:
 var g=perto()
 return "" if g.is_empty() else "[Espaço] Entrar na ventilação · leva a "+String(g["par"]["nome"])

func tentar_entrar() -> bool:
 var g=perto()
 if g.is_empty(): return false
 de=g; para=g["par"]; estado="entrando"; clock=0.0
 duracao=clampf(Vector2(de["pos"].x-para["pos"].x,de["pos"].z-para["pos"].z).length()/VELOCIDADE_DUTO,2.5,6.0)
 var p=game.player
 p.velocity=Vector3.ZERO; p.crouched=true; p.state="intro"
 game.phase="duto"
 return true

## Só um piscar ao passar pela grade (entrando e saindo); o resto é visto.
func preto() -> bool:
 return (estado=="entrando" and clock>ENTRAR) or (estado=="dentro" and clock<.12) or (estado=="saindo" and clock<ESCURECER)

func tick(dt: float) -> void:
 clock+=dt
 var p=game.player
 if estado=="entrando":
  # Já abaixado: rasteja até a grade (antes chegava em pé e atravessava a parede).
  var alvo: Vector3=de["pos"]+de["normal"]*.75; alvo.y=p.position.y
  p.position=p.position.lerp(alvo,minf(1.0,dt*4.0)); p.face(de["pos"],1.0)
  p.start_action("novo/U_Rastejar")
  if clock>=ENTRAR+ESCURECER:
   estado="dentro"; clock=0.0
   p.hidden=true
   _real=p.position; tunel.visible=true
 elif estado=="dentro":
  _som-=dt
  var u: float=clampf(clock/duracao,0,1)
  # No mundo: o caminho real entre as salas (sons, IA). Na tela: o túnel.
  _real=de["pos"].lerp(para["pos"],u)*Vector3(1,0,1)+Vector3.UP*de["pos"].y
  if _som<=0: _som=.55; game.sound.emit_at("roupa",_real,-14)
  p.position=TUNEL_ORIGEM+Vector3(0,0,.4+u*(TUNEL_COMPRIMENTO-1.0))
  p.face(p.position+Vector3(0,0,1),1.0)
  p.start_action("novo/U_Rastejar")
  # Antes do rosto: o ambiente some no fim do duto.
  if para["susto"] and not susto_usado and clock>duracao-1.6 and game.medo!=null: game.medo.silenciar(.15)
  if clock>=duracao:
   tunel.visible=false
   p.position=Vector3(para["pos"].x,para["pos"].y-.45,para["pos"].z)+para["normal"]*.6
   if para["susto"] and not susto_usado: _iniciar_susto()
   else: estado="saindo"; clock=0.0; _sair()
 elif estado=="susto":
  if is_instance_valid(rosto):
   rosto.face(para["pos"],1.0); rosto.play("guarda"); rosto.animate(dt)
  if clock>=SUSTO:
   if is_instance_valid(rosto): rosto.visible=false
   if is_instance_valid(luz_rosto): luz_rosto.visible=false
   estado="saindo"; clock=0.0; _sair()
 elif estado=="saindo":
  if clock<ESCURECER+.15: p.start_action("novo/U_Rastejar")   # sai rastejando
  else: p.play("guarda")
  if clock>=ESCURECER+.4:
   estado=""; p.state="idle"; game.phase="investigate"
 p.animate(dt)

func _sair() -> void:
 var p=game.player
 if is_instance_valid(tunel): tunel.visible=false
 p.hidden=false; p.model.visible=true
 p.face(p.position+para["normal"],1.0)
 game.view.yaw=atan2(-para["normal"].x,-para["normal"].z)

## Rosto do lado de fora da grade, olhando para dentro, de baixo para cima.
func _iniciar_susto() -> void:
 susto_usado=true; estado="susto"; clock=0.0
 var fora: Vector3=Vector3(para["pos"].x,para["pos"].y-.45,para["pos"].z)+para["normal"]*.55
 if not is_instance_valid(rosto):
  rosto=game.PERSON.new(); rosto.cinematic_friend=true
  game.add_child(rosto); rosto.setup(game,fora,true)
  rosto.collision_layer=0; rosto.collision_mask=0
  for area in rosto.hurt_areas: area.collision_layer=0; area.collision_mask=0
  if rosto.warning: rosto.warning.visible=false
  luz_rosto=OmniLight3D.new(); luz_rosto.light_color=Color(.7,.78,1.0); luz_rosto.light_energy=2.2
  luz_rosto.omni_range=2.5; luz_rosto.shadow_enabled=false; game.add_child(luz_rosto)
 rosto.position=fora; rosto.visible=true; rosto.face(para["pos"],1.0)
 luz_rosto.global_position=para["pos"]+Vector3.UP*.2; luz_rosto.visible=true
 game.sound.emit_at("grito",fora+Vector3.UP*1.6,-2)
 if game.medo!=null: game.medo.susto(1.0)
 else: game.view.trauma=maxf(game.view.trauma,.6)

## Enquadramento: [posição, alvo, fov].
func shot() -> Array:
 var p=game.player
 if estado=="susto" and is_instance_valid(rosto):
  # Por dentro da grade, olhando para fora e para cima: o rosto encostado.
  var olho: Vector3=para["pos"]-para["normal"]*.25
  return [olho,rosto.bone_point("Head"),62.0]
 if estado=="dentro":
  # Dentro do túnel: atrás e um pouco acima, olhando para a frente.
  return [p.position+Vector3(0,.55,-1.15),p.position+Vector3(0,.2,1.6),66.0]
 var g: Dictionary=para if estado=="saindo" else de
 return [p.position-g["normal"]*-1.6+Vector3.UP*1.3,p.position+Vector3.UP*.5,58.0]
