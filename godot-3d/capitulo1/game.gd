extends "res://prototipo/game.gd"
## Capítulo 1 integrado. Mantém a revisão 2 como referência separada.
const CAMPUS=preload("res://capitulo1/mapa/escola_grade.gd")
const NIVEL=preload("res://capitulo1/nivel.gd")
const PERSON=preload("res://capitulo1/ator.gd")
const CHAPTER_HUD=preload("res://capitulo1/hud.gd")
const CHAPTER_CAMERA=preload("res://capitulo1/camera.gd")
const TOUCH=preload("res://capitulo1/toque.gd")
const ESCAPE=preload("res://capitulo1/escape.gd")
var escape=ESCAPE.new()
var escape_blackout:=0.0
var escape_advantage_until:=0.0
## O item opcional consome um único uso contra cultista comum.
var finisher_item_available:=false
var objectives: Node
var touch: CanvasLayer
var bag_found:=false
var alert_spread:=false
var video_recorded:=false
var recording:=false
var record_time:=0.0
var phone_light:=false
var flashlight: SpotLight3D
var before_ritual:=false
var fatigue:=0.0
var mouse_held:=false
var carried: Node3D
var tool_active: Dictionary={}
var tool_progress: Dictionary={}
var tool_inventory: Array[String]=[]
var world_objects: Array[Dictionary]=[]
var tools: Array[Dictionary]=[]
var disturbance:=Vector3.ZERO
var disturbance_until:=0.0
var distraction_count:=0
var last_distraction:=Vector3.ZERO
var last_distraction_time:=-100.0
var sighting_seen:=false
var story_clock:=0.0
var ending_clock:=0.0
const FINAL_DURACAO:=19.0
var ambient_filter: CanvasLayer
var filter_rect: TextureRect
var film_enabled:=true
var tool_prop: Node3D
var gate_from:=Vector3.ZERO
var gate_to:=Vector3.ZERO
var gate_grip_topo:=Vector3.ZERO
var gate_grip:=Vector3.ZERO
var gate_grip_phase:=.18
var burst_clock:=0.0
var fleeing_return:=false
var ending_set: Node3D
var phone_prop: Node3D
var breathing: AudioStreamPlayer
var pressure=preload("res://capitulo1/pressao.gd").new()
var walk_mode:=false
var walk_actor_states: Array=[]
var tension: AudioStreamPlayer
var sound: Node
var gate_sound_played:=false
var scare_played:=false
var scare_time:=0.0
var silhouette: Node3D
var death_count:=0
var gallery: Node
var spawn_style:=0

const ABERTURA=preload("res://capitulo1/abertura.gd")
const COZINHA=preload("res://capitulo1/cozinha.gd")
const PERCEPCAO=preload("res://capitulo1/percepcao.gd")
const VENTILACAO=preload("res://capitulo1/ventilacao.gd")
const BIBLIOTECA=preload("res://capitulo1/biblioteca.gd")
const LABORATORIO=preload("res://capitulo1/laboratorio.gd")
const FUGA=preload("res://capitulo1/fuga.gd")
const MEDO=preload("res://capitulo1/medo.gd")
var medo: RefCounted
const CAMINHO=preload("res://capitulo1/caminho.gd")
var caminho: RefCounted
var mobilia: RefCounted
const CELULAR=preload("res://capitulo1/celular.gd")
var observacao: RefCounted
var celular: CanvasLayer
const PARKOUR=preload("res://capitulo1/parkour.gd")
var parkour: RefCounted
var _ctrl_antes:=false
var fuga=FUGA.new()
var laboratorio: RefCounted
var biblioteca: RefCounted
var ventilacao: RefCounted
var percepcao: RefCounted
var abertura: RefCounted
var titulo_audio: AudioStreamPlayer
var fluxo: RefCounted
var cozinha: RefCounted

func _ready() -> void:
 qa_mode="--qa-inspect" in OS.get_cmdline_user_args()
 lightweight=true
 school=CAMPUS.new()
 add_child(school)
 school.build(self)
 player=spawn_actor(school.spawn,false)
 # Postos marcados na grade do mapa (1–7 em capitulo1/mapa/terreo.txt).
 for at in school.postos:
  var e=spawn_actor(at,true)
  e.face(at+Vector3.FORWARD)
  enemies.append(e)
 # Biblioteca: estantes e o leitor (8º cultista comum).
 biblioteca=BIBLIOTECA.new(); biblioteca.setup(self); biblioteca.criar_leitor()
 # Cada inimigo conserva intenção própria, mas só dois entram no confronto.
 view=CHAPTER_CAMERA.new()
 add_child(view)
 view.setup(self)
 view.yaw=PI/2
 hud=CHAPTER_HUD.new()
 add_child(hud)
 hud.setup(self)
 if TOUCH.wanted():
  touch=TOUCH.new(); add_child(touch); touch.setup(self)
 _audio()
 flashlight=SpotLight3D.new()
 flashlight.light_color=Color(.88,.90,.78)
 flashlight.light_energy=2.6
 flashlight.spot_range=16
 flashlight.spot_angle=27
 flashlight.shadow_enabled=false
 flashlight.visible=false
 flashlight.set_meta("energia",flashlight.light_energy)
 add_child(flashlight)
 var hand=BoneAttachment3D.new()
 hand.bone_name="RightHand"
 player.rig.add_child(hand)
 phone_prop=Node3D.new(); phone_prop.visible=false; hand.add_child(phone_prop)
 var visual=MeshInstance3D.new(); var phone_mesh=BoxMesh.new(); phone_mesh.size=Vector3(.075,.012,.14)
 visual.mesh=phone_mesh; var phone_mat=StandardMaterial3D.new(); phone_mat.albedo_color=Color(.04,.075,.10)
 visual.material_override=phone_mat; phone_prop.add_child(visual)
 _postprocess()
 _props()
 silhouette=Node3D.new(); add_child(silhouette)
 for data in [[Vector3(.35,1.2,.23),Vector3(0,.6,0)],[Vector3(.22,.27,.22),Vector3(0,1.38,0)]]:
  var ghost=MeshInstance3D.new(); var shape=BoxMesh.new(); shape.size=data[0]
  ghost.mesh=shape; ghost.material_override=school.mats["dark"]; ghost.position=data[1]; silhouette.add_child(ghost)
 silhouette.position=NIVEL.ponto(school,"silhueta")
 silhouette.visible=false
 ending_set=load("res://capitulo1/encerramento.gd").new()
 add_child(ending_set)
 ending_set.setup(self)
 objectives=preload("res://capitulo1/objetivos.gd").new()
 add_child(objectives); objectives.setup(self)
 fluxo=preload("res://capitulo1/fluxo.gd").new(); fluxo.setup(self)
 empanados=preload("res://capitulo1/empanados.gd").new(); empanados.setup(self)
 morte=preload("res://capitulo1/morte.gd").new(); morte.setup(self)
 conquistas=preload("res://capitulo1/conquistas.gd").new(); conquistas.setup(self)
 if touch!=null: touch._layout()
 if qa_mode:
  var qa=load("res://capitulo1/qa.gd").new()
  add_child(qa); qa.setup(self)
 var perf=load("res://prototipo/performance_monitor.gd").new()
 add_child(perf)
 perf.setup(self)
 _snapshot(false)
 call_deferred("_build_paths")
 # Participantes do ritual são pessoas visíveis, sem acrescentar atacantes à área inicial.
 for i in 3:
  var a=float(i)*TAU/3
  var e=spawn_actor(school.ritual_center+Vector3(sin(a)*1.75,0,cos(a)*1.15),true)
  e.activity="ritual"
  e.face(school.ritual_center)
  school.ritual_figures.append(e)
 # Trilha provisória da tela de título (até chegar a trilha de Felipe).
 titulo_audio=AudioStreamPlayer.new(); titulo_audio.bus="CapituloAmbiente"
 var canto: AudioStreamWAV=load("res://capitulo1/assets/culto.wav").duplicate()
 canto.loop_mode=AudioStreamWAV.LOOP_FORWARD; canto.loop_end=int(canto.get_length()*canto.mix_rate)
 titulo_audio.stream=canto; titulo_audio.volume_db=-20; add_child(titulo_audio); titulo_audio.play()
 cozinha=COZINHA.new(); cozinha.setup(self)
 percepcao=PERCEPCAO.new(); percepcao.setup(self)
 call_deferred("carregar_brilho")
 ventilacao=VENTILACAO.new(); ventilacao.setup(self)
 laboratorio=LABORATORIO.new(); laboratorio.setup(self)
 medo=MEDO.new(); medo.setup(self)
 # Arte (Felipe, 09/11): móveis por tipo de sala, depois de tudo montado
 # (para desviar de portas, esconderijos, itens e ventilação).
 mobilia=preload("res://capitulo1/mapa/mobilia.gd").new(); mobilia.montar(self)
 sofa=preload("res://capitulo1/sofa.gd").new(); sofa.setup(self)
 caminho=CAMINHO.new(); caminho.setup(self)
 celular=CELULAR.new(); add_child(celular); celular.setup(self)
 observacao=preload("res://capitulo1/observacao.gd").new(); observacao.setup(self)
 parkour=PARKOUR.new(); parkour.setup(self)
 # Luz do trecho 1 (13/11): por último, com o visual completo e as lâmpadas
 # da rota já reforçadas. `compor` vale com ou sem o arquivo assado.
 school.LUZ_ASSADA.compor(school)
 school.luz_assada=school.LUZ_ASSADA.aplicar(school)
 if not qa_mode: add_child(preload("res://capitulo1/registro_partida.gd").new()) ## diagnóstico: CSV em work/godot/registros
 if "--capturar-capitulo" in OS.get_cmdline_user_args(): call_deferred("_capture")

## Perder o foco da janela pausa (protótipo). No capítulo o [Esc] abre o celular, então
## a pausa por foco aparece no app Opções: o jogador vê que está pausado e o [Esc] volta.
func _notification(what: int) -> void:
 if what!=NOTIFICATION_APPLICATION_FOCUS_OUT or not started or qa_mode: return
 if celular==null or escape.active or walk_mode or player==null or player.dead: return
 if not celular.aberto: celular.abrir()
 celular.ir("opcoes")
 paused=true; celular.pausou=true

## Ambiente/respiração sem equivalente permanecem. Efeitos usam o pacote importado.
func _audio() -> void:
 sound=load("res://capitulo1/sons.gd").new(); add_child(sound); sound.setup(self)
 ambience=AudioStreamPlayer.new(); ambience.bus="CapituloAmbiente"
 ambience.stream=load("res://prototipo/audio/grilos.wav").duplicate()
 ambience.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 ambience.stream.loop_end=int(ambience.stream.get_length()*ambience.stream.mix_rate)
 ambience.volume_db=-17; add_child(ambience); ambience.play()
 cult_audio=AudioStreamPlayer3D.new(); cult_audio.bus="CapituloAmbiente"
 cult_audio.position=school.ritual_center; cult_audio.unit_size=4; cult_audio.max_distance=26
 cult_audio.stream=load("res://capitulo1/assets/culto.wav").duplicate()
 cult_audio.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 cult_audio.stream.loop_end=int(cult_audio.stream.get_length()*cult_audio.stream.mix_rate)
 cult_audio.pitch_scale=.76; cult_audio.volume_db=-18; add_child(cult_audio); cult_audio.play()
 step_audio=AudioStreamPlayer3D.new(); add_child(step_audio); sound.configure(step_audio,10,3)
 sound.prepare(step_audio,"cimento",-6)
 impact_audio=AudioStreamPlayer3D.new(); add_child(impact_audio); sound.configure(impact_audio,10,3)
 sound.prepare(impact_audio,"impacto_parede",-3)
 # O pacote recebido informa que não inclui respiração humana. Preserva o provisório.
 breathing=AudioStreamPlayer.new(); breathing.bus="CapituloVoz"
 breathing.stream=load("res://capitulo1/assets/respiracao.wav").duplicate()
 breathing.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 breathing.stream.loop_end=int(breathing.stream.get_length()*breathing.stream.mix_rate)
 breathing.volume_db=-38; add_child(breathing)
 # [PROVISÓRIO] Pulso/drone sintetizado localmente; a trilha final virá de Felipe.
 tension=AudioStreamPlayer.new(); tension.bus="CapituloAmbiente"
 tension.stream=load("res://capitulo1/assets/tensao_provisoria.wav").duplicate()
 tension.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 tension.stream.loop_end=int(tension.stream.get_length()*tension.stream.mix_rate)
 tension.volume_db=-60; add_child(tension)

