extends SceneTree
## Ficha de cada clipe: duração, quanto anda, altura do quadril e picos de mãos, pés, joelhos e cabeça.
## Uso: Godot --headless --path godot-3d --script res://lateral/analisar.gd -- nome...
const MODELOS=preload("res://capitulo1/modelos_definitivos.gd")
const OSSOS:={"mE":"LeftMiddleProximal","mD":"RightMiddleProximal","peE":"LeftToes","peD":"RightToes","joE":"LeftLowerLeg","joD":"RightLowerLeg","cab":"Head"}
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var lib: AnimationLibrary=load("res://lateral/luta.res")
 var m: Node3D=MODELOS.instantiate("miguel"); root.add_child(m)
 var sk: Skeleton3D=m.find_children("*","Skeleton3D",true,false)[0]
 var ap:=AnimationPlayer.new(); m.add_child(ap); ap.root_node=ap.get_path_to(m); ap.add_animation_library("l",lib)
 var nomes: Array=Array(OS.get_cmdline_user_args())
 for nome in nomes:
  var a: Animation=lib.get_animation(nome); ap.play("l/"+nome)
  var v: PackedVector2Array=a.get_meta("viagem",PackedVector2Array())
  var curvas:={}; var hy: Array=[]
  for i in int(a.length*30)+1:
   ap.seek(minf(i/30.0,a.length),true); ap.advance(0)
   var h: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("Hips"))).origin; hy.append(h.y)
   for k in OSSOS:
    var p: Vector3=(sk.global_transform*sk.get_bone_global_pose(sk.find_bone(OSSOS[k]))).origin
    if not curvas.has(k): curvas[k]=[]
    curvas[k].append(Vector3(Vector2(p.x-h.x,p.z-h.z).length(),rad_to_deg(atan2(p.x,p.z)),p.y))
  var picos: Array=[]
  for k in curvas:
   var c: Array=curvas[k]; var lim: float=.5 if k.begins_with("m") or k.begins_with("pe") else (.38 if k.begins_with("jo") else .15)
   for i in range(3,c.size()-3):
    var viz: Array=c.slice(maxi(0,i-6),i+7).map(func(x): return x.x)
    if c[i].x>lim and c[i].x==viz.max(): picos.append([i/30.0,c[i].x,"%.2f %s %.2f a%.0f h%.2f"%[i/30.0,k,c[i].x,c[i].y,c[i].z]])
  picos.sort_custom(func(x,y): return x[1]>y[1])
  if OS.get_environment("SO_CAB")!="": picos=picos.filter(func(x): return " cab " in x[2])
  var top: Array=picos.slice(0,9); top.sort_custom(func(x,y): return x[0]<y[0])
  # trechos em que alguma mão, pé ou joelho se mexe (resto = parado em guarda)
  var ativo: Array=[]; var seg: Array=[]; var abre:=-1.0; var ult:=-9.0
  for i in range(1,curvas.mE.size()):
   var mov:=0.0
   for k in ["mE","mD","peE","peD","joE","joD"]: mov+=absf(curvas[k][i].x-curvas[k][i-1].x)+absf(curvas[k][i].z-curvas[k][i-1].z)
   if mov>.014:
    if abre<0.0: abre=i/30.0
    ult=i/30.0
   elif abre>=0.0 and i/30.0-ult>.3: seg.append("%.2f–%.2f"%[abre,ult]); abre=-1.0
  if abre>=0.0: seg.append("%.2f–%.2f"%[abre,ult])
  print("S %s trechos: %s"%[nome,"  ".join(seg)])
  var fz:=0.0; var mz:=0.0; var nz:=0.0
  for p in v: mz=maxf(mz,p.y); nz=minf(nz,p.y); fz=p.y
  print("F %s dur=%.2f anda=%.2f (min %.2f max %.2f) quadril ini=%.2f min=%.2f fim=%.2f | %s"%[nome,a.length,fz,nz,mz,hy[0],hy.min(),hy[-1]," ; ".join(top.map(func(x): return x[2]))])
 quit()
