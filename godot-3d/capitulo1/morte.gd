extends RefCounted
## Morte (Felipe, formulários 8–9): golpe de punhal ritual explícito e, em
## seguida, Miguel sendo levado para o ritual; depois o GAME OVER no celular.
## Animações do Uthana geradas por Felipe (10/11): U_CultistaPunhal,
## U_MortePunhal, U_CultistaArrasta, U_Arrastado. Pulável com [Espaço].
## Só posiciona atores, toca clipes e enquadra; nunca escreve pose de osso.

## Segue docs/PADRAO-ANIMACAO-MORTE.md (medido em tests/capitulo1_morte_test.gd).
## O golpe do cultista foi refeito no Blender (tools/blender/punhalada.py): o
## tronco conduz, as duas mãos descem juntas e a lâmina entra de frente.
## U_MortePunhal (Uthana) leva as mãos à barriga em 0,45 s do clipe: por isso
## a reação de Miguel começa exatamente no contato.
const CONTATO:=2.13       # contato medido no jogo (f63 do clipe editado)
const REACAO_CLIPE:=.45   # ponto do U_MortePunhal em que ele leva as mãos à ferida
const ATRASO_MIGUEL:=CONTATO-REACAO_CLIPE
const GOLPE:=ATRASO_MIGUEL+3.3   # corte só com Miguel de bruços no chão
const DISTANCIA:=.62      # quadril a quadril: sem empurrar Miguel antes do golpe (medido)
## Clipe do Miguel editado no rig do Blender (tools/blender/cena_punhalada.py):
## as mãos cobrem a ferida quando a lâmina sai (antes seguravam a barriga, 24 cm
## longe de onde o punhal entrou). O U_MortePunhal original fica na biblioteca.
const CLIPE_MIGUEL:="U_MortePunhalMaos"
## Clipe do cultista com o recuo em dois passos (pés plantados pelo IK do rig).
## O ator faz a mesma curva da raiz da cena do Blender: recua RECUO metros
## entre os quadros 68 e 98, suave (smoothstep).
const CLIPE_CULTISTA:="U_CultistaPunhalRecuo"
const RECUO:=.45
const RECUO_INICIO:=68.0/30.0
const RECUO_DUR:=1.0
## Direção da lâmina no espaço do osso RightHand: da mão ao peito de Miguel em
## pé no quadro do golpe (medido no jogo; não chutado).
const LAMINA_LOCAL:=Vector3(-.451,.645,-.617)
const CORTE:=.25          # corte seco para preto
const ARRASTO:=2.8        # sendo arrastado
const DURACAO:=GOLPE+CORTE+ARRASTO
const VEL_ARRASTO:=.55

var game: Node3D
var ativa:=false
var clock:=0.0
var assassino: CharacterBody3D
var temporario:=false     # cultista criado só para a cena
var _salvo: Dictionary={}
var _dir: Vector3
var _punhal: Node3D
var _miguel_caiu:=false
var _recuado:=0.0
var _para:=Vector3.FORWARD

func setup(owner_game: Node3D) -> void:
 game=owner_game

func iniciar(quem: CharacterBody3D) -> void:
 var p=game.player
 ativa=true; clock=0.0
 game.hud.say("",0.0)
 assassino=quem if is_instance_valid(quem) else _cultista_temporario()
 temporario=not is_instance_valid(quem)
 var a=assassino
 _salvo={"pos":a.position,"vis":a.visible,"layer":a.collision_layer}
 a.visible=true; a.collision_layer=0
 if a.warning: a.warning.visible=false
 # Frente a frente, perto: ele crava o punhal, Miguel desaba.
 var para: Vector3=p.position-a.position; para.y=0
 if para.length()<.1: para=-p.facing
 para=para.normalized()
 _para=para
 a.position=p.position-para*DISTANCIA; a.velocity=Vector3.ZERO
 a.face(p.position,1.0); p.face(a.position,1.0)
 a.motion.iniciar_seco("novo/"+CLIPE_CULTISTA,1.0)  # entra num corte de câmera
 _miguel_caiu=false; _recuado=0.0
 # Antecipação: Miguel paralisado, em pé, de frente (U_Encurralado é
 # agachado e o fazia levantar antes do golpe).
 p.play("novo/Idle")
 if a.held_knife==null:
  var preso=BoneAttachment3D.new(); preso.bone_name="RightHand"; a.rig.add_child(preso)
  var faca: Node3D=a._knife(); faca.quaternion=Quaternion(Vector3.UP,LAMINA_LOCAL.normalized()); preso.add_child(faca)
  # O rig do cultista é escalado (~1,95): o punhal fica no tamanho real.
  faca.scale=Vector3.ONE/maxf(.01,a.rig.global_transform.basis.get_scale().x)
  _punhal=preso
 # Para onde ele leva Miguel: o pátio do ritual.
 _dir=game.school.ritual_center-p.position; _dir.y=0
 _dir=_dir.normalized() if _dir.length()>.1 else para
 game.sound.emit_at("impacto_madeira",p.position+Vector3.UP,-2)

