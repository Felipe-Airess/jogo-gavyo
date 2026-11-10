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

## Corpo em primeira pessoa (fuga) e celular na mão ao gravar (Felipe, 09/11:
## "use o modelo do miguel"). Uma segunda cópia do modelo aprovado de Miguel
## acompanha a câmera, só com braços e mãos (malha derivada em memória), e toca
## os clipes de verdade (Sprint/Walk/Idle pela velocidade; U_Celular ao gravar).
## Nenhum osso é escrito: o código só lê ombros/mão para ancorar na lente.
const OMBROS:=Vector3(0,.18,.04)   # meio dos ombros em relação à lente (espaço da câmera)
const INCLINA_CORRENDO:=.0       # braços inclinados à frente (rad) para entrarem no quadro
const MAO_GRAVANDO:=Vector3(.11,-.14,-.40)  # celular no canto de baixo à direita (espaço da câmera)
var bracos: CharacterBody3D   # a cópia de Miguel (nome mantido pelos testes)
var _celular_mao: Node3D
func _montar_bracos() -> void:
 bracos=game.PERSON.new(); bracos.name="MiguelPrimeiraPessoa"; bracos.cinematic_friend=true
 bracos.model_role="miguel"
 game.add_child(bracos); bracos.setup(game,game.player.position,false)
 bracos.collision_layer=0; bracos.collision_mask=0
 _escala=bracos.model.scale
 for area in bracos.hurt_areas: area.collision_layer=0; area.collision_mask=0; area.monitoring=false; area.monitorable=false
 for m in bracos.model.find_children("*","MeshInstance3D",true,false):
  m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if m.skin!=null: m.mesh=_so_bracos(m)
 # Celular preso à mão direita (só lê o osso).
 var mao:=BoneAttachment3D.new(); mao.bone_name="RightHand"; bracos.rig.add_child(mao)
 _celular_mao=Node3D.new(); _celular_mao.visible=false; mao.add_child(_celular_mao)
 var corpo:=MeshInstance3D.new(); var cb:=BoxMesh.new(); cb.size=Vector3(.075,.012,.145); corpo.mesh=cb
 var preto:=StandardMaterial3D.new(); preto.albedo_color=Color(.04,.04,.05); corpo.material_override=preto
 _celular_mao.add_child(corpo)
 var tela:=MeshInstance3D.new(); var tb:=BoxMesh.new(); tb.size=Vector3(.066,.002,.128); tela.mesh=tb
 var luz:=StandardMaterial3D.new(); luz.albedo_color=Color(.85,.9,1); luz.emission_enabled=true; luz.emission=Color(.45,.55,.75); luz.emission_energy_multiplier=.6
 tela.material_override=luz; tela.position=Vector3(0,-.007,0); _celular_mao.add_child(tela)
 _celular_mao.position=Vector3(0,.09,.03)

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
 var frente: Vector3=-camera.global_basis.z; frente.y=0
 if frente.length()<.01: frente=p.facing
 frente=frente.normalized()
 # O clipe segue o movimento real de Miguel.
 bracos.velocity=Vector3(p.velocity.x,0,p.velocity.z)
 bracos.crouched=p.crouched
 bracos.facing=frente
 var yaw: float=atan2(frente.x,frente.z)
 var v: float=Vector2(p.velocity.x,p.velocity.z).length()
 _inclina=move_toward(_inclina,0.0 if gravando else INCLINA_CORRENDO*clampf(.45+v/3.8*.55,0,1),dt*2.0)
 bracos.model.basis=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-_inclina)*Basis.from_scale(_escala)
 if gravando:
  if bracos.motion.requested!="novo/U_Celular" or _fim_celular(): bracos.start_action("novo/U_Celular",1.0)
 else:
  bracos.play("correr" if v>2.5 else "andaFrente")
 bracos.animate(dt)
 # O corpo acompanha a lente: ao gravar, ancorado na mão (celular no quadro);
 # senão, nos ombros (os braços do clipe balançam de baixo para o quadro).
 var alvo: Vector3; var ancora: Vector3
 if gravando:
  alvo=camera.global_transform*MAO_GRAVANDO; ancora=bracos.bone_point("RightHand")
 else:
  alvo=camera.global_transform*OMBROS
  ancora=(bracos.bone_point("LeftUpperArm")+bracos.bone_point("RightUpperArm"))*.5
 bracos.global_position+=alvo-ancora

