extends RefCounted
## Finalização do perseguidor (Felipe, 30/11): "puxa pela perna". Miguel foge,
## o perseguidor agarra o tornozelo, ele cai, tenta se segurar no chão e é
## arrastado para trás. Corte para o preto e GAME OVER.
## Os dois clipes (tools/blender/finalizacao_puxa.py) foram feitos juntos, na
## mesma origem: o contato só bate se os dois atores ficarem no MESMO ponto, com
## o MESMO giro, e começarem no mesmo quadro. Mesma interface de morte.gd.
## Só posiciona atores, toca clipes e enquadra; nunca escreve pose de osso.
## Segue docs/PADRAO-ANIMACAO-FINALIZACAO.md.

## Desligada até Felipe colocar a cena em uso: troque para true. Desligada, o
## perseguidor continua usando a punhalada.
const LIGADA:=false
var ligada:=LIGADA
const CLIPE_MIGUEL:="F_MiguelPuxado"
const CLIPE_PERSEGUIDOR:="F_PerseguidorPuxa"
## O corte vem um pouco antes do fim do clipe (5,50 s): no fim o controlador
## voltaria sozinho para a locomoção e Miguel levantaria.
const DURACAO:=5.45
const PEGADA:=14.0/30.0
const QUEDA:=26.0/30.0
## Onde o quadril de Miguel está no quadro 0, em relação à origem das cenas.
const INICIO_MIGUEL:=-.75
## Faixa de chão ocupada pelos dois corpos durante o clipe inteiro, no espaço
## da origem (+Z = para onde Miguel foge). Medida nas malhas, com folga.
const CAIXA_MIN:=Vector3(-.62,.25,-3.28)
const CAIXA_MAX:=Vector3(.76,1.70,1.76)
## Quadril de Miguel ao longo do clipe: [segundos, z]. Só guia a câmera.
const TRAJETO:=[[0.0,-.75],[.47,.64],[1.33,.80],[2.33,.41],[3.33,-.10],[4.33,-.64],[5.5,-1.59]]

var game: Node3D
var ativa:=false
var clock:=0.0
var assassino: CharacterBody3D
var _origem:=Vector3.ZERO
var _base:=Basis.IDENTITY
var _lado:=1.0
var _salvo: Dictionary={}
var _faca_visivel:=true

func setup(owner_game: Node3D) -> void:
 game=owner_game

## Só o perseguidor, e só onde os dois corpos cabem sem atravessar parede.
## Se não couber, quem chama usa a punhalada.
func cabe(quem: CharacterBody3D) -> bool:
 if not ligada or not is_instance_valid(quem) or not bool(quem.get("pursuer")): return false
 var p=game.player
 var fuga: Vector3=p.position-quem.position; fuga.y=0
 if fuga.length()<.1: fuga=p.facing
 var yaw:=atan2(fuga.x,fuga.z)
 # Primeiro o rumo real da fuga e Miguel parado; depois gira e desloca o menos
 # possível. A cena entra num corte de câmera, então o ajuste não aparece.
 for passo in [0.0,.5,-.5,1.0,-1.0,1.5,-1.5]:
  for graus in [0,20,-20,45,-45,70,-70,90,-90,120,-120,150,-150,180]:
   var base:=Basis(Vector3.UP,yaw+deg_to_rad(graus))
   var inicio: Vector3=p.position+base.z*passo
   var origem: Vector3=inicio-base*Vector3(0,0,INICIO_MIGUEL)
   if absf(passo)>.01 and not _livre_entre(p.position,inicio): continue
   if _faixa_livre(origem,base):
    _origem=origem; _base=base
    return true
 return false

func _excluir() -> Array[RID]:
 var r: Array[RID]=[game.player.get_rid()]
 for e in game.enemies: r.append(e.get_rid())
 if is_instance_valid(game.pursuer): r.append(game.pursuer.get_rid())
 return r

func _raio(de: Vector3,ate: Vector3) -> Dictionary:
 var q:=PhysicsRayQueryParameters3D.create(de,ate,1,_excluir())
 return game.get_world_3d().direct_space_state.intersect_ray(q)

func _livre_entre(de: Vector3,ate: Vector3) -> bool:
 return _raio(de+Vector3.UP*.8,ate+Vector3.UP*.8).is_empty()

func _faixa_livre(origem: Vector3,base: Basis) -> bool:
 var caixa:=BoxShape3D.new(); caixa.size=CAIXA_MAX-CAIXA_MIN
 var q:=PhysicsShapeQueryParameters3D.new()
 q.shape=caixa; q.collision_mask=1; q.exclude=_excluir()
 q.transform=Transform3D(base,origem+base*((CAIXA_MIN+CAIXA_MAX)*.5))
 if not game.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty(): return false
 # O clipe foi feito em piso plano: sem degrau, vão ou escada na faixa.
 for z in [-3.1,-2.2,-1.2,-.2,.8,1.6]:
  var ponto: Vector3=origem+base*Vector3(0,0,z)
  var chao:=_raio(ponto+Vector3.UP*.5,ponto+Vector3.DOWN*.6)
  if chao.is_empty() or absf(chao["position"].y-origem.y)>.08: return false
 return true