func spawn_actor(at: Vector3,is_enemy: bool,big:=false) -> CharacterBody3D:
 var actor=PERSON.new()
 actor.style=spawn_style%3
 spawn_style+=1
 add_child(actor)
 actor.setup(self,at,is_enemy,big)
 # Biblioteca nova instalada pelo controlador compartilhado.
 return actor

## Retrô robusto: o 3D é desenhado direto em baixa resolução numa SubViewport
## (mesmo mundo, câmera espelhada) e ampliado com pixels duros + pontilhado.
## Não lê a tela, então vale igual no PC, web e celular, e custa menos.
const LOW_HEIGHT:=200
var low_view: SubViewport
var low_camera: Camera3D

func _postprocess() -> void:
 ambient_filter=CanvasLayer.new()
 ambient_filter.layer=-1
 add_child(ambient_filter)
 low_view=SubViewport.new()
 low_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 low_view.audio_listener_enable_3d=true
 low_view.msaa_3d=Viewport.MSAA_DISABLED
 add_child(low_view)
 low_camera=Camera3D.new()
 low_view.add_child(low_camera)
 low_camera.current=true
 get_viewport().disable_3d=true
 filter_rect=TextureRect.new()
 filter_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 filter_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
 filter_rect.texture=low_view.get_texture()
 filter_rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 filter_rect.stretch_mode=TextureRect.STRETCH_SCALE
 filter_rect.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 var mat=ShaderMaterial.new()
 mat.shader=load("res://capitulo1/retro.gdshader")
 filter_rect.material=mat
 ambient_filter.add_child(filter_rect)
 _resize_low()

func _resize_low() -> void:
 var screen: Vector2=get_viewport().get_visible_rect().size
 var height:=float(LOW_HEIGHT) if film_enabled else screen.y
 var size:=Vector2i(maxi(1,roundi(height*screen.x/maxf(1,screen.y))),int(height))
 if low_view.size!=size: low_view.size=size
 filter_rect.material.set_shader_parameter("low_size",Vector2(size))
 filter_rect.material.set_shader_parameter("intensity",1.0 if film_enabled else 0.0)

## Luar só em quem está a céu aberto (mesma regra do mapa); 3×/s.
var _camadas_relogio:=0
var luar_local: OmniLight3D
func _camadas_luar() -> void:
 # Luz azul acima de Miguel quando ele está a céu aberto: ilumina ele e quem
 # estiver perto como o luar. (30/11: a lua direcional de verdade foi testada e
 # não iluminou de forma confiável no Compatibility; ver docs/round-ceu-lua-20261130.md.)
 if luar_local==null:
  luar_local=OmniLight3D.new(); luar_local.light_color=Color(.62,.74,1.0)
  luar_local.omni_range=9.0; luar_local.light_energy=1.0; luar_local.shadow_enabled=false
  add_child(luar_local)
 var miguel_fora: bool=school.ceu_aberto(player.position) and phase!="intro"
 luar_local.visible=miguel_fora
 if miguel_fora: luar_local.global_position=player.position+Vector3(-1.5,5.0,1.0)
 _camadas_relogio+=1
 if _camadas_relogio%20!=0: return
 var atores: Array=[player]; atores.append_array(enemies); atores.append_array(school.ritual_figures)
 if is_instance_valid(pursuer): atores.append(pursuer)
 for a in atores:
  if not is_instance_valid(a) or a.model==null: continue
  var fora: bool=school.ceu_aberto(a.position)
  if a.has_meta("ceu_aberto") and a.get_meta("ceu_aberto")==fora: continue
  a.set_meta("ceu_aberto",fora)
  for m in a.model.find_children("*","MeshInstance3D",true,false):
   m.layers=school.CAMADA_EXTERNA if fora else school.CAMADA_INTERNA

func _sync_low_camera() -> void:
 var cam: Camera3D=view.camera
 low_camera.global_transform=cam.global_transform
 low_camera.fov=cam.fov
 low_camera.near=cam.near
 low_camera.far=cam.far
 low_camera.h_offset=cam.h_offset
 low_camera.v_offset=cam.v_offset
 low_camera.environment=cam.environment
 low_camera.cull_mask=cam.cull_mask

func _props() -> void:
 # Posições em células da grade (capitulo1/nivel.gd), sobre blocos do mapa.
 for data in NIVEL.FERRAMENTAS:
  var at: Vector3=school.topo(data[1],data[2])+Vector3.UP*.02
  var prop=school.box(Vector3(.035,.035,.28),at,"metal",false)
  tools.append({"name":data[0],"at":at,"node":prop,"taken":false})
 for cell in NIVEL.OBJETOS:
  var at: Vector3=school.cel(cell.x,cell.y,.12)
  var prop=school.box(Vector3(.20,.24,.20),at,"metal",false)
  world_objects.append({"node":prop,"origin":at,"taken":false})
 # Uso interrompível, sem som atraindo inimigos: reparar luz / abrir caixa de materiais.
 for data in NIVEL.USOS:
  var at: Vector3=school.cel(data[2].x,data[2].y,data[3])+data[4]
  var prop=school.box(Vector3(.35,.35,.22),at,"wood",false)
  prop.set_meta("use",data[0]); prop.set_meta("tool",data[1])
  prop.set_meta("original_at",at)
  school.reactive.append(prop)
  tool_progress[data[0]]=0.0
  if data[0]=="livros altos": school.box(Vector3(.65,.05,.35),at-Vector3.UP*.2,"wood",false)

## Passeio de revisão só em debug. Entrada/saída retomam o checkpoint;
## não salva objetivos, não cria inimigos e não modifica a grade.
func set_walk_mode(on: bool) -> void:
 if not OS.is_debug_build() or on==walk_mode: return
 if on:
  restore_checkpoint(); begin(); walk_mode=true
  if fluxo!=null: fluxo.grade_pivo.rotation.y=fluxo.grade_giro+PI*.5; fluxo.grade_corpo.collision_layer=0
  for actor in find_children("*","CharacterBody3D",true,false):
   if actor==player or not "hurt_areas" in actor: continue
   var areas: Array=[]
   for area in actor.hurt_areas:
    areas.append([area,area.collision_layer,area.collision_mask]); area.collision_layer=0; area.collision_mask=0
   walk_actor_states.append({"actor":actor,"visible":actor.visible,"layer":actor.collision_layer,"mask":actor.collision_mask,"areas":areas})
   actor.visible=false; actor.collision_layer=0; actor.collision_mask=0
   if "hunt_voice" in actor and is_instance_valid(actor.hunt_voice): actor.hunt_voice.stop()
  pressure.reset(self); sound.reset(); recording=false; mouse_held=false
  hud.say("PASSEIO DEBUG · sem inimigos · Espaço abre portas · F9 sai para o checkpoint",5)
 else:
  _restore_walk_actors(); walk_mode=false; restore_checkpoint(); begin()
  hud.say("Passeio encerrado. Checkpoint retomado.",3)

func _restore_walk_actors() -> void:
 for saved in walk_actor_states:
  var actor=saved["actor"]
  if not is_instance_valid(actor): continue
  actor.visible=saved["visible"]; actor.collision_layer=saved["layer"]; actor.collision_mask=saved["mask"]
  for area in saved["areas"]:
   if is_instance_valid(area[0]): area[0].collision_layer=area[1]; area[0].collision_mask=area[2]
 walk_actor_states.clear()

func begin() -> void:
 started=true
 if celular!=null: celular.aberto=false
 # Sai da pose do título (Miguel deitado na salinha).
 if player.has_meta("titulo_deitado"): player.remove_meta("titulo_deitado"); player.play("guarda")
 if titulo_audio!=null: titulo_audio.stop()
 paused=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if qa_mode or touch!=null else Input.MOUSE_MODE_CAPTURED
 if not intro_seen:
  phase="intro"
  intro_clock=0
  player.state="intro"
  if fluxo!=null: fluxo.grade_pivo.rotation.y=fluxo.grade_giro+PI*.5; fluxo.grade_corpo.collision_layer=0
  abertura=ABERTURA.new(); abertura.start(self)

func end_intro() -> void:
 if abertura!=null: abertura.finish(); abertura=null
 intro_seen=true
 if fluxo!=null and not fluxo.grade_aberta: fluxo.grade_pivo.rotation.y=fluxo.grade_giro; fluxo.grade_corpo.collision_layer=1
 phase="investigate"
 player.state="idle"
 player.position=school.spawn
 player.play("guarda")
 view.yaw=PI/2
 for door in school.doors:
  if door.title=="Materiais de esportes":
   var to_door: Vector3=door.position-player.position
   view.yaw=atan2(-to_door.x,-to_door.z)
   break
 player.face(player.position+view.direction())
 hud.say(objectives.text("fome").trim_prefix("[PROVISÓRIO] "),7)

const ANDAR_MEDO:=.65   # com medo, o andar fica curvado e mais lento (U_AndarMedo)
func _multiplicador_velocidade() -> float:
 var m: float=medo.multiplicador_velocidade() if medo!=null else 1.0
 # Correr (Shift, ou o joystick de toque no fim do curso) continua igual.
 if player.com_medo and not player.crouched and not Input.is_physical_key_pressed(KEY_SHIFT): m*=ANDAR_MEDO
 return m

## Pular a abertura (Espaço/Enter/toque): mesmo estado do fim natural.
func skip_intro() -> void:
 if phase=="intro": end_intro()

## Cozinha concluída: controle volta na porta, objetivo segue (chave/bolsa).
func cozinha_concluida() -> void:
 phase="investigate"; player.state="idle"
 if observacao!=null: observacao.cozinha_concluida()
 hud.say(objectives.text("cozinha_saida"),5)

## Laboratório concluído: o cultista saiu e deixou a porta aberta.
func laboratorio_concluido() -> void:
 phase="investigate"; player.state="idle"
 hud.say(objectives.text("laboratorio_saida"),4)

## Morte direta (cozinha): tela preta e volta ao checkpoint da porta.
## [PROVISÓRIO: trocar pela cena de morte quando chegarem as animações]
func morte_direta(quem: CharacterBody3D=null) -> void:
 if parkour!=null: parkour.cancelar()
 sound.ui("falha")
 player.dead=true; player.velocity=Vector3.ZERO
 _cena_morte(quem)
 if touch!=null: touch.release_all()

## Morte (animação do Uthana, 09/11): Miguel desaba por MORTE_CENA s e só
## então vem a tela preta de 1,5 s antes do checkpoint.
const MORTE_CENA:=7.97   # punhalada + corte + arrastado (morte.gd)
const PRETO:=1.5
## Porta (Felipe, 10/11): Miguel não anda até a maçaneta; vira, estica o braço
## de onde está e a porta abre no meio do gesto. Mais rápido e sem travar.
const PORTA_GESTO:=.22
func _porta_rapida(door: Node3D,handle: Vector3) -> void:
 # Um gesto por vez por porta (apertar de novo no meio não faz abre-fecha).
 if door.moving or elapsed<float(door.get_meta("gesto_ate",-1.0)): return
 door.set_meta("gesto_ate",elapsed+PORTA_GESTO+.7)
 peek_door=null
 var para: Vector3=handle-player.position; para.y=0
 if para.length()>.05: player.face(player.position+para,1.0)
 player.start_action("novo/Interact",1.9)
 if not door.opened: door.swing=1.65 if (player.position-door.global_position).dot(door.normal)>0 else -1.65
 get_tree().create_timer(PORTA_GESTO).timeout.connect(func(): if is_instance_valid(door) and not door.moving: door.toggle())

## Sala dos professores sem a chave: um bilhete manda para o vestiário da
## quadra (level design 10/11: leva o jogador à metade oeste da escola).
var bilhete_lido:=false
func _bilhete_professores() -> void:
 if bilhete_lido or phase!="investigate" or objectives==null: return
 if school.ambiente_de(player.position)!="Sala dos professores": return
 if "chave_professores" in objectives.collected: return
 bilhete_lido=true
 hud.say(objectives.text("bilhete_professores"),7)

