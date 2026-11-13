extends SceneTree
## Corrida do Miguel: clipe aprovado (Sprint) e variação (SprintB) lado a lado,
## no Godot, de lado e de frente. Só lê; não escreve pose de osso.
## Uso: xvfb-run -a "$GODOT" --path godot-3d --script "$PWD/docs/animacao-corrida-20261113/capturar_corrida.gd" -- <pasta>
const DEF=preload("res://capitulo1/modelos_definitivos.gd")
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var out: String=OS.get_cmdline_user_args()[0]; DirAccess.make_dir_recursive_absolute(out)
 var lib: AnimationLibrary=load("res://capitulo1/animacoes/biblioteca.res")
 # Garante o laço no clipe novo, como no original.
 var novo: Animation=lib.get_animation("SprintB")
 if novo.loop_mode!=Animation.LOOP_LINEAR:
  novo.loop_mode=Animation.LOOP_LINEAR; print("LACO salvo erro=",ResourceSaver.save(lib,"res://capitulo1/animacoes/biblioteca.res"))
 var we:=WorldEnvironment.new(); var e:=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.23,.25,.28)
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color.WHITE; e.ambient_light_energy=.7; we.environment=e; root.add_child(we)
 var sol:=DirectionalLight3D.new(); sol.rotation_degrees=Vector3(-40,-30,0); root.add_child(sol)
 var cam:=Camera3D.new(); root.add_child(cam); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=2.6
 var aps: Array=[]; var bonecos: Array=[]; var rotulos: Array=[]
 for i in 2:
  var m: Node3D=DEF.instantiate("miguel"); root.add_child(m); m.position=Vector3(-1.1+2.2*i,0,0)
  var ap:=AnimationPlayer.new(); m.add_child(ap); ap.root_node=ap.get_path_to(m)
  var l:=AnimationLibrary.new(); l.add_animation("x",lib.get_animation(["Sprint","SprintB"][i])); ap.add_animation_library("",l)
  ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; ap.play("x"); aps.append(ap)
  var r:=Label3D.new(); r.text=["Sprint (aprovado)","SprintB (variacao)"][i]; r.position=m.position+Vector3(0,2.05,0); r.billboard=BaseMaterial3D.BILLBOARD_ENABLED; r.pixel_size=.004; root.add_child(r)
  bonecos.append(m); rotulos.append(r)
 for vista in [["lado",Vector3(8,1.05,0)],["frente",Vector3(0,1.05,8)]]:
  cam.position=vista[1]; cam.look_at(Vector3(0,1.05,0))
  for i in 2:
   # De lado, os dois ficam um ao lado do outro na tela (afastados em Z).
   bonecos[i].position=Vector3(0,0,1.1-2.2*i) if vista[0]=="lado" else Vector3(-1.1+2.2*i,0,0)
   rotulos[i].position=bonecos[i].position+Vector3(0,2.05,0)
  for k in 8:
   for ap in aps: ap.seek(k*.6667/8.0,true)
   for i in 3: await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("%s/%s_%d.png"%[out,vista[0],k])
 quit()
