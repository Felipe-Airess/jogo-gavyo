extends SceneTree
## Mede, em cada clipe de ataque, os instantes em que um punho, cotovelo, joelho ou pé chega mais
## longe do eixo do corpo: instante, distância horizontal, ângulo em relação à frente e altura (m).
## Uso: Godot --headless --path godot-3d --script res://lateral/medir.gd -- clipe1 clipe2 ...
const LUTA=preload("res://lateral/luta.res")
const MODELOS=preload("res://capitulo1/modelos_definitivos.gd")
const MEMBROS:={"punhoE":"LeftMiddleProximal","punhoD":"RightMiddleProximal","cotoveloE":"LeftLowerArm","cotoveloD":"RightLowerArm",
 "joelhoE":"LeftLowerLeg","joelhoD":"RightLowerLeg","peE":"LeftToes","peD":"RightToes"}
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var m: Node3D=MODELOS.instantiate("miguel"); root.add_child(m)
 var sk: Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
 var ap:=AnimationPlayer.new(); m.add_child(ap); ap.root_node=ap.get_path_to(m); ap.add_animation_library("luta",LUTA)
 var nomes: Array=Array(OS.get_cmdline_user_args())
 for nome in nomes:
  if not ap.has_animation("luta/"+nome): print("FALTA ",nome); continue
  var dur: float=ap.get_animation("luta/"+nome).length
  ap.play("luta/"+nome); ap.pause()
  var serie:={}
  for k in int(dur*30)+1:
   ap.seek(k/30.0,true)
   var q: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Hips"))).origin
   for mb in MEMBROS:
    var p: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone(MEMBROS[mb]))).origin
    if not serie.has(mb): serie[mb]=[]
    serie[mb].append(Vector3(p.x-q.x,p.y,p.z-q.z))
  var picos: Array=[]
  for mb in MEMBROS:
   var s: Array=serie[mb]
   var d: Array=s.map(func(v): return Vector2(v.x,v.z).length())
   for i in range(3,d.size()-3):
    if d[i]==d.slice(i-6 if i>=6 else 0,i+7).max() and d[i]-d.slice(maxi(0,i-10),i).min()>.22 and d[i]>.45:
     var v: Vector3=s[i]
     picos.append([i/30.0,mb,d[i],rad_to_deg(atan2(v.x,v.z)),v.y,d[i]-d.slice(maxi(0,i-10),i).min()])
  picos.sort_custom(func(a,b): return a[0]<b[0])
  var t:=""
  for p in picos: t+=" | %.2f %s d=%.2f ang=%d alt=%.2f"%[p[0],p[1],p[2],int(p[3]),p[4]]
  print("G ",nome," %.2fs"%dur,t)
 quit()
