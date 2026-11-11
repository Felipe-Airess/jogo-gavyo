extends SceneTree
## Evidência do renderizador REAL, nos mesmos ângulos antes/depois.
## godot --path godot-3d --script res://tools/revisar_deposito.gd -- --qa-inspect --out=C:/... [--deposito-antes]
var out:=""
var game
var records: Array=[]
func _initialize() -> void:
 DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
 DisplayServer.window_set_position(Vector2i(-12000,-12000))
 call_deferred("run")
func shot(label: String,from: Vector3,target: Vector3,player_visible:=false) -> void:
 game.player.visible=player_visible
 game.set_process(false); game.set_physics_process(false)
 var cam: Camera3D=game.low_camera
 cam.global_position=from; cam.look_at(target,Vector3.UP); cam.fov=74
 var timings: Array=[]
 for i in 90:
  var t:=Time.get_ticks_usec(); await process_frame
  if i>29: timings.append((Time.get_ticks_usec()-t)/1000.0)
 await RenderingServer.frame_post_draw
 game.low_view.get_texture().get_image().save_png(out.path_join(label+".png"))
 timings.sort()
 records.append({"view":label,"draw_calls":game.low_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  "primitives":game.low_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
  "objects":game.low_view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME),
  "frame_ms_median":timings[timings.size()/2],"frame_ms_p95":timings[int(timings.size()*.95)]})
 print("CAPTURA ",label)
func run() -> void:
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--out="): out=arg.trim_prefix("--out=")
 if out=="": push_error("falta --out="); quit(2); return
 DirAccess.make_dir_recursive_absolute(out)
 game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.begin(); game.end_intro(); game.qa_mode=true
 game.set_physics_process(false)
 for i in 5: await process_frame
 game.film_enabled=false; game._resize_low(); game.hud.visible=false
 var env: Environment=game.school.find_children("*","WorldEnvironment",true,false)[0].environment
 var saved: Environment=env.duplicate()
 env.fog_enabled=false; env.ambient_light_energy=1.1; env.ambient_light_color=Color(.85,.86,.90)
 for l in game.school.find_children("*","DirectionalLight3D",true,false): l.light_energy=.9
 await shot("clara-01-geral",Vector3(42.88,2.17,-16.92),Vector3(45.2,1.15,-19.65))
 await shot("clara-02-porta-para-fundo",Vector3(43.5,1.60,-19.5),Vector3(47,1.0,-17))
 await shot("clara-03-fundo-para-porta",Vector3(46.7,1.60,-17.2),Vector3(42.5,1.3,-19))
 game.player.visible=true; game.player.position=game.school.spawn
 game.set_process(true)
 for i in 45: await process_frame
 var xf: Transform3D=game.low_camera.global_transform
 await shot("clara-04-spawn-jogo",xf.origin,xf.origin-xf.basis.z,true)
 # Leitura também na luz de noite original e com o filtro do jogo.
 game.school.find_children("*","WorldEnvironment",true,false)[0].environment=saved
 for l in game.school.find_children("*","DirectionalLight3D",true,false): l.light_energy=0.0
 game.film_enabled=true; game._resize_low()
 await shot("noite-01-geral",Vector3(42.88,2.17,-16.92),Vector3(45.2,1.15,-19.65))
 await shot("noite-02-spawn-jogo",xf.origin,xf.origin-xf.basis.z,true)
 # Foto da tela completa, com Miguel/HUD (viewport principal, sem recomposição).
 game.hud.visible=true; game.player.visible=true; game.set_process(true)
 for i in 12: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out.path_join("noite-03-tela-jogavel.png"))
 var f:=FileAccess.open(out.path_join("render-metricas.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"godot":Engine.get_version_info(),"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name(),"frozen_review_frames":true,"views":records},"  "))
 game.queue_free(); await process_frame; quit()
