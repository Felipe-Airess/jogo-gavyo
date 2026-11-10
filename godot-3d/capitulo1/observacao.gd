extends RefCounted
## Terror por observação (decisões de Felipe, 09/11/2026; docs/DIRECAO-TERROR.md).
## Funciona como um "Diretor" de ritmo em dente de serra: tensão → pico →
## alívio, sem intensidade máxima o tempo todo.
##  - Até a cozinha terminar, nenhum cultista no mapa: só anomalias (passos que
##    acompanham Miguel e param quando ele para; uma porta que ele deixou aberta
##    se fecha; um relance de silhueta ao longe).
##  - Depois da cozinha, só 2–3 caçadores de verdade nos postos; o leitor da
##    biblioteca continua como encontro próprio. Os outros postos viram pontos
##    de OBSERVADOR: uma figura aparece fora da visão da câmera, de onde vê
##    Miguel, fica parada olhando e some quando sai da tela depois de ter sido
##    vista. Nunca ataca, nunca reage.
##  - Sons que mentem às vezes: passos sem dono atrás de Miguel. Honesto: os
##    grilos somem quando um caçador está perto.
##  - A salinha deixa de ser segura: depois da bolsa, vela acesa e pena de
##    gavião em cima da caixa de materiais.
## Os testes antigos rodam em modo QA com o mapa de sempre; "forcar" liga o
## Diretor (tests/capitulo1_observacao_test.gd).
## Só posiciona atores, toca sons e mexe em portas; nunca escreve pose de osso.

## Postos (1..7 da grade) que continuam caçadores. 1 = avistamento roteirizado;
## 5 e 6 ficam perto das salas das chaves e da cozinha.
const CACADORES:=[1,5,7]   # 7 = quadra (level design 10/11); 6 virou observador
const OBS_DIST:=Vector2(10.0,28.0)
const OBS_ESPERA:=Vector2(40.0,85.0)     # alívio entre aparições
const VISTO_PARA_SUMIR:=.6
const PASSOS_FANTASMA:=Vector2(70.0,140.0)

var game: Node3D
var ativo:=false
var forcar:=false
var cacadores_ativos:=false
var figura: CharacterBody3D
var estado:="espera"            # espera · presente · relance
var clock:=0.0
var proxima:=30.0
var visto:=0.0
var ja_visto:=false
var pontos: Array[Vector3]=[]
var aparicoes:=0
# anomalias antes da cozinha
var seguindo:=-1.0              # segundos restantes de passos que acompanham
var _passo:=0.0
var anomalia_passos:=false
var anomalia_porta:=false
var anomalia_relance:=false
var _portas_abertas: Dictionary={}   # porta → instante em que Miguel passou
var fantasma:=0.0
var salinha_marcada:=false
var vela: Node3D

func setup(owner_game: Node3D) -> void:
 game=owner_game
 proxima=randf_range(OBS_ESPERA.x,OBS_ESPERA.y)*.5
 fantasma=randf_range(PASSOS_FANTASMA.x,PASSOS_FANTASMA.y)
 var s=game.school
 # Pontos de observador: os postos que não são caçadores e a silhueta.
 for i in s.postos.size():
  if not (i+1) in CACADORES: pontos.append(s.postos[i])
 pontos.append(s.NIVEL.ponto(s,"silhueta"))
 # Pontos plausíveis ao longo das rotas principais (corredores, pátios).
 if game.caminho!=null:
  for r in game.caminho.rotas.values():
   for i in range(8,r.size(),18): pontos.append(r[i])
 # A decisão de ligar fica para o primeiro quadro de jogo: os testes marcam o
 # modo QA depois de montar a cena.

var decidido:=false
func ligar() -> void:
 decidido=true; ativo=true; aplicar()

## Põe cada cultista no lugar certo para o momento da história.
func aplicar() -> void:
 if not ativo: return
 var cozinha_feita: bool=game.cozinha==null or game.cozinha.estado=="feito"
 cacadores_ativos=cozinha_feita
 var s=game.school
 for e in game.enemies:
  if e.has_meta("leitor"):
   _repouso(e,not cozinha_feita); continue
  var i: int=s.postos.find(e.home)
  var cacador: bool=i>=0 and (i+1) in CACADORES
  _repouso(e,not (cacador and cozinha_feita))

