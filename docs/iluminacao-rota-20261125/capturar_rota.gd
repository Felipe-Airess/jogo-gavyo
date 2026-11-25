extends SceneTree
## Capturas da rota do capítulo 1 (fundos da cantina -> corredor longo -> 3 Informática
## (bolsa) -> 3 Enfermagem (lousa) -> pátio do ritual -> passagem V -> portão), com desenhos,
## primitivas e FPS por ângulo. Só lê a cena; não altera o jogo (a lanterna é ligada só
## durante a captura 11 e restaurada em seguida).
## Os mesmos 16 ângulos servem para o "depois": rodar de novo com outro prefixo.
## Roda COM janela (sem --headless): vale a GPU do Mac. Uso, da raiz do repositório:
##   "$GODOT" --path godot-3d --script "$PWD/docs/iluminacao-rota-20261125/capturar_rota.gd" -- <pasta> <noite|clara> <antes|depois>
## noite: iluminação e filtro como no jogo. clara: sem filtro, sem névoa, luz ambiente alta.
## Saída: <pasta>/<antes|depois>-<noite|clara>-NN-nome.jpg e <pasta>/../desempenho-<antes|depois>-<modo>.tsv
var out:=""
var modo:="noite"
var fase:="antes"
var info:=PackedStringArray()

func _initialize() -> void:
 # Janela em primeiro plano e sempre por cima: oculta, o macOS estrangula os quadros e a captura trava.
 if DisplayServer.get_name()!="headless":
  DisplayServer.window_set_position(Vector2i(40,60))
  # Sem vsync nem teto de FPS: com 60 Hz fixos, 200 -> 70 FPS apareceria como 60 -> 60.
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
  Engine.max_fps=0
  DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP,true)
  DisplayServer.window_move_to_foreground()
 call_deferred("run")

## Deixa o ângulo assentar, fotografa e mede. FPS = quadros contados em 1 s reais depois de
## ~1,5 s no ângulo (o quadro do salto de câmera e a carga de visibilidade ficam de fora).
func shot(game,nome: String) -> void:
 # Perder o foco da janela abre o celular em "Opções" e pausa; aqui isso estraga o quadro.
 if game.celular.aberto: game.celular.fechar()
 var t0:=Time.get_ticks_msec()
 for i in 12: await process_frame
 while Time.get_ticks_msec()-t0<1500: await process_frame
 var quadros:=0
 t0=Time.get_ticks_msec()
 while Time.get_ticks_msec()-t0<1000:
  await process_frame
  if game.celular.aberto: game.celular.fechar()
  quadros+=1
 var ms:=Time.get_ticks_msec()-t0
 await RenderingServer.frame_post_draw
 if game.celular.aberto: game.celular.fechar(); await process_frame; await process_frame
 var arq:=out+"/"+fase+"-"+modo+"-"+nome+".jpg"
 root.get_texture().get_image().save_jpg(arq,.85)
 var dc:=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 var pr:=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 var fps:=float(quadros)*1000.0/float(ms)
 info.append("%s\tdesenhos=%d\tprimitivas=%d\tfps=%.1f\tms_quadro=%.2f"%[nome,dc,pr,fps,float(ms)/float(quadros)])
 print("CAPTURA ",arq," desenhos=",dc," primitivas=",pr," fps=",fps," ms_quadro=",float(ms)/float(quadros))

## Câmera livre; andar 0 = térreo, 1 = andar de cima. Miguel escondido.
func olho(game,nome: String,andar: int,de: Vector2,para: Vector2,altura:=1.6,alvo_y:=1.3) -> void:
 var s=game.school
 var y0: float=float(andar)*s.LEVEL
 game.player.visible=false
 game.set_process(false)
 var cam: Camera3D=game.low_camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 cam.fov=70
 cam.global_position=s.cel(de.x,de.y,y0+altura)
 cam.look_at(s.cel(para.x,para.y,y0+alvo_y),Vector3.UP)
 await shot(game,nome)
 game.set_process(true)
 game.player.visible=true