func _cena_morte(quem: CharacterBody3D=null) -> void:
 if conquistas!=null: conquistas.contar("morte")
 player.hidden=false
 morte.iniciar(quem)
 escape_blackout=MORTE_CENA+PRETO
 hud.show_escape_blackout(false)
 if view!=null: view.trauma=maxf(view.trauma,.5)

func open_gallery() -> void:
 if not OS.is_debug_build() or is_instance_valid(gallery): return
 if touch!=null: touch.release_all()
 gallery=load("res://capitulo1/galeria.tscn").instantiate();gallery.embedded=true
 gallery.closed.connect(close_gallery);add_child(gallery)
func close_gallery() -> void:
 var previous=gallery;gallery=null
 if is_instance_valid(previous): previous.queue_free()

## Brilho do jogador (menu): multiplica o ambiente da noite e a imagem final.
var brilho:=1.0
const CONFIG:="user://configuracao.cfg"
func carregar_brilho() -> void:
 var cfg=ConfigFile.new()
 if cfg.load(CONFIG)==OK:
  brilho=clampf(float(cfg.get_value("video","brilho",1.0)),.6,1.8)
  for k in opcoes: opcoes[k]=cfg.get_value("opcoes",k,opcoes[k])
 aplicar_brilho()
 aplicar_opcoes()
 aplicar_cabeca_grande()

## Opções do app do celular (Felipe, 09/11): volume por categoria,
## sensibilidade do mouse, inverter Y, reduzir efeitos e tamanho da legenda.
var opcoes:={"volume":1.0,"musica":1.0,"efeitos":1.0,"vozes":1.0,"sensibilidade":1.0,"inverter_y":false,"reduzir":false,"legendas":1,"cabeca_grande":false,"cabeca_grande_liberada":false}
var empanados: RefCounted
var sofa: RefCounted
var morte: RefCounted
var conquistas: RefCounted
var cabeca_grande:=false
var cabeca_grande_liberada:=false:
 get: return bool(opcoes.get("cabeca_grande_liberada",false))
 set(v): opcoes["cabeca_grande_liberada"]=v
## Liga/desliga a cabeça grande em todos os personagens já em cena.
func aplicar_cabeca_grande() -> void:
 cabeca_grande=cabeca_grande_liberada and bool(opcoes.get("cabeca_grande",false))
 for a in find_children("*","CharacterBody3D",true,false):
  if a.has_method("cabeca_grande"): a.cabeca_grande(cabeca_grande)
const BUS_BASE:={"CapituloAmbiente":-5.0,"CapituloEfeitos":-3.0,"CapituloEscada":-3.0,"CapituloUI":-6.0,"CapituloVoz":-3.0}
func aplicar_opcoes() -> void:
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,float(opcoes["volume"]))))
 var por_bus:={"CapituloAmbiente":"musica","CapituloEfeitos":"efeitos","CapituloEscada":"efeitos","CapituloUI":"efeitos","CapituloVoz":"vozes"}
 for bus in por_bus:
  var i: int=AudioServer.get_bus_index(bus)
  if i<0: continue
  var db: float=BUS_BASE[bus]+linear_to_db(maxf(.0001,float(opcoes[por_bus[bus]])))
  AudioServer.set_bus_volume_db(i,db)
  # O medo abafa o ambiente a partir desta base.
  if medo!=null: medo.set_meta("base_"+bus,db)
 if view!=null:
  view.sensibilidade=float(opcoes["sensibilidade"]); view.inverter_y=bool(opcoes["inverter_y"])
 if hud!=null and hud.message!=null:
  hud.message.add_theme_font_size_override("font_size",[17,21,27][int(opcoes["legendas"])])
func salvar_opcoes() -> void:
 var cfg=ConfigFile.new(); cfg.load(CONFIG)
 for k in opcoes: cfg.set_value("opcoes",k,opcoes[k])
 cfg.save(CONFIG)
func aplicar_brilho() -> void:
 var env: Environment=school.find_children("*","WorldEnvironment",true,false)[0].environment
 if abertura==null or abertura.noite or not abertura.active: env.ambient_light_energy=school.ambiente_base*brilho
 if filter_rect!=null: filter_rect.material.set_shader_parameter("brilho",lerpf(1.0,brilho,.5))
func mudar_brilho(passo: float) -> void:
 brilho=clampf(snappedf(brilho+passo,.05),.6,1.8)
 aplicar_brilho()
 var cfg=ConfigFile.new(); cfg.load(CONFIG); cfg.set_value("video","brilho",brilho); cfg.save(CONFIG)
 hud.say("Brilho: %d%%"%roundi(brilho*100),1.5)

func _unhandled_input(event: InputEvent) -> void:
 if fluxo!=null and fluxo.handle_key(event): return
 if is_instance_valid(gallery): return
 # Brilho: [-] e [+] no título e na pausa.
 if event is InputEventKey and event.pressed and (not started or paused) and event.keycode in [KEY_MINUS,KEY_KP_SUBTRACT,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD]:
  mudar_brilho(-.05 if event.keycode in [KEY_MINUS,KEY_KP_SUBTRACT] else .05); return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F10 and OS.is_debug_build():
  open_gallery();get_viewport().set_input_as_handled();return
 if objectives!=null and not walk_mode and objectives.handle_key(event): return
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F9 and OS.is_debug_build():
  set_walk_mode(not walk_mode); return
 if walk_mode:
  if event is InputEventKey and event.pressed and not event.echo:
   if event.keycode==KEY_ESCAPE:
    paused=not paused
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or touch!=null else Input.MOUSE_MODE_CAPTURED
   elif not paused and event.keycode==KEY_SPACE: interact()
   elif event.keycode==KEY_F3: film_enabled=not film_enabled; _resize_low()
  elif event is InputEventMouseMotion and not paused and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED: view.look_mouse(event.screen_relative)
  return
 if escape_blackout>0: return
 if escape.active:
  if event is InputEventKey and event.pressed and not event.echo:
   if event.keycode==KEY_ESCAPE:
    paused=not paused; mouse_held=false
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or touch!=null else Input.MOUSE_MODE_CAPTURED
   elif not paused:
    escape_direction(event.physical_keycode if event.physical_keycode!=0 else event.keycode)
  return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.keycode==KEY_ESCAPE:
   # [Esc] abre o celular (Felipe, 09/11); só o app Opções pausa.
   mouse_held=false
   if celular!=null and started: celular.alternar(); return
   paused=not paused
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused or touch!=null else Input.MOUSE_MODE_CAPTURED
   return
  if event.keycode==KEY_ENTER and (not started or phase=="escaped"):
   if phase=="escaped": get_tree().reload_current_scene()
   else: begin()
   return
  if event.keycode==KEY_K and (not started or phase=="escaped"):
   hud.alternar_creditos(); return
  if event.keycode==KEY_C and not started:
   load_checkpoint(); begin(); return
  if event.keycode==KEY_R and (paused or player.dead):
   restore_checkpoint(); begin(); return
 # Cena da morte: [Espaço]/[Enter] pula direto para o GAME OVER.
 if player.dead and morte!=null and morte.ativa and escape_blackout>PRETO and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER]:
  morte.pular(); escape_blackout=minf(escape_blackout,PRETO); return
 if paused or player.dead: return
 if phase=="intro" and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER]:
  skip_intro(); return
 if phase=="danca":
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_ENTER]: empanados.pular()
  return
 if phase=="cozinha":
  if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE: cozinha.apertar()
  return
 if phase=="laboratorio":
  if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE: laboratorio.apertar()
  return
 if phase in ["intro","sighting","discovery","gate_jump","ending"]:
  # Cenas obrigatórias protegidas; olhar livre durante a observação inicial.
  if event is InputEventMouseMotion and phase=="sighting": view.look_mouse(event.screen_relative)
  return
 if event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  view.look_mouse(event.screen_relative)
 if event is InputEventKey and event.pressed and not event.echo:
  match event.keycode:
   KEY_SPACE: interact()
   KEY_Q:
    if player.state=="grabbed": dodge()
   KEY_F: toggle_peek()
   KEY_L:
    if bag_found: phone_light=not phone_light
   KEY_V: toggle_recording()
   KEY_T: throw_object()
   KEY_F1: show_help=not show_help
   KEY_TAB: hud.mostrar_objetivo()
   KEY_F3:
    film_enabled=not film_enabled
    _resize_low()
 if event is InputEventMouseButton and event.pressed:
  match event.button_index:
   MOUSE_BUTTON_LEFT:
    if carried!=null: throw_object()
   MOUSE_BUTTON_RIGHT:
    _drop_load(); dodge()

const CONTACT=preload("res://capitulo1/animacoes/contato.gd")
var interaction: Dictionary={}

func _process(dt: float) -> void:
 if is_instance_valid(gallery): return
 if walk_mode: pressure.reset(self)
 else: pressure.tick(self,dt)
 if medo!=null: medo.tick(dt)
 if observacao!=null: observacao.tick(dt)
 if conquistas!=null and started: conquistas.tick(dt)
 _bilhete_professores()
 if player.dead:
  if objectives!=null: objectives.close_screen()
  # Na cena de morte quem avança o Miguel é _escape_tick (física); avançar
  # aqui também dobrava a velocidade do clipe e o fazia "levantar" no meio.
  if escape_blackout<=0: player.animate(dt)
 view.update(dt)
 _sync_low_camera()
 hud.update(dt)
 _resize_low()
 flashlight.visible=bag_found and phone_light and not paused
 # Lanterna sem bateria, mas falha quando a tensão sobe (decisão de Felipe).
 if flashlight.visible:
  var tensao: float=maxf(vigilance_level(),1.0 if phase=="chase" else 0.0)
  if tensao>.3:
   var n=sin(elapsed*17.3)+sin(elapsed*6.1+1.3)+sin(elapsed*2.3)
   if n>2.2-tensao*.8: flashlight.light_energy=0.0
   elif n>1.6-tensao*.6: flashlight.light_energy=flashlight.get_meta("energia",flashlight.light_energy)*.3
   else: flashlight.light_energy=flashlight.get_meta("energia",flashlight.light_energy)
  else: flashlight.light_energy=flashlight.get_meta("energia",flashlight.light_energy)
 _camadas_luar()
 if flashlight.visible:
  # Sai do celular na mão, não da câmera: em terceira pessoa a luz da câmera
  # iluminava as costas de Miguel em vez do caminho.
  var from: Vector3=player.bone_point("RightHand")+Vector3.UP*.05 if view.mode not in ["first_person","recording","peek"] else view.camera.global_position
  var aim: Vector3=view.camera.global_position+view.direction()*12
  flashlight.global_position=from
  if from.distance_squared_to(aim)>.01: flashlight.look_at(aim)
 phone_prop.visible=bag_found and (recording or phone_light or (phase=="ending" and ending_clock<6.5))
 if fluxo!=null: fluxo.atualizar_lousa()
 player.tool_pose=recording or not tool_active.is_empty()
 burst_clock=maxf(0,burst_clock-dt)
 sound.tick(dt)
 if silhouette.visible:
  scare_time+=dt
  if scare_time>.2: silhouette.visible=false