func _repouso(e: CharacterBody3D,on: bool) -> void:
 if on:
  if not e.has_meta("repouso"): e.set_meta("repouso",e.collision_layer)
  e.collision_layer=0; e.visible=false; e.velocity=Vector3.ZERO
  e.aware=false; e.suspicion=0.0
  e.position=Vector3(e.home.x,-200,e.home.z)
 elif e.has_meta("repouso"):
  e.collision_layer=int(e.get_meta("repouso")); e.remove_meta("repouso")
  e.visible=true; e.position=e.home; e.velocity=Vector3.ZERO

func cozinha_concluida() -> void:
 aplicar()
 proxima=randf_range(OBS_ESPERA.x,OBS_ESPERA.y)

func restaurado() -> void:
 if not ativo: return
 _sumir(); aplicar()

# --------------------------------------------------------------------- tick

func tick(dt: float) -> void:
 if not decidido and game.started:
  decidido=true; ativo=forcar or not game.qa_mode
  if ativo: aplicar()
 if not ativo or not game.started or game.paused or game.player.dead: return
 if game.phase!="investigate":
  if estado!="espera" and game.phase!="chase": _sumir()
  return
 clock+=dt
 var cozinha_feita: bool=game.cozinha==null or game.cozinha.estado=="feito"
 if not cozinha_feita: _anomalias(dt)
 else: _observador(dt); _fantasma(dt)
 _silencio_honesto()
 _salinha()
 _seguir(dt)

## Antes da cozinha: só sinais incompletos.
func _anomalias(dt: float) -> void:
 var p=game.player
 var andando: bool=Vector2(p.velocity.x,p.velocity.z).length()>.6
 if not anomalia_passos and clock>25.0 and andando:
  anomalia_passos=true; seguindo=7.0
 # Porta que Miguel deixou aberta se fecha quando ele já não a vê.
 for d in game.school.doors:
  if d.opened and d.global_position.distance_to(p.position)<2.0: _portas_abertas[d]=clock
 if not anomalia_porta and clock>45.0:
  for d in _portas_abertas.keys():
   if not is_instance_valid(d) or not d.opened or d.locked: continue
   var dist: float=d.global_position.distance_to(p.position)
   if dist>6.0 and dist<16.0 and not _na_tela(d.global_position+Vector3.UP) and clock-float(_portas_abertas[d])>4.0:
    d.set_open(false,false); game.sound.emit_at("porta_fechar",d.global_position,-4)
    anomalia_porta=true; break
 if not anomalia_relance and clock>70.0: _relance()

## Passos que acompanham Miguel e param quando ele para.
func _seguir(dt: float) -> void:
 if seguindo<=0: return
 var p=game.player
 var v: float=Vector2(p.velocity.x,p.velocity.z).length()
 if v<.4: seguindo=minf(seguindo,.4); _passo=.2
 seguindo-=dt
 _passo-=dt
 if _passo<=0 and v>=.4:
  _passo=.42 if v>2.5 else .58
  var atras: Vector3=p.position-p.facing*7.0
  game.sound.emit_at("cimento",atras,-9)

## Um relance (antes da cozinha): figura ao longe por menos de um segundo.
func _relance() -> void:
 var lugar=_ponto_fora_da_tela(16.0,30.0)
 if lugar==null: return
 anomalia_relance=true
 _mostrar(lugar); estado="relance"; visto=0.0

func _observador(dt: float) -> void:
 match estado:
  "espera":
   proxima-=dt
   if proxima<=0:
    var lugar=_ponto_fora_da_tela(OBS_DIST.x,OBS_DIST.y)
    if lugar==null: proxima=6.0; return
    _mostrar(lugar); estado="presente"; visto=0.0; ja_visto=false; aparicoes+=1
  "presente","relance":
   _encarar()
   var na_tela: bool=_na_tela(figura.position+Vector3.UP*1.4) and _linha(figura)
   if na_tela: visto+=dt; ja_visto=ja_visto or visto>VISTO_PARA_SUMIR
   # Some quando sai da tela depois de visto; ou, nunca visto, depois de 30 s.
   var limite: float=1.0 if estado=="relance" else 30.0
   if (ja_visto and not na_tela) or (not na_tela and visto==0.0 and figura.get_meta("desde",0.0)+limite<clock):
    _sumir()
   elif estado=="relance" and visto>.7: _sumir()