func _cultista_temporario() -> CharacterBody3D:
 var c=game.PERSON.new(); c.cinematic_friend=true
 game.add_child(c); c.setup(game,game.player.position+Vector3(0,0,-.75),true)
 c.collision_layer=0; c.collision_mask=0
 for area in c.hurt_areas: area.collision_layer=0; area.collision_mask=0
 return c

func em_contato() -> bool:
 return ativa and clock>=CONTATO-.05 and clock<CONTATO+.3

func preto() -> bool:
 return ativa and clock>=GOLPE and clock<GOLPE+CORTE

func tick(dt: float) -> void:
 if not ativa: return
 clock+=dt
 var p=game.player; var a=assassino
 if not _miguel_caiu and clock>=ATRASO_MIGUEL:
  _miguel_caiu=true; p.start_action("novo/"+CLIPE_MIGUEL,1.0)
 if clock>=GOLPE and clock-dt<GOLPE+CORTE and clock>=GOLPE+CORTE:
  pass
 if clock>=GOLPE+CORTE and p.motion.requested!="novo/U_Arrastado":
  # Depois do corte: ele arrasta Miguel pelos pulsos, andando de costas.
  a.face(a.position-_dir,1.0)
  p.face(p.position+_dir,1.0)
  a.position=p.position+_dir*1.25
  a.start_action("novo/U_CultistaArrasta")
  p.start_action("novo/U_Arrastado")
 if clock>=RECUO_INICIO-.05 and clock<GOLPE:
  var k: float=clampf((clock-RECUO_INICIO)/RECUO_DUR,0,1); k=k*k*(3-2*k)
  a.position-=_para*(RECUO*k-_recuado); _recuado=RECUO*k
 if clock<GOLPE: _sem_atravessar(p,a)
 if clock>=GOLPE+CORTE:
  var passo: Vector3=_dir*VEL_ARRASTO*dt
  p.position+=passo; a.position+=passo
  if int(clock*2.0)!=int((clock-dt)*2.0): game.sound.emit_at("roupa",p.position,-6)
 if is_instance_valid(a): a.animate(dt)

## Regra dos dois corpos: cabeça e tronco de Miguel nunca entram no volume do
## cultista (manto ~ cilindro de 0,32 m em volta do eixo dele). Se o clipe
## curva Miguel para a frente, o ator inteiro recua; nenhum osso é escrito.
const RAIO_CULTISTA:=.32
func _sem_atravessar(p: CharacterBody3D,a: CharacterBody3D) -> void:
 var eixo: Vector3=a.global_position; var pior:=0.0; var dir:=Vector3.ZERO
 for osso in ["Head","Neck","UpperChest","Chest","Spine"]:
  var q: Vector3=p.bone_point(osso)-eixo; q.y=0
  var falta: float=RAIO_CULTISTA-q.length()
  if falta>pior: pior=falta; dir=q.normalized() if q.length()>.01 else (p.global_position-eixo).normalized()
 if pior>0: p.position+=Vector3(dir.x,0,dir.z)*pior

func pular() -> void:
 if ativa and clock<DURACAO: clock=DURACAO

func terminar() -> void:
 if not ativa: return
 ativa=false
 if is_instance_valid(_punhal): _punhal.queue_free()
 _punhal=null
 if temporario and is_instance_valid(assassino): assassino.queue_free()
 elif is_instance_valid(assassino) and not _salvo.is_empty():
  assassino.position=_salvo["pos"]; assassino.visible=_salvo["vis"]; assassino.collision_layer=_salvo["layer"]
 assassino=null

## Enquadramento: [posição, alvo, fov].
func shot() -> Array:
 var p=game.player
 var a=assassino if is_instance_valid(assassino) else p
 var meio: Vector3=(p.position+a.position)*.5
 var eixo: Vector3=a.position-p.position; eixo.y=0
 eixo=eixo.normalized() if eixo.length()>.05 else Vector3.FORWARD
 var lado: Vector3=eixo.cross(Vector3.UP).normalized()
 if clock<1.7:
  # Antecipação: lateral aberto, os dois inteiros, o punhal subindo.
  return [meio+lado*2.6+Vector3.UP*1.35,meio+Vector3.UP*1.15,48.0]
 if clock<CONTATO+.45:
  # Golpe: reverso por cima do ombro do cultista; rosto e peito de Miguel e o
  # punhal entrando (por trás de Miguel o próprio corpo dele escondia a lâmina).
  return [a.position+eixo*.25+lado*1.55+Vector3.UP*1.5,(p.position*.7+a.position*.3)+Vector3.UP*1.15,50.0]
 if clock<GOLPE:
  # Queda: lateral baixo aberto; Miguel dobra, ajoelha e cai de bruços.
  return [meio+lado*2.8-eixo*.3+Vector3.UP*.95,p.position+Vector3.UP*.6,52.0]
 # Arrastado: câmera baixa à frente, o cultista vindo de costas.
 return [a.position+_dir*2.2+lado*.9+Vector3.UP*.6,(p.position+a.position)*.5+Vector3.UP*.4,50.0]
