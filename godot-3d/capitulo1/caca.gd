extends RefCounted
## Memória individual da caça. Só move corpos e pede clipes ao controlador.
const BIBLIOTECA=preload("res://capitulo1/biblioteca.gd")
const RUN:=3.0
const WALK:=1.1
const NOTICE:=.9          # notar → gritar: reação humana (antes 0,4 s)
const PRESO_TEMPO:=1.0
const OUVIR_ARMARIO:=2.5
const SEARCH:=60.0
var mode:="patrol"
var remaining:=0.0
var search_left:=0.0
var point_time:=0.0
var scan_left:=0.0
var step:=0
var witnessed_hide:=-1
var destination:=Vector3.ZERO
var shout_count:=0
# Anti-travamento
var _ultimo:=Vector3.ZERO
var _parado:=0.0
var _presas:=0
var _desvio:=Vector3.ZERO
var _desvio_t:=0.0
# Patrulha viva
var patrulha: Array=[]
var patrulha_i:=0
var pausa:=0.0
# Busca de verdade
var armario:=-1
var ouvindo:=0.0
var chamou:=false

func reset() -> void:
 mode="patrol"; remaining=0; search_left=0; point_time=0; scan_left=0
 step=0; witnessed_hide=-1; destination=Vector3.ZERO; shout_count=0
 _parado=0; _presas=0; _desvio_t=0; armario=-1; ouvindo=0; chamou=false; pausa=0

func _stop(e) -> void:
 e.velocity=Vector3.ZERO; e.play("guarda")
func _notice(e) -> void:
 mode="notice"; remaining=NOTICE; e.aware=true; _stop(e)
func _move(game,e,target: Vector3,speed: float,dt: float) -> void:
 destination=target
 var repel:=Vector3.ZERO
 for other in game.enemies:
  if other==e or other.dead or other.down or absf(other.position.y-e.position.y)>.8: continue
  var delta: Vector3=(e.position-other.position)*Vector3(1,0,1)
  var distance=delta.length()
  if distance>.001 and distance<1.05: repel+=delta/distance*(1.05-distance)*2.0
 var forward=(target-e.position)*Vector3(1,0,1)
 var waypoint=target
 if repel.length()>.01 and forward.length()>.2:
  waypoint=e.position+(forward.normalized()+repel).normalized()*minf(2,forward.length())
  waypoint.y=target.y
 e.state="hunt"
 # Desvio de travamento em curso: anda de lado por um instante.
 if _desvio_t>0:
  _desvio_t-=dt; waypoint=_desvio
 game._navigate(e,waypoint,speed,dt)
 _vigiar_travamento(game,e,target,speed,dt)

## Sem avançar 12 cm em 1 s: desvia de lado; três vezes seguidas, desiste do
## destino (a lógica escolhe outro).
func _vigiar_travamento(game,e,target: Vector3,speed: float,dt: float) -> void:
 if speed<.3 or e.position.distance_to(target)<.6: _parado=0; _ultimo=e.position; return
 if e.position.distance_to(_ultimo)>.12: _ultimo=e.position; _parado=0; _presas=0; return
 _parado+=dt
 if _parado<PRESO_TEMPO: return
 _parado=0; _presas+=1
 var frente: Vector3=((target-e.position)*Vector3(1,0,1)).normalized()
 var lado: Vector3=frente.cross(Vector3.UP)*(1.0 if _presas%2==1 else -1.0)
 _desvio=e.position+lado*1.2-frente*.4; _desvio.y=e.position.y; _desvio_t=.8
 if _presas>=3:
  _presas=0
  if mode=="last_seen": mode="search"; search_left=SEARCH*.5; step=0; scan_left=1.0; destination=_search_point(game,e); point_time=0
  elif mode=="search": step+=1; destination=_search_point(game,e); point_time=0
  elif mode=="patrol" and not patrulha.is_empty(): patrulha_i=(patrulha_i+1)%patrulha.size()

func travado() -> bool: return _presas>0 or _desvio_t>0

func surround(game,e) -> Vector3:
 var hunters: Array=[]
 for other in game.enemies:
  if not other.dead and not other.down and other.aware: hunters.append(other)
 if hunters.size()<2: return e.last_seen
 var slot=hunters.find(e)
 var angle=TAU*maxi(0,slot)/hunters.size()
 # Desvia por lados diferentes à distância, fecha até o contato ao chegar.
 var radius=2.2 if e.position.distance_to(e.last_seen)>4 else .45
 var point: Vector3=e.last_seen+Vector3(cos(angle),0,sin(angle))*radius
 var cell=Vector2i(roundi(point.x*2),roundi(point.z*2))
 if game.path_grid!=null and game.path_grid.is_in_boundsv(cell) and game.path_grid.is_point_solid(cell): return e.last_seen
 if not game.visible_between(e.last_seen+Vector3.UP*.6,point+Vector3.UP*.6): return e.last_seen
 return point

