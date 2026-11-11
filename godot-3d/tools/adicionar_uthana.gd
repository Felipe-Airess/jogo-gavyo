extends SceneTree
## Acrescenta à biblioteca.res os clipes do Uthana (esqueleto UE5 Manny,
## reimportados com mapa_ossos_uthana.tres). Não toca nos FBX de origem nem
## nos outros clipes. Limpeza igual à de preparar_biblioteca.gd: só rotações e
## a altura do quadril; deslocamento horizontal fica com a cápsula.
const ORIGEM:="res://capitulo1/assets/animacoes/uthana/"
const DESTINO:="res://capitulo1/animacoes/biblioteca.res"
## arquivo → [nome na biblioteca, loop, início, fim] (trecho em segundos;
## fim 0 = até o final). Trechos medidos pela altura do quadril e das mãos.
const CLIPES:={
 "01_vault":["U_Vault",false,1.4,4.4],
 "02_escalada":["U_Escalada",false,.15,3.8],
 "03_rastejar":["U_Rastejar",true],
 "04_morte":["U_Morte",false,1.5,3.6],
 "05_susto":["U_Susto",false,1.65,3.2],
 "06_encurralado":["U_Encurralado",true],
 "07_espiar":["U_Espiar",false],
 "08_armario":["U_Armario",true],
 "09_andar_medo":["U_AndarMedo",true],
 "10_pouso":["U_Pouso",false,.75,3.6],
 "11_celular":["U_Celular",true],
 "12_portao":["U_Portao",false],
 "13_danca_empanado":["U_Danca",false],
 "14_morte_punhal":["U_MortePunhal",false],
 "15b_cultista_punhal_editado":["U_CultistaPunhal",false],  # descida refeita no Blender (tools/blender/punhalada.py)
 "16_arrastado":["U_Arrastado",true],
 "17_cultista_arrasta":["U_CultistaArrasta",true],
 "19_faca_costas":["U_FacaCostas",false],
 "20_faca_soltar":["U_FacaSoltar",false],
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
  var a: Animation=clean_clip(ap.get_animation(ap.get_animation_list()[0]))
  if CLIPES[arquivo].size()>2: a=recortar(a,CLIPES[arquivo][2],CLIPES[arquivo][3])
  if CLIPES[arquivo][1]: a.loop_mode=Animation.LOOP_LINEAR
  var nome: String=CLIPES[arquivo][0]
  if nome=="U_Portao": marcar_pegada(a)
  if library.has_animation(nome): library.remove_animation(nome)
  library.add_animation(nome,a)
  print("UTHANA ",nome," trilhas=",a.get_track_count()," dur=%.2f"%a.length," loop=",a.loop_mode)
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
    var p: Vector3=a.track_get_key_value(t,k)
    p.x=0; p.z=0
    a.track_set_key_value(t,k,p)
 return a

## Trecho [t0,t1] reamostrado a 30 fps, começando em 0.
func recortar(src: Animation,t0: float,t1: float) -> Animation:
 if t1<=0: t1=src.length
 t1=minf(t1,src.length)
 var a:=Animation.new(); a.length=t1-t0
 for t in src.get_track_count():
  var tipo=src.track_get_type(t)
  var n=a.add_track(tipo); a.track_set_path(n,src.track_get_path(t))
  var k:=0
  while true:
   var tempo:=minf(t0+k/30.0,t1)
   if tipo==Animation.TYPE_ROTATION_3D: a.rotation_track_insert_key(n,tempo-t0,src.rotation_track_interpolate(t,tempo))
   elif tipo==Animation.TYPE_POSITION_3D: a.position_track_insert_key(n,tempo-t0,src.position_track_interpolate(t,tempo))
   if tempo>=t1: break
   k+=1
 return a

## Portão: o quadro da pegada é onde a mão esquerda fica mais alta no
## primeiro segundo. O jogo alinha esse quadro com a grade (evento "contact").
func marcar_pegada(a: Animation) -> void:
 var M=preload("res://capitulo1/animacoes/metricas_passo.gd")
 var melhor:=.1; var alto:=-INF
 var t:=.05
 while t<=1.2:
  var mao: Vector3=M.feet(target,a,t,true)[2]
  if mao.y>alto: alto=mao.y; melhor=t
  t+=1.0/30
 var n=a.add_track(Animation.TYPE_METHOD); a.track_set_path(n,NodePath(".."))
 a.track_insert_key(n,melhor,{"method":"_animation_event","args":["contact"]})
 print("PEGADA U_Portao t=%.3f mao_y=%.2f"%[melhor,alto])
