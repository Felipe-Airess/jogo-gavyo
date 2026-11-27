extends SceneTree
## Renderiza os modelos 3D da turma como sequências de PNG com fundo transparente.
## Uso (da raiz do repositório, com tela virtual):
##   xvfb-run -a godot --path godot-3d --rendering-method gl_compatibility \
##     --script "$PWD/apresentacao-fake-news/renderizar_personagens.gd" -- <pasta_saida> <trabalhos.json>
## trabalhos.json: [{"modelo":"felipe","clipe":"Idle_Talking","nome":"felipe_fala","fps":30,"largura":600,"altura":960,"centro":1.42,"tamanho":1.1}, ...]
## "quadro_unico": t  -> grava só um quadro nesse instante do clipe (retrato).
const DEF=preload("res://capitulo1/modelos_definitivos.gd")
const BIBLIOTECA=preload("res://capitulo1/animacoes/biblioteca.res")
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var a:=OS.get_cmdline_user_args()
 var saida: String=a[0]
 var trabalhos: Array=JSON.parse_string(FileAccess.get_file_as_string(a[1]))
 for t in trabalhos: await renderizar(saida,t)
 quit()
func renderizar(saida: String,t: Dictionary) -> void:
 var larg: int=int(t.get("largura",600)); var alt: int=int(t.get("altura",960))
 var vp:=SubViewport.new(); vp.size=Vector2i(larg,alt); vp.transparent_bg=true; vp.own_world_3d=true
 vp.msaa_3d=Viewport.MSAA_4X; vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS; root.add_child(vp)
 var env:=Environment.new(); env.background_mode=Environment.BG_CLEAR_COLOR
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color=Color(.62,.62,.70); env.ambient_light_energy=.6
 var we:=WorldEnvironment.new(); we.environment=env; vp.add_child(we)
 var chave:=DirectionalLight3D.new(); chave.light_color=Color(1,.92,.80); chave.light_energy=1.15; chave.rotation_degrees=Vector3(-22,28,0); vp.add_child(chave)
 var contra:=DirectionalLight3D.new(); contra.light_color=Color(.55,.72,1.0); contra.light_energy=.85; contra.rotation_degrees=Vector3(-12,160,0); vp.add_child(contra)
 var cam:=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=float(t.get("tamanho",1.1)); cam.near=.1; cam.far=20; vp.add_child(cam)
 var c:=float(t.get("centro",1.42)); cam.position=Vector3(0,c,5); cam.look_at(Vector3(0,c,0))
 var m: Node3D=DEF.instantiate(String(t["modelo"])); vp.add_child(m)
 var ap: AnimationPlayer=m.find_children("*","AnimationPlayer",true,false)[0]
 ap.add_animation_library("novo",BIBLIOTECA)
 var clip: Animation=BIBLIOTECA.get_animation(String(t["clipe"]))
 var fps: float=float(t.get("fps",30))
 var n: int=1 if t.has("quadro_unico") else int(round(clip.length*fps))
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 ap.play("novo/"+String(t["clipe"])); ap.pause()
 var pasta: String=saida+"/"+String(t["nome"]); DirAccess.make_dir_recursive_absolute(pasta)
 for i in n:
  var instante: float=float(t["quadro_unico"]) if t.has("quadro_unico") else float(i)/fps
  ap.seek(instante,true)
  for k in 3: await process_frame
  await RenderingServer.frame_post_draw
  vp.get_texture().get_image().save_png("%s/%04d.png"%[pasta,i])
 print("OK ",t["nome"]," quadros=",n)
 vp.queue_free()
