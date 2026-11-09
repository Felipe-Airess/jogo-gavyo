extends "res://prototipo/camera.gd"
## Enquadramentos próprios do capítulo; ombro/fuga/frestas continuam compartilhados.
var _ruido:=FastNoiseLite.new()
var _tempo:=0.0
func update(dt: float) -> void:
 camera.h_offset=0; camera.v_offset=0
 var trauma_antes: float=trauma
 _update_chapter(dt)
 # O trauma decai mais devagar que no protótipo (o susto dura ~0,8 s).
 trauma=maxf(0,trauma_antes-dt*1.3)
 _tremer(dt)
 _balancar(dt)
 _atualizar_bracos(dt)

## Balanço ao andar/correr (Felipe, 09/11): forte correndo, leve andando, nada
## parado. Só desvio óptico e rolagem da lente; "reduzir efeitos" atenua.
var _fase_passo:=0.0
var _bob:=0.0
func _balancar(dt: float) -> void:
 if not game.started or game.paused or mode not in ["third_person","first_person"]:
  _bob=move_toward(_bob,0.0,dt*4.0); return
 var p=game.player
 var v: float=Vector2(p.velocity.x,p.velocity.z).length() if p.is_on_floor() else 0.0
 var alvo: float=0.0 if v<.3 else (1.0 if v>2.5 else .35)
 _bob=move_toward(_bob,alvo,dt*3.0)
 _fase_passo+=dt*(10.5 if v>2.5 else 7.0)
 var r: float=.25 if bool(game.opcoes.get("reduzir",false)) else 1.0
 var a: float=_bob*r*(.07 if mode=="first_person" else .05)
 camera.v_offset+=absf(sin(_fase_passo))*a*1.2-a*.6
 camera.h_offset+=sin(_fase_passo*.5)*a*.8
 camera.rotate_object_local(Vector3.FORWARD,sin(_fase_passo*.5)*_bob*r*.014)

## Braços em primeira pessoa (fuga) e mão com o celular ao gravar. Peça à
## parte presa à câmera: não mexe em nenhum osso do modelo de Miguel.
var bracos: Node3D
var _braco: Array=[]
var _celular_mao: Node3D
func _montar_bracos() -> void:
 bracos=Node3D.new(); bracos.name="BracosPrimeiraPessoa"; camera.add_child(bracos)
 var manga:=StandardMaterial3D.new(); manga.albedo_color=Color(.88,.88,.85)
 var verde:=StandardMaterial3D.new(); verde.albedo_color=Color(.16,.42,.28)
 var pele:=StandardMaterial3D.new(); pele.albedo_color=Color(.45,.30,.21)
 # Leve emissão: lê no escuro como a lanterna iluminando de perto.
 for m in [manga,verde,pele]: m.emission_enabled=true; m.emission=m.albedo_color; m.emission_energy_multiplier=.35
 for lado in [-1.0,1.0]:
  var ombro:=Node3D.new(); ombro.position=Vector3(lado*.24,-.34,-.10); bracos.add_child(ombro)
  # Em primeira pessoa só se vê o fim da manga, o antebraço e a mão.
  for parte in [[Vector3(.1,.1,.12),Vector3(0,0,-.04),manga],[Vector3(.105,.105,.03),Vector3(0,0,-.11),verde],
   [Vector3(.072,.072,.2),Vector3(0,0,-.22),pele],[Vector3(.085,.04,.09),Vector3(0,-.005,-.36),pele]]:
   var m:=MeshInstance3D.new(); var b:=BoxMesh.new(); b.size=parte[0]; m.mesh=b; m.material_override=parte[2]
   m.position=parte[1]; m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ombro.add_child(m)
  _braco.append(ombro)
 # Celular na mão direita (aparece ao gravar).
 _celular_mao=Node3D.new(); _braco[1].add_child(_celular_mao); _celular_mao.position=Vector3(-.02,.04,-.52)
 var corpo:=MeshInstance3D.new(); var cb:=BoxMesh.new(); cb.size=Vector3(.075,.145,.01); corpo.mesh=cb
 var preto:=StandardMaterial3D.new(); preto.albedo_color=Color(.04,.04,.05); corpo.material_override=preto
 _celular_mao.add_child(corpo)
 var tela:=MeshInstance3D.new(); var tb:=BoxMesh.new(); tb.size=Vector3(.066,.128,.002); tela.mesh=tb
 var luz:=StandardMaterial3D.new(); luz.albedo_color=Color(.85,.9,1); luz.emission_enabled=true; luz.emission=Color(.7,.8,1); luz.emission_energy_multiplier=1.5
 tela.material_override=luz; tela.position=Vector3(0,0,.006); _celular_mao.add_child(tela)
 # Tela virada para a câmera (o antebraço já vem inclinado para cima).
 _celular_mao.rotation=Vector3(-.65,-.3,0)

