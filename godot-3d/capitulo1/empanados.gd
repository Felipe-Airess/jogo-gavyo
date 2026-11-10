extends RefCounted
## Empanados colecionáveis (decisões de Felipe, formulários 8–11, 09/11/2026):
##  - não curam mais; são 5 (4 sobre blocos + a caixa de materiais);
##  - a cada um, uma cena curta de Miguel dançando, pulável com [Espaço];
##  - os 5 liberam o modo cabeça grande (todos os personagens), ligável no
##    app Opções do celular e lembrado entre partidas.
## Dança: a do Uthana (13_danca_empanado), gerada por Felipe em 10/11.
## Só toca clipes e enquadra; nunca escreve pose de osso.

const TOTAL:=5
## Dança principal (Felipe, 10/11): breakdance com giro de cabeça (Mixamo),
## em três partes. A do Uthana (U_Danca) fica de reserva.
const DANCA:="novo/Headspin_Start"
const SEQUENCIA:=[["novo/Headspin_Start",2.93],["novo/Head_Spinning",2.3],["novo/Headspin_End",2.27]]
const RESERVA:="novo/U_Danca"
const DURACAO:=7.5   # soma da SEQUENCIA

var game: Node3D
var ativa:=false
var clock:=0.0
var fase_antes:="investigate"
var giro:=0.0
var _parte:=0
var _parte_ate:=0.0

func setup(owner_game: Node3D) -> void:
 game=owner_game

func pegou() -> void:
 game.food=mini(game.food+1,TOTAL)
 _dancar()
 if game.food>=TOTAL and not game.cabeca_grande_liberada:
  game.cabeca_grande_liberada=true
  game.opcoes["cabeca_grande"]=true
  game.salvar_opcoes(); game.aplicar_cabeca_grande()

func _dancar() -> void:
 var p=game.player
 ativa=true; clock=0.0; giro=randf()*TAU
 fase_antes=game.phase; game.phase="danca"
 p.velocity=Vector3.ZERO; p.state="danca"
 _parte=0; _parte_ate=SEQUENCIA[0][1]
 p.start_action(SEQUENCIA[0][0])
 game.sound.ui("seta")
 if game.conquistas!=null: game.conquistas.contar("danca")

func tick(dt: float) -> void:
 if not ativa: return
 clock+=dt
 game.player.velocity=Vector3.ZERO
 if clock>=_parte_ate and _parte<SEQUENCIA.size()-1:
  _parte+=1; _parte_ate+=SEQUENCIA[_parte][1]
  game.player.start_action(SEQUENCIA[_parte][0])
 game.player.animate(dt)
 if clock>=DURACAO: terminar()

func pular() -> void:
 if ativa: terminar()

func terminar() -> void:
 if not ativa: return
 ativa=false
 var p=game.player
 p.state="idle"; p.play("guarda")
 game.phase=fase_antes if fase_antes!="danca" else "investigate"
 game.hud.say("EMPANADO %d/%d"%[game.food,TOTAL]+("  ·  Modo cabeça grande liberado! (Celular › Opções)" if game.food>=TOTAL else ""),3)

## Câmera girando devagar na frente de Miguel; em lugar apertado procura o
## ângulo livre mais próximo (8 direções) antes de subir para o plano de cima.
func shot() -> Array:
 var p=game.player
 var alvo: Vector3=p.position+Vector3.UP*1.0
 for dist in [2.6,2.0,1.5]:
  for k in 8:
   var a: float=giro+clock*.35+float((k+1)/2)*(PI/4)*(1 if k%2==0 else -1)
   var frente: Vector3=Vector3(sin(a),0,cos(a))
   var pos: Vector3=p.position+frente*dist+Vector3.UP*1.35
   if _livre(pos,p.position):
    if k>0: giro+=float((k+1)/2)*(PI/4)*(1 if k%2==0 else -1)
    return [pos,alvo,52.0]
 return [p.position+Vector3.UP*2.6+Vector3(sin(giro),0,cos(giro))*.4,alvo,60.0]

## Vista livre do corpo inteiro (cabeça e joelhos, nos dois sentidos), lente
## fora de sólidos e com folga: evita filmar por janela gradeada ou parede.
func _livre(pos: Vector3,pe: Vector3) -> bool:
 for alvo in [pe+Vector3.UP*1.5,pe+Vector3.UP*.4]:
  if not game.visible_between(pos,alvo) or not game.visible_between(alvo,pos): return false
 var q:=PhysicsPointQueryParameters3D.new(); q.position=pos; q.collision_mask=1
 if not game.get_world_3d().direct_space_state.intersect_point(q,1).is_empty(): return false
 for d in [Vector3(.3,0,0),Vector3(-.3,0,0),Vector3(0,0,.3),Vector3(0,0,-.3)]:
  if not game.visible_between(pos,pos+d): return false
 return true
