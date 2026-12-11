extends "res://lateral/patio.gd"
## A mesma luta em 3D, com a câmera nas costas do Miguel. O de lado (patio.tscn) continua igual.
## Rodar: Godot --path godot-3d res://lateral/patio3d.tscn
##   Sem mira: W/S andam, A/D viram · Shift corre
##   Tab liga/desliga a mira no cultista. Com mira: W/S avançam e recuam, A/D dão a volta
##   Dois toques em W, A, S ou D: passo rápido de boxeador
##   J I K L como antes · F2 liga/desliga a animação estilizada (15 quadros por segundo)
## Foto automática (para conferir): ... -- foto <pasta>
##
## Como funciona: a luta continua sendo calculada numa linha reta (todo o código de golpe, acerto,
## queda e agarrão vale sem mudar). A cada quadro os dois são levados para essa linha, a luta roda,
## e eles voltam para o lugar deles no pátio, que pode estar girado.
## Sem mira, o Miguel anda solto no pátio e a linha é refeita entre os dois quando precisa.
const VEL_GIRO:=2.3               # m/s dando a volta com mira
const VEL_SOLTO:=1.9; const VEL_CORRE:=4.2; const VEL_VIRAR:=2.6    # sem mira: andar, correr (m/s) e virar (rad/s)
const DASH_V:=5.0; const DASH_S:=.22; const DOIS_TOQUES:=.28        # passo rápido: velocidade, duração, prazo
const MIRA_ALCANCE:=7.0           # mais longe que isto a mira solta sozinha
const FUNDO:=3.5                  # quanto o pátio deixa andar para o fundo e para a frente (m)
const CAMADA_LUTA:=1<<17
const CORPO:=.6                   # os dois nunca ficam mais perto que isto, de pé
const SOLTO_EM:=[Estado.LIVRE,Estado.TROPECO]                       # estados em que, sem mira, a posição do Miguel é livre
var origem:=Vector3.ZERO          # ponto do pátio que corresponde a "base" na linha da luta
var base:=Vector3.ZERO
var giro:=0.0                     # quanto a linha da luta está virada no pátio (rad)
var mira:=false
var _dentro:=false                # verdadeiro enquanto os dois estão na linha da luta (e não nas posições do pátio)
var rumo:=0.0                     # para onde o Miguel está virado sem mira (rad)
var dash_t:=0.0; var dash_dir:=Vector2.ZERO; var ult_tecla:=0; var ult_toque:=-9.0
var impulso:=0.0                  # sobra de velocidade de um golpe dado no ar (voadora sem alvo)
var estilo15:=false; var _t15:=0.0; var _poses:={}
var preencher: OmniLight3D        # luz que acompanha o ombro, só nos dois lutadores (a direcional não funciona neste renderizador)
var malhas: Array=[]; var aviso_mira: Label
var chao_y:=0.0
var pronto:=false; var cam_pos:=Vector3.ZERO; var _quadro:=0; var _eixos_foto:=Vector2.ZERO; var _corre_foto:=false

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 super._ready()
 if "foto" in args: pasta=args[args.find("foto")+1]; esperto=false; escalar=false; efeitos.ligado_lento=false
 base=miguel.position; origem=base; pronto=true
 var capa: Node=barras[0].get_parent().get_parent()
 for n in capa.get_children():
  if n is Label: n.text="J soco  I chute  L agarrar  K defesa  WASD andar (2 toques = passo rápido)  Tab mira  F2 estilo"
 aviso_mira=Label.new(); aviso_mira.position=Vector2(24,50); aviso_mira.modulate=Color(1,.85,.5,.9); capa.add_child(aviso_mira)
 # De costas e virando, o Miguel virava silhueta preta: esta luz acompanha a câmera.
 preencher=OmniLight3D.new(); preencher.light_color=Color(.76,.82,1.0); preencher.light_energy=2.6; preencher.omni_range=6.5; preencher.omni_attenuation=.7
 preencher.light_cull_mask=CAMADA_LUTA; preencher.shadow_enabled=false; game.add_child(preencher)
 for q in [miguel,cultista]: malhas.append_array(q.model.find_children("*","MeshInstance3D",true,false))
 chao_y=game.school.cel(56,LINHA,0.0).y
 _contorno(cultista)
 _camera_costas(1.0)