func _physics_process(dt: float) -> void:
 if is_instance_valid(gallery): return
 if walk_mode:
  if not paused:
   elapsed+=dt; _player_tick(dt)
  return
 if escape_blackout>0:
  _escape_tick(dt); return
 if paused or player.dead or phase=="escaped": return
 elapsed+=dt
 if escape.active:
  _escape_tick(dt); return
 simulation_ticks+=1
 school.update(dt,elapsed)
 for e in school.ritual_figures: e.animate(dt)
 if phase in ["investigate","sighting"]: _ritual_watch(dt)
 if phase=="intro":
  intro_clock+=dt
  if abertura==null or abertura.tick(dt): end_intro()
  return
 if phase=="cozinha":
  cozinha.tick(dt)
  return
 if phase=="duto":
  ventilacao.tick(dt)
  return
 if phase=="danca":
  empanados.tick(dt)
  return
 if phase=="laboratorio":
  laboratorio.tick(dt)
  return
 if phase=="sighting":
  story_clock+=dt
  _enemy_ticks(dt)
  if story_clock>3.2:
   phase="investigate"
   sighting_seen=true
   # Ensina antes de testar: o corredor seguinte tem guardas.
   hud.say("Agachado ("+("AGACHAR" if touch!=null else "Ctrl")+"), Miguel faz menos barulho e é mais difícil de ver.",5)
  return
 if phase=="discovery":
  discovery_clock+=dt
  player.animate(dt)
  if is_instance_valid(pursuer):
   pursuer.move_toward(player.position, .4 if discovery_clock<3 else 0,dt)
   pursuer.animate(dt)
  if discovery_clock>7.2: end_discovery()
  return
 if phase=="fluxo":
  fluxo.tick(dt); return
 if phase=="gate_jump":
  story_clock+=dt
  player.clock=story_clock
  # Fases na linha do tempo do U_Portao: pegada → puxa até o topo (50%) →
  # passa por cima (74%) → cai do outro lado (86%) → levanta.
  var t=clampf(story_clock/GATE_DURACAO,0,1)
  var desired=gate_from
  if t<gate_grip_phase:
   desired=gate_from.lerp(gate_grip,smoothstep(0,gate_grip_phase,t))
  elif t<.5:
   # Sobe rente à grade (por baixo da marquise só há o vão do portão).
   desired=gate_grip.lerp(gate_grip_topo,smoothstep(gate_grip_phase,.5,t))
  elif t<.74:
   desired=gate_grip_topo.lerp(gate_to+Vector3.UP*2.55,smoothstep(.5,.74,t))
  elif t<.86:
   desired=gate_to+Vector3.UP*2.55*(1-smoothstep(.74,.86,t))
  else:
   desired=gate_to
  player.position=desired
  player.animate(dt)
  if not gate_sound_played and player.motion.position()>=.25:
   sound.emit_at("portao",school.gate_at); gate_sound_played=true
  if t>=1 and player.motion.consume("finished"):
   phase="ending"; ending_clock=0
   if conquistas!=null: conquistas.fugiu()
   player.state="idle"; player.play("guarda"); player.animate(0)
  return
 if phase=="ending":
  ending_clock+=dt
  ending_set.update(ending_clock,dt)
  if ending_clock<6.5:
   # Do lado de fora, já tira o celular e envia o vídeo (U_Celular, Uthana).
   if player.motion.requested!="novo/U_Celular":
    player.start_action("novo/U_Celular",player.anim.get_animation("novo/U_Celular").length/6.5)
   player.animate(dt)
  if is_instance_valid(pursuer):
   # Parado atrás da grade, olhando Miguel ir embora.
   var dentro: Vector3=school.gate_at+(school.gate_at-player.position).normalized()*Vector3(1,0,1)*2.2
   if pursuer.position.distance_to(dentro)>.3: pursuer.position=dentro; pursuer.velocity=Vector3.ZERO
   pursuer.face(player.position,dt); pursuer.play("guarda"); pursuer.animate(dt)
  if ending_clock>FINAL_DURACAO:
   phase="escaped"
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  return
 if impact_pause>0:
  impact_pause=maxf(0,impact_pause-dt); return
 fatigue=maxf(0,fatigue-dt*(.18 if player.state!="attack" else .01))
 turn_cooldown=maxf(0,turn_cooldown-dt)
 if sofa!=null and sofa.sentado: sofa.tick(dt)
 elif not tool_active.is_empty():
  _tool_tick(dt)
 else: _player_tick(dt)
 if protected_target!=null and player.state not in ["attack","pair"]: protected_target=null
 _enemy_ticks(dt)
 if escape.active: return
 _pursuer_tick(dt)
 if escape.active: return
 if player.dead: return
 if is_instance_valid(locked) and (locked.dead or locked.down or phase=="chase" or player.position.distance_to(locked.position)>13): locked=null
 _loads_tick(dt)
 _story_tick(dt)

func _story_tick(dt: float) -> void:
 if walk_mode: return
 if phase!="investigate" and phase!="chase": return
 _unease_beats()
 if phase=="investigate" and laboratorio!=null and laboratorio.pronto_para_disparar() and checkpoint_safe():
  _snapshot()
  phase="laboratorio"; laboratorio.iniciar()
  return
 if phase=="investigate" and cozinha!=null: cozinha.ouvir_do_refeitorio()
 if phase=="investigate" and cozinha!=null and cozinha.entrou() and checkpoint_safe():
  checkpoint_index=maxi(checkpoint_index,1); _snapshot()
  phase="cozinha"; cozinha.iniciar()
  return
 if not bag_found and player.position.distance_to(school.bag_at)<1.7 and player.position.y>2.5:
  hud.say("A bolsa está sobre a mesa. [Espaço] Pegar",1)
 if bag_found and not before_ritual and player.position.distance_to(school.ritual_approach)<3 and player.position.y<1 and checkpoint_safe():
  before_ritual=true; checkpoint_index=2; _snapshot()
  hud.say("Checkpoint · algo acontece no pátio de química.",3)
  get_tree().create_timer(3.5).timeout.connect(func(): if is_instance_valid(objectives): objectives.receber("ritual"))
 if not sighting_seen and player.position.distance_to(NIVEL.ponto(school,"avistamento"))<4 and phase=="investigate":
  phase="sighting"; story_clock=0
  var look: Vector3=enemies[0].position-player.position
  view.yaw=atan2(-look.x,-look.z)
  hud.say("Uma pessoa desconhecida segue para dentro do corredor.",3)
 if recording:
  if not can_frame_ritual():
   recording=false; record_time=0
   hud.say("Mantenha o ritual enquadrado.",2)
  else:
   record_time+=dt
   if record_time>=4.0:
    recording=false; video_recorded=true
    hud.say("Vídeo salvo. Saia pelo portão 1.",4)
    objectives.receber("video")
    start_chase()
 if video_recorded and player.position.distance_to(school.gate_at)<2.4:
  _jump_gate()
 if bag_found and not scare_played and player.position.distance_to(NIVEL.ponto(school,"susto")+Vector3(0,0,posmod(death_count,3)))<3:
  scare_played=true; scare_time=0; silhouette.visible=true
  view.trauma=.25
  if medo!=null: medo.susto(.5)
  sound.emit_at("grito",silhouette.global_position,-9)

## Não salva com um cultista em cima: voltar do checkpoint seria morrer de novo.
func checkpoint_safe() -> bool:
 for e in enemies:
  if e.dead or e.down: continue
  if e.position.distance_to(player.position)<6 and (e.aware or e.suspicion>.4 or enemy_sees(e)): return false
 return true

func recording_eye() -> Vector3:
 return player.position+Vector3.UP*(1.0 if player.crouched else 1.55)

## Ao iniciar, valida pelo olho da gravação (câmera de lente), não pelo ombro:
## no vão da porta o ombro vê o ritual e a cabeça não, o que cancelava o REC.
func can_frame_ritual(from_eye:=false) -> bool:
 if not bag_found or player.position.y>1 or player.hidden: return false
 var at: Vector3=school.ritual_center+Vector3.UP*.7
 var from: Vector3=recording_eye() if from_eye else view.camera.global_position
 return from.distance_to(at)<14 and view.direction().dot((at-from).normalized())>.88 and visible_between(from,at)

func toggle_recording() -> void:
 if not bag_found:
  hud.say("O celular está na bolsa.",2); return
 if video_recorded: return
 if recording:
  recording=false; record_time=0
 elif can_frame_ritual(true):
  recording=true; record_time=0
 else: hud.say("Aproxime-se e enquadre o ritual no pátio de química.",3)

func _jump_gate() -> void:
 if player.state=="interaction": return
 _begin_interaction("gate",school.gate,school.gate_at+Vector3.UP*1.1,Vector3.BACK,"novo/Interact")

const GATE_DURACAO:=2.6
func _tempo_do_evento(a: Animation,evento: String,padrao: float) -> float:
 for t in a.get_track_count():
  if a.track_get_type(t)!=Animation.TYPE_METHOD: continue
  for k in a.track_get_key_count(t):
   var v=a.track_get_key_value(t,k)
   if v is Dictionary and evento in v.get("args",[]): return a.track_get_key_time(t,k)
 return padrao

func _jump_gate_now() -> void:
 gate_sound_played=false
 phase="gate_jump"
 story_clock=0
 gate_from=player.position
 gate_to=school.gate_at+Vector3(0,0,2.8)
 player.state="gate_jump"
 player.clock=0
 player.face(gate_to)
 # Escalada do Uthana (U_Portao): a mão esquerda do quadro da pegada
 # (evento "contact", marcado por tools/adicionar_uthana.gd) cai na grade.
 var climb=player.anim.get_animation("novo/U_Portao")
 var pegada:=_tempo_do_evento(climb,"contact",.3)
 var measured=preload("res://capitulo1/animacoes/metricas_passo.gd").feet(player.rig,climb,pegada,true)
 var hand: Vector3=player.rig.global_position+measured[2]
 gate_grip=player.position+(school.gate_at+Vector3(.19,2.35,0)-hand)
 gate_grip_phase=pegada/climb.length
 gate_grip_topo=Vector3(gate_grip.x,school.gate_at.y+2.55,gate_grip.z)
 player.start_action("novo/U_Portao",climb.length/GATE_DURACAO)
 player.collision_layer=0
 locked=null

func start_chase() -> void:
 # Fuga obrigatória no fim (decisão de Felipe, 05/11): com o vídeo gravado,
 # o perseguidor sempre vem, com ou sem alerta espalhado.
 if walk_mode or not video_recorded or phase!="investigate": return
 phase="discovery"
 discovery_clock=0
 locked=null; protected_target=null; enemy_turn=null
 player.state="idle"
 recording=true
 pursuer=spawn_actor(school.pursuer_post,true,true)
 pursuer.face(player.position)
 pursuer.aware=true
 pursuer.last_seen=player.position
 pursuit_memory=12
 fuga.iniciar(self)
 hud.say("Um cultista o encontra e chama alguém. Passos pesados se aproximam.",4)
 view.trauma=.35
 if medo!=null: medo.susto(.7)

func end_discovery() -> void:
 phase="chase"
 # Fuga roteirizada: ele sai do ritual, atrás de Miguel, nunca no caminho do portão.
 if fuga.ativa and is_instance_valid(pursuer):
  var atras: Vector3=school.ritual_center
  if atras.distance_to(player.position)<3.0 or atras.distance_to(school.gate_at)<player.position.distance_to(school.gate_at):
   atras=player.position-(school.gate_at-player.position).normalized()*5.0
  atras.y=player.position.y
  pursuer.position=atras; pursuer.velocity=Vector3.ZERO; pursuer.face(player.position)
 recording=false
 player.state="idle"
 view.yaw=atan2(-(school.gate_at-player.position).x,-(school.gate_at-player.position).z)
 view.pitch=0
 hud.say("CORRA. Quebre a visão antes de se esconder. Portas compram tempo.",5)

