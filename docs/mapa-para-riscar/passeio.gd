extends SceneTree
## Passeio fixo pela escola (29/11): as mesmas posições a cada etapa, para comparar antes e depois.
## Só lê a cena. Uso: "$GODOT" --path godot-3d --script "$PWD/<este arquivo>" -- <pasta> [noite]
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
  # Dia de verdade (30/11): céu claro e sem o brilho do luar nas superfícies de fora.
  if s.has_method("ceu_dia"): s.ceu_dia(true)
  game.film_enabled=false; game._resize_low()
  var env: Environment=s.find_children("*","WorldEnvironment",true,false)[0].environment
  env.fog_enabled=false; env.ambient_light_energy=1.15; env.ambient_light_color=Color(.86,.87,.9)
  for l in s.find_children("*","DirectionalLight3D",true,false): l.light_energy=.9
 for g in s.find_children("*","GeometryInstance3D",true,false): g.visibility_range_end=0.0
 var cam: Camera3D=game.low_camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE; cam.fov=72; cam.far=200
 var L: float=s.LEVEL
 # [nome, de (coluna, altura, linha), para (coluna, altura, linha)] em células da grade.
 var vistas:=[
  ["01-corredor-da-escada",Vector3(8,1.6,12.5),Vector3(20,1.2,12.5)],
  ["02-entrada-da-escada",Vector3(19,1.6,12.8),Vector3(14.5,1.0,15)],
  ["03-escada-primeiro-lance",Vector3(14.6,1.7,14.6),Vector3(15,1.2,19)],
  ["04-patamar-segundo-lance",Vector3(16.9,L*.5+1.6,19.3),Vector3(17,L+1.2,14)],
  ["05-chegada-3-informatica",Vector3(17,L+1.6,15.6),Vector3(18.5,L+1.4,10)],
  ["06-corredor-de-cima",Vector3(8,L+1.6,12.5),Vector3(20,L+1.0,12.5)],
  ["07-patio-de-quimica",Vector3(40,1.6,10),Vector3(22,1.2,6)],
  ["08-corredor-aberto",Vector3(41,1.6,15),Vector3(41,1.2,40)],
  ["09-porta-2-contabilidade",Vector3(40,1.6,25),Vector3(37,1.0,21.5)],
  ["10-patio-aberto-oeste",Vector3(72,1.6,30),Vector3(55,1.2,20)],
  ["11-patio-aberto-norte",Vector3(60,1.6,30),Vector3(65,1.2,15)],
  ["12-corredor-da-coordenacao",Vector3(54,1.6,34),Vector3(54,1.2,43)],
  ["13-corredor-1-contabilidade",Vector3(55,1.6,42),Vector3(69,1.2,42)],
  ["14-rampa-e-banheiros",Vector3(42,1.6,42),Vector3(32,1.0,44)],
  ["15-corredor-da-rampa",Vector3(41,1.6,43),Vector3(41,1.0,54)],
  ["16-quadra",Vector3(25,1.6,40),Vector3(8,1.5,30)],
  ["17-refeitorio-visto-do-patio",Vector3(70,1.6,25),Vector3(85,1.4,25)],
  ["18-passagem-do-portao",Vector3(78.5,1.6,38),Vector3(78.5,1.2,61)],
  ["19-fachada-vista-de-fora",Vector3(78.5,1.6,72),Vector3(78.5,2.0,61)],
  ["20-entrada-mato-e-areia",Vector3(78.5,1.6,66),Vector3(90,1.0,72)],
  ["21-porta-da-cozinha",Vector3(80,1.6,33),Vector3(89,1.2,36)],
  ["22-dentro-2-contabilidade",Vector3(33,1.6,22.5),Vector3(33,1.2,15)],
  ["23-dentro-1-contabilidade",Vector3(65,1.6,48.5),Vector3(65,1.4,45)],
  ["24-dentro-coordenacao",Vector3(63,1.6,37),Vector3(73,1.2,44)],
  ["25-secretaria",Vector3(88,1.6,59),Vector3(88,1.2,54)],
  ["26-sala-dos-professores",Vector3(64,1.6,59),Vector3(64,1.2,53)],
  # Round do céu (30/11): olhando para cima, na direção da lua (sudoeste, ~38° de altura).
  ["27-ceu-patio",Vector3(62,1.6,26),Vector3(57.5,7.8,32.5)],
  ["28-ceu-quadra",Vector3(20,1.6,34),Vector3(15.5,7.8,40.5)],
  ["29-ceu-entrada",Vector3(84,1.6,70),Vector3(79.5,7.8,76.5)],
  # Round de texturas (30/11): forro de PVC.
  ["30-dentro-3-informatica",Vector3(15.5,L+1.6,10),Vector3(11,L+2.4,6)],
 ]
 # "ceu": só as vistas a céu aberto e duas por dentro (para ver se a lua vaza).
 if "ceu" in OS.get_cmdline_user_args():
  vistas=vistas.filter(func(v): return v[0].substr(0,2) in ["07","08","10","11","16","19","20","22","23","24","27","28","29"])
 # Diagnóstico: "so:10,27" captura só essas; "semsombra" desliga a sombra da lua.
 for a in OS.get_cmdline_user_args():
  if a.begins_with("so:"):
   var quais: PackedStringArray=a.substr(3).split(",")
   vistas=vistas.filter(func(v): return v[0].substr(0,2) in quais)
 if "lua_toda" in OS.get_cmdline_user_args():
  for l in s.find_children("*","DirectionalLight3D",true,false): l.light_cull_mask=0xFFFFF; print("LUA ",l.light_energy," ",l.visible)
 if "comsombra" in OS.get_cmdline_user_args():
  for l in s.find_children("*","DirectionalLight3D",true,false): l.shadow_enabled=true
 if "lua8" in OS.get_cmdline_user_args():
  for l in s.find_children("*","DirectionalLight3D",true,false): l.light_energy=8.0
 if "semlampadas" in OS.get_cmdline_user_args():
  for l in game.find_children("*","Light3D",true,false): if not l is DirectionalLight3D: l.visible=false
 if "cubo" in OS.get_cmdline_user_args():
  var cubo:=MeshInstance3D.new(); var bm:=BoxMesh.new(); bm.size=Vector3(2,2,2); cubo.mesh=bm
  var mt:=StandardMaterial3D.new(); mt.albedo_color=Color.WHITE; cubo.material_override=mt
  s.add_child(cubo); cubo.global_position=s.cel(64,26,1.0)
  for l in s.find_children("*","DirectionalLight3D",true,false): print("LUA ",l.light_energy," mask ",l.light_cull_mask," sombra ",l.shadow_enabled," pos ",l.global_transform.basis.z)
 if "luadecostas" in OS.get_cmdline_user_args():
  for l in s.find_children("*","DirectionalLight3D",true,false): l.rotation_degrees=Vector3(-38,145,0)
 for a2 in OS.get_cmdline_user_args():
  if a2.begins_with("luay:"):
   for l in s.find_children("*","DirectionalLight3D",true,false): l.rotation_degrees=Vector3(-38,float(a2.substr(5)),0)
 if "semsombra" in OS.get_cmdline_user_args():
  for l in s.find_children("*","DirectionalLight3D",true,false): l.shadow_enabled=false
 for v in vistas:
  cam.global_position=s.cel(v[1].x,v[1].z,v[1].y); cam.look_at(s.cel(v[2].x,v[2].z,v[2].y),Vector3.UP)
  for i in 20: await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(out+"/"+("noite-" if noite else "clara-")+v[0]+".jpg",.88)
  print("VISTA ",v[0])
 quit()