func _atualizar_bracos(dt: float) -> void:
 var mostrar: bool=game.started and not game.player.dead and mode in ["first_person","recording"]
 if not mostrar:
  if bracos!=null: bracos.visible=false
  return
 if bracos==null: _montar_bracos()
 bracos.visible=true
 var gravando: bool=mode=="recording"
 _celular_mao.visible=gravando
 var p=game.player
 var v: float=Vector2(p.velocity.x,p.velocity.z).length()
 var corre: float=clampf(v/3.8,0,1)
 for i in 2:
  var ombro: Node3D=_braco[i]
  var lado: float=-1.0 if i==0 else 1.0
  if gravando and i==1:
   # Celular erguido à frente, tremendo um pouco.
   ombro.position=Vector3(.10,-.26,-.06); ombro.rotation=Vector3(.65+sin(_tempo*9.0)*.01,.35,0)
  elif gravando:
   ombro.position=Vector3(-.30,-.42,-.15); ombro.rotation=Vector3(-.2,0,0)
  else:
   # Correndo: braços balançam em oposição, no ritmo do passo.
   # Correndo: antebraços vêm dos cantos de baixo, inclinados para o centro,
   # e balançam em oposição no ritmo do passo.
   var bal: float=sin(_fase_passo*.5+(0.0 if i==0 else PI))
   ombro.position=Vector3(lado*(.24-.03*bal*corre),-.34+bal*.06*corre,-.10-bal*.06*corre)
   ombro.rotation=Vector3(.45+bal*.3*corre,-lado*.45,lado*.15)

## Tremor (pedido de Felipe, 09/11): susto = trauma forte e curto; tensão =
## tremor contínuo e fino. Só desvio óptico (h/v_offset) e rolagem da lente:
## nunca move corpo, ossos ou a colisão da câmera.
func _tremer(dt: float) -> void:
 _tempo+=dt
 if game.paused or not game.started: return
 _ruido.frequency=.45   # ~12 tremidas por segundo com t a 26/s
 var tensao: float=0.0
 if game.medo!=null: tensao=game.medo.tensao
 elif game.phase in ["investigate","chase"]: tensao=game.pressure.value
 var forte: float=trauma*trauma
 var fino: float=pow(clampf((tensao-.35)/.65,0,1),1.5)
 var amp: float=forte*.22+fino*.035
 if bool(game.opcoes.get("reduzir",false)): amp*=.2
 var rol: float=forte*.07+fino*.012
 if amp<=.0001: return
 var t: float=_tempo*(26.0+forte*14.0)
 camera.h_offset+=_ruido.get_noise_2d(t,0)*amp
 camera.v_offset+=_ruido.get_noise_2d(0,t)*amp*.8
 camera.rotate_object_local(Vector3.FORWARD,_ruido.get_noise_2d(t,77.0)*rol)
 if game.medo!=null and game.medo.fov_soco>0: camera.fov-=game.medo.fov_soco*dt*6.0

func _update_chapter(dt: float) -> void:
 if not game.started:
  _titulo(dt); return
 if game.recording and game.phase=="investigate":
  mode="recording"
  camera.global_position=game.recording_eye()
  camera.look_at(camera.global_position+direction()*5)
  camera.fov=55
  game.player.model.visible=false
  _update_occluders()
  previous_mode=mode
  return
 if game.phase not in ["intro","sighting","discovery","gate_jump","ending","cozinha","duto","laboratorio"]:
  super.update(dt)
  return
 mode=game.phase
 var at=Vector3.ZERO
 var target: Vector3=game.player.position+Vector3.UP*1.2
 var fov=58.0
 game.player.model.visible=true
 if mode=="intro" and game.abertura!=null:
  var shot: Array=game.abertura.shot(); at=shot[0]; target=shot[1]; fov=shot[2]
 elif mode=="laboratorio" and game.laboratorio!=null:
  var shot: Array=game.laboratorio.shot(); at=shot[0]; target=shot[1]; fov=shot[2]
 elif mode=="duto" and game.ventilacao!=null:
  var shot: Array=game.ventilacao.shot(); at=shot[0]; target=shot[1]; fov=shot[2]
 elif mode=="cozinha" and game.cozinha!=null:
  var shot: Array=game.cozinha.shot(); at=shot[0]; target=shot[1]; fov=shot[2]
 elif mode=="sighting":
  at=game.player.position+Vector3.UP*1.6
  target=at+direction()*4
  game.player.model.visible=false
 elif mode=="discovery":
  var pursuer=game.pursuer
  var t=game.discovery_clock
  var offset: Vector3=(game.player.position-pursuer.position).normalized()
  if t<1.1:
   at=pursuer.position+offset*1.25+Vector3.UP*.20
   target=pursuer.position+Vector3.UP*.15
  elif t<2.2 or (t>=3.3 and t<4.4):
   at=game.player.position+Vector3(-1.2,1.5,1.2)
   target=game.player.bone_point("RightHand")
  elif t<3.3:
   target=pursuer.bone_point("RightHand")
   at=target+offset*.8+Vector3.UP*.1
  elif t<5.7:
   target=pursuer.bone_point("Head")
   at=target+offset*.65
   fov=42
  else:
   at=game.player.position+Vector3(-.75,1.5,1.1)
   target=game.player.bone_point("Head")
 elif mode=="gate_jump":
  at=game.school.gate_at+Vector3(3,2.8,3.5)
  target=game.player.position+Vector3.UP*.9
 elif mode=="ending":
  var shot: Array=_final(game.ending_clock); at=shot[0]; target=shot[1]; fov=shot[2]
 camera.global_position=at
 if at.distance_squared_to(target)>.0001: camera.look_at(target)
 camera.fov=lerpf(camera.fov,fov,1-exp(-9*dt))
 _update_occluders()
 previous_mode=mode