func _search_point(game,e) -> Vector3:
 var slot=game.enemies.find(e)
 for attempt in 12:
  var angle=float(step+attempt)*2.39996+float(slot)*1.7
  var radius=1.4+float(posmod(step+attempt,3))*.65
  var point: Vector3=e.last_seen+Vector3(cos(angle),0,sin(angle))*radius
  var cell=Vector2i(roundi(point.x*2),roundi(point.z*2))
  if game.path_grid==null or not game.path_grid.is_in_boundsv(cell) or not game.path_grid.is_point_solid(cell): return point
 return e.last_seen

## Ao perder Miguel: chama o caçador mais próximo que ainda não sabe.
func _chamar_ajuda(game,e) -> void:
 if chamou: return
 chamou=true
 var melhor=null; var d:=22.0
 for o in game.enemies:
  if o==e or o.dead or o.down or o.aware or o.has_meta("repouso") or o.has_meta("leitor"): continue
  var dist: float=o.position.distance_to(e.last_seen)
  if dist<d: d=dist; melhor=o
 if melhor!=null:
  melhor.last_seen=e.last_seen; melhor.memory=maxf(melhor.memory,25.0); melhor.suspicion=maxf(melhor.suspicion,.5)
  game.sound.emit_at("roupa",e.position+Vector3.UP*1.6,-4)

## Armário mais perto do último ponto visto (até 7 m), para conferir.
func _armario_perto(game,e) -> int:
 var melhor:=-1; var d:=7.0
 for i in game.school.hides.size():
  var h: Dictionary=game.school.hides[i]
  var dist: float=(h["entry"] as Vector3).distance_to(e.last_seen)
  if dist<d and absf(h["entry"].y-e.position.y)<1.5: d=dist; melhor=i
 return melhor

## Vai até o armário. Se Miguel está nele (sem ter sido visto entrando), para
## na porta escutando; só acha se ele se mexer. Senão abre e fecha.
func _verificar_armario(game,e,dt: float) -> bool:
 var spot: Dictionary=game.school.hides[armario]
 var porta: Vector3=spot["entry"]+spot["normal"]*.6
 if e.position.distance_to(porta)>.25 and ouvindo<=0:
  _move(game,e,porta,WALK,dt)
  if travado() and _presas>=2: armario=-1
  return true
 _stop(e); e.face(spot["inside"],dt)
 var dentro: bool=game.player.hidden and game.hidden_spot==armario
 if ouvindo<=0: ouvindo=OUVIR_ARMARIO; game.sound.emit_at("roupa",porta,-10)
 ouvindo-=dt
 if dentro and _mexendo():
  witnessed_hide=armario; ouvindo=0; armario=-1; mode="to_hide"; return true
 if ouvindo<=0:
  if not dentro:
   game.school.set_hide_open(armario,true)
   var idx:=armario
   game.get_tree().create_timer(.9).timeout.connect(func(): game.school.set_hide_open(idx,false))
  armario=-1
 return true

func _mexendo() -> bool:
 for k in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_SHIFT]:
  if Input.is_physical_key_pressed(k): return true
 return false

## Patrulha viva: pontos livres perto do posto, com pausas olhando em volta.
var patrulha_home:=Vector3.INF
func _patrulhar(game,e,dt: float) -> void:
 if patrulha_home!=e.home: patrulha.clear(); patrulha_i=0; patrulha_home=e.home
 if patrulha.is_empty():
  for k in 8:
   var ang: float=float(k)*TAU/8.0+float(game.enemies.find(e))
   var p: Vector3=e.home+Vector3(cos(ang),0,sin(ang))*randf_range(2.5,5.5)
   var cell:=Vector2i(roundi(p.x*2),roundi(p.z*2))
   if game.path_grid!=null and (not game.path_grid.is_in_boundsv(cell) or game.path_grid.is_point_solid(cell)): continue
   if not game.visible_between(e.home+Vector3.UP*.6,p+Vector3.UP*.6): continue
   patrulha.append(p)
   if patrulha.size()>=4: break
  if patrulha.is_empty(): patrulha=[e.home]
  else: patrulha.append(e.home)
 # Sem espaço para patrulhar: sentinela parada, olhando para a frente do posto.
 if patrulha.size()==1:
  if e.position.distance_to(e.home)>.4: _move(game,e,e.home,game.NIVEL.WALK,dt)
  else: _stop(e)
  return
 if pausa>0:
  pausa-=dt; _stop(e)
  e.face(e.position+Vector3(sin(e.clock*.7),0,cos(e.clock*.7)),dt*.6)
  return
 var alvo: Vector3=patrulha[patrulha_i]
 if e.position.distance_to(alvo)<.4:
  patrulha_i=(patrulha_i+1)%patrulha.size(); pausa=randf_range(1.5,4.0); return
 _move(game,e,alvo,game.NIVEL.WALK*randf_range(.85,1.0),dt)

