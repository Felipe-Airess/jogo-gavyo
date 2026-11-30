extends SceneTree
## Traz de volta um clipe editado no Blender (tools/blender/rig_miguel.py,
## modo exportar) para a biblioteca do jogo, no mesmo formato dos outros:
## rotações dos ossos + posição do quadril, caminho MiguelRig/Skeleton3D:<osso>.
## Uso: godot --headless --path . -s tools/importar_clipe_blender.gd -- <entrada.glb> <nome> [--comparar <clipe_original>] [--salvar]
## Sem --salvar só mede (não altera a biblioteca).
## --quadril-do-modelo <id>: o glb traz o quadril em unidades reais do esqueleto
## (autorado do zero); divide pelo motion_scale do modelo, como a biblioteca guarda.
const DESTINO:="res://capitulo1/animacoes/biblioteca.res"
const DEF:=preload("res://capitulo1/modelos_definitivos.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var a:=OS.get_cmdline_user_args()
 var entrada: String=a[0]; var nome: String=a[1]
 var comparar:=""; var salvar:=a.has("--salvar")
 if a.has("--comparar"): comparar=a[a.find("--comparar")+1]
 var doc:=GLTFDocument.new(); var st:=GLTFState.new()
 var err:=doc.append_from_file(entrada,st)
 if err!=OK: print("ERRO leitura ",err); quit(1); return
 var cena: Node=doc.generate_scene(st); root.add_child(cena)
 var ap: AnimationPlayer=cena.find_children("*","AnimationPlayer",true,false)[0]
 var origem: Animation=ap.get_animation(ap.get_animation_list()[0])
 var clip:=Animation.new(); clip.length=origem.length; clip.step=1.0/30
 var lib: AnimationLibrary=load(DESTINO)
 var ref: Animation=lib.get_animation(comparar) if comparar!="" else null
 var escala_quadril:=1.0
 if a.has("--quadril-do-modelo"):
  var corpo: Node3D=DEF.instantiate(a[a.find("--quadril-do-modelo")+1])
  escala_quadril=(corpo.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D).motion_scale
  corpo.free()
  print("QUADRIL dividido por motion_scale=",escala_quadril)
 # Mesmo conjunto de trilhas do clipe de referência (ou rotações + quadril).
 var quer:={}
 if ref:
  for t in ref.get_track_count(): quer[String(ref.track_get_path(t))+"|"+str(ref.track_get_type(t))]=true
 for t in origem.get_track_count():
  var tipo:=origem.track_get_type(t)
  var osso:=String(origem.track_get_path(t)).get_slice(":",1)
  if osso=="": continue
  var caminho:="MiguelRig/Skeleton3D:"+osso
  if ref and not quer.has(caminho+"|"+str(tipo)): continue
  if not ref and not (tipo==Animation.TYPE_ROTATION_3D or (tipo==Animation.TYPE_POSITION_3D and osso=="Hips")): continue
  var n:=clip.add_track(tipo); clip.track_set_path(n,NodePath(caminho))
  for k in origem.track_get_key_count(t):
   var valor=origem.track_get_key_value(t,k)
   if tipo==Animation.TYPE_POSITION_3D and osso=="Hips": valor/=escala_quadril
   clip.track_insert_key(n,origem.track_get_key_time(t,k),valor)
 print("CLIPE ",nome," trilhas=",clip.get_track_count()," dur=%.2f"%clip.length)
 if ref: _comparar(ref,clip)
 if salvar:
  if lib.has_animation(nome): lib.remove_animation(nome)
  lib.add_animation(nome,clip)
  print("SALVO erro=",ResourceSaver.save(lib,DESTINO))
 quit()

## Pose dos dois clipes no Miguel do jogo, quadro a quadro (lê; não escreve osso).
func _comparar(a: Animation,b: Animation) -> void:
 var m: Node3D=DEF.instantiate("miguel"); root.add_child(m)
 var sk: Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
 var pa:=_posicoes(m,sk,a); var pb:=_posicoes(m,sk,b)
 var pior:=0.0; var onde:=""
 for k in pa:
  if not pb.has(k): continue
  var d: float=pa[k].distance_to(pb[k])
  if d>pior: pior=d; onde=k
 print("COMPARACAO pior diferenca=%.4f m em %s (%d amostras)"%[pior,onde,pa.size()])
func _posicoes(m: Node3D,sk: Skeleton3D,anim: Animation) -> Dictionary:
 var ap:=AnimationPlayer.new(); m.add_child(ap); ap.root_node=ap.get_path_to(m)
 var lib:=AnimationLibrary.new(); lib.add_animation("x",anim); ap.add_animation_library("",lib)
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.play("x")
 var out:={}
 var t:=0.0
 while t<=anim.length:
  ap.seek(t,true); sk.force_update_all_bone_transforms()
  for o in ["Hips","Head","LeftHand","RightHand","LeftFoot","RightFoot","LeftLowerArm","RightLowerArm","LeftLowerLeg","RightLowerLeg"]:
   out["%s@%.2f"%[o,t]]=sk.get_bone_global_pose(sk.find_bone(o)).origin
  t+=.1
 ap.stop(); m.remove_child(ap); ap.free()
 return out