## Tela de título: passeio lento pela escola à noite (neblina, luar).
func _titulo(dt: float) -> void:
 mode="titulo"
 # Fundo do menu (Felipe, 09/11): Miguel deitado na salinha, câmera por cima.
 var p=game.player
 var s: Vector3=game.school.spawn
 if p.position.distance_to(s)>.05 or not p.has_meta("titulo_deitado"):
  p.position=s; p.velocity=Vector3.ZERO; p.face(s+Vector3(1,0,0),1.0)
  p.start_action("deitado"); p.set_meta("titulo_deitado",true)
 p.animate(dt)
 var t: float=Time.get_ticks_msec()/1000.0
 camera.global_position=s+Vector3(.35+sin(t*.2)*.05,2.55,.55)
 camera.look_at(s+Vector3(.1,.25,0))
 camera.fov=60
 p.model.visible=true

## Final cinematográfico (decisão de Felipe: mesmo roteiro, mais cinema).
## [posição, alvo, fov] por plano; cortes secos entre planos.
func _final(t: float) -> Array:
 var casa: Vector3=game.ending_set.house_at
 var p=game.player
 var fora: Vector3=p.position-game.school.gate_at; fora.y=0; fora=fora.normalized()
 var lado: Vector3=fora.cross(Vector3.UP).normalized()
 if t<3.5:
  # Rua, câmera baixa: Miguel do lado de fora; a escola e o perseguidor atrás da grade.
  var peito: Vector3=p.position+Vector3.UP*1.2
  for c in [fora*3.2+lado*1.3+Vector3.UP*.45,fora*3.2-lado*1.3+Vector3.UP*.45,fora*2.2+Vector3.UP*1.0,fora*1.4+Vector3.UP*1.6,Vector3.UP*2.6+fora*.6]:
   var pos: Vector3=p.position+c
   if game.visible_between(pos,peito) and game.visible_between(pos,game.school.gate_at+Vector3.UP*1.9):
    return [pos,game.school.gate_at+Vector3.UP*1.9,52.0]
  return [p.position+fora*1.2+Vector3.UP*1.7,game.school.gate_at+Vector3.UP*1.9,58.0]
 if t<6.5:
  var mao: Vector3=p.bone_point("RightHand")
  return [mao+(fora+lado*.6).normalized()*.55+Vector3.UP*.25,mao,38.0]
 if t<9.5:
  var u: float=clampf((t-6.5)/3.0,0,1)
  return [(casa+Vector3(8,6,14)).lerp(casa+Vector3(4.5,3.2,8.5),u),casa+Vector3(0,1,0),50.0]
 if t<13.0:
  var u2: float=clampf((t-9.5)/3.5,0,1)
  var fone: Vector3=game.ending_set.phone.global_position
  return [(casa+Vector3(-1.2,1.7,2.8)).lerp(fone+Vector3(.5,.45,.55),u2),fone.lerp(casa+Vector3(-2.6,1.0,-1.5),1.0-u2),48.0]
 if t<16.0 and is_instance_valid(game.ending_set.felipe):
  var h: Vector3=game.ending_set.felipe.bone_point("Head")
  return [h+Vector3(.15,0,.85),h,36.0]
 return [casa+Vector3(0,2.2,3.2),casa+Vector3(0,1,-.5),55.0]
