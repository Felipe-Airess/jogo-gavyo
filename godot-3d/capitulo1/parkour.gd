extends RefCounted
## Parkour (decisão de Felipe, 09/11/2026: "parkour completo").
## [Espaço] sem nada para interagir:
##  - obstáculo baixo à frente (45 cm–1,45 m) com espaço em cima → SUBIR
##    (ClimbUp_1m); fino e correndo → PULAR POR CIMA, aterrissando do outro lado;
##  - obstáculo alto (1,45–2,2 m) → ESCALADA ALTA [PROVISÓRIO: ClimbUp_1m mais
##    lento até chegar a escalada do Mixamo];
##  - nada à frente → PULO (Jump_Start → no ar → Jump_Land).
## Correndo + [Ctrl] → DESLIZAR (Slide_Start/Slide/Slide_Exit), passando por
## baixo do que tiver 1 m de vão. Queda de mais de 2,2 m correndo → ROLAMENTO.
## Pousos fazem barulho (os cultistas ouvem como uma corrida).
## Só move o corpo pela física e toca clipes originais; nunca escreve pose de osso.

const PULO_VEL:=5.0          # ~0,7 m de altura com gravidade 18
const GRAVIDADE:=18.0
const SUBIR_MIN:=.45
const SUBIR_MAX:=1.45
const ESCALAR_MAX:=2.2
const ALCANCE:=.85           # distância à frente para achar o obstáculo
const FINO:=.75              # até isso de profundidade, correndo, pula por cima
const DESLIZAR:=1.1          # ~4 m de deslize
const ROLAR_QUEDA:=2.2

var game: Node3D
var modo:=""                 # "" · pulo · subir · por_cima · deslizar · rolar · pouso
var clock:=0.0
var de: Vector3
var topo: Vector3
var para: Vector3
var duracao:=.7
var frente: Vector3
var vel_plano: Vector3
var maior_y:=0.0
var barulho:=0.0             # segundos em que o último pouso ainda "soa"
var _mascara:=1
var pouso_pesado:=false

func setup(owner_game: Node3D) -> void:
 game=owner_game

func ativo() -> bool: return modo!=""

## [Espaço] sem interação: decide entre subir, pular por cima, escalar ou pular.
func tentar(direcao: Vector3) -> bool:
 var p=game.player
 if modo!="" or p.state!="idle" or p.hidden or p.crouched or not p.is_on_floor(): return false
 if game.phase not in ["investigate","chase"]: return false
 frente=direcao if direcao.length()>.1 else p.facing
 frente.y=0; frente=frente.normalized()
 var correndo: bool=Vector2(p.velocity.x,p.velocity.z).length()>2.5
 var achado: Dictionary=obstaculo(p.position,frente)
 if not achado.is_empty():
  var h: float=achado["altura"]
  if achado.get("fino",false) and correndo and h<=1.15: return _comecar_por_cima(achado)
  if h>=SUBIR_MIN and h<=ESCALAR_MAX and achado.get("cabe",false): return _comecar_subir(achado)
  if h>ESCALAR_MAX: return false   # parede: nada a fazer
 return _comecar_pulo()

## Procura obstáculo à frente. Devolve {altura, topo (ponto no alto), fino,
## cabe (cápsula cabe em cima), alem (ponto de pouso do outro lado)}.
func obstaculo(pos: Vector3,dir: Vector3) -> Dictionary:
 var espaco=game.get_world_3d().direct_space_state
 var base: Vector3=pos+Vector3.UP*.25
 var hit=espaco.intersect_ray(PhysicsRayQueryParameters3D.create(base,base+dir*ALCANCE,1))
 if hit.is_empty(): return {}
 var dist: float=(hit["position"]-base).length()
 # Altura: sobe o raio até passar livre.
 var livre:=-1.0
 var h:=.35
 while h<=ESCALAR_MAX+.35:
  var o: Vector3=pos+Vector3.UP*h
  if espaco.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+dir*(dist+.35),1)).is_empty(): livre=h; break
  h+=.1
 if livre<0: return {"altura":99.0}
 # Topo exato: raio para baixo logo depois da borda.
 var sobre: Vector3=pos+dir*(dist+.3)+Vector3.UP*(livre+.4)
 var baixo=espaco.intersect_ray(PhysicsRayQueryParameters3D.create(sobre,sobre+Vector3.DOWN*(livre+.6),1))
 if baixo.is_empty(): return {}
 var y: float=baixo["position"].y
 var altura: float=y-pos.y
 var r:={"altura":altura,"topo":Vector3(sobre.x,y,sobre.z)}
 r["cabe"]=_cabe(Vector3(sobre.x,y+.02,sobre.z)+dir*.15,1.64)
 # Fino: logo depois (FINO m) o chão volta ao nível de partida.
 var depois: Vector3=pos+dir*(dist+FINO+.35)+Vector3.UP*(altura+.4)
 var chao=espaco.intersect_ray(PhysicsRayQueryParameters3D.create(depois,depois+Vector3.DOWN*(altura+1.2),1))
 if not chao.is_empty() and chao["position"].y<pos.y+.25:
  var alem: Vector3=Vector3(depois.x,chao["position"].y+.02,depois.z)
  if _cabe(alem,1.64) and espaco.intersect_ray(PhysicsRayQueryParameters3D.create(sobre+Vector3.UP*.1,depois,1)).is_empty():
   r["fino"]=true; r["alem"]=alem
 return r