func _enemy_ticks(dt: float) -> void:
 if percepcao!=null: percepcao.atualizar_luz(self,dt)
 if walk_mode: return
 if escape.active or escape_blackout>0: return
 for e in enemies:
  # Terror por observação: cultista fora de cena (antes da cozinha ou posto
  # que virou observador) não pensa nem aparece.
  if e.has_meta("repouso"): continue
  e.clock+=dt
  e.opening=maxf(0,e.opening-dt)
  if e.dead: e.animate(dt); continue
  if e.state=="escape_stunned":
   e.animate(dt)
   if e.clock>=2.0: e.state="idle"; e.play("guarda")
   continue
  if not e.down and phase in ["investigate","chase"] and _grab_player(e): return
  if e.dead: e.animate(dt); continue
  if e.state=="escape_stunned": continue
  if e==enemies[0] and not sighting_seen and phase!="sighting":
   e.play("guarda"); e.animate(dt); continue
  if e.down:
   e.velocity.y=0
   e.move_and_collide(e.velocity*dt)
   e.velocity=e.velocity.move_toward(Vector3.ZERO,dt*5)
   e.animate(dt)
   e.help_clock+=dt
   if e.health<=0 and e.help_clock>1.2:
    e.kill(); continue
   if e.help_clock>4 and e.health>0:
    e.down=false; e.state="rising"; e.clock=0
    e.play("levantar",1.5)
   continue
  if e.state=="rising":
   e.animate(dt)
   if e.motion.consume("finished") or e.clock>=e.anim.get_animation("novo/LayToIdle").length/1.5:
    e.state="calling"; e.clock=0; e.alert_attempt=true; e.play("guarda")
    hud.say("O cultista está tentando pedir ajuda.",2)
   continue
  if e.state=="calling":
   e.animate(dt)
   if e.clock>1.6:
    _spread_alert(e); e.state="idle"; e.clock=0
   continue
  if e.state in ["hurt","block","dodge"]:
   e.animate(dt)
   if e.clock>(.55 if e.state!="hurt" else .65): e.state="idle"; e.play("guarda")
   continue
  if e.state=="grab_hold":
   e.animate(dt); continue
  if e.state=="inspect":
   e.play("guarda"); e.animate(dt)
   if e.clock>1.6:
    e.state="idle"; e.suspicion=maxf(e.suspicion,.55)
   continue
  if phase not in ["investigate","chase","sighting"]:
   e.animate(dt); continue
  if phase=="sighting": e.play("guarda"); e.animate(dt); continue
  if not e.aware and elapsed<disturbance_until and e.position.distance_to(disturbance)<10:
   e.last_seen=disturbance; e.suspicion=maxf(e.suspicion,.4); e.memory=maxf(e.memory,8)
  e.hunt.tick(self,e,dt)
  e.animate(dt)
  if escape.active: return
 # Vestígios aumentam a busca, sem ativar o estado de alerta espalhado.
 if simulation_ticks%60==0:
  for e in enemies:
   if e.dead or e.aware: continue
   for body in enemies:
    if body.down and e!=body and not e.evidence.has(body.get_instance_id()) and e.position.distance_to(body.position)<6 and visible_between(e.bone_point("Head"),body.position+Vector3.UP*.3):
     e.evidence[body.get_instance_id()]=true
     e.suspicion=maxf(e.suspicion,.5); e.last_seen=body.position; e.memory=30
     e.state="inspect"; e.clock=0
   for stain in blood:
    if not e.evidence.has(stain.get_instance_id()) and e.position.distance_to(stain.position)<4 and visible_between(e.bone_point("Head"),stain.position+Vector3.UP*.02):
     e.evidence[stain.get_instance_id()]=true
     e.suspicion=maxf(e.suspicion,.4); e.last_seen=stain.position; e.memory=25

## Ritmo (skills level-design/godot-genre-horror): trecho inicial antes do
## primeiro cultista ganhava só caminhada. Três sinais de inquietação, só
## ambiente (som/luz), sem susto barato nem fato novo de história.
var beats_done: Dictionary={}
var beat_lights: Array=[]
var beat_clock:=0.0

func _unease_beats() -> void:
 if beat_clock>0:
  beat_clock-=get_physics_process_delta_time()
  if beat_clock<=0:
   for light in beat_lights: light.light_energy=light.get_meta("energy",1.0)
   beat_lights.clear()
 if bag_found or alert_spread: return
 var px:=player.position
 if not beats_done.has("metal") and px.distance_to(NIVEL.ponto(school,"batida_metal"))<3.5:
  beats_done["metal"]=true
  sound.emit_at("impacto_metal",px+view.direction()*-6)
  view.trauma=maxf(view.trauma,.12)
 if not beats_done.has("luzes") and px.distance_to(NIVEL.ponto(school,"batida_luzes"))<3.5:
  beats_done["luzes"]=true
  cult_audio.volume_db=-10
  get_tree().create_timer(4).timeout.connect(func(): cult_audio.volume_db=-18)
  for light in school.find_children("*","OmniLight3D",true,false):
   if light.global_position.distance_to(px+view.direction()*8)<7 and light!=school.flicker:
    light.set_meta("energy",light.light_energy); light.light_energy=0; beat_lights.append(light)
  beat_clock=2.2
 if not beats_done.has("passos") and px.distance_to(NIVEL.ponto(school,"batida_passos"))<3.5:
  beats_done["passos"]=true
  for i in 4:
   get_tree().create_timer(.45*i).timeout.connect(func():
    sound.emit_at("cimento",player.position+Vector3(-4+i*1.5,0,-3),-4))

## Cultistas do ritual percebem Miguel (decisão: ritual já acontece na
## subida; ele passa escondido). Em transe: percebem devagar. Agachado no
## escuro demora; velas por perto ou lanterna aceleram. Se completar, o
## cultista interrompe o ritual e o alerta se espalha.
const RITUAL_SIGHT:=7.5
const RITUAL_RATE:=.42
var ritual_noticed:=false

## Zona proibida (Felipe, 09/11): chegar perto do círculo (fora da sombra da
## escada) é ser notado na hora — morte direta. Gravar só de longe, da sombra.
const ZONA_PROIBIDA:=4.0     # círculo de velas (~2 m) + a luz delas (2,65 m) + margem
func dentro_da_zona_proibida(p: Vector3) -> bool:
 if school.na_sombra_da_escada(p) or absf(p.y-school.ritual_center.y)>1.5: return false
 return Vector2(p.x-school.ritual_center.x,p.z-school.ritual_center.z).length()<ZONA_PROIBIDA

func _ritual_watch(dt: float) -> void:
 if walk_mode: return
 if ritual_noticed or player.hidden or player.dead: return
 if not video_recorded and dentro_da_zona_proibida(player.position):
  ritual_noticed=true
  var f=school.ritual_figures[0] if not school.ritual_figures.is_empty() else null
  for x in school.ritual_figures: if x.position.distance_to(player.position)<f.position.distance_to(player.position): f=x
  if f!=null: f.activity=""; f.face(player.position)
  hud.say("Um dos encapuzados interrompe o canto e aponta para você.",3)
  if medo!=null: medo.susto(1.0)
  morte_direta(f if f is CharacterBody3D else null)
  return
 for f in school.ritual_figures:
  var seen:=false
  if f.position.distance_to(player.position)<RITUAL_SIGHT and enemy_sees(f):
   seen=true
  if seen:
   var rate:=RITUAL_RATE*(.3 if player.crouched else 1.0)
   if phone_light: rate*=2.5
   for candle in school.candles:
    if candle.position.distance_to(player.position)<1.6: rate*=1.4; break
   if player.velocity.length()>2.5: rate*=1.6
   # Sombra da caixa da escada: lugar de espiar (decisão de Felipe).
   if school.na_sombra_da_escada(player.position): rate*=.35
   f.suspicion=minf(1,f.suspicion+dt*rate)
  else:
   f.suspicion=maxf(0,f.suspicion-dt*.08)
  if f.suspicion>=1:
   ritual_noticed=true
   f.aware=true; f.activity=""
   f.face(player.position)
   hud.say("Um dos encapuzados interrompe o canto e aponta para você.",4)
   view.trauma=.35
   if medo!=null: medo.susto(.6)
   _spread_alert(f)
   for e in enemies:
    if not e.dead: e.last_seen=player.position; e.memory=30
   return

func _spread_alert(e: CharacterBody3D) -> void:
 if not e.aware: return
 alert_spread=true
 disturbance=e.position; disturbance_until=elapsed+8
 cult_audio.pitch_scale=.83
 cult_audio.play()
 hud.say("Uma resposta distante. Mais passos atravessam a escola.",4)
 for other in enemies:
  if other!=e and not other.dead:
   other.last_seen=e.position; other.suspicion=maxf(other.suspicion,.4); other.memory=30

func hurt_player(damage: float) -> void:
 _cancel_interaction()
 tool_active.clear()
 mouse_held=false
 _drop_load()
 super.hurt_player(damage)

const DODGE_AVAILABLE:=false

func _player_tick(dt: float) -> void:
 if fluxo!=null and fluxo.modal:
  player.velocity=Vector3.ZERO; player.animate(dt); return
 if objectives!=null and objectives.modal:
  player.velocity=Vector3.ZERO; player.animate(dt); return
 # Desliga só o temporizador legado; sons.tick mede deslocamento real e piso.
 footstep_time=1000.0
 if player.state=="interaction":
  _interaction_tick(dt); return
 if player.state=="grabbed":
  player.clock+=dt; player.animate(dt); return
 if player.state=="parkour" and parkour!=null:
  parkour.tick(dt); return
 # Reação de susto (U_Susto): parado por um instante.
 if player.state=="susto":
  player.clock+=dt; player.velocity=Vector3(0,player.velocity.y,0); player._slide(dt); player.animate(dt)
  if player.clock>=1.0: player.state="idle"; player.play("guarda")
  return
 # Correndo + [Ctrl] (apertado agora) → deslizar.
 var ctrl: bool=Input.is_physical_key_pressed(KEY_CTRL)
 if ctrl and not _ctrl_antes and parkour!=null and Input.is_physical_key_pressed(KEY_SHIFT) and parkour.tentar_deslizar():
  _ctrl_antes=ctrl; parkour.tick(dt); return
 _ctrl_antes=ctrl
 super._player_tick(dt)

func dodge() -> void:
 # Roll permanece desativado. O escape agora aceita somente a sequência de setas.
 return

func _start_enemy_attack(e: CharacterBody3D) -> void:
 enemy_turn=e; e.state="windup"; e.clock=0; e.hit_once=false; e.attack_landed=false
 e.attack_target=player; e.strike_yaw_bias=0; e.velocity=Vector3.ZERO
 e.face(player.position)
 e.start_action("novo/AgarrarEntrada")
 combat_stats["enemy_attacks"]+=1
 sound.footstep(e)

## Contato abre uma sequência; apenas o AnimationTree avalia os clipes originais.
func _enemy_contact(e: CharacterBody3D) -> void:
 if _grab_player(e):
  e.hit_once=true
  combat_stats["enemy_hits"]+=1

# ---------------------------------------------------------------- luta ao ser pego
const LUTA_HISTORIA:="res://lateral/luta_historia.gd"
var luta: Node; var luta_pendente:=false
var luta_forcada:=false            # testes: liga a luta mesmo sem ser a cena principal

## Só numa partida de verdade: os testes do capítulo carregam o jogo como filho e seguem com as setas.
func luta_disponivel() -> bool: return luta_forcada or get_tree().current_scene==self

func _comecar_luta(e: CharacterBody3D) -> void:
 luta_pendente=false
 if luta!=null or not is_instance_valid(e) or player.dead: return
 set_process_input(false); set_process_unhandled_input(false)
 luta=load(LUTA_HISTORIA).new()
 luta.mundo=self; luta.alvo=e
 luta.acabou.connect(_fim_da_luta.bind(e))
 add_child(luta)

func _fim_da_luta(venceu: bool,e: CharacterBody3D) -> void:
 luta=null
 escape_advantage_until=elapsed+4.0
 enemy_turn=null; turn_cooldown=2.0
 if venceu:
  e.dead=true; e.down=true; e.velocity=Vector3.ZERO; e.collision_layer=0
  player.state="idle"; player.velocity=Vector3.ZERO; player.play("guarda")
  hud.say("[PROVISÓRIO] Ele caiu. Sai daqui.",3.0)
 else:
  player.dead=true; player.velocity=Vector3.ZERO
  _cena_morte(e)

