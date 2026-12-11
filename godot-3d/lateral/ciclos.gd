extends SceneTree
## Procura, no clipe do atacante, o instante em que fica montado e os ciclos de soco (poses que se repetem).
const MODELOS=preload("res://capitulo1/modelos_definitivos.gd")
const OSSOS:=["Head","LeftHand","RightHand","LeftLowerArm","RightLowerArm","Spine","LeftLowerLeg","RightLowerLeg","LeftFoot","RightFoot"]
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var lib: AnimationLibrary=load("res://lateral/luta.res")
 var m: Node3D=MODELOS.instantiate("miguel"); root.add_child(m)
 var sk: Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
 var ap:=AnimationPlayer.new(); m.add_child(ap); ap.root_node=ap.get_path_to(m); ap.add_animation_library("l",lib)
 for nome in OS.get_cmdline_user_args():
  var a: Animation=lib.get_animation(nome); ap.play("l/"+nome)
  var poses: Array=[]; var maos: Array=[]
  var n:=int(a.length*30)
  for i in n+1:
   ap.seek(i/30.0,true); ap.advance(0)
   var h: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Hips"))).origin
   var v: Array=[]
   for o in OSSOS: v.append((sk.global_transform*sk.get_bone_global_pose(sk.find_bone(o))).origin-h)
   poses.append(v)
   maos.append([(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("LeftHand"))).origin.y,(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("RightHand"))).origin.y,h.y])
  # velocidade da pose
  var linha:="T %s\n  t   mãoE  mãoD  quadril  mexe\n"%nome
  for i in range(0,n+1,3):
   var mexe:=0.0
   if i>0:
    for k in OSSOS.size(): mexe+=(poses[i][k]-poses[i-1][k]).length()
   linha+="  %.2f %.2f  %.2f  %.2f     %.3f\n"%[i/30.0,maos[i][0],maos[i][1],maos[i][2],mexe]
  print(linha)
  # instantes em que a pose volta a parecer a de repouso (montado, mãos baixas): fronteiras de cada soco
  var ref: Array=poses[int(2.4*30)]
  var dist: Array=[]
  for i in range(int(2.4*30),n+1):
   var d:=0.0
   for k in OSSOS.size(): d+=(poses[i][k]-ref[k]).length()
   dist.append(d)
  var mins:=[]
  for j in range(3,dist.size()-3):
   if dist[j]<dist[j-1] and dist[j]<=dist[j+1] and dist[j]<dist[j-2] and dist[j]<=dist[j+2]: mins.append("%.2f(%.2f)"%[(j+int(2.4*30))/30.0,dist[j]])
  print("R voltas à pose de repouso (t(distância)): ",", ".join(mins))
  # pontos de pausa: instantes de pouco movimento (mão no alto, antes de descer)
  var vel: Array=[0.0]
  for i in range(1,n+1):
   var mv:=0.0
   for k in OSSOS.size(): mv+=(poses[i][k]-poses[i-1][k]).length()
   vel.append(mv)
  var pausas:=[]
  for i in range(int(2.3*30),n-2):
   var janela: Array=vel.slice(maxi(0,i-4),i+5)
   if vel[i]==janela.min() and vel[i]<.14: pausas.append("%.2f(%.3f)"%[i/30.0,vel[i]])
  print("Z pontos de pausa: ",", ".join(pausas))
  # período: para cada instante 2.4..5, o atraso (0.3..1.2 s) em que a pose mais se repete
  var melhor: Array=[]
  for lag in range(9,37):
   var soma:=0.0; var c:=0
   for i in range(int(2.6*30),int(5.5*30)):
    if i+lag>n: break
    for k in OSSOS.size(): soma+=(poses[i][k]-poses[i+lag][k]).length()
    c+=1
   melhor.append([soma/maxf(1,c),lag/30.0])
  melhor.sort_custom(func(x,y): return x[0]<y[0])
  print("P %s períodos prováveis (s, erro): %s"%[nome,str(melhor.slice(0,4).map(func(x): return "%.2f s (%.2f)"%[x[1],x[0]]))])
 quit()