## O manto preto some no escuro do pátio. Isto acende só a borda da silhueta; a textura não muda.
func _contorno(quem: CharacterBody3D) -> void:
 var s:=Shader.new()
 s.code="shader_type spatial;\nrender_mode unshaded,blend_add,depth_draw_never;\nvoid fragment(){ ALBEDO=vec3(0.22,0.29,0.46)*pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.5); }"
 var mat:=ShaderMaterial.new(); mat.shader=s
 for malha in quem.model.find_children("*","MeshInstance3D",true,false): malha.material_overlay=mat

func _mundo(p: Vector3) -> Vector3: return origem+Basis(Vector3.UP,giro)*(p-base)
func _linha(p: Vector3) -> Vector3: return base+Basis(Vector3.UP,giro).inverse()*(p-origem)
func _frente_solta() -> Vector3: return Basis(Vector3.UP,rumo)*Vector3.RIGHT

## Durante o agarrão os dois são um só movimento: a linha não pode mudar. No resto, pode.
func _pode_realinhar() -> bool: return dele!=Inimigo.AGARRADO

## Refaz a linha da luta passando pelos dois, onde eles estão agora no pátio.
## O que o cultista guardava em coordenadas da linha (para onde o corpo desliza, o ragdoll) vai junto.
func _realinhar() -> void:
 if not _pode_realinhar(): return
 var m:=miguel.position; var e:=cultista.position
 var d:=Vector3(e.x-m.x,0,e.z-m.z)
 if d.length()<.1: return
 var desliza:=_mundo(Vector3(arrasto,base.y,z))
 var corpo:={}
 if boneco:
  for n in boneco.p: corpo[n]=[_mundo(boneco.p[n]),_mundo(boneco.antes[n])]
 giro=atan2(-d.z,d.x)
 base=Vector3((x_min+x_max)*.5,base.y,z)
 origem=Vector3((m.x+e.x)*.5,base.y,(m.z+e.z)*.5)
 arrasto=_linha(desliza).x
 for n in corpo: boneco.p[n]=_linha(corpo[n][0]); boneco.antes[n]=_linha(corpo[n][1])

func _physics_process(dt: float) -> void:
 var solto: bool=not mira and estado in SOLTO_EM
 var onde:=miguel.position; var virado: float=miguel.model.rotation.y
 # Os corpos não usam o motor de colisão: a luta anda na linha, e o motor via cada um num lugar diferente do
 # desenhado (o Miguel batia num cultista invisível e atravessava o de verdade). Quem separa é _separar.
 for q in [miguel,cultista]: q.collision_layer=0; q.collision_mask=0
 for q in [miguel,cultista]: q.position=_linha(q.position); q.model.rotation.y-=giro
 var antes_x: float=miguel.position.x-cultista.position.x
 _dentro=true
 super._physics_process(dt)
 _separar(antes_x,dt)
 _dar_a_volta(dt)
 for q in [miguel,cultista]: q.position=_mundo(q.position); q.model.rotation.y+=giro; q.position.y=chao_y; q.velocity.y=0.0
 _dentro=false
 if mira: _obstaculo(onde); _ficar_no_patio()
 if solto and not mira and estado in SOLTO_EM:
  miguel.position=onde; miguel.model.rotation.y=virado          # sem mira a luta não puxa ele de volta para a linha
  _andar_solto(dt)
  _obstaculo(onde)
  _realinhar()                      # a linha acompanha: qualquer golpe que comece já parte de onde ele está
 if mira and miguel.position.distance_to(cultista.position)>MIRA_ALCANCE: _mirar(false)
 dash_t=maxf(0.0,dash_t-dt)
 game._camadas_luar()                       # a luz da lua depende de onde eles estão no pátio
 for malha in malhas: malha.layers|=CAMADA_LUTA      # o jogo base reescreve as camadas deles; a nossa volta aqui
 _estilizar(dt)
 _camera_costas(dt)
 if pasta!="": _conferir()                  # aqui os dois estão nas posições do pátio, como quando você aperta um botão

