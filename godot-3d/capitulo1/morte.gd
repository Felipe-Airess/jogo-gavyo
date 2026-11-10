extends RefCounted
## Morte (Felipe, formulários 8–9): golpe de punhal ritual explícito e, em
## seguida, Miguel sendo levado para o ritual; depois o GAME OVER no celular.
## Animações do Uthana geradas por Felipe (10/11): U_CultistaPunhal,
## U_MortePunhal, U_CultistaArrasta, U_Arrastado. Pulável com [Espaço].
## Só posiciona atores, toca clipes e enquadra; nunca escreve pose de osso.

const GOLPE:=1.75         # punhalada e queda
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
 a.position=p.position-para*.75; a.velocity=Vector3.ZERO
 a.face(p.position,1.0); p.face(a.position,1.0)
 a.start_action("novo/U_CultistaPunhal",1.0)
 p.start_action("novo/U_MortePunhal",1.0)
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

func preto() -> bool:
 return ativa and clock>=GOLPE and clock<GOLPE+CORTE

func tick(dt: float) -> void:
 if not ativa: return
 clock+=dt
 var p=game.player; var a=assassino
 if clock>=GOLPE and clock-dt<GOLPE+CORTE and clock>=GOLPE+CORTE:
  pass
 if clock>=GOLPE+CORTE and p.motion.requested!="novo/U_Arrastado":
  # Depois do corte: ele arrasta Miguel pelos pulsos, andando de costas.
  a.face(a.position-_dir,1.0)
  p.face(p.position+_dir,1.0)
  a.position=p.position+_dir*1.25
  a.start_action("novo/U_CultistaArrasta")
  p.start_action("novo/U_Arrastado")
 if clock>=GOLPE+CORTE:
  var passo: Vector3=_dir*VEL_ARRASTO*dt
  p.position+=passo; a.position+=passo
  if int(clock*2.0)!=int((clock-dt)*2.0): game.sound.emit_at("roupa",p.position,-6)
 if is_instance_valid(a): a.animate(dt)

func pular() -> void:
 if ativa and clock<DURACAO: clock=DURACAO

func terminar() -> void:
 if not ativa: return
 ativa=false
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
 if clock<GOLPE*.45:
  # Close lateral no golpe.
  return [meio+lado*2.5+Vector3.UP*1.35,meio+Vector3.UP*1.05,48.0]
 if clock<GOLPE:
  # Baixo: Miguel desabando.
  return [p.position+lado*2.3-eixo*.9+Vector3.UP*.7,p.position+Vector3.UP*.75,52.0]
 # Arrastado: câmera baixa à frente, o cultista vindo de costas.
 return [a.position+_dir*2.2+lado*.9+Vector3.UP*.6,(p.position+a.position)*.5+Vector3.UP*.4,50.0]