func tick(game,e,dt: float) -> void:
 # Quem já caça rastreia pelo cone; quem não sabe precisa encher a suspeita
 # (percepcao.gd: luz, distância, postura, periferia, barulho).
 var sees: bool=game.enemy_sees(e) if e.aware else game.percepcao.tick(game,e,dt)
 if sees:
  e.last_seen=game.player.position; e.memory=SEARCH; e.suspicion=1
  # Surpresa só para quem ainda não caçava; quem já caçava parte direto.
  if mode in ["patrol","return"] and not e.aware:
   _notice(e); return
  e.aware=true
  if mode!="notice": mode="chase"
 if mode=="notice":
  _stop(e); e.face(e.last_seen,dt)
  remaining-=dt
  if remaining>0: return
  shout_count+=1; game._cultist_shout(e)
  mode="chase" if sees else "last_seen"
 if mode=="chase" and not sees: mode="last_seen"
 if mode not in ["notice","open_hide"] and game.player.hidden and witnessed_hide>=0 and witnessed_hide==game.hidden_spot:
  mode="to_hide"
 if mode in ["to_hide","open_hide"]:
  if not game.player.hidden or witnessed_hide!=game.hidden_spot:
   witnessed_hide=-1; mode="last_seen"
  else:
   var spot: Dictionary=game.school.hides[witnessed_hide]
   var approach: Vector3=spot["entry"]+spot["normal"]*.60
   if mode=="to_hide":
    if e.position.distance_to(approach)>.18: _move(game,e,approach,RUN,dt); return
    _stop(e); e.face(spot["inside"])
    e.start_action("novo/Interact")
    game.school.set_hide_open(witnessed_hide,true)
    mode="open_hide"; remaining=.65; return
   e.velocity=Vector3.ZERO; remaining-=dt
   if remaining>0: return
   if not game.CONTACT.room_for(game.player,spot["entry"]): return
   game._leave_hide()
   mode="chase"
   if game._grab_player(e): return
 if mode=="chase":
  _move(game,e,surround(game,e),RUN,dt); return
 if mode=="last_seen":
  if e.position.distance_to(e.last_seen)>.35: _move(game,e,e.last_seen,RUN,dt); return
  mode="search"; search_left=SEARCH; step=0; scan_left=1.0
  destination=_search_point(game,e); point_time=0
  _chamar_ajuda(game,e); armario=_armario_perto(game,e)
 if mode=="search":
  search_left=maxf(0,search_left-dt); e.memory=search_left
  if search_left<=0:
   mode="return"; e.aware=false; e.suspicion=0; witnessed_hide=-1
  else:
   point_time+=dt
   if armario>=0 and _verificar_armario(game,e,dt): return
   if scan_left>0:
    scan_left=maxf(0,scan_left-dt); _stop(e)
    # Olha com o corpo inteiro; nenhum osso recebe rotação procedural.
    var angle=float(step)*2.39996+(1-scan_left)*2.2
    e.face(e.position+Vector3(cos(angle),0,sin(angle)),dt)
   elif e.position.distance_to(destination)<.25 or point_time>4:
    step+=1; destination=_search_point(game,e); point_time=0; scan_left=1.0
    _stop(e)
   else: _move(game,e,destination,WALK,dt)
   return
 if mode=="return":
  if e.position.distance_to(e.home)>.25: _move(game,e,e.home,.8,dt); return
  mode="patrol"; e.state="idle"; _stop(e); chamou=false; armario=-1; return
 if e.aware:
  mode="last_seen"; return
 # Ruído/chamado pode despertar interesse, mas não dá visão através de paredes.
 e.memory=maxf(0,e.memory-dt)
 if e.suspicion>.35 and e.memory>0:
  if e.position.distance_to(e.last_seen)>.35: _move(game,e,e.last_seen,.85,dt)
  else: _stop(e); e.face(e.position+Vector3(sin(e.clock),0,cos(e.clock)),dt)
 elif e.has_meta("rota"):
  BIBLIOTECA.patrulhar(game,e,dt)
 else:
  e.patrol_clock+=dt
  _patrulhar(game,e,dt)