## De pé, um não entra no outro. Quem recua é o Miguel, aos poucos (sem pulo quando o outro levanta).
func _separar(antes_x: float,dt: float) -> void:
 if not par.is_empty() or estado==Estado.MORTO or dele in [Inimigo.AGARRADO,Inimigo.CAIDO,Inimigo.NOCAUTEADO]: return
 var lado: float=1.0 if antes_x>=0.0 else -1.0
 var minimo: float=minf(CORPO,absf(antes_x)+1.5*dt)
 if (miguel.position.x-cultista.position.x)*lado<minimo: miguel.position.x=cultista.position.x+lado*minimo

## Pilar, árvore, parede: se o passo atravessaria, o Miguel desliza ao lado.
func _obstaculo(de: Vector3) -> void:
 if not par.is_empty(): return
 var v:=miguel.position-de; v.y=0.0
 if v.length()<.001: return
 var altura:=Vector3(0,.9,0)
 var bateu:=miguel.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de+altura,de+altura+v+v.normalized()*.25))
 if bateu.is_empty() or absf(bateu.normal.y)>.5: return
 var n:=Vector3(bateu.normal.x,0,bateu.normal.z).normalized()
 miguel.position=de+v-n*minf(0.0,v.dot(n))
 if mira: _realinhar()

## Sem mira ele fica relaxado; sem isto a guarda ou a pose de ferido piscava por um quadro depois de cada golpe.
func guardar() -> void:
 if mira or not pronto: super.guardar()
 else: mover(miguel,PARADO)

## A câmera de lado do jogo base não vale aqui; a de costas roda depois que os dois voltam ao pátio.
func _camera() -> void: pass

# ---------------------------------------------------------------- comandos

## x = A/D (-1 esquerda, +1 direita), y = W/S (+1 frente, -1 trás).
func _eixos() -> Vector2:
 if pasta!="": return _eixos_foto
 var t:=func(k: Key) -> float: return 1.0 if Input.is_physical_key_pressed(k) else 0.0
 return Vector2(t.call(KEY_D)-t.call(KEY_A),t.call(KEY_W)-t.call(KEY_S))

func _correndo() -> bool: return _corre_foto if pasta!="" else Input.is_physical_key_pressed(KEY_SHIFT)

## Com mira: para o motor da luta, W é "na direção dele" e S é "para longe".
func _direcao() -> float:
 if not mira: return 0.0
 return _eixos().y*signf(cultista.position.x-miguel.position.x)

func _input(ev: InputEvent) -> void:
 if ev is InputEventKey and ev.pressed and not ev.echo:
  if ev.physical_keycode==KEY_TAB: _mirar(not mira); return
  if ev.physical_keycode==KEY_F2: estilo15=not estilo15; _poses={}; return
  if ev.physical_keycode in [KEY_W,KEY_A,KEY_S,KEY_D]: _toque(ev.physical_keycode)
 super._input(ev)

func _mirar(sim: bool) -> void:
 if sim and (miguel.position.distance_to(cultista.position)>MIRA_ALCANCE or not _pode_realinhar()): return
 if sim: _realinhar()
 else:
  var d:=cultista.position-miguel.position
  rumo=atan2(-d.z,d.x)
 mira=sim
 if aviso_mira: aviso_mira.text="◎ mira travada" if mira else ""

## Dois toques na mesma direção = passo rápido.
func _toque(tecla: int) -> void:
 if tecla==ult_tecla and relogio-ult_toque<DOIS_TOQUES and estado==Estado.LIVRE:
  dash({KEY_W:Vector2(0,1),KEY_S:Vector2(0,-1),KEY_A:Vector2(-1,0),KEY_D:Vector2(1,0)}[tecla])
  ult_tecla=0; return
 ult_tecla=tecla; ult_toque=relogio

