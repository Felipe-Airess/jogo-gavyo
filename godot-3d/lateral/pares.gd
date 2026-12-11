extends SceneTree
## Posição e giro do quadril, na origem do arquivo, no começo, meio e fim de cada clipe: mostra se dois
## clipes formam um par (quem agarra e quem sofre) e onde cada um começa em relação ao outro.
## Uso: Godot --headless --path godot-3d --script res://lateral/pares.gd -- arquivo...   (sem .fbx, dentro de lateral/anim)
func _initialize() -> void: call_deferred("run")
func run() -> void:
 for nome in OS.get_cmdline_user_args():
  var caminho:="res://lateral/anim/"+nome+".fbx"
  if not ResourceLoader.exists(caminho): print("P ",nome," NÃO ACHADO"); continue
  var cena: Node3D=load(caminho).instantiate(); root.add_child(cena)
  var ap: AnimationPlayer=cena.find_children("*","AnimationPlayer",true,false)[0]
  var sk: Skeleton3D=cena.find_children("*","Skeleton3D",true,false)[0]
  var dur: float=ap.get_animation("mixamo_com").length
  var h:=-1; var le:=-1; var ld:=-1
  for i in sk.get_bone_count():
   var n:=sk.get_bone_name(i)
   if n.ends_with("Hips"): h=i
   elif n.ends_with("LeftUpLeg"): le=i
   elif n.ends_with("RightUpLeg"): ld=i
  ap.play("mixamo_com"); var txt:=""
  for f in [0.0,.25,.5,.75,1.0]:
   ap.seek(minf(dur*f,dur-.001),true)
   var base: Transform3D=cena.global_transform*sk.global_transform
   var p: Vector3=(base*sk.get_bone_global_pose(h)).origin
   var d: Vector3=(base*sk.get_bone_global_pose(le)).origin-(base*sk.get_bone_global_pose(ld)).origin
   txt+="  t=%.1f: x=%.2f y=%.2f z=%.2f giro=%.0f°"%[dur*f,p.x,p.y,p.z,rad_to_deg(atan2(-d.z,d.x))]
  print("P %s dur=%.2f%s"%[nome,dur,txt])
  cena.free()
 quit()