func _grab_player(e: CharacterBody3D) -> bool:
 if walk_mode or luta!=null or luta_pendente: return false
 if escape.active or escape_blackout>0 or player.dead or player.hidden or paused: return false
 if elapsed<escape_advantage_until or e.dead or e.down or e.state=="escape_stunned": return false
 if phase not in ["investigate","chase"]: return false
 var delta: Vector3=(player.position-e.position)*Vector3(1,0,1)
 var radius=.35 if e.pursuer else .27
 if delta.length()>.27+radius+.10 or absf(player.position.y-e.position.y)>.2: return false
 if delta.length()<.01 or not visible_between(e.bone_point("Chest"),player.bone_point("Chest")): return false
 # Move só o corpo pela física. Nunca teletransporta os quadris nem modifica ossos.
 e.move_and_collide(delta.normalized()*(delta.length()-(.27+radius+.04)))
 if player.position.distance_to(e.position)<.27+radius+.005: return false
 if finisher_item_available and not e.pursuer:
  objectives.finish(e)
  return false
 objectives.close_screen()
 if parkour!=null: parkour.cancelar()
 cancel_heal(); _drop_load(); _cancel_interaction()
 recording=false; peek_door=null; tool_active.clear(); mouse_held=false
 if touch!=null: touch.release_all()
 _crouch(false)
 # Cultista comum: em vez do desafio das setas, é luta (o perseguidor continua como antes).
 if not e.pursuer and luta_disponivel():
  _comecar_luta.call_deferred(e)
  luta_pendente=true
  return true
 e.attack_target=null; e.strike_yaw_bias=0; e.velocity=Vector3.ZERO
 enemy_turn=null; turn_cooldown=1.0
 e.state="grab_hold"; e.clock=0; e.face(player.position)
 e.start_action("actions/agarrao")
 player.state="grabbed"; player.clock=0; player.velocity=Vector3.ZERO
 player.start_action("Body_Block"); player.face(e.position)
 action_target=e; escape.start()
 sound.emit_at("agarrao",player.position)
 sound.emit_at("roupa",player.position,-8)
 hud.say("AGARRADO · repita as setas da esquerda para a direita",escape.limit)
 return true

func escape_direction(code: int) -> void:
 if paused or escape_blackout>0: return
 var previous=escape.cursor
 var result=escape.press(code)
 # Retorno a cada tecla: tranco na câmera no acerto, tremor e vermelho no erro.
 if escape.cursor>previous:
  sound.ui("seta"); hud.agarrao_ok_t=Time.get_ticks_msec()/1000.0
  view.trauma=maxf(view.trauma,.22)
 if result<0:
  sound.ui("erro"); hud.agarrao_erro_t=Time.get_ticks_msec()/1000.0
  view.trauma=maxf(view.trauma,.6)
 if result<0: _escape_failure()
 elif result>0:
  sound.ui("sucesso")
  _escape_release(action_target)
  hud.say("Livre. Corra!",1.5)

func _escape_release(e: CharacterBody3D) -> void:
 player.state="idle"; player.velocity=Vector3.ZERO; player.play("guarda")
 if is_instance_valid(e):
  var back=(player.position-e.position)*Vector3(1,0,1)
  # Recuo de 30 cm com colisão; parede pode limitar a distância.
  if back.length()>.001: player.move_and_collide(back.normalized()*.30)
  e.state="escape_stunned"; e.clock=0; e.opening=2.0; e.velocity=Vector3.ZERO
  e.attack_target=null; e.play("guarda")
 escape_advantage_until=elapsed+1.5
 action_target=null; enemy_turn=null; turn_cooldown=1.5
 if touch!=null: touch.release_all()

func _escape_failure() -> void:
 objectives.close_screen()
 sound.ui("falha")
 escape.active=false
 player.dead=true; player.velocity=Vector3.ZERO
 _cena_morte(action_target if is_instance_valid(action_target) else null)
 if touch!=null: touch.release_all()

func _escape_tick(dt: float) -> void:
 if escape_blackout>0:
  escape_blackout=maxf(0,escape_blackout-dt)
  if escape_blackout>PRETO:
   player.animate(dt); morte.tick(dt)
  elif escape_blackout>0 and not hud.escape_black.visible: hud.show_escape_blackout(true)
  if escape_blackout<=0: morte.terminar(); restore_checkpoint()
  return
 player.clock+=dt; player.animate(dt)
 for e in enemies: e.animate(dt)
 if is_instance_valid(pursuer): pursuer.animate(dt)
 if escape.tick(dt): _escape_failure()

## Sobrescreve a morte/faca instantânea da base: perseguidor também abre sequência.
func _grab() -> void:
 if not is_instance_valid(pursuer): return
 if player.hidden: _leave_hide()
 _grab_player(pursuer)

func interact() -> void:
 if walk_mode:
  for door in school.doors:
   if _near_looking(door.center(),1.8): door.toggle(); return
  return
 if objectives.modal: return
 if player.hidden: _leave_hide(); return
 if sofa!=null and sofa.sentado: sofa.levantar(); return
 if player.state=="hang":
  vault["climb"]=true; player.clock=float(vault["hang_clock"]); player.state="vault"; return
 if player.state not in ["idle","heal","hang"] and not player.hidden: return
 if fluxo!=null and fluxo.interact(): return
 if objectives.interact(): return
 if medo!=null and medo.abrir_caixa(): return
 if sofa!=null and sofa.interagir(): return
 if ventilacao!=null and ventilacao.tentar_entrar(): return
 if not bag_found and player.position.distance_to(school.bag_at)<1.7 and player.position.y>2.5:
  if not objectives.has_bag_keys() and not (fluxo!=null and fluxo.legado_concluido): hud.say(objectives.text("porta_trancada"),4); return
  _begin_interaction("bag",school.bag,school.bag_at,Vector3.ZERO,"novo/PickUp_Table"); return
 if video_recorded and player.position.distance_to(school.gate_at)<3:
  _jump_gate(); return
 for item in tools:
  if not item["taken"] and _near_looking(item["at"],1.5):
   item["taken"]=true; item["node"].visible=false
   tool_inventory.append(item["name"]); hud.say("Ferramenta: "+item["name"],2); return
 for prop in school.reactive:
  if prop.has_meta("use") and _near_looking(prop.position,1.5):
   if prop.get_meta("finished",false): return
   if prop.get_meta("tool") in tool_inventory:
    tool_active={"node":prop,"name":prop.get_meta("use")}; player.tool_pose=true
   else: hud.say("Precisa de "+prop.get_meta("tool")+".",2)
   return
 for item in world_objects:
  if not item["taken"] and _near_looking(item["node"].position,1.5):
   item["taken"]=true; carried=item["node"]; return
 for door in school.doors:
  if _near_looking(door.center(),1.8):
   if door.moving: return
   if not objectives.unlock(door): return
   if fluxo!=null: fluxo.atualizar_trancas()
   var side=1.0 if (player.position-door.global_position).dot(door.normal)>0 else -1.0
   var handle: Vector3=door.handle_point(side)
   _porta_rapida(door,handle); return
 for item in school.pickups:
  if not item["taken"] and _near_looking(item["at"],1.5):
   item["taken"]=true; item["node"].visible=false
   if item["kind"]=="empanado": empanados.pegou()
   else: knife=true; hud.say("Faca guardada.",2)
   return
 for i in school.hides.size():
  if _near_looking(school.hides[i]["entry"]+Vector3.UP*.9,1.5):
   var hide=school.hides[i]
   _begin_interaction("hide",null,hide["inside"]+hide["normal"]*.38+Vector3.UP*1.05,-hide["normal"],"novo/Chest_Open",i); return
 var direction: Vector3=view.movement(raw_movement())
 if parkour!=null and parkour.tentar(direction):
  if conquistas!=null: conquistas.contar("mesa")
  return
 if try_vault(player,player.facing if direction.length()<.1 else direction,false) and conquistas!=null: conquistas.contar("mesa")

func _near_looking(at: Vector3,distance: float) -> bool:
 var delta=at-(player.position+Vector3.UP*.9)
 return delta.length()<distance and view.direction().dot(delta.normalized())>.25

## Oculto não é visível. Saber onde entrou é memória individual, não visão.
func enemy_sees(actor: CharacterBody3D,ignore_facing:=false) -> bool:
 if walk_mode or player.hidden: return false
 return super.enemy_sees(actor,ignore_facing)

var hide_witnesses: Dictionary={}
func _record_hide_witnesses() -> void:
 # Justo (Felipe: "acham o Miguel escondido do nada"): só testemunha quem já
 # caçava ou estava bem desconfiado, não quem patrulhava distraído.
 for e in enemies:
  if e.has_meta("repouso"): continue
  if not e.dead and not e.down and (e.aware or e.suspicion>=.5 or e.position.distance_to(player.position)<5.0) and enemy_sees(e): hide_witnesses[e.get_instance_id()]=true
 if is_instance_valid(pursuer) and enemy_sees(pursuer): hide_witnesses[pursuer.get_instance_id()]=true

func _enter_hide(index: int) -> void:
 _record_hide_witnesses()
 var witnessed=false
 for e in enemies:
  e.hunt.witnessed_hide=index if hide_witnesses.has(e.get_instance_id()) else -1
  if e.hunt.witnessed_hide==index:
   witnessed=true; e.last_seen=school.hides[index]["entry"]; e.aware=true
   if e.hunt.mode=="patrol": e.hunt.mode="last_seen"
 var pursuer_saw=is_instance_valid(pursuer) and hide_witnesses.has(pursuer.get_instance_id())
 super._enter_hide(index)
 # A flag da base serve apenas ao perseguidor; nunca herda a visão de outro NPC.
 seen_hiding=pursuer_saw
 if pursuer_saw:
  pursuer.last_seen=school.hides[index]["entry"]; pursuit_memory=9
 school.set_hide_open(index,false)
 hide_witnesses.clear()
 hud.say("Ele viu onde você entrou!" if witnessed or pursuer_saw else "Fique quieto. Escute os passos.",2)

func _leave_hide() -> void:
 if hidden_spot>=0: school.set_hide_open(hidden_spot,true)
 super._leave_hide()
 for e in enemies: e.hunt.witnessed_hide=-1
 hide_witnesses.clear()

## Vocalizações monstruosas fornecidas por Felipe, carregadas como recursos.
func _cultist_shout(e: CharacterBody3D) -> void:
 if conquistas!=null: conquistas.contar("grito")
 sound.shout(e)
 _spread_alert(e)
 hud.say("Um cultista gritou. Corra!",2)

func context_text() -> String:
 # Cenas primeiro: na abertura Miguel passa pela grade e não pode pedir senha.
 if phase in ["intro","sighting","discovery","gate_jump","ending","cozinha","duto","laboratorio","danca"]: return ""
 if fluxo!=null and not fluxo.prompt().is_empty(): return fluxo.prompt()
 if sofa!=null and not sofa.texto().is_empty(): return sofa.texto()
 if escape.active or escape_blackout>0: return ""
 if objectives!=null:
  var nearby=objectives.prompt()
  if not nearby.is_empty(): return nearby
  if objectives.bag_door.locked and _near_looking(objectives.bag_door.center(),1.8):
   return objectives.text("destrancar" if objectives.has_bag_keys() else "porta_trancada")
 if not tool_active.is_empty(): return "USANDO FERRAMENTA · mover ou sofrer dano interrompe"
 if recording: return "● REC  %02d s · mantenha o ritual enquadrado"%int(record_time)
 if not bag_found and _near_looking(school.bag_at,1.7): return "[Espaço] Pegar bolsa e celular"
 if bag_found and not video_recorded and can_frame_ritual(): return "[V] Gravar vídeo do ritual"
 if video_recorded and player.position.distance_to(school.gate_at)<3: return "[Espaço] Pular o portão 1"
 if carried!=null: return "[T / clique] Arremessar objeto · clique direito solta a carga"
 if player.hidden: return "ESCONDIDO · observe e escute · [Espaço] Sair"
 if show_help: return "WASD mover · Espaço interagir/pular · Ctrl agachar (correndo: deslizar) · V gravar · L lanterna"
 if ventilacao!=null and not ventilacao.texto().is_empty(): return ventilacao.texto()
 if medo!=null and not medo.texto().is_empty(): return medo.texto()
 for door in school.doors:
  if _near_looking(door.center(),1.8): return "[Espaço] "+("Fechar " if door.opened else "Abrir ")+door.title+(" · [F] Fresta" if not door.opened else "")
 for item in tools:
  if not item["taken"] and _near_looking(item["at"],1.5): return "[Espaço] Pegar "+item["name"]
 for prop in school.reactive:
  if prop.has_meta("use") and _near_looking(prop.position,1.5): return "[Espaço] Usar "+str(prop.get_meta("tool"))+" · "+str(prop.get_meta("use"))
 for item in world_objects:
  if not item["taken"] and _near_looking(item["node"].position,1.5): return "[Espaço] Pegar objeto · [T] Arremessar"
 var e=nearest_enemy(1.6,true)
 if e!=null and e.down: return "Ele vai levantar e chamar ajuda. Saia daqui."
 for item in school.pickups:
  if not item["taken"] and _near_looking(item["at"],1.5): return "[Espaço] Pegar "+item["kind"]
 for spot in school.hides:
  if _near_looking(spot["entry"]+Vector3.UP*.9,1.5): return "[Espaço] Esconder-se · quebre a visão antes"
 if e!=null and is_behind(e): return "Passe agachado sem chamar atenção"
 return _dica_parkour()