func dash(para: Vector2) -> void:
 dash_t=DASH_S; dash_dir=para; eventos.append("passo_rapido")

## Sem mira, um golpe só vai no cultista se ele estiver de pé, perto e na frente; senão sai no ar.
func _tem_alvo(alcance: float) -> bool:
 var d:=cultista.position-miguel.position
 if _dentro: d=_mundo(cultista.position)-_mundo(miguel.position)
 d.y=0
 return not dele in [Inimigo.AGARRADO,Inimigo.CAIDO,Inimigo.NOCAUTEADO] and d.length()<alcance and d.normalized().dot(_frente_solta())>.4

## Todo botão chega aqui com os dois nas posições do pátio, mas a luta só sabe trabalhar na linha:
## cada comando é executado dentro de _na_linha. O golpe guardado (apertado durante outro) chega com eles
## já na linha, e passa pela mesma regra: sem isso o Miguel virava 180° sozinho para bater em quem estava atrás.
func socar(nome: String) -> void:
 if not pronto: super.socar(nome); return
 if not mira and estado==Estado.LIVRE:
  var correndo: bool=_correndo() and _eixos().y>0.0
  if not _tem_alvo(4.6 if correndo else 3.0): _golpe_no_ar(nome,correndo); return
  if not _dentro: _realinhar()
  _na_linha(func():
   if correndo: vel_x=VEL_CORRE*signf(cultista.position.x-miguel.position.x)
   super.socar(nome))
  return
 _na_linha(func(): super.socar(nome))

func agarrar(lado:=0.0) -> void:
 if _dentro or not pronto: super.agarrar(lado); return
 if not mira and estado==Estado.LIVRE:
  if not _tem_alvo(2.2): return
  _realinhar()
  _na_linha(func():
   if _correndo() and _eixos().y>0.0: vel_x=VEL_CORRE*signf(cultista.position.x-miguel.position.x)
   super.agarrar(lado))
  return
 _na_linha(func(): super.agarrar(lado))

func defender(apertou: bool) -> void:
 if _dentro or not pronto: super.defender(apertou); return
 if apertou and not mira and estado==Estado.LIVRE: _realinhar()
 _na_linha(func(): super.defender(apertou))

## Executa algo com os dois na linha da luta e devolve para o pátio.
func _na_linha(faz: Callable) -> void:
 if _dentro: faz.call(); return
 for q in [miguel,cultista]: q.position=_linha(q.position); q.model.rotation.y-=giro
 _dentro=true
 faz.call()
 _dentro=false
 for q in [miguel,cultista]: q.position=_mundo(q.position); q.model.rotation.y+=giro

func _golpe_no_ar(nome: String,correndo: bool) -> void:
 if nome=="forte": nome="voadora" if correndo else _chute_da_vez()
 elif nome=="rapido": nome=_soco_da_vez()
 var g: Dictionary=SOCOS[nome]
 _mudar(Estado.TROPECO); tocar(miguel,g.clipe,g.ritmo); ocioso=0.0
 tropeco=minf(LUTA.get_animation(corte(g.clipe)).length,float(_hits(g)[0][0])+(1.2 if g.has("voo") else .4))
 impulso=VEL_CORRE if g.has("voo") else 0.0
 eventos.append("no_ar")

# ---------------------------------------------------------------- movimento

