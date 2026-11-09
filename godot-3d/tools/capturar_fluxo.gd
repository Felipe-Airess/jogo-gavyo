extends SceneTree
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var game=load("res://capitulo1/main.tscn").instantiate();root.add_child(game)
 game.set_process(false);game.set_physics_process(false);game.qa_mode=true
 game.begin();game.skip_intro();game.celular.fechar();game.hud.visible=false
 var out=ProjectSettings.globalize_path("res://../docs/capturas/fluxo-20261109/");DirAccess.make_dir_recursive_absolute(out)
 var cam=game.view.camera;cam.fov=65
 var s=game.school
 for view in [["cantina-acesso",s.cel(98,49,11),s.cel(91,37,4.2)],["corredor-superior",s.cel(88,36,5.1),s.cel(88,15,4.5)],["grade-escada",s.stairs_top+Vector3(-2,1.6,0),game.fluxo.ponto_grade()],["fechaduras",game.objectives.bag_door.position+Vector3(0,1.2,2),game.objectives.bag_door.center()],["senha-lousa",s.cel(7,7.4,4.9),game.fluxo.lousa.position],["ritual-integrado",s.ritual_center+Vector3(4,2.7,4),s.ritual_center+Vector3.UP*.5]]:
  cam.position=view[1];cam.look_at(view[2]);game._sync_low_camera()
  for i in 5:await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(out+view[0]+".png");print("CAPTURA_FLUXO ",view[0])
 game.queue_free();await process_frame;await physics_frame;quit()
