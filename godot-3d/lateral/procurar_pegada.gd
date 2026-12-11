extends SceneTree
## Procura, em todos os clipes, o instante em que as DUAS mãos estão à frente, na altura do peito.
const LUTA=preload("res://lateral/luta.res")
const MODELOS=preload("res://capitulo1/modelos_definitivos.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var m: Node3D=MODELOS.instantiate("miguel"); root.add_child(m)
 var sk: Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
 var ap:=AnimationPlayer.new(); m.add_child(ap); ap.root_node=ap.get_path_to(m); ap.add_animation_library("luta",LUTA)
 var achados: Array=[]
 for nome in LUTA.get_animation_list():
  if String(nome)==nome and (nome.begins_with("gestures") or nome.begins_with("male_")): continue
  ap.play("luta/"+nome); ap.pause()
  var dur: float=LUTA.get_animation(nome).length
  var melhor:=[0.0,0.0,0.0,0.0]
  for k in int(dur*10)+1:
   ap.seek(k/10.0,true)
   var q: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Hips"))).origin
   var e: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("LeftMiddleProximal"))).origin-q
   var d: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("RightMiddleProximal"))).origin-q
   var peito: float=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("UpperChest"))).origin.y
   if e.z>.3 and d.z>.3 and absf(e.x)<.3 and absf(d.x)<.3 and absf(e.y+q.y-peito)<.25 and absf(d.y+q.y-peito)<.25 and q.y>.75:
    var nota: float=minf(e.z,d.z)
    if nota>melhor[0]: melhor=[nota,k/10.0,maxf(e.z,d.z),e.y+q.y]
  if melhor[0]>0.0: achados.append([melhor[0],nome,melhor[1],melhor[2],melhor[3]])
 achados.sort_custom(func(a,b): return a[0]>b[0])
 for a in achados.slice(0,14): print("P %-34s t=%.1f maos=%.2f/%.2f alt=%.2f"%[a[1],a[2],a[0],a[3],a[4]])
 quit()