## Dica de parkour só quando há algo para subir logo à frente.
func _dica_parkour() -> String:
 if parkour==null or player.state!="idle" or player.crouched or not player.is_on_floor(): return ""
 var dir: Vector3=view.movement(raw_movement())
 if dir.length()<.1: dir=player.facing
 dir.y=0
 var o: Dictionary=parkour.obstaculo(player.position,dir.normalized())
 if o.is_empty() or not o.has("topo"): return ""
 var correndo: bool=Vector2(player.velocity.x,player.velocity.z).length()>2.5
 if o.get("fino",false) and correndo and o["altura"]<=1.15: return "[Espaço] Pular por cima"
 if o.get("cabe",false) and o["altura"]>=parkour.SUBIR_MIN and o["altura"]<=parkour.ESCALAR_MAX: return "[Espaço] Subir"
 return ""

func _tool_tick(dt: float) -> void:
 if raw_movement().length()>.1:
  tool_active.clear(); player.tool_pose=false; return
 var key: String=tool_active["name"]
 tool_progress[key]=minf(4,float(tool_progress[key])+dt)
 player.animate(dt)
 if tool_progress[key]>=4:
  tool_active["node"].set_meta("finished",true)
  _apply_tool_state(tool_active["node"],true)
  hud.say("Concluído: "+key,2)
  if key=="caixa de materiais":
   empanados.pegou()
  tool_active.clear(); player.tool_pose=false

func _apply_tool_state(prop: Node3D,complete: bool) -> void:
 prop.position=prop.get_meta("original_at",prop.position)
 var key=prop.get_meta("use","")
 if key=="caixa de materiais": prop.rotation.x=-.7 if complete else 0.0
 elif key=="livros altos" and complete: prop.position.y-=.55
 elif key=="luminária":
  var light: OmniLight3D=prop.get_meta("light") if prop.has_meta("light") else null
  if not is_instance_valid(light) and complete:
   light=OmniLight3D.new(); light.light_color=Color(.95,.8,.5); light.omni_range=5
   light.position=prop.position+Vector3.UP*1.4; school.add_child(light)
   prop.set_meta("light",light)
  if is_instance_valid(light): light.visible=complete

func _drop_load() -> void:
 if carried!=null:
  for item in world_objects:
   if item["node"]==carried: item["taken"]=false
 carried=null

func _loads_tick(dt: float) -> void:
 if carried!=null: carried.global_position=player.bone_point("RightHand")

func throw_object() -> void:
 if carried==null: return
 var prop=carried
 carried=null
 var from: Vector3=prop.position
 var desired=from+view.direction()*6
 desired.y=.15
 var ray=PhysicsRayQueryParameters3D.create(from,desired,1)
 var hit=get_world_3d().direct_space_state.intersect_ray(ray)
 if not hit.is_empty(): desired=hit["position"]
 var tween=prop.create_tween()
 tween.tween_property(prop,"position",desired,.55)
 tween.tween_callback(func():
  # Repetir o truque no mesmo lugar em pouco tempo faz o cultista desconfiar
  # de quem jogou; em outro lugar ou depois de um tempo, a distração funciona.
  var repetido: bool=distraction_count>0 and prop.position.distance_to(last_distraction)<4.0 and elapsed-last_distraction_time<20.0
  last_distraction=prop.position; last_distraction_time=elapsed
  disturbance=prop.position; disturbance_until=elapsed+6
  distraction_count+=1
  if repetido: disturbance=Vector3(from.x,0,from.z)
  for item in world_objects:
   if item["node"]==prop: item["taken"]=false
 )

func _pursuer_tick(dt: float) -> void:
 if walk_mode: return
 if escape.active or escape_blackout>0: return
 if is_instance_valid(pursuer) and pursuer.state=="escape_stunned":
  pursuer.clock+=dt; pursuer.animate(dt)
  if pursuer.clock>=2.0: pursuer.state="idle"; pursuer.play("guarda")
  return
 if is_instance_valid(pursuer) and phase=="chase" and pursuit_memory<=0 and pursuer.state=="idle" and not enemy_sees(pursuer,true):
  var nearby: Array[int]=[]
  for i in school.hides.size():
   if school.hides[i]["entry"].distance_to(pursuer.last_seen)<5: nearby.append(i)
  if not nearby.is_empty():
   search_time+=dt
   var index=nearby[int(search_time/5)%nearby.size()]
   var entry: Vector3=school.hides[index]["entry"]
   _navigate(pursuer,entry,1.25,dt)
   pursuer.animate(dt)
   if pursuer.position.distance_to(entry)<1.1 and player.hidden and seen_hiding and hidden_spot==index: _grab()
   return
 # Fuga roteirizada: pressão colada atrás e eventos até o portão.
 if is_instance_valid(pursuer) and phase=="chase" and fuga.ativa and not player.hidden and pursuer.position.distance_to(player.position)>=.83:
  fuga.tick(self,dt)
  return
 # A base para a 0,83 m: aqui aproxima até o contato real das cápsulas.
 if is_instance_valid(pursuer) and phase=="chase" and not player.hidden and pursuer.position.distance_to(player.position)<.83:
  if not _grab_player(pursuer):
   _navigate(pursuer,player.position,3.55,dt); pursuer.animate(dt)
  return
 super._pursuer_tick(dt)

func _seguir_escada(actor: CharacterBody3D,trilha: Array,passo: int,speed: float,dt: float) -> void:
 var i: int=clampi(actor.get_meta("degrau",1),0,trilha.size()-1)
 var alvo: Vector3=trilha[i]
 if Vector2(actor.position.x-alvo.x,actor.position.z-alvo.z).length()<.35 and i+passo>=0 and i+passo<trilha.size():
  i+=passo; actor.set_meta("degrau",i); alvo=trilha[i]
 actor.move_toward(alvo,speed,dt)
 actor.play("correr" if speed>2.5 else "andaFrente")

func _navigate(actor: CharacterBody3D,target: Vector3,speed: float,dt: float) -> void:
 # Escada (reta ou em U): segue os pontos de school.stairs_path, um de cada vez.
 var trilha: Array=school.stairs_path
 if target.y>2.5 and actor.position.y<3.2:
  if actor.position.distance_to(school.stairs_bottom)<1.4 and not actor.get_meta("subindo",false):
   actor.set_meta("subindo",true); actor.set_meta("degrau",1)
  if actor.get_meta("subindo",false):
   _seguir_escada(actor,trilha,1,speed,dt); return
  super._navigate(actor,school.stairs_bottom,speed,dt); return
 if actor.position.y>2.5 and target.y<1:
  if Vector2(actor.position.x-school.stairs_top.x,actor.position.z-school.stairs_top.z).length()<1.2 and not actor.get_meta("descendo",false):
   actor.set_meta("descendo",true); actor.set_meta("degrau",trilha.size()-2)
  if actor.get_meta("descendo",false):
   _seguir_escada(actor,trilha,-1,speed,dt); return
  actor.move_toward(school.stairs_top,speed,dt); actor.play("correr" if speed>2.5 else "andaFrente"); return
 if actor.position.y<.5: actor.set_meta("descendo",false)
 if actor.position.y>3.2: actor.set_meta("subindo",false)
 # Portas comuns também compram tempo de fuga; não são atravessadas pelo pathfinding.
 for door in school.doors:
  if not door.opened and actor.position.distance_to(door.position)<1.6:
   var before=(actor.position-door.position).dot(door.normal)
   var after=(target-door.position).dot(door.normal)
   if before*after<0 and actor.aware:
    var progress=float(door.get_meta("break",0.0))+dt
    door.set_meta("break",progress)
    if int(progress*2)!=int((progress-dt)*2): _impact(door.center(),false)
    if progress>(3.6 if actor.pursuer else 4.6): door.set_open(true)
    actor.play("guarda"); return
 super._navigate(actor,target,speed,dt)

func _build_paths() -> void:
 path_grid=AStarGrid2D.new()
 # Região da grade (células de 0,5 m) a partir do mapa, com margem da rua.
 var area: Rect2=school.limites().grow(2)
 path_grid.region=Rect2i(floori(area.position.x*2),floori(area.position.y*2),ceili(area.size.x*2),ceili(area.size.y*2))
 path_grid.cell_size=Vector2(.5,.5)
 path_grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 path_grid.update()
 for body in school.find_children("*","StaticBody3D",true,false):
  var shape: CollisionShape3D=null
  for child in body.get_children():
   if child is CollisionShape3D: shape=child; break
  if shape==null or not shape.shape is BoxShape3D: continue
  if body.has_meta("door") and body.get_meta("door").opened: continue
  var size: Vector3=shape.shape.size
  var world_size=body.global_basis.x.abs()*size.x+body.global_basis.y.abs()*size.y+body.global_basis.z.abs()*size.z
  var at: Vector3=body.to_global(shape.position)
  if at.y+world_size.y*.5<.3 or at.y-world_size.y*.5>1.7: continue
  for x in range(ceili((at.x-world_size.x*.5-.27)*2),floori((at.x+world_size.x*.5+.27)*2)+1):
   for z in range(ceili((at.z-world_size.z*.5-.27)*2),floori((at.z+world_size.z*.5+.27)*2)+1):
    var cell=Vector2i(x,z)
    if path_grid.is_in_boundsv(cell): path_grid.set_point_solid(cell,true)
 paths.clear()

func _snapshot(persist:=true) -> void:
 super._snapshot(false)
 checkpoint["version"]=6 # 6: três chaves, acesso cantina e atalho
 if fluxo!=null: checkpoint["fluxo"]=fluxo.save_state()
 if objectives!=null: checkpoint["objectives"]=objectives.save_state()
 checkpoint["bag"]=bag_found
 checkpoint["alert"]=alert_spread
 checkpoint["video"]=video_recorded
 checkpoint["before_ritual"]=before_ritual
 checkpoint["tools"]=tool_inventory.duplicate()
 checkpoint["tool_progress"]=tool_progress.duplicate()
 checkpoint["blood"]=blood.map(func(b): return [b.position.x,b.position.y,b.position.z])
 checkpoint["props"]=school.reactive.map(func(prop):return {"z":prop.rotation.z,"damage":prop.get_meta("damage",0)})
 checkpoint["objects"]=world_objects.map(func(item):return [item["node"].position.x,item["node"].position.y,item["node"].position.z])
 checkpoint["scare"]=scare_played
 checkpoint["sighting"]=sighting_seen
 if cozinha!=null: checkpoint["cozinha"]=cozinha.save_state()
 if laboratorio!=null: checkpoint["laboratorio"]=laboratorio.save_state()
 if persist:
  var file=FileAccess.open(_save_path(),FileAccess.WRITE)
  if file: file.store_string(JSON.stringify(checkpoint))

func _save_path() -> String:
 return "res://../work/capitulo1-qa-save.json" if qa_mode else "user://terror_checkpoint_v3.json"

func load_checkpoint() -> bool:
 if not FileAccess.file_exists(_save_path()): return false
 var saved=JSON.parse_string(FileAccess.get_file_as_string(_save_path()))
 if not saved is Dictionary or saved.get("version") not in [4,5,6] or saved.get("enemies",[]).size()!=enemies.size(): return false
 if not saved.has("objectives") and bool(saved.get("bag",false)):
  saved["objectives"]={"collected":["chave"],"unlocked":true}
 if int(saved.get("version",4))<6:
  if bool(saved.get("bag",false)):
   saved["fluxo"]={"fundos":true,"telhado":true,"senha":true,"grade":true,"legado":true}
  elif float(saved.get("position",[0,0,0])[1])>2.5:
   saved["position"]=[school.spawn.x,school.spawn.y,school.spawn.z]
  saved["version"]=6
 checkpoint=saved; restore_checkpoint(); return true