var _inclina:=0.0
## Malha derivada em memória só com braços e mãos (o arquivo aprovado não muda):
## mantém os triângulos cujos vértices pesam mais nos ossos do braço.
func _so_bracos(m: MeshInstance3D) -> ArrayMesh:
 var rig: Skeleton3D=bracos.rig
 var braco: Array[bool]=[]
 for i in m.skin.get_bind_count():
  var nome: String=m.skin.get_bind_name(i)
  if nome.is_empty(): nome=rig.get_bone_name(m.skin.get_bind_bone(i))
  braco.append(nome.contains("Arm") or nome.contains("Hand") or nome.contains("Thumb") or nome.contains("Index")
   or nome.contains("Middle") or nome.contains("Ring") or nome.contains("Little"))
 var saida:=ArrayMesh.new()
 for sup in m.mesh.get_surface_count():
  var arr: Array=m.mesh.surface_get_arrays(sup)
  var ossos=arr[Mesh.ARRAY_BONES]; var pesos=arr[Mesh.ARRAY_WEIGHTS]
  var n: int=arr[Mesh.ARRAY_VERTEX].size()
  var por: int=ossos.size()/maxi(n,1)
  var ok:=PackedByteArray(); ok.resize(n)
  for v in n:
   var soma:=0.0
   for k in por:
    if braco[int(ossos[v*por+k])]: soma+=float(pesos[v*por+k])
   ok[v]=1 if soma>.5 else 0
  var idx=arr[Mesh.ARRAY_INDEX]
  if idx==null: idx=PackedInt32Array(range(n))
  var novos:=PackedInt32Array()
  for t in range(0,idx.size(),3):
   if ok[idx[t]] and ok[idx[t+1]] and ok[idx[t+2]]: novos.append_array([idx[t],idx[t+1],idx[t+2]])
  arr[Mesh.ARRAY_INDEX]=novos
  saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},m.mesh.surface_get_format(sup) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
  var mat=m.get_active_material(sup)
  if mat is BaseMaterial3D:
   # Leve emissão da própria textura: lê no escuro como a lanterna de perto.
   mat=mat.duplicate(); mat.emission_enabled=true; mat.emission=Color(1,1,1)
   mat.emission_texture=mat.albedo_texture; mat.emission_energy_multiplier=.06
  saida.surface_set_material(sup,mat)
 return saida
var _escala:=Vector3.ONE
## U_Celular não é cíclico: reinicia pouco antes do fim para segurar o celular.
func _fim_celular() -> bool:
 var no=String(bracos.motion.playback.get_current_node())
 if not no.begins_with("novo__U_Celular"): return true
 return bracos.motion.playback.get_current_play_position()>bracos.anim.get_animation("novo/U_Celular").length-.3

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
 # Cena da morte (morte.gd): punhalada, queda e Miguel arrastado.
 if game.morte!=null and game.morte.ativa and game.escape_blackout>game.PRETO:
  mode="morte"
  var shot_m: Array=game.morte.shot()
  camera.global_position=shot_m[0]; camera.look_at(shot_m[1]); camera.fov=shot_m[2]
  game.player.model.visible=true
  previous_mode=mode
  return
 if game.recording and game.phase=="investigate":
  mode="recording"
  camera.global_position=game.recording_eye()
  camera.look_at(camera.global_position+direction()*5)
  camera.fov=55
  game.player.model.visible=false
  _update_occluders()
  previous_mode=mode
  return
 if game.phase not in ["intro","sighting","discovery","gate_jump","ending","cozinha","duto","laboratorio","danca"]:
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
 elif mode=="danca" and game.empanados!=null:
  var shot: Array=game.empanados.shot(); at=shot[0]; target=shot[1]; fov=shot[2]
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
    # Miguel inteiro no quadro e a grade atrás dele.
    return [pos,peito.lerp(game.school.gate_at+Vector3.UP*1.9,.35),56.0]
  return [p.position+fora*1.2+Vector3.UP*1.7,game.school.gate_at+Vector3.UP*1.9,58.0]
 if t<6.5:
  # Por cima do ombro: a tela do celular enviando o vídeo.
  var mao: Vector3=p.bone_point("RightHand")
  var cab: Vector3=p.bone_point("Head")
  var tras: Vector3=mao-cab; tras.y=0; tras=-tras.normalized() if tras.length()>.05 else -fora
  var lado_m: Vector3=tras.cross(Vector3.UP).normalized()
  return [cab+tras*.6-lado_m*.25+Vector3.UP*.26,mao,42.0]
 var es=game.ending_set
 if t<9.5:
  # Rua escura, a janela acesa da casa de Felipe; aproxima devagar.
  var u: float=smoothstep(6.5,9.5,t)
  return [(casa+Vector3(-3.2,1.5,12.5)).lerp(casa+Vector3(-1.6,1.6,8.2),u),casa+Vector3(.9,1.4,1.5),50.0]
 var canto: Vector3=casa+Vector3(3.3,2.2,3.0)
 if t<11.4:
  # Quarto: Bola no videogame, Felipe na rede.
  return [canto,casa+Vector3(-.8,.9,-.6),58.0]
 var fone: Vector3=es.phone.global_position
 if t<es.SENTA:
  # O celular vibra no peito de Felipe.
  return [fone+Vector3(.35,.4,.45),fone,40.0]
 if t<16.0 and is_instance_valid(es.felipe):
  var h: Vector3=es.felipe.bone_point("Head")
  var v: float=smoothstep(es.SENTA,16.0,t)
  return [h+Vector3(.12,.02,1.05-.25*v),h,36.0]
 return [casa+Vector3(.2,1.7,3.2),casa+Vector3(-.4,1.0,-1.0),60.0]