## Parado ou andando. Sem mira o corpo é movido em _andar_solto; aqui só roda a animação.
func _tick_livre(dt: float,dir: float,corre: bool) -> void:
 var e:=_eixos()
 if not mira:
  vel_x=0.0; passo_s=-1.0
  if dash_t>0.0: mover(miguel,"luta/passo_tras" if dash_dir.y<0.0 else ("luta/passo_frente" if dash_dir.y>0.0 else ("luta/passo_lado_d" if dash_dir.x>0.0 else "luta/passo_lado")),3.4)
  elif e.y>0.0: mover(miguel,CORRENDO if _correndo() else ANDANDO,(VEL_CORRE/VEL_CLIPE_CORRIDA) if _correndo() else VEL_SOLTO/VEL_CLIPE)
  elif e.y<0.0: mover(miguel,DE_COSTAS,VEL_SOLTO*.8/VEL_CLIPE)
  elif e.x!=0.0: mover(miguel,ANDANDO,.8)
  else: mover(miguel,PARADO)
  anim(miguel,dt)
  return
 if dash_t>0.0 and dash_dir.y!=0.0:                         # passo rápido para a frente ou para trás
  vel_x=0.0; passo_s=-1.0
  miguel.velocity.x=DASH_V*dash_dir.y*signf(cultista.position.x-miguel.position.x); miguel.velocity.z=0.0; miguel._slide(dt)
  mover(miguel,"luta/passo_frente" if dash_dir.y>0.0 else "luta/passo_tras",3.4)
  miguel.face(cultista.position,minf(1.0,dt*.6)); anim(miguel,dt)
  return
 if dir!=0.0:                                        # encostado na parede: para, em vez de andar no lugar
  var alvo:=_mundo(miguel.position+Vector3(dir*.15,0,0))
  if _no_patio(alvo).distance_to(alvo)>.001: dir=0.0
 var lado: float=dash_dir.x if dash_t>0.0 else e.x
 if lado!=0.0 and dir==0.0:
  vel_x=0.0; passo_s=-1.0
  mover(miguel,"luta/passo_lado_d" if lado>0.0 else "luta/passo_lado",3.4 if dash_t>0.0 else 2.2)
  miguel.face(cultista.position,minf(1.0,dt*.6)); miguel.move_toward(miguel.position,0.0,dt); anim(miguel,dt)
  return
 super._tick_livre(dt,dir,corre)

## Sem mira: W/S andam para onde ele olha, A/D viram.
func _andar_solto(dt: float) -> void:
 var e:=_eixos()
 var v:=Vector3.ZERO
 if estado==Estado.TROPECO:
  impulso*=exp(-3.0*dt); v=_frente_solta()*impulso
 else:
  rumo=wrapf(rumo-e.x*VEL_VIRAR*dt,-PI,PI)
  var f:=_frente_solta()
  if dash_t>0.0: v=(f*dash_dir.y+f.cross(Vector3.UP)*dash_dir.x)*DASH_V
  elif e.y>0.0: v=f*(VEL_CORRE if _correndo() else VEL_SOLTO)
  elif e.y<0.0: v=-f*VEL_SOLTO*.8
  miguel.face(miguel.position+f,minf(1.0,dt*9.0))
 var novo:=miguel.position+v*dt
 var longe:=Vector2(novo.x-cultista.position.x,novo.z-cultista.position.z)
 var minimo:=minf(.7,Vector2(miguel.position.x-cultista.position.x,miguel.position.z-cultista.position.z).length()+1.5*dt)
 if longe.length()<minimo and not dele in [Inimigo.CAIDO,Inimigo.NOCAUTEADO]: # não atravessa o corpo dele (levantou colado: afasta aos poucos)
  longe=longe.normalized()*minimo; novo.x=cultista.position.x+longe.x; novo.z=cultista.position.z+longe.y
 miguel.position=Vector3(clampf(novo.x,x_min,x_max),miguel.position.y,clampf(novo.z,z-FUNDO,z+FUNDO))

func _dar_a_volta(dt: float) -> void:
 var lado: float=dash_dir.x*DASH_V/VEL_GIRO if dash_t>0.0 else _eixos().x
 if not mira or lado==0.0 or estado!=Estado.LIVRE or dele==Inimigo.AGARRADO: return
 var centro:=_mundo(cultista.position)
 var ang: float=lado*VEL_GIRO/maxf(.9,absf(cultista.position.x-miguel.position.x))*dt
 giro=wrapf(giro+ang,-PI,PI)
 origem=centro+Basis(Vector3.UP,ang)*(origem-centro)

func _no_patio(p: Vector3) -> Vector3: return Vector3(clampf(p.x,x_min,x_max),p.y,clampf(p.z,z-FUNDO,z+FUNDO))