func restore_checkpoint() -> void:
 if fluxo!=null: fluxo.cancelar()
 if parkour!=null: parkour.cancelar()
 if walk_mode: _restore_walk_actors(); walk_mode=false
 pressure.reset(self)
 sound.reset()
 escape.clear(); escape_blackout=0; escape_advantage_until=0
 hud.show_escape_blackout(false)
 if touch!=null: touch.release_all()
 _cancel_interaction()
 if player.dead: death_count+=1
 objectives.close_screen()
 objectives.bag_door.locked=not bool(checkpoint.get("objectives",{}).get("unlocked",false))
 super.restore_checkpoint()
 bag_found=bool(checkpoint.get("bag",false))
 if cozinha!=null: cozinha.load_state(checkpoint.get("cozinha",{}))
 if laboratorio!=null: laboratorio.load_state(checkpoint.get("laboratorio",{}))
 fuga.ativa=false
 if phase in ["cozinha","laboratorio"]: phase="investigate"
 alert_spread=bool(checkpoint.get("alert",false))
 # Ritual volta ao transe se o alerta salvo não existia.
 ritual_noticed=alert_spread
 for f in school.ritual_figures:
  f.suspicion=0; f.aware=false; f.activity="ritual"; f.face(school.ritual_center)
 video_recorded=bool(checkpoint.get("video",false))
 before_ritual=bool(checkpoint.get("before_ritual",false))
 sighting_seen=bool(checkpoint.get("sighting",false))
 scare_played=bool(checkpoint.get("scare",false)); silhouette.visible=false
 silhouette.position=NIVEL.ponto(school,"silhueta")+Vector3(0,0,posmod(death_count,3))
 school.bag.visible=not bag_found
 tool_inventory.assign(checkpoint.get("tools",[]))
 tool_progress=checkpoint.get("tool_progress",{}).duplicate()
 for prop in school.reactive:
  if prop.has_meta("use"):
   var complete=float(tool_progress.get(prop.get_meta("use"),0))>=4
   prop.set_meta("finished",complete)
   _apply_tool_state(prop,complete)
 for coords in checkpoint.get("blood",[]): _stain(Vector3(coords[0],coords[1],coords[2]))
 for item in tools:
  item["taken"]=item["name"] in tool_inventory
  item["node"].visible=not item["taken"]
 for e in enemies:
  e.help_clock=0; e.knocked_before=false; e.alert_attempt=false; e.bleed=1 if e.health<100 else 0
  e.hunt.reset()
  if is_instance_valid(e.hunt_voice): e.hunt_voice.stop()
  e.evidence.clear(); e.traversal={}; e.set_meta("environment_kind","")
 for i in school.reactive.size():
  var props: Array=checkpoint.get("props",[])
  if i<props.size():
   school.reactive[i].rotation.z=float(props[i]["z"])
   school.reactive[i].set_meta("damage",props[i]["damage"])
 var objects: Array=checkpoint.get("objects",[])
 for i in world_objects.size():
  if i<objects.size(): world_objects[i]["node"].position=Vector3(objects[i][0],objects[i][1],objects[i][2])
  world_objects[i]["taken"]=false
 mouse_held=false; recording=false; record_time=0; fatigue=0
 player.tool_pose=false; tool_active.clear(); _drop_load()
 player.collision_layer=2
 for i in school.hides.size(): school.set_hide_open(i,false,true)
 hide_witnesses.clear()
 phone_light=false
 objectives.restore_state(checkpoint.get("objectives",{}))
 if fluxo!=null: fluxo.restore_state(checkpoint.get("fluxo",{}))
 view.yaw=PI/2
 if observacao!=null: observacao.restaurado()
 _build_paths()

func _stain(at: Vector3) -> void:
 var node=MeshInstance3D.new()
 var mesh=CylinderMesh.new()
 mesh.top_radius=.12; mesh.bottom_radius=.12; mesh.height=.006; mesh.radial_segments=8
 node.mesh=mesh; node.material_override=school.mats["red"]
 node.position=at+Vector3.UP*.012
 add_child(node); blood.append(node)

func _impact(at: Vector3,gore: bool) -> void:
 var event="impacto_corpo" if gore else "impacto_parede"
 for prop in school.reactive:
  if prop.position.distance_to(at)<1.2 and not gore:
   var material=String(prop.get_meta("kind",""))
   event="impacto_metal" if material=="metal" else "impacto_madeira" if material=="wood" else "impacto_parede"
   break
 sound.prepare(impact_audio,event,-3)
 super._impact(at,false)
 if gore:
  var floor_y=school.LEVEL if player.position.y>2.7 else 0.0
  _stain(Vector3(at.x,floor_y,at.z))
  for i in 4:
   var dot=MeshInstance3D.new(); var mesh=BoxMesh.new(); mesh.size=Vector3(.018,.018,.018)
   dot.mesh=mesh; dot.material_override=school.mats["red"]; dot.position=at
   add_child(dot)
   var tween=dot.create_tween()
   tween.tween_property(dot,"position",Vector3(at.x+sin(i*2.1)*.4,floor_y+.02,at.z+cos(i*1.8)*.4),.22+i*.03)
   tween.tween_callback(dot.queue_free)
 for prop in school.reactive:
  if prop.position.distance_to(at)<1.6 and not prop.has_meta("use"):
   var damage=int(prop.get_meta("damage",0))+1
   prop.set_meta("damage",damage)
   if damage>=3: prop.rotation.z=.13

func _capture() -> void:
 begin(); end_intro()
 player.position=NIVEL.ponto(school,"patio_aberto")
 view.yaw=PI/2
 await get_tree().create_timer(5).timeout
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../work/capitulo1.png"))
 get_tree().quit()

## Cultista calmo não faz parkour: a patrulha esbarrava em mesas e repetia o
## salto para sempre. Só quem está caçando Miguel pula obstáculos.
func try_vault(actor: CharacterBody3D,direction: Vector3,automatic: bool) -> bool:
 if actor.enemy and not actor.aware and not actor.pursuer: return false
 return super.try_vault(actor,direction,automatic)

## Aproximação varrida, contato no clipe e concessão apenas após tocar o objeto.
func _begin_interaction(kind: String,object: Node3D,contact: Vector3,direction: Vector3,clip: String,index:=-1) -> void:
 if kind=="hide": clip="novo/Interact"
 var forward=direction
 if forward.length()<.1: forward=((contact-player.position)*Vector3(1,0,1)).normalized()
 # Mede o clipe intacto. Procura lugar e orientação livres para o corpo
 # inteiro; não altera ossos, chaves de animação ou o objeto da interação.
 player.face(player.position+forward)
 var animation=player.anim.get_animation(clip)
 var event_time=.72 if clip.ends_with("Interact") else .30 if clip.ends_with("PickUp_Table") else .60
 var chosen=event_time
 var best:=INF
 var anchor=player.position
 var chosen_forward=forward
 var chosen_contact=contact
 var measure=preload("res://capitulo1/animacoes/metricas_passo.gd")
 var samples: Array=[]
 for i in 121:
  var time=lerpf(.25,maxf(.25,animation.length-.23),float(i)/120)
  var sample: Vector3=player.rig.global_position+measure.feet(player.rig,animation,time,true)[2]-player.position
  samples.append([time,sample])
 for angle in [0,-15,15,-30,30,-45,45,-60,60,-90,90,-120,120,180]:
  var turn=Basis(Vector3.UP,deg_to_rad(float(angle)))
  var direction_candidate=turn*forward
  var point=contact-direction_candidate*.16 if kind=="bag" else contact
  for sample in samples:
   var hand: Vector3=player.position+turn*sample[1]
   var candidate=player.position+(point-hand)*Vector3(1,0,1)
   var error=absf(hand.y-point.y)+absf(float(sample[0])-event_time)*.002+absf(float(angle))*.00001+candidate.distance_to(player.position)*.0001
   if error>=best or not CONTACT.room_for(player,candidate): continue
   if player.test_move(player.global_transform,candidate-player.position): continue
   best=error;chosen=sample[0];anchor=candidate;chosen_forward=direction_candidate;chosen_contact=point
 if best==INF:
  hud.say("Aproxime-se pelo lado livre.",1.5); return
 forward=chosen_forward;contact=chosen_contact
 player.face(player.position+forward)
 if kind=="hide": hide_witnesses.clear(); _record_hide_witnesses()
 interaction={"kind":kind,"object":object,"contact":contact,"anchor":anchor,"forward":forward,"clip":clip,"index":index,"started":false,"committed":false,"elapsed":0.0,"contact_time":chosen,"hand":"LeftHand","previous_time":0.0}
 player.state="interaction"; player.velocity=Vector3.ZERO
 player.play("guarda")

func _cancel_interaction() -> void:
 if interaction.is_empty(): return
 if interaction.get("kind")=="hide": hide_witnesses.clear()
 interaction.clear()
 if player.state=="interaction": player.state="idle"; player.play("guarda")

func _interaction_tick(dt: float) -> void:
 if interaction.is_empty(): player.state="idle"; return
 if raw_movement().length()>.1: _cancel_interaction(); return
 if interaction["kind"]=="hide": _record_hide_witnesses()
 interaction["elapsed"]+=dt
 if interaction["elapsed"]>4.0: _cancel_interaction(); return
 if interaction["kind"] in ["door","bag"] and not is_instance_valid(interaction["object"]): _cancel_interaction(); return
 var anchor: Vector3=interaction["anchor"]
 player.face(player.position+interaction["forward"],dt)
 if not interaction["started"]:
  var delta=anchor-player.position
  if delta.length()>.025:
   player.velocity=delta.normalized()*minf(1.4,delta.length()/maxf(dt,.001))
   player.move_and_collide(player.velocity*dt)
   player.play("andaFrente"); player.animate(dt); return
  player.velocity=Vector3.ZERO
  player.start_action(interaction["clip"]); interaction["started"]=true
 player.animate(dt)
 var clip=String(interaction["clip"])
 var time=player.motion.position()
 var contact_time=float(interaction["contact_time"])
 var fitted=player.bone_point(interaction.get("hand","LeftHand")).distance_to(interaction["contact"])<=.09
 var contact_event=float(interaction["previous_time"])<contact_time and time>=contact_time
 interaction["previous_time"]=time
 player.motion.consume("contact")
 if contact_event and not interaction["committed"]:
  var target: Vector3=interaction["contact"]
  if not fitted or player.bone_point(interaction.get("hand","LeftHand")).distance_to(target)>.09:
   _cancel_interaction(); return
  interaction["committed"]=true
  match interaction["kind"]:
   "bag":
    bag_found=true; school.bag.visible=false; checkpoint_index=1
    sound.emit_at("bolsa",school.bag_at,-5)
    _snapshot(); hud.say("Bolsa e celular recuperados. Desça e procure a origem das vozes.",5)
    get_tree().create_timer(5.5).timeout.connect(func(): if is_instance_valid(objectives): objectives.receber("bolsa"))
   "door":
    var door=interaction["object"]
    peek_door=null
    if not door.opened: door.swing=1.65 if (player.position-door.global_position).dot(door.normal)>0 else -1.65
    door.toggle()
   "hide": school.set_hide_open(int(interaction["index"]),true)
   # Portão e armário aguardam o fim do gesto após o contato.
 if player.motion.consume("finished"):
  var completed=interaction
  interaction={}
  player.state="idle"; player.play("guarda")
  if completed["committed"]:
   if completed["kind"]=="gate": _jump_gate_now()
   elif completed["kind"]=="hide": _enter_hide(int(completed["index"]))

## Leitura do maior nível existente, com alcance; não move nem corrige a IA.
func vigilance_level() -> float:
 if phase=="cozinha" and cozinha!=null: return cozinha.vigilancia
 if phase=="laboratorio" and laboratorio!=null: return laboratorio.vigilancia
 if walk_mode or paused or player.dead or phase not in ["investigate","chase","sighting"]: return 0.0
 var result:=0.0
 var actors: Array=[]; actors.append_array(enemies); actors.append_array(school.ritual_figures)
 if is_instance_valid(pursuer): actors.append(pursuer)
 for actor in actors:
  if actor.dead or actor.down or actor.position.distance_to(player.position)>10.5: continue
  result=maxf(result,clampf(actor.suspicion,0,1))
 return result