func _cabe(pe: Vector3,altura: float) -> bool:
 var q=PhysicsShapeQueryParameters3D.new()
 var c=CapsuleShape3D.new(); c.radius=.27; c.height=altura
 q.shape=c; q.transform.origin=pe+Vector3.UP*(altura*.5+.03); q.collision_mask=1
 return game.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _entrar(novo: String) -> void:
 var p=game.player
 modo=novo; clock=0.0; de=p.position
 p.state="parkour"; p.clock=0.0
 p.face(p.position+frente,1.0)

func _comecar_pulo() -> bool:
 var p=game.player
 _entrar("pulo")
 vel_plano=Vector3(p.velocity.x,0,p.velocity.z)
 p.velocity=vel_plano+Vector3.UP*PULO_VEL
 maior_y=p.position.y
 p.start_action("novo/Jump_Start",2.2)
 game.sound.emit_at("roupa",p.position,-10)
 return true

func _comecar_subir(achado: Dictionary) -> bool:
 var p=game.player
 _entrar("subir")
 topo=achado["topo"]
 para=topo+frente*.3+Vector3.UP*.02
 var h: float=achado["altura"]
 # Alto (>1,45 m): mesmo clipe, mais lento [PROVISÓRIO até o Mixamo].
 duracao=lerpf(.55,.8,clampf((h-SUBIR_MIN)/(SUBIR_MAX-SUBIR_MIN),0,1)) if h<=SUBIR_MAX else 1.25
 _mascara=p.collision_mask; p.collision_mask=0; p.velocity=Vector3.ZERO
 if h>SUBIR_MAX:
  # Escalada alta: animação do Uthana (pula, pendura, puxa e sobe).
  duracao=2.0
  p.start_action("novo/U_Escalada",p.anim.get_animation("novo/U_Escalada").length/duracao)
 else:
  p.start_action("novo/ClimbUp_1m",.67/duracao)
 game.sound.emit_at("roupa",p.position,-6)
 return true

func _comecar_por_cima(achado: Dictionary) -> bool:
 var p=game.player
 _entrar("por_cima")
 topo=achado["topo"]; para=achado["alem"]
 duracao=1.0
 _mascara=p.collision_mask; p.collision_mask=0; p.velocity=Vector3.ZERO
 # Vault do Uthana: apoia a mão e passa as pernas de lado.
 p.start_action("novo/U_Vault",p.anim.get_animation("novo/U_Vault").length/duracao)
 game.sound.emit_at("impacto_parede",topo,-8)
 return true

## Correndo + [Ctrl].
func tentar_deslizar() -> bool:
 var p=game.player
 if modo!="" or p.state!="idle" or not p.is_on_floor() or game.phase not in ["investigate","chase"]: return false
 var v: Vector3=Vector3(p.velocity.x,0,p.velocity.z)
 if v.length()<2.5: return false
 frente=v.normalized()
 _entrar("deslizar")
 vel_plano=frente*maxf(v.length(),5.0)
 game._crouch(true)
 p.start_action("novo/Slide_Start",2.0)
 game.sound.emit_at("roupa",p.position,-4)
 return true

