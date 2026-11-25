extends Node3D

const CLIPS = ["IDLE", "WALK", "RUN", "INVESTIGATE", "SCREAM", "LUNGE"]
var player: AnimationPlayer
var camera := Camera3D.new()
var title := Label.new()
var shot := 0
var frames := 0
var current := 0
var film := "--filme" in OS.get_cmdline_user_args()
var photos := "--fotos" in OS.get_cmdline_user_args()

func _ready():
 player = find_children("*", "AnimationPlayer", true, false)[0]
 print("Skeleton3D ossos ", find_children("*", "Skeleton3D", true, false)[0].get_bone_count())
 for key in CLIPS:
  var clip := player.get_animation(key)
  print(key, " ", clip.length, " s, ", clip.get_track_count(), " trilhas")
  clip.loop_mode = Animation.LOOP_LINEAR if key in CLIPS.slice(0,3) else Animation.LOOP_NONE
 var studio := WorldEnvironment.new()
 studio.environment = Environment.new()
 studio.environment.background_mode = Environment.BG_COLOR
 studio.environment.background_color = Color("394047")
 studio.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 studio.environment.ambient_light_color = Color("d6d8dd")
 studio.environment.ambient_light_energy = 0.72
 add_child(studio)
 add_child(camera)
 view(0)
 for spec in [[Vector3(-2,3,3),Color("ffddbc"),1.5],[Vector3(2,2,-2),Color("a6ccd2"),2.4],[Vector3(1,1,2),Color("dfb1ac"),0.6]]:
  var light := DirectionalLight3D.new()
  add_child(light)
  light.position = spec[0]
  light.look_at(Vector3.ZERO)
  light.light_color = spec[1]
  light.light_energy = spec[2]
 add_child(title)
 title.position = Vector2(28,26)
 title.add_theme_font_size_override("font_size",20)
 play_clip(0)
 if photos: take_photos.call_deferred()

func view(index):
 shot = index
 var target := Vector3(0,1.06,0)
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 2.55
 if index == 3:
  target = Vector3(0,1.88,0.08)
  camera.size = 0.8
 camera.position = target + [Vector3(0,0.08,4),Vector3(4,0.06,0),Vector3(0,0.1,-4),Vector3(1,0.55,3)][index]
 camera.look_at(target)

func take_photos():
 title.hide()
 for i in 4:
  view(i)
  await RenderingServer.frame_post_draw
  var path = ProjectSettings.globalize_path("res://../pranchas/") + ["Frente","Lado","Costas","Rosto"][i] + ".png"
  print(path, " ",get_viewport().get_texture().get_image().save_png(path))
 get_tree().quit()

func play_clip(i):
 current = i
 player.play(CLIPS[i])
 title.text = "G A V Y O     /     O SACRISTÃO\n" + CLIPS[i] + ("\n1–6   animação     V   vista" if not film else "")

func _unhandled_key_input(e):
 if e.pressed and not e.echo:
  if e.keycode >= KEY_1 and e.keycode <= KEY_6: play_clip(e.keycode - KEY_1)
  if e.keycode == KEY_V: view((shot+1)%4)

func _process(_delta):
 if film:
  frames += 1
  if frames >= roundi(player.get_animation(CLIPS[current]).length*24):
   frames = 0
   if current == 5: get_tree().quit()
   else: play_clip(current+1)
