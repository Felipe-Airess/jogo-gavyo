extends SceneTree
var out: String
func _initialize():
 AudioServer.set_bus_mute(0,true)
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true);DisplayServer.window_set_position(Vector2i(-12000,-12000))
 call_deferred("run")
func run():
 out=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
 var game=load("res://capitulo1/main.tscn").instantiate();root.add_child(game);game.begin();game.end_intro();game.set_physics_process(false);game.set_process(false)
 game.film_enabled=false;game._resize_low();game.player.visible=false;game.hud.visible=false
 var s=game.school;var cam=game.low_camera;cam.projection=Camera3D.PROJECTION_PERSPECTIVE;cam.fov=70
 for spec in [["salinha",Vector2(96,16),Vector2(99.5,18.5)],["saida",Vector2(96,17),Vector2(84,20)],["mesas",Vector2(85,25),Vector2(88,32)],["parede-leste",Vector2(89,23),Vector2(95,23)]]:
  cam.global_position=s.cel(spec[1].x,spec[1].y,1.6);cam.look_at(s.cel(spec[2].x,spec[2].y,1.3))
  for i in 32:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+"/"+spec[0]+".png")
  print("LIGHT_SHOT ",spec[0])
 game.player.visible=true;game.player.position=s.cel(86,23);game.player.face(s.cel(86,30))
 cam.global_position=game.player.position+Vector3(-2,1.8,3);cam.look_at(game.player.position+Vector3.UP*1.1)
 for i in 32:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out+"/miguel-sondas.png")
 game.player.visible=false
 var samples: Array=[];var at=s.cel(90,23,1.6);var point=Vector3(42.378,1.2,-12.5);var direction=(point-at).normalized()
 for angle in [-12,0,12]:
  cam.global_position=at;cam.look_at(at+direction.rotated(Vector3.UP,deg_to_rad(angle)))
  for i in 32:await process_frame
  await RenderingServer.frame_post_draw
  var img=root.get_texture().get_image();var screen: Vector2=cam.unproject_position(point)
  screen*=Vector2(img.get_width(),img.get_height())/Vector2(game.low_view.size)
  var col:=Color(0,0,0,0);var count:=0
  for dx in range(-1,2):
   for dy in range(-1,2):
    var px=Vector2i(screen)+Vector2i(dx,dy)
    if px.x>=0 and px.y>=0 and px.x<img.get_width() and px.y<img.get_height():col+=img.get_pixelv(px);count+=1
  col/=maxi(1,count)
  samples.append({"giro_graus":angle,"mundo":[point.x,point.y,point.z],"rgb":[col.r,col.g,col.b],"luminancia":col.r*.2126+col.g*.7152+col.b*.0722})
  img.save_png(out+"/giro-%d.png"%angle)
 var f=FileAccess.open(out+"/giro-parede.json",FileAccess.WRITE);f.store_string(JSON.stringify(samples,"  "));f.close()
 print("LIGHT_ROTATION ",JSON.stringify(samples))
 game.queue_free();await process_frame;quit()
