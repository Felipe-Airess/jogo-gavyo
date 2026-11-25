extends Node3D

var camera := Camera3D.new()
var player: AnimationPlayer

var piso := ShaderMaterial.new()
var esqueletos: Array[Skeleton3D] = []
var ossos := PackedInt32Array()
var apoios := PackedVector3Array()

func _ready():
 player = find_children("*","AnimationPlayer",true,false)[0]
 print(player.get_animation_list())
 var world := WorldEnvironment.new()
 world.environment = Environment.new()
 world.environment.background_mode = Environment.BG_COLOR
 world.environment.background_color = Color("242a2b")
 world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 world.environment.ambient_light_color = Color("c1c9cf")
 world.environment.ambient_light_energy = 0.62
 add_child(world)
 var floor_mesh := MeshInstance3D.new()
 floor_mesh.mesh = PlaneMesh.new()
 floor_mesh.mesh.size = Vector2(200,200)
 piso.shader = preload("res://encontro/Piso.gdshader")
 floor_mesh.material_override = piso
 for rig in find_children("*", "Skeleton3D", true, false):
  esqueletos.append(rig)
  for parte in ["LeftFoot", "RightFoot", "Hips", "Head"]:
   for id in rig.get_bone_count():
    if rig.get_bone_name(id).ends_with(parte):
     ossos.append(id)
     break
 apoios.resize(ossos.size())
 add_child(floor_mesh)
 for spec in [[Vector3(2,4,2),Color("ffcfac"),1.35],[Vector3(-1,2,-2),Color("b8d9de"),1.9]]:
  var light := DirectionalLight3D.new()
  add_child(light)
  light.position = spec[0]
  light.look_at(Vector3.ZERO)
  light.light_color = spec[1]
  light.light_energy = spec[2]
  light.shadow_enabled = true
  light.directional_shadow_max_distance = 12.0
  light.shadow_bias = 0.025
  light.shadow_normal_bias = 0.5
 add_child(camera)
 player.play("ENCONTRO")
 compose(0)

func compose(t: float):
 var travel := lerpf(-3.55,0.24,clampf(t / 2.0,0.0,1.0))
 var target := Vector3(0.32,1.16,travel)
 var pos := target + Vector3(5.05,0.58,1.5)
 camera.fov = 40
 if t >= 2.08 and t < 4.52:
  target = Vector3(0.40,1.24,0.78)
  pos = target + Vector3(2.10,0.58,3.45)
  camera.fov = 40
 elif t >= 4.52:
  pos = Vector3(4.8,1.75,3.65)
  target = Vector3(0,1.10,1.57)
  camera.fov = 40
  var impact := t - 5.95
  if impact >= 0 and impact < 0.24:
   target.y += 0.065 * sin(impact * 85.0) * exp(-impact * 16.0)
 camera.position = pos
 camera.look_at(target)

func _process(_delta):
 for i in ossos.size():
  var rig := esqueletos[floori(i / 4.0)]
  apoios[i] = rig.to_global(rig.get_bone_global_pose(ossos[i]).origin)
 piso.set_shader_parameter("apoios", apoios)
 if player.is_playing(): compose(player.current_animation_position)

func _unhandled_key_input(event):
 if event.pressed and event.keycode == KEY_SPACE:
  player.stop()
  player.play("ENCONTRO")
