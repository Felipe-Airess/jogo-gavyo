extends SceneTree
## Integração da estrutura no jogo real. Fixtures só posicionam Miguel no início
## de cada cenário; as ações, entrada, queda e animações usam código de produção.
## Não escreve poses, não modifica clipes e não é o percurso contínuo.
var passed:=0
var failed:=0
var game
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
 if ok: passed+=1;print("PASS ",label)
 else: failed+=1;print("FAIL ",label)
func fixture(at: Vector3,target: Vector3) -> void:
 game.fluxo.cancelar();game.phase="investigate";game.player.state="idle"
 game.player.position=at;game.player.velocity=Vector3.ZERO;game.player.hidden=false
 game.player.collision_mask=1;game.player.collision_layer=2
 game._crouch(false);game.player.face(target,1)
 var d=target-(at+Vector3.UP*.9)
 game.view.yaw=atan2(-d.x,-d.z);game.view.pitch=asin(d.normalized().y)
 await physics_frame
func key(code: int) -> void:
 var event=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=true
 Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
 var released=event.duplicate();released.pressed=false;Input.parse_input_event(released);Input.flush_buffered_events();await process_frame
func tap(button: Button) -> void:
 var event=InputEventScreenTouch.new();event.index=0;event.position=root.get_screen_transform()*button.get_global_rect().get_center();event.pressed=true
 Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
 var released=event.duplicate();released.pressed=false;Input.parse_input_event(released);Input.flush_buffered_events();await process_frame
func touch_value(value: String) -> void:
 for button in game.fluxo.botoes:
  if button.text==value:
   await tap(button);print("FLUXO_TOQUE botao=%s rect=%s entrada=%s modal=%s"%[value,button.get_global_rect(),game.fluxo.entrada,game.fluxo.modal]);return
 check(false,"botão de toque existe: "+value)
func grade_hit() -> bool:
 var f=game.fluxo
 # Atravessa a grade pelo meio, de um lado para o outro (eixo local x = espessura).
 var a: Vector3=f.grade_pivo.to_global(Vector3(-.7,1.0,f.grade_largura*.5))
 var b: Vector3=f.grade_pivo.to_global(Vector3(.7,1.0,f.grade_largura*.5))
 var hit=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
 return not hit.is_empty() and hit.collider==f.grade_corpo
