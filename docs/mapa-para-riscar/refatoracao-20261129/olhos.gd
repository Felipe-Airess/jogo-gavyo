extends SceneTree
## Vistas na altura do olho da área refeita em 29/11 (escada em U, pátio de química, corredor).
## Só lê a cena. Uso: "$GODOT" --path godot-3d --script "$PWD/<este arquivo>" -- <pasta>
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var out: String=OS.get_cmdline_user_args()[0]
 var noite: bool="noite" in OS.get_cmdline_user_args()
 var game=load("res://capitulo1/main.tscn").instantiate(); root.add_child(game)
 game.qa_mode=true
 game.begin(); game.end_intro(); game.set_physics_process(false)
 for i in 6: await process_frame
 game.set_process(false); game.player.visible=false
 if "visible" in game.hud: game.hud.visible=false
 var s=game.school
 if not noite:
  game.film_enabled=false; game._resize_low()
  var env: Environment=s.find_children("*","WorldEnvironment",true,false)[0].environment
  env.fog_enabled=false; env.ambient_light_energy=1.15; env.ambient_light_color=Color(.86,.87,.9)
  for l in s.find_children("*","DirectionalLight3D",true,false): l.light_energy=.9
 if game.fluxo!=null: game.fluxo.restore_state({"grade":true})
 var cam: Camera3D=game.low_camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE; cam.fov=72; cam.far=200
 var L: float=s.LEVEL
 var vistas:=[
  ["01-patio-olhando-o-vao-e-2-informatica",Vector3(30,1.6,9),Vector3(20,1.4,9)],
  ["02-corredor-olhando-a-entrada-da-escada",Vector3(19.5,1.6,12.5),Vector3(14,1.0,15)],
  ["03-dentro-lance-A-olhando-o-patamar",Vector3(14.6,1.7,14.6),Vector3(15,1.2,19)],
  ["04-patamar-olhando-o-lance-C-subir",Vector3(16.9,L*.5+1.6,19.3),Vector3(17,L+1.2,14)],
  ["05-chegada-em-cima-de-frente-3-informatica",Vector3(17,L+1.6,15.6),Vector3(17,L+1.4,10)],
  ["06-corredor-de-cima-olhando-a-escada",Vector3(8,L+1.6,12.5),Vector3(17,L+1.0,15)],
 ]
 for v in vistas:
  cam.global_position=s.cel(v[1].x,v[1].z,v[1].y); cam.look_at(s.cel(v[2].x,v[2].z,v[2].y),Vector3.UP)
  for i in 20: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(out+"/"+("noite-" if noite else "clara-")+v[0]+".jpg",.88)
  print("VISTA ",v[0])
 quit()