## Igual a olho(), com o celular aceso como no jogo (L): a lanterna sai da câmera.
## Atenção: no Compatibility as paredes/lousa (malhas mescladas, 8 luzes por objeto) não
## recebem a lanterna nem no jogo; ela só aparece nas carteiras, no chão e nos objetos soltos.
## Por isso o quadro 10/11 inclui as carteiras na parte de baixo.
func olho_lanterna(game,nome: String,andar: int,de: Vector2,para: Vector2,altura:=1.6,alvo_y:=1.3) -> void:
 var s=game.school
 var y0: float=float(andar)*s.LEVEL
 var antes_pos: Vector3=game.player.position
 game.player.visible=false
 game.set_process(false)
 var cam: Camera3D=game.low_camera
 cam.projection=Camera3D.PROJECTION_PERSPECTIVE
 cam.fov=70
 cam.global_position=s.cel(de.x,de.y,y0+altura)
 cam.look_at(s.cel(para.x,para.y,y0+alvo_y),Vector3.UP)
 game.bag_found=true; game.phone_light=true
 # Miguel (escondido) fica a <5 m da lousa para a senha aparecer, como no jogo.
 var perto:=de.lerp(para,.4)
 game.player.position=s.cel(perto.x,perto.y,y0)
 game.flashlight.light_energy=game.flashlight.get_meta("energia",game.flashlight.light_energy)
 game.flashlight.visible=true
 # Sai do celular na mão (um pouco abaixo e à direita do olho), como na terceira pessoa do jogo.
 game.flashlight.global_position=cam.global_transform*Vector3(.25,-.55,-.25)
 game.flashlight.look_at(s.cel(para.x,para.y,y0+alvo_y-.3))
 game.fluxo.atualizar_lousa()
 await shot(game,nome)
 game.bag_found=false; game.phone_light=false
 game.flashlight.visible=false
 game.player.position=antes_pos
 game.fluxo.atualizar_lousa()
 game.set_process(true)
 game.player.visible=true

func run() -> void:
 var args=OS.get_cmdline_user_args()
 out=args[0]; modo=args[1] if args.size()>1 else "noite"; fase=args[2] if args.size()>2 else "antes"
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
 # Aquecimento: o primeiro segundo carrega shaders e distorceria o FPS do 1º ângulo.
 var t0:=Time.get_ticks_msec()
 while Time.get_ticks_msec()-t0<4000: await process_frame
 # Cantina (térreo -> corredor de cima).
 # Coordenadas em células do mapa (x = coluna, z = linha), no centro da célula: porta de
 # duas células fica em n+.5.
 await olho(game,"01-porta-fundos-cantina",0,Vector2(87.5,38.8),Vector2(87.5,44.5))
 await olho(game,"02-fundos-parede-escalada",0,Vector2(90.0,41.3),Vector2(90.0,45.5),1.6,2.0)
 await olho(game,"03-corredor-cantina-em-cima",1,Vector2(88.0,16.0),Vector2(88.0,38.0))
 # Corredor longo do andar de cima, para oeste.
 await olho(game,"04-corredor-longo-x88-oeste",1,Vector2(88.0,12.7),Vector2(55.0,12.7))
 await olho(game,"05-corredor-longo-x55-oeste",1,Vector2(55.0,12.7),Vector2(25.0,12.7))
 await olho(game,"06-corredor-longo-x25-oeste",1,Vector2(25.0,12.7),Vector2(6.0,12.7))
 # 3 Informática (bolsa) e 3 Enfermagem (lousa).
 await olho(game,"07-corredor-oeste-porta-informatica",1,Vector2(20.0,12.9),Vector2(16.5,11.0))
 await olho(game,"08-informatica-porta-bolsa",1,Vector2(16.5,10.3),Vector2(15.0,7.0),1.6,1.0)
 await olho(game,"09-informatica-fundo-porta",1,Vector2(16.5,5.3),Vector2(16.5,11.0))
 await olho(game,"10-enfermagem-lousa-sem-lanterna",1,Vector2(7.5,9.6),Vector2(7.0,4.7),1.6,1.0)
 await olho_lanterna(game,"11-enfermagem-lousa-com-lanterna",1,Vector2(7.5,9.6),Vector2(7.0,4.7),1.6,1.0)
 # Pátio de química e ritual.
 await olho(game,"12-pe-da-escada-patio",0,Vector2(29.5,9.5),Vector2(36.5,6.5))
 await olho(game,"13-patio-ritual-cultistas",0,Vector2(30.5,3.6),Vector2(36.5,6.5),1.6,1.2)
 await olho(game,"14-patio-agachado-atras-do-bloco",0,Vector2(38.4,16.3),Vector2(37.5,8.0),.9,.9)
 # Passagem V e portão.
 await olho(game,"15-passagem-v-para-portao",0,Vector2(78.5,55.0),Vector2(78.5,79.0))
 await olho(game,"16-portao-olhando-de-volta",0,Vector2(78.5,78.2),Vector2(78.5,50.0))
 var f:=FileAccess.open(out.path_join("../desempenho-%s-%s.tsv"%[fase,modo]),FileAccess.WRITE)
 f.store_string("\n".join(info)+"\n")
 f.close()
 quit()
