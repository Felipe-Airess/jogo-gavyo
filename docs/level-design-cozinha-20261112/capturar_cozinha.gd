extends SceneTree
## Capturas da cozinha refeita (level design em cinza, 12/11/2026). Só lê a cena; não altera o jogo.
## Os mesmos ângulos servem para o "depois": rodar de novo com outro prefixo.
## Uso (Linux, da raiz do repositório):
##   xvfb-run -a "$GODOT" --path godot-3d --script "$PWD/docs/diagnostico-cenario-20261111/capturar_trecho1.gd" -- <pasta> <clara|noite>
## clara: sem filtro, sem névoa, luz ambiente alta (lê a arquitetura).
## noite: iluminação e filtro como no jogo.
var out:=""
var modo:="clara"
var info:=PackedStringArray()

func _initialize() -> void: call_deferred("run")

func shot(game,nome: String) -> void:
 for i in 24: await process_frame
 await RenderingServer.frame_post_draw
 var arq:=out+"/"+modo+"-"+nome+".png"
 root.get_texture().get_image().save_png(arq)
 var lv: SubViewport=game.low_view
 var dc:=lv.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 var pr:=lv.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 var ob:=lv.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
 info.append("%s\tdesenhos=%d\tprimitivas=%d\tobjetos=%d"%[nome,dc,pr,ob])
 print("CAPTURA ",arq)

## Câmera livre na altura do olho (1,6 m), Miguel escondido.
func olho(game,nome: String,de: Vector2,para: Vector2,altura:=1.6,alvo_y:=1.3) -> void:
 var s=game.school
 game.player.visible=false
 game.set_process(false)
 var cam: Camera3D=game.low_camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 cam.fov=70
 cam.global_position=s.cel(de.x,de.y,altura)
 cam.look_at(s.cel(para.x,para.y,alvo_y),Vector3.UP)
 await shot(game,nome)
 game.set_process(true)
 game.player.visible=true

## Câmera do jogo (terceira pessoa atrás do Miguel).
func jogo(game,nome: String,em: Vector2,olhando: Vector2,pitch:=-.1) -> void:
 var s=game.school
 var at: Vector3=s.cel(em.x,em.y)
 var alvo: Vector3=s.cel(olhando.x,olhando.y)
 game.player.position=at; game.player.velocity=Vector3.ZERO
 var d:=alvo-at
 game.view.yaw=atan2(-d.x,-d.z); game.view.pitch=pitch
 game.player.face(at+Vector3(d.x,0,d.z))
 await shot(game,nome)

## Vista aérea com tudo acima de 3,2 m cortado (telhados, laje, andar de cima).
var _originais:={}
var _escondidos:=[]
func cortar(game,y: float) -> void:
 var s=game.school
 var candidatos: Array=s.visual_mesclado.get_children()
 for nome_no in ["LuzAssada","CozinhaModelada"]:
  var extra=s.get_node_or_null(nome_no)
  if extra!=null: candidatos.append_array(extra.get_children())
 for mi in candidatos:
  if not mi is MeshInstance3D or mi.mesh==null: continue
  var src: Mesh=mi.mesh
  var novo:=ArrayMesh.new()
  for i in src.get_surface_count():
   var a: Array=src.surface_get_arrays(i)
   var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var idx: PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   if idx.is_empty():
    for k in v.size(): idx.append(k)
   var fica:=PackedInt32Array()
   for t in range(0,idx.size(),3):
    if v[idx[t]].y>y and v[idx[t+1]].y>y and v[idx[t+2]].y>y: continue
    fica.append(idx[t]); fica.append(idx[t+1]); fica.append(idx[t+2])
   if fica.is_empty(): continue
   a[Mesh.ARRAY_INDEX]=fica
   novo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   novo.surface_set_material(novo.get_surface_count()-1,src.surface_get_material(i))
  _originais[mi]=src
  mi.mesh=novo
  # Vista aérea fica além do alcance de visibilidade das malhas do trecho.
  mi.set_meta("alcance",mi.visibility_range_end); mi.visibility_range_end=0.0
 for g in s.find_children("*","GeometryInstance3D",true,false):
  if g.get_parent()==s.visual_mesclado or not g.visible: continue
  if g.global_position.y>y: g.visible=false; _escondidos.append(g)