## Girada, a linha da luta podia atravessar parede. Quem saiu volta para dentro e a linha é refeita entre os dois:
## o outro não é arrastado. (No agarrão os dois são um só, então aí a dupla inteira volta.)
func _ficar_no_patio() -> void:
 var fora:=false
 for q in [miguel,cultista]:
  var d: Vector3=_no_patio(q.position)-q.position
  if d.length()<.001: continue
  if dele==Inimigo.AGARRADO: miguel.position+=d; cultista.position+=d; origem+=d
  else: q.position+=d; fora=true
 if fora: _realinhar()

## Treino recomeçou: volta tudo para a linha original e solta a mira.
func _recomecar() -> void:
 super._recomecar()
 if pronto:
  origem=base; giro=0.0; rumo=0.0; mira=false
  if aviso_mira: aviso_mira.text=""

# ---------------------------------------------------------------- visual

## Animação "de desenho": a pose só troca 15 vezes por segundo, o jogo continua liso.
## É só aparência: o acerto é calculado antes, com a pose certa.
func _estilizar(dt: float) -> void:
 if not estilo15: return
 _t15+=dt
 var troca: bool=_t15>=1.0/15.0 or _poses.is_empty()
 if troca: _t15=fmod(_t15,1.0/15.0)
 for q in [miguel,cultista]:
  var sk: Skeleton3D=q.model.find_children("*","Skeleton3D",true,false)[0]
  if troca:
   var p: Array=[]
   for i in sk.get_bone_count(): p.append([sk.get_bone_pose_position(i),sk.get_bone_pose_rotation(i)])
   _poses[q]=p
  elif _poses.has(q):
   for i in sk.get_bone_count(): sk.set_bone_pose_position(i,_poses[q][i][0]); sk.set_bone_pose_rotation(i,_poses[q][i][1])

func _camera_costas(dt: float) -> void:
 if not pronto: return
 var c: Camera3D=game.low_camera
 var m:=miguel.position; var e:=cultista.position
 var frente:=Vector3(e.x-m.x,0,e.z-m.z) if mira else _frente_solta()
 frente=frente.normalized() if frente.length()>.05 else _frente_solta()
 var direita:=frente.cross(Vector3.UP)
 var quer:=m-frente*2.6+direita*(1.15 if mira else .95)+Vector3(0,1.85,0)         # por cima do ombro direito, sem tapar o outro
 var morreu:=estado==Estado.MORTO
 if morreu: quer=m-frente*2.4+direita*1.6+Vector3(0,2.7,0)                          # de cima, para ver ele cair
 cam_pos=quer if dt>=1.0 else cam_pos.lerp(quer,1.0-exp(-9.0*dt))
 var abalo:=Vector3(randf()-.5,randf()-.5,randf()-.5)*tremor*.08
 c.fov=52.0-5.0*zoom
 # parede ou pilar entre o Miguel e a câmera: ela chega mais perto em vez de entrar dentro
 var cabeca_dele:=m+Vector3(0,1.5,0)
 var onde_cam:=cam_pos
 var bateu:=c.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cabeca_dele,cam_pos))
 if not bateu.is_empty(): onde_cam=(bateu.position as Vector3).move_toward(cabeca_dele,.25)
 c.global_position=onde_cam+abalo
 var olha:=m+Vector3(0,.35,0) if morreu else (m.lerp(e,.75) if mira else m+frente*2.2)+Vector3(0,.95,0)
 c.look_at(olha+abalo,Vector3.UP)
 if efeitos: efeitos.aplicar(c)
 if preencher: preencher.global_position=m-frente*1.2+direita*.5+Vector3(0,1.7,0)
 luz.global_position=m-frente*.6+direita*1.3+Vector3(0,2.5,0)      # atrás do ombro: ilumina as costas dele e a frente do cultista
 luz.light_energy=3.4; luz.omni_range=8.0

## No 3D o corpo cai solto: a "linha" muda enquanto você anda, e prender o corpo a ela o arrastava atrás de você.
func _nocautear() -> void:
 super._nocautear()
 boneco.plano=false; boneco.limites=Vector2(-1e6,1e6)

