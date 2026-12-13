extends SceneTree
## Acrescenta à biblioteca.res clipes do Mixamo (capitulo1/animacoes/mixamo/,
## importados com mapa_ossos_mixamo.tres), sem tocar nos demais. Mesma limpeza
## do adicionar_uthana.gd: só rotações e a altura do quadril.
const ORIGEM:="res://capitulo1/animacoes/mixamo/"
const DESTINO:="res://capitulo1/animacoes/biblioteca.res"
## arquivo → [nome na biblioteca, loop]
const CLIPES:={
 "Olhar_Em_Volta":["Olhar_Em_Volta",false],    # espera longa (11 s) olhando para os lados, desarmado
 "Olhar_Calmo":["Olhar_Calmo",false],          # espera de 7,8 s
 "Olhar_Nervoso":["Olhar_Nervoso",false],      # espera nervosa de 6,3 s, para quando está com medo
 "Headspin_Start":["Headspin_Start",false],
 "Head_Spinning":["Head_Spinning",true],
 "Headspin_End":["Headspin_End",false],
}
var target: Skeleton3D
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var model=load("res://prototipo/arquivo/miguel_animado.glb").instantiate()
 root.add_child(model)
 target=model.find_children("*","Skeleton3D",true,false)[0]
 var library: AnimationLibrary=load(DESTINO)
 for arquivo in CLIPES:
  var scene=load(ORIGEM+arquivo+".fbx").instantiate()
  var ap: AnimationPlayer=scene.find_children("*","AnimationPlayer",true,false)[0]
  var a: Animation=clean_clip(ap.get_animation("mixamo_com"))   # a primeira da lista é o RESET
  a=aterrar(a,model)
  if CLIPES[arquivo][1]: a.loop_mode=Animation.LOOP_LINEAR
  var nome: String=CLIPES[arquivo][0]
  if library.has_animation(nome): library.remove_animation(nome)
  library.add_animation(nome,a)
  print("MIXAMO ",nome," trilhas=",a.get_track_count()," dur=%.2f"%a.length)
  scene.free()
 var err=ResourceSaver.save(library,DESTINO)
 print("BIBLIOTECA ",library.get_animation_list().size()," erro=",err)
 model.free()
 quit(err)

func clean_clip(source: Animation) -> Animation:
 var a: Animation=source.duplicate(true)
 a.loop_mode=Animation.LOOP_NONE
 for t in range(a.get_track_count()-1,-1,-1):
  var bone=String(a.track_get_path(t)).get_slice(":",1)
  var type=a.track_get_type(t)
  if target.find_bone(bone)<0 or (type!=Animation.TYPE_ROTATION_3D and not (type==Animation.TYPE_POSITION_3D and bone=="Hips")):
   a.remove_track(t); continue
  a.track_set_path(t,NodePath("MiguelRig/Skeleton3D:"+bone))
  if type==Animation.TYPE_POSITION_3D:
   for k in a.track_get_key_count(t):
    var p: Vector3=a.track_get_key_value(t,k); p.x=0; p.z=0; a.track_set_key_value(t,k,p)
 return a

## Aterra o clipe no corpo do Miguel: em cada quadro, o ponto mais baixo do
## esqueleto toca o chão (y=0). Corrige proporção diferente (tronco/cabeça do
## Miguel mais compridos) em poses de ponta-cabeça. Só mexe na altura do quadril.
func aterrar(a: Animation,model: Node3D) -> Animation:
 var hips_t:=-1
 for t in a.get_track_count():
  if a.track_get_type(t)==Animation.TYPE_POSITION_3D: hips_t=t
 if hips_t<0: return a
 var ap:=AnimationPlayer.new(); model.add_child(ap)
 ap.root_node=ap.get_path_to(model)
 var lib:=AnimationLibrary.new(); lib.add_animation("a",a); ap.add_animation_library("t",lib)
 ap.play("t/a")
 var escala: float=target.global_transform.basis.get_scale().y
 for k in a.track_get_key_count(hips_t):
  var tempo: float=a.track_get_key_time(hips_t,k)
  ap.seek(tempo,true)
  var menor:=INF
  for b in target.get_bone_count():
   var y: float=(target.global_transform*target.get_bone_global_pose(b)).origin.y
   menor=minf(menor,y)
  var p: Vector3=a.track_get_key_value(hips_t,k)
  # menor está no mundo; o quadril está no espaço do esqueleto.
  p.y-=(menor-.02)/maxf(escala,.0001)
  a.track_set_key_value(hips_t,k,p)
 ap.queue_free()
 return a
