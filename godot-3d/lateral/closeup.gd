extends SceneTree
## Diagnóstico do corpo do Miguel: mesma pose em cada versão do modelo, de perto, luz neutra.
## Uso: Godot --path godot-3d --script res://lateral/closeup.gd -- <pasta>
const NOVO=preload("res://capitulo1/animacoes/biblioteca.res")
const LUTA=preload("res://lateral/luta.res")
const BASE:="res://capitulo1/assets/definitivos/miguel/"
const MODELOS:=["miguel_leve.fbx"]
## [clipe, instante]; "" = pose de descanso do próprio arquivo
const POSES:=[["luta/fighting_idle",0.5],["luta/cross_punch",0.45],["luta/hook_punch",0.6],["luta/kicking",0.7],["luta/knee_jab",0.8],["luta/blocking",0.4],["luta/taking_punch",0.5],["luta/uppercut_jab",1.0]]
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var pasta: String=OS.get_cmdline_user_args()[0]
 var w:=Node3D.new(); root.add_child(w)
 var env:=WorldEnvironment.new(); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.35,.4,.5)
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color.WHITE; e.ambient_light_energy=.7; env.environment=e; w.add_child(env)
 var sol:=DirectionalLight3D.new(); sol.rotation_degrees=Vector3(-35,25,0); sol.light_energy=.7; w.add_child(sol)
 var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=2.1; w.add_child(cam); cam.position=Vector3(0,.98,5); cam.current=true
 var folha: Image=null
 for m in MODELOS.size():
  var cena: Node3D=load(BASE+MODELOS[m]).instantiate(); w.add_child(cena)
  var arm: Node3D=cena.get_node_or_null("Armature")
  if arm!=null: arm.name="MiguelRig"
  var sk: Skeleton3D=cena.find_children("*","Skeleton3D",true,false)[0]
  var tris:=0; var superficies:=0
  var caixa:=AABB(); var primeiro:=true
  for mi in cena.find_children("*","MeshInstance3D",true,false):
   for k in mi.mesh.get_surface_count():
    var ar: Array=mi.mesh.surface_get_arrays(k); superficies+=1
    var idx=ar[Mesh.ARRAY_INDEX]; tris+=(idx.size() if idx!=null and idx.size()>0 else ar[Mesh.ARRAY_VERTEX].size())/3
    var mat=mi.mesh.surface_get_material(k)
    if mat is BaseMaterial3D and m==0 and k==0: print("MAT cull=",mat.cull_mode," transp=",mat.transparency)
  print("MODELO ",MODELOS[m]," triangulos=",tris," ossos=",sk.get_bone_count()," nome_do_rig=",arm.name if arm else "?")
  var h: float=(sk.global_transform*sk.get_bone_global_rest(sk.find_bone(sk.get_bone_name(0)))).origin.y
  var ap:=AnimationPlayer.new(); cena.add_child(ap); ap.add_animation_library("novo",NOVO); ap.add_animation_library("luta",LUTA)
  # altura medida pelos ossos, para enquadrar os três iguais
  var ys: Array=[]
  for b in sk.get_bone_count(): ys.append((sk.global_transform*sk.get_bone_global_rest(b)).origin.y)
  var f: float=1.62/(float(ys.max())-float(ys.min()))
  cena.scale*=f; cena.position.y=-float(ys.min())*f+.04
  for p in POSES.size():
   var clipe: String=POSES[p][0]
   sk.reset_bone_poses()
   if clipe!="" and ap.has_animation(clipe): ap.play(clipe); ap.seek(POSES[p][1],true); ap.pause()
   cena.rotation.y=PI*.5 if clipe!="" else 0.0
   for i in 6: await process_frame
   await RenderingServer.frame_post_draw
   var im:=root.get_texture().get_image(); var s:=im.get_height()
   var corte:=im.get_region(Rect2i((im.get_width()-s)/2,0,s,s)); corte.resize(420,420)
   if folha==null: folha=Image.create(420*POSES.size(),420*MODELOS.size(),false,corte.get_format())
   folha.blit_rect(corte,Rect2i(0,0,420,420),Vector2i(p*420,m*420))
  cena.free()
 folha.save_png(pasta+"/miguel-modelos.png")
 quit()