func _fantasma(dt: float) -> void:
 fantasma-=dt
 if fantasma>0: return
 fantasma=randf_range(PASSOS_FANTASMA.x,PASSOS_FANTASMA.y)
 if randf()<.6: seguindo=4.5   # passos sem dono atrás de Miguel
 else:
  var p=game.player
  var lado: Vector3=p.facing.cross(Vector3.UP).normalized()*(1 if randf()<.5 else -1)
  game.sound.emit_at("armario_abrir",p.position+lado*9.0-p.facing*4.0,-8)

## Honesto: caçador perto (sem saber de Miguel) → os grilos somem.
func _silencio_honesto() -> void:
 if not cacadores_ativos or game.medo==null: return
 for e in game.enemies:
  if e.has_meta("repouso") or e.dead or e.aware: continue
  if e.position.distance_to(game.player.position)<14.0: game.medo.silenciar(.25); return

func _salinha() -> void:
 if salinha_marcada or not game.bag_found or game.medo==null or game.medo.caixa==null: return
 if game.player.position.distance_to(game.school.spawn)<20.0: return
 salinha_marcada=true
 var c: Vector3=game.medo.caixa.position
 var s=game.school
 vela=Node3D.new(); s.add_child(vela); vela.position=c+Vector3(-.15,.52,0)
 var cera=s.box(Vector3(.06,.16,.06),Vector3.ZERO,"paper",false); cera.reparent(vela,false); cera.position=Vector3(0,.08,0)
 var luz=OmniLight3D.new(); luz.light_color=Color(1,.7,.35); luz.light_energy=.9; luz.omni_range=3.5; luz.shadow_enabled=false
 vela.add_child(luz); luz.position=Vector3(0,.25,0)
 var pena=s.box(Vector3(.22,.008,.05),Vector3.ZERO,"dark",false); pena.reparent(vela,false); pena.position=Vector3(.25,.0,.05); pena.rotation.y=.6

# --------------------------------------------------------------- utilidades

func _mostrar(lugar: Vector3) -> void:
 if not is_instance_valid(figura):
  figura=game.PERSON.new(); figura.cinematic_friend=true
  game.add_child(figura); figura.setup(game,lugar,true)
  figura.collision_layer=0; figura.collision_mask=0
  for area in figura.hurt_areas: area.collision_layer=0; area.collision_mask=0
  if figura.warning: figura.warning.visible=false
 figura.position=lugar; figura.visible=true; figura.set_meta("desde",clock)
 figura.play("guarda"); _encarar()

func _encarar() -> void:
 if not is_instance_valid(figura): return
 figura.face(game.player.position,1.0); figura.animate(1.0/60.0)

func _sumir() -> void:
 if is_instance_valid(figura): figura.visible=false
 estado="espera"; proxima=randf_range(OBS_ESPERA.x,OBS_ESPERA.y)

func visivel() -> bool: return is_instance_valid(figura) and figura.visible

func _na_tela(p: Vector3) -> bool:
 var cam: Camera3D=game.view.camera
 return cam.is_position_in_frustum(p)

func _linha(f: Node3D) -> bool:
 return game.visible_between(game.view.camera.global_position,f.position+Vector3.UP*1.5)

## Ponto de observador fora da tela, à distância pedida, mesmo andar, de onde
## a figura enxergaria Miguel (para ele poder notá-la ao virar).
func _ponto_fora_da_tela(dmin: float,dmax: float):
 var p=game.player
 var melhores: Array=[]
 for q in pontos:
  if absf(q.y-p.position.y)>1.5: continue
  var d: float=q.distance_to(p.position)
  if d<dmin or d>dmax: continue
  if _na_tela(q+Vector3.UP*1.4): continue
  if not game.visible_between(q+Vector3.UP*1.6,p.position+Vector3.UP*1.3): continue
  melhores.append(q)
 if melhores.is_empty(): return null
 return melhores[randi()%melhores.size()]