func iniciar(quem: CharacterBody3D) -> void:
 var p=game.player
 ativa=true; clock=0.0
 game.hud.say("",0.0)
 assassino=quem
 var a=assassino
 _salvo={"pos":a.position,"vis":a.visible,"layer":a.collision_layer}
 a.visible=true; a.collision_layer=0; a.velocity=Vector3.ZERO
 if a.warning: a.warning.visible=false
 # A faca provisória (uma barra na mão direita) atravessaria a pegada.
 if a.held_knife!=null:
  _faca_visivel=a.held_knife.visible; a.held_knife.visible=false
 var frente: Vector3=_base.z
 for ator in [p,a]:
  ator.position=_origem
  ator.face(_origem+frente,1.0)
 a.motion.iniciar_seco("novo/"+CLIPE_PERSEGUIDOR,1.0)
 p.motion.iniciar_seco("novo/"+CLIPE_MIGUEL,1.0)
 p.animate(0.0); a.animate(0.0)
 # Câmera do lado com mais espaço.
 var meio: Vector3=_ponto(Vector3(0,1.0,-.4))
 _lado=1.0 if _folga(meio,1.0)>=_folga(meio,-1.0) else -1.0

func _ponto(local: Vector3) -> Vector3:
 return _origem+_base*local

func _folga(meio: Vector3,lado: float) -> float:
 var alvo: Vector3=meio+_base.x*lado*4.0
 var r:=_raio(meio,alvo)
 return 4.0 if r.is_empty() else meio.distance_to(r["position"])

func _passou(t: float,dt: float) -> bool:
 return clock>=t and clock-dt<t

func tick(dt: float) -> void:
 if not ativa: return
 clock+=dt
 var p=game.player
 if _passou(PEGADA,dt):
  game.sound.emit_at("roupa",p.position+Vector3.UP*.3,0)
  if game.view!=null: game.view.trauma=maxf(game.view.trauma,.35)
 if _passou(QUEDA,dt):
  game.sound.emit_at("impacto_madeira",p.position+Vector3.UP*.2,-2)
  if game.view!=null: game.view.trauma=maxf(game.view.trauma,.55)
 if clock>1.9 and int(clock*2.0)!=int((clock-dt)*2.0):
  game.sound.emit_at("roupa",_ponto(Vector3(0,.2,_miguel_z(clock))),-6)
 if is_instance_valid(assassino): assassino.animate(dt)

func em_contato() -> bool:
 return ativa and clock>=PEGADA-.05 and clock<PEGADA+.3

func preto() -> bool:
 return ativa and clock>=DURACAO

func pular() -> void:
 if ativa and clock<DURACAO: clock=DURACAO

func terminar() -> void:
 if not ativa: return
 ativa=false
 if is_instance_valid(assassino) and not _salvo.is_empty():
  assassino.position=_salvo["pos"]; assassino.visible=_salvo["vis"]; assassino.collision_layer=_salvo["layer"]
  if assassino.held_knife!=null: assassino.held_knife.visible=_faca_visivel
  assassino.play("guarda")
 game.player.play("guarda")
 assassino=null

func _miguel_z(t: float) -> float:
 for i in range(1,TRAJETO.size()):
  if t<=TRAJETO[i][0]:
   var a: Array=TRAJETO[i-1]; var b: Array=TRAJETO[i]
   return lerpf(a[1],b[1],(t-a[0])/(b[0]-a[0]))
 return TRAJETO[-1][1]

## Não deixa a câmera atrás de uma parede.
func _camera(local: Vector3,alvo_local: Vector3,fov: float) -> Array:
 var alvo:=_ponto(alvo_local); var pos:=_ponto(local)
 var r:=_raio(alvo,pos)
 if not r.is_empty(): pos=r["position"].lerp(alvo,.08)
 return [pos,alvo,fov]

## Enquadramento: [posição, alvo, fov].
func shot() -> Array:
 var s:=_lado
 if clock<1.05:
  # Fuga e pegada: de lado, aberto, os dois inteiros e as pernas à vista.
  return _camera(Vector3(3.9*s,1.05,-.2),Vector3(0,.85,-.35),52.0)
 if clock<2.35:
  # No chão, à frente dele: o rosto, as mãos e o perseguidor por cima.
  return _camera(Vector3(1.15*s,.42,3.05),Vector3(0,.62,.2),50.0)
 if clock<3.9:
  # Arrasto: lateral baixa acompanhando.
  var z:=_miguel_z(clock)
  return _camera(Vector3(2.9*s,.62,z+.25),Vector3(0,.55,z-.35),50.0)
 # Para o escuro: câmera parada rente ao chão, ele se afasta.
 return _camera(Vector3(.75*s,.30,1.55),Vector3(0,.50,_miguel_z(clock)-.2),46.0)
