extends "res://lateral/patio3d.gd"
## A luta no meio do capítulo: começa onde o cultista alcançou o Miguel, respeita as paredes de verdade e,
## quando acaba, devolve o jogo à história. Vencendo, o cultista fica nocauteado; perdendo, segue a cena de morte.
signal acabou(venceu: bool)

# Difícil, mas possível: apanhar custa caro e a cabeça dele aguenta mais.
const DUREZA:=1.7                # três golpes limpos matam
const BLOQUEIO:=.30
const CABECA_A_MAIS:=1.25
const DESFECHO_S:=3.2            # tempo para ver o fim antes de voltar à história

var _montada:=false
var _fim:=-1.0; var _venceu:=false; var _saiu:=false
var _nos:={}                     # o que já existia, para apagar só o que a luta criou
var _salvo:={}

func _ready() -> void:
 _guardar_estado()
 if mundo.touch!=null: mundo.touch.release_all(); mundo.touch.visible=false; mundo.touch.process_mode=Node.PROCESS_MODE_DISABLED   # os de furtividade saem
 super._ready()
 _montada=true
 chao_y=lugar_m.y
 miguel.position=lugar_m; cultista.position=lugar_c
 miguel.health=maxf(35.0,float(_salvo.vida))        # quem chega machucado ainda tem uma chance
 dureza=DUREZA; chance_bloqueio=BLOQUEIO; CABECA_MAX*=CABECA_A_MAIS
 origem=miguel.position; base=miguel.position
 _realinhar(true); _mirar(true)
 cam_pos=_lugar_livre(Vector3.ZERO,miguel.position+Vector3(0,1.7,0)-(cultista.position-miguel.position).normalized()*2.0)
 mira_cam=(miguel.position+cultista.position)*.5+Vector3(0,1.3,0)      # começa já no lugar, sem atravessar a sala
 if aviso_tipo:
  var tela:=get_viewport().get_visible_rect().size
  aviso_tipo.position=Vector2(0,56); aviso_tipo.size=Vector2(tela.x,40); aviso_tipo.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  aviso_tipo.add_theme_font_size_override("font_size",22)
  aviso_tipo.text="J soco    I chute    K defesa    H todos os comandos"; nome_t=7.0

func _guardar_estado() -> void:
 var m: CharacterBody3D=mundo.player; var c: CharacterBody3D=alvo
 _salvo={"toque":mundo.touch.visible if mundo.touch!=null else false,"vida":m.health,"fov":mundo.low_camera.fov,"brilho":mundo.brilho,"filme":mundo.film_enabled,
  "cam":mundo.low_camera.global_transform,"hud":mundo.hud.visible}
 for par in [["m",m],["c",c]]:
  var q: CharacterBody3D=par[1]
  _salvo[par[0]]={"camada":q.collision_layer,"mascara":q.collision_mask,"modelo":q.model.transform,"estado":q.state}
 for no in [mundo,m,c,m.rig,c.rig,mundo.low_camera.get_parent()]:
  _nos[no]=no.get_children()

# ---------------------------------------------------------------- câmera de ambiente fechado
# A câmera do pátio conta com espaço: dentro de sala ela ia parar atrás da parede. Aqui só vale um ponto de onde
# as DUAS cabeças apareçam, do mais aberto para o mais perto, o mais próximo possível do ângulo pretendido.
const RAIOS:=[2.5,2.0,1.6,1.2,.9]
const ALTURAS:=[.3,.65]
const ANGULOS:=[0.0,30.0,-30.0,60.0,-60.0,90.0,-90.0,120.0,-120.0,150.0,-150.0,180.0]
var _vista:=[]                       # [raio, altura, ângulo] em uso: só muda quando deixa de servir

func _livre_ate(de: Vector3,ate: Vector3,folga:=0.0) -> bool:
 var alem:=ate+(ate-de).normalized()*folga
 return _raio(de,alem).is_empty()

func _serve(p: Vector3,cab_m: Vector3,cab_c: Vector3) -> bool:
 return p.distance_to(cab_m)>.8 and p.distance_to(cab_c)>.8 and _livre_ate(cab_m,p,.18) and _livre_ate(cab_c,p,.18)

## O tronco ou a cabeça do Miguel ficam na frente da cabeça do cultista, vistos deste ponto?
func _cobre(p: Vector3,cab_c: Vector3) -> bool:
 var meio_m: Vector3=miguel.bone_point("UpperChest")
 var a:=Geometry3D.get_closest_points_between_segments(p,cab_c,miguel.bone_point("Hips"),meio_m)
 var b:=Geometry3D.get_closest_points_between_segments(p,cab_c,meio_m,miguel.bone_point("Head"))
 return (a[0].distance_to(a[1])<.24 and a[0].distance_to(cab_c)>.24) or (b[0].distance_to(b[1])<.2 and b[0].distance_to(cab_c)>.2)