func restaurar() -> void:
 for mi in _originais:
  mi.mesh=_originais[mi]
  if mi.has_meta("alcance"): mi.visibility_range_end=mi.get_meta("alcance")
 _originais.clear()
 for g in _escondidos: g.visible=true
 _escondidos.clear()

func aerea(game,nome: String,centro: Vector2,de: Vector3,dist: float,orto:=0.0) -> void:
 var s=game.school
 cortar(game,3.2)
 game.player.visible=false
 game.set_process(false)
 var cam: Camera3D=game.low_camera
 var c: Vector3=s.cel(centro.x,centro.y)
 cam.global_position=c+de.normalized()*dist
 cam.look_at(c,Vector3.FORWARD if absf(de.normalized().y)>.99 else Vector3.UP)
 cam.far=300
 if orto>0: cam.projection=Camera3D.PROJECTION_ORTHOGONAL; cam.size=orto
 else: cam.projection=Camera3D.PROJECTION_PERSPECTIVE; cam.fov=55
 await shot(game,nome)
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 restaurar()
 game.set_process(true)
 game.player.visible=true

func run() -> void:
 var args=OS.get_cmdline_user_args()
 out=args[0]; modo=args[1] if args.size()>1 else "clara"
 DirAccess.make_dir_recursive_absolute(out)
 var game=load("res://capitulo1/main.tscn").instantiate()
 root.add_child(game)
 game.begin(); game.end_intro(); game.set_physics_process(false)
 game.hud.visible=false if "visible" in game.hud else true
 var s=game.school
 if modo=="clara":
  game.film_enabled=false; game._resize_low()
  var env: Environment=s.find_children("*","WorldEnvironment",true,false)[0].environment
  env.fog_enabled=false; env.ambient_light_energy=1.1; env.ambient_light_color=Color(.85,.86,.9)
  for l in s.find_children("*","DirectionalLight3D",true,false): l.light_energy=.9
 # Cozinha refeita (12/11/2026): mesmos ângulos para o "antes" (v2) e o "depois".
 await aerea(game,"00a-aerea-cozinha",Vector2(93,39),Vector3.UP,60,26)
 await aerea(game,"00b-aerea-cozinha-sudoeste",Vector2(94,39),Vector3(-.55,1.0,.8),24)
 await olho(game,"01-passa-prato-para-mesa",Vector2(80,34),Vector2(97,39.5),1.6,1.2)
 await olho(game,"02-porta-para-dentro",Vector2(88.5,34.2),Vector2(97,40),1.6,1.0)
 await olho(game,"03-faixa-da-frente-leste",Vector2(83,37.5),Vector2(97,38.5))
 await olho(game,"04-bloco-entrada-para-ilha",Vector2(95,37),Vector2(100,42),1.6,.9)
 await olho(game,"05-fundo-para-entrada",Vector2(100.3,43.6),Vector2(92,37))
 await olho(game,"06-gancho-chave-fogao",Vector2(102.5,38.5),Vector2(102.5,36),1.6,1.0)
 await olho(game,"07-camara-fria-por-dentro",Vector2(104.3,42.4),Vector2(100,43),1.6,1.0)
 await jogo(game,"08-jogo-ilha",Vector2(98,42),Vector2(97,39))
 var f:=FileAccess.open(out+"/"+modo+"-desempenho-cozinha.tsv",FileAccess.WRITE)
 f.store_string("\n".join(info)+"\n")
 f.store_string("solidos_colisao\t%d\nportas\t%d\nmalhas_visual_mesclado\t%d\nluzes_omni\t%d\n"%[s.solidos,s.doors.size(),s.visual_mesclado.get_child_count(),s.find_children("*","OmniLight3D",true,false).size()])
 f.close()
 quit()