func tick(dt: float) -> void:
 var p=game.player
 clock+=dt; p.clock+=dt
 barulho=maxf(0,barulho-dt)
 match modo:
  "pulo":
   # Pequeno controle no ar (não muda direção de vez).
   var dir: Vector3=game.view.movement(game.raw_movement())
   if dir.length()>.1: vel_plano=vel_plano.lerp(dir*maxf(vel_plano.length(),1.45),minf(1.0,dt*1.5))
   p.velocity.x=vel_plano.x; p.velocity.z=vel_plano.z
   p.velocity.y-=GRAVIDADE*dt
   p.move_and_slide()
   maior_y=maxf(maior_y,p.position.y)
   if clock>.12 and p.is_on_floor(): _pousar()
  "pouso":
   p.velocity.x=move_toward(p.velocity.x,0,dt*12); p.velocity.z=move_toward(p.velocity.z,0,dt*12)
   p.velocity.y=-.1; p.move_and_slide()
   if clock>=(.9 if pouso_pesado else .28): _sair()
  "rolar":
   var u: float=clock/1.0
   p.velocity=frente*lerpf(4.0,1.5,u)+Vector3.DOWN*.1
   p.move_and_slide()
   if clock>=1.0: _sair()
  "subir":
   var u: float=clampf(clock/duracao,0,1)
   # 0–65%: sobe colado no obstáculo; 65–100%: passa por cima da borda.
   var meio: Vector3=Vector3(de.x,topo.y+.02,de.z)+frente*.12
   # Escalada alta: agacha e pula (0–15%), pendura e puxa (até 60%), passa
   # a borda (até 85%) e levanta. Baixa: sobe até 65% e passa a borda.
   var sobe:=.65; var antes:=0.0
   if duracao>=2.0: sobe=.6; antes=.15
   if u<antes: p.position=de
   elif u<sobe: p.position=de.lerp(meio,_suave((u-antes)/(sobe-antes)))
   else: p.position=meio.lerp(para,_suave(minf(1.0,(u-sobe)/(.85-sobe))))
   if u>=1.0: p.collision_mask=_mascara; _sair()
  "por_cima":
   var u: float=clampf(clock/duracao,0,1)
   var chao: Vector3=de.lerp(para,u)
   var arco: float=sin(u*PI)*(topo.y-de.y+.25)
   p.position=Vector3(chao.x,lerpf(de.y,para.y,u)+arco,chao.z)
   if u>=1.0:
    p.collision_mask=_mascara
    vel_plano=frente*3.8
    _pousar(true)
  "deslizar":
   var u: float=clampf(clock/DESLIZAR,0,1)
   p.velocity=vel_plano*lerpf(1.0,.5,u)+Vector3.DOWN*.1
   p.move_and_slide()
   if clock>.35 and clock-dt<=.35: p.start_action("novo/Slide",1.0)
   if u>=1.0:
    p.start_action("novo/Slide_Exit",1.4)
    game._crouch(false)   # só levanta se couber em pé
    _sair()
 p.animate(dt)

func _pousar(rapido:=false) -> void:
 var p=game.player
 var queda: float=maior_y-p.position.y if modo=="pulo" else 0.0
 var plano: float=Vector2(p.velocity.x,p.velocity.z).length() if modo=="pulo" else vel_plano.length()
 barulho=.6
 game.sound.emit_at("cimento",p.position,-2 if queda<1.0 else 2)
 if queda>ROLAR_QUEDA and plano>2.0:
  modo="rolar"; clock=0.0
  frente=Vector3(p.velocity.x,0,p.velocity.z).normalized()
  p.start_action("novo/Roll",1.47)
  if game.view!=null: game.view.trauma=maxf(game.view.trauma,.35)
  return
 if queda>ROLAR_QUEDA and game.view!=null: game.view.trauma=maxf(game.view.trauma,.5)
 if rapido:
  # Pulando por cima, já sai correndo.
  p.velocity=Vector3(vel_plano.x,-.1,vel_plano.z)
  _sair(); return
 modo="pouso"; clock=0.0
 if queda>1.0:
  # Queda alta sem rolar: pouso pesado do Uthana, joelhos bem dobrados.
  pouso_pesado=true
  p.start_action("novo/U_Pouso",p.anim.get_animation("novo/U_Pouso").length/.9)
 else:
  pouso_pesado=false
  p.start_action("novo/Jump_Land",2.6)

func _sair() -> void:
 var p=game.player
 modo=""; p.state="idle"; p.clock=0.0
 p.collision_mask=_mascara if p.collision_mask==0 else p.collision_mask
 p.play("guarda")

## Cancelado de fora (agarrão, morte, checkpoint).
func cancelar() -> void:
 if modo=="": return
 var p=game.player
 if p.collision_mask==0: p.collision_mask=_mascara
 modo=""
 if p.state=="parkour": p.state="idle"

func _suave(t: float) -> float: return t*t*(3.0-2.0*t)