func run() -> void:
 game=load("res://capitulo1/main.tscn").instantiate();root.add_child(game)
 game.set_process(false);game.set_physics_process(false);game.qa_mode=true
 for i in 3:await physics_frame
 game.begin();game.skip_intro();game.celular.fechar()
 var f=game.fluxo;var p=game.player
 check(f!=null and f.game==game,"fluxo está integrado ao jogo real")
 check(not f.grade_aberta and f.grade_corpo.collision_layer==1 and grade_hit(),"grade fechada bloqueia fisicamente a escada")
 var motion=KinematicCollision3D.new()
 var origin=p.global_transform;origin.origin=f.grade_pivo.to_global(Vector3(-.85,.3,f.grade_largura*.5))
 check(p.test_move(origin,f.grade_pivo.global_basis*Vector3(1.7,0,0),motion) and motion.get_collider()==f.grade_corpo,"cápsula real de Miguel não atravessa a grade")
 check(f.trancas.size()==3 and f.trancas.all(func(n):return n.visible and n.get_parent()==game.objectives.bag_door.body),"porta da bolsa mostra três fechaduras presas à folha")
 check(f.fundos.locked and not f.fundos_abertos,"fundos da cantina começam trancados")
 await fixture(f.fundos.position+f.fundos.normal*.9,f.fundos.center())
 game.interact()
 check(f.fundos.locked and not f.fundos.opened and not f.fundos_abertos,"sem chave da cozinha interagir não abre os fundos")
 game.objectives.pegar_na_cena("chave")
 game.interact()
 check(not f.fundos.locked and f.fundos_abertos and f.fundos.opened,"chave da cozinha libera os fundos por interação real")
 var layout: Dictionary=f.save_state()
 # Leitura da senha usa a interação de teclado, alcance e olhar reais.
 await fixture(f.lousa.position+Vector3(0,-1.65,.95),f.lousa.position)
 await key(KEY_SPACE)
 # Level design 10/11: meio apagada; o resto aparece com a lanterna do celular.
 check(not f.senha_lida and not f.lousa.find_children("*","Label3D",true,false)[0].text.contains(f.CODIGO),"sem lanterna a senha está meio apagada")
 game.bag_found=true; game.phone_light=true; f.atualizar_lousa()
 await key(KEY_SPACE)
 check(f.senha_lida and f.texto_lousa().replace(" ","").replace("\n","").replace("_","").contains(f.CODIGO),"com a lanterna, Espaço na lousa lê a senha entre a matéria")
 game.phone_light=false
 # O teclado não deve ser aberto por baixo da grade.
 await fixture(f.ponto_grade()-Vector3(.8,4.35,0),f.ponto_grade())
 game.interact()
 check(not f.modal and not f.grade_aberta,"cadeado não pode ser operado do térreo")
 # PC: erro, apagar, quatro dígitos e Enter são eventos reais do Input.
 await fixture(f.ponto_grade()+Vector3(.9,-.95,0),f.ponto_grade())
 await key(KEY_SPACE)
 check(f.modal and f.painel.visible,"interação real abre o cadeado pelo corredor superior")
 await process_frame
 await key(KEY_1);await key(KEY_1);await key(KEY_1);await key(KEY_1);await key(KEY_ENTER)
 check(not f.grade_aberta and f.grade_corpo.collision_layer==1 and f.entrada=="0000","senha errada mantém colisão e zera as rodas")
 await key(KEY_9);await key(KEY_BACKSPACE)
 check(f.entrada=="0000","Backspace zera a roda do cadeado no PC")
 await key(KEY_UP);await key(KEY_UP);await key(KEY_RIGHT);await key(KEY_DOWN)
 check(f.entrada=="2900","setas giram e trocam a roda do cadeado")
 await key(KEY_LEFT);await key(KEY_LEFT)
 for digit in f.CODIGO:await key(KEY_0+int(digit))
 await key(KEY_ENTER);await physics_frame
 check(f.grade_aberta and not f.modal and f.grade_corpo.collision_layer==0 and is_equal_approx(f.grade_pivo.rotation.y,f.grade_giro+PI*.5),"teclado PC abre a grade articulada com a senha correta")
 check(not grade_hit(),"grade aberta libera também a colisão física")
 # Toque: mesma UI/entrada de produção, sem emulação de mouse.
 f.restore_state(layout)
 if game.touch==null:
  game.touch=game.TOUCH.new();game.add_child(game.touch);game.touch.setup(game)
 f.abrir_teclado();await process_frame;await process_frame
 print("FLUXO_INPUT tela=%s viewport=%s transform=%s processa=%s"%[root.size,root.get_visible_rect(),root.get_screen_transform(),game.touch.is_processing_input()])
 check(not Input.emulate_mouse_from_touch and f.botoes.all(func(b):return b.size.x>=64 and b.size.y>=48),"cadeado oferece alvos grandes no toque sem emular mouse")
 for i in 4:
  for n in int(f.CODIGO[i]):await tap(f.botoes[i*2])
 check(f.entrada==f.CODIGO,"toques reais preenchem os quatro dígitos")
 await touch_value("ABRIR");await physics_frame
 check(f.grade_aberta and not f.modal and f.grade_corpo.collision_layer==0,"OK por toque abre a grade e devolve o controle")
 f.restore_state(layout);f.abrir_teclado();await process_frame
 for digit in f.CODIGO:await key(KEY_0+int(digit))
 await key(KEY_ENTER)
 check(f.grade_aberta and not f.modal,"teclado PC continua funcionando com controles de toque ativos")
 # Persistência integral via checkpoint, incluindo geometria e versão.
 f.restore_state({"fundos":true,"telhado":true,"senha":true,"grade":true})
 game._snapshot(false)
 var saved: Dictionary=game.checkpoint.duplicate(true)
 check(saved.version==6 and saved.fluxo.fundos and saved.fluxo.telhado and saved.fluxo.senha and saved.fluxo.grade,"checkpoint v6 salva os quatro estados novos")
 f.restore_state({});await physics_frame
 check(f.fundos.locked and not f.telhado_quebrado and f.telhado.visible and f.grade_corpo.collision_layer==1,"restaurar estado inicial repõe telhado, tranca e colisão da grade")
 game.checkpoint=saved;game.restore_checkpoint();await physics_frame
 var roof_off=f.telhado.find_children("*","StaticBody3D",true,false).all(func(body):return body.collision_layer==0)
 check(f.fundos_abertos and not f.fundos.locked and f.fundos.opened and f.senha_lida,"checkpoint restaura chave dos fundos e leitura da lousa")
 check(f.telhado_quebrado and not f.telhado.visible and roof_off and f.grade_aberta and f.grade_corpo.collision_layer==0,"checkpoint restaura painel quebrado e grade aberta visual/física")
 f.restore_state(layout)
 # Escalada: fixture no primeiro apoio, deslocamento e árvore de produção.
 await fixture(f.degraus[0],f.degraus[1])
 game.interact()
 check(f.modo=="escalar" and game.phase=="fluxo" and p.motion.requested=="novo/U_Escalada","ação no acesso inicia U_Escalada original pela máquina")
 var climb_time:=-1.0;var climb_advances:=false
 for i in 510:
  if f.modo!="escalar":break
  await physics_frame;f.tick(1.0/60.0)
  if i==15:climb_time=p.motion.position()
  if i==30:climb_advances=p.motion.position()>climb_time+.05 and p.motion.active_clip=="novo/U_Escalada"
 check(climb_advances,"tempo de U_Escalada avança no clipe certo, sem congelar")
 check(f.modo.is_empty() and p.position.distance_to(f.degraus[-1])<.08 and p.collision_mask==1,"escalada termina no telhado, devolve máscara e controle")
 # Chute/queda: nova fixture no ponto de início do gesto, sem alterar clipe.
 await fixture(f.ponto_chute(),game.school.cel(88,37,6.8))
 var kick_resource=p.anim.get_animation("Kicking")
 var source_duration: float=kick_resource.length
 game.interact()
 check(f.modo=="chute" and p.motion.requested=="Kicking","telhado usa Kicking original pela máquina")
 var sound_before: Dictionary=game.sound.played.duplicate(true)
 var kick_time:=-1.0;var kick_advances:=false;var broke:=false;var lowest: float=p.position.y
 for i in 600:
  if f.modo.is_empty():break
  await physics_frame;f.tick(1.0/60.0);lowest=minf(lowest,p.position.y)
  if i==15:kick_time=p.motion.position()
  if i==30:kick_advances=p.motion.position()>kick_time+.02 and p.motion.active_clip=="Kicking"
  if f.telhado_quebrado and not broke:
   broke=true
   check(game.sound.played==sound_before,"quebrar o telhado não emite som")
   check(not f.telhado.visible and f.telhado.find_children("*","StaticBody3D",true,false).all(func(body):return body.collision_layer==0),"painel quebrado some e deixa o buraco fisicamente livre")
 check(kick_advances and is_equal_approx(kick_resource.length,source_duration),"tempo de Kicking avança sem alterar duração do recurso original")
 check(broke and lowest<4.0 and absf(p.position.y-game.school.LEVEL)<.15 and p.is_on_floor(),"queda usa move_and_slide e pousa no chão real de 3,4 m")
 check(f.modo.is_empty() and game.phase=="investigate" and p.state=="idle" and p.collision_mask==1,"pouso devolve o controle no corredor superior")
 print("FLUXO_QUEDA y=%.4f mínimo=%.4f destino=%s estado=%s"%[p.position.y,lowest,f.ponto_queda(),f.modo])
 game.queue_free();await process_frame;await physics_frame;await create_timer(.05).timeout
 print("CAPITULO1_FLUXO: %d passed, %d failed"%[passed,failed]);quit(1 if failed else 0)