func _lugar_livre(_pivo: Vector3,quer: Vector3) -> Vector3:
 var cab_m: Vector3=miguel.bone_point("Head"); var cab_c: Vector3=cultista.bone_point("Head")
 var meio: Vector3=(cab_m+cab_c)*.5
 var pref:=Vector3(quer.x-meio.x,0,quer.z-meio.z)
 pref=pref.normalized() if pref.length()>.05 else Vector3(0,0,1)
 var em:=func(v: Array) -> Vector3: return meio+pref.rotated(Vector3.UP,deg_to_rad(v[2]))*float(v[0])+Vector3(0,float(v[1]),0)
 if not _vista.is_empty() and float(_vista[0])>=1.6 and _serve(em.call(_vista),cab_m,cab_c) and not _cobre(em.call(_vista),cab_c): return em.call(_vista)
 for tolera in [false,true]:          # primeiro só pontos em que o Miguel não tampa; na falta, aceita
  for r in RAIOS:
   for h in ALTURAS:
    for g in ANGULOS:
     var v:=[r,h,g]
     var p: Vector3=em.call(v)
     if _serve(p,cab_m,cab_c) and (tolera or not _cobre(p,cab_c)): _vista=v; return p
 _vista=[]
 return meio+Vector3(0,.9,0)+pref*.35          # encurralado: de cima, rente aos dois

func _sem_tapar(quer: Vector3,_dt: float) -> Vector3: return quer
func _afastar(_pivo: Vector3,pos: Vector3) -> Vector3:
 # o caminho suave de um ponto ao outro pode raspar numa parede: nesse quadro, pula direto para o ponto bom
 var cab_m: Vector3=miguel.bone_point("Head"); var cab_c: Vector3=cultista.bone_point("Head")
 return pos if _livre_ate(cab_m,pos,.12) and _livre_ate(cab_c,pos,.12) else _lugar_livre(Vector3.ZERO,pos)

# Não existe muro de treino nem limite de pátio aqui: quem limita são as paredes da escola.
func _criar_muro() -> void: pass
func _no_patio(p: Vector3) -> Vector3: return p

## O fim do nocaute (ou da morte) no treino recomeçava a luta; aqui ele encerra.
func _recomecar() -> void:
 if not _montada: super._recomecar()

func _physics_process(dt: float) -> void:
 if _saiu: return
 var antes_m: Vector3=miguel.position; var antes_c: Vector3=cultista.position
 super._physics_process(dt)
 _barrar_parede(miguel,antes_m)
 if not dele in [Inimigo.NOCAUTEADO,Inimigo.AGARRADO]: _barrar_parede(cultista,antes_c)
 if _fim<0.0:
  if dele==Inimigo.NOCAUTEADO: _fim=DESFECHO_S; _venceu=true
  elif estado==Estado.MORTO: _fim=DESFECHO_S; _venceu=false
 else:
  _fim-=dt
  if _fim<=0.0: encerrar(_venceu)

## A linha da luta não sabe de parede: se o passo atravessaria uma, o corpo desliza junto dela.
func _barrar_parede(q: CharacterBody3D,de: Vector3) -> void:
 var v:=q.position-de; v.y=0.0
 if v.length()<.001 or v.length()>2.0: return
 var altura:=Vector3(0,.9,0)
 var bateu:=q.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de+altura,de+altura+v+v.normalized()*.3))
 if bateu.is_empty() or absf(bateu.normal.y)>.5: return
 var n:=Vector3(bateu.normal.x,0,bateu.normal.z).normalized()
 q.position=de+v-n*minf(0.0,v.dot(n))
 _realinhar()

## Desfaz tudo o que a luta montou e devolve os dois à história.
func encerrar(venceu: bool) -> void:
 if _saiu: return
 _saiu=true; _venceu=venceu
 set_process(false); set_physics_process(false); set_process_input(false)
 var m: CharacterBody3D=miguel; var c: CharacterBody3D=cultista
 var vida: float=m.health
 corpo_miguel.limpar()
 for par in [["m",m],["c",c]]:
  var q: CharacterBody3D=par[1]; var d: Dictionary=_salvo[par[0]]
  tocadores[q].stop(); tocadores[q].queue_free()
  var caido: bool=venceu and q==c
  if not caido:
   q.model.transform=d.modelo; q.collision_layer=d.camada; q.collision_mask=d.mascara
   q.motion.tree.active=true; q.state="idle"
   q.motion.playback.start("Locomocao"); q.motion.tree.advance(0.0)      # religada, a máquina de estados recomeça parada
 for no in _nos:
  if not is_instance_valid(no): continue
  for f in no.get_children():
   if not f in _nos[no] and f!=self: f.queue_free()
 mundo.low_camera.fov=_salvo.fov; mundo.low_camera.global_transform=_salvo.cam
 mundo.brilho=_salvo.brilho; mundo.aplicar_brilho()
 mundo.film_enabled=_salvo.filme; mundo._resize_low()
 mundo.hud.visible=_salvo.hud
 mundo.sound.espelho=Callable()
 Engine.time_scale=1.0
 if toque!=null: toque.soltar_tudo()
 if mundo.touch!=null: mundo.touch.visible=_salvo.toque; mundo.touch.process_mode=Node.PROCESS_MODE_INHERIT
 m.health=maxf(1.0,vida) if venceu else vida
 # a cena de morte é filmada para o lugar onde ele foi pego (no canto onde caiu, a câmera ia para dentro da parede)
 if not venceu: m.position=lugar_m; c.position=lugar_c; m.velocity=Vector3.ZERO; c.velocity=Vector3.ZERO
 mundo.set_process(true); mundo.set_physics_process(true); mundo.set_process_input(true); mundo.set_process_unhandled_input(true)
 acabou.emit(venceu)
 queue_free()