## O sangue nasce no ponto certo do pátio, não na linha da luta.
func faisca(ponto: Vector3,forte: bool,lado:=1.0) -> void:
 super.faisca(_mundo(ponto),forte,lado)
 for e in [sangue_leve,sangue_forte,nevoa]:
  if e: e.rotation.y=giro

# ---------------------------------------------------------------- conferência automática

var _marca:=Vector3.ZERO; var _falhou: Array[String]=[]
func _ok(sim: bool,texto: String) -> void:
 print("3D ",("ok " if sim else "FALHOU "),texto)
 if not sim: _falhou.append(texto)

func _roteiro() -> float:
 parado=true; espera=99.0
 return _direcao()

func _conferir() -> void:
 _quadro+=1
 var t:=_quadro
 if t==2: cultista.position=miguel.position+Vector3(2.0,0,0)
 # sem mira: vira e anda para outro lado, sem ser puxado para o cultista
 _eixos_foto=Vector2.ZERO; _corre_foto=false
 if t>20 and t<55: _eixos_foto=Vector2(1,0)
 if t==56: _marca=miguel.position
 if t>56 and t<100: _eixos_foto=Vector2(0,1)
 if t==101:
  var andou:=miguel.position-_marca; andou.y=0
  _ok(not mira and andou.length()>1.0 and andou.normalized().dot(_frente_solta())>.9,"sem mira anda para onde está virado (%.2f m)"%andou.length())
  _foto("1-sem-mira")
 if t==105:
  var d:=cultista.position-miguel.position; d.y=0
  miguel.position=cultista.position-d.normalized()*1.3; miguel.position.y=cultista.position.y; rumo=atan2(-d.z,d.x)
 if t==125: socar("rapido")
 if t==175:
  _ok(acertos.size()==1,"sem mira, com ele na frente, o soco vai nele (%s)"%str(acertos))
 if t==225: rumo=wrapf(rumo+PI,-PI,PI); socar("rapido")          # depois de o jab anterior acabar
 if t==240: _ok("no_ar" in eventos,"de costas para ele, o soco sai no ar")
 if t==260: _mirar(true); _ok(mira,"Tab trava a mira")
 if t==280: _marca=miguel.position; dash(Vector2(0,-1))
 if t==300: _ok(miguel.position.distance_to(_marca)>.7,"passo rápido para trás (%.2f m em %.2f s)"%[miguel.position.distance_to(_marca),DASH_S])
 if t==310: _marca=miguel.position; dash(Vector2(1,0))
 if t==330: _ok(miguel.position.distance_to(_marca)>.5,"passo rápido de lado (%.2f m)"%miguel.position.distance_to(_marca)); _foto("2-com-mira")
 if t==340: cultista.position=miguel.position+(cultista.position-miguel.position).normalized()*3.2; _realinhar(); acertos.clear(); _marca=miguel.position
 if t==345: _na_linha(func(): _iniciar("voadora"))
 if t==368: _foto("3-voadora-no-ar")
 if t==430:
  _ok(acertos==["voadora"] and miguel.position.distance_to(_marca)>1.6,"a voadora atravessa a distância e acerta (andou %.2f m, %s)"%[miguel.position.distance_to(_marca),str(acertos)])
 if t==700: _mirar(true); defender(true)
 if t==760: _foto("4-bloqueio"); _marca=miguel.bone_point("RightHand")
 if t==800: _ok(miguel.bone_point("RightHand").distance_to(_marca)<.03,"bloqueando, o braço fica parado (mexeu %.3f m)"%miguel.bone_point("RightHand").distance_to(_marca)); defender(false); estilo15=true
 if t==840: _foto("5-estilo15")
 if t==860:
  print("3D_TESTE: ","OK" if _falhou.is_empty() else "FALHOU "+str(_falhou))
  get_tree().quit()

func _foto(nome: String) -> void:
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(pasta+"/"+nome+".png")
