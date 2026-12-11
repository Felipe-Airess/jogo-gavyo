extends Node
## Protótipo da vista de lado (Felipe, 05/12/2026): mundo em pixel art e o Miguel 3D de verdade,
## renderizado ao vivo numa tela pequena e pixelada (efeito "rotoscopia": cenário duro, movimento liso).
## Só prova o visual: corredor provisório, andar/correr. Não toca no jogo 3D.
## Rodar: Godot --path godot-3d res://lateral/prototipo.tscn   (setas/A-D andam, Shift corre)
## Captura automática: ... -- captura <arquivo.png>
const MODELOS=preload("res://capitulo1/modelos_definitivos.gd")
const NOVO=preload("res://capitulo1/animacoes/biblioteca.res")
const TELA:=Vector2i(320,180)        # resolução do mundo em pixels
const MIGUEL_PX:=Vector2i(48,64)     # tela do Miguel (pixels do mundo)
const PX_POR_M:=32.0                 # 1 m = 32 px (Miguel 1,65 m ≈ 53 px)
const CHAO_Y:=150.0
const ANDAR:=1.4; const CORRER:=4.2  # m/s

var mundo: SubViewport; var mundo_2d: Node2D; var cam: Camera2D
var tela_miguel: SubViewport; var sprite: Sprite2D; var modelo: Node3D; var anim: AnimationPlayer
var x:=40.0; var lado:=1; var clipe:=""
var captura:=""; var quadros:=0

func _ready() -> void:
 var args:=OS.get_cmdline_user_args()
 if "captura" in args: captura=args[args.find("captura")+1]
 # Mundo pixelado: tudo 2D desenha em 320×180 e é ampliado sem suavizar.
 mundo=SubViewport.new(); mundo.size=TELA; mundo.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
 add_child(mundo)
 var tela:=TextureRect.new(); tela.texture=mundo.get_texture(); tela.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 tela.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tela.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 tela.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(tela)
 mundo_2d=Node2D.new(); mundo.add_child(mundo_2d)
 _corredor()
 _miguel()
 cam=Camera2D.new(); mundo_2d.add_child(cam); cam.make_current()

## Corredor provisório (cores do round de texturas): chão de granilite, azulejo até 1,5 m, verde, portas.
func _corredor() -> void:
 var largura:=1600.0
 _ret(Rect2(-200,0,largura,CHAO_Y-1.5*PX_POR_M-3.4*PX_POR_M+1.5*PX_POR_M),Color(.05,.07,.1))   # escuro acima
 var topo: float=CHAO_Y-3.4*PX_POR_M
 _ret(Rect2(-200,topo,largura,(3.4-1.5)*PX_POR_M),Color(.06,.40,.32))                          # verde
 var azulejo: float=CHAO_Y-1.5*PX_POR_M
 for i in int(largura/6):                                                                         # azulejo 20 cm ≈ 6 px
  for j in int(1.5*PX_POR_M/6):
   _ret(Rect2(-200+i*6,azulejo+j*6,5,5),Color(.86,.87,.84))
   _ret(Rect2(-200+i*6+5,azulejo+j*6,1,6),Color(.55,.55,.52)); _ret(Rect2(-200+i*6,azulejo+j*6+5,6,1),Color(.55,.55,.52))
 for k in 6:                                                                                      # portas verde-escuras
  _ret(Rect2(120+k*230,CHAO_Y-2.3*PX_POR_M,0.9*PX_POR_M,2.3*PX_POR_M),Color(.13,.29,.20))
  _ret(Rect2(120+k*230+0.9*PX_POR_M-6,CHAO_Y-1.1*PX_POR_M,3,3),Color(.7,.62,.4))
 _ret(Rect2(-200,CHAO_Y,largura,40),Color(.55,.55,.53))                                           # chão
 for i in int(largura/13): _ret(Rect2(-200+i*13,CHAO_Y,1,40),Color(.42,.42,.40))                 # juntas do granilite

func _ret(r: Rect2,c: Color) -> void:
 var p:=ColorRect.new(); p.position=r.position; p.size=r.size; p.color=c; mundo_2d.add_child(p)

## Miguel 3D numa tela pequena, transparente, câmera ortográfica de lado; vira sprite no mundo 2D.
func _miguel() -> void:
 tela_miguel=SubViewport.new(); tela_miguel.size=MIGUEL_PX; tela_miguel.own_world_3d=true
 tela_miguel.transparent_bg=true; tela_miguel.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(tela_miguel)
 var env:=WorldEnvironment.new(); var e:=Environment.new(); e.background_mode=Environment.BG_CLEAR_COLOR
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.75,.78,.85); e.ambient_light_energy=.7
 env.environment=e; tela_miguel.add_child(env)
 var luz:=DirectionalLight3D.new(); luz.rotation_degrees=Vector3(-35,30,0); luz.light_energy=1.1; tela_miguel.add_child(luz)
 modelo=MODELOS.instantiate("miguel"); tela_miguel.add_child(modelo)
 anim=modelo.find_child("AnimationPlayer",true,false)
 anim.add_animation_library("novo",NOVO)
 var c:=Camera3D.new(); c.projection=Camera3D.PROJECTION_ORTHOGONAL
 c.size=MIGUEL_PX.y/PX_POR_M                                       # altura visível em metros
 c.position=Vector3(0,c.size*.5,6); tela_miguel.add_child(c); c.make_current()
 sprite=Sprite2D.new(); sprite.texture=tela_miguel.get_texture(); sprite.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 sprite.offset=Vector2(0,-MIGUEL_PX.y*.5); mundo_2d.add_child(sprite)
 _tocar("guarda")

func _tocar(nome: String) -> void:
 if nome==clipe: return
 clipe=nome
 if anim.has_animation(nome): anim.play(nome,.2)

func _process(dt: float) -> void:
 var dir:=Input.get_axis("ui_left","ui_right")
 if Input.is_physical_key_pressed(KEY_A): dir=-1
 if Input.is_physical_key_pressed(KEY_D): dir=1
 var corre:=Input.is_physical_key_pressed(KEY_SHIFT)
 if captura!="": dir=1; corre=quadros>90
 if dir!=0:
  lado=1 if dir>0 else -1
  x+=dir*(CORRER if corre else ANDAR)*PX_POR_M*dt
  _tocar("novo/Sprint" if corre else "novo/Walk")
 else: _tocar("guarda")
 modelo.rotation.y=PI*.5*lado                                      # perfil para a câmera
 sprite.position=Vector2(round(x),CHAO_Y)                           # posição em pixel inteiro
 cam.position=Vector2(round(x),CHAO_Y-60)
 if captura!="":
  quadros+=1
  if quadros==60 or quadros==150:
   await RenderingServer.frame_post_draw
   mundo.get_texture().get_image().save_png(captura.replace(".png","-%d.png"%quadros))
  if quadros>=150: get_tree().quit()
